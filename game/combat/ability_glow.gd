class_name AbilityGlow
extends Node3D
## The look of an ability on the ground and round a body: a ring that lies on the ground and a few small sparks. Made
## so that whoever stands in it stays plain to see (playtest, 2026-12-29: Pyre, Hex and Mend hid the enemies).

const RING := preload("res://game/combat/shaders/ground_ring.gdshader")

static var _dot: GradientTexture2D

var ring: MeshInstance3D
var ring_mat: ShaderMaterial
var sparks: GPUParticles3D


## `rise`: how high the sparks climb (metres). `on_rim`: they come from the ring's edge, else from all of it.
static func make(colour: Color, radius: float, amount: float, fill: float, count: int, rise: float, on_rim: bool) -> AbilityGlow:
	var g := AbilityGlow.new()
	var box := BoxMesh.new()
	box.size = Vector3(radius * 2.0 + 0.2, 2.4, radius * 2.0 + 0.2)
	g.ring_mat = ShaderMaterial.new()
	g.ring_mat.shader = RING
	g.ring_mat.set_shader_parameter(&"colour", colour)
	g.ring_mat.set_shader_parameter(&"radius", radius)
	g.ring_mat.set_shader_parameter(&"rim", minf(0.45, radius * 0.3))
	g.ring_mat.set_shader_parameter(&"amount", amount)
	g.ring_mat.set_shader_parameter(&"fill", fill)
	g.ring = MeshInstance3D.new()
	g.ring.mesh = box
	g.ring.material_override = g.ring_mat
	g.ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	g.add_child(g.ring)
	var p := GPUParticles3D.new()
	p.amount = count
	p.lifetime = 1.1
	p.randomness = 0.4
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	p.visibility_aabb = AABB(Vector3(-radius - 1.0, -1.0, -radius - 1.0), Vector3(radius * 2.0 + 2.0, rise + 3.0, radius * 2.0 + 2.0))
	var pm := ParticleProcessMaterial.new()
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_RING
	pm.emission_ring_axis = Vector3.UP
	pm.emission_ring_height = 0.1
	pm.emission_ring_radius = radius - 0.1
	pm.emission_ring_inner_radius = radius - 0.35 if on_rim else radius * 0.55
	pm.direction = Vector3.UP
	pm.spread = 8.0
	pm.initial_velocity_min = rise * 0.5
	pm.initial_velocity_max = rise
	pm.gravity = Vector3.ZERO
	pm.scale_min = 0.5
	pm.scale_max = 1.2
	var fade := Gradient.new()
	fade.set_color(0, Color(colour, 0.0))
	fade.add_point(0.2, Color(colour, 0.6))
	fade.set_color(fade.get_point_count() - 1, Color(colour, 0.0))
	var ramp := GradientTexture1D.new()
	ramp.gradient = fade
	pm.color_ramp = ramp
	p.process_material = pm
	var quad := QuadMesh.new()
	quad.size = Vector2(0.07, 0.11)
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	mat.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	mat.vertex_color_use_as_albedo = true
	mat.albedo_texture = _soft_dot()
	quad.material = mat
	p.draw_pass_1 = quad
	g.sparks = p
	g.add_child(p)
	return g


## Fades out over `seconds` and goes.
func finish(seconds: float) -> void:
	sparks.emitting = false
	var t := create_tween().set_parallel(true)
	for what: StringName in [&"amount", &"fill"]:
		var from: float = ring_mat.get_shader_parameter(what)
		t.tween_method(func(v: float) -> void: ring_mat.set_shader_parameter(what, v), from, 0.0, seconds)
	t.chain().tween_interval(sparks.lifetime)
	t.chain().tween_callback(queue_free)


static func _soft_dot() -> GradientTexture2D:
	if _dot == null:
		_dot = GradientTexture2D.new()
		_dot.width = 32
		_dot.height = 32
		_dot.fill = GradientTexture2D.FILL_RADIAL
		_dot.fill_from = Vector2(0.5, 0.5)
		_dot.fill_to = Vector2(0.5, 0.0)
		var g := Gradient.new()
		g.set_color(0, Color.WHITE)
		g.set_color(1, Color(1, 1, 1, 0))
		_dot.gradient = g
	return _dot
