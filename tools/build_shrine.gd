extends SceneTree
## Builds the weathered stone wayside shrine mesh used by game/world/shrine.tscn:
##   Godot_console --headless --path . --script res://tools/build_shrine.gd
## Writes game/world/shrine_wayside.res (an ArrayMesh: surface 0 stone, 1 moss, 2 old iron).
## Look only: two worn steps, a pedestal laid in courses with an iron flame bowl, four posts of stacked stones and
## a gabled roof of overlapping stone slates (open on every side so the flame reads from any direction), cushions
## of moss on the steps and the roof. No inscriptions or symbols. Base at y = 0, about 2.7 m tall, 2.2 m wide.
## (Round 7, 2026-12-25: every stone is its own block with worn, rounded edges. The old one was made of whole
## beams in a streaky texture and looked like timber.)

const OUT := "res://game/world/shrine_wayside.res"
const PITCH := 0.5

var rng := RandomNumberGenerator.new()


func _initialize() -> void:
	rng.seed = 7731
	var stone := SurfaceTool.new()
	var moss := SurfaceTool.new()
	var iron := SurfaceTool.new()
	for s in [stone, moss, iron]:
		s.begin(Mesh.PRIMITIVE_TRIANGLES)

	# Two worn steps, each a ring of flat stones round a middle slab.
	for i in 8:
		var a := TAU * i / 8.0 + 0.3
		_stone(stone, Vector3(cos(a) * 0.74, 0.1, sin(a) * 0.74), Vector3(rng.randf_range(0.5, 0.62), rng.randf_range(0.18, 0.24), rng.randf_range(0.46, 0.6)),
				Basis(Vector3.UP, -a + PI * 0.5 + rng.randf_range(-0.12, 0.12)) * _lean(0.03), 0.045, 0.1)
	_stone(stone, Vector3(0, 0.1, 0), Vector3(1.3, 0.2, 1.3), Basis(Vector3.UP, 0.2), 0.03, 0.03)
	for i in 6:
		var a := TAU * i / 6.0 + 0.9
		_stone(stone, Vector3(cos(a) * 0.52, 0.31, sin(a) * 0.52), Vector3(rng.randf_range(0.46, 0.58), rng.randf_range(0.18, 0.22), rng.randf_range(0.4, 0.5)),
				Basis(Vector3.UP, -a + PI * 0.5 + rng.randf_range(-0.12, 0.12)) * _lean(0.025), 0.04, 0.09)
	_stone(stone, Vector3(0, 0.31, 0), Vector3(0.9, 0.2, 0.9), Basis(Vector3.UP, -0.15), 0.03, 0.03)

	# The pedestal: four courses, four stones each, turned about on every other course like real masonry.
	var y := 0.41
	for k in 4:
		var h: float = [0.24, 0.21, 0.23, 0.2][k]
		var wide := 0.76 - 0.02 * k
		for q in 4:
			var turn := Basis(Vector3.UP, 0.1 + PI * 0.5 * q + (0.02 if k % 2 == 0 else -0.03))
			var long := wide * (0.62 if k % 2 == 0 else 0.5)
			var at := turn * Vector3(wide * 0.5 - long * 0.5, 0.0, wide * 0.25 + 0.01) * Vector3(1, 1, 1)
			if k % 2 == 1:
				at = turn * Vector3(-(wide * 0.5 - long * 0.5), 0.0, wide * 0.25 + 0.01)
			_stone(stone, at + Vector3(0, y + h * 0.5, 0), Vector3(long, h - 0.012, wide * 0.5), turn * _lean(0.012), 0.028, 0.045)
		y += h
	_stone(stone, Vector3(0, 0.85, 0), Vector3(0.6, 0.86, 0.6), Basis(Vector3.UP, 0.1), 0.02, 0.0, 0.45)   # the dark core behind the joints
	_stone(stone, Vector3(0, 1.36, 0), Vector3(1.0, 0.15, 1.0), Basis(Vector3.UP, -0.08), 0.04, 0.035)      # the capstone

	# Posts: a foot stone, four stacked stones that don't quite line up, and a wider capital.
	var corners := [Vector2(-0.68, -0.56), Vector2(0.68, -0.56), Vector2(0.68, 0.56), Vector2(-0.68, 0.56)]
	for c: Vector2 in corners:
		_stone(stone, Vector3(c.x, 0.48, c.y), Vector3(0.36, 0.26, 0.36), Basis(Vector3.UP, rng.randf_range(-0.2, 0.2)), 0.04, 0.07)
		var py := 0.6
		var cuts := [0.38, 0.3, 0.36, 0.33]
		cuts.shuffle()
		for h: float in cuts:
			var off := Vector3(rng.randf_range(-0.012, 0.012), 0, rng.randf_range(-0.012, 0.012))
			_stone(stone, Vector3(c.x, py + h * 0.5, c.y) + off, Vector3(rng.randf_range(0.255, 0.28), h - 0.004, rng.randf_range(0.255, 0.28)),
					Basis(Vector3.UP, rng.randf_range(-0.07, 0.07)) * _lean(0.01), 0.02, 0.035)
			py += h
		_stone(stone, Vector3(c.x, 2.03, c.y), Vector3(0.37, 0.15, 0.37), Basis(Vector3.UP, rng.randf_range(-0.12, 0.12)), 0.04, 0.05)

	# Lintels: two stones meeting over each long side, one over each short side.
	for z: float in [-0.56, 0.56]:
		_stone(stone, Vector3(-0.45, 2.18, z), Vector3(0.9, 0.17, 0.25), _lean(0.012), 0.03, 0.03)
		_stone(stone, Vector3(0.45, 2.18, z), Vector3(0.88, 0.16, 0.25), _lean(0.012), 0.03, 0.03)
	for x: float in [-0.72, 0.72]:
		_stone(stone, Vector3(x, 2.17, 0), Vector3(0.22, 0.15, 0.9), _lean(0.012), 0.03, 0.03)

	# The roof: stone slates in three overlapping rows a side, on a thin dark bed, under a row of ridge stones.
	for side: float in [-1.0, 1.0]:
		var tilt := Basis(Vector3.RIGHT, PITCH * side)
		var down := tilt * Vector3(0, 0, side)
		var up := tilt * Vector3.UP
		var top := Vector3(0, 2.63, 0)
		_stone(stone, top + down * 0.46 - up * 0.035, Vector3(2.04, 0.09, 0.96), tilt, 0.01, 0.0, 0.5)
		for row in 3:
			var x := -1.08 - rng.randf_range(0.0, 0.05)
			while x < 0.98:
				var w := minf(rng.randf_range(0.34, 0.56), 1.1 - x)
				if 1.1 - (x + w) < 0.2:
					w = 1.1 - x + rng.randf_range(0.0, 0.05)
				var at := top + down * (0.2 + 0.3 * row + rng.randf_range(-0.02, 0.03)) + up * (0.035 + rng.randf_range(0.0, 0.012))
				# each slate lies on the one below it, so its lower edge lifts a little
				_stone(stone, at + Vector3(x + w * 0.5, 0, 0), Vector3(w - 0.015, 0.065, 0.4), tilt * Basis(Vector3.RIGHT, -0.07 * side) * _lean(0.02), 0.018, 0.05)
				x += w
	var rx := -1.1
	while rx < 1.0:
		var w := minf(rng.randf_range(0.42, 0.58), 1.1 - rx)
		_stone(stone, Vector3(rx + w * 0.5, 2.69, 0), Vector3(w - 0.012, 0.15, 0.27), _lean(0.02), 0.045, 0.05)
		rx += w

	# Moss: soft cushions where water sits, on the steps, round the feet of the posts, on the capstone's back
	# corners and thickest on the roof.
	for i in 16:
		var a := rng.randf() * TAU
		_moss(moss, Vector3(cos(a), 0, sin(a)) * rng.randf_range(0.7, 0.96) + Vector3(0, 0.19, 0), Vector3.UP, rng.randf_range(0.08, 0.2))
	for i in 9:
		var a := rng.randf() * TAU
		_moss(moss, Vector3(cos(a), 0, sin(a)) * rng.randf_range(0.5, 0.7) + Vector3(0, 0.4, 0), Vector3.UP, rng.randf_range(0.06, 0.14))
	for c: Vector2 in corners:
		for k in 2:
			_moss(moss, Vector3(c.x + rng.randf_range(-0.14, 0.14), 0.6, c.y + rng.randf_range(-0.14, 0.14)), Vector3.UP, rng.randf_range(0.06, 0.1))
	for p: Vector3 in [Vector3(-0.42, 1.43, -0.4), Vector3(0.4, 1.43, -0.43), Vector3(0.45, 1.43, 0.3)]:
		_moss(moss, p, Vector3.UP, rng.randf_range(0.06, 0.1))
	for side: float in [-1.0, 1.0]:
		var tilt := Basis(Vector3.RIGHT, PITCH * side)
		for i in (15 if side < 0.0 else 9):
			var at := Vector3(0, 2.63, 0) + tilt * Vector3(rng.randf_range(-1.0, 1.0), 0.075, side * rng.randf_range(0.12, 0.92))
			_moss(moss, at, tilt * Vector3.UP, rng.randf_range(0.07, 0.19))
	for i in 5:
		_moss(moss, Vector3(rng.randf_range(-0.95, 0.95), 2.755, rng.randf_range(-0.06, 0.06)), Vector3.UP, rng.randf_range(0.06, 0.11))

	# The flame bowl: a lathe-turned iron bowl on three short legs.
	var bowl := [Vector2(0.0, 0.0), Vector2(0.16, 0.0), Vector2(0.26, 0.07), Vector2(0.34, 0.2), Vector2(0.37, 0.27), Vector2(0.32, 0.27), Vector2(0.25, 0.18), Vector2(0.0, 0.13)]
	_lathe(iron, Vector3(0, 1.45, 0), bowl, 14)
	for k in 3:
		var a := TAU * k / 3.0
		_stone(iron, Vector3(cos(a) * 0.21, 1.455, sin(a) * 0.21), Vector3(0.06, 0.07, 0.06), Basis(Vector3.UP, a), 0.01, 0.0)
	iron.generate_normals()

	var mesh := ArrayMesh.new()
	for pair in [[stone, _stone_mat()], [moss, _moss_mat()], [iron, _iron_mat()]]:
		var st: SurfaceTool = pair[0]
		st.index()
		st.set_material(pair[1])
		st.commit(mesh)
	var tris := 0
	for i in mesh.get_surface_count():
		tris += mesh.surface_get_array_index_len(i) / 3
	var err := ResourceSaver.save(mesh, OUT)
	print("saved ", OUT, " ", error_string(err), "  aabb ", mesh.get_aabb(), "  triangles ", tris)
	quit()


func _stone_mat() -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_texture = load("res://assets/textures_painted/cave_rock/color.png")
	m.albedo_color = Color(1.5, 1.46, 1.38)
	m.vertex_color_use_as_albedo = true
	m.normal_enabled = true
	m.normal_texture = load("res://assets/textures_painted/cave_rock/normal.png")
	m.normal_scale = 0.8
	m.uv1_triplanar = true
	m.uv1_scale = Vector3(0.8, 0.8, 0.8)
	m.roughness = 0.95
	m.metallic_specular = 0.15
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	return m


func _moss_mat() -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_texture = load("res://assets/textures_painted/moss/color.png")
	m.albedo_color = Color(0.6, 0.7, 0.42)
	m.vertex_color_use_as_albedo = true
	m.uv1_triplanar = true
	m.uv1_scale = Vector3(2.2, 2.2, 2.2)
	m.roughness = 1.0
	m.metallic_specular = 0.05
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	return m


func _iron_mat() -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(0.1, 0.085, 0.075)
	m.metallic = 0.55
	m.roughness = 0.55
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	return m


func _lean(by: float) -> Basis:
	return Basis(Vector3.RIGHT, rng.randf_range(-by, by)) * Basis(Vector3.FORWARD, rng.randf_range(-by, by))


## One stone: a box with rounded edges (`bevel` metres), its corners pushed about (`jag`, a share of the size),
## in its own shade, darker toward the ground. Each flat side keeps its own normal and the bevels blend between them.
func _stone(st: SurfaceTool, center: Vector3, size: Vector3, basis: Basis, bevel: float, jag: float, shade := 0.0) -> void:
	var h := size * 0.5
	var b := minf(bevel, minf(h.x, minf(h.y, h.z)) * 0.6)
	var tone := shade if shade > 0.0 else rng.randf_range(0.72, 1.0)
	var warm := rng.randf_range(-0.04, 0.05)
	var pos: Array[Vector3] = []    # corner * 3 + axis
	var nor: Array[Vector3] = []
	var col: Array[Color] = []
	for i in 8:
		var sg := Vector3(1 if i & 1 else -1, 1 if i & 2 else -1, 1 if i & 4 else -1)
		var v := h * sg + Vector3(rng.randf_range(-1, 1) * size.x, rng.randf_range(-1, 1) * size.y * 0.5, rng.randf_range(-1, 1) * size.z) * jag * 0.5
		for axis in 3:
			var inset := Vector3(b, b, b)
			inset[axis] = 0.0
			var n := Vector3.ZERO
			n[axis] = sg[axis]
			var p := center + basis * (v - sg * inset)
			var t := tone * lerpf(0.55, 1.0, smoothstep(0.0, 0.5, p.y)) * (1.0 if sg.y > 0.0 else 0.86)
			pos.append(p)
			nor.append((basis * n).normalized())
			col.append(Color(clampf(t * (1.0 + warm), 0, 1), clampf(t, 0, 1), clampf(t * (1.0 - warm), 0, 1)))
	var quads: Array = []
	for axis in 3:
		var u := (axis + 1) % 3
		var w := (axis + 2) % 3
		for s in 2:   # the six sides
			var base := s << axis
			quads.append([base * 3 + axis, (base | 1 << u) * 3 + axis, (base | 1 << u | 1 << w) * 3 + axis, (base | 1 << w) * 3 + axis])
		for k in 4:   # the four edges that run along this axis
			var e0 := ((k & 1) << u) | ((k >> 1) << w)
			var e1 := e0 | 1 << axis
			quads.append([e0 * 3 + u, e1 * 3 + u, e1 * 3 + w, e0 * 3 + w])
	for q: Array in quads:
		_tri(st, center, pos, nor, col, q[0], q[1], q[2])
		_tri(st, center, pos, nor, col, q[0], q[2], q[3])
	for i in 8:
		_tri(st, center, pos, nor, col, i * 3, i * 3 + 1, i * 3 + 2)


## One triangle, turned to face away from the stone's middle.
func _tri(st: SurfaceTool, center: Vector3, pos: Array[Vector3], nor: Array[Vector3], col: Array[Color], a: int, b: int, c: int) -> void:
	var n := (pos[b] - pos[a]).cross(pos[c] - pos[a])
	var order := [a, c, b] if n.dot((pos[a] + pos[b] + pos[c]) / 3.0 - center) > 0.0 else [a, b, c]
	for k: int in order:
		st.set_color(col[k])
		st.set_normal(nor[k])
		st.add_vertex(pos[k])


## A cushion of moss: a low dome with a ragged edge that sinks into the stone, darker at the rim.
func _moss(st: SurfaceTool, at: Vector3, up: Vector3, r: float) -> void:
	var side := up.cross(Vector3.FORWARD if absf(up.z) < 0.7 else Vector3.RIGHT).normalized()
	var fwd := side.cross(up)
	var h := r * rng.randf_range(0.24, 0.36)
	var stretch := rng.randf_range(0.7, 1.35)
	var phase := rng.randf() * TAU
	const SEG := 9
	const RINGS := 3
	var ragged: Array[float] = []
	for i in SEG:
		ragged.append(rng.randf_range(0.82, 1.12))
	var tone := rng.randf_range(0.7, 1.0)
	var ring_at := func(j: int, i: int) -> Array:
		var f := float(j) / RINGS
		var a := TAU * (i % SEG) / SEG + phase
		var rr := r * f * lerpf(1.0, ragged[i % SEG], f)
		var out := side * cos(a) * stretch + fwd * sin(a) / stretch
		var v := at + out * rr + up * (h * (1.0 - f * f) - 0.004)
		var n := (up * (1.0 - 0.6 * f) + out * f * 0.8).normalized()
		var t := tone * lerpf(1.0, 0.55, f * f)
		return [v, n, Color(t, t, t)]
	for j in RINGS:
		for i in SEG:
			var a: Array = ring_at.call(j, i)
			var b: Array = ring_at.call(j, i + 1)
			var c: Array = ring_at.call(j + 1, i + 1)
			var d: Array = ring_at.call(j + 1, i)
			for t: Array in ([[a, c, d]] if j == 0 else [[a, b, c], [a, c, d]]):
				var n: Vector3 = (t[1][0] - t[0][0]).cross(t[2][0] - t[0][0])
				for v: Array in ([t[0], t[2], t[1]] if n.dot(up) > 0.0 else t):
					st.set_color(v[2])
					st.set_normal(v[1])
					st.add_vertex(v[0])


## A solid of revolution (profile of [radius, height]), double-sided material.
func _lathe(st: SurfaceTool, origin: Vector3, profile: Array, segs: int) -> void:
	st.set_color(Color.WHITE)
	st.set_normal(Vector3.UP)
	for i in profile.size() - 1:
		var p0: Vector2 = profile[i]
		var p1: Vector2 = profile[i + 1]
		for k in segs:
			var a0 := TAU * k / segs
			var a1 := TAU * (k + 1) / segs
			var v00 := origin + Vector3(cos(a0) * p0.x, p0.y, sin(a0) * p0.x)
			var v01 := origin + Vector3(cos(a1) * p0.x, p0.y, sin(a1) * p0.x)
			var v10 := origin + Vector3(cos(a0) * p1.x, p1.y, sin(a0) * p1.x)
			var v11 := origin + Vector3(cos(a1) * p1.x, p1.y, sin(a1) * p1.x)
			for v in [v00, v01, v11, v00, v11, v10]:
				st.add_vertex(v)
