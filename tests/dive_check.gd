extends Node
## Checks the dive (Dive): over rails, walls and crates of many sizes no part of him goes through, his hands come down
## about a metre behind, it costs a roll's stamina and invincibility, and where it is not safe he just rolls.
##   Godot_console.exe --headless --fixed-fps 120 --path . --script res://tests/run.gd -- dive_check [trace] [armed]

const BONES := [["Head", "neck_01", 0.10], ["neck_01", "spine_03", 0.09], ["spine_03", "pelvis", 0.11], ["upperarm_l", "lowerarm_l", 0.05], ["lowerarm_l", "hand_l", 0.04],
		["upperarm_r", "lowerarm_r", 0.05], ["lowerarm_r", "hand_r", 0.04], ["thigh_l", "calf_l", 0.07], ["calf_l", "foot_l", 0.05], ["foot_l", "ball_l", 0.04],
		["thigh_r", "calf_r", 0.07], ["calf_r", "foot_r", 0.05], ["foot_r", "ball_r", 0.04]]
## name: height, depth, distance from him when he rolls, dive wanted
const CASES := [["rail 0.4", 0.4, 0.1, 2.6, true], ["rail 0.7", 0.7, 0.1, 2.6, true], ["rail 1.0", 1.0, 0.1, 2.6, true], ["crate 0.5", 0.5, 0.8, 2.8, true],
		["wall 1.0 deep", 1.0, 0.8, 2.8, true], ["near 0.9", 0.9, 0.3, 1.6, true], ["far 0.7", 0.7, 0.3, 3.6, true], ["too high", 1.3, 0.2, 2.6, false], ["too low", 0.2, 0.2, 2.6, false],
		["too deep", 0.6, 1.6, 2.6, false], ["wall behind", 0.7, 0.2, 2.6, false], ["a drop behind", 0.7, 0.2, 2.6, false], ["low ceiling", 0.9, 0.2, 2.6, false], ["too far", 0.7, 0.2, 5.5, false]]

var player: Player
var skel: Skeleton3D
var failures := 0
var rows: Array = []
var box := AABB()
var things: Array[Node] = []


func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	var scene: Node = load("res://levels/sandbox/movement_test.tscn").instantiate()
	get_tree().root.add_child(scene)
	await _wait(0.3)
	player = get_tree().get_first_node_in_group(&"player") as Player
	skel = player.model._skeleton
	skel.skeleton_updated.connect(_record)
	var armed := OS.get_cmdline_user_args().has("armed")
	for c: Array in CASES:
		await _case(c, armed)
	if not armed:
		await _plain()
	print("%s (%d failed)" % ["ALL DIVE CHECKS PASSED" if failures == 0 else "DIVE CHECK FAILED", failures])
	get_tree().quit(1 if failures > 0 else 0)


func _solid(at: AABB) -> void:
	var b := StaticBody3D.new()
	var s := CollisionShape3D.new()
	s.shape = BoxShape3D.new()
	(s.shape as BoxShape3D).size = at.size
	b.add_child(s)
	get_tree().root.add_child(b)
	b.global_position = at.get_center()
	things.append(b)


func _place(armed: bool) -> void:
	player.weapons_out = armed
	player.stamina = 100.0

	player._set_state(Player.State.MOVE)
	player.global_position = Vector3(60, 20.02, 70)
	player.velocity = Vector3(0, 0, -8.6)
	player.model.face_instantly(Vector3.FORWARD)
	player.model.play(CharacterModel.ANIM_SPRINT, 0.0)
	player.reset_physics_interpolation()
	player.camera_rig.set(&"yaw", 0.0)
	Input.action_press("move_forward")
	Input.action_press("dodge_sprint")


func _case(c: Array, armed: bool) -> void:
	for t in things:
		t.free()
	things.clear()
	# a floor of its own high up
	var drop: bool = c[0] == "a drop behind"
	_solid(AABB(Vector3(50, 19, 30), Vector3(20, 1, 60)) if not drop else AABB(Vector3(50, 19, 60.0), Vector3(20, 1, 30)))
	_place(armed)
	await _wait(0.5)
	var front: float = player.global_position.z - c[3]
	if drop:
		things[0].global_position.z = front - c[2] - 0.3 + 15.0
	box = AABB(Vector3(57, 20, front - c[2]), Vector3(6, c[1], c[2]))
	_solid(box)
	if c[0] == "wall behind":
		_solid(AABB(Vector3(57, 20, front - 2.2), Vector3(6, 3, 0.3)))
	if c[0] == "low ceiling":
		_solid(AABB(Vector3(57, 21.75, front - 2.0), Vector3(6, 0.3, 4.0)))
	await get_tree().physics_frame
	await get_tree().physics_frame
	rows.clear()
	var stamina := player.stamina
	player._start_roll(Vector3.FORWARD)
	var dives: bool = player._dive != null
	var d := player._dive
	_check("%s: %s" % [c[0], "dives over it" if c[4] else "just rolls"], dives == c[4])
	var safe := 0.0
	var t := 0.0
	var landed := Vector3.INF
	var hand := INF
	while t < 1.5:
		await get_tree().physics_frame
		t += 1.0 / 60.0
		if player._iframe_timer > 0.0:
			safe += 1.0 / 60.0
		if dives and landed == Vector3.INF and player._dive == null:
			landed = player.global_position
			hand = rows[-1].hand
	Input.action_release("dodge_sprint")
	Input.action_release("move_forward")
	if not dives or not c[4]:
		if not c[4] and c[0] != "a drop behind":
			_check("%s: he stays on this side (%.2f m)" % [c[0], player.global_position.z - front], c[0] == "too low" or player.global_position.z > front or c[0] == "too far")
		return
	var deep := 0.0
	var where := ""
	var weapon := 0.0
	for r: Dictionary in rows:
		if r.through > deep:
			deep = r.through
			where = "%s at %.2f s, clip %.2f" % [r.part, r.time, r.at]
		weapon = maxf(weapon, r.weapon)
	_check("%s: nothing goes through it (%.1f cm %s)" % [c[0], deep * 100.0, where], deep < 0.005)
	if armed:
		_check("%s: nor does the weapon (%.1f cm)" % [c[0], weapon * 100.0], weapon < 0.01)
	_check("%s: hands down %.2f m behind it, back on his feet" % [c[0], front - c[2] - hand], absf(front - c[2] - hand - 1.35) < 0.65 and player.is_on_floor())
	_check("%s: rose %.2f m, %.2f s in the air, lands where he meant to (%.1f cm off)" % [c[0], d.rise, d.time, landed.distance_to(d.land) * 100.0], landed.distance_to(d.land) < 0.06)
	_check("%s: a roll's stamina (%.0f) and safe time (%.2f s)" % [c[0], stamina - player.roll_cost(), safe], absf(safe - d.run_up / d.pace - player.tuning.roll_iframes[player.load_tier()]) < 0.06)
	_check("%s: his own shape again" % c[0], player.get_node("CollisionShape3D").shape is CapsuleShape3D and player.collision_mask == 5)


## A roll with nothing in front is the same as before.
func _plain() -> void:
	var ends: Array = []
	for on: bool in [false, true]:
		for t in things:
			t.free()
		things.clear()
		_solid(AABB(Vector3(50, 19, 30), Vector3(20, 1, 60)))
		player.tuning.dive = on
		_place(false)
		await _wait(0.4)
		var from := player.global_position
		player._start_roll(Vector3.FORWARD)
		var n := 0
		while player.state == Player.State.ROLL and n < 100:
			await get_tree().physics_frame
			n += 1
		ends.append([n, from.distance_to(player.global_position)])
	Input.action_release("dodge_sprint")
	Input.action_release("move_forward")
	_check("a normal roll is the same: %d and %d ticks, %.3f and %.3f m" % [ends[0][0], ends[1][0], ends[0][1], ends[1][1]], ends[0][0] == ends[1][0] and absf(ends[0][1] - ends[1][1]) < 0.02)


func _record() -> void:
	if Engine.is_in_physics_frame() or player.state != Player.State.ROLL:
		return
	var world := skel.get_global_transform_interpolated()
	var at := func(b: String) -> Vector3: return world * skel.get_bone_global_pose(skel.find_bone(b)).origin
	var through := 0.0
	var part := ""
	for b: Array in BONES:
		var p: Vector3 = at.call(b[0])
		var q: Vector3 = at.call(b[1])
		for k in 5:
			var deep := _deep(p.lerp(q, k / 4.0), b[2])
			if deep > through:
				through = deep
				part = b[0]
	var weapon := 0.0
	var item := player.model._hand_items.get("r") as Node3D
	if is_instance_valid(item) and not player.model.is_sheathed():
		for k in 8:
			weapon = maxf(weapon, _deep(world * skel.global_transform.affine_inverse() * item.global_transform * Vector3(0, 0.12 + 0.11 * k, 0), 0.01))
	rows.append({"time": player._state_time, "at": player.model._anim.current_animation_position, "through": through, "part": part, "weapon": weapon,
			"hand": minf(at.call("hand_l").z, at.call("hand_r").z)})
	if OS.get_cmdline_user_args().has("trace"):
		print("  . %.3f %s clip %.2f y %.2f z %.2f through %.3f %s weapon %.3f hip %.2f" % [rows[-1].time, player.model.current_anim(), rows[-1].at, world.origin.y - 20.0, world.origin.z - box.end.z, through, part, weapon, at.call("pelvis").y - 20.0])


## How far a ball is into the obstacle (m).
func _deep(p: Vector3, r: float) -> float:
	var near := p.clamp(box.position, box.end)
	if near.distance_to(p) > 0.0001:
		return maxf(0.0, r - near.distance_to(p))
	return r + minf(box.end.y - p.y, minf(p.z - box.position.z, box.end.z - p.z))


func _check(what: String, ok: bool) -> void:
	print("%s  %s" % ["ok  " if ok else "FAIL", what])
	if not ok:
		failures += 1


func _wait(t: float) -> void:
	await get_tree().create_timer(t).timeout
