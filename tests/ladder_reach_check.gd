extends Node
## Checks that the climber's hands and feet are really on the rungs while going up and
## down a ladder (LadderClimb IK). For every planted limb it measures how far the palm or
## the ball of the foot is from the rung it should be on. Run:
##   Godot_console.exe --path . --script res://tests/run.gd -- ladder_reach_check
## (works headless too; it only reads bone positions).

const HAND_TOL := 0.06
const FOOT_TOL := 0.06

var player: Player
var ladder: Ladder
var sk: Skeleton3D
var worst := {"hand": 0.0, "foot": 0.0}
var samples := 0


func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	var scene: Node = load("res://levels/sandbox/combat_test.tscn").instantiate()
	get_tree().root.add_child(scene)
	await _physics(40)
	player = get_tree().get_first_node_in_group(&"player") as Player
	for e in get_tree().get_nodes_in_group(&"enemies"):
		(e as Node3D).global_position = Vector3(60, 0, 60)
	ladder = Ladder.new()
	ladder.height = 4.0
	ladder.top_exit = Vector3(0, 4.0, -0.9)
	ladder.position = Vector3(0, 0, 12)
	scene.add_child(ladder)
	await _physics(10)
	sk = player.find_children("*", "Skeleton3D", true, false)[0]

	player.global_position = ladder.climb_point(0.0) + Vector3(0, 0.05, 0.5)
	await _physics(10)
	player.start_climb(ladder)
	while player._climb_stage != Player.ClimbStage.CLIMB:
		await get_tree().physics_frame
	Input.action_press("move_forward")
	await _measure(1.4, "up")
	Input.action_release("move_forward")
	await _physics(30)
	Input.action_press("move_back")
	await _measure(1.4, "down")
	Input.action_release("move_back")

	var ok: bool = worst["hand"] <= HAND_TOL and worst["foot"] <= FOOT_TOL and samples > 20
	print("ladder reach: %d samples, worst hand gap %.3f m, worst foot gap %.3f m -> %s" % [
			samples, worst["hand"], worst["foot"], "PASS" if ok else "FAIL"])
	get_tree().quit(0 if ok else 1)


func _measure(seconds: float, label: String) -> void:
	var t := 0.0
	while t < seconds:
		# bone poses only show the IK right after the modifiers ran
		await sk.skeleton_updated
		t += get_process_delta_time()
		var lc: LadderClimb = sk.get_node_or_null("LadderClimb")
		if lc == null or lc.weight < 0.99:
			continue
		var to_ladder := ladder.global_transform.affine_inverse()
		for limb in lc._limbs:
			var rp := LadderClimb.rung_of_pair(limb["pair"], lc.progress)
			if rp.y > 0.001 and rp.y < 0.999:
				continue  # reaching for the next rung: not planted
			var bones: Array = limb["bones"]
			var p := to_ladder * (sk.global_transform * lc.contact_point(sk, bones[2], limb["hand"]))
			var rung_y: float
			var gap: float
			if limb["hand"]:
				rung_y = roundf(rp.x + LadderClimb.HAND_RUNGS) * lc.rung_gap
				gap = Vector2(p.y - rung_y, p.z).length() - LadderClimb.PALM_OFF
				gap = absf(gap)
			else:
				rung_y = roundf(rp.x + LadderClimb.FOOT_RUNGS) * lc.rung_gap
				var top := rung_y + 0.025 if rung_y > 0.0 else 0.035
				gap = Vector2(p.y - (top + LadderClimb.SOLE), clampf(p.z, -0.03, 0.06) - p.z).length()
			var kind := "hand" if limb["hand"] else "foot"
			worst[kind] = maxf(worst[kind], gap)
			samples += 1
	print("%s: progress %.2f" % [label, sk.get_node("LadderClimb").progress])


func _physics(n: int) -> void:
	for i in n:
		await get_tree().physics_frame
