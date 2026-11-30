extends RefCounted
## The sewer's running slime and foul water (shaders/slime_flow.gdshader, sewer_water.gdshader):
## the materials, and the shapes the slime takes: a sheet falling from a drain mouth, a stream
## creeping along a floor and down steps, a round splash, and the drops thrown up where it lands.
## Used by CastleWorks (the water) and CastleDressing (everything the drains pour). Looks only.

const FLOW_SHADER := preload("res://game/world/shaders/slime_flow.gdshader")
const WATER_SHADER := preload("res://game/world/shaders/sewer_water.gdshader")

static var _noise: NoiseTexture2D
static var _normal: NoiseTexture2D


static func _textures() -> void:
	if _noise:
		return
	var n := FastNoiseLite.new()
	n.seed = 31
	n.frequency = 0.022
	n.fractal_octaves = 3
	_noise = NoiseTexture2D.new()
	_noise.noise = n
	_noise.seamless = true
	_noise.width = 256
	_noise.height = 256
	var m := FastNoiseLite.new()
	m.seed = 7
	m.frequency = 0.03
	m.fractal_octaves = 3
	_normal = NoiseTexture2D.new()
	_normal.noise = m
	_normal.as_normal_map = true
	_normal.bump_strength = 5.0
	_normal.seamless = true
	_normal.width = 256
	_normal.height = 256


static func flow_material(params := {}) -> ShaderMaterial:
	_textures()
	var mat := ShaderMaterial.new()
	mat.shader = FLOW_SHADER
	mat.set_shader_parameter("noise_tex", _noise)
	mat.set_shader_parameter("normal_tex", _normal)
	for k: String in params:
		mat.set_shader_parameter(k, params[k])
	return mat


static func water_material() -> ShaderMaterial:
	_textures()
	var mat := ShaderMaterial.new()
	mat.shader = WATER_SHADER
	mat.set_shader_parameter("noise_tex", _noise)
	mat.set_shader_parameter("normal_tex", _normal)
	return mat


static func _mesh_node(st: SurfaceTool, mat: Material) -> MeshInstance3D:
	st.generate_tangents()
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return mi


## A grid of rows (each an Array of points across) as one smooth surface. `v` is each row's
## distance along the flow, `alpha` its fade.
static func _grid(rows: Array, v: PackedFloat32Array, alpha: PackedFloat32Array, mat: Material) -> MeshInstance3D:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var cols: int = (rows[0] as PackedVector3Array).size()
	for i in rows.size() - 1:
		for k in cols - 1:
			for c: Vector2i in [Vector2i(i, k), Vector2i(i, k + 1), Vector2i(i + 1, k), Vector2i(i, k + 1), Vector2i(i + 1, k + 1), Vector2i(i + 1, k)]:
				var row: PackedVector3Array = rows[c.x]
				var along: Vector3 = (rows[mini(c.x + 1, rows.size() - 1)] as PackedVector3Array)[c.y] - (rows[maxi(c.x - 1, 0)] as PackedVector3Array)[c.y]
				var across: Vector3 = row[mini(c.y + 1, cols - 1)] - row[maxi(c.y - 1, 0)]
				var n := along.cross(across)
				st.set_normal(n.normalized() if n.length_squared() > 1e-10 else Vector3.UP)
				st.set_uv(Vector2(float(c.y) / (cols - 1), v[c.x]))
				st.set_color(Color(1, 1, 1, alpha[c.x]))
				st.add_vertex(row[c.y])
	return _mesh_node(st, mat)


## Slime pouring from a drain: out over the sill (`lip`, facing `out`) and down in an arc to the
## height `base_y`, a rounded rope `w` wide that spreads a little as it falls.
static func sheet(lip: Vector3, out: Vector3, base_y: float, w: float, mat: Material) -> MeshInstance3D:
	var side := Vector3.UP.cross(out).normalized()
	var drop := maxf(lip.y - base_y, 0.05)
	var rows: Array = []
	var v := PackedFloat32Array()
	var alpha := PackedFloat32Array()
	var along := 0.0
	var prev := lip - out * 0.14
	var n := 22
	for i in n + 1:
		var centre: Vector3
		if i <= 2:
			centre = lip - out * 0.14 * (1.0 - i / 2.0) + Vector3(0, 0.015 * (1.0 - i / 2.0), 0)
		else:
			var u := float(i - 2) / (n - 2)
			centre = lip + out * 0.42 * u - Vector3.UP * drop * u * u
		var t := float(i) / n
		along += centre.distance_to(prev)
		prev = centre
		var width := w * (1.0 - 0.28 * sin(t * PI) + 0.18 * t)
		var row := PackedVector3Array()
		for k in 7:
			var a := k / 6.0 - 0.5
			row.append(centre + side * a * width + out * 0.11 * cos(a * PI) * minf(t * 5.0, 1.0))
		rows.append(row)
		v.append(along)
		alpha.append(clampf(t * 8.0, 0.0, 1.0))
	return _grid(rows, v, alpha, mat)


## A stream lying on the floor along `path` (points on the floor surface, upstream first; steps
## are two points above one another). `w` is its width at the start and at the end.
static func stream(path: PackedVector3Array, w: Vector2, mat: Material, lift := 0.014) -> MeshInstance3D:
	var total := 0.0
	for i in range(1, path.size()):
		total += path[i].distance_to(path[i - 1])
	var rows: Array = []
	var v := PackedFloat32Array()
	var alpha := PackedFloat32Array()
	var along := 0.0
	var side := Vector3.RIGHT
	for i in path.size():
		if i > 0:
			along += path[i].distance_to(path[i - 1])
		var d := path[mini(i + 1, path.size() - 1)] - path[maxi(i - 1, 0)]
		d.y = 0.0
		if d.length() > 0.001:
			side = Vector3.UP.cross(d.normalized())
		var f := along / maxf(total, 0.01)
		var width := lerpf(w.x, w.y, f) * (1.0 + 0.18 * sin(along * 2.3) + 0.1 * sin(along * 5.1 + 1.0))
		var centre := path[i] + Vector3(0, lift, 0) + side * 0.05 * sin(along * 1.9)
		var row := PackedVector3Array()
		for k in 5:
			var a := k / 4.0 - 0.5
			row.append(centre + side * a * width + Vector3(0, 0.022 * cos(a * PI), 0))
		rows.append(row)
		v.append(along)
		alpha.append(clampf(along / 0.35, 0.0, 1.0) * clampf((total - along) / 0.7, 0.0, 1.0))
	return _grid(rows, v, alpha, mat)


## A round splash of slime lying at `at`.
static func splash(at: Vector3, radius: float, mat: Material) -> MeshInstance3D:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var segs := 20
	for i in segs:
		var a0 := TAU * i / segs
		var a1 := TAU * (i + 1) / segs
		# (Clockwise seen from above: Godot's front face.)
		for p: Vector2 in [Vector2.ZERO, Vector2(cos(a0), sin(a0)), Vector2(cos(a1), sin(a1))]:
			st.set_normal(Vector3.UP)
			st.set_uv(p * 0.5 + Vector2(0.5, 0.5))
			st.set_color(Color.WHITE)
			st.add_vertex(at + Vector3(p.x * radius, 0.03 if p == Vector2.ZERO else 0.012, p.y * radius))
	return _mesh_node(st, mat)


## Drops thrown up where the slime lands.
static func drops(at: Vector3, spread: float) -> GPUParticles3D:
	var gp := GPUParticles3D.new()
	gp.amount = 12
	gp.lifetime = 0.55
	gp.preprocess = 1.0
	gp.randomness = 0.6
	var pm := ParticleProcessMaterial.new()
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE
	pm.emission_sphere_radius = spread
	pm.direction = Vector3.UP
	pm.spread = 55.0
	pm.initial_velocity_min = 0.5
	pm.initial_velocity_max = 1.5
	pm.gravity = Vector3(0, -6.0, 0)
	pm.scale_min = 0.4
	pm.scale_max = 1.2
	gp.process_material = pm
	var ball := SphereMesh.new()
	ball.radius = 0.028
	ball.height = 0.056
	ball.radial_segments = 6
	ball.rings = 3
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(0.13, 0.24, 0.07)
	m.roughness = 0.1
	m.emission_enabled = true
	m.emission = Color(0.18, 0.32, 0.08)
	m.emission_energy_multiplier = 0.2
	ball.material = m
	gp.draw_pass_1 = ball
	gp.position = at + Vector3(0, 0.03, 0)
	gp.visibility_aabb = AABB(Vector3(-1, -0.5, -1), Vector3(2, 1.5, 2))
	gp.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return gp
