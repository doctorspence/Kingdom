extends Node
## Checks the recorded running stride (CharacterModel.GAIT) on the real player: feet that are down don't
## slide or sink, the hips rise and fall once a step, nothing jumps, footsteps sound on the landings,
## and jog, run and sprint take over from each other in mid step. PlayerTuning.real_gait off = the old clips.
##   Godot_console.exe --headless --path . --script res://tests/run.gd -- gait_check

var player: Player
var skel: Skeleton3D
var failures := 0
var landed: Array[float] = []


func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	var scene: Node = load("res://levels/sandbox/movement_test.tscn").instantiate()
	get_tree().root.add_child(scene)
	await _frames(20)
	player = get_tree().get_first_node_in_group(&"player") as Player
	skel = player.model._skeleton
	player.model._anim.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_PHYSICS  # one pose per physics frame
	player.model.foot_landed.connect(func(_s: String) -> void: landed.append(player.model.gait_phase()))
	player.model.foot_lock = false  # the clips by themselves (foot_lock_check has the lock)
	print("--- old clips, for comparison")
	player.model.real_gait = false
	await _measure("old run", player.tuning.run_speed, false, false)
	await _measure("old sprint", player.tuning.sprint_speed, true, false)
	print("--- recorded stride")
	player.model.real_gait = true
	await _measure("jog", 3.2, false, true)
	await _measure("run", player.tuning.run_speed, false, true)
	await _measure("sprint", player.tuning.sprint_speed, true, true)
	await _takeover()
	await _copy()
	print("%s (%d failed)" % ["ALL GAIT CHECKS PASSED" if failures == 0 else "GAIT CHECK FAILED", failures])
	get_tree().quit(1 if failures > 0 else 0)


func _go(speed: float, sprint: bool) -> void:
	player.global_position = Vector3(60, 0.05, 70)
	player.velocity = Vector3.ZERO
	player.weapons_out = false  # with a weapon in hand he only walks
	player.reset_physics_interpolation()
	player.model.face_instantly(Vector3.FORWARD)
	player.stamina = player.tuning.max_stamina
	if not sprint:
		player.tuning.run_speed = speed
	Input.action_press("move_forward")
	if sprint:
		Input.action_press("dodge_sprint")
	await _frames(75)


func _stop() -> void:
	Input.action_release("dodge_sprint")
	Input.action_release("move_forward")
	player.tuning.run_speed = 6.3
	await _frames(30)


func _bone(n: String) -> Vector3:
	return player.global_transform * (player.global_transform.affine_inverse() * skel.global_transform * skel.get_bone_global_pose(skel.find_bone(n)).origin)


func _measure(what: String, speed: float, sprint: bool, strict: bool) -> void:
	await _go(speed, sprint)
	landed.clear()
	var run := {"l": [], "r": []}
	var hips: Array[float] = []
	var lowest := INF
	var joints := ["foot_l", "foot_r", "calf_l", "calf_r", "hand_l", "hand_r", "Head", "pelvis"]
	var last := {}
	var step := {}
	var jolt := {}
	var dt := 1.0 / Engine.physics_ticks_per_second
	var n := 150
	var down := 0
	var flying := 0
	for i in n:
		await get_tree().physics_frame
		hips.append(_bone("pelvis").y - player.global_position.y)
		var up := 0
		for s: String in run:
			var p := _bone("ball_" + s) - Vector3.UP * player.global_position.y
			lowest = minf(lowest, p.y)
			(run[s] as Array).append(p)
			if p.y < 0.035:
				down += 1
			else:
				up += 1
		flying += 1 if up == 2 else 0
		for j: String in joints:  # against the body, so the way itself doesn't count
			var p := _bone(j) - player.global_position
			if last.has(j):
				var v: Vector3 = p - last[j]
				if step.has(j):
					jolt[j] = maxf(jolt.get(j, 0.0), (v - (step[j] as Vector3)).length())
				step[j] = v
			last[j] = p
	# how far a foot drifts from where it came down, over each time it is down
	var worst := 0.0
	var steps := 0
	for s: String in run:
		var at: Array = run[s]
		var from := -1
		for i in at.size():
			var on: bool = at[i].y < 0.024
			if on and from < 0:
				from = i
			elif not on and from >= 0:
				if from > 0 and i - from >= 3:
					steps += 1
					var a: Vector3 = at[from + 1]
					var b: Vector3 = at[i - 1]
					worst = maxf(worst, Vector2(a.x - b.x, a.z - b.z).length())
				from = -1
	var rise: float = hips.max() - hips.min()
	var biggest := ""
	for j: String in jolt:
		if biggest == "" or jolt[j] > jolt[biggest]:
			biggest = j
	print("%s: clip %s x%.2f, slides %.1f cm over %d steps, each foot down %.0f%%, both up %.0f%%, hips %.1f cm, lowest ball %.3f, sharpest change %s %.1f cm" % [
			what, player.model.current_anim(), player.model.get_speed(), worst * 100, steps, 50.0 * down / n, 100.0 * flying / n, rise * 100, lowest, biggest, jolt[biggest] * 100])
	if strict:
		_check(what + " feet slide under 3 cm", steps >= 4 and worst < 0.03)
		_check(what + " feet not in the ground", lowest > 0.0)
		_check(what + " hips rise and fall 4 to 8 cm", rise > 0.04 and rise < 0.08)
		_check(what + " has a flight in every step", flying > n * 0.1)
		var clip := player.model._anim.get_animation(player.model.current_anim())
		var expected := 2.0 * n * dt * speed / float(clip.get_meta(&"stride"))
		_check(what + " footsteps sound on every landing (%d of %.1f)" % [landed.size(), expected], absf(landed.size() - expected) <= 1.5)
		_check(what + " footsteps are on the landings", landed.all(func(p: float) -> bool: return fposmod(p, 0.5) < 0.12))
	await _stop()


## Jog to run to sprint and back: the stride carries on from the same place.
func _takeover() -> void:
	await _go(3.2, false)
	var worst := 0.0
	var before := player.model.gait_phase()
	var clips := {}
	for i in 300:
		player.tuning.run_speed = 3.2 if i < 60 or i > 240 else 6.3
		if i == 120:
			Input.action_press("dodge_sprint")
		elif i == 190:
			Input.action_release("dodge_sprint")
		await get_tree().physics_frame
		var now := player.model.gait_phase()
		clips[player.model.current_anim()] = true
		if now >= 0.0 and before >= 0.0:
			worst = maxf(worst, fposmod(now - before, 1.0))
		before = now
	_check("jog, run and sprint were all used %s" % [clips.keys()], clips.has(&"gait/Jog") and clips.has(&"gait/Run") and clips.has(&"gait/Sprint"))
	_check("the stride never skips (at most %.3f of it a frame)" % worst, worst < 0.06)
	await _stop()


## A friend's screen only gets the clip's name, speed and count.
func _copy() -> void:
	var copy := CharacterModel.new()
	copy.add_child((load("res://assets/characters/mannequin/UAL1_Standard.glb") as PackedScene).instantiate())
	add_child(copy)
	await _frames(2)
	copy.mirror(&"gait/Run", 1.0, 1)
	await _frames(10)
	_check("a friend's copy plays the run", copy.current_anim() == &"gait/Run" and copy.gait_phase() >= 0.0)
	var was := copy.gait_phase()
	copy.mirror(&"gait/Sprint", 1.0, 2)
	_check("and goes into the sprint in step", absf(copy.gait_phase() - was) < 0.05)
	copy.queue_free()


func _check(what: String, ok: bool) -> void:
	print("%s  %s" % ["ok  " if ok else "FAIL", what])
	if not ok:
		failures += 1


func _frames(n: int) -> void:
	for i in n:
		await get_tree().physics_frame
