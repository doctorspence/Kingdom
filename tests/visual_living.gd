extends Node
## Films enemies living with each other (EnemyMind): three bandits talking, then a fight with calls,
## cover and one running. Not a pass/fail check. The movie writer records the sound too:
##   Godot_console.exe --path . --resolution 1280x720 --write-movie <out.avi> --fixed-fps 30 --script res://tests/run.gd -- visual_living

const C := Vector3(0, 0, -150)

var player: Player
var cam: Camera3D
var _swing := 0.0


func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	Prefs.enemy_words = true
	var arena: Node = load("res://levels/sandbox/combat_test.tscn").instantiate()
	get_tree().root.add_child(arena)
	await _frames(20)
	player = get_tree().get_first_node_in_group(&"player") as Player
	for e in get_tree().get_nodes_in_group(&"enemies"):
		e.remove_from_group(&"enemies")
		e.queue_free()
	var body := StaticBody3D.new()
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(300, 1, 300)
	shape.shape = box
	body.add_child(shape)
	var ground := MeshInstance3D.new()
	var plane := BoxMesh.new()
	plane.size = box.size
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.2, 0.21, 0.16)
	plane.material = mat
	ground.mesh = plane
	body.add_child(ground)
	arena.add_child(body)
	body.global_position = C + Vector3(0, -0.5, 0)
	player.global_position = C + Vector3(0, 0.05, 11)
	player.reset_physics_interpolation()
	player.model.face_instantly(Vector3(0, 0, -1))

	var gang: Array[Enemy] = []
	for i in 3:
		var e := (load("res://game/enemies/bandit_sword.tscn") as PackedScene).instantiate() as Enemy
		var a := TAU * i / 3.0 + 0.5
		e.position = C + Vector3(cos(a), 0.05, sin(a)) * 1.3
		arena.add_child(e, true)
		e.data = e.data.duplicate()
		e.data.perception = 0.0
		e._gave_up_left = 9999.0
		gang.append(e)
	cam = Camera3D.new()
	cam.fov = 45.0
	arena.add_child(cam)
	cam.global_position = C + Vector3(0.6, 1.75, 4.9)
	cam.look_at(C + Vector3(0, 1.35, 0))
	cam.make_current()
	await _seconds(1.0)
	gang[0].mind._talk_wait = 0.0
	await _seconds(14.0)
	# Into the fight, from the player's own camera.
	player.camera_rig.activate()
	player.camera_rig.yaw = 0.0
	for e in gang:
		e.data.perception = 1.0
		e._gave_up_left = 0.0
	gang[0]._spotted(player)
	var t := 0.0
	while t < 34.0:
		await get_tree().physics_frame
		var dt := 1.0 / Engine.physics_ticks_per_second
		t += dt
		player.health = maxf(player.health, player.max_health() * 0.6)
		player.stamina = player.max_stamina()
		_fight(gang, dt)
	get_tree().quit()


## A simple stand-in for somebody playing: close in on the nearest and swing.
func _fight(gang: Array[Enemy], dt: float) -> void:
	var foe: Enemy = null
	for e in gang:
		if e.state != Enemy.State.DEAD and (foe == null or e.global_position.distance_to(player.global_position) < foe.global_position.distance_to(player.global_position)):
			foe = e
	Input.action_release("move_forward")
	if foe == null:
		return
	var to := foe.global_position - player.global_position
	player.camera_rig.yaw = lerp_angle(player.camera_rig.yaw, atan2(-to.x, -to.z), 4.0 * dt)
	if to.length() > 2.0:
		Input.action_press("move_forward")
	_swing -= dt
	if _swing <= 0.0 and to.length() < 2.6:
		_swing = randf_range(1.3, 2.2)
		var action := "heavy_attack" if randf() < 0.35 else "light_attack"
		for down in [true, false]:
			var ev := InputEventAction.new()
			ev.action = action
			ev.pressed = down
			Input.parse_input_event(ev)
			if down:
				await get_tree().physics_frame


func _frames(n: int) -> void:
	for i in n:
		await get_tree().physics_frame


func _seconds(s: float) -> void:
	await _frames(int(s * Engine.physics_ticks_per_second))
