extends SceneTree
## Builds the weathered stone wayside shrine mesh used by game/world/shrine.tscn:
##   Godot_console --headless --path . --script res://tools/build_shrine.gd
## Writes game/world/shrine_wayside.res (an ArrayMesh: surface 0 stone, 1 moss, 2 old iron).
## Look only: stepped footing, a squared pedestal with an iron flame bowl, four leaning posts and a
## gabled slab roof (open on every side so the flame reads from any direction), moss on the steps
## and the roof's back. No inscriptions or symbols. Base at y = 0, about 2.6 m tall, 2.1 m wide.

const OUT := "res://game/world/shrine_wayside.res"

var rng := RandomNumberGenerator.new()


func _initialize() -> void:
	rng.seed = 7731
	var stone := SurfaceTool.new()
	var moss := SurfaceTool.new()
	var iron := SurfaceTool.new()
	for s in [stone, moss, iron]:
		s.begin(Mesh.PRIMITIVE_TRIANGLES)

	# Footing: two worn steps, built from several chunky blocks each so the outline is uneven.
	for i in 7:
		var a := TAU * i / 7.0 + 0.3
		var p := Vector3(cos(a) * 0.68, 0.11, sin(a) * 0.68)
		_block(stone, p, Vector3(rng.randf_range(0.7, 0.85), 0.22, rng.randf_range(0.65, 0.8)), Basis(Vector3.UP, a + rng.randf_range(-0.3, 0.3)), 0.10)
	_block(stone, Vector3(0, 0.11, 0), Vector3(1.5, 0.22, 1.5), Basis(Vector3.UP, 0.2), 0.06)
	for i in 5:
		var a := TAU * i / 5.0 + 0.9
		var p := Vector3(cos(a) * 0.55, 0.33, sin(a) * 0.55)
		_block(stone, p, Vector3(rng.randf_range(0.6, 0.75), 0.2, rng.randf_range(0.55, 0.7)), Basis(Vector3.UP, a + rng.randf_range(-0.25, 0.25)), 0.09)
	_block(stone, Vector3(0, 0.33, 0), Vector3(1.1, 0.2, 1.1), Basis(Vector3.UP, -0.15), 0.05)

	# Pedestal and capstone.
	_block(stone, Vector3(0, 0.86, 0), Vector3(0.74, 0.92, 0.74), Basis(Vector3.UP, 0.12) * Basis(Vector3.RIGHT, 0.015), 0.07)
	_block(stone, Vector3(0, 1.36, 0), Vector3(0.98, 0.14, 0.98), Basis(Vector3.UP, -0.1), 0.05)
	# a worn lower course on the pedestal (courses of stone read as hand-laid)
	_block(stone, Vector3(0.03, 0.62, 0.02), Vector3(0.82, 0.12, 0.82), Basis(Vector3.UP, 0.2), 0.05)

	# Posts: four square posts leaning a hair, each with a plinth stone and a capital.
	var corners := [Vector2(-0.68, -0.56), Vector2(0.68, -0.56), Vector2(0.68, 0.56), Vector2(-0.68, 0.56)]
	for c in corners:
		var lean := Basis(Vector3.RIGHT, rng.randf_range(-0.025, 0.025)) * Basis(Vector3.FORWARD, rng.randf_range(-0.025, 0.025))
		_block(stone, Vector3(c.x, 0.55, c.y), Vector3(0.3, 0.2, 0.3), Basis(Vector3.UP, rng.randf_range(-0.2, 0.2)), 0.08)
		_block(stone, Vector3(c.x, 1.28, c.y), Vector3(0.22, 1.5, 0.22), lean, 0.05)
		_block(stone, Vector3(c.x, 2.04, c.y), Vector3(0.32, 0.14, 0.32), Basis(Vector3.UP, rng.randf_range(-0.15, 0.15)), 0.05)
	# Lintels (long sides) and the gable ridge.
	for z in [-0.56, 0.56]:
		_block(stone, Vector3(0, 2.18, z), Vector3(1.78, 0.16, 0.24), Basis(Vector3.FORWARD, rng.randf_range(-0.01, 0.01)), 0.04)
	# Roof: two sloped slabs and a ridge stone, overhanging.
	var pitch := 0.5
	_block(stone, Vector3(0, 2.42, -0.38), Vector3(2.15, 0.15, 0.92), Basis(Vector3.RIGHT, -pitch), 0.05)
	_block(stone, Vector3(0, 2.42, 0.38), Vector3(2.15, 0.15, 0.92), Basis(Vector3.RIGHT, pitch), 0.05)
	_block(stone, Vector3(0, 2.66, 0), Vector3(2.2, 0.17, 0.26), Basis.IDENTITY, 0.05)
	# Moss: soft low patches on the steps and a skirt on the roof's back slope.
	for i in 6:
		var a := TAU * i / 6.0 + 0.5
		_block(moss, Vector3(cos(a) * 0.88, 0.235, sin(a) * 0.88), Vector3(0.7, 0.05, 0.4), Basis(Vector3.UP, a + 0.8), 0.25)
	for i in 4:
		var a := TAU * i / 4.0 + 1.3
		_block(moss, Vector3(cos(a) * 0.62, 0.45, sin(a) * 0.62), Vector3(0.5, 0.045, 0.32), Basis(Vector3.UP, a), 0.25)
	_block(moss, Vector3(0.1, 2.5, -0.62), Vector3(1.3, 0.05, 0.5), Basis(Vector3.RIGHT, -pitch), 0.2)
	_block(moss, Vector3(-0.5, 2.52, 0.5), Vector3(0.7, 0.05, 0.4), Basis(Vector3.RIGHT, pitch), 0.2)
	for c in corners:
		_block(moss, Vector3(c.x, 0.16, c.y) * Vector3(1.0, 1.0, 1.0) + Vector3(0.0, 0.5, 0.0), Vector3(0.36, 0.34, 0.36), Basis(Vector3.UP, rng.randf() * TAU), 0.3)

	# The flame bowl: a lathe-turned iron bowl on three short legs, and a rim ring.
	var bowl := [Vector2(0.0, 0.0), Vector2(0.16, 0.0), Vector2(0.26, 0.07), Vector2(0.34, 0.2), Vector2(0.37, 0.27), Vector2(0.32, 0.27), Vector2(0.25, 0.18), Vector2(0.0, 0.13)]
	_lathe(iron, Vector3(0, 1.43, 0), bowl, 10)
	for k in 3:
		var a := TAU * k / 3.0
		_block(iron, Vector3(cos(a) * 0.21, 1.445, sin(a) * 0.21), Vector3(0.06, 0.07, 0.06), Basis(Vector3.UP, a), 0.0)
	# Iron hoops round the posts at the top (rust-dark bands) and a small hanging ring on the ridge.
	for c in corners:
		_block(iron, Vector3(c.x, 1.9, c.y), Vector3(0.25, 0.05, 0.25), Basis.IDENTITY, 0.0)

	var mesh := ArrayMesh.new()
	for pair in [[stone, _stone_mat()], [moss, _moss_mat()], [iron, _iron_mat()]]:
		var st: SurfaceTool = pair[0]
		st.generate_normals()
		st.index()
		st.set_material(pair[1])
		st.commit(mesh)
	var err := ResourceSaver.save(mesh, OUT)
	print("saved ", OUT, " ", error_string(err), "  aabb ", mesh.get_aabb())
	quit()


func _stone_mat() -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_texture = load("res://assets/textures_painted/cliff/color.png")
	m.albedo_color = Color(0.88, 0.82, 0.72)
	m.normal_enabled = true
	m.normal_texture = load("res://assets/textures_painted/cliff/normal.png")
	m.normal_scale = 0.9
	m.uv1_triplanar = true
	m.uv1_scale = Vector3(0.55, 0.55, 0.55)
	m.roughness = 0.95
	m.metallic_specular = 0.15
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	return m


func _moss_mat() -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_texture = load("res://assets/textures_painted/moss/color.png")
	m.albedo_color = Color(0.3, 0.38, 0.22)
	m.uv1_triplanar = true
	m.uv1_scale = Vector3(1.2, 1.2, 1.2)
	m.roughness = 1.0
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	return m


func _iron_mat() -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(0.1, 0.085, 0.075)
	m.metallic = 0.55
	m.roughness = 0.55
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	return m


## A box with every corner pushed about (jag = share of the size), rotated by `basis`. Flat faces.
func _block(st: SurfaceTool, center: Vector3, size: Vector3, basis: Basis, jag: float) -> void:
	var h := size * 0.5
	var c: Array[Vector3] = []
	for i in 8:
		var v := Vector3(h.x if i & 1 else -h.x, h.y if i & 2 else -h.y, h.z if i & 4 else -h.z)
		v += Vector3(rng.randf_range(-1, 1) * size.x, rng.randf_range(-1, 1) * size.y * 0.5, rng.randf_range(-1, 1) * size.z) * jag * 0.5
		c.append(center + basis * v)
	var faces := [[0, 2, 3, 1], [4, 5, 7, 6], [0, 1, 5, 4], [2, 6, 7, 3], [0, 4, 6, 2], [1, 3, 7, 5]]
	for f: Array in faces:
		var a: Vector3 = c[f[0]]
		var b: Vector3 = c[f[1]]
		var cc: Vector3 = c[f[2]]
		var d: Vector3 = c[f[3]]
		var n := (b - a).cross(cc - a)
		var mid := (a + b + cc + d) * 0.25
		if n.dot(mid - center) > 0.0:
			for v in [a, cc, b, a, d, cc]:
				st.add_vertex(v)
		else:
			for v in [a, b, cc, a, cc, d]:
				st.add_vertex(v)


## A solid of revolution (profile of [radius, height]), double-sided material.
func _lathe(st: SurfaceTool, origin: Vector3, profile: Array, segs: int) -> void:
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
