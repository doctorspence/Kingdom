extends Node
## Checks leaning into a turn, gathering for a jump, hanging at its top and taking the landing (BodyMotion, player.gd).
##   Godot_console.exe --headless --fixed-fps 120 --path . --script res://tests/run.gd -- body_motion_check [lean] [jump] [land] [trace]

var player: Player
var skel: Skeleton3D
var rows: Array = []
var failures := 0
var _time := 0.0


func _ready() -> void:
	_run.call_deferred()


func _process(delta: float) -> void:
	_time += delta


func _run() -> void:
	var args := OS.get_cmdline_user_args()
	var all := not (args.has("lean") or args.has("jump") or args.has("land"))
	var scene: Node = load("res://levels/sandbox/movement_test.tscn").instantiate()
	get_tree().root.add_child(scene)
	await _seconds(0.3)
	player = get_tree().get_first_node_in_group(&"player") as Player
	player.weapons_out = false
	skel = player.model._skeleton
	skel.skeleton_updated.connect(_record)
	if all or args.has("lean"):
		await _leans()
	if all or args.has("jump"):
		await _jumps()
	if all or args.has("land"):
		await _lands()
	print("%s (%d failed)" % ["ALL BODY MOTION CHECKS PASSED" if failures == 0 else "BODY MOTION CHECK FAILED", failures])
	get_tree().quit(1 if failures > 0 else 0)


func _leans() -> void:
	for c: Array in [["run", 13.0, 15.5], ["sprint", 15.0, 18.5], ["walk", 0.0, 2.0], ["straight", 0.0, 0.3]]:
		await _place(Vector3(60, 0.05, 70))
		Input.action_press("move_forward")
		if c[0] == "sprint":
			Input.action_press("dodge_sprint")
		if c[0] == "walk":
			Input.action_press("walk")
		await _seconds(1.0)
		rows.clear()
		for i in 110:  # round in a circle
			if c[0] != "straight":
				player.camera_rig.set(&"yaw", float(player.camera_rig.get(&"yaw")) + deg_to_rad(95.0) / 60.0)
			await get_tree().physics_frame
		var r := rows.slice(rows.size() / 3)
		_release()
		var lean: float = _mean(r, "lean")
		var head: float = _mean(r, "head")
		_check("%s in a bend: leans %.1f degrees inward (%.0f to %.0f), head %.1f" % [c[0], lean, c[1], c[2], head], lean >= c[1] and lean <= c[2] and absf(head) < 0.45 * absf(lean) + 1.5)
		_check("%s: planted feet slide %.1f cm" % [c[0], _slide(r)], _slide(r) < 3.0)
		_check("%s: no shoe in the ground (%.1f cm)" % [c[0], _low(r)], _low(r) > -1.0)
		await _seconds(0.3)
	# flicking the stick
	await _place(Vector3(60, 0.05, 70))
	Input.action_press("move_forward")
	await _seconds(0.8)
	rows.clear()
	for i in 8:
		Input.action_press("move_left" if i % 2 == 0 else "move_right")
		await _seconds(0.06)
		Input.action_release("move_left" if i % 2 == 0 else "move_right")
	var jerk := 0.0
	for i in range(2, rows.size()):
		jerk = maxf(jerk, absf(rows[i].model_lean - rows[i - 1].model_lean) / maxf(rows[i].time - rows[i - 1].time, 0.001))
	_check("flicking the stick does not shake him (%.0f degrees a second)" % jerk, jerk < 130.0)
	_release()
	await _seconds(0.3)


func _jumps() -> void:
	for pace: String in ["stand", "run", "sprint"]:
		await _place(Vector3(60, 0.05, 70))
		if pace != "stand":
			Input.action_press("move_forward")
		if pace == "sprint":
			Input.action_press("dodge_sprint")
		await _seconds(1.0)
		var full := player.stamina
		var speed := Vector2(player.velocity.x, player.velocity.z).length()
		rows.clear()
		var at := _time
		_press("jump", true)
		var safe_early := false
		var left := 0.0
		var spent := 0.0
		while _time < at + 1.0:
			await get_tree().physics_frame
			if left == 0.0 and player.state == Player.State.AIR:
				left = _time - at
				spent = full - player.stamina
				_check("%s: keeps its speed while gathering (%.1f, was %.1f)" % [pace, Vector2(player.velocity.x, player.velocity.z).length(), speed], absf(Vector2(player.velocity.x, player.velocity.z).length() - speed) < 0.4)
			if left == 0.0 and player.is_invulnerable():
				safe_early = true
			if left > 0.0 and player.state != Player.State.AIR:
				break
		_press("jump", false)
		var air := _time - at - left
		await _seconds(0.5)
		var r := rows.duplicate()
		_release()
		var before := r.filter(func(x: Dictionary) -> bool: return x.time - at < left + 0.01)
		var after := r.filter(func(x: Dictionary) -> bool: return x.time - at >= left and x.time - at <= left + air)
		var sank: float = before[0].hip - before.map(func(x: Dictionary) -> float: return x.hip).min()
		var peak: float = after.map(func(x: Dictionary) -> float: return x.y).max() - 0.0
		var top := 0.0
		for i in range(1, after.size()):
			if after[i].y > peak - 0.12:
				top += after[i].time - after[i - 1].time
		_check("%s: leaves the ground %.3f s after the button" % [pace, left], left > 0.06 and left < 0.125)
		_check("%s: hips sink %.0f cm first" % [pace, sank * 100.0], sank > 0.10)
		_check("%s: jump is %.3f m high (%.2f s in the air, %.2f s of it at the top)" % [pace, peak, air, top], absf(peak - player.tuning.jump_height) < 0.02)
		_check("%s: no invincibility before he leaves (and stamina once, %.0f)" % [pace, spent], not safe_early and spent < player.tuning.jump_stamina + 3.0)
		_check("%s: no shoe in the ground (%.1f cm)" % [pace, _low(r)], _low(r) > -2.0)
		if OS.get_cmdline_user_args().has("trace"):
			for i in range(0, r.size(), 3):
				print("   %.3f y %.2f hip %.2f sole %.2f %.2f pitch %.0f %s" % [r[i].time - at, r[i].y, r[i].hip, r[i].lsole, r[i].rsole, r[i].pitch, r[i].clip])
	# hit while gathering
	await _place(Vector3(60, 0.05, 70))
	player._start_jump()
	await get_tree().physics_frame
	player._knock_back(Vector3.BACK, 20.0)
	await _seconds(0.15)
	_check("a blow while he gathers ends the jump", player.state != Player.State.AIR and player._windup < 0.0)
	# the ground ends during it
	await _place(Vector3(60, 0.05, 70))
	player.global_position.y = 3.0
	player._start_jump()
	await _seconds(0.12)
	_check("a jump that was granted at an edge still comes", player.state == Player.State.AIR and player.velocity.y > 3.0)
	await _seconds(1.5)


func _lands() -> void:
	var deep: Array[float] = []
	for h: float in [1.0, 2.0, 4.0]:
		await _place(Vector3(60, 0.05, 70))
		await _seconds(0.4)
		var standing: float = rows[-1].hip
		player.global_position.y = h
		player.reset_physics_interpolation()
		player._off_floor_time = 1.0
		while player.state != Player.State.AIR:
			await get_tree().physics_frame
		while player.state == Player.State.AIR:
			await get_tree().physics_frame
		rows.clear()
		var at := _time
		await _seconds(0.9)
		var r := rows.duplicate()
		var low: float = r.map(func(x: Dictionary) -> float: return x.hip).min()
		var when: float = r.filter(func(x: Dictionary) -> bool: return x.hip <= low + 0.005)[0].time - at
		deep.append(standing - low)
		print("   from %.0f m: hips go down %.0f cm, lowest after %.2f s, back by %.0f cm after 0.55 s, back bends %.0f degrees, feet slide %.1f cm" % [h, (standing - low) * 100.0, when,
				(standing - r.filter(func(x: Dictionary) -> bool: return x.time - at > 0.55)[0].hip) * 100.0, r.map(func(x: Dictionary) -> float: return x.pitch).max(), _slide(r.slice(4))])
		if OS.get_cmdline_user_args().has("trace"):
			for i in range(0, r.size(), 5):
				print("   %.3f hip %.2f feet %.2f %.2f pitch %.0f %s" % [r[i].time - at, r[i].hip, r[i].lsole, r[i].rsole, r[i].pitch, r[i].clip])
		_check("from %.0f m: feet slide %.1f cm" % [h, _slide(r.slice(4))], _slide(r.slice(4)) < 3.0)
	_check("1, 2 and 4 m land differently (%.0f, %.0f, %.0f cm)" % [deep[0] * 100, deep[1] * 100, deep[2] * 100], deep[0] > 0.07 and deep[1] > deep[0] + 0.08 and deep[2] > deep[1] + 0.08)
	# a roll pressed on landing starts at once
	await _place(Vector3(60, 0.05, 70))
	player.global_position.y = 2.0
	player._off_floor_time = 1.0
	Input.action_press("move_forward")
	while player.state != Player.State.AIR:
		await get_tree().physics_frame
	while player.state == Player.State.AIR:
		await get_tree().physics_frame
	var from := Engine.get_physics_frames()
	player._start_roll(Vector3.FORWARD)
	_check("a roll on landing starts at once", player.state == Player.State.ROLL and Engine.get_physics_frames() == from)
	_release()
	await _seconds(0.7)


func _place(at: Vector3) -> void:
	_release()
	player.global_position = at
	player.velocity = Vector3.ZERO
	player._set_state(Player.State.MOVE)
	player.stamina = player.max_stamina()
	player.model.face_instantly(Vector3.FORWARD)
	player.camera_rig.set(&"yaw", 0.0)
	player.reset_physics_interpolation()
	await _seconds(0.35)


func _release() -> void:
	for a in ["move_forward", "move_left", "move_right", "dodge_sprint", "walk", "jump"]:
		Input.action_release(a)


func _press(action: StringName, down: bool) -> void:
	var e := InputEventAction.new()
	e.action = action
	e.pressed = down
	Input.parse_input_event(e)


func _mean(r: Array, part: String) -> float:
	return r.reduce(func(s: float, x: Dictionary) -> float: return s + x[part], 0.0) / r.size()


## The furthest the part of a sole that touches the ground moves in one step (cm), as tests/foot_lock_check.gd measures it.
func _slide(r: Array) -> float:
	var most := 0.0
	for s: String in ["lp", "rp"]:
		for part in 3:
			var from := Vector3.INF
			for x: Dictionary in r:
				var at: Vector3 = x[s][part]
				if at.y > 0.008 or x.clip != r[0].clip and from == Vector3.INF:
					from = Vector3.INF
					continue
				if from == Vector3.INF:
					from = at
				var far := Vector2(at.x - from.x, at.z - from.z).length() * 100.0
				if far > 1.5 and OS.get_cmdline_user_args().has("trace"):
					print("      %s part %d %.1f cm, height %.3f at %.3f %s" % [s, part, far, at.y, x.time, x[s + "s"]])
				most = maxf(most, far)
	return most


## The lowest point of a shoe over the ground (cm).
func _low(r: Array) -> float:
	return r.map(func(x: Dictionary) -> float: return minf(x.lsole, x.rsole)).min() * 100.0


func _check(what: String, ok: bool) -> void:
	print("%s  %s" % ["ok  " if ok else "FAIL", what])
	if not ok:
		failures += 1


func _record() -> void:
	if Engine.is_in_physics_frame():
		return  # not drawn
	var world := skel.get_global_transform_interpolated()
	var at := func(b: String) -> Vector3: return world * skel.get_bone_global_pose(skel.find_bone(b)).origin
	var fwd := player.model.forward()
	var right := fwd.cross(Vector3.UP)
	var back: Vector3 = at.call("neck_01") - at.call("pelvis")
	var base := world.origin
	var m := player.model._motion
	var head := (skel.global_basis * skel.get_bone_global_pose(skel.find_bone("Head")).basis * skel.get_bone_global_rest(skel.find_bone("Head")).basis.inverse() * skel.global_basis.inverse()).orthonormalized() * Vector3.UP
	var ground := 0.0
	var row := {"time": _time, "clip": player.model.current_anim(), "y": base.y, "hip": at.call("pelvis").y - base.y,
			"lean": rad_to_deg(absf(m.lean)), "model_lean": rad_to_deg(m.lean), "side": rad_to_deg(atan2(back.dot(right), back.y)), "pitch": rad_to_deg(atan2(back.dot(fwd), back.y)),
			"head": rad_to_deg(asin(clampf(head.dot(right), -1.0, 1.0))), "lf": at.call("ball_l") - Vector3(0, base.y, 0), "rf": at.call("ball_r") - Vector3(0, base.y, 0)}
	for i in 2:
		var f: Variant = player.model._feet._feet[i]
		var s := "l" if i == 0 else "r"
		var foot := world * skel.get_bone_global_pose(f.bones[2])
		var toe := world * skel.get_bone_global_pose(f.toe)
		var pts: Array[Vector3] = [foot * (f.sole[0] as Vector3), foot * (f.sole[1] as Vector3), toe * (f.sole[2] as Vector3)]
		row[s + "ps"] = "down %d pivot %d off %.3f twist %.2f short %.3f roll %.2f" % [int(f.down), f.pivot, f.off.length(), f.twist, f.short, f.roll]
		row[s + "p"] = pts.map(func(p: Vector3) -> Vector3: return p - Vector3(0, ground, 0))
		row[s + "sole"] = minf(pts[0].y, pts[1].y) - ground
	rows.append(row)


func _seconds(t: float) -> void:
	await get_tree().create_timer(t).timeout
