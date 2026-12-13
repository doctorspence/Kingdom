extends Node
## QA (round 5): the mill tailrace. Round 5 lengthened the tailrace cut to x -92.5 and removed the three low
## collision walls that kept people out of the trench. Headless:
##   Godot --headless --path . --script res://tests/run.gd -- qa_tithe_r5_race
## 1. Prints a ground cross-section across the trench (depth, wall steepness) and how close the cut comes to
##    Mill Lane (tracks) and roads.
## 2. Drops the real player into the trench at several points and holds "move_forward" toward each bank
##    (north, south) and along the trench (east) for 4 s: can they get out?
## Exit code = number of trench points the player cannot leave at all.

const Z := -1.3
const XS := [-100.0, -97.0, -94.0]

var scene: Node3D
var terrain: ZoneTerrain
var player: Player


func _ready() -> void:
	_run.call_deferred()


func _physics(n: int) -> void:
	for i in n:
		await get_tree().physics_frame


func _run() -> void:
	scene = load("res://levels/tithelands/tithelands.tscn").instantiate()
	get_tree().root.add_child(scene)
	await _physics(200)
	terrain = scene.get_node("Terrain")
	player = get_tree().get_first_node_in_group(&"player") as Player
	for e in get_tree().get_nodes_in_group(&"enemies"):
		(e as Node3D).global_position = Vector3(300, 0, 300)
		(e as Node).process_mode = Node.PROCESS_MODE_DISABLED
	for x: float in [-100.0, -96.0, -93.0, -92.0, -91.0]:
		var row := "SECTION x %6.1f:" % x
		for k in 13:
			var z := -4.3 + k * 0.5
			row += " %.2f" % terrain.height_at(x, z)
		print(row + "   (z -4.3 .. 1.7 step 0.5)")
	for x: float in [-100.0, -96.0, -93.0, -92.5]:
		var p := Vector2(x, Z)
		print("CUT (%.1f, %.1f): track %.1f m, road %.1f m" % [x, Z, terrain._distance_to_lines(terrain.tracks, p), terrain._distance_to_lines(terrain.roads, p)])
	var stuck := 0
	for x: float in XS:
		var escaped := 0
		for dir in [["north", 0.0], ["south", 180.0], ["east", -90.0]]:
			var r: Array = await _try(x, dir[1])
			var out: bool = r[0]
			if out:
				escaped += 1
			print("TRY from (%.1f, %.1f) %-5s -> (%.1f, %.2f, %.1f) %s" % [x, Z, dir[0], r[1].x, r[1].y, r[1].z, "OUT" if out else "still in the trench"])
		if escaped == 0:
			# Round 6 (qa): the TailraceLadder (Places/TailraceLadder) is an exit too: walk to its foot along the
			# trench, grab it, climb; out = standing on the yard above.
			var lr: Array = await _ladder_out(x)
			print("TRY from (%.1f, %.1f) via the TailraceLadder -> %s %s" % [x, Z, lr[1], "OUT" if lr[0] else "still in the trench"])
			if lr[0]:
				escaped += 1
		if escaped == 0:
			stuck += 1
			print("FAIL the player cannot leave the trench at x %.1f" % x)
	print("QA_R5_RACE %s: %d stuck point(s)" % ["PASS" if stuck == 0 else "FAIL", stuck])
	get_tree().quit(stuck)


func _try(x: float, yaw_deg: float) -> Array:
	var floor_y := terrain.height_at(x, Z)
	player.global_position = Vector3(x, floor_y + 0.3, Z)
	player.velocity = Vector3.ZERO
	player.reset_physics_interpolation()
	player.camera_rig.yaw = deg_to_rad(yaw_deg)
	await _physics(20)
	var start_y := player.global_position.y
	Input.action_press("move_forward")
	for i in 240:
		player.camera_rig.yaw = deg_to_rad(yaw_deg)
		await get_tree().physics_frame
	Input.action_release("move_forward")
	await _physics(10)
	var p := player.global_position
	# Out = more than 1.2 m from the trench centre line sideways and at least 0.8 m above the trench floor,
	# or past the trench's east end.
	var out := (absf(p.z - Z) > 1.2 and p.y > start_y + 0.8) or p.x > -92.0
	return [out, p]


func _ladder_out(x: float) -> Array:
	var l := scene.get_node_or_null("Places/TailraceLadder") as Ladder
	if l == null:
		return [false, "no TailraceLadder"]
	var floor_y := terrain.height_at(x, Z)
	if player.state != Player.State.MOVE:
		player.call("_set_state", Player.State.MOVE)
	player.global_position = Vector3(x, floor_y + 0.3, Z)
	player.velocity = Vector3.ZERO
	player.reset_physics_interpolation()
	await _physics(20)
	var foot := l.climb_point(0.0)
	Input.action_press("move_forward")
	for i in 600:
		var d := foot - player.global_position
		d.y = 0.0
		if d.length() < 0.6:
			break
		player.camera_rig.yaw = atan2(-d.x, -d.z)
		await get_tree().physics_frame
	Input.action_release("move_forward")
	await _physics(5)
	var reach := Vector2(player.global_position.x - foot.x, player.global_position.z - foot.z).length()
	if reach > 1.5:
		return [false, "could not reach the ladder foot (%.1f m short, at %s)" % [reach, player.global_position.snappedf(0.01)]]
	l.interact(player)
	await _physics(2)
	Input.action_press("move_forward")
	for i in 900:
		await get_tree().physics_frame
		if player.state == Player.State.MOVE and i > 30:
			break
	Input.action_release("move_forward")
	await _physics(30)
	var p := player.global_position
	return [p.y > floor_y + 1.5 and player.state == Player.State.MOVE, p.snappedf(0.01)]
