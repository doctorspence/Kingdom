extends "res://game/world/mouth/mouth_part.gd"
## The floor before the mouth: a painted sheet laid on the terrain (stony earth, the trodden track from Mill Lane with a
## branch off along the cliff foot, a mud patch), loose stones, splinters and straw, roots, dry grass, weeds and brush.
## Ground textures, boulders, roots and bushes are Poly Haven scans (CC0, assets/CREDITS.md); tools/gullet_mouth/ground_stones.py
## makes the light game meshes.

const DIR := "res://assets/quarry_mouth/ground/"
const PH := "res://assets/quarry_mouth/polyhaven/"
const SHEET := preload("res://game/world/mouth/ground.gdshader")
const STONE := preload("res://game/world/mouth/ground_stone.gdshader")
const PLANT := preload("res://game/world/mouth/ground_plant.gdshader")
const SCAN := preload("res://game/world/mouth/ground_scan.gdshader")

# the trodden ways, local x, z
const TRACK := [Vector2(0.6, 35.0), Vector2(0.2, 27.0), Vector2(-1.2, 20.0), Vector2(-0.9, 14.0), Vector2(0.5, 9.0), Vector2(0.3, 4.5), Vector2(0.0, 0.0)]
const BRANCH := [Vector2(0.3, 6.5), Vector2(2.4, 4.6), Vector2(5.0, 3.9), Vector2(8.0, 4.4), Vector2(11.0, 4.8), Vector2(14.5, 4.4), Vector2(19.0, 5.5)]
const MUD := [Vector3(-1.8, 10.9, 1.2), Vector3(-0.9, 12.0, 0.8), Vector3(2.0, 5.6, 0.6), Vector3(-3.0, 13.5, 0.7)]   # x, z, radius

var _rng := RandomNumberGenerator.new()
var _noise := FastNoiseLite.new()
var _big: Array = []   # [x, z, radius] of the boulders, for the plants to crowd round
var _feet := PackedFloat32Array()   # how far out the rock's foot comes, every half metre of x from -15


func build() -> void:
	if "noground" in OS.get_cmdline_user_args(): return
	_rng.seed = 2912
	_noise.seed = 41
	_noise.frequency = 1.0
	_find_foot()
	_sheet()
	_bedrock()
	_stones()
	_litter()
	_roots()
	_plants()
	if "stats" in OS.get_cmdline_user_args():
		var tris := 0
		var by := {}
		for c: Node in get_children():
			var mm := c as MultiMeshInstance3D
			var m: Mesh = mm.multimesh.mesh if mm else ((c as MeshInstance3D).mesh if c is MeshInstance3D else null)
			if m:
				var n := m.get_faces().size() / 3 * (mm.multimesh.instance_count if mm else 1)
				tris += n
				var kind := "sheet" if not mm else ("stones" if m is ArrayMesh and m.resource_path.ends_with(".obj") else "plants+litter")
				by[kind] = int(by.get(kind, 0)) + n
		print("ground part: %d triangles, %d draw nodes %s" % [tris, get_child_count(), by])


# ---- Where things are -------------------------------------------------------------------------

## Read the rock's foot from the crag's own collision (the Cliff part is built before this one).
func _find_foot() -> void:
	_feet.resize(65)
	_feet.fill(-9.0)
	var cliff := get_parent().get_node_or_null("Cliff") if get_parent() else null
	var faces = cliff.get(&"_faces") if cliff else null
	if faces is PackedVector3Array:
		for v: Vector3 in faces:
			var i := roundi((v.x + 15.0) * 2.0)
			if i >= 0 and i < _feet.size() and v.z < 3.2 and v.z > _feet[i] and absf(v.y - ground(v.x, v.z) - 0.25) < 0.55:
				_feet[i] = v.z
	for i in _feet.size():
		if _feet[i] < -1.0:
			_feet[i] = 1.0


func _foot(x: float) -> float:
	var f := clampf((x + 15.0) * 2.0, 0.0, 63.0)
	var i := int(f)
	return lerpf(_feet[i], _feet[i + 1], f - i)

func _n(x: float, z: float, f: float) -> float:
	return _noise.get_noise_2d(x * f, z * f)


static func _dist(line: Array, p: Vector2) -> float:
	var best := INF
	for i in line.size() - 1:
		var a: Vector2 = line[i]
		var ab: Vector2 = line[i + 1] - a
		var t := clampf((p - a).dot(ab) / ab.length_squared(), 0.0, 1.0)
		best = minf(best, p.distance_squared_to(a + ab * t))
	return sqrt(best)


## 0 off the track .. 1 in its middle.
func _track(x: float, z: float) -> float:
	var p := Vector2(x, z)
	var wob := _n(x, z, 0.45) * 0.7 + _n(x + 50.0, z, 1.6) * 0.25
	var half := lerpf(1.9, 1.35, smoothstep(3.0, 10.0, z))
	var a := 1.0 - smoothstep(half * 0.55, half * 1.35, _dist(TRACK, p) + wob)
	var b := 1.0 - smoothstep(0.4, 1.35, _dist(BRANCH, p) + wob)
	return maxf(a, b)


func _mud(x: float, z: float) -> float:
	var m := 0.0
	for c: Vector3 in MUD:
		m = maxf(m, 1.0 - smoothstep(c.z * 0.4, c.z * 1.5, Vector2(x - c.x, z - c.y).length() + _n(x, z, 0.9) * 0.6))
	return m


## How much of the sheet is here: the yard, and a narrow way out along the track.
func _cover(x: float, z: float) -> float:
	var wob := _n(x + 9.0, z, 0.22) * 2.2
	var yard := (1.0 - smoothstep(11.5, 15.5, absf(x - 1.0) + wob)) * (1.0 - smoothstep(13.0, 19.0, z + wob))
	var way := (1.0 - smoothstep(1.2, 4.0, _dist(TRACK, Vector2(x, z)) + wob * 0.4)) * (1.0 - smoothstep(30.0, 35.0, z))
	return clampf(maxf(yard, way), 0.0, 1.0)


func _flat(x: float, z: float) -> bool:
	var h := ground(x, z)
	return h > -0.6 and h < 0.8 and absf(ground(x + 0.4, z) - h) < 0.22 and absf(ground(x, z + 0.4) - h) < 0.22 \
		and absf(ground(x - 0.4, z) - h) < 0.22 and absf(ground(x, z - 0.4) - h) < 0.22


## The sheet's own surface: gentle rises and hollows, 1 to 8 cm over the terrain off the track, 1 to 4 on it.
func _top(x: float, z: float) -> float:
	var t := _track(x, z)
	var rut := (1.0 - smoothstep(0.1, 0.35, absf(_dist(TRACK, Vector2(x, z)) - 0.75))) * smoothstep(3.0, 7.0, z)
	var off := 0.042 + _n(x, z, 0.45) * 0.055 + _n(x, z, 1.9) * 0.022 + _n(x, z, 6.0) * 0.01
	var on := 0.022 + _n(x, z, 1.9) * 0.012 + _n(x, z, 6.0) * 0.008 - rut * 0.012
	return ground(x, z) + clampf(lerpf(off, on, t), 0.011, lerpf(0.079, 0.039, t))


# ---- The sheet --------------------------------------------------------------------------------

static func _ph(name: String, map: String) -> Texture2D:
	return load(PH + "%s/%s_%s.jpg" % [name, name, map]) as Texture2D


func _sheet() -> void:
	var xs := PackedFloat32Array()
	var zs := PackedFloat32Array()
	var x := -15.0
	while x <= 17.0:
		xs.append(x)
		x += 0.25
	var z := -0.05
	while z < 35.0:
		zs.append(z)
		z += 0.25 if z < 17.0 else 0.7
	var nx := xs.size()
	var verts := PackedVector3Array()
	var cols := PackedColorArray()
	var fans := PackedVector2Array()
	fans.resize(nx * zs.size())
	verts.resize(nx * zs.size())
	cols.resize(nx * zs.size())
	for j in zs.size():
		for i in nx:
			var px := xs[i]
			var pz := zs[j]
			var k := j * nx + i
			var a := _cover(px, pz)
			if a <= 0.0 or not _flat(px, pz):
				verts[k] = Vector3(px, ground(px, pz) + 0.008, pz)
				cols[k] = Color(0, 0, 0, 0)
				continue
			var foot := (1.0 - smoothstep(0.1, 1.7, pz - _foot(px) + _n(px, pz, 0.8) * 0.9)) * smoothstep(1.7, 3.0, absf(px))
			var cart := 1.0 - smoothstep(1.0, 2.8, Vector2((px + 5.4) * 0.8, (pz - 8.2) * 0.6).length())
			var hollow := smoothstep(0.05, -0.35, _n(px, pz, 0.45))
			# gravel slid down against the rock in fans; fine gravel along the track's edges and in patches
			var fan := (1.0 - smoothstep(0.3, 1.7, pz - _foot(px) + _n(px, pz, 1.3) * 0.8)) * smoothstep(1.7, 2.6, absf(px)) * smoothstep(-0.15, 0.2, _n(px, 3.0, 0.55))
			var edge_t := _track(px, pz)
			var fine := maxf(edge_t * (1.0 - edge_t) * 3.2, smoothstep(0.0, 0.35, _n(px + 70.0, pz, 0.35)))
			fans[k] = Vector2(clampf(fan, 0.0, 1.0), clampf(maxf(fine, cart * 0.8), 0.0, 1.0))
			verts[k] = Vector3(px, _top(px, pz), pz)
			cols[k] = Color(_track(px, pz), _mud(px, pz), maxf(maxf(foot * 0.6, cart * 0.5), hollow * 0.4), a)
	var solid_i := PackedInt32Array()
	var edge_i := PackedInt32Array()
	var normals := PackedVector3Array()
	normals.resize(verts.size())
	for j in zs.size() - 1:
		for i in nx - 1:
			var a := j * nx + i
			var q := [a, a + 1, a + nx + 1, a + nx]
			var lo := 1.0
			var hi := 0.0
			for v: int in q:
				lo = minf(lo, cols[v].a)
				hi = maxf(hi, cols[v].a)
			var nrm := (verts[a + nx + 1] - verts[a]).cross(verts[a + 1] - verts[a + nx])
			if nrm.y < 0.0:
				nrm = -nrm
			for v: int in q:
				normals[v] += nrm
			if hi <= 0.0:
				continue
			var tri := [q[0], q[1], q[2], q[0], q[2], q[3]]
			if lo >= 0.99:
				solid_i.append_array(tri)
			else:
				edge_i.append_array(tri)
	for i in normals.size():
		normals[i] = normals[i].normalized()
	var edge := Shader.new()
	edge.code = SHEET.code.replace("//EDGE ", "")
	for pair in [[solid_i, SHEET], [edge_i, edge]]:
		var arr: Array = []
		arr.resize(Mesh.ARRAY_MAX)
		arr[Mesh.ARRAY_VERTEX] = verts
		arr[Mesh.ARRAY_NORMAL] = normals
		arr[Mesh.ARRAY_COLOR] = cols
		arr[Mesh.ARRAY_TEX_UV] = fans
		arr[Mesh.ARRAY_INDEX] = pair[0]
		var m := ArrayMesh.new()
		m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
		var mat := ShaderMaterial.new()
		mat.shader = pair[1]
		for l: Array in [["earth", "rocks_ground_02"], ["grit", "rock_ground_02"], ["trail", "rocky_trail"], ["mud", "brown_mud_03"]]:
			mat.set_shader_parameter(l[0] + "_c", _ph(l[1], "diff"))
			mat.set_shader_parameter(l[0] + "_n", _ph(l[1], "nor"))
			mat.set_shader_parameter(l[0] + "_h", _ph(l[1], "disp"))
		mat.set_shader_parameter(&"earth_a", _ph("rocks_ground_02", "arm"))
		put(m, Transform3D.IDENTITY, mat, 90.0, false)


# ---- Stones -----------------------------------------------------------------------------------

## Copies with a tint each (in the instance colour and custom data).
func _scatter(m: Mesh, xfs: Array, tints: PackedColorArray, mat: Material, reach: float, shadow: bool) -> void:
	if xfs.is_empty():
		return
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_custom_data = true
	mm.mesh = m
	mm.instance_count = xfs.size()
	for i in xfs.size():
		mm.set_instance_transform(i, xfs[i])
		mm.set_instance_custom_data(i, tints[i])
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = mm
	mi.material_override = mat
	mi.visibility_range_end = reach
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if shadow else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)


## A random spot where loose things gather: in fans against the rock's foot, the track's edges, round the cart, or anywhere.
func _spot() -> Vector2:
	var r := _rng.randf()
	if r < 0.26:
		var side := -1.0 if _rng.randf() < 0.5 else 1.0
		var x := side * _rng.randf_range(1.8, 13.5)
		if _rng.randf() < 0.5:   # heaped in fans where it has slid down
			var fans := [-10.4, -7.1, -3.0, 2.9, 6.3, 9.2, 12.4]
			x = float(fans[_rng.randi() % fans.size()]) + _rng.randfn(0.0, 0.6)
		return Vector2(x, _foot(x) + absf(_rng.randfn(0.0, 0.65)) - 0.1)
	if r < 0.45:   # the track's edges
		var line: Array = TRACK if _rng.randf() < 0.7 else BRANCH
		var i := _rng.randi_range(2 if line == TRACK else 0, line.size() - 2)
		var p: Vector2 = (line[i] as Vector2).lerp(line[i + 1], _rng.randf())
		var across: Vector2 = ((line[i + 1] - line[i]) as Vector2).normalized().orthogonal()
		return p + across * (1.0 if _rng.randf() < 0.5 else -1.0) * (1.25 + _rng.randfn(0.0, 0.45))
	if r < 0.55:   # round the cart and crates
		return Vector2(-4.6, 9.0) + Vector2(_rng.randfn(0.0, 1.6), _rng.randfn(0.0, 2.0))
	if r < 0.84:   # the near ground, where you look down on it
		return Vector2(_rng.randf_range(-5.0, 7.0), _rng.randf_range(7.0, 15.5))
	return Vector2(_rng.randf_range(-13.0, 15.0), _rng.randf_range(0.4, 19.0))


func _tone() -> Color:
	var c: Color = [Color(0.2, 0.175, 0.14), Color(0.27, 0.235, 0.185), Color(0.14, 0.125, 0.105), Color(0.34, 0.305, 0.245), Color(0.22, 0.165, 0.11)][_rng.randi_range(0, 4)]
	return c * _rng.randf_range(1.0, 1.5)


func _scan_mat(albedo: String, gain: float, nor := "_nor", tail := "") -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = SCAN
	m.set_shader_parameter(&"albedo", load(albedo + "_diff" + tail + ".jpg"))
	m.set_shader_parameter(&"normal_map", load(albedo + nor + tail + ".jpg"))
	m.set_shader_parameter(&"arm", load(albedo + "_arm" + tail + ".jpg"))
	m.set_shader_parameter(&"gain", gain)
	return m


func _stones() -> void:
	var meshes: Array[Mesh] = []
	for k: String in ["a", "b", "c", "d", "e"]:
		meshes.append(load(DIR + "rubble_%s.obj" % k) as Mesh)
	var mat := ShaderMaterial.new()
	mat.shader = STONE
	mat.set_shader_parameter(&"grain", _ph("rock_face_03", "diff"))
	mat.set_shader_parameter(&"relief", _ph("rock_face_03", "nor"))
	var lists := {}   # [shape, size class] -> [transforms, tints]
	# class, how many, smallest, largest (m), shapes
	# the last number: 1 = only across the front (x -5..4, z 8..16), where picture 1 is thick with broken stone
	for cls: Array in [[0, 1250, 0.03, 0.11, [0, 1]], [1, 750, 0.1, 0.25, [0, 1, 2, 3]], [2, 180, 0.22, 0.45, [2, 3, 4]],
			[0, 420, 0.04, 0.11, [0, 1], 1], [1, 190, 0.1, 0.3, [0, 1, 2, 3], 1]]:
		var made := 0
		var tries := 0
		while made < int(cls[1]) and tries < int(cls[1]) * 4:
			tries += 1
			var p := Vector2(_rng.randf_range(-5.0, 4.0), _rng.randf_range(8.0, 16.0)) if cls.size() > 5 else _spot()
			if p.y < 0.35 or (absf(p.x) < 1.75 and p.y < 1.4) or not _flat(p.x, p.y):
				continue
			var t := _track(p.x, p.y)
			if t > 0.4 and (int(cls[0]) == 2 or _rng.randf() < ((0.6 if cls.size() > 5 else 0.82) if int(cls[0]) == 1 else 0.45)):
				continue
			var s := lerpf(cls[2], cls[3], pow(_rng.randf(), 1.7))
			if absf(p.x) < 2.6 and s > (0.3 if cls.size() > 5 else 0.2):
				continue
			var shape: int = (cls[4] as Array)[_rng.randi() % (cls[4] as Array).size()]
			var basis := Basis.from_euler(Vector3(_rng.randf_range(-0.35, 0.35), _rng.randf() * TAU, _rng.randf_range(-0.35, 0.35)))
			basis = basis.scaled_local(Vector3(s * _rng.randf_range(0.85, 1.2), s * _rng.randf_range(0.8, 1.25), s * _rng.randf_range(0.8, 1.2)))
			var key := Vector2i(shape, int(cls[0]))
			if not lists.has(key):
				lists[key] = [[], PackedColorArray()]
			lists[key][0].append(Transform3D(basis, Vector3(p.x, _top(p.x, p.y) + s * 0.08, p.y)))
			lists[key][1].append(_tone() * 1.6)
			made += 1
	for key: Vector2i in lists:
		_colored(meshes[key.x], lists[key][0], lists[key][1], mat, [30.0, 55.0, 90.0][key.y], key.y > 0)
	_boulders()


## Bedrock showing through: broad, flat, broken slabs that stand only a few centimetres out of the earth.
func _bedrock() -> void:
	var mat := _scan_mat(PH + "boulder_01/boulder_01", 0.95)
	mat.set_shader_parameter(&"foot", 0.02)
	var mesh := load(DIR + "scan_c.obj") as Mesh
	var high := mesh.get_aabb().end.y
	var xfs: Array = []
	var tints := PackedColorArray()
	# x, z, broad
	for c: Array in [[3.6, 11.9, 1.5], [4.5, 11.3, 0.9], [2.9, 12.6, 0.7], [-1.9, 14.2, 1.1], [-2.7, 13.7, 0.6], [6.4, 11.6, 1.2],
			[-3.2, 2.0, 1.4], [-6.4, 1.7, 1.9], [3.4, 1.9, 1.1], [8.3, 2.1, 2.0], [9.6, 2.8, 1.0], [-10.2, 3.2, 1.6], [2.4, 7.7, 0.8], [11.6, 7.0, 1.3]]:
		for i in 3:
			var x: float = c[0] + (_rng.randf_range(-0.6, 0.6) if i > 0 else 0.0) * float(c[2])
			var z: float = c[1] + (_rng.randf_range(-0.45, 0.45) if i > 0 else 0.0) * float(c[2])
			if c[1] < 3.0:
				z = _foot(x) + _rng.randf_range(0.0, 0.5)
			if not _flat(x, z) or (absf(x) < 1.75 and z < 3.0):
				continue
			var s: float = c[2] * (1.0 if i == 0 else 0.55)
			var tall := 0.3
			var b := Basis(Vector3.UP, _rng.randf() * TAU).scaled_local(Vector3(s, tall, s * _rng.randf_range(0.6, 0.85)))
			xfs.append(Transform3D(b, Vector3(x, _top(x, z) - high * tall + _rng.randf_range(0.02, 0.045), z)))
			var v := _rng.randf_range(0.8, 1.15)
			tints.append(Color(v, v, v))
	_colored(mesh, xfs, tints, mat, 60.0, false)


## The same, but the tint goes to the instance colour (the stone shader reads COLOR).
func _colored(m: Mesh, xfs: Array, tints: PackedColorArray, mat: Material, reach: float, shadow: bool) -> void:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.mesh = m
	mm.instance_count = xfs.size()
	for i in xfs.size():
		mm.set_instance_transform(i, xfs[i])
		mm.set_instance_color(i, tints[i])
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = mm
	mi.material_override = mat
	mi.visibility_range_end = reach
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if shadow else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)


## The few stones big enough to bump into (over 0.4 m), half buried, each with a shape true to it.
func _boulders() -> void:
	var mesh := load(DIR + "scan_c.obj") as Mesh
	var xfs: Array = []
	var tints := PackedColorArray()
	# x, z, width
	for b: Array in [[9.4, 9.4, 1.2], [10.3, 11.8, 0.9], [8.3, 12.3, 0.65], [12.6, 7.6, 0.75], [13.2, 10.6, 0.6],
			[-9.8, 4.6, 0.8], [-10.6, 9.8, 0.6], [-9.0, 12.6, 0.5]]:
		var x: float = b[0]
		var z: float = b[1]
		var s: float = b[2]
		if not free_of_ways(x, z, s * 0.6) or not _flat(x, z):
			continue
		var xf := Transform3D(Basis(Vector3.UP, _rng.randf() * TAU).scaled_local(Vector3(s, s * 0.95, s)), Vector3(x, ground(x, z) + s * 0.08, z))
		xfs.append(xf)
		var v := _rng.randf_range(0.85, 1.15)
		tints.append(Color(v, v, v))
		var pts := PackedVector3Array()
		for p: Vector3 in mesh.get_faces():
			pts.append(xf * p)
		var sh := ConvexPolygonShape3D.new()
		sh.points = pts
		_shape(sh, Transform3D.IDENTITY)
		_big.append(Vector3(x, z, s * 0.45))
	var mat := _scan_mat(PH + "boulder_01/boulder_01", 1.1)
	mat.set_shader_parameter(&"foot", 0.12)
	_colored(mesh, xfs, tints, mat, 90.0, true)


# ---- Splinters, straw and roots ---------------------------------------------------------------

func _litter() -> void:
	for kind in 2:
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		if kind == 0:   # a splinter: a long three-sided sliver, 1 m, bent a little
			var rows := [[Vector3(-0.5, 0, 0), 0.008], [Vector3(-0.05, 0, 0.04), 0.03], [Vector3(0.5, 0, -0.01), 0.004]]
			for i in 2:
				for k in 3:
					var a0 := TAU * k / 3.0 + PI / 6.0
					var a1 := TAU * (k + 1) / 3.0 + PI / 6.0
					var p: Array = []
					for q: Array in [[i, a0], [i, a1], [i + 1, a1], [i + 1, a0]]:
						p.append((rows[q[0]][0] as Vector3) + Vector3(0, sin(q[1]), cos(q[1])) * float(rows[q[0]][1]))
					for v: int in [0, 2, 1, 0, 3, 2]:
						st.set_color(Color(1, 1, 1, 0))
						st.add_vertex(p[v])
		else:   # straw: a few flat stalks lying across each other
			for i in 5:
				var c := Vector3(_rng.randf_range(-0.3, 0.3), i * 0.004, _rng.randf_range(-0.3, 0.3))
				var d := Vector3(1, 0, 0).rotated(Vector3.UP, _rng.randf_range(-0.9, 0.9)) * _rng.randf_range(0.25, 0.55)
				var w := d.cross(Vector3.UP).normalized() * 0.011
				for v: Vector3 in [c - d - w, c - d + w, c + d]:
					st.set_color(Color(1, 1, 1, 0))
					st.add_vertex(v)
		st.generate_normals()
		var xfs: Array = []
		var tints := PackedColorArray()
		var want := 650 if kind == 0 else 130
		while xfs.size() < want:
			var p := _spot()
			if p.y < 0.6 or not _flat(p.x, p.y):
				continue
			var s := _rng.randf_range(0.12, 0.42) if kind == 0 else _rng.randf_range(0.25, 0.55)
			var b := Basis.from_euler(Vector3(0, _rng.randf() * TAU, _rng.randf_range(-0.07, 0.07))).scaled_local(Vector3(s, s, s))
			xfs.append(Transform3D(b, Vector3(p.x, _top(p.x, p.y) + 0.008, p.y)))
			var c: Color = Color(0.2, 0.13, 0.075) if kind == 0 else Color(0.25, 0.19, 0.1)
			tints.append(c * _rng.randf_range(0.6, 1.35))
		# the mesh is white, the tint does it all
		var mat := ShaderMaterial.new()
		mat.shader = PLANT
		mat.set_shader_parameter(&"sway", 0.0)
		_scatter(st.commit(), xfs, tints, mat, 30.0, false)


## A few old roots, thick as a forearm and half buried, running in from the lower right of the first view.
func _roots() -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_smooth_group(0)
	# the root's course (x, z) and its radius at the thick end
	var runs: Array = [
		[[Vector2(6.4, 13.4), Vector2(4.6, 11.9), Vector2(3.1, 11.6), Vector2(1.9, 10.4), Vector2(1.5, 9.3)], 0.105],
		[[Vector2(6.2, 12.0), Vector2(4.7, 10.3), Vector2(3.6, 10.1), Vector2(2.9, 8.8)], 0.085],
		[[Vector2(5.2, 14.2), Vector2(3.6, 13.1), Vector2(2.2, 13.0), Vector2(0.9, 12.0)], 0.07],
		[[Vector2(3.1, 11.6), Vector2(2.9, 12.2), Vector2(1.8, 12.1)], 0.05]]
	for run: Array in runs:
		var c: Array = run[0]
		var line: Array[Vector2] = []
		for i in c.size() - 1:
			for k in 7:
				var a: Vector2 = c[maxi(i - 1, 0)]
				var d: Vector2 = c[mini(i + 2, c.size() - 1)]
				line.append((c[i] as Vector2).cubic_interpolate(c[i + 1], a, d, k / 7.0))
		line.append(c[c.size() - 1])
		var prev := PackedVector3Array()
		for i in line.size():
			var t := float(i) / (line.size() - 1)
			var dirn := (line[mini(i + 1, line.size() - 1)] - line[maxi(i - 1, 0)]).normalized()
			var side := Vector3(-dirn.y, 0, dirn.x)
			var p := line[i] + Vector2(side.x, side.z) * _n(t * 17.0, run[1] * 70.0, 0.9) * 0.3
			var r: float = run[1] * (1.0 - 0.72 * t) * (1.0 + _n(t * 14.0, run[1] * 40.0, 0.8) * 0.5)
			# half in the earth, dipping under here and there, both ends gone into it
			var y := ground(p.x, p.y) + 0.035 + r * _n(t * 7.0, run[1] * 90.0, 0.7) * 1.1 - pow(absf(t - 0.5) * 2.0, 8.0) * r * 2.0
			var ring := PackedVector3Array()
			for k in 8:
				var an := TAU * k / 8.0
				ring.append(Vector3(p.x, y, p.y) + (side * cos(an) * 1.15 + Vector3.UP * sin(an) * 0.85) * r * (1.0 + 0.65 * _n(k * 3.0, t * 11.0 + run[1] * 30.0, 0.8)))
			if i > 0:
				for k in 8:
					var q := [prev[k], prev[(k + 1) % 8], ring[(k + 1) % 8], ring[k]]
					var shade := 0.8 + 0.4 * absf(_n(k * 9.0, i * 0.2 + run[1] * 20.0, 0.9)) + 0.12 * (k % 2)
					for v: int in [0, 1, 2, 0, 2, 3]:
						# dirt up the sides, the worn top a little paler
						var low := clampf((q[v].y - ground(q[v].x, q[v].z)) / 0.11, 0.0, 1.0)
						st.set_color(Color(0.1, 0.08, 0.062).lerp(Color(0.27, 0.2, 0.14), low) * shade)
						st.add_vertex(q[v])
			prev = ring
	st.generate_normals()
	st.index()
	var m := StandardMaterial3D.new()
	m.vertex_color_use_as_albedo = true
	m.roughness = 0.93
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.normal_enabled = true
	m.albedo_texture = _ph("rough_wood", "diff")
	m.normal_texture = _ph("rough_wood", "nor")
	m.uv1_triplanar = true
	m.uv1_scale = Vector3.ONE * 1.6
	m.normal_scale = 2.0
	put(st.commit(), Transform3D.IDENTITY, m, 50.0, true)


# ---- Plants -----------------------------------------------------------------------------------

func _tri(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, ca: Color, cb: Color, cc: Color) -> void:
	for v: Array in [[a, ca], [b, cb], [c, cc]]:
		st.set_color(v[1])
		st.add_vertex(v[0])


## A bending blade from `root`, leaning out. Alpha of the colour: how much the wind moves it.
func _blade(st: SurfaceTool, root: Vector3, out: Vector3, h: float, lean: float, half: float, low: Color, high: Color) -> void:
	var side := out.cross(Vector3.UP).normalized().rotated(Vector3.UP, _rng.randf_range(-1.2, 1.2)) * half
	var mid := root + out * lean * 0.35 + Vector3.UP * h * 0.62
	var tip := root + out * lean + Vector3.UP * h * _rng.randf_range(0.7, 1.0)
	var c0 := Color(low, 0.0)
	var c1 := Color(low.lerp(high, 0.6), 0.4)
	var c2 := Color(high, 1.0)
	_tri(st, root - side, root + side, mid + side * 0.7, c0, c0, c1)
	_tri(st, root - side, mid + side * 0.7, mid - side * 0.7, c0, c1, c1)
	_tri(st, mid - side * 0.7, mid + side * 0.7, tip, c1, c1, c2)


## A leaf: a pointed shape of four faces, folded along its middle.
func _leaf(st: SurfaceTool, base: Vector3, dir: Vector3, length: float, width: float, col: Color) -> void:
	var side := dir.cross(Vector3.UP).normalized() * width
	var mid := base + dir * length * 0.5 + Vector3.UP * length * 0.06
	var tip := base + dir * length - Vector3.UP * length * 0.08
	var c0 := Color(col * 0.6, 0.15)
	var c1 := Color(col, 0.35)
	var c2 := Color(col * 1.25, 0.6)
	_tri(st, base, mid + side + Vector3.UP * width * 0.4, mid, c0, c1, c1)
	_tri(st, base, mid, mid - side + Vector3.UP * width * 0.4, c0, c1, c1)
	_tri(st, mid, mid + side + Vector3.UP * width * 0.4, tip, c1, c1, c2)
	_tri(st, mid, tip, mid - side + Vector3.UP * width * 0.4, c1, c2, c1)


func _out(a: float) -> Vector3:
	return Vector3(cos(a), 0.0, sin(a))


func _plant(kind: String, seed_value: int) -> ArrayMesh:
	_rng.seed = seed_value
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	match kind:
		"dry", "green":
			var dry := kind == "dry"
			for i in (28 if dry else 20):
				var a := _rng.randf() * TAU
				var root := _out(a) * absf(_rng.randfn(0.0, 0.08))
				var h := _rng.randf_range(0.18, 0.55) if dry else _rng.randf_range(0.1, 0.3)
				var high := Color(0.31, 0.22, 0.11).lerp(Color(0.18, 0.11, 0.055), _rng.randf()) if dry else Color(0.2, 0.23, 0.1).lerp(Color(0.3, 0.29, 0.13), _rng.randf())
				_blade(st, root, _out(a), h, _rng.randf_range(0.05, 0.3), _rng.randf_range(0.008, 0.013), high * 0.35, high)
		"weed":   # broad low leaves
			for i in 18:
				var a := _rng.randf() * TAU
				var base := _out(a) * _rng.randf_range(0.0, 0.14) + Vector3.UP * _rng.randf_range(0.02, 0.16)
				var col := Color(0.11, 0.17, 0.075).lerp(Color(0.21, 0.25, 0.11), _rng.randf())
				_leaf(st, base, (_out(a) + Vector3.UP * _rng.randf_range(0.0, 0.6)).normalized(), _rng.randf_range(0.08, 0.17), _rng.randf_range(0.022, 0.045), col)
				_blade(st, Vector3.ZERO, _out(a), base.y + 0.02, base.length() * 0.6, 0.004, Color(0.08, 0.09, 0.04), col)
		"fern":   # sprays of small leaflets
			for i in 7:
				var a := TAU * i / 7.0 + _rng.randf_range(-0.3, 0.3)
				var h := _rng.randf_range(0.14, 0.34)
				var reach := _rng.randf_range(0.2, 0.38)
				var col := Color(0.09, 0.15, 0.08).lerp(Color(0.18, 0.22, 0.09), _rng.randf())
				var last := Vector3.ZERO
				for k in range(1, 5):
					var t := k / 4.0
					var p := _out(a) * reach * t + Vector3.UP * h * sin(t * 2.2)
					_blade_stalk(st, last, p, 0.004, Color(col * 0.5, t * 0.4), Color(col * 0.6, t * 0.6))
					for s: float in [-1.0, 1.0]:
						_leaf(st, p, (_out(a + s * 1.1) + Vector3.UP * 0.15).normalized(), 0.11 * (1.15 - t * 0.6), 0.024, col)
					last = p
		"brush":   # a twiggy dead bush, grey-brown
			for i in 7:
				var a := _rng.randf() * TAU
				var p := _out(a) * _rng.randf_range(0.0, 0.08)
				var d := (_out(a) * _rng.randf_range(0.15, 0.7) + Vector3.UP).normalized()
				var col := Color(0.22, 0.15, 0.09).lerp(Color(0.36, 0.27, 0.16), _rng.randf())
				for k in 3:
					var q := p + d * _rng.randf_range(0.11, 0.22)
					_blade_stalk(st, p, q, 0.01 - k * 0.0025, Color(col * 0.6, k * 0.25), Color(col, k * 0.25 + 0.25))
					var e := p.lerp(q, _rng.randf())
					var tip := e + (d + Vector3(_rng.randf_range(-1, 1), _rng.randf_range(-0.3, 0.8), _rng.randf_range(-1, 1))).normalized() * _rng.randf_range(0.08, 0.17)
					_blade_stalk(st, e, tip, 0.004, Color(col, 0.6), Color(col * 1.3, 1.0))
					_blade(st, q, _out(_rng.randf() * TAU), 0.1, 0.05, 0.004, col, col * 1.3)
					p = q
					d = (d + Vector3(_rng.randf_range(-0.35, 0.35), _rng.randf_range(-0.1, 0.3), _rng.randf_range(-0.35, 0.35))).normalized()
	st.generate_normals()
	st.index()
	return st.commit()


## A thin twig from a to b (two crossed slivers, pointed).
func _blade_stalk(st: SurfaceTool, a: Vector3, b: Vector3, half: float, ca: Color, cb: Color) -> void:
	var d := (b - a).normalized()
	var s := d.cross(Vector3.UP if absf(d.y) < 0.9 else Vector3.RIGHT).normalized() * half
	for side: Vector3 in [s, s.rotated(d, PI * 0.5)]:
		_tri(st, a - side, a + side, b + side * 0.4, ca, ca, cb)
		_tri(st, a - side, b + side * 0.4, b - side * 0.4, ca, cb, cb)


## Nothing grows in the track, the doorway, through the cart, the crates, the barrel or the fire.
func _may_grow(x: float, z: float) -> bool:
	if z < _foot(x) - 0.05 or (absf(x) < 1.8 and z < 3.5) or not _flat(x, z):
		return false
	var cart := Vector2(x + 5.55, z - 7.75).rotated(deg_to_rad(-15.0))
	if absf(cart.x) < 1.35 and cart.y > -2.0 and cart.y < 2.9:
		return false
	for c: Vector3 in [Vector3(-4.3, 6.2, 1.1), Vector3(-4.2, 8.6, 0.65), Vector3(4.6, 7.4, 0.8)]:
		if Vector2(x - c.x, z - c.y).length() < c.z:
			return false
	return _track(x, z) < 0.12


func _plants() -> void:
	var meshes := {}
	for kind: String in ["dry", "green", "weed", "fern", "brush"]:
		for v in 2:
			meshes[kind + str(v)] = _plant(kind, hash(kind) + v * 71)
	_rng.seed = 771
	# x, z (below 0: metres out from the rock's foot), spread x, spread z, how many, share of each (dry, green, weed, fern, brush)
	var beds: Array = [
		[-2.7, -0.25, 0.4, 0.3, 14, [6, 2, 1, 0, 1]], [2.7, -0.25, 0.4, 0.3, 18, [6, 2, 1, 1, 1]],   # by the door
		[4.6, -0.5, 1.4, 0.5, 30, [8, 1, 0, 0, 1]], [8.0, -0.6, 2.2, 0.7, 40, [8, 1, 0, 0, 1]], [11.5, -0.9, 2.0, 1.0, 30, [8, 1, 0, 0, 1]],
		[-6.0, -0.5, 2.0, 0.6, 26, [8, 1, 0, 0, 1]], [8.0, 4.0, 2.6, 1.0, 26, [8, 1, 0, 0, 1]], [11.0, 7.0, 2.2, 2.2, 36, [8, 1, 0, 0, 1]],
		[-4.3, -0.3, 0.7, 0.3, 18, [4, 2, 2, 1, 2]], [-8.0, -0.35, 1.1, 0.35, 26, [4, 2, 1, 1, 3]], [-11.8, -0.4, 0.8, 0.5, 18, [4, 1, 1, 0, 3]],
		[5.4, -0.3, 0.8, 0.3, 22, [3, 3, 2, 2, 2]], [8.8, -0.35, 1.0, 0.35, 26, [3, 2, 2, 1, 3]], [12.4, -0.4, 0.9, 0.5, 20, [4, 2, 1, 0, 3]],
		[5.6, 8.4, 0.8, 0.9, 40, [1, 4, 4, 4, 0]], [6.4, 10.0, 1.2, 1.2, 28, [5, 3, 2, 1, 1]], [3.2, 7.4, 0.6, 0.8, 22, [1, 4, 4, 2, 0]],   # the green patch right of the track
		[5.9, 9.2, 0.45, 0.5, 26, [2, 4, 4, 3, 2]], [7.4, 10.8, 0.5, 0.5, 26, [3, 3, 4, 3, 2]], [6.2, 7.8, 0.45, 0.4, 16, [4, 2, 2, 1, 3]],
		[9.0, 13.0, 0.6, 0.6, 20, [3, 3, 3, 2, 2]], [4.9, 8.0, 0.35, 0.4, 12, [3, 3, 3, 2, 1]],
		[9.8, 8.4, 1.1, 1.0, 32, [5, 2, 1, 1, 3]], [11.8, 10.4, 1.0, 1.1, 30, [5, 2, 1, 1, 3]],   # stakes and boulders
		[13.0, 6.2, 1.0, 1.0, 16, [4, 2, 1, 0, 3]],
		[-8.6, 6.4, 0.6, 1.2, 18, [5, 2, 1, 1, 2]], [-8.4, 11.6, 1.0, 1.0, 26, [4, 2, 1, 2, 2]], [-3.2, 4.2, 0.6, 0.5, 14, [2, 4, 3, 1, 0]],
		[-6.0, 13.4, 1.2, 0.9, 30, [2, 3, 3, 3, 1]], [8.0, 13.6, 1.5, 1.0, 34, [4, 3, 2, 2, 2]],
		[7.4, 7.6, 0.9, 0.7, 22, [4, 1, 1, 0, 4]], [5.6, 12.4, 1.2, 0.8, 16, [4, 3, 3, 2, 1]], [8.6, 11.0, 1.0, 1.2, 22, [3, 2, 2, 2, 3]], [3.6, 17.5, 1.3, 2.0, 18, [3, 3, 2, 1, 0]],
		[-4.5, 18.0, 1.6, 2.0, 18, [3, 3, 2, 1, 0]], [2.8, 24.0, 0.9, 3.0, 16, [3, 3, 2, 0, 0]], [-3.4, 25.0, 0.9, 3.0, 16, [3, 3, 2, 0, 0]],
		[0.0, 8.0, 12.0, 8.0, 70, [3, 4, 2, 0, 0]],   # loose tufts all over
	]
	var lists := {}
	var kinds := ["dry", "green", "weed", "fern", "brush"]
	for bed: Array in beds:
		var total := 0
		for w: int in bed[5]:
			total += w
		var made := 0
		var tries := 0
		while made < int(bed[4]) and tries < int(bed[4]) * 4:
			tries += 1
			var x: float = bed[0] + _rng.randfn(0.0, bed[2])
			var z: float = bed[1] + _rng.randfn(0.0, bed[3])
			if float(bed[1]) < 0.0:
				z = _foot(x) - float(bed[1]) + _rng.randfn(0.0, bed[3])
			if not _may_grow(x, z):
				continue
			var roll := _rng.randi_range(1, total)
			var k := 0
			while roll > int(bed[5][k]):
				roll -= int(bed[5][k])
				k += 1
			made += 1
			var key: String = kinds[k] + str(_rng.randi() % 2)
			if not lists.has(key):
				lists[key] = [[], PackedColorArray()]
			var s := _rng.randf_range(0.65, 1.3) * (0.7 if int(bed[4]) == 70 else 1.0)
			var b := Basis.from_euler(Vector3(_rng.randf_range(-0.08, 0.08), _rng.randf() * TAU, _rng.randf_range(-0.08, 0.08))).scaled_local(Vector3.ONE * s)
			lists[key][0].append(Transform3D(b, Vector3(x, _top(x, z) - 0.02, z)))
			var v := _rng.randf_range(0.7, 1.2)
			lists[key][1].append(Color(v * _rng.randf_range(0.92, 1.1), v, v * _rng.randf_range(0.85, 1.05)))
	# thick round the boulders
	for c: Vector3 in _big:
		for i in 11:
			var a := _rng.randf() * TAU
			var x := c.x + cos(a) * (c.z + 0.12)
			var z := c.y + sin(a) * (c.z + 0.12)
			if not _may_grow(x, z):
				continue
			var key: String = ["dry0", "dry1", "weed0", "green0", "fern1", "brush0"][i % 6]
			if not lists.has(key):
				lists[key] = [[], PackedColorArray()]
			lists[key][0].append(Transform3D(Basis(Vector3.UP, a).scaled_local(Vector3.ONE * _rng.randf_range(0.6, 1.0)), Vector3(x, ground(x, z), z)))
			lists[key][1].append(Color(0.9, 0.9, 0.85))
	var mat := ShaderMaterial.new()
	mat.shader = PLANT
	for key: String in lists:
		_scatter(meshes[key], lists[key][0], lists[key][1], mat, 55.0, false)
