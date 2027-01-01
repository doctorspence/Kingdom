extends Node
## Checks FootLock on the real player, where he is DRAWN (between physics ticks): how far the part of the
## sole that touches the ground slides in one step, whether a foot is in the ground, and whether a knee snaps.
## Every course runs twice, with the lock off and on.
## Fixed steps of 1/100 s (not the physics rate, so pictures fall between ticks as in the game):
##   Godot_console.exe --headless --fixed-fps 100 --path . --script res://tests/run.gd -- foot_lock_check [course ...] [trace]

## name: [start, direction, seconds before measuring, seconds measured, pace]
const FLAT := Vector3(60, 0.05, 70)
const COURSES := {
	"walk": [FLAT, Vector3.FORWARD, 1.0, 2.5, "walk"],
	"run": [FLAT, Vector3.FORWARD, 1.0, 2.0, "run"],
	"sprint": [FLAT, Vector3.FORWARD, 1.2, 2.0, "sprint"],
	"walk_up_20": [Vector3(9, 0.05, 4), Vector3.RIGHT, 1.0, 2.4, "walk"],
	"run_up_20": [Vector3(5, 0.05, 4), Vector3.RIGHT, 1.0, 1.2, "run"],
	"sprint_up_20": [Vector3(2, 0.05, 4), Vector3.RIGHT, 1.15, 0.8, "sprint"],
	"walk_down_20": [Vector3(19.5, 3.05, 4), Vector3.LEFT, 1.0, 2.4, "walk"],
	"run_down_20": [Vector3(21.5, 3.05, 4), Vector3.LEFT, 0.75, 1.2, "run"],
	"walk_up_35": [Vector3(9, 0.05, 10), Vector3.RIGHT, 0.9, 1.3, "walk"],
	"run_up_35": [Vector3(5, 0.05, 10), Vector3.RIGHT, 1.0, 0.6, "run"],
	"walk_stairs_up": [Vector3(-7.5, 0.05, 16), Vector3.RIGHT, 0.9, 2.0, "walk"],
	"run_stairs_up": [Vector3(-10, 0.05, 16), Vector3.RIGHT, 0.8, 0.9, "run"],
	"walk_boxes_up": [Vector3(80, 0.05, 71.5), Vector3.FORWARD, 0.9, 2.0, "walk"],
	"walk_boxes_down": [Vector3(80, 1.85, 61.5), Vector3.BACK, 0.7, 1.6, "walk"],
	"walk_stairs_down": [Vector3(0, 3.05, 16), Vector3.LEFT, 0.9, 2.0, "walk"],
}
const NEAR := 0.012      # the sole touches the ground below this height (m)
const SLIDE := 0.03      # what a foot that is down may slide (m)
const SUNK := 0.015      # and how far it may be in the ground (m)
const SNAP := 34.0       # how suddenly a knee may change (degrees a picture; the run clip by itself reaches 27)

var player: Player
var skel: Skeleton3D
var rows: Array = []
var failures := 0
var _sole := {}
var _time := 0.0


func _process(delta: float) -> void:
	_time += delta


func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	var scene: Node = load("res://levels/sandbox/movement_test.tscn").instantiate()
	get_tree().root.add_child(scene)
	for i in 10:  # real steps, each its own solid box (the body hops up them): 18 cm high, 80 cm deep
		var size := Vector3(3.0, 0.18 * (i + 1), 0.8 if i < 9 else 6.0)
		var step := StaticBody3D.new()
		var shape := CollisionShape3D.new()
		shape.shape = BoxShape3D.new()
		(shape.shape as BoxShape3D).size = size
		step.add_child(shape)
		step.position = Vector3(80, size.y * 0.5, 70 - 0.8 * i - size.z * 0.5)
		scene.add_child(step)
	await _seconds(0.4)
	player = get_tree().get_first_node_in_group(&"player") as Player
	skel = player.model._skeleton
	for s: String in ["l", "r"]:
		var foot := skel.get_bone_global_rest(skel.find_bone("foot_" + s))
		var ball := skel.get_bone_global_rest(skel.find_bone("ball_" + s))
		var b := Vector3(ball.origin.x, 0, ball.origin.z)
		var ahead := Vector3(0, 0, ball.origin.z - foot.origin.z)
		_sole[s] = [["foot_" + s, foot.affine_inverse() * (b - ahead * 1.3)], ["foot_" + s, foot.affine_inverse() * b],
				["ball_" + s, ball.affine_inverse() * (b + ahead * 0.5)]]
	skel.skeleton_updated.connect(_record)
	var wanted := Array(OS.get_cmdline_user_args().slice(1)).filter(func(n: String) -> bool: return COURSES.has(n))
	for course: String in (wanted if not wanted.is_empty() else COURSES.keys()):
		var old := await _measure(course, false)
		var new := await _measure(course, true)
		_judge(course, old, new)
	if wanted.is_empty():
		await _still()
		_cost()
	print("%s (%d failed)" % ["ALL FOOT LOCK CHECKS PASSED" if failures == 0 else "FOOT LOCK CHECK FAILED", failures])
	get_tree().quit(1 if failures > 0 else 0)


func _measure(course: String, lock: bool) -> Dictionary:
	var c: Array = COURSES[course]
	player.model.foot_lock = lock
	player.global_position = c[0]
	player.velocity = Vector3.ZERO
	player.model.face_instantly(c[1])
	player.model.reset_physics_interpolation()
	player.reset_physics_interpolation()
	player.camera_rig.set(&"yaw", atan2(-c[1].x, -c[1].z))
	player.stamina = player.tuning.max_stamina
	player.weapons_out = c[4] == "walk"  # with a weapon in hand he doesn't run
	if c[4] == "walk":
		Input.action_press("walk")
	Input.action_press("move_forward")
	if c[4] == "sprint":
		Input.action_press("dodge_sprint")
	await _seconds(c[2])
	rows.clear()
	await _seconds(c[3])
	var r := rows.duplicate()
	var clip := player.model.current_anim()
	var pace := Vector2(player.velocity.x, player.velocity.z).length()
	Input.action_release("dodge_sprint")
	Input.action_release("move_forward")
	Input.action_release("walk")
	await _seconds(0.3)
	var out := _read(r)
	print("%-17s %s  %s %.1f m/s, %d pictures: slides %.1f cm (usual %.1f) over %d steps, down %.0f%%, deepest %.1f cm, knee snap %.0f deg, straightest leg %.3f" % [
			course, "LOCK" if lock else "old ", clip, pace, r.size(), out.worst * 100, out.usual * 100, out.steps, out.down * 100, out.deep * 100, out.snap, out.reach])
	if OS.get_cmdline_user_args().has("trace"):
		for i in range(1, mini(r.size(), 110)):
			var line := ""
			for s: String in ["l", "r"]:
				var p: Array = r[i][s][0]
				var low := 0
				for k in 3:
					if p[k][1] < p[low][1]:
						low = k
				var v: Vector3 = (p[low][0] - r[i - 1][s][0][low][0]) / (r[i].t - r[i - 1].t)
				line += "| %d %s h %5.1f v %5.1f knee %4.0f off %4.1f %s " % [low, "DOWN" if r[i][s][3] else "    ", p[low][1] * 100, v.dot(c[1]), r[i][s][1], r[i][s][4] * 100, r[i][s][5]]
			print("%5.3f %s" % [r[i].t - r[0].t, line])
	return out


func _judge(course: String, old: Dictionary, new: Dictionary) -> void:
	var most := 0.06 if course.begins_with("walk_boxes") else SLIDE  # the body hops up those: now and then a landing skids
	_check(course + " slides under %.0f cm" % (most * 100), new.steps >= 1 and new.worst < most)
	_check(course + " feet not in the ground", new.deep < SUNK)
	_check(course + " knees do not snap (%.0f deg)" % new.snap, new.snap < SNAP)


func _record() -> void:
	var x := skel.get_global_transform_interpolated()
	var space := player.get_world_3d().direct_space_state
	var row := {"t": _time, "on": player.is_on_floor()}
	for s: String in ["l", "r"]:
		var pts: Array = []
		for p: Array in _sole[s]:
			var at: Vector3 = x * skel.get_bone_global_pose(skel.find_bone(p[0])) * p[1]
			var hit := space.intersect_ray(PhysicsRayQueryParameters3D.create(at + Vector3.UP * 0.6, at - Vector3.UP * 1.2, 1))
			var sunk_at := INF
			var ground: float = hit.position.y if not hit.is_empty() else -INF
			if not hit.is_empty() and not is_nan(FootLock.tread_height(hit, at)):
				# the step one sees, not the slope one walks on; the toes go by the ball
				ground = pts[1][0].y - pts[1][1] if pts.size() == 2 else FootLock.tread_height(hit, at)
				# touching the front of the next step by up to 4 cm does not count as sunk
				if pts.size() < 2:
					sunk_at = minf(FootLock.tread_height(hit, at + Vector3.RIGHT * 0.04), FootLock.tread_height(hit, at - Vector3.RIGHT * 0.04))
				else:
					sunk_at = -INF
			pts.append([at, at.y - ground, at.y - minf(ground, sunk_at)])
		var h: Vector3 = x * skel.get_bone_global_pose(skel.find_bone("thigh_" + s)).origin
		var k: Vector3 = x * skel.get_bone_global_pose(skel.find_bone("calf_" + s)).origin
		var a: Vector3 = x * skel.get_bone_global_pose(skel.find_bone("foot_" + s)).origin
		row[s] = [pts, rad_to_deg((k - h).angle_to(a - k)), h.distance_to(a) / (h.distance_to(k) + k.distance_to(a)),
				player.model._feet._feet[0 if s == "l" else 1].down, player.model._feet._feet[0 if s == "l" else 1].off.length(), "short %.0f" % (player.model._feet._feet[0 if s == "l" else 1].short * 100)]
	rows.append(row)


func _read(r: Array) -> Dictionary:
	var slides: Array[float] = []
	var deep := 0.0
	var snap := 0.0
	var reach := 0.0
	var down := 0
	for s: String in ["l", "r"]:
		var sum := Vector3.ZERO
		var worst := 0.0
		var n := 0
		var whole := false
		for i in r.size():
			var pts: Array = r[i][s][0]
			var low := 0
			for k in 3:
				deep = maxf(deep, -pts[k][2])
				if pts[k][1] < pts[low][1]:
					low = k
			reach = maxf(reach, r[i][s][2])
			if i > 1:
				snap = maxf(snap, absf(r[i][s][1] - 2.0 * r[i - 1][s][1] + r[i - 2][s][1]))
			if i > 0 and pts[low][1] < NEAR and r[i - 1][s][0][low][1] < NEAR + 0.01:
				var v: Vector3 = pts[low][0] - r[i - 1][s][0][low][0]
				v.y = 0.0
				sum += v
				worst = maxf(worst, sum.length())
				n += 1
				down += 1
			else:
				if n >= 3 and whole:
					slides.append(worst)
				whole = true
				sum = Vector3.ZERO
				worst = 0.0
				n = 0
	slides.sort()
	return {"worst": slides.max() if not slides.is_empty() else 0.0, "usual": slides[slides.size() / 2] if not slides.is_empty() else 0.0,
			"steps": slides.size(), "down": 0.5 * down / maxf(r.size(), 1), "deep": deep, "snap": snap, "reach": reach}


## Standing on a slope and turning about: both feet meet it, and nothing keeps creeping.
func _still() -> void:
	player.model.foot_lock = true
	player.global_position = Vector3(14, 1.6, 4)
	player.velocity = Vector3.ZERO
	player.model.face_instantly(Vector3.BACK)
	player.reset_physics_interpolation()
	await _seconds(0.8)
	rows.clear()
	await _seconds(0.5)
	var out := _read(rows.duplicate())
	_check("standing across a slope, feet not in it (%.1f cm)" % (out.deep * 100), out.deep < SUNK)
	var feet: Array = player.model._feet._feet
	_check("standing still, the feet rest and do not step about (%.1f, %.1f cm)" % [feet[0].off.length() * 100, feet[1].off.length() * 100], feet.all(func(f: Variant) -> bool: return f.step < 0.0 and f.off.length() < 0.075))


## What one layer takes on the processor for one character.
func _cost() -> void:
	var feet := player.model._feet
	feet.clip = &"Jog_Fwd"
	feet.travel = Vector3.FORWARD * 6.3
	var from := Time.get_ticks_usec()
	for i in 1000:
		feet._process_modification_with_delta(0.0001)
	print("one layer takes %.3f ms a picture" % ((Time.get_ticks_usec() - from) / 1e6))


func _check(what: String, ok: bool) -> void:
	print("%s  %s" % ["ok  " if ok else "FAIL", what])
	if not ok:
		failures += 1


func _seconds(t: float) -> void:
	await get_tree().create_timer(t).timeout
