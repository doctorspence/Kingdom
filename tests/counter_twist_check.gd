extends Node
## Checks CounterTwist on the real player: hips against ribs seen from above, with and without it; the arm
## swing stays, the back does not break in one joint, nothing jumps, both hands stay on long weapons.
##   Godot_console.exe --headless --fixed-fps 100 --path . --script res://tests/run.gd -- counter_twist_check [trace]

const FLAT := Vector3(60, 0.05, 70)
const PACES := ["walk", "run", "sprint"]
## How far the hips and the ribs are apart at their furthest (degrees).
const LEAST := {"walk": 8.0, "run": 24.0, "sprint": 24.0}
const MOST := {"walk": 16.0, "run": 40.0, "sprint": 40.0}

var player: Player
var skel: Skeleton3D
var rows: Array = []
var failures := 0
var _time := 0.0


func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	var scene: Node = load("res://levels/sandbox/movement_test.tscn").instantiate()
	get_tree().root.add_child(scene)
	await _seconds(0.4)
	player = get_tree().get_first_node_in_group(&"player") as Player
	skel = player.model._skeleton
	skel.skeleton_updated.connect(_record)
	for pace: String in PACES:
		player.model.counter_twist = false
		await _go(pace)
		var old := _read(pace, "old", rows.duplicate())
		await _stop()
		player.model.counter_twist = true
		await _go(pace)
		var new := _read(pace, "NEW", rows.duplicate())
		await _stop()
		var least: float = LEAST[pace]
		_check("%s: hips and ribs %.0f to %.0f degrees apart (%.1f)" % [pace, least, MOST[pace], new.apart], new.apart >= least and new.apart <= MOST[pace])
		_check("%s: they swap sides (%.1f one way, %.1f the other)" % [pace, new.left, new.right], minf(new.left, new.right) > least * 0.75)
		_check("%s: left foot lands with the right shoulder in front, and the other way round" % pace, new.lands_l > 2.0 and new.lands_r < -2.0)
		_check("%s: the hips lead the ribs, a little (%.2f of a stride)" % [pace, new.lead], new.lead > -0.005 and new.lead < 0.1)
		_check("%s: the back never twists in one place (%.0f degrees in one joint, was %.0f)" % [pace, new.joint, old.joint], new.joint < 25.0)
		_check("%s: face straight ahead (%.1f degrees off)" % [pace, new.head], new.head < 7.0)
		_check("%s: the arms still swing (%.1f cm, was %.1f)" % [pace, new.arms, old.arms], new.arms > old.arms * 0.85)
		_check("%s: the shoulders sway less (turn %.1f, was %.1f; rock %.1f, was %.1f)" % [pace, new.line, old.line, new.tilt, old.tilt],
				new.line < (10.0 if pace == "walk" else 24.0) and new.tilt < (6.0 if pace == "walk" else 10.0))
		_check("%s: knees do not snap (%.0f, was %.0f)" % [pace, new.snap, old.snap], new.snap < old.snap + 5.0)
	await _changes()
	await _quiet()
	await _hands()
	var from := Time.get_ticks_usec()
	player.model._counter._weight = 1.0
	player.model._counter.clip = &"Jog_Fwd"
	for i in 1000:
		player.model._counter._process_modification_with_delta(0.0001)
	print("one layer takes %.3f ms a picture" % ((Time.get_ticks_usec() - from) / 1e6))
	print("%s (%d failed)" % ["ALL COUNTER TWIST CHECKS PASSED" if failures == 0 else "COUNTER TWIST CHECK FAILED", failures])
	get_tree().quit(1 if failures > 0 else 0)


func _read(pace: String, name_: String, r: Array) -> Dictionary:
	var apart := r.map(func(x: Dictionary) -> float: return x.ribs - x.hips)
	var hips := _wave(r, "hips")
	var ribs := _wave(r, "ribs")
	var out := {"left": apart.max(), "right": -(apart.min() as float), "apart": maxf(apart.max(), -(apart.min() as float)),
			"joint": r.map(func(x: Dictionary) -> float: return maxf(maxf(absf(x.s1 - x.hips), absf(x.s2 - x.s1)), absf(x.ribs - x.s2))).max(),
			"head": r.map(func(x: Dictionary) -> float: return absf(x.head)).max(), "arms": (_wave(r, "lhand")[1] + _wave(r, "rhand")[1]) * 0.5,
			"line": _wave(r, "chest")[1], "tilt": (_wave(r, "tilt")[5] - _wave(r, "tilt")[4]) * 0.5,
			"lead": fposmod(ribs[2] - hips[2] - 0.5 + 0.5, 1.0) - 0.5, "lands_l": 0.0, "lands_r": 0.0, "snap": 0.0}
	for s: String in ["l", "r"]:
		var n := 0
		for i in range(2, r.size()):
			out.snap = maxf(out.snap, absf(r[i][s + "knee"] - 2.0 * r[i - 1][s + "knee"] + r[i - 2][s + "knee"]))
			if r[i][s + "h"] < 5.0 and r[i - 1][s + "h"] >= 5.0 and r[i][s + "foot"] > 0.0:
				out["lands_" + s] += r[i].ribs - r[i].hips
				n += 1
		out["lands_" + s] /= maxf(n, 1)
	print("%-6s %s %s: hips %.1f each way, ribs %.1f, shoulder line %.1f, furthest apart %.1f, most in one joint %.1f, face off %.1f, hands swing %.1f cm" % [pace, name_, r[0].clip,
			hips[1], ribs[1], _wave(r, "chest")[1], out.apart, out.joint, out.head, out.arms])
	if OS.get_cmdline_user_args().has("trace"):
		for b in 16:
			var line := "  %.3f " % (b / 16.0)
			for part: String in ["hips", "ribs", "chest", "head", "lhand", "rhand", "lfoot", "rfoot", "lh", "rh"]:
				var sum := 0.0
				var n := 0
				for x: Dictionary in r:
					if int(x.phase * 16.0) == b:
						sum += x[part]
						n += 1
				line += "%s %6.1f " % [part, sum / maxf(n, 1)]
			print(line)
	return out


## Off, run, sprint, walk, stop: the hips never jump.
func _changes() -> void:
	await _go("walk")
	rows.clear()
	Input.action_release("walk")
	await _seconds(0.9)
	Input.action_press("dodge_sprint")
	await _seconds(0.9)
	Input.action_release("dodge_sprint")
	await _seconds(0.6)
	await _stop()
	await _seconds(0.5)
	var jump := 0.0
	for i in range(1, rows.size()):
		jump = maxf(jump, absf(rows[i].added - rows[i - 1].added) / maxf(rows[i].t - rows[i - 1].t, 0.001))
	_check("from walk to run to sprint to a stop, no jump (%.0f degrees a second)" % jump, jump < 220.0)
	_check("standing, nothing is left", absf(rows[-1].added) < 0.05)


## Nothing of it in guard or a swing, and none when the legs step sideways.
func _quiet() -> void:
	await _go("run")
	Input.action_press("block")
	await _seconds(0.7)
	rows.clear()
	await _seconds(0.5)
	_check("none with the guard up (%s, %.2f)" % [rows[-1].clip, _most()], _most() < 0.05)
	Input.action_release("block")
	await _seconds(0.3)
	await _stop()
	var c := player.model._counter
	c.clip = &"Jog_Fwd"
	c.sideways = deg_to_rad(60.0)
	c._weight = 1.0
	c.on = true
	c._process_modification_with_delta(1.0)
	_check("none stepping sideways", c._now.length() < 0.01)
	await _go("run")
	await _seconds(0.2)
	player.model.play(&"ual2/Sword_Regular_A", 0.05)
	var held := 0
	for i in 40:
		player.model._current = &"ual2/Sword_Regular_A"
		await get_tree().process_frame
		held += 1
	_check("fades in a swing", absf(rows[-1].added) < 3.0)
	await _stop()


func _most() -> float:
	return rows.map(func(x: Dictionary) -> float: return absf(x.added)).max()


## Two-handed weapons stay in both hands.
func _hands() -> void:
	for id: StringName in [&"item_steel_2h_sword", &"item_reaver_greataxe", &"item_knotted_staff"]:
		player.inventory.load_dict({})
		var it := ItemInstance.make(ItemDB.get_item(id), 1, ItemInstance.Rarity.COMMON)
		player.inventory.backpack.add(it)
		player.inventory.equip(it.uid)
		player._refresh_gear()
		await _go("armed sprint")
		var hold := player.model._two_hand_hold
		var worst := 0.0
		for i in 80:
			await skel.skeleton_updated
			worst = maxf(worst, hold.miss)
		_check("%s: both hands on it at a sprint (%.3f m off)" % [id, worst], hold.holding and worst < 0.03)
		await _stop()


func _check(what: String, ok: bool) -> void:
	print("%s  %s" % ["ok  " if ok else "FAIL", what])
	if not ok:
		failures += 1


func _process(delta: float) -> void:
	_time += delta


func _go(pace: String) -> void:
	player.global_position = FLAT
	player.velocity = Vector3.ZERO
	player.model.face_instantly(Vector3.FORWARD)
	player.model.reset_physics_interpolation()
	player.reset_physics_interpolation()
	player.camera_rig.set(&"yaw", 0.0)
	player.stamina = player.tuning.max_stamina
	player.weapons_out = pace == "walk" or pace.begins_with("armed")
	if pace == "walk":
		Input.action_press("walk")
	Input.action_press("move_forward")
	if pace.ends_with("sprint"):
		Input.action_press("dodge_sprint")
	await _seconds(1.2)
	rows.clear()
	await _seconds(2.2)


func _stop() -> void:
	for a in ["dodge_sprint", "move_forward", "walk"]:
		Input.action_release(a)
	await _seconds(0.3)


## Degrees each part is turned to his left, seen from above (his right side forward = +); hands and feet: cm in front of the hips.
func _record() -> void:
	var fwd := player.model.forward()
	var right := fwd.cross(Vector3.UP)
	var at := func(b: String) -> Vector3: return skel.global_transform * skel.get_bone_global_pose(skel.find_bone(b)).origin
	var line := func(a: String, b: String) -> float:
		var v: Vector3 = at.call(b) - at.call(a)
		return rad_to_deg(atan2(v.dot(fwd), v.dot(right)))
	var face := func(b: String) -> float:
		var i := skel.find_bone(b)
		var turn := (skel.global_basis * skel.get_bone_global_pose(i).basis * skel.get_bone_global_rest(i).basis.inverse() * skel.global_basis.inverse()).orthonormalized()
		var v := turn * fwd
		return rad_to_deg(atan2(-v.dot(right), v.dot(fwd)))
	var knee := func(s: String) -> float:
		return rad_to_deg((at.call("calf_" + s) - at.call("thigh_" + s)).angle_to(at.call("foot_" + s) - at.call("calf_" + s)))
	var mid: Vector3 = at.call("pelvis")
	var a := player.model._anim
	rows.append({"clip": player.model.current_anim(), "phase": a.current_animation_position / a.current_animation_length,
			"hips": line.call("thigh_l", "thigh_r"), "ribs": face.call("spine_03"), "s1": face.call("spine_01"), "s2": face.call("spine_02"), "t": _time,
			"added": rad_to_deg(player.model._counter._now.x) * player.model._counter._weight, "lknee": knee.call("l"), "rknee": knee.call("r"),
			"chest": line.call("upperarm_l", "upperarm_r"), "tilt": rad_to_deg(asin(clampf((at.call("upperarm_l") - at.call("upperarm_r")).normalized().y, -1.0, 1.0))), "head": face.call("Head"),
			"lhand": (at.call("hand_l") - mid).dot(fwd) * 100, "rhand": (at.call("hand_r") - mid).dot(fwd) * 100,
			"lfoot": (at.call("ball_l") - mid).dot(fwd) * 100, "rfoot": (at.call("ball_r") - mid).dot(fwd) * 100,
			"lh": (at.call("ball_l").y - player.global_position.y) * 100, "rh": (at.call("ball_r").y - player.global_position.y) * 100})


## [mean, size of the once-a-stride wave, where it peaks (0-1), the twice-a-stride wave, lowest, highest]
func _wave(r: Array, part: String) -> Array:
	var one := Vector2.ZERO
	var two := Vector2.ZERO
	var mean := 0.0
	var low := INF
	var high := -INF
	for x: Dictionary in r:
		mean += x[part] / r.size()
		one += Vector2.from_angle(TAU * x.phase) * x[part] * 2.0 / r.size()
		two += Vector2.from_angle(TAU * 2.0 * x.phase) * x[part] * 2.0 / r.size()
		low = minf(low, x[part])
		high = maxf(high, x[part])
	return [mean, one.length(), fposmod(one.angle() / TAU, 1.0), two.length(), low, high]


func _seconds(t: float) -> void:
	await get_tree().create_timer(t).timeout
