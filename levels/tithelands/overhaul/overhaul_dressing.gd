extends Node3D
## The Tithelands overhaul dressing (docs/tithelands_overhaul/PLAN.md 1.2): hand-placed clusters of
## library props, MultiMesh ground debris, extra puddles and ground decals, read from the three
## data scripts (dressing_spawn.gd, dressing_village.gd, dressing_camp.gd). Each data script has
## static functions groups(), debris(), puddles(), decals() (any may be missing).
##
## GROUPS : [centre_x, centre_z, turn_deg, [ITEM, ...]]   ITEM = [asset, x, z, turn_deg, lift, opts]
##   asset: "outpost:folder/ID_name", "props:folder/ID_name", "hideout:folder/name", "nature:id" or res://...
##   opts : solid (default false: collision removed), tilt (Vector3 degrees, local, after the turn),
##          align (bool: lies with the slope of the ground), scale (float), shadow (bool; default on only if taller than 2.5 m, or solid and taller than 1 m), settle (default true for
##          tilted items: rest the lowest point on the ground, lift then means sink if negative).
## DEBRIS : ["disc", source, cx, cz, radius, count, seed, scale_min, scale_max, sink, opts]
##          ["line", source, which, off_min, off_max, per_100m, seed, scale_min, scale_max, sink, z_min, z_max]
##          source "plant:<kind>", "kit:<kind>" or a scene path; which = tithe_road|mill_lane|east_lane|walls|fields.
##          opts (disc): rmin (inner radius), arc ([from_deg, to_deg], math angle in x/z).
## FENCES : static func fences() -> Array in any data script; entries [asset, [Vector2 corner, ...], opts]
##   asset: a fence section scene with a post at both ends ("outpost:cottages/CO07_garden_fence" or
##          "outpost:stable/ST13_horse_fence_section"; other sections need a row in fence_run.gd HINTS).
##   corners: world metres (x, z) of the post centres where fences meet; the run follows them in order.
##   opts : closed (bool, last corner joins the first), gaps ([segment index, ...] left open: segment i runs from
##          corner i to corner i+1), fallen ([segment index, ...] laid down on the ground), lean ({segment: degrees}
##          rolled about its length, leaning), fall_sign (1 or -1: which side fallen pieces tip to), solid (default
##          false: no collision; true adds box colliders).
##   Sections are laid end to end per segment (stretched a little to fit a whole number), ONE post per corner, rails end
##   at the post and never cross past it (a corner post belongs to the segment that starts there; a segment next to a gap
##   or a fallen one keeps its own end post). Direction d = corner i to corner i+1; a positive roll / fallen tips the top
##   to the right of d seen from above (x east, z south: going north, i.e. decreasing z, that is east); fall_sign -1 the
##   other way. Posts stay one per joint only if corners are the post centres: measure a new section type and add it to
##   fence_run.gd HINTS. Sections tilt half the ground slope. One merged mesh per run, no shadow, drawn to 100 m.
## PUDDLES: [x, z, radius]      DECALS: [preset, x, z, yaw_deg, size_x, size_z]
## No randomness without a fixed seed: the same build always gives the same zone (the check prints a checksum).

const KeepOut := preload("res://levels/tithelands/overhaul/keep_out.gd")
const Ribbons := preload("res://levels/tithelands/overhaul/ground_ribbons.gd")
const FenceRun := preload("res://levels/tithelands/overhaul/fence_run.gd")
const Land := preload("res://levels/tithelands/tithelands_land.gd")
const DATA := [
	preload("res://levels/tithelands/overhaul/dressing_spawn.gd"),
	preload("res://levels/tithelands/overhaul/dressing_village.gd"),
	preload("res://levels/tithelands/overhaul/dressing_camp.gd"),
	# Round 2 (ROUND2_PLAN.md): one data file per owner.
	preload("res://levels/tithelands/overhaul/dressing_r2_fields.gd"),
	preload("res://levels/tithelands/overhaul/dressing_r2_walls.gd"),
	preload("res://levels/tithelands/overhaul/dressing_r2_cottages.gd"),
	# Round 3
	preload("res://levels/tithelands/overhaul/dressing_r3_roadside.gd"),
]

@export var terrain: ZoneTerrain

var instance_count := 0
var solid_count := 0
var debris_count := 0
var debris_nodes := 0
var decal_count := 0
var puddle_count := 0
var ribbon_count := 0
var ribbon_tris := 0
var checksum := 0
var violations := PackedStringArray()
var merged_count := 0
var merged_meshes := 0
var fence_runs := 0
var fence_sections := 0

var _index := 0
var _fence_boxes: Array = []  # [name, AABB world, solid, file]
var _cache := {}
var _dbatch := {}
var _noise := FastNoiseLite.new()


func _ready() -> void:
	assert(position == Vector3.ZERO, "OverhaulDressing must sit at the zone origin")
	if terrain == null:
		return
	_noise.seed = 4417
	_noise.frequency = 0.06
	var headless := DisplayServer.get_name() == "headless"
	for d in DATA:
		if d.has_method("groups"):
			for g in d.groups():
				_place_group(g)
	for d in DATA:
		if d.has_method("fences"):
			for e in d.fences():
				_place_fence_run(e)
	if not headless:
		var specs: Array = []
		for d in DATA:
			if d.has_method("ribbons"):
				specs.append_array(d.ribbons())
		if not specs.is_empty():
			var ground := Node3D.new()
			ground.name = "Ground"
			ground.set_meta("ov_skip", true)
			add_child(ground)
			var rb := Ribbons.build(terrain, ground, specs)
			ribbon_count = rb[0]
			ribbon_tris = rb[1]
		for d in DATA:
			if d.has_method("debris"):
				for e in d.debris():
					_debris(e)
			if d.has_method("puddles"):
				_puddles(d.puddles())
			if d.has_method("decals"):
				for e in d.decals():
					_decal(e)
		_flush_debris()
		print("OverhaulDressing: %d instances (%d solid), %d debris in %d multimeshes, %d decals, %d puddles, %d ground ribbons (%d triangles)" % [instance_count, solid_count, debris_count, debris_nodes, decal_count, puddle_count, ribbon_count, ribbon_tris])
	_finish.call_deferred()


func _finish() -> void:
	var s := ""
	for c in get_children():
		if c is Node3D and not (c is MultiMeshInstance3D) and not (c is Decal):
			var n3 := c as Node3D
			s += "%s|%.3f|%.3f|%.3f|%.1f;" % [c.name, n3.global_position.x, n3.global_position.y, n3.global_position.z, n3.rotation_degrees.y]
	checksum = hash(s)
	if OS.is_debug_build():
		var zone := get_parent() as Node3D
		for c in get_children():
			var n3 := c as Node3D
			if n3 == null or n3 is MultiMeshInstance3D or n3 is Decal or n3.has_meta("ov_skip"):
				continue
			var solid: bool = n3.get_meta("ov_solid", false)
			var box := KeepOut.world_box(n3)
			if box.size == Vector3.ZERO:
				continue
			for v in KeepOut.check(zone, terrain, n3.global_position, box, solid, String(n3.get_meta("ov_file", ""))):
				violations.append("%s: %s" % [n3.name, v])
				push_warning("OVERHAUL keep-out: %s: %s" % [n3.name, v])
		for fb in _fence_boxes:
			var fbox: AABB = fb[1]
			var fc := fbox.get_center()
			for v in KeepOut.check(zone, terrain, Vector3(fc.x, terrain.height_at(fc.x, fc.z), fc.z), fbox, fb[2], fb[3]):
				violations.append("%s @(%.1f,%.1f): %s" % [fb[0], fc.x, fc.z, v])
				push_warning("OVERHAUL keep-out: %s @(%.1f,%.1f): %s" % [fb[0], fc.x, fc.z, v])
	if DisplayServer.get_name() != "headless":
		_merge_statics()


# ---- scene instances --------------------------------------------------------

func _path(asset: String) -> String:
	if asset.begins_with("res://"):
		return asset
	var i := asset.find(":")
	var kind := asset.substr(0, i)
	var rest := asset.substr(i + 1)
	match kind:
		"outpost":
			return "res://assets/outpost/%s.scn" % rest
		"props":
			return "res://assets/props/%s.scn" % rest
		"hideout":
			return "res://assets/hideout/%s.scn" % rest
		"nature":
			return "res://assets/nature/%s/%s.gltf" % [rest, rest]
	return asset


func _place_group(g: Array) -> void:
	var cx: float = g[0]
	var cz: float = g[1]
	var turn: float = g[2]
	for it in g[3]:
		var asset: String = it[0]
		var path := _path(asset)
		if not _cache.has(path):
			_cache[path] = load(path)
		var ps = _cache[path]
		if ps == null:
			push_warning("OverhaulDressing: missing %s" % path)
			continue
		var opts: Dictionary = it[5] if it.size() > 5 else {}
		var p := Vector2(float(it[1]), float(it[2])).rotated(-deg_to_rad(turn)) + Vector2(cx, cz)
		var n: Node3D
		if ps is Mesh:  # a bare mesh resource (the dead trees)
			var mi := MeshInstance3D.new()
			mi.mesh = ps
			n = mi
		else:
			n = (ps as PackedScene).instantiate() as Node3D
		if n == null:
			continue
		var solid: bool = opts.get("solid", false)
		if opts.has("tint"):
			_tint(n, opts["tint"])
		if not solid:
			for b in n.find_children("*", "CollisionObject3D", true, false):
				b.free()
		var yaw := deg_to_rad(float(it[3]) + turn)
		var tilt: Vector3 = opts.get("tilt", Vector3.ZERO)
		var basis := Basis(Vector3.UP, yaw) * Basis.from_euler(tilt * (PI / 180.0))
		if opts.get("align", false):
			var up := Vector3(terrain.height_at(p.x - 1.0, p.y) - terrain.height_at(p.x + 1.0, p.y), 2.0, terrain.height_at(p.x, p.y - 1.0) - terrain.height_at(p.x, p.y + 1.0))
			basis = Basis(Quaternion(Vector3.UP, up.normalized())) * basis
		var sc: float = opts.get("scale", 1.0)
		basis = basis.scaled(Vector3.ONE * sc)
		var lift: float = it[4]
		n.name = "%s_%d" % [path.get_file().get_basename(), _index]
		_index += 1
		n.transform = Transform3D(basis, Vector3(p.x, terrain.height_at(p.x, p.y) + lift, p.y))
		n.set_meta("ov_solid", solid)
		n.set_meta("ov_file", path)
		add_child(n)
		var box := KeepOut.world_box(n)
		if tilt != Vector3.ZERO and opts.get("settle", true):
			# Rest a tipped item on the ground: its lowest point sits at ground + lift (sink when negative).
			var low := INF
			for s in KeepOut._samples(Rect2(box.position.x, box.position.z, box.size.x, box.size.z)):
				low = minf(low, terrain.height_at((s as Vector2).x, (s as Vector2).y))
			n.position.y += (low + minf(lift, 0.0)) - box.position.y
			n.set_meta("ov_lift", true)
		elif lift != 0.0:
			n.set_meta("ov_lift", true)  # deliberately sunk or raised (on a table, half buried)
		var tall := box.size.y
		var want_shadow: bool = opts.get("shadow", tall > 2.5 or (solid and tall > 1.0))  # every shadow caster is drawn once per cascade: only the tall ones
		for gi in n.find_children("*", "GeometryInstance3D", true, false):
			(gi as GeometryInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if want_shadow else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		instance_count += 1
		if solid:
			solid_count += 1


## opts.tint: multiplies every surface's albedo (darker, mossier stones); materials are copied, never edited.
func _tint(n: Node, tint: Color) -> void:
	for mi in n.find_children("*", "MeshInstance3D", true, false):
		var m := mi as MeshInstance3D
		if m.mesh == null:
			continue
		for si in m.mesh.get_surface_count():
			var mat := m.get_active_material(si)
			if mat is BaseMaterial3D:
				var c := (mat.duplicate() as BaseMaterial3D)
				c.albedo_color = c.albedo_color * tint
				m.set_surface_override_material(si, c)


# ---- merging (draw calls) -------------------------------------------------------

const MERGE_CELL := 640.0  # the zone is 364 m wide, centred on 0: the grid is shifted so it is ONE cell

## The walk-around props of round 1 (non-solid, plain meshes) are baked into a few meshes per 400 m cell (the whole zone: one mesh per material) (the whole dressing is ~100k triangles: drawing a cell's worth costs less than the draw calls it saves): one surface
## per distinct material, pieces that cast shadows (the 2.5 m+ dead trees) are left alone. Collision-free and
## static, so nothing else changes; the keep-out check above has already run on the individual pieces. Solid pieces,
## fences, ribbons, debris and anything with lights or scripts stay as they are.
func _merge_statics() -> void:
	var cells := {}  # "cx|cz|shadow" -> {sig: {"mat": Material, "arr": Dictionary}}
	var files := {}
	var counts := {}
	var merged_nodes: Array = []
	for c in get_children():
		var n3 := c as Node3D
		if n3 == null or n3 is MultiMeshInstance3D or n3 is Decal or n3.has_meta("ov_skip") or n3.get_meta("ov_solid", false):
			continue
		var meshes: Array = []
		if not _mergeable(n3, meshes) or meshes.is_empty():
			continue
		var shadow := false
		for mi in meshes:
			if (mi as MeshInstance3D).cast_shadow != GeometryInstance3D.SHADOW_CASTING_SETTING_OFF:
				shadow = true
		if shadow:
			continue  # the tall dead trees keep their own node and shadow (measured: a merged shadow mesh costs more draws than five trees)
		var key := "%d|%d|%d" % [floori((n3.global_position.x + MERGE_CELL * 0.5) / MERGE_CELL), floori((n3.global_position.z + MERGE_CELL * 0.5) / MERGE_CELL), 1 if shadow else 0]
		if not cells.has(key):
			cells[key] = {}
			files[key] = []
			counts[key] = 0
		for mi in meshes:
			var m := mi as MeshInstance3D
			for si in m.mesh.get_surface_count():
				var arr := _surface_arrays(m.mesh, si)
				var mat := m.get_active_material(si)
				var tint_key := ""
				if _is_simple(mat):
					# Plain tinted materials share one material per texture: the tint moves into the vertex colours.
					var fb := mat as BaseMaterial3D
					tint_key = _simple_key(fb)
					var cols := PackedColorArray()
					cols.resize((arr[Mesh.ARRAY_VERTEX] as PackedVector3Array).size())
					cols.fill(fb.albedo_color)
					arr = arr.duplicate()
					arr[Mesh.ARRAY_COLOR] = cols
					mat = _simple_material(fb, tint_key)
				var sig := (tint_key if tint_key != "" else _mat_sig(mat)) + "|%d%d%d%d" % [int(arr[Mesh.ARRAY_NORMAL] != null), int(arr[Mesh.ARRAY_TEX_UV] != null), int(arr[Mesh.ARRAY_COLOR] != null), int(arr[Mesh.ARRAY_TANGENT] != null)]
				var cell: Dictionary = cells[key]
				if not cell.has(sig):
					cell[sig] = {"mat": mat, "arr": {"v": PackedVector3Array(), "n": PackedVector3Array(), "uv": PackedVector2Array(), "tan": PackedFloat32Array(), "col": PackedColorArray(), "idx": PackedInt32Array()}}
				FenceRun._append(cell[sig].arr, arr, m.global_transform)
		(files[key] as Array).append(String(n3.get_meta("ov_file", n3.name)))
		counts[key] += 1
		merged_nodes.append(n3)
	var keys: Array = cells.keys()
	keys.sort()
	var surfaces := 0
	for key in keys:
		var mesh := ArrayMesh.new()
		var sigs: Array = (cells[key] as Dictionary).keys()
		sigs.sort()
		for sig in sigs:
			var d: Dictionary = cells[key][sig]
			var a: Dictionary = d.arr
			var arrays: Array = []
			arrays.resize(Mesh.ARRAY_MAX)
			arrays[Mesh.ARRAY_VERTEX] = a.v
			if not (a.n as PackedVector3Array).is_empty():
				arrays[Mesh.ARRAY_NORMAL] = a.n
			if not (a.tan as PackedFloat32Array).is_empty():
				arrays[Mesh.ARRAY_TANGENT] = a.tan
			if not (a.col as PackedColorArray).is_empty():
				arrays[Mesh.ARRAY_COLOR] = a.col
			if not (a.uv as PackedVector2Array).is_empty():
				arrays[Mesh.ARRAY_TEX_UV] = a.uv
			arrays[Mesh.ARRAY_INDEX] = a.idx
			mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
			mesh.surface_set_material(mesh.get_surface_count() - 1, d.mat)
			surfaces += 1
		var mi := MeshInstance3D.new()
		mi.name = "Merged_%s" % String(key).replace("|", "_").replace("-", "m")
		mi.mesh = mesh
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if String(key).ends_with("|1") else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.set_meta("ov_skip", true)
		mi.set_meta("ov_files", PackedStringArray(files[key]))
		add_child(mi)
	for n3 in merged_nodes:
		remove_child(n3)
		n3.queue_free()
	merged_count = merged_nodes.size()
	merged_meshes = keys.size()
	print("OverhaulDressing: merged %d props into %d meshes (%d surfaces)" % [merged_nodes.size(), keys.size(), surfaces])


## True if the node and everything under it is a plain Node3D / MeshInstance3D with opaque or cut-out materials.
func _mergeable(n: Node, out: Array) -> bool:
	if n.get_script() != null and not (n is MeshInstance3D):
		return false
	if n is MeshInstance3D:
		var mi := n as MeshInstance3D
		if mi.mesh == null or mi.skin != null or mi.get_class() != "MeshInstance3D":
			return false
		for si in mi.mesh.get_surface_count():
			var mat := mi.get_active_material(si)
			if mat == null:
				return false
			if mat is BaseMaterial3D:
				var t: int = (mat as BaseMaterial3D).transparency
				if t == BaseMaterial3D.TRANSPARENCY_ALPHA or t == BaseMaterial3D.TRANSPARENCY_ALPHA_DEPTH_PRE_PASS:
					return false
			elif not (mat is ShaderMaterial):
				return false
			if mat is ShaderMaterial:
				return false
		if mi.visible:
			out.append(mi)
	elif n.get_class() != "Node3D":
		return false
	for ch in n.get_children():
		if not _mergeable(ch, out):
			return false
	return true


## A material that is only a texture (or none), a tint, roughness and metallic.
func _is_simple(mat: Material) -> bool:
	if not (mat is BaseMaterial3D):
		return false
	var b := mat as BaseMaterial3D
	return b.normal_enabled == false and b.emission_enabled == false and b.transparency == BaseMaterial3D.TRANSPARENCY_DISABLED 		and not b.vertex_color_use_as_albedo and b.cull_mode == BaseMaterial3D.CULL_BACK and b.shading_mode == BaseMaterial3D.SHADING_MODE_PER_PIXEL 		and b.next_pass == null and not b.rim_enabled and not b.clearcoat_enabled and not b.heightmap_enabled and not b.ao_enabled 		and not b.refraction_enabled and not b.subsurf_scatter_enabled and not b.detail_enabled and b.albedo_texture_force_srgb == false 		and (b.albedo_texture == null or b.albedo_texture.resource_path != "")


func _simple_key(b: BaseMaterial3D) -> String:
	var tex := "-" if b.albedo_texture == null else b.albedo_texture.resource_path
	return "simple|%s|%.1f|%.1f|%s|%s|%d|%d" % [tex, snappedf(b.roughness, 0.1), snappedf(b.metallic, 0.1), str(b.uv1_scale), str(b.uv1_offset), b.texture_filter, int(b.uv1_triplanar)]


func _simple_material(src: BaseMaterial3D, key: String) -> StandardMaterial3D:
	var ck := "simplemat:" + key
	if _cache.has(ck):
		return _cache[ck]
	var m := StandardMaterial3D.new()
	m.resource_name = "ov_" + (src.resource_name if src.resource_name != "" else "flat")
	m.albedo_texture = src.albedo_texture
	m.albedo_color = Color.WHITE
	m.vertex_color_use_as_albedo = true
	m.vertex_color_is_srgb = true
	m.roughness = snappedf(src.roughness, 0.1)
	m.metallic = snappedf(src.metallic, 0.1)
	m.uv1_scale = src.uv1_scale
	m.uv1_offset = src.uv1_offset
	m.uv1_triplanar = src.uv1_triplanar
	m.texture_filter = src.texture_filter
	_cache[ck] = m
	return m


func _surface_arrays(mesh: Mesh, si: int) -> Array:
	var key := "arr:%d:%d" % [mesh.get_instance_id(), si]
	if _cache.has(key):
		return _cache[key]
	var arr := mesh.surface_get_arrays(si)
	if arr[Mesh.ARRAY_INDEX] == null or (arr[Mesh.ARRAY_INDEX] as PackedInt32Array).is_empty():
		var seq := PackedInt32Array()
		for vi in (arr[Mesh.ARRAY_VERTEX] as PackedVector3Array).size():
			seq.append(vi)
		arr[Mesh.ARRAY_INDEX] = seq
	_cache[key] = arr
	return arr


## A string that is equal for materials that look the same (so props from different scenes share one surface).
func _mat_sig(mat: Material) -> String:
	if mat.resource_path != "" and not mat.resource_path.contains("::"):
		return mat.resource_path
	if mat is BaseMaterial3D:
		var b := mat as BaseMaterial3D
		var tex := func(t: Texture2D) -> String: return "" if t == null else (t.resource_path if t.resource_path != "" else str(t.get_instance_id()))
		return "std|%s|%s|%s|%.3f|%.3f|%d|%d|%d|%s|%s|%.3f|%s" % [b.albedo_color.to_html(), tex.call(b.albedo_texture), tex.call(b.normal_texture), b.roughness, b.metallic, b.transparency, b.cull_mode, b.shading_mode, str(b.uv1_scale), str(b.uv1_offset), b.alpha_scissor_threshold, str(b.vertex_color_use_as_albedo)]
	return str(mat.get_instance_id())


# ---- fences -------------------------------------------------------------------

func _place_fence_run(e: Array) -> void:
	var path := _path(e[0])
	if not _cache.has(path):
		_cache[path] = load(path)
	var ps := _cache[path] as PackedScene
	if ps == null:
		push_warning("OverhaulDressing: missing %s" % path)
		return
	var r := FenceRun.build(e, ps, path, terrain, _cache)
	if r.is_empty():
		return
	var n: Node3D = r.node
	n.name = "Fence_%s_%d" % [path.get_file().get_basename(), _index]
	_index += 1
	n.set_meta("ov_skip", true)  # keep-out is checked per section below, not per merged box
	n.set_meta("ov_solid", r.solid)
	n.set_meta("ov_file", path)
	add_child(n)
	fence_runs += 1
	fence_sections += r.sections
	instance_count += r.sections
	if r.solid:
		solid_count += r.sections
	for b in r.boxes:
		_fence_boxes.append([n.name, b, r.solid, path])


# ---- debris (MultiMesh) -----------------------------------------------------

func _mesh_of(source: String) -> Mesh:
	var key := "mesh:" + source
	if _cache.has(key):
		return _cache[key]
	var m: Mesh = null
	if source.begins_with("plant:"):
		m = PlantKit.mesh(source.substr(6), 0)
	elif source.begins_with("kit:"):
		m = QuarryKit.mesh(source.substr(4), 0)
	else:
		var ps := load(_path(source)) as PackedScene
		if ps:
			var n := ps.instantiate()
			for mi in n.find_children("*", "MeshInstance3D", true, false):
				if (mi as MeshInstance3D).mesh:
					m = (mi as MeshInstance3D).mesh
					break
			n.free()
	_cache[key] = m
	return m


func _variant(source: String, v: int) -> Mesh:
	var key := "var:%s:%d" % [source, v]
	if _cache.has(key):
		return _cache[key]
	var m: Mesh = null
	if source.begins_with("plant:"):
		m = PlantKit.mesh(source.substr(6), v % 3)
	elif source.begins_with("kit:"):
		m = QuarryKit.mesh(source.substr(4), v % 4)
	else:
		m = _mesh_of(source)
	_cache[key] = m
	return m


## May a piece of debris stand here? Same rules as everything else (K1-K9), plus water, fields, steep ground.
func _debris_ok(x: float, z: float, size: float, tall: float, y: float) -> bool:
	if absf(x) > terrain.size * 0.5 - 4.0 or absf(z) > terrain.size * 0.5 - 4.0:
		return false
	if y < terrain.water_level_at(x, z) + 0.3 or terrain.in_field(x, z) > 0.3:
		return false
	var h1 := terrain.height_at(x + 1.0, z)
	var h2 := terrain.height_at(x, z + 1.0)
	if absf(h1 - y) + absf(h2 - y) > 0.8:
		return false
	for hay: Vector3 in Land.HAY_CLEAR:
		if Vector2(x - hay.x, z - hay.y).length() < hay.z + size * 0.5:
			return false
	var box := AABB(Vector3(x - size * 0.5, y, z - size * 0.5), Vector3(size, tall, size))
	return KeepOut.check(get_parent(), terrain, Vector3(x, y, z), box, false, "").is_empty()


func _debris(e: Array) -> void:
	var kind: String = e[0]
	var source: String = e[1]
	var spots: Array = []  # [x, z, scale, yaw, variant]
	if kind == "disc":
		var rng := RandomNumberGenerator.new()
		rng.seed = int(e[6])
		var opts: Dictionary = e[10] if e.size() > 10 else {}
		var rmin: float = opts.get("rmin", 0.0)
		var arc: Array = opts.get("arc", [])
		for i in int(e[5]):
			var a := rng.randf() * TAU
			if arc.size() == 2:
				a = deg_to_rad(rng.randf_range(float(arc[0]), float(arc[1])))
			var r := lerpf(rmin, float(e[4]), sqrt(rng.randf()))
			spots.append([float(e[2]) + cos(a) * r, float(e[3]) + sin(a) * r, rng.randf_range(float(e[7]), float(e[8])), rng.randf() * TAU, rng.randi() % 4])
	else:
		spots = _line_spots(e)
	if spots.is_empty():
		return
	var sink := float(e[9])
	var groups := {}
	var base := _mesh_of(source)
	if base == null:
		push_warning("OverhaulDressing: no mesh for %s" % source)
		return
	var aabb := base.get_aabb()
	for s in spots:
		var x: float = s[0]
		var z: float = s[1]
		var y := terrain.height_at(x, z)
		var sc: float = s[2]
		if source.begins_with("kit:"):
			var q := _off_walls(Vector2(x, z), Vector2(aabb.size.x, aabb.size.z).length() * 0.5 * sc + 0.45)
			x = q.x
			z = q.y
			y = terrain.height_at(x, z)
		if not _debris_ok(x, z, maxf(aabb.size.x, aabb.size.z) * sc * 0.8, aabb.size.y * sc, y):
			continue
		# One MultiMesh per source, two variants and a 64 m cell for the whole zone (few draw calls).
		var key := "%s|%d|%d|%d" % [source, floori(x / 128.0), floori(z / 128.0), (int(s[4]) % 2 if source.begins_with("plant:") else 0)]
		if not _dbatch.has(key):
			_dbatch[key] = []
		_dbatch[key].append(Transform3D(Basis(Vector3.UP, s[3]).scaled(Vector3.ONE * sc), Vector3(x, y - sink, z)))


## Loose stone lies beside a dry-stone wall, never inside it: push a spot out until it is `gap` from the wall's middle.
func _off_walls(p: Vector2, gap: float) -> Vector2:
	for w in StoneWalls.lines_of(terrain.land):
		var pts: PackedVector2Array = w.points
		for i in pts.size() - 1:
			var q := Geometry2D.get_closest_point_to_segment(p, pts[i], pts[i + 1])
			var d := p.distance_to(q)
			if d < gap:
				var out := (p - q) / d if d > 0.01 else (pts[i + 1] - pts[i]).normalized().orthogonal()
				p = q + out * gap
	return p


## Build the batched debris (called once after every data script has been read).
func _flush_debris() -> void:
	var keys: Array = _dbatch.keys()
	keys.sort()
	for key in keys:
		var xf: Array = _dbatch[key]
		var parts: PackedStringArray = String(key).rsplit("|", true, 3)
		var source := parts[0]
		var variant := int(parts[3])
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = _variant(source, variant)
		mm.instance_count = xf.size()
		for i in xf.size():
			mm.set_instance_transform(i, xf[i])
		var mmi := MultiMeshInstance3D.new()
		mmi.name = "Debris_%s_%s_%s_%s" % [source.get_file().replace(":", "_"), parts[1], parts[2], parts[3]]
		mmi.multimesh = mm
		mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mmi.visibility_range_end = 42.0
		mmi.visibility_range_end_margin = 8.0
		mmi.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_DISABLED  # round 5: SELF faded by the 128 m cell centre, so blocks ghosted
		add_child(mmi)
		debris_count += xf.size()
		debris_nodes += 1
	_dbatch.clear()


func _lines_for(which: String) -> Array:
	var out: Array = []
	match which:
		"tithe_road":
			out.append(terrain.roads[0])
		"mill_lane":
			out.append(terrain.roads[1])
		"east_lane":
			out.append(terrain.roads[2])
		"walls":
			for w in terrain.land.walls:
				out.append(w.points)
		"fields":
			for f in terrain.land.fields:
				var pts: PackedVector2Array = (f.poly as PackedVector2Array).duplicate()
				pts.append(pts[0])
				out.append(pts)
	return out


func _line_spots(e: Array) -> Array:
	var which: String = e[2]
	var per100: float = e[5]
	var rng := RandomNumberGenerator.new()
	rng.seed = int(e[6])
	var o0: float = e[3]
	var o1: float = e[4]
	var zmin: float = e[10] if e.size() > 10 else -1e9
	var zmax: float = e[11] if e.size() > 11 else 1e9
	var lopts: Dictionary = e[12] if e.size() > 12 else {}
	var only_side: float = lopts.get("side", 0.0)
	var spots: Array = []
	for line in _lines_for(which):
		var pts: PackedVector2Array = line
		var poly := which == "fields"
		var carry := 0.0
		for i in pts.size() - 1:
			var a := pts[i]
			var b := pts[i + 1]
			var len := a.distance_to(b)
			if len < 0.01:
				continue
			var dir := (b - a) / len
			var nrm := Vector2(-dir.y, dir.x)
			carry += len * per100 / 100.0
			while carry >= 1.0:
				carry -= 1.0
				var t := rng.randf()
				var p := a + dir * len * t
				var side := -1.0 if rng.randf() < 0.5 else 1.0
				var off := rng.randf_range(o0, o1)
				var q := p + nrm * off * side
				var sc := rng.randf_range(float(e[7]), float(e[8]))
				var yaw := rng.randf() * TAU
				var vr := rng.randi() % 4
				if q.y < zmin or q.y > zmax:
					continue
				if _noise.get_noise_2d(q.x, q.y) < 0.0:
					continue  # a bare stretch: clumps, never an even band
				if poly and Geometry2D.is_point_in_polygon(q, pts):
					continue
				spots.append([q.x, q.y, sc, yaw, vr])
	return spots


# ---- puddles and decals ------------------------------------------------------

## A puddle entry is [x, z, radius] or ["road", road_index, count, off_min, off_max, seed, z_min, z_max]
## (that many puddles in the wheel ruts of a road, deterministic).
func _expand_puddles(list: Array) -> Array:
	var out: Array = []
	for p in list:
		if not (p[0] is String):
			out.append(p)
			continue
		var idx: int = p[1]
		if terrain.roads.size() <= idx:
			continue
		var line: PackedVector2Array = terrain.roads[idx]
		var rng := RandomNumberGenerator.new()
		rng.seed = int(p[5])
		var tries := 0
		var got := 0
		while got < int(p[2]) and tries < int(p[2]) * 30:
			tries += 1
			var i := rng.randi_range(1, line.size() - 2)
			var a := line[i]
			if a.y < float(p[6]) or a.y > float(p[7]):
				continue
			var dir := (line[i + 1] - line[i - 1]).normalized()
			var nrm := Vector2(-dir.y, dir.x)
			var off := rng.randf_range(float(p[3]), float(p[4])) * (1.0 if rng.randf() < 0.5 else -1.0)
			var q := a + nrm * off
			out.append([q.x, q.y, rng.randf_range(0.45, 0.9)])
			got += 1
	return out


func _puddles(list: Array) -> void:
	list = _expand_puddles(list)
	if list.is_empty():
		return
	var mat := ShaderMaterial.new()
	var sh := Shader.new()
	sh.code = TitheExtras.PUDDLE_SHADER
	mat.shader = sh
	var mesh := PlaneMesh.new()
	mesh.size = Vector2(2.0, 2.0)
	var rng := RandomNumberGenerator.new()
	rng.seed = 90210
	var xf: Array[Transform3D] = []
	for p in list:
		var x: float = p[0]
		var z: float = p[1]
		var r: float = p[2]
		var y := terrain.height_at(x, z)
		if absf(terrain.height_at(x + 1.5, z) - y) + absf(terrain.height_at(x, z + 1.5) - y) > 0.12:
			continue
		var b := Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3(r * rng.randf_range(1.0, 1.5), 1.0, r))
		xf.append(Transform3D(b, Vector3(x, y + 0.012, z)))
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = mesh
	mm.instance_count = xf.size()
	for i in xf.size():
		mm.set_instance_transform(i, xf[i])
	var mmi := MultiMeshInstance3D.new()
	mmi.name = "OverhaulPuddles"
	mmi.multimesh = mm
	mmi.material_override = mat
	mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mmi)
	puddle_count += xf.size()


func _decal(e: Array) -> void:
	var d := Decal.new()
	var preset: String = e[0]
	if preset.begins_with("res://"):
		d.texture_albedo = load(preset)
	else:
		TitheDecalPresets.apply(d, preset)
	var x: float = e[1]
	var z: float = e[2]
	d.name = "Decal_%s_%d" % [preset.get_file().get_basename(), decal_count]
	d.size = Vector3(float(e[4]), 3.0, float(e[5]))
	d.cull_mask = 1
	d.distance_fade_enabled = true
	d.distance_fade_begin = 22.0
	d.distance_fade_length = 8.0
	d.position = Vector3(x, terrain.height_at(x, z), z)
	d.rotation.y = deg_to_rad(float(e[3]))
	add_child(d)
	decal_count += 1
