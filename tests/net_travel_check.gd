extends Node
## Zone travel with a friend (CASTLE_SWAMP_PLAN.md stage 1). Two copies of the game:
##   host: plays in Highcrown.
##   a:    joins with the Tithelands loaded (the default), so it must be sent on to Highcrown.
## Then both walk into the exit to the Sallow Mire; the host moves the party, the friend
## loads the mire and joins again. Prints RESULT lines. Start the host first:
##   Godot_console --headless --path . --script res://tests/run.gd -- net_travel_check host
##   Godot_console --headless --path . --script res://tests/run.gd -- net_travel_check a
## (tests/run_net_travel_check.ps1 does both.)

var role := "host"
var _fails := 0


func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	role = String(args[1]) if args.size() > 1 else "host"
	_run.call_deferred()


func _result(cond: bool, what: String) -> void:
	print("RESULT %s %s %s" % [role, "ok  " if cond else "FAIL", what])
	if not cond:
		_fails += 1


func _run() -> void:
	if role == "host":
		await _host()
	else:
		await _friend()
	print("RESULT %s %s" % [role, "PASS" if _fails == 0 else "FAIL (%d)" % _fails])
	await get_tree().create_timer(1.0 if role == "host" else 12.0).timeout  # the friend stays while the host checks
	get_tree().quit()


func _host() -> void:
	Net.world_scene = Net.ZONES["highcrown"]
	_result(Net.host_game() == OK, "hosting")
	var p := await _wait_scene("Highcrown", 60.0)
	_result(p != null, "Highcrown loaded")
	# Wait for the friend's character to appear here.
	var ok := await _wait_players(2, 90.0)
	_result(ok, "the friend joined in Highcrown (sent on from the Tithelands)")
	_clear_enemies()
	if not ok:
		return
	await _gather("ToSallowMire", "SallowMire", 40.0)
	p = await _wait_scene("SallowMire", 60.0)
	_result(p != null, "the host is in the Sallow Mire")
	ok = await _wait_players(2, 90.0)
	_result(ok, "the friend joined again in the Sallow Mire")
	if ok:
		await get_tree().create_timer(3.0).timeout
		for q in get_tree().get_nodes_in_group(&"player"):
			if q != get_tree().get_first_node_in_group(&"local_player"):
				var d := Vector2(q.global_position.x, q.global_position.z).distance_to(Vector2(0, 158))
				_result(d < 12.0, "the friend stands at the stair foot here too (%.1f m)" % d)
	await get_tree().create_timer(6.0).timeout  # let the friend finish


func _friend() -> void:
	await get_tree().create_timer(4.0).timeout
	Net.world_scene = Net.WORLD_SCENE  # loads the Tithelands; the host is elsewhere
	Net.join_game("127.0.0.1")
	var p := await _wait_scene("Highcrown", 90.0)
	_result(p != null, "sent on to Highcrown and placed")
	if p == null:
		return
	_result(multiplayer.has_multiplayer_peer() and not multiplayer.is_server(), "connected to the host")
	await _gather("ToSallowMire", "SallowMire", 40.0)
	p = await _wait_scene("SallowMire", 90.0)
	_result(p != null, "followed the party into the Sallow Mire")
	if p:
		await get_tree().create_timer(2.0).timeout
		_result(multiplayer.has_multiplayer_peer() and multiplayer.get_unique_id() != 1, "connected again after travelling")
		var d := Vector2(p.global_position.x, p.global_position.z).distance_to(Vector2(0, 158))
		_result(d < 12.0, "standing at the foot of the Postern Stair (%.1f m)" % d)
		_result(Net.mode == Net.Mode.JOIN, "still a friend (not hosting)")


## Keep our own character in the exit until the zone changes.
func _gather(exit_name: String, next_scene: String, timeout: float) -> void:
	var t := 0.0
	while t < timeout:
		var cs := get_tree().current_scene
		if cs and cs.name == next_scene:
			return
		var ex := cs.find_child(exit_name, true, false) as Node3D if cs else null
		var p := get_tree().get_first_node_in_group(&"local_player") as Node3D
		if ex and p and is_instance_valid(p):
			p.global_position = ex.global_position + Vector3.UP * 0.6
			p.set(&"velocity", Vector3.ZERO)
		await get_tree().create_timer(0.1).timeout
		t += 0.1


func _wait_scene(scene_name: String, timeout: float) -> Player:
	var t := 0.0
	while t < timeout:
		var cs := get_tree().current_scene
		if cs and cs.name == scene_name:
			var p := get_tree().get_first_node_in_group(&"local_player") as Player
			if p and p.is_inside_tree() and p.visible:
				return p
		await get_tree().create_timer(0.2).timeout
		t += 0.2
	return null


func _wait_players(n: int, timeout: float) -> bool:
	# The friend must stay for 5 s in a row (a friend sent on to another zone drops out
	# and joins again, so a first count can be gone a moment later).
	var t := 0.0
	var steady := 0.0
	while t < timeout:
		steady = steady + 0.2 if get_tree().get_nodes_in_group(&"player").size() >= n else 0.0
		if steady >= 5.0:
			return true
		await get_tree().create_timer(0.2).timeout
		t += 0.2
	return false


func _clear_enemies() -> void:
	for e in get_tree().get_nodes_in_group(&"enemies"):
		e.queue_free()
