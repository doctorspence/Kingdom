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
const TRACK := [Vector2(0.4, 46.0), Vector2(0.6, 35.0), Vector2(0.2, 27.0), Vector2(-1.2, 20.0), Vector2(-0.9, 14.0), Vector2(0.5, 9.0), Vector2(0.3, 4.5), Vector2(0.0, 0.0)]
const BRANCH := [Vector2(0.3, 6.5), Vector2(2.4, 4.6), Vector2(5.0, 3.9), Vector2(8.0, 4.4), Vector2(11.0, 4.8), Vector2(14.5, 4.4), Vector2(19.0, 5.5)]
const MUD := [Vector3(-1.8, 10.9, 1.2), Vector3(-0.9, 12.0, 0.8), Vector3(2.0, 5.6, 0.6), Vector3(-3.0, 13.5, 0.7),
		Vector3(-4.2, 24.0, 1.7), Vector3(3.2, 28.5, 1.2), Vector3(-2.0, 37.0, 1.8), Vector3(5.0, 20.0, 1.0), Vector3(-6.5, 31.0, 0.9)]   # x, z, radius

var _rng := RandomNumberGenerator.new()
var _task := -1
var _noise := FastNoiseLite.new()
var _contacts: Array = []
var _big: Array = []   # [x, z, radius] of the boulders, for the plants to crowd round
# wheel-ruts from Mill Lane's end to the stacks of dressed stone
const RUTS := [[Vector2(0.6, 45.0), Vector2(0.8, 36.0), Vector2(2.5, 32.0), Vector2(8.0, 32.0)],
		[Vector2(0.8, 38.0), Vector2(-2.0, 35.0), Vector2(-5.0, 35.5)],
		[Vector2(0.8, 33.0), Vector2(2.6, 23.0), Vector2(4.8, 17.5), Vector2(7.2, 14.5)]]
const STACKS := [Vector2(9.2, 32.0), Vector2(7.8, 14.0), Vector2(-5.5, 35.5), Vector2(6.4, 37.5), Vector2(-9.5, 38.0)]
var _wd := PackedFloat32Array()   # metres to the nearest wall or step, every half metre (x -16..18, z -1..47)
var _feet := PackedFloat32Array()   # how far out the rock's foot comes, every half metre of x from -15


func build() -> void:
	var t0 := Time.get_ticks_msec()
	_rng.seed = 2912
	_noise.seed = 41
	_noise.frequency = 1.0
	_find_foot()
	_find_walls()
	# the sheet is worked out off the main thread, and the rest a step a frame, so that loading does not stall
	_task = WorkerThreadPool.add_task(_sheet)
	_bedrock()
	_stones()
	var built := Time.get_ticks_msec() - t0
	await get_tree().process_frame
	_litter()
	_far()
	await get_tree().process_frame
	_roots()
	_plants()
	_leafy()
	if "stats" in OS.get_cmdline_user_args():
		await get_tree().process_frame
		await get_tree().process_frame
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
		print("ground part: %d triangles, %d draw nodes %s, build() blocked %d ms" % [tris, get_child_count(), by, built])


# ---- Where things are -------------------------------------------------------------------------

const _W := 35


## How far to the nearest wall, from the terrain: cells that stand high, spread outward.
func _find_walls() -> void:
	_wd.resize(_W * 49)
	_wd.fill(9.0)
	var high: Array[Vector2i] = []
	for j in 49:
		for i in _W:
			if absf(ground(i - 16.0, j - 1.0)) > 0.75:
				high.append(Vector2i(i, j))
				_wd[j * _W + i] = 0.0
	for c: Vector2i in high:
		for dj in range(-3, 4):
			for di in range(-3, 4):
				var i := c.x + di
				var j := c.y + dj
				if i >= 0 and i < _W and j >= 0 and j < 49:
					var k := j * _W + i
					_wd[k] = minf(_wd[k], Vector2(di, dj).length())


func _wall(x: float, z: float) -> float:
	var fx := clampf(x + 16.0, 0.0, _W - 1.001)
	var fz := clampf(z + 1.0, 0.0, 47.999)
	var i := int(fx)
	var k := int(fz) * _W + i
	return lerpf(lerpf(_wd[k], _wd[k + 1], fx - i), lerpf(_wd[k + _W], _wd[k + _W + 1], fx - i), fz - int(fz))


## 0 off the ruts .. 1 in a wheel's groove.
func _rut(x: float, z: float) -> float:
	if z < 12.0:
		return 0.0
	var m := 0.0
	var p := Vector2(x + _n(x, z, 0.5) * 0.25, z)
	for line: Array in RUTS:
		m = maxf(m, 1.0 - smoothstep(0.12, 0.36, absf(_dist(line, p) - 0.65)))
	return m


## The two wheel-grooves worn along the track itself, broken here and there.
func _way_rut(x: float, z: float) -> float:
	if z < 3.0:
		return 0.0
	var d := _dist(TRACK, Vector2(x + _n(x, z, 0.7) * 0.18, z))
	return (1.0 - smoothstep(0.08, 0.3, absf(d - 0.68))) * clampf(0.75 + _n(x + 30.0, z, 0.5) * 1.6, 0.0, 1.0)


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
	var a := 1.0 - smoothstep(half * 0.2, half * 1.6, _dist(TRACK, p) + wob)
	var b := 1.0 - smoothstep(0.15, 1.6, _dist(BRANCH, p) + wob)
	return maxf(a, b)


func _mud(x: float, z: float) -> float:
	var m := 0.0
	for c: Vector3 in MUD:
		m = maxf(m, 1.0 - smoothstep(c.z * 0.4, c.z * 1.5, Vector2(x - c.x, z - c.y).length() + _n(x, z, 0.9) * 0.6))
	return m


## How much of the sheet is here: the whole quarry floor, and out toward Mill Lane.
func _cover(x: float, z: float) -> float:
	var wob := _n(x + 9.0, z, 0.22) * 2.2
	return (1.0 - smoothstep(13.0, 15.8, absf(x - 1.0) + wob * 0.6)) * (1.0 - smoothstep(41.0, 45.0, z + wob))


func _flat(x: float, z: float) -> bool:
	var h := ground(x, z)
	return h > -0.6 and h < 0.8 and absf(ground(x + 0.4, z) - h) < 0.22 and absf(ground(x, z + 0.4) - h) < 0.22 \
		and absf(ground(x - 0.4, z) - h) < 0.22 and absf(ground(x, z - 0.4) - h) < 0.22


## The sheet's own surface: gentle rises and hollows, 1 to 8 cm over the terrain off the track, 1 to 4 on it.
func _top(x: float, z: float) -> float:
	var t := _track(x, z)
	var rut := (1.0 - smoothstep(0.1, 0.35, absf(_dist(TRACK, Vector2(x, z)) - 0.75))) * smoothstep(3.0, 7.0, z)
	var off := 0.042 + _n(x, z, 0.45) * 0.055 + _n(x, z, 1.9) * 0.022 + _n(x, z, 6.0) * 0.01
	var on := 0.022 + _n(x, z, 1.9) * 0.012 + _n(x, z, 6.0) * 0.008 - rut * 0.02
	return ground(x, z) + clampf(lerpf(off, on, t) - _rut(x, z) * 0.04 - _mud(x, z) * 0.025, 0.011, lerpf(0.079, 0.039, t))


# ---- The sheet --------------------------------------------------------------------------------

func _exit_tree() -> void:
	if _task >= 0:
		WorkerThreadPool.wait_for_task_completion(_task)
		_task = -1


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
	while z < 45.6:
		zs.append(z)
		z += 0.25 if z < 17.0 else 0.5
	var nx := xs.size()
	var verts := PackedVector3Array()
	var cols := PackedColorArray()
	var fans := PackedVector2Array()
	fans.resize(nx * zs.size())
	var pale := PackedVector2Array()
	pale.resize(nx * zs.size())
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
			var wd := _wall(px, pz)
			if pz > 4.0:   # gravel drifted along the walls' feet
				fan = maxf(fan, (1.0 - smoothstep(0.6, 2.4, wd + _n(px, pz, 0.9) * 0.9)))
			var dust := 0.0
			for st: Vector2 in STACKS:
				dust = maxf(dust, 1.0 - smoothstep(1.0, 3.6, Vector2(px - st.x, pz - st.y).length() + _n(px, pz, 0.8) * 1.3))
			fans[k] = Vector2(clampf(fan, 0.0, 1.0), clampf(maxf(maxf(fine, cart * 0.8), dust), 0.0, 1.0))
			pale[k] = Vector2(dust, maxf(_rut(px, pz), _way_rut(px, pz)))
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
	_finish_sheet.call_deferred(verts, normals, cols, fans, pale, solid_i, edge_i)


func _finish_sheet(verts: PackedVector3Array, normals: PackedVector3Array, cols: PackedColorArray, fans: PackedVector2Array,
		pale: PackedVector2Array, solid_i: PackedInt32Array, edge_i: PackedInt32Array) -> void:
	var edge := Shader.new()
	edge.code = SHEET.code.replace("//EDGE ", "")
	for pair in [[solid_i, SHEET], [edge_i, edge]]:
		var arr: Array = []
		arr.resize(Mesh.ARRAY_MAX)
		arr[Mesh.ARRAY_VERTEX] = verts
		arr[Mesh.ARRAY_NORMAL] = normals
		arr[Mesh.ARRAY_COLOR] = cols
		arr[Mesh.ARRAY_TEX_UV] = fans
		arr[Mesh.ARRAY_TEX_UV2] = pale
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


## A stone's own tone about the crag's grey-brown (the stone shader holds the colour): light and dark, a little warm or cold.
func _tone() -> Color:
	var v: float = [0.68, 0.84, 1.0, 1.2, 0.55][_rng.randi_range(0, 4)] * _rng.randf_range(0.85, 1.15)
	var w := _rng.randf_range(-0.06, 0.08)
	return Color(v * (1.0 + w), v, v * (1.0 - w))


func _scan_mat(albedo: String, gain: float, nor := "_nor", tail := "") -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = SCAN
	m.set_shader_parameter(&"albedo", load(albedo + "_diff" + tail + ".jpg"))
	m.set_shader_parameter(&"normal_map", load(albedo + nor + tail + ".jpg"))
	m.set_shader_parameter(&"arm", load(albedo + "_arm" + tail + ".jpg"))
	m.set_shader_parameter(&"gain", gain)
	return m


# where broken stone has drifted: x, z (below 0: metres out from the rock's foot), radius, chips, middling, big ones
const DRIFTS := [
	# the cart's near side
	[-3.4, 10.1, 0.75, 110, 22, 5], [-3.0, 8.0, 0.5, 60, 12, 3], [-4.4, 11.8, 0.8, 90, 18, 4],
	# along both edges of the track
	[-2.4, 13.4, 0.65, 85, 16, 4], [-2.9, 16.8, 0.8, 70, 14, 3], [-2.1, 5.7, 0.5, 45, 9, 3],
	[1.9, 14.5, 0.65, 90, 18, 4], [2.1, 11.2, 0.7, 100, 20, 5], [2.5, 8.2, 0.55, 65, 13, 3], [1.9, 6.0, 0.4, 35, 8, 3],
	[4.2, 13.6, 0.8, 75, 16, 4], [6.6, 10.9, 0.8, 70, 14, 4],
	[3.2, 10.0, 0.6, 70, 14, 4], [-2.6, 11.4, 0.55, 60, 12, 3], [3.0, 12.6, 0.6, 60, 12, 4],
	# the rock's foot
	[-2.7, -0.35, 0.45, 40, 10, 3], [2.8, -0.35, 0.45, 45, 10, 4], [-4.8, -0.4, 0.7, 45, 10, 3], [5.0, -0.4, 0.8, 55, 12, 4],
	[-7.8, -0.4, 0.8, 40, 9, 3], [8.2, -0.4, 0.9, 45, 10, 4], [-10.6, -0.5, 0.8, 30, 7, 3], [11.2, -0.5, 0.9, 30, 7, 3],
	# out toward Mill Lane
	[-2.6, 20.5, 0.9, 50, 12, 3], [2.5, 23.0, 0.9, 45, 11, 3],
]


## One stone into its list, if the spot will take it. `bury`: how much of its height is under the ground.
func _stone(lists: Dictionary, meshes: Array[Mesh], p: Vector2, s: float, shape: int, size_class: int, bury := 0.36, flat := 1.0) -> void:
	if p.y < 0.35 or (absf(p.x) < 1.75 and p.y < 1.4) or not _flat(p.x, p.y):
		return
	var basis := Basis.from_euler(Vector3(_rng.randf_range(-0.3, 0.3), _rng.randf() * TAU, _rng.randf_range(-0.3, 0.3)))
	basis = basis.scaled_local(Vector3(s * _rng.randf_range(0.85, 1.2), s * _rng.randf_range(0.75, 1.15) * flat, s * _rng.randf_range(0.8, 1.2)))
	var key := Vector2i(shape, size_class)
	if not lists.has(key):
		lists[key] = [[], PackedColorArray()]
	_bed(lists[key], meshes[shape], basis, p, _tone(), size_class > 0 and p.y < 24.0, bury)


func _stones() -> void:
	var meshes: Array[Mesh] = []
	for k: String in ["a", "b", "c", "d", "e"]:
		meshes.append(load(DIR + "rubble_%s.obj" % k) as Mesh)
	var mat := ShaderMaterial.new()
	mat.shader = STONE
	mat.set_shader_parameter(&"grain", _ph("rock_face_03", "diff"))
	mat.set_shader_parameter(&"relief", _ph("rock_face_03", "nor"))
	var lists := {}   # [shape, size class] -> [transforms, tints]
	for d: Array in DRIFTS:
		var r: float = d[2]
		var c := Vector2(d[0], d[1])
		if c.y < 0.0:
			c.y = _foot(c.x) - float(d[1])
		# the few big ones, near the heart of it
		for i in int(d[5]):
			var p := c + Vector2(_rng.randfn(0.0, r * 0.5), _rng.randfn(0.0, r * 0.7))
			var s := _rng.randf_range(0.28, 0.5) if i > 0 else _rng.randf_range(0.4, 0.5)
			if _track(p.x, p.y) > 0.5:
				continue
			if s > 0.4:   # big enough to bump into: solid, or else made smaller
				if free_of_ways(p.x, p.y, s * 0.6) and _flat(p.x, p.y):
					var box := BoxShape3D.new()
					box.size = Vector3(s * 0.75, s * 0.6, s * 0.75)
					_shape(box, Transform3D(Basis.IDENTITY, Vector3(p.x, ground(p.x, p.y) + s * 0.12, p.y)))
				else:
					s = 0.38
			_stone(lists, meshes, p, s, _rng.randi_range(2, 3 if s < 0.4 else 4), 2, 0.24)
		for i in int(d[4]) * 3 / 2:
			var p := c + Vector2(_rng.randfn(0.0, r * 0.75), _rng.randfn(0.0, r * 0.95))
			if _track(p.x, p.y) < 0.55:
				_stone(lists, meshes, p, _rng.randf_range(0.12, 0.25), _rng.randi_range(0, 3), 1, 0.28)
		for i in int(d[3]) * 4 / 3:
			var p := c + Vector2(_rng.randfn(0.0, r * 0.75), _rng.randfn(0.0, r * 0.95))
			if _track(p.x, p.y) < 0.7:
				_stone(lists, meshes, p, lerpf(0.045, 0.13, pow(_rng.randf(), 1.8)), _rng.randi_range(0, 1), 0, 0.3)
	# the odd chip on the bare earth between
	for i in 260:
		var p := Vector2(_rng.randf_range(-9.0, 10.0), _rng.randf_range(2.0, 20.0))
		if _track(p.x, p.y) < 0.7:
			_stone(lists, meshes, p, _rng.randf_range(0.025, 0.07), _rng.randi_range(0, 1), 0)
	# trodden into the way: flat, sunk most of their height
	for i in 230:
		var z := lerpf(2.0, 26.0, _rng.randf())
		var k := 0
		while k < TRACK.size() - 2 and (TRACK[k + 1] as Vector2).y > z:
			k += 1
		var a: Vector2 = TRACK[k]
		var b: Vector2 = TRACK[k + 1]
		var x := lerpf(a.x, b.x, (z - a.y) / (b.y - a.y)) + _rng.randfn(0.0, 0.75)
		_stone(lists, meshes, Vector2(x, z), _rng.randf_range(0.05, 0.14), _rng.randi_range(0, 1), 0, 0.7, 0.6)
	for key: Vector2i in lists:
		_colored(meshes[key.x], lists[key][0], lists[key][1], mat, [28.0, 45.0, 70.0][key.y], key.y > 0)
	_boulders()


## Set a stone a third of its height into the ground; the tint's alpha carries where the ground line is, and the bigger
## ones get a dark contact at the base.
func _bed(list: Array, m: Mesh, basis: Basis, p: Vector2, tint: Color, contact: bool, bury := 0.36) -> void:
	var box := m.get_aabb()
	var sy := basis.y.length()
	var line := box.position.y + box.size.y * bury   # metres under the stone's own middle, before scaling
	var top := _top(p.x, p.y)
	var y := top - line * sy
	list[0].append(Transform3D(basis, Vector3(p.x, y, p.y)))
	tint.a = clampf(top - y + 0.5, 0.0, 1.0)
	list[1].append(tint)
	if contact:
		var w := maxf(basis.x.length(), basis.z.length()) * 1.45
		_contacts.append(Transform3D(Basis(Vector3.UP, _rng.randf() * TAU).scaled_local(Vector3(w, 1.0, w * 0.85)), Vector3(p.x, top + 0.006, p.y)))


func _draw_contacts() -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for v: Vector2 in [Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 0), Vector2(1, 1), Vector2(0, 1)]:
		st.set_uv(v)
		st.set_normal(Vector3.UP)
		st.add_vertex(Vector3(v.x - 0.5, 0.0, v.y - 0.5))
	var sh := Shader.new()
	sh.code = """shader_type spatial;
render_mode blend_mix, unshaded, depth_draw_never;
void fragment() {
	ALBEDO = vec3(0.012, 0.009, 0.006);
	ALPHA = 0.62 * (1.0 - smoothstep(0.12, 0.5, length(UV - 0.5)));
}
"""
	var mat := ShaderMaterial.new()
	mat.shader = sh
	many(st.commit(), _contacts, mat, 34.0, false)


## The rest of the floor: coarser and cheaper the farther from the door. Gravel drifts along the walls' feet, loose stone,
## stone dust and chips round the stacks, grass and weeds where the floor meets the rock.
func _far() -> void:
	var meshes: Array[Mesh] = []
	for k: String in ["a", "b", "c", "d"]:
		meshes.append(load(DIR + "rubble_%s.obj" % k) as Mesh)
	var mat := ShaderMaterial.new()
	mat.shader = STONE
	mat.set_shader_parameter(&"grain", _ph("rock_face_03", "diff"))
	mat.set_shader_parameter(&"relief", _ph("rock_face_03", "nor"))
	var lists := {}
	# drifts out on the far floor: at the walls' feet and round the stacks, fewer past 25 m
	var made := 0
	var tries := 0
	while made < 34 and tries < 900:
		tries += 1
		var c := Vector2(_rng.randf_range(-13.0, 14.0), _rng.randf_range(5.0, 43.0))
		if _rng.randf() < 0.3:
			c = (STACKS[_rng.randi() % STACKS.size()] as Vector2) + Vector2(_rng.randfn(0.0, 1.4), _rng.randfn(0.0, 1.4))
		var wd := _wall(c.x, c.y)
		if (c.y < 19.0 and absf(c.x - 1.0) < 9.0) or _track(c.x, c.y) > 0.3 or (wd > 2.2 and _rng.randf() < 0.75) or wd < 0.4:
			continue
		var thin := 1.0 if c.y < 25.0 else 0.5
		made += 1
		for spec: Array in [[1, 0.28, 0.42, 2, 3], [5, 0.13, 0.26, 0, 1], [16, 0.06, 0.12, 0, 0]]:   # how many, sizes, shapes from, class
			for i in ceili(int(spec[0]) * thin):
				var p := c + Vector2(_rng.randfn(0.0, 0.7), _rng.randfn(0.0, 0.7)) * (0.5 if int(spec[4]) == 3 else 1.0)
				var size_class := mini(int(spec[4]), 2)
				_stone(lists, meshes, p, minf(_rng.randf_range(spec[1], spec[2]) * (1.0 if thin > 0.9 else 1.2), 0.4), int(spec[3]) + _rng.randi_range(0, 1), size_class)
	for key: Vector2i in lists:
		_colored(meshes[key.x], lists[key][0], lists[key][1], mat, [28.0, 45.0, 70.0][key.y], false)
	_draw_contacts()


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
		for i in 2:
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
	for b: Array in [[9.4, 9.4, 1.25], [10.4, 11.9, 1.1], [8.4, 12.3, 0.85], [4.3, 9.3, 0.75], [12.6, 7.6, 0.75], [13.2, 10.6, 0.6],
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
		var want := 380 if kind == 0 else 90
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


## Two great roots from the pine_roots scan, half buried at the front right of the owner's view, clear of the way.
func _roots() -> void:
	var mesh := load(DIR + "root.obj") as Mesh
	var mat := _scan_mat(PH + "pine_roots/textures/pine_roots_a", 2.4, "_nor_gl", "_1k")
	mat.set_shader_parameter(&"foot", 0.02)
	var xfs: Array = []
	var tints := PackedColorArray()
	# x, z, turn, size
	for r: Array in [[3.5, 11.5, 0.5, 1.15], [4.4, 13.0, 3.9, 0.8]]:
		xfs.append(Transform3D(Basis(Vector3.UP, r[2]).scaled_local(Vector3.ONE * float(r[3])), Vector3(r[0], _top(r[0], r[1]) + 0.015, r[1])))
		tints.append(Color(1.15, 1.0, 0.86))
	_colored(mesh, xfs, tints, mat, 40.0, true)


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
			for i in (13 if dry else 12):
				var a := _rng.randf() * TAU
				var root := _out(a) * absf(_rng.randfn(0.0, 0.08))
				var h := _rng.randf_range(0.2, 0.55) if dry else _rng.randf_range(0.14, 0.36)
				var high := Color(0.175, 0.128, 0.072).lerp(Color(0.095, 0.064, 0.038), _rng.randf()) if dry else Color(0.085, 0.11, 0.045).lerp(Color(0.14, 0.14, 0.06), _rng.randf())
				_blade(st, root, _out(a), h, _rng.randf_range(0.05, 0.3), _rng.randf_range(0.012, 0.02), high * 0.35, high)
		"weed":   # broad low leaves
			for i in 11:
				var a := _rng.randf() * TAU
				var base := _out(a) * _rng.randf_range(0.0, 0.14) + Vector3.UP * _rng.randf_range(0.02, 0.16)
				var col := Color(0.055, 0.085, 0.035).lerp(Color(0.11, 0.125, 0.052), _rng.randf())
				_leaf(st, base, (_out(a) + Vector3.UP * _rng.randf_range(0.0, 0.6)).normalized(), _rng.randf_range(0.1, 0.2), _rng.randf_range(0.028, 0.052), col)
				_blade(st, Vector3.ZERO, _out(a), base.y + 0.02, base.length() * 0.6, 0.004, Color(0.08, 0.09, 0.04), col)
		"brush":   # a twiggy dead bush, grey-brown
			for i in 5:
				var a := _rng.randf() * TAU
				var p := _out(a) * _rng.randf_range(0.0, 0.08)
				var d := (_out(a) * _rng.randf_range(0.15, 0.7) + Vector3.UP).normalized()
				var col := Color(0.1, 0.065, 0.038).lerp(Color(0.17, 0.115, 0.065), _rng.randf())
				for k in 3:
					var q := p + d * _rng.randf_range(0.11, 0.22)
					_blade_stalk(st, p, q, 0.01 - k * 0.0025, Color(col * 0.6, k * 0.25), Color(col, k * 0.25 + 0.25))
					var e := p.lerp(q, _rng.randf())
					var tip := e + (d + Vector3(_rng.randf_range(-1, 1), _rng.randf_range(-0.3, 0.8), _rng.randf_range(-1, 1))).normalized() * _rng.randf_range(0.08, 0.17)
					_blade_stalk(st, e, tip, 0.004, Color(col, 0.6), Color(col * 1.1, 1.0))
					_blade(st, q, _out(_rng.randf() * TAU), 0.1, 0.05, 0.004, col, col * 1.1)
					p = q
					d = (d + Vector3(_rng.randf_range(-0.35, 0.35), _rng.randf_range(-0.1, 0.3), _rng.randf_range(-0.35, 0.35))).normalized()
	st.generate_normals()
	st.index()
	return st.commit()


## A far clump: a dozen broad blades, enough to read as a tuft at a distance.
func _clump(dry: bool) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in 13:
		var a := _rng.randf() * TAU
		var high := Color(0.2, 0.135, 0.065).lerp(Color(0.12, 0.078, 0.04), _rng.randf()) if dry else Color(0.08, 0.105, 0.043).lerp(Color(0.13, 0.13, 0.056), _rng.randf())
		_blade(st, _out(a) * _rng.randf_range(0.0, 0.14), _out(a), _rng.randf_range(0.15, 0.45) if dry else _rng.randf_range(0.1, 0.24), _rng.randf_range(0.08, 0.28), 0.018, high * 0.4, high)
	st.generate_normals()
	return st.commit()


## A thin twig from a to b (two crossed slivers, pointed).
func _blade_stalk(st: SurfaceTool, a: Vector3, b: Vector3, half: float, ca: Color, cb: Color) -> void:
	var d := (b - a).normalized()
	var s := d.cross(Vector3.UP if absf(d.y) < 0.9 else Vector3.RIGHT).normalized() * half
	for side: Vector3 in [s, s.rotated(d, PI * 0.5)]:
		_tri(st, a - side, a + side, b + side * 0.4, ca, ca, cb)
		_tri(st, a - side, b + side * 0.4, b - side * 0.4, ca, cb, cb)


## One plant of a scanned set, in a dull green of its own.
func _scanned(kind: String, part: String, dull: Color) -> Mesh:
	var scene := (load("res://assets/nature/%s/%s.gltf" % [kind, kind]) as PackedScene).instantiate()
	var found := scene.find_children(part + "*", "MeshInstance3D", true, false)
	var mesh: Mesh = (found[0] as MeshInstance3D).mesh if not found.is_empty() else null
	scene.free()
	if mesh:
		mesh = mesh.duplicate() as Mesh
		var mat := (mesh.surface_get_material(0) as BaseMaterial3D).duplicate() as BaseMaterial3D
		mat.albedo_color = dull
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
		mat.alpha_scissor_threshold = 0.4
		mat.cull_mode = BaseMaterial3D.CULL_DISABLED
		mat.roughness_texture = null
		mat.roughness = 1.0
		mat.metallic_texture = null
		mat.metallic = 0.0
		mat.metallic_specular = 0.1
		(mesh as ArrayMesh).surface_set_material(0, mat)
	return mesh


## The leafy green among the dry grass: thickest right of the way, small tufts of it at the rock's foot.
func _leafy() -> void:
	_rng.seed = 5120
	var dull := Color(0.66, 0.76, 0.52)
	# [set, part, size range, how many at the right middle, how many at the rock's foot]
	for kind: Array in [["fern_02", "fern_02_a", 0.8, 1.3, 9, 3], ["fern_02", "fern_02_d", 0.8, 1.2, 8, 3],
			["weed_plant_02", "weed_plant_02_c", 2.4, 3.4, 3, 0]]:
		var mesh := _scanned(kind[0], kind[1], dull)
		if not mesh:
			continue
		var xfs: Array = []
		var tries := 0
		while xfs.size() < int(kind[4]) + int(kind[5]) and tries < 200:
			tries += 1
			var p: Vector2
			if xfs.size() < int(kind[4]):
				p = (Vector2(3.6, 9.2) if xfs.size() % 3 > 0 else Vector2(5.6, 10.4)) + Vector2(_rng.randfn(0.0, 0.7), _rng.randfn(0.0, 0.8))
			else:
				var x: float = [-7.9, -4.6, -2.7, 2.7, 4.8, 8.4][_rng.randi() % 6] + _rng.randfn(0.0, 0.3)
				p = Vector2(x, _foot(x) + _rng.randf_range(0.25, 0.7))
			if not _may_grow(p.x, p.y):
				continue
			var size := _rng.randf_range(kind[2], kind[3])
			xfs.append(Transform3D(Basis(Vector3.UP, _rng.randf() * TAU).scaled_local(Vector3.ONE * size), Vector3(p.x, _top(p.x, p.y) - 0.02, p.y)))
		many(mesh, xfs, null, 32.0, false)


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
	return _track(x, z) < 0.3   # the way has a broad soft margin; grass comes into its outer part


func _plants() -> void:
	var meshes := {}
	for kind: String in ["dry", "green", "weed", "brush"]:
		for v in 2:
			meshes[kind + str(v)] = _plant(kind, hash(kind) + v * 71)
	_rng.seed = 771
	# x, z (below 0: metres out from the rock's foot), spread x, spread z, clumps, plants in each, share of each (dry, green, weed, fern, brush)
	var beds: Array = [
		[-2.7, -0.25, 0.4, 0.3, 4, 8, [5, 3, 1, 0, 1]], [2.7, -0.25, 0.4, 0.3, 5, 9, [5, 3, 1, 0, 1]],   # by the door
		[-4.4, -0.4, 0.8, 0.35, 5, 8, [5, 3, 1, 0, 1]], [4.8, -0.45, 1.1, 0.4, 7, 8, [6, 2, 1, 0, 1]],   # the rock's foot both sides
		[-8.0, -0.4, 1.3, 0.4, 5, 7, [5, 3, 1, 0, 2]], [8.6, -0.5, 1.6, 0.5, 8, 7, [6, 2, 1, 0, 1]],
		[-11.6, -0.45, 0.9, 0.5, 3, 6, [5, 2, 1, 0, 2]], [12.0, -0.7, 1.4, 0.8, 4, 6, [6, 2, 1, 0, 1]],
		# right of the track, front and middle
		[3.6, 8.0, 0.4, 0.6, 5, 10, [3, 5, 3, 1, 0]], [5.6, 8.8, 0.7, 0.8, 8, 11, [4, 4, 2, 1, 1]], [5.0, 11.2, 0.8, 0.8, 7, 9, [5, 3, 2, 0, 1]],
		[7.4, 10.6, 0.9, 1.0, 8, 9, [5, 3, 1, 1, 1]], [4.4, 13.4, 0.7, 0.8, 4, 8, [5, 3, 2, 0, 0]], [7.6, 13.6, 1.2, 1.0, 5, 8, [5, 3, 1, 0, 1]],
		[9.6, 8.4, 1.1, 1.0, 5, 7, [6, 2, 1, 0, 2]], [11.6, 10.6, 1.0, 1.2, 4, 7, [6, 2, 1, 0, 2]], [9.4, 4.6, 1.6, 0.8, 4, 6, [6, 2, 1, 0, 1]],
		[3.1, 9.8, 0.4, 0.8, 5, 9, [4, 4, 2, 0, 1]], [3.4, 12.2, 0.5, 0.7, 4, 9, [5, 4, 1, 0, 0]], [-2.6, 3.0, 0.3, 0.5, 3, 8, [6, 3, 0, 0, 1]],
		[2.6, 3.2, 0.3, 0.4, 3, 8, [6, 3, 0, 0, 1]],
		# round the crates and cart
		[-3.1, 6.2, 0.25, 0.6, 4, 8, [5, 3, 2, 0, 0]], [-3.1, 9.2, 0.3, 0.5, 3, 7, [5, 3, 2, 0, 0]], [-4.6, 5.0, 0.6, 0.35, 3, 7, [5, 3, 1, 0, 1]],
		[-6.0, 13.2, 1.1, 0.9, 5, 7, [4, 4, 2, 1, 1]], [-8.6, 8.4, 0.7, 1.8, 5, 6, [5, 2, 1, 0, 2]],
		# farther off
		[3.6, 17.6, 1.2, 1.8, 2, 5, [4, 4, 2, 0, 0]], [-4.4, 18.0, 1.5, 1.8, 2, 5, [4, 4, 2, 0, 0]],
		[0.0, 9.0, 8.0, 6.0, 22, 2, [5, 4, 1, 0, 0]],   # loose tufts
	]
	var lists := {}
	var kinds := ["dry", "green", "weed", "green", "brush"]   # the fourth share was fern: the scans stand for it now
	for bed: Array in beds:
		var total := 0
		for w: int in bed[6]:
			total += w
		for clump in int(bed[4]):
			var cx: float = bed[0] + _rng.randfn(0.0, bed[2])
			var cz: float = bed[1] + _rng.randfn(0.0, bed[3])
			if float(bed[1]) < 0.0:
				cz = _foot(cx) - float(bed[1]) + _rng.randfn(0.0, float(bed[3]) * 0.5)
			var tall := _rng.randf_range(0.8, 1.45)   # some clumps stand knee-high
			var made := 0
			var tries := 0
			while made < int(bed[5]) * 6 / 5 and tries < int(bed[5]) * 4:
				tries += 1
				var x := cx + _rng.randfn(0.0, 0.17)
				var z := cz + _rng.randfn(0.0, 0.17)
				if not _may_grow(x, z):
					continue
				var roll := _rng.randi_range(1, total)
				var k := 0
				while roll > int(bed[6][k]):
					roll -= int(bed[6][k])
					k += 1
				made += 1
				var key: String = kinds[k] + str(_rng.randi() % 2)
				if not lists.has(key):
					lists[key] = [[], PackedColorArray()]
				var s := tall * _rng.randf_range(0.65, 1.15) * (0.75 if int(bed[5]) == 2 else 1.0)
				if Vector2(x - 3.7, z - 9.4).length() < 1.1:   # lower grass where the leafy patch shows
					s *= 0.6
				var b := Basis.from_euler(Vector3(_rng.randf_range(-0.1, 0.1), _rng.randf() * TAU, _rng.randf_range(-0.1, 0.1))).scaled_local(Vector3.ONE * s)
				lists[key][0].append(Transform3D(b, Vector3(x, _top(x, z) - 0.02, z)))
				var v := _rng.randf_range(0.75, 1.15)
				lists[key][1].append(Color(v * _rng.randf_range(0.92, 1.1), v, v * _rng.randf_range(0.85, 1.05)))
	# thick round the boulders
	for c: Vector3 in _big:
		for i in 6:
			var a := _rng.randf() * TAU
			var x := c.x + cos(a) * (c.z + 0.12)
			var z := c.y + sin(a) * (c.z + 0.12)
			if not _may_grow(x, z):
				continue
			var key: String = ["dry0", "dry1", "weed0", "green0", "green1", "brush0"][i]
			if not lists.has(key):
				lists[key] = [[], PackedColorArray()]
			lists[key][0].append(Transform3D(Basis(Vector3.UP, a).scaled_local(Vector3.ONE * _rng.randf_range(0.6, 1.0)), Vector3(x, ground(x, z), z)))
			lists[key][1].append(Color(0.85, 0.85, 0.8))
	# the far floor: light clumps where it meets the rock, a few in patches out in the open
	meshes["fardry"] = _clump(true)
	meshes["fargreen"] = _clump(false)
	var made_far := 0
	var tries_far := 0
	while made_far < 380 and tries_far < 9000:
		tries_far += 1
		var x := _rng.randf_range(-13.5, 14.5)
		var z := _rng.randf_range(4.0, 43.0)
		var wd := _wall(x, z)
		var keep := (1.0 - smoothstep(0.6, 2.0, wd)) + (0.3 if _n(x + 40.0, z, 0.35) > 0.28 else 0.0)
		if _rng.randf() > keep * (1.0 if z < 25.0 else 0.45) or wd < 0.3 or (z < 19.0 and absf(x - 1.0) < 9.0) or not _may_grow(x, z) or _rut(x, z) > 0.1:
			continue
		var key := ("fardry" if _rng.randf() < 0.68 else "fargreen") + ("" if z < 25.0 else "_back")
		if not lists.has(key):
			lists[key] = [[], PackedColorArray()]
		var s := _rng.randf_range(0.7, 1.5)
		lists[key][0].append(Transform3D(Basis(Vector3.UP, _rng.randf() * TAU).scaled_local(Vector3.ONE * s), Vector3(x, _top(x, z) - 0.02, z)))
		var v := _rng.randf_range(0.7, 1.15)
		lists[key][1].append(Color(v, v, v * 0.95))
		made_far += 1
	var mat := ShaderMaterial.new()
	mat.shader = PLANT
	for key: String in lists:
		var reach := 30.0 if key.ends_with("_back") else (38.0 if key.begins_with("far") else 45.0)
		_scatter(meshes[key.trim_suffix("_back")], lists[key][0], lists[key][1], mat, reach, false)
