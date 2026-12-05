extends RefCounted
## Water (Gullet area 8): the river through the camp and the Excavation, the waterfalls in the Excavation's south wall,
## splash particles and the water textures and material. One object is kept for the whole build so the textures are made once.
## `g` is the Gullet node (game/world/gullet.gd): shared helpers (_box, _timber, _asset, _rock_chunk...), the layout
## tables (Gullet.CARVES...) and the root all nodes are added to. Split out of gullet.gd on 2026-12-04 (architecture
## artist, no visual change): same nodes, same order, same random calls as before.

var g: Gullet


func _init(gullet: Gullet) -> void:
	g = gullet


func build_river() -> void:
	for path in Gullet.RIVER:
		var stream := WaterStream.new()
		var pts := PackedVector3Array()
		for p in path:
			pts.append(Vector3(p[0], 0.0, p[1]))
		stream.points = pts
		stream.width = Gullet.RIVER_WIDTH
		stream.shader_material = _water_material()
		g.add_child(stream)
		# Smooth wet stones along the banks.
		var rng := RandomNumberGenerator.new()
		rng.seed = 5
		for i in pts.size() - 1:
			var a := pts[i]
			var b := pts[i + 1]
			var side := (b - a).cross(Vector3.UP).normalized()
			for k in 4:
				var base := a.lerp(b, rng.randf())
				var sgn := 1.0 if rng.randf() < 0.5 else -1.0
				g._rock_chunk(base + side * sgn * (Gullet.RIVER_WIDTH * 0.5 + rng.randf_range(0.0, 0.3)) + Vector3(0, 0.1, 0), rng.randf_range(0.15, 0.4))


## The two noise textures shared by the river, the pools and the falls.
var _water_normal: NoiseTexture2D
var _water_noise: NoiseTexture2D


func _water_textures() -> void:
	if _water_normal:
		return
	var n1 := FastNoiseLite.new()
	n1.frequency = 0.03
	n1.fractal_octaves = 4
	_water_normal = NoiseTexture2D.new()
	_water_normal.noise = n1
	_water_normal.as_normal_map = true
	_water_normal.bump_strength = 5.0
	_water_normal.seamless = true
	_water_normal.width = 256
	_water_normal.height = 256
	var n2 := FastNoiseLite.new()
	n2.frequency = 0.025
	n2.seed = 9
	n2.fractal_octaves = 3
	_water_noise = NoiseTexture2D.new()
	_water_noise.noise = n2
	_water_noise.seamless = true
	_water_noise.width = 256
	_water_noise.height = 256


func _water_material(flow := Vector2.ZERO) -> ShaderMaterial:
	_water_textures()
	var sm := ShaderMaterial.new()
	sm.shader = load("res://game/world/shaders/cave_water.gdshader")
	sm.set_shader_parameter("normal_tex", _water_normal)
	sm.set_shader_parameter("noise_tex", _water_noise)
	sm.set_shader_parameter("flow", flow)
	return sm


## Little white droplets that leap and fall, for waterfall bases.
func _splash(pos: Vector3, radius: float) -> void:
	var gp := GPUParticles3D.new()
	gp.amount = 70
	gp.lifetime = 1.1
	gp.position = pos
	gp.visibility_aabb = AABB(Vector3(-4, -1, -4), Vector3(8, 6, 8))
	gp.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var pm := ParticleProcessMaterial.new()
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE
	pm.emission_sphere_radius = radius
	pm.direction = Vector3(0, 1, 0.4)
	pm.spread = 55.0
	pm.initial_velocity_min = 1.0
	pm.initial_velocity_max = 3.2
	pm.gravity = Vector3(0, -6.0, 0)
	pm.scale_min = 0.6
	pm.scale_max = 1.5
	gp.process_material = pm
	var q := QuadMesh.new()
	q.size = Vector2(0.07, 0.07)
	var mat := StandardMaterial3D.new()
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	mat.albedo_color = Color(0.9, 0.96, 1.0, 0.7)
	mat.albedo_texture = g._soft_dot()
	q.material = mat
	gp.draw_pass_1 = q
	g.add_child(gp)


## Waterfalls spilling from clefts in the Excavation's south wall into the river,
## each with a splash pool, rolling mist and a cold glow.
func build_falls() -> void:
	_water_textures()
	var fall_mat := ShaderMaterial.new()
	fall_mat.shader = load("res://game/world/shaders/cave_waterfall.gdshader")
	fall_mat.set_shader_parameter("noise_tex", _water_noise)
	for x in [38.0, 48.0, 57.0]:
		var top := 9.5
		var wallz := 3.9
		var width := 1.5 if x != 48.0 else 2.4
		var sheet := MeshInstance3D.new()
		var qm := QuadMesh.new()
		qm.size = Vector2(width, top)
		qm.subdivide_depth = 24
		qm.subdivide_width = 4
		qm.material = fall_mat
		sheet.mesh = qm
		sheet.position = Vector3(x, top * 0.5, wallz)
		sheet.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		g.add_child(sheet)
		# A rough rock lip the water pours over, and wet boulders at its foot.
		for k in 3:
			g._rock_chunk(Vector3(x + (k - 1) * width * 0.4, top - 0.1, wallz + 0.35), 0.5)
		for k in 6:
			g._rock_chunk(Vector3(x + randf_range(-1.8, 1.8), 0.15, wallz - randf_range(1.8, 2.8)), randf_range(0.2, 0.45))
		var pool := MeshInstance3D.new()
		var pm := QuadMesh.new()
		pm.size = Vector2(5.6, 5.6)
		var pmat := _water_material(Vector2(0.0, -1.0))
		pmat.set_shader_parameter("pool", true)
		pm.material = pmat
		pool.mesh = pm
		pool.rotation.x = -PI / 2.0
		pool.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		pool.position = Vector3(x, 0.08, wallz - 1.1)
		g.add_child(pool)
		_splash(Vector3(x, 0.2, wallz - 0.7), width * 0.35)
		g._fog_volume(RenderingServer.FOG_VOLUME_SHAPE_ELLIPSOID, Vector3(x, 1.4, wallz - 1.0),
				Vector3(5.0, 2.6, 4.0), Color(0.8, 0.9, 1.0), 0.12)
