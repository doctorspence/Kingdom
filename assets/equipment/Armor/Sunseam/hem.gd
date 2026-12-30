extends MeshInstance3D
## Damped movement in the wearer's frame. The cord and hem respond to turns
## as well as travel, with motion limited to their free ends by the mesh.
var _last := Vector3.ZERO
var _forward := Vector3.FORWARD
var _offset := Vector3.ZERO
var _speed := Vector3.ZERO

func _ready() -> void:
	_last = global_position
	_forward = -global_basis.z.normalized()

func _process(delta: float) -> void:
	var step := global_position - _last
	var forward := -global_basis.z.normalized()
	var yaw := _forward.signed_angle_to(forward, Vector3.UP)
	_last = global_position
	_forward = forward
	if delta <= 0.0 or delta > 0.1 or step.length_squared() > 1.0 or absf(yaw) > 1.2:
		_offset = Vector3.ZERO
		_speed = Vector3.ZERO
	else:
		var v := global_basis.orthonormalized().transposed() * step / delta
		var drag := (-Vector2(v.x, v.z) * 0.004).limit_length(.029)
		var target := Vector3(drag.x, drag.y, clampf(-yaw*.022/delta,-.125,.125))
		var pieces := ceili(delta * 90.)
		var dt := delta / pieces
		for i in pieces:
			_speed += ((target - _offset)*115. - _speed*14.) * dt
			_offset += _speed * dt
	set_instance_shader_parameter(&"trail", Vector2(_offset.x,_offset.y))
	set_instance_shader_parameter(&"twist", _offset.z)
