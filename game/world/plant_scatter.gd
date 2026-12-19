class_name PlantScatter
extends Node3D
## Scatters parts of scanned models (Poly Haven, CC0, in assets/nature/<id>/)
## by a density map from the zone's land script. Each glTF holds one or more
## parts (a fern, a rock, a shrub); every part becomes a candidate. Drawn in
## batches (one MultiMesh per 48 m patch and part). Optional colliders for
## rocks, stumps and logs. With `cliff` set, parts are placed only on steep
## ground, turned to face down the slope and pushed into it: rock faces that
## break up smooth cliffs.

## Overlooks: plants that would block a view from one are left out (see the land script's view_wedges).
const OverlookViews := preload("res://game/world/overlook_views.gd")

@export var terrain: SculptedTerrain
## Model ids in assets/nature (each id/id.gltf).
@export var models: PackedStringArray = []
## Density map in the land script: forest, rocks, clutter, undergrowth...
@export var layer := "undergrowth"
@export var spacing := 3.0
@export var density := 1.0
@export var scatter_seed := 1
## Target size: each part is scaled so its largest side is about this (meters), times scale_range.
@export var target_size := 0.0
@export var scale_range := Vector2(0.8, 1.3)
@export var keep_off_roads := 3.5
@export var keep_off_tracks := 1.5
@export var sink := 0.05
@export var max_slope := 0.8
## Only steep ground (rise per meter); 0 = off.
@export var cliff := 0.0
## With `cliff` on: no pieces on ground steeper than this (sheer walls are rock already).
@export var cliff_max := 1.5
## Only this far from a road or track (meters, min..max); (0, 0) = anywhere. For path-edge plants.
@export var road_band := Vector2.ZERO
@export var collide := false
@export var shadows := true
@export var seen_from := 90.0
## Batch size (meters): smaller for short-range plants, so a near batch doesn't also draw plants far away.
@export var patch_size := 48.0
## Rocks and stones: stand on the lowest ground under the piece, not the ground at its middle,
## so a stone on a brow or a steep bank never hangs out over the drop (the uphill side beds in).
@export var bed_low := false
## Multiplies the scanned colors (to match the zone's own rock, for example).
@export var tint := Color(1, 1, 1)
## Cap plant height beside roads and tracks (NEAR_PATH_CAP_*). Off by default; the Tithelands turn it on (see _cap_on).
@export var cap_near_paths := false
const NEAR_PATH_CAP_DIST := 4.5
const NEAR_PATH_CAP_HEIGHT := 1.1
## Wide clumps can span a ledge even where the ground at the root is flat.
## Sample just inside the tips of the foliage, in fractions of its footprint.
const CLUMP_RIM := [
	Vector2(-0.45, 0), Vector2(0.45, 0), Vector2(0, -0.45), Vector2(0, 0.45),
	Vector2(-0.4, -0.4), Vector2(-0.4, 0.4), Vector2(0.4, -0.4), Vector2(0.4, 0.4),
]

var placed := 0
var _parts: Array = []  # [mesh, Transform3D (part to base-centered), size Vector3]


func _ready() -> void:
	_build.call_deferred()


func _build() -> void:
	if terrain == null:
		return
	if not collide and DisplayServer.get_name() == "headless":
		return  # only looks: keep automated checks fast
	terrain.height_at(0, 0)
	var land: Object = terrain.land
	if land == null or not land.has_method(layer):
		return
	# Built before with the same land, models and settings: load that (BakeScene).
	var skey := scene_key()
	if skey != "":
		var held := BakeScene.load_holder(scene_kind(), skey)
		if held:
			placed = int(held.get_meta(&"placed", 0))
			add_child(held)
			return
	_load_parts()
	if _parts.is_empty():
		return
	# Where everything stands never changes unless the land, the models or these
	# settings do: read it from the disk cache when possible (load time).
	var ck := _placement_key()
	var saved: Variant = BakeCache.fetch(_cache_name(), ck) if ck != "" else null
	if not (saved is Dictionary):
		saved = _place(land)
		BakeCache.store(_cache_name(), ck, saved)
	placed = saved.placed
	if OS.is_debug_build() and OS.get_cmdline_user_args().has("plant_counts"):
		print("PLANTS %-12s %d" % [name, placed])
	if collide:
		var body := StaticBody3D.new()
		body.name = "Colliders"
		add_child(body)
		for c: Array in saved.cols:
			var shape := BoxShape3D.new()
			shape.size = c[0]
			var cs := CollisionShape3D.new()
			cs.shape = shape
			cs.position = c[1]
			cs.rotation.y = c[2]
			body.add_child(cs)
	var groups: Dictionary = saved.groups
	for key in groups:
		var pick := int((key as String).split("|")[0])
		var buf: PackedFloat32Array = groups[key]
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = _parts[pick][0]
		mm.instance_count = buf.size() / 12
		mm.buffer = buf
		var mmi := MultiMeshInstance3D.new()
		mmi.multimesh = mm
		if _season_tint() != Color(1, 1, 1):
			mmi.material_override = _tinted(_parts[pick][0])
		mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if shadows else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mmi.visibility_range_end = seen_from
		mmi.visibility_range_end_margin = 10.0
		mmi.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_SELF
		add_child(mmi)
	if skey != "":
		var holder := Node3D.new()
		holder.name = "BakedPlants"
		holder.set_meta(&"placed", placed)
		for c in get_children():
			remove_child(c)
			holder.add_child(c)
		BakeScene.save(holder, scene_kind(), skey)
		add_child(holder)


# ---- the saved plants (BakeScene) ---------------------------------------------------------

func scene_kind() -> String:
	return "plants_%s_%s" % [terrain.zone_id if terrain else "", name]


## Everything the built plants depend on, without loading the models (the streamer asks this
## before the zone is added): the models by path and file date, the land and these settings.
func scene_key() -> String:
	if terrain == null:
		return ""
	if not collide and DisplayServer.get_name() == "headless":
		return ""
	if terrain.land == null:
		terrain.height_at(0, 0)
	var tk := terrain._cache_key()
	if tk == "":
		return ""
	var dates: Array = []
	for mp: String in models:
		dates.append([mp, FileAccess.get_modified_time(mp) if mp.begins_with("res://") and FileAccess.file_exists(mp) else 0])
	return BakeCache.key(["res://game/world/plant_scatter.gd", "res://game/world/bake_scene.gd"], [tk, dates, layer, spacing,
		density, scatter_seed, target_size, scale_range, keep_off_roads, keep_off_tracks, sink, max_slope, cliff, cliff_max,
		road_band, collide, patch_size, tint, shadows, seen_from, position])


func _tithelands() -> bool:
	return terrain != null and terrain.zone_id == &"tithelands"


## Round 6, A10 (Tithelands only): the owner's season is a dark late summer. Spring plants are thinned to a few
## stragglers, seeding or browning ones go dull; nothing gets warmer, brighter or more saturated.
const SEASON_TINT := {
	"bluebell": Color(0.6, 0.56, 0.46),   # gone to grey-brown seed stalks
	"garlic": Color(0.68, 0.64, 0.5),     # yellowed and dying back
	"foxglove": Color(0.76, 0.72, 0.62),  # going to seed
	"bracken": Color(0.84, 0.8, 0.7),     # just starting to brown
}


func _season_thin() -> float:
	return 0.3 if _tithelands() and layer in ["bluebell", "garlic"] else 1.0


func _season_tint() -> Color:
	if _tithelands() and SEASON_TINT.has(layer):
		return tint * (SEASON_TINT[layer] as Color)
	return tint


func _cache_name() -> String:
	return "plants_%s_%s" % [owner.scene_file_path.get_file().get_basename() if owner else "", name]


## Everything the placement depends on; "" when it can't be cached (exported game).
func _placement_key() -> String:
	var tk := terrain._cache_key()
	if tk == "":
		return ""
	var part_info: Array = []
	for pt: Array in _parts:
		part_info.append([pt[1], pt[2]])
	return BakeCache.key(["res://game/world/plant_scatter.gd", "res://game/world/overlook_views.gd", "res://game/world/plant_kit.gd", "res://game/world/painterly.gd"], [tk, models, layer, spacing, density, scatter_seed,
		target_size, scale_range, keep_off_roads, keep_off_tracks, sink, max_slope, cliff, cliff_max, road_band,
		collide, patch_size, part_info, _in_zone(), bed_low])


## Works out where every plant stands: {groups: {"part|patch x|patch z": multimesh
## buffer}, cols: [[box size, position, yaw]] (when collide), placed: count}.
func _place(land: Object) -> Dictionary:
	var keep: PackedVector3Array = land.get("keep_clear") if land.get("keep_clear") != null else PackedVector3Array()
	var rng := RandomNumberGenerator.new()
	rng.seed = scatter_seed
	var half := terrain.size * 0.5 - 2.0
	var views: Array = land.get("view_wedges") if land.get("view_wedges") != null else []
	var patch := patch_size
	var groups := {}
	var dens_cache := {}
	var cols: Array = []
	var check_rim := _tithelands() and layer in ["bracken", "bramble", "ferns"]
	var count := 0
	var z := -half
	while z < half:
		var x := -half
		while x < half:
			var p := Vector2(x + rng.randf() * spacing, z + rng.randf() * spacing)
			var roll := rng.randf()
			var pick := rng.randi() % _parts.size()
			var rot := rng.randf() * TAU
			var sc := rng.randf_range(scale_range.x, scale_range.y)
			x += spacing
			# Densities change over tens of meters: ask the land once per 4 m cell (load time).
			var ck := Vector2i(floori(p.x / 4.0), floori(p.y / 4.0))
			if not dens_cache.has(ck):
				dens_cache[ck] = float(land.call(layer, ck.x * 4.0 + 2.0, ck.y * 4.0 + 2.0))
			if roll > float(dens_cache[ck]) * density * _season_thin():
				continue
			var d_road := terrain._distance_to_lines(terrain.roads, p)
			var d_track := terrain._distance_to_lines(terrain.tracks, p)
			if d_road < keep_off_roads:
				continue
			if d_track < keep_off_tracks:
				continue
			if road_band.y > 0.0:
				var rdist := minf(terrain._distance_to_lines(terrain.roads, p), terrain._distance_to_lines(terrain.tracks, p))
				if rdist < road_band.x or rdist > road_band.y:
					continue
			if terrain.in_pad(p.x, p.y) > 0.05 or terrain.in_field(p.x, p.y) > 0.05:
				continue
			var h := terrain.height_at(p.x, p.y)
			if h < terrain.water_level_at(p.x, p.y) + 0.25:
				continue
			var gx := terrain.height_at(p.x + 1.0, p.y) - terrain.height_at(p.x - 1.0, p.y)
			var gz := terrain.height_at(p.x, p.y + 1.0) - terrain.height_at(p.x, p.y - 1.0)
			var slope := Vector2(gx, gz).length() * 0.5
			if cliff > 0.0:
				if slope < cliff or slope > cliff_max:
					continue
				pass  # any turn: chunks of rock bedded into the slope
			elif slope > max_slope:
				continue
			var blocked := false
			for c in keep:
				if Vector2(c.x, c.y).distance_to(p) < c.z:
					blocked = true
					break
			if blocked:
				continue
			var part: Array = _parts[pick]
			var s := sc
			if target_size > 0.0:
				var sz: Vector3 = part[2]
				s *= target_size / maxf(sz.x, maxf(sz.y, sz.z))
			# Round 5 (Tithelands only): nothing taller than the gameplay camera's eye line beside a walkable line,
			# so the camera looks over the plants instead of into black blades (ford and bridge banks).
			if (cap_near_paths or _tithelands()) and minf(d_road, d_track) < NEAR_PATH_CAP_DIST:
				s = minf(s, NEAR_PATH_CAP_HEIGHT / maxf((part[2] as Vector3).y, 0.01))
			if not views.is_empty() and cliff <= 0.0 and OverlookViews.blocks(terrain, views, p, h + (part[2] as Vector3).y * s):
				continue
			var base := h - sink * s
			if bed_low and cliff <= 0.0:
				var fr: float = maxf((part[2] as Vector3).x, (part[2] as Vector3).z) * s * 0.5
				var low := h
				for k in 8:
					var a := TAU * k / 8.0 + rot
					low = minf(low, terrain.height_at(p.x + cos(a) * fr, p.y + sin(a) * fr))
				base = low - sink * s
			if cliff > 0.0:
				var part_h: float = (part[2] as Vector3).y * s
				base = h - part_h * 0.45  # outcrop: bedded about halfway into the slope
			var pos := Vector3(p.x, base, p.y)
			var xf: Transform3D = Transform3D(Basis(Vector3.UP, rot).scaled(Vector3.ONE * s), pos) * (part[1] as Transform3D)
			if check_rim and _overhangs_bank(xf * (part[0] as Mesh).get_aabb()):
				continue
			if cliff > 0.0:
				# Lie along the slope instead of standing out of it: up = the ground's normal, bedded in
				# along that normal, so the rock reads as part of the cliff and never as a floating fin.
				var n := Vector3(-gx * 0.5, 1.0, -gz * 0.5).normalized()
				var part_h2: float = (part[2] as Vector3).y * s
				var tilt := Basis(Quaternion(Vector3.UP, n))
				pos = Vector3(p.x, h, p.y) - n * part_h2 * 0.55
				xf = Transform3D(tilt * Basis(Vector3.UP, rot).scaled(Vector3.ONE * s), pos) * (part[1] as Transform3D)
			var key := "%d|%d|%d" % [pick, floori(p.x / patch), floori(p.y / patch)]
			if not groups.has(key):
				groups[key] = []
			groups[key].append(Transform3D(xf.basis, xf.origin - _in_zone()))
			if collide:
				var sz2: Vector3 = part[2] * s
				cols.append([Vector3(sz2.x * 0.8, sz2.y * 0.85, sz2.z * 0.8), Vector3(p.x, base + sz2.y * 0.4, p.y) - _in_zone(), rot])
			count += 1
		z += spacing
	var bufs := {}
	for key in groups:
		# MultiMesh buffer layout: the 3x4 matrix row by row (basis row, then origin).
		var buf := PackedFloat32Array()
		for t: Transform3D in groups[key]:
			var b := t.basis
			buf.append_array([b.x.x, b.y.x, b.z.x, t.origin.x, b.x.y, b.y.y, b.z.y, t.origin.y, b.x.z, b.y.z, b.z.z, t.origin.z])
		bufs[key] = buf
	return {"groups": bufs, "cols": cols, "placed": count}


## Only during placement, after size, rotation and all random draws are final.
func _overhangs_bank(box: AABB) -> bool:
	var center := box.get_center()
	for offset: Vector2 in CLUMP_RIM:
		var ground := terrain.height_at(center.x + offset.x * box.size.x, center.z + offset.y * box.size.z)
		if box.position.y - ground > 1.2:
			return true
	return false


## Every mesh part of every model, moved so its base center sits at the origin.
func _load_parts() -> void:
	_parts.clear()
	for id in models:
		if String(id).begins_with("plant:"):
			# Code-built plants from PlantKit ("plant:bracken", ...), four variants each.
			for v in 3:
				var pm := PlantKit.mesh(String(id).substr(6), v)
				_parts.append([pm, Transform3D.IDENTITY, pm.get_aabb().size])
			continue
		if String(id).begins_with("kit:"):
			# Code-built stone from QuarryKit ("kit:rubble", "kit:slab", "kit:block_broken"), four variants each.
			for v in 4:
				var km := QuarryKit.mesh(String(id).substr(4), v)
				var kb := km.get_aabb()
				_parts.append([km, Transform3D(Basis(), -Vector3(kb.get_center().x, kb.position.y, kb.get_center().z)), kb.size])
			continue
		var ps := load("res://assets/nature/%s/%s.gltf" % [id, id]) as PackedScene
		if ps == null:
			push_warning("PlantScatter: missing model %s" % id)
			continue
		var root := ps.instantiate() as Node3D
		for m in root.find_children("*", "MeshInstance3D", true, false):
			var mi := m as MeshInstance3D
			if String(mi.name).contains("LOD") and not String(mi.name).ends_with("LOD0"):
				continue
			var rel := _rel(root, mi)
			var box: AABB = rel * mi.get_aabb()
			var centered := Transform3D(Basis(), -Vector3(box.get_center().x, box.position.y, box.get_center().z)) * rel
			_parts.append([mi.mesh, centered, box.size])
		root.free()


var _tint_cache := {}


func _tinted(mesh: Mesh) -> Material:
	if not _tint_cache.has(mesh):
		var m := mesh.surface_get_material(0)
		var d: Material = m.duplicate() if m else StandardMaterial3D.new()
		if d is BaseMaterial3D:
			(d as BaseMaterial3D).albedo_color = (d as BaseMaterial3D).albedo_color * _season_tint()
		_tint_cache[mesh] = d
	return _tint_cache[mesh]


func _rel(root: Node3D, n: Node3D) -> Transform3D:
	var t := n.transform
	var p := n.get_parent() as Node3D
	while p != null and p != root:
		t = p.transform * t
		p = p.get_parent() as Node3D
	return t


## Where this node stands in its zone's own metres (the land's positions are in those). The same
## as global_position when the zone sits at the world's origin; not in the open world, where
## zones sit side by side (levels/realm/realm.gd).
func _in_zone() -> Vector3:
	return terrain.to_local(global_position) if terrain and terrain.is_inside_tree() else position
