extends Node3D
## A green fire in an iron bowl on a tripod (the crypt reference sheet's "unholy lighting"): living flame
## tongues, a few embers, a thread of smoke and a light that flickers. Built in code; looks only (no collision).
## Add it where it should stand (its foot at the node's origin).

@export var light_energy := 2.6
@export var light_range := 8.0
@export var scale_up := 1.8

var _light: OmniLight3D
var _phase := 0.0
static var _flame_tex: GradientTexture2D


static func _tex() -> GradientTexture2D:
	if _flame_tex:
		return _flame_tex
	var g := Gradient.new()
	g.set_color(0, Color(1, 1, 1, 1))
	g.set_color(1, Color(1, 1, 1, 0))
	g.set_offset(1, 1.0)
	_flame_tex = GradientTexture2D.new()
	_flame_tex.gradient = g
	_flame_tex.fill = GradientTexture2D.FILL_RADIAL
	_flame_tex.fill_from = Vector2(0.5, 0.5)
	_flame_tex.fill_to = Vector2(0.5, 0.0)
	_flame_tex.width = 64
	_flame_tex.height = 64
	return _flame_tex


func _ready() -> void:
	_phase = randf() * TAU
	var iron := preload("res://levels/common/materials/iron.tres")
	var s := scale_up
	# The stand: three legs and a bowl.
	for k in 3:
		var a := TAU * k / 3.0
		var leg := MeshInstance3D.new()
		var cm := CylinderMesh.new()
		cm.top_radius = 0.025 * s
		cm.bottom_radius = 0.03 * s
		cm.height = 0.8 * s
		cm.radial_segments = 5
		cm.material = iron
		leg.mesh = cm
		leg.position = Vector3(cos(a) * 0.17 * s, 0.4 * s, sin(a) * 0.17 * s)
		leg.rotation = Vector3(sin(a) * 0.18, 0.0, -cos(a) * 0.18)
		add_child(leg)
	var bowl := MeshInstance3D.new()
	var sm := SphereMesh.new()
	sm.radius = 0.3 * s
	sm.height = 0.34 * s
	sm.radial_segments = 10
	sm.rings = 4
	sm.is_hemisphere = true
	sm.material = iron
	bowl.mesh = sm
	bowl.position = Vector3(0, 0.82 * s, 0)
	bowl.rotation.x = PI   # the open side up
	add_child(bowl)
	# The green coals in it.
	var coals := MeshInstance3D.new()
	var disc := CylinderMesh.new()
	disc.top_radius = 0.24 * s
	disc.bottom_radius = 0.24 * s
	disc.height = 0.02
	var cmat := StandardMaterial3D.new()
	cmat.albedo_color = Color(0.1, 0.35, 0.12)
	cmat.emission_enabled = true
	cmat.emission = StoneGlow.EMISSION
	cmat.emission_energy_multiplier = 2.0
	disc.material = cmat
	coals.mesh = disc
	coals.position = Vector3(0, 0.83 * s, 0)
	add_child(coals)
	add_child(_tongues(s))
	add_child(_embers(s))
	add_child(_smoke(s))
	_light = OmniLight3D.new()
	_light.light_color = Color(0.35, 0.95, 0.4)
	_light.light_energy = light_energy
	_light.omni_range = light_range
	_light.omni_attenuation = 1.0
	_light.position = Vector3(0, 1.15 * s, 0)
	_light.distance_fade_enabled = true
	_light.distance_fade_begin = 26.0
	_light.distance_fade_length = 8.0
	add_child(_light)


func _tongues(s: float) -> GPUParticles3D:
	var gp := GPUParticles3D.new()
	gp.amount = 22
	gp.lifetime = 0.8
	gp.preprocess = 1.0
	gp.position = Vector3(0, 0.84 * s, 0)
	gp.visibility_aabb = AABB(Vector3(-1, -0.2, -1), Vector3(2, 2, 2))
	gp.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var pm := ParticleProcessMaterial.new()
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE
	pm.emission_sphere_radius = 0.14 * s
	pm.direction = Vector3.UP
	pm.spread = 12.0
	pm.initial_velocity_min = 0.5 * s
	pm.initial_velocity_max = 0.95 * s
	pm.gravity = Vector3(0, 0.4, 0)
	pm.turbulence_enabled = true
	pm.turbulence_noise_strength = 0.5
	pm.turbulence_noise_scale = 3.0
	pm.scale_min = 0.45 * s
	pm.scale_max = 0.85 * s
	var curve := Curve.new()
	curve.add_point(Vector2(0.0, 0.55))
	curve.add_point(Vector2(0.3, 1.0))
	curve.add_point(Vector2(1.0, 0.0))
	var ct := CurveTexture.new()
	ct.curve = curve
	pm.scale_curve = ct
	var ramp := Gradient.new()
	ramp.set_color(0, Color(0.18, 0.9, 0.16, 0.8))
	ramp.set_color(1, Color(0.02, 0.5, 0.1, 0.0))
	var rt := GradientTexture1D.new()
	rt.gradient = ramp
	pm.color_ramp = rt
	gp.process_material = pm
	var quad := QuadMesh.new()
	quad.size = Vector2(0.62, 0.9)
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	m.vertex_color_use_as_albedo = true
	m.albedo_texture = _tex()
	m.disable_receive_shadows = true
	quad.material = m
	gp.draw_pass_1 = quad
	return gp


func _embers(s: float) -> GPUParticles3D:
	var gp := GPUParticles3D.new()
	gp.amount = 8
	gp.lifetime = 1.6
	gp.preprocess = 1.6
	gp.position = Vector3(0, 0.9 * s, 0)
	gp.visibility_aabb = AABB(Vector3(-1.5, -0.2, -1.5), Vector3(3, 3, 3))
	gp.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var pm := ParticleProcessMaterial.new()
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE
	pm.emission_sphere_radius = 0.15 * s
	pm.direction = Vector3.UP
	pm.spread = 35.0
	pm.initial_velocity_min = 0.3
	pm.initial_velocity_max = 0.8
	pm.gravity = Vector3(0, 0.3, 0)
	pm.turbulence_enabled = true
	pm.turbulence_noise_strength = 0.8
	pm.scale_min = 0.5
	pm.scale_max = 1.0
	gp.process_material = pm
	var ball := SphereMesh.new()
	ball.radius = 0.012
	ball.height = 0.024
	ball.radial_segments = 4
	ball.rings = 2
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_color = Color(0.6, 1.0, 0.4)
	ball.material = m
	gp.draw_pass_1 = ball
	return gp


func _smoke(s: float) -> GPUParticles3D:
	var gp := GPUParticles3D.new()
	gp.amount = 6
	gp.lifetime = 3.2
	gp.preprocess = 3.2
	gp.position = Vector3(0, 1.15 * s, 0)
	gp.visibility_aabb = AABB(Vector3(-2, -0.2, -2), Vector3(4, 4, 4))
	gp.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var pm := ParticleProcessMaterial.new()
	pm.direction = Vector3.UP
	pm.spread = 8.0
	pm.initial_velocity_min = 0.3
	pm.initial_velocity_max = 0.5
	pm.gravity = Vector3(0, 0.05, 0)
	pm.turbulence_enabled = true
	pm.turbulence_noise_strength = 0.35
	pm.scale_min = 0.8
	pm.scale_max = 1.4
	var curve := Curve.new()
	curve.add_point(Vector2(0.0, 0.3))
	curve.add_point(Vector2(1.0, 1.0))
	var ct := CurveTexture.new()
	ct.curve = curve
	pm.scale_curve = ct
	var ramp := Gradient.new()
	ramp.set_color(0, Color(0.3, 0.55, 0.32, 0.22))
	ramp.set_color(1, Color(0.2, 0.3, 0.22, 0.0))
	var rt := GradientTexture1D.new()
	rt.gradient = ramp
	pm.color_ramp = rt
	gp.process_material = pm
	var quad := QuadMesh.new()
	quad.size = Vector2(0.9, 0.9)
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	m.vertex_color_use_as_albedo = true
	m.albedo_texture = _tex()
	m.disable_receive_shadows = true
	quad.material = m
	gp.draw_pass_1 = quad
	return gp


func _process(_delta: float) -> void:
	var t := Time.get_ticks_msec() * 0.001 + _phase
	_light.light_energy = light_energy * (0.8 + 0.2 * sin(t * 8.0) * sin(t * 3.7) + 0.08 * sin(t * 21.0))
