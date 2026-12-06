extends Node
## Zone travel with a friend (CASTLE_SWAMP_PLAN.md stage 1, now with the open world). Two copies:
##   host: plays in the open world (the Tithelands and Highcrown side by side, levels/realm/realm.gd).
##   a:    joins (the open world is the default, so nothing is reloaded), then walks out of the
##         village's north gate over the border into Highcrown's war camp: no loading, and the
##         host sees it get there.
## Then the host takes the party to the Sallow Mire (also in the open world): both step to the
## foot of the Postern Stair, nothing loads, and they still see each other. Prints RESULT lines.
## Start the host first:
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
	Net.world_scene = Net.REALM_SCENE
	_result(Net.host_game() == OK, "hosting")
	var p := await _wait_scene("Realm", 90.0)
	_result(p != null, "the open world loaded")
	# Wait for the friend's character to appear here.
	var ok := await _wait_players(2, 120.0)
	_result(ok, "the friend joined in the open world")
	_clear_enemies()
	if not ok:
		return
	# The friend walks over the border into the war camp: the host sees it there.
	var crossed := false
	var t := 0.0
	while t < 40.0 and not crossed:
		for q in get_tree().get_nodes_in_group(&"player"):
			if q != get_tree().get_first_node_in_group(&"local_player") and (q as Node3D).global_position.z < -205.0:
				var z := ZoneTerrain.at(get_tree(), (q as Node3D).global_position)
				crossed = z != null and String(z.zone_id) == "highcrown"
		await get_tree().create_timer(0.2).timeout
		t += 0.2
	_result(crossed, "the host sees the friend walk into Highcrown's war camp (no loading)")
	await get_tree().create_timer(6.0).timeout  # the friend has walked into the camp
	var scene := get_tree().current_scene
	_clear_enemies()
	Net.travel("sallow_mire", "")
	await get_tree().create_timer(4.0).timeout
	var foot := Net.ZONE_ORIGINS["sallow_mire"] + Vector3(0, 0, 176)
	_result(get_tree().current_scene == scene, "the party went to the Sallow Mire without loading")
	_result(p.zone() != null and String(p.zone().zone_id) == "sallow_mire", "the host is in the Sallow Mire")
	var seen := false
	for q in get_tree().get_nodes_in_group(&"player"):
		if q != get_tree().get_first_node_in_group(&"local_player"):
			var d := Vector2(q.global_position.x, q.global_position.z).distance_to(Vector2(foot.x, foot.z))
			seen = d < 12.0
			_result(seen, "the friend stands at the stair foot here too (%.1f m)" % d)
	if not seen:
		_result(false, "the friend is there at all")
	await get_tree().create_timer(6.0).timeout  # let the friend finish


func _friend() -> void:
	await get_tree().create_timer(4.0).timeout
	Net.world_scene = Net.WORLD_SCENE  # the open world, like the host
	Net.join_game("127.0.0.1")
	var p := await _wait_scene("Realm", 120.0)
	_result(p != null, "joined in the open world and placed")
	if p == null:
		return
	_result(multiplayer.has_multiplayer_peer() and not multiplayer.is_server(), "connected to the host")
	# Walk from inside the village gate over the border into the war camp, a step at a time.
	await get_tree().create_timer(3.0).timeout
	var scene := get_tree().current_scene
	var z := -168.0
	while z > -215.0:
		var at := Vector3(0, 0, z)
		var zt := ZoneTerrain.at(get_tree(), at)
		p.global_position = Vector3(0, zt.ground_y(at) + 0.2, z)
		p.velocity = Vector3.ZERO
		await get_tree().create_timer(0.1).timeout
		z -= 1.5
	await get_tree().create_timer(2.0).timeout
	_result(get_tree().current_scene == scene, "walked into Highcrown's war camp without loading")
	_result(p.zone() != null and String(p.zone().zone_id) == "highcrown", "the friend is in Highcrown now")
	var foot := Net.ZONE_ORIGINS["sallow_mire"] + Vector3(0, 0, 176)
	var t := 0.0
	while t < 30.0 and Vector2(p.global_position.x, p.global_position.z).distance_to(Vector2(foot.x, foot.z)) > 12.0:
		await get_tree().create_timer(0.2).timeout
		t += 0.2
	_result(get_tree().current_scene == scene, "followed the party into the Sallow Mire without loading")
	var d := Vector2(p.global_position.x, p.global_position.z).distance_to(Vector2(foot.x, foot.z))
	_result(d < 12.0, "standing at the foot of the Postern Stair (%.1f m)" % d)
	_result(multiplayer.has_multiplayer_peer() and multiplayer.get_unique_id() != 1, "still connected")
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
