extends MeshInstance3D
## Secondary movement for a divided, leg-weighted skirt. The free hem follows
## acceleration in the wearer's frame. The skirt and folded hem are one mesh.

var _last := Vector3.ZERO
var _offset := Vector2.ZERO
var _speed := Vector2.ZERO

func _ready() -> void:
	_last = global_position

func _process(delta: float) -> void:
	var step := global_position - _last
	_last = global_position
	if delta <= 0.0 or delta > 0.1 or step.length_squared() > 1.0:
		_offset = Vector2.ZERO
		_speed = Vector2.ZERO
	else:
		var v := global_basis.orthonormalized().transposed() * step / delta
		var target := (-Vector2(v.x, v.z) * 0.005).limit_length(.037)
		var pieces := ceili(delta * 90.)
		var dt := delta / pieces
		for i in pieces:
			_speed += ((target - _offset)*115. - _speed*14.) * dt
			_offset += _speed * dt
	set_instance_shader_parameter(&"trail", _offset)
