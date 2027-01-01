extends Node

var failures := 0
var p: Player
var arena: Node
var capture := false


func _ready() -> void:
	run.call_deferred()


func ticks(n: int) -> void:
	for i in n:
		await get_tree().physics_frame


func check(ok: bool, label: String) -> void:
	if not ok:
		failures += 1
	print("ok   " if ok else "FAIL ", label)


func photo(title: String) -> void:
	if capture:
		await RenderingServer.frame_post_draw
		var image := get_viewport().get_texture().get_image()
		image.save_png("user://shots/" + title + ".png")


func run() -> void:
	capture = DisplayServer.get_name() != "headless"
	if capture:
		DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("user://shots"))
	arena = preload("res://levels/sandbox/gameplay_arena.tscn").instantiate()
	get_tree().root.add_child(arena)
	await ticks(30)
	p = arena.player
	check(not Net.save_settings_enabled and p != null, "arena isolated from saves")
	var menu := p.get_node("PlaytestMenu")
	menu.toggle()
	menu.select_profile(0)
	check(not p.tuning.responsive_motion and p.tuning.acceleration == 16, "original slot")
	menu.select_profile(2)
	var heavy := p.tuning.acceleration
	menu.select_profile(3)
	check(p.tuning.acceleration > heavy, "fast and heavy profiles")
	menu.select_profile(1)
	menu._tabs.select(2)
	menu._rows(2)
	await photo("tuning")
	menu.toggle()
	for i in 6:
		arena.cycle_weapon()
		check(p.weapon.id == StringName("weapon_" + arena.WEAPONS[i]), "equip " + str(p.weapon.id))
	arena.cycle_weapon()
	p.stamina = 1.0
	check(not p._start_attack(p.weapon.heavy, Vector3.ZERO) and p.state == Player.State.MOVE, "no overdraw")
	p.respawn()
	await ticks(10)
	arena._readout.visible = true
	await ticks(2)
	await photo("diagnostics")
	arena._readout.visible = false
	arena._lines.clear_surfaces()
	var dummy := arena.get_node("CombatTest/Practice/Dummy1") as TrainingDummy
	var other := arena.get_node("CombatTest/Practice/Dummy2") as TrainingDummy
	p.global_position = dummy.global_position + Vector3.BACK * 1.75
	p.camera_rig.yaw = -0.38
	p.model.face_instantly(Vector3.FORWARD)
	p.reset_physics_interpolation()
	await ticks(26)
	Input.action_press("heavy_attack")
	p._buffer(&"heavy")
	await ticks(41)
	check(p._charging and not p._attack.in_hit_window() and dummy._str_hits == 0, "charge holds before contact")
	await photo("charge")
	Input.action_release("heavy_attack")
	for i in 24:
		await ticks(1)
		if dummy._str_hits > 0:
			await photo("contact")
			break
	await ticks(80)
	check(dummy._str_hits == 1 and p.state == Player.State.MOVE, "one hit and clean recovery")
	p.respawn()
	await ticks(5)
	p.global_position = Vector3(5, 0.02, 4.6)
	dummy.global_position = Vector3(5, 0.02, 2.25)
	await ticks(5)
	check(not AttackRunner.clear_path(p, dummy), "solid wall blocks reach")
	dummy.global_position = Vector3(5, 0.02, 6.2)
	other.global_position = Vector3(5.6, 0.02, 6.2)
	p.global_position = Vector3(5, 0.02, 7.65)
	await ticks(5)
	p.targeting._set_target(dummy)
	p.targeting.switch_target(1)
	check(p.targeting.target == other, "switch visible targets")
	p.targeting.clear()
	var runner := AttackRunner.new()
	runner.start(p.weapon.light_combo[0], p.model)
	runner.step(0.23)
	var first := runner.find_new_targets(p, Vector3.FORWARD, &"hittable")
	check(first.has(dummy) and first.has(other) and runner.find_new_targets(p, Vector3.FORWARD, &"hittable").is_empty(), "two targets once per window")
	p.respawn()
	await ticks(6)
	p._start_attack(p.weapon.light_combo[0], Vector3.FORWARD)
	var hit := HitInfo.new()
	hit.origin = p.global_position + Vector3.FORWARD
	hit.damage = 4.0
	hit.poise_damage = 1.0
	hit.attacker = dummy
	p.receive_hit(hit)
	check(p.state == Player.State.STAGGER, "startup interrupted")
	await ticks(40)
	p._begin_guard()
	check(p.receive_hit(hit) == HitInfo.Result.PARRIED and p._perfect_guard, "precise deflect")
	p._start_light_attack(Vector3.ZERO)
	check(p._counter_strike, "counter token spent")
	await ticks(110)
	check(p.state == Player.State.MOVE and not p.is_invulnerable(), "no stuck counter or i-frames")
	p.respawn()
	await ticks(5)
	p.weapons_out = false  # at a run
	p.global_position = Vector3(10, 0.05, 12)
	await ticks(10)
	Input.action_press("move_forward")
	await ticks(90)
	Input.action_release("move_forward")
	check(p.global_position.y > 1.85, "steps to deck " + str(p.global_position))
	p.respawn()
	await ticks(4)
	p.weapons_out = false  # at a run
	p.global_position = Vector3(15, 0.04, 12)
	await ticks(8)
	Input.action_press("move_forward")
	await ticks(93)
	Input.action_release("move_forward")
	check(p.global_position.y > 1.8, "incline to deck " + str(p.global_position))
	p.respawn()
	await ticks(5)
	Input.action_press("move_forward")
	Input.action_press("move_right")
	await ticks(30)
	check(p.velocity.length() <= p.tuning.run_speed + 0.01, "diagonal capped")
	Input.action_release("move_forward")
	Input.action_release("move_right")
	p._buffer(&"jump")
	await ticks(31)
	p._buffer(&"jump")
	await ticks(14)
	check(p.state == Player.State.AIR and p.velocity.y > 0.0, "jump buffered across landing")
	await ticks(55)
	# Let one-shot audio release before the test tears down the tree.
	for voice in Audio.get_children():
		if voice is AudioStreamPlayer:
			voice.stop()
	await ticks(12)
	print("RESULT ", failures, " failures")
	get_tree().quit(1 if failures else 0)
