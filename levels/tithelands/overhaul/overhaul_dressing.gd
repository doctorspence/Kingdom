extends Node3D
## The Tithelands overhaul dressing (docs/tithelands_overhaul/PLAN.md 1.2): hand-placed clusters of
## library props, MultiMesh ground debris, extra puddles and ground decals, read from the three
## data scripts (dressing_spawn.gd, dressing_village.gd, dressing_camp.gd). Each data script has
## static functions groups(), debris(), puddles(), decals() (any may be missing).
##
## GROUPS : [centre_x, centre_z, turn_deg, [ITEM, ...]]   ITEM = [asset, x, z, turn_deg, lift, opts]
##   asset: "outpost:folder/ID_name", "props:folder/ID_name", "hideout:folder/name", "nature:id" or res://...
##   opts : solid (default false: collision removed), tilt (Vector3 degrees, local, after the turn),
##          scale (float), shadow (bool; default on only if taller than 1 m), settle (default true for
##          tilted items: rest the lowest point on the ground, lift then means sink if negative).
## DEBRIS : ["disc", source, cx, cz, radius, count, seed, scale_min, scale_max, sink, opts]
##          ["line", source, which, off_min, off_max, per_100m, seed, scale_min, scale_max, sink, z_min, z_max]
##          source "plant:<kind>", "kit:<kind>" or a scene path; which = tithe_road|mill_lane|east_lane|walls|fields.
##          opts (disc): rmin (inner radius), arc ([from_deg, to_deg], math angle in x/z).
## PUDDLES: [x, z, radius]      DECALS: [preset, x, z, yaw_deg, size_x, size_z]
## No randomness without a fixed seed: the same build always gives the same zone (the check prints a checksum).

const KeepOut := preload("res://levels/tithelands/overhaul/keep_out.gd")
const Ribbons := preload("res://levels/tithelands/overhaul/ground_ribbons.gd")
const DATA := [
	preload("res://levels/tithelands/overhaul/dressing_spawn.gd"),
	preload("res://levels/tithelands/overhaul/dressing_village.gd"),
	preload("res://levels/tithelands/overhaul/dressing_camp.gd"),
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

var _index := 0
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
		if not solid:
			for b in n.find_children("*", "CollisionObject3D", true, false):
				b.free()
		var yaw := deg_to_rad(float(it[3]) + turn)
		var tilt: Vector3 = opts.get("tilt", Vector3.ZERO)
		var basis := Basis(Vector3.UP, yaw) * Basis.from_euler(tilt * (PI / 180.0))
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
		var want_shadow: bool = opts.get("shadow", tall > 1.0)
		for gi in n.find_children("*", "GeometryInstance3D", true, false):
			(gi as GeometryInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if want_shadow else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		instance_count += 1
		if solid:
			solid_count += 1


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
		if not _debris_ok(x, z, maxf(aabb.size.x, aabb.size.z) * sc * 0.8, aabb.size.y * sc, y):
			continue
		# One MultiMesh per source, two variants and a 64 m cell for the whole zone (few draw calls).
		var key := "%s|%d|%d|%d" % [source, floori(x / 128.0), floori(z / 128.0), (int(s[4]) % 2 if source.begins_with("plant:") else 0)]
		if not _dbatch.has(key):
			_dbatch[key] = []
		_dbatch[key].append(Transform3D(Basis(Vector3.UP, s[3]).scaled(Vector3.ONE * sc), Vector3(x, y - sink, z)))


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
		mmi.visibility_range_end = 55.0
		mmi.visibility_range_end_margin = 10.0
		mmi.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_SELF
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
