extends MeshInstance3D
## A short ribbon of the held mesh's outer edge, sampled in world space.
const Blade := preload("res://game/combat/gore/blade_trace.gd")
var _ribbon := ImmediateMesh.new()
var _material := StandardMaterial3D.new()
var _history: Array[Vector3] = []
var _serial := -1
var _elapsed := 0.0


func _ready() -> void:
	top_level = true
	global_transform = Transform3D.IDENTITY
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mesh = _ribbon
	_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_material.cull_mode = BaseMaterial3D.CULL_DISABLED
	_material.vertex_color_use_as_albedo = true


func _process(dt: float) -> void:
	var p := get_parent() as Player
	var active := p.tuning.contact_feedback and p.tuning.trail_strength > 0.0 \
			and p.state == Player.State.ATTACK and p._attack.in_hit_window() and p._hitstop <= 0.0
	if not active and _history.is_empty():
		return
	_elapsed += dt
	if _elapsed < 0.011:
		return
	_elapsed = 0.0
	_ribbon.clear_surfaces()
	var item := p.model._hand_items.get("r") as Node3D
	if _serial != p.model.play_count:
		_history.clear()
		_serial = p.model.play_count
	if active and is_instance_valid(item) and p._attack.attack.projectile_speed <= 0.0:
		var length := Blade._blade_length(item)
		_history.append(item.global_transform * (Vector3.UP * length * 0.45))
		_history.append(item.global_transform * (Vector3.UP * length))
	if not active or _history.size() > 10:
		if not _history.is_empty():
			_history.pop_front()
			_history.pop_front()
	if _history.size() < 4:
		return
	_ribbon.surface_begin(Mesh.PRIMITIVE_TRIANGLE_STRIP, _material)
	for i in _history.size():
		var alpha := p.tuning.trail_strength * float(i) / _history.size()
		_ribbon.surface_set_color(Color(0.88, 0.87, 0.76, alpha if i % 2 else 0.0))
		_ribbon.surface_add_vertex(_history[i])
	_ribbon.surface_end()
