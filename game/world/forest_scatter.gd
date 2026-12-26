@tool
class_name ForestScatter
extends Node3D
## Places trees, rocks or clutter by a density map from the zone's land script
## (land.forest / land.rocks / land.clutter), on an even, jittered grid: thick
## woods with thinning edges and real clearings instead of random sprinkling.
## Keeps off roads, tracks, the river, building pads and the land's
## keep_clear circles. Seeded, so every player sees the same woods.

@export var terrain: SculptedTerrain
@export var scenes: Array[PackedScene] = []
## Relative chance of each scene (same order as scenes); empty = equal.
@export var weights := PackedFloat32Array()
## Which density map from the land script: "forest", "rocks" or "clutter".
@export var layer := "forest"
## Grid spacing (meters): the closest two things can stand.
@export var spacing := 6.0
@export var scatter_seed := 1
@export var keep_off_roads := 6.0
@export var keep_off_tracks := 3.0
@export var keep_off_river := 2.0
@export var keep_off_pads := true
@export var scale_range := Vector2(0.8, 1.3)
## Extra density multiplier.
@export var density := 1.0
## Steepest ground allowed (rise per meter).
@export var max_slope := 0.9
## Also fill this far beyond the playable edge (for the horizon).
@export var beyond_edge := 0.0
## Sink into the ground (meters), so rocks and logs look bedded in.
@export var sink := 0.1
## Let leaves and needles cast shadows too (costs more; good for broadleaf trees).
@export var leaf_shadows := false
## Let the land script choose each tree (land.tree_kind(x, z, roll) -> TreeSpecies kind).
@export var species_from_land := false
## Also place the land script's hand-placed landmark trees (land.landmark_trees).
@export var landmarks := false
## TreeSpecies trees: full detail up to this distance, then the cheap far version.
@export var near_until := 80.0
## Decide near/far tree by tree (from the camera, a few patches per frame) instead
## of a whole 64 m patch at once. Then near_until is the real per-tree distance.
@export var per_tree_lod := false
## TreeSpecies trees cast their sun shadow from a cheaper shadow shape (main limbs and
## half the leaf cards, at full size so the sun still comes through the same gaps).
## Always on with per_tree_lod.
@export var shadow_proxy := false
## How far the cheap far trees are drawn (patch distance, metres). 0 = the default: SEEN_FROM + 120 everywhere, except
## the Tithelands (FAR_END_TITHELANDS), whose fog has swallowed everything by then.
@export var far_until := 0.0
@export var rebuild := false:
	set(v):
		_scatter()

var placed := 0
var _trees: Array = []
var _kinds: PackedStringArray = []
## Per-tree LOD groups: {center: Vector2, pos: PackedVector2Array, chunks: Array of
## PackedFloat32Array (12 floats each), near: [MultiMeshInstance3D], far, mask: PackedByteArray}.
var _lod: Array = []
## Round 5 (veg): in the Tithelands' fog nothing is visible past about 200 m (shots at 295 m and 200 m are the same
## picture), yet far trees out to 295 m cost 10 to 30 percent of the primitives.
const FAR_END_TITHELANDS := 220.0


## Round 5 (audit item 8, Tithelands only): no trees on East Lane's last 20 m and the Watchtower Crag south-gate apron
## (lane points (96,58) (103,49) (105,44), gate (105,41)), so the gameplay camera is not inside a canopy there.
## [x, z, radius]; crowns here reach 6-8 m past the trunk (trees 7-10 m off the lane still filled the camera), hence 10 m.
const TITHE_LANE_END_CLEAR: PackedVector3Array = [
	Vector3(96.0, 58.0, 10.0), Vector3(99.5, 53.5, 10.0), Vector3(103.0, 49.0, 10.0), Vector3(104.5, 45.0, 10.0), Vector3(105.0, 41.0, 8.0),
]


func _far_end() -> float:
	if far_until > 0.0:
		return far_until
	if terrain != null and terrain.zone_id == "tithelands":
		return FAR_END_TITHELANDS
	return GeneratedTree.SEEN_FROM + 120.0


## Work done in one go before waiting a frame (microseconds; see _scatter).
const SLICE_US := 4000
## Overlooks: trees that would block a view from one are left out (see the land script's view_wedges).
const OverlookViews := preload("res://game/world/overlook_views.gd")
var _slice_from := 0
var _lod_next := 0


func _ready() -> void:
	_scatter.call_deferred()


func _scatter() -> void:
	if terrain == null or scenes.is_empty() or not is_inside_tree():
		return
	if terrain.land == null:
		terrain.height_at(0, 0)  # make sure it is baked
	for c in get_children():
		c.queue_free()
	var land: Object = terrain.land
	if land == null or not land.has_method(layer):
		return
	var keep: PackedVector3Array = land.get("keep_clear") if land.get("keep_clear") != null else PackedVector3Array()
	if terrain != null and terrain.zone_id == &"tithelands":
		keep = keep.duplicate()
		keep.append_array(TITHE_LANE_END_CLEAR)
	var rng := RandomNumberGenerator.new()
	rng.seed = scatter_seed
	var half := terrain.size * 0.5 + beyond_edge
	var views: Array = land.get("view_wedges") if land.get("view_wedges") != null else []
	var total_w := 0.0
	for i in scenes.size():
		total_w += weights[i] if i < weights.size() else 1.0
	placed = 0
	# Generated trees are batched instead of placed one by one.
	_trees.clear()
	_kinds.clear()
	var as_trees := true
	for s in scenes:
		var probe := s.instantiate()
		if probe is GeneratedTree:
			_kinds.append((probe as GeneratedTree).kind)
		else:
			as_trees = false
		probe.free()
	# Where the trees stand never changes unless the land or these settings do: use the disk cache.
	var ck := _placement_key() if as_trees else ""
	# The trees themselves, built before from the same placements: load them (BakeScene).
	if ck != "" and not Engine.is_editor_hint() and _load_baked(ck):
		return
	if ck != "":
		var saved: Variant = BakeCache.fetch(_cache_name(), ck)
		if saved is Dictionary:
			_trees = saved.trees
			placed = saved.placed
			if not Engine.is_editor_hint():
				_build_and_save(ck)
			return
	_slice_from = Time.get_ticks_usec()
	var z := -half
	while z < half:
		var x := -half
		while x < half:
			# Spread over frames: a zone loads while you walk (levels/realm/realm.gd), and placing
			# hundreds of rocks in one go held the game up for about a second.
			if Time.get_ticks_usec() - _slice_from > SLICE_US:
				await get_tree().process_frame
				_slice_from = Time.get_ticks_usec()
				if not is_inside_tree():
					return
			var p := Vector2(x + rng.randf() * spacing, z + rng.randf() * spacing)
			var roll := rng.randf()
			var pick := rng.randf() * total_w
			var rot := rng.randf() * TAU
			var sc := rng.randf_range(scale_range.x, scale_range.y)
			x += spacing
			var dens: float = land.call(layer, p.x, p.y) * density
			if roll > dens:
				continue
			var inside := absf(p.x) < terrain.size * 0.5 and absf(p.y) < terrain.size * 0.5
			# Beyond the edge, leave the horizon to a zone loaded next door (the open world).
			if not inside and terrain.has_method(&"_neighbour_side") and terrain.call(&"_neighbour_side", p):
				continue
			if inside:
				if terrain._distance_to_lines(terrain.roads, p) < keep_off_roads:
					continue
				if terrain._distance_to_lines(terrain.tracks, p) < keep_off_tracks:
					continue
				var rd := terrain.river_distance(p.x, p.y)
				if rd < keep_off_river + 6.0 and terrain.height_at(p.x, p.y) < terrain.water_level_at(p.x, p.y) + 0.3:
					continue
				if keep_off_pads and terrain.in_pad(p.x, p.y) > 0.05:
					continue
				if terrain.in_field(p.x, p.y) > 0.05:
					continue
			var blocked := false
			for c in keep:
				if Vector2(c.x, c.y).distance_to(p) < c.z:
					blocked = true
					break
			if blocked:
				continue
			var h := terrain.height_at(p.x, p.y)
			var slope := Vector2(terrain.height_at(p.x + 1.0, p.y) - h, terrain.height_at(p.x, p.y + 1.0) - h).length()
			if slope > max_slope:
				continue
			if not views.is_empty() and OverlookViews.blocks(terrain, views, p, h + OverlookViews.TREE_TOP * sc):
				continue
			var k := 0
			var acc := weights[0] if weights.size() > 0 else 1.0
			while pick > acc and k < scenes.size() - 1:
				k += 1
				acc += weights[k] if k < weights.size() else 1.0
			if as_trees:
				var kind: String = _kinds[k]
				if species_from_land and land.has_method("tree_kind"):
					kind = land.call("tree_kind", p.x, p.y, pick / maxf(total_w, 0.001))
					if kind == "":
						continue
				_trees.append([kind, Vector3(p.x, h - sink, p.y), rot, sc, -1])
			else:
				var node: Node3D = scenes[k].instantiate()
				add_child(node)
				var y := h - sink
				# A boulder sits on the lowest ground under it, so on a brow or a bank it beds into
				# the uphill side instead of hanging out over the drop.
				if node.get("radius") != null:
					var sq: Variant = node.get("squash")
					var wide: float = maxf((sq as Vector3).x, (sq as Vector3).z) if sq is Vector3 else 1.0
					var fr: float = float(node.get("radius")) * wide * sc * 1.1
					for kk in 8:
						var a := TAU * kk / 8.0
						y = minf(y, terrain.height_at(p.x + cos(a) * fr, p.y + sin(a) * fr) - sink)
				node.position = Vector3(p.x, y, p.y) - _in_zone()
				node.rotation.y = rot
				node.scale = Vector3.ONE * sc
			placed += 1
		z += spacing
	# Landmark trees, placed by hand in the land script: [kind, x, z, yaw degrees, scale, variant].
	if as_trees and landmarks and land.get("landmark_trees") != null:
		for lt: Array in land.get("landmark_trees"):
			var lx: float = lt[1]
			var lz: float = lt[2]
			_trees.append([lt[0], Vector3(lx, terrain.height_at(lx, lz) - sink, lz), deg_to_rad(float(lt[3])), float(lt[4]), int(lt[5])])
			placed += 1
	if ck != "":
		BakeCache.store(_cache_name(), ck, {"trees": _trees, "placed": placed})
	if as_trees and not Engine.is_editor_hint():
		_build_and_save(ck)


# ---- the saved trees (BakeScene) --------------------------------------------------------

func scene_kind() -> String:
	return "woods_%s_%s" % [terrain.zone_id if terrain else "", name]


func _scene_key(ck: String) -> String:
	if ck == "":
		return ""
	# The tree scripts too: the saved scene holds their materials, so a changed leaf must rebuild it.
	return BakeCache.key(["res://game/world/forest_scatter.gd", "res://game/world/bake_scene.gd",
			"res://game/world/tree_species.gd", "res://game/world/generated_tree.gd"],
			[ck, per_tree_lod, near_until, shadow_proxy, leaf_shadows, DisplayServer.get_name() == "headless", _far_end()])


## The streamer's question (realm.gd): the key of the saved trees, if they can be known now.
func scene_key() -> String:
	if terrain == null or scenes.is_empty():
		return ""
	if terrain.land == null:
		terrain.height_at(0, 0)
	_kinds.clear()
	for sc in scenes:
		var probe := sc.instantiate()
		var tree := probe is GeneratedTree
		if tree:
			_kinds.append((probe as GeneratedTree).kind)
		probe.free()
		if not tree:
			return ""  # rocks and clutter are not saved (see _scatter)
	return _scene_key(_placement_key())


func _build_and_save(ck: String) -> void:
	_build_trees()
	var skey := _scene_key(ck)
	if skey == "":
		return
	var holder := Node3D.new()
	holder.name = "BakedTrees"
	holder.set_meta(&"placed", placed)
	for c in get_children():
		remove_child(c)
		holder.add_child(c)
	BakeScene.save(holder, scene_kind(), skey)
	add_child(holder)


func _load_baked(ck: String) -> bool:
	var holder := BakeScene.load_holder(scene_kind(), _scene_key(ck))
	if holder == null:
		return false
	placed = int(holder.get_meta(&"placed", 0))
	add_child(holder)
	# Per-tree detail switching: the groups were noted on their far batches (_build_trees).
	_lod.clear()
	_lod_next = 0
	for far in holder.find_children("*", "MultiMeshInstance3D", false, false):
		if not far.has_meta(&"lod_xfs"):
			continue
		var near_mmis: Array = []
		for nm: String in far.get_meta(&"lod_near", PackedStringArray()):
			var n := holder.get_node_or_null(NodePath(nm))
			if n:
				near_mmis.append(n)
		_add_lod_group(far.get_meta(&"lod_xfs"), near_mmis, far as MultiMeshInstance3D)
	return true


func _cache_name() -> String:
	return "scatter_%s_%s" % [owner.scene_file_path.get_file().get_basename() if owner else "", name]


## Everything the tree placement depends on; "" when it can't be cached (exported game).
func _placement_key() -> String:
	var tk := terrain._cache_key()
	if tk == "":
		return ""
	return BakeCache.key(["res://game/world/forest_scatter.gd", "res://game/world/overlook_views.gd"], [tk, str(terrain.get("neighbours")), layer, spacing, scatter_seed, keep_off_roads,
		keep_off_tracks, keep_off_river, keep_off_pads, scale_range, density, max_slope, beyond_edge, sink,
		weights, _kinds, species_from_land, landmarks, _in_zone()])


## Trees drawn in batches: one MultiMesh per patch, tree shape and part. Greenwood
## species (TreeSpecies) get full detail near the camera and a cheap far version
## (main limbs and a few big leaf cards) beyond near_until, out to the fog.
## One body holds all trunk colliders, each sized to its tree's trunk.
func _build_trees() -> void:
	var patch := 64.0
	var groups := {}
	_lod.clear()
	_lod_next = 0
	var body := StaticBody3D.new()
	body.name = "Trunks"
	add_child(body)
	var shapes := {}
	for t in _trees:
		var kind: String = t[0]
		var pos: Vector3 = t[1]
		var sc: float = t[3]
		var species := TreeSpecies.KINDS.has(kind)
		var n := TreeSpecies.count(kind) if species else GeneratedTree.VARIANTS
		var index := int(absf(pos.x * 31.0 + pos.z * 17.0)) % n
		if species:
			# Two shapes per species in each patch (fewer batches); the pair changes from patch to patch.
			var ph := absi(hash(Vector3i(floori(pos.x / patch), floori(pos.z / patch), kind.hash())))
			index = (ph + int(absf(pos.x * 31.0 + pos.z * 17.0)) % 2) % n
		if t.size() > 4 and int(t[4]) >= 0:
			index = int(t[4]) % n
		var key := "%s|%d|%d|%d" % [kind, index, floori(pos.x / patch), floori(pos.z / patch)]
		if not groups.has(key):
			groups[key] = []
		var xf := Transform3D(Basis(Vector3.UP, t[2]).scaled(Vector3.ONE * sc), pos - _in_zone())
		groups[key].append(xf)
		if absf(pos.x) < terrain.size * 0.5 and absf(pos.z) < terrain.size * 0.5:
			var r := 0.38
			if species:
				r = clampf(float(TreeSpecies.build(kind, index).radius) * sc, 0.15, 1.6)
			var rk := snappedf(r, 0.05)
			if not shapes.has(rk):
				var capsule := CapsuleShape3D.new()
				capsule.radius = rk
				capsule.height = maxf(4.5, rk * 2.0 + 1.0)
				shapes[rk] = capsule
			var cs := CollisionShape3D.new()
			cs.shape = shapes[rk]
			cs.position = pos - _in_zone() + Vector3.UP * (shapes[rk] as CapsuleShape3D).height * 0.5
			body.add_child(cs)
	for key in groups:
		var bits: PackedStringArray = key.split("|")
		var kind := bits[0]
		var xfs: Array = groups[key]
		if TreeSpecies.KINDS.has(kind):
			var d := TreeSpecies.build(kind, int(bits[1]))
			var near: Array = d.near
			var near_mmis: Array = []
			# Per-tree switching always shadows from the shadow shape: the detailed batches
			# then hold every tree of the patch, and shadows must not depend on the switch.
			var proxy := (shadow_proxy or per_tree_lod) and d.shadow != null
			for pi in near.size():
				var mmi := _batch(near[pi], xfs, (pi == 0 or leaf_shadows) and not proxy)
				near_mmis.append(mmi)
				if not per_tree_lod:
					mmi.visibility_range_end = near_until
					mmi.visibility_range_end_margin = 8.0
					mmi.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_SELF
			if proxy:
				# The same trees cast shadows as with full detail (patches out to 80 m).
				var sh := _batch(d.shadow, xfs, true)
				sh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
				sh.visibility_range_end = 80.0
				sh.visibility_range_end_margin = 8.0
				sh.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_SELF
			var far := _batch(d.far, xfs, false)
			far.visibility_range_end = _far_end()
			if per_tree_lod:
				_add_lod_group(xfs, near_mmis, far)
				# Noted for the saved copy, which rebuilds the group from these (_load_baked).
				far.set_meta(&"lod_xfs", xfs)
				far.set_meta(&"lod_near", PackedStringArray(near_mmis.map(func(m: Node) -> String: return String(m.name))))
			else:
				far.visibility_range_begin = near_until
				far.visibility_range_begin_margin = 8.0
				far.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_SELF
		else:
			var parts: Array = GeneratedTree._variant(kind, int(bits[1]))
			for pi in parts.size():
				var mmi := _batch(parts[pi], xfs, pi == 0 or leaf_shadows)
				mmi.visibility_range_end = GeneratedTree.SEEN_FROM + patch * 0.7


## One patch-and-shape group under per-tree LOD. Starts all far (no near trees).
func _add_lod_group(xfs: Array, near_mmis: Array, far: MultiMeshInstance3D) -> void:
	var pos := PackedVector2Array()
	var center := Vector2.ZERO
	var chunks: Array = []
	for i in xfs.size():
		var t: Transform3D = xfs[i]
		var o: Vector3 = t.origin + global_position
		pos.append(Vector2(o.x, o.z))
		center += Vector2(o.x, o.z)
		# Built from the transform, not read back from the MultiMesh: reading the buffer back
		# returns nothing without a GPU (headless checks), which broke every later swap.
		var b := t.basis
		chunks.append(PackedFloat32Array([b.x.x, b.y.x, b.z.x, t.origin.x,
				b.x.y, b.y.y, b.z.y, t.origin.y, b.x.z, b.y.z, b.z.z, t.origin.z]))
	center /= maxf(1.0, xfs.size())
	var reach := 0.0
	for p in pos:
		reach = maxf(reach, p.distance_to(center))
	for mmi: MultiMeshInstance3D in near_mmis:
		mmi.multimesh.visible_instance_count = 0
	var mask := PackedByteArray()
	mask.resize(xfs.size())
	_lod.append({"center": center, "reach": reach, "pos": pos, "chunks": chunks, "near": near_mmis, "far": far, "mask": mask, "any": false})


func _process(_delta: float) -> void:
	if _lod.is_empty() or Engine.is_editor_hint():
		return
	var cam := get_viewport().get_camera_3d()
	if cam == null:
		return
	var c3 := cam.global_position
	var c := Vector2(c3.x, c3.z)
	# A few groups per frame: the whole zone is revisited about every quarter second.
	var per_frame := maxi(4, ceili(_lod.size() / 15.0))
	for k in per_frame:
		_update_lod_group(_lod[_lod_next], c)
		_lod_next = (_lod_next + 1) % _lod.size()


func _update_lod_group(g: Dictionary, cam: Vector2) -> void:
	var center: Vector2 = g.center
	var reach: float = g.reach
	var mask: PackedByteArray = g.mask
	var dist := center.distance_to(cam)
	var r := near_until
	if dist - reach > r + 4.0:
		if not g.any:
			return  # far from the camera and already all far
		mask.fill(0)
	else:
		var pos: PackedVector2Array = g.pos
		var changed := false
		for i in pos.size():
			var d := pos[i].distance_to(cam)
			# A little hysteresis so a tree at the edge doesn't flicker between shapes.
			var want := 1 if d < (r + 3.0 if mask[i] == 1 else r) else 0
			if want != mask[i]:
				mask[i] = want
				changed = true
		if not changed:
			return
	g.mask = mask
	var chunks: Array = g.chunks
	var near_buf := PackedFloat32Array()
	var far_buf := PackedFloat32Array()
	var n_near := 0
	for i in mask.size():
		if mask[i] == 1:
			near_buf.append_array(chunks[i])
			n_near += 1
		else:
			far_buf.append_array(chunks[i])
	g.any = n_near > 0
	# Each buffer holds every tree, the ones to show first; visible_instance_count cuts the rest.
	var near_all := near_buf.duplicate()
	near_all.append_array(far_buf)
	var far_all := far_buf
	far_all.append_array(near_buf)
	for mmi: MultiMeshInstance3D in g.near:
		mmi.multimesh.buffer = near_all
		mmi.multimesh.visible_instance_count = n_near
	var far: MultiMeshInstance3D = g.far
	far.multimesh.buffer = far_all
	far.multimesh.visible_instance_count = mask.size() - n_near


func _batch(mesh: Mesh, xfs: Array, shadows: bool) -> MultiMeshInstance3D:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = mesh
	mm.instance_count = xfs.size()
	var box := AABB()
	var mbox := mesh.get_aabb()
	for i in xfs.size():
		mm.set_instance_transform(i, xfs[i])
		var b: AABB = xfs[i] * mbox
		box = b if i == 0 else box.merge(b)
	# A fixed box around every tree of the batch. Without it Godot works the box out again
	# after each detail-switch swap, a frame late, and for that frame the whole group was
	# skipped as off-screen: nearby trees blinked out. Every buffer holds all the batch's
	# trees (only their order and the drawn count change), so this box always fits.
	mm.custom_aabb = box
	var mmi := MultiMeshInstance3D.new()
	mmi.name = "Batch%d" % get_child_count()  # named, so the saved copy can find a group's batches again
	mmi.multimesh = mm
	# Trees never move. With physics interpolation on (project setting), every buffer swap
	# from the per-tree detail switch was blended over a frame from each slot's old tree to
	# its new one, so whole patches flashed as you ran. Off: swaps land at once.
	mmi.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if shadows else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mmi)
	return mmi


## Where this node stands in its zone's own metres (the land's positions are in those). The same
## as global_position when the zone sits at the world's origin; not in the open world, where
## zones sit side by side (levels/realm/realm.gd).
func _in_zone() -> Vector3:
	return terrain.to_local(global_position) if terrain and terrain.is_inside_tree() else position
