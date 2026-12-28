extends Node3D
## An arrow in flight. Flies straight, drops a little, and stops at the first
## wall or enemy it touches. Only the shooter's copy deals damage; everyone
## else's copy is just for show.

const GRAVITY := 3.0

var shooter: Player
var attack: AttackData
var charge := 0.0
var direction := Vector3.FORWARD
var speed := 40.0
var max_range := 40.0
## A thrown knife instead of an arrow (Fan of Knives; just for show).
var knife := false
## An ability's arrow: 1 burning (Pitch Arrow), 2 poisoned (Venom Arrow).
var look := 0
## How many enemies it still goes through (Heartseeker, rank 10).
var pierce := 0

var _velocity := Vector3.ZERO
var _travelled := 0.0
var _stuck := -1.0
var _passed: Array[RID] = []


func _ready() -> void:
	_velocity = direction.normalized() * speed
	var shaft := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = Vector3(0.012, 0.035, 0.24) if knife else Vector3(0.02, 0.02, 0.75)
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.62, 0.63, 0.65) if knife else Color(0.35, 0.25, 0.15)
	mat.metallic = 0.5 if knife else 0.0
	box.material = mat
	shaft.mesh = box
	shaft.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(shaft)
	if look > 0:
		var tip := OmniLight3D.new()
		tip.light_color = Color(1.0, 0.55, 0.2) if look == 1 else Color(0.55, 0.85, 0.3)
		tip.light_energy = 2.0 if look == 1 else 0.8
		tip.omni_range = 4.0
		var ball := SphereMesh.new()
		ball.radius = 0.07
		ball.height = 0.2
		var glow := StandardMaterial3D.new()
		glow.albedo_color = tip.light_color
		glow.emission_enabled = true
		glow.emission = tip.light_color
		glow.emission_energy_multiplier = 3.0 if look == 1 else 0.8
		ball.material = glow
		var head := MeshInstance3D.new()
		head.mesh = ball
		head.rotation.x = PI * 0.5
		head.position.z = -0.38
		head.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		head.add_child(tip)
		add_child(head)
	_face()


func _physics_process(delta: float) -> void:
	if _stuck >= 0.0:
		_stuck += delta
		if _stuck > 8.0:
			queue_free()
		return
	_velocity.y -= GRAVITY * delta
	var step := _velocity * delta
	var from := global_position
	var to := from + step
	var q := PhysicsRayQueryParameters3D.create(from, to, 1 | 4)
	var skip := _passed.duplicate()
	if is_instance_valid(shooter):
		skip.append(shooter.get_rid())
	q.exclude = skip
	var hit := get_world_3d().direct_space_state.intersect_ray(q)
	if hit:
		global_position = hit.position
		var target := hit.collider as Node3D
		if target and target.has_method("receive_hit"):
			if is_instance_valid(shooter) and attack:
				shooter.arrow_hit(target, attack, charge, hit.position, _velocity)
			if pierce > 0:
				pierce -= 1
				_passed.append(hit.rid)
				return
			queue_free()
		else:
			if is_instance_valid(shooter) and attack:
				shooter.arrow_landed(attack, hit.position)
			_stuck = 0.0  # stuck in a wall
		return
	global_position = to
	_face()
	_travelled += step.length()
	if _travelled > max_range * 1.5:
		queue_free()


func _face() -> void:
	if _velocity.length() > 0.01:
		look_at(global_position + _velocity, Vector3.UP if absf(_velocity.normalized().y) < 0.99 else Vector3.RIGHT)
