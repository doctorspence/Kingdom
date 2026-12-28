extends Node
## Blackthorn Vale with a friend, in the open world (levels/realm/realm.gd). Two copies:
##   host: starts in the Vale, waits for the friend, then takes the party back west to the Sallow Mire:
##         both step to the Mire's east edge, nothing loads.
##   a:    joins, stands in the Vale by the host, sees everyone there and the same sky, then follows.
## Prints RESULT lines. Start the host first:
##   Godot_console --headless --path . --script res://tests/run.gd -- net_vale_check host
##   Godot_console --headless --path . --script res://tests/run.gd -- net_vale_check a

var role := "host"
var _fails := 0
## The friend says this in chat once they have looked round the Vale. (They connect briefly from the open
## world first, so being counted as "here" is not enough on a slow computer.)
const SEEN := "seen the Vale"
var _friend_ready := false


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
	await get_tree().create_timer(1.0 if role == "host" else 12.0).timeout
	get_tree().quit()


func _host() -> void:
	Net.world_scene = Net.REALM_SCENE
	Net.start_zone = "witch_hunter"
	Net.chat_received.connect(func(_who: String, text: String, _system: bool) -> void: _friend_ready = _friend_ready or text == SEEN)
	_result(Net.host_game() == OK, "hosting in Blackthorn Vale")
	var p := await _wait_scene("Realm", 120.0)
	_result(p != null, "the Vale loaded")
	var ok := await _wait_players(2, 150.0)
	_result(ok, "the friend joined in the Vale")
	if not ok:
		return
	var friend := _other()
	(get_tree().current_scene.get(&"zones")["witch_hunter"] as Node).get_node(^"Weather").set_time("sunset")
	_result(friend != null and p.global_position.distance_to(friend.global_position) < 200.0, "the friend's character is here (%s)" % (friend.global_position.round() if friend else Vector3.ZERO))
	var t := 0.0
	while t < 180.0 and not _friend_ready:
		await get_tree().create_timer(0.2).timeout
		t += 0.2
	_result(_friend_ready, "the friend has looked round")
	Net.travel("sallow_mire", "from_witch_hunter")
	var scene := get_tree().current_scene
	await get_tree().create_timer(3.0).timeout
	_result(get_tree().current_scene == scene, "the party went to the Mire without loading")
	var east := Net.ZONE_ORIGINS["sallow_mire"] + Vector3(124, 0, -38)
	_result(Vector2(p.global_position.x, p.global_position.z).distance_to(Vector2(east.x, east.z)) < 10.0, "the host is at the Mire's east edge")
	friend = _other()
	if friend:
		var d := Vector2(friend.global_position.x, friend.global_position.z).distance_to(Vector2(east.x, east.z))
		_result(d < 12.0, "the friend stands at the Mire's east edge too (%.1f m)" % d)
	await get_tree().create_timer(6.0).timeout


func _friend() -> void:
	await get_tree().create_timer(6.0).timeout
	Net.world_scene = Net.WORLD_SCENE  # friends load the open world first, then are sent on
	Net.join_game("127.0.0.1")
	var p := await _wait_scene("Realm", 180.0)
	_result(p != null, "joined in the open world and placed")
	if p == null:
		return
	_result(multiplayer.has_multiplayer_peer() and not multiplayer.is_server(), "connected to the host")
	_result(p.zone() != null and String(p.zone().zone_id) == "witch_hunter", "standing in Blackthorn Vale (%s)" % p.global_position.round())
	var t := 0.0
	while t < 20.0 and _other() == null:
		await get_tree().create_timer(0.2).timeout
		t += 0.2
	_result(_other() != null, "the host's character is here")
	var seen := get_tree().get_nodes_in_group(&"enemies").filter(func(e: Enemy) -> bool: return String(e.data.id).begins_with("enemy_wh_"))
	_result(seen.size() >= 15, "sees the witch hunters (%d)" % seen.size())
	var coven := get_tree().get_nodes_in_group(&"enemies").filter(func(e: Enemy) -> bool: return String(e.data.id).begins_with("enemy_vale_"))
	_result(coven.size() >= 16, "sees the coven (%d)" % coven.size())
	var near := seen.filter(func(e: Enemy) -> bool: return p.zone() != null and e.global_position.y > p.zone().ground_y(e.global_position) - 0.5)
	_result(near.size() == seen.size(), "...all of them on their feet, none under the ground")
	var pair := seen.filter(func(e: Enemy) -> bool: return e.data.id in [&"enemy_wh_hunter", &"enemy_wh_crossbowman"])
	var dressed := pair.filter(func(e: Enemy) -> bool:
		var own := "WH_hat" if String(e.data.id) == "enemy_wh_hunter" else "WH_helm"
		return e.model.get("outfit") is PackedScene and own in e.model.outfit.resource_path)
	_result(dressed.size() == pair.size(), "...hunters in hats, crossbowmen in helms")
	var sky := (get_tree().current_scene.get(&"zones")["witch_hunter"] as Node).get_node(^"Weather")
	t = 0.0
	while t < 30.0 and String(sky.time_name) != "sunset":  # the host moved the clock to sunset
		await get_tree().create_timer(0.2).timeout
		t += 0.2
	_result(String(sky.time_name) == "sunset" and DayNight.night < 0.5, "the same sunset as the host's")
	Net.send_chat(SEEN)
	t = 0.0
	while t < 40.0 and not (p.zone() != null and String(p.zone().zone_id) == "sallow_mire"):
		await get_tree().create_timer(0.2).timeout
		t += 0.2
	_result(p.zone() != null and String(p.zone().zone_id) == "sallow_mire", "in the Sallow Mire")
	_result(Net.mode == Net.Mode.JOIN and multiplayer.get_unique_id() != 1, "still a friend, still connected")


func _other() -> Node3D:
	for q in get_tree().get_nodes_in_group(&"player"):
		if q != get_tree().get_first_node_in_group(&"local_player") and not q.is_queued_for_deletion():
			return q
	return null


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
	var t := 0.0
	var steady := 0.0
	while t < timeout:
		steady = steady + 0.2 if get_tree().get_nodes_in_group(&"player").size() >= n else 0.0
		if steady >= 5.0:
			return true
		await get_tree().create_timer(0.2).timeout
		t += 0.2
	return false
