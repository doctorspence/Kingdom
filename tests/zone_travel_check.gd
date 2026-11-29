extends Node
## Zone travel (CASTLE_SWAMP_PLAN.md stage 1), playing alone as the host:
## starts in Highcrown, checks the player stands on the ground and its enemies spawned,
## walks into the exit to the Tithelands, checks we arrive by the moat drain, then walks
## back into the exit to Highcrown and checks we arrive at the Sluice. Prints "PASS" or "FAIL".
##   Godot_console --headless --path . --script res://tests/run.gd -- zone_travel_check

var _fails := 0


func _ready() -> void:
	_run.call_deferred()


func _ok(cond: bool, what: String) -> void:
	print(("  ok    " if cond else "  FAIL  ") + what)
	if not cond:
		_fails += 1


func _run() -> void:
	print("zone_travel_check")
	_ok(Net.zone_of("res://levels/highcrown/highcrown.tscn") == "highcrown", "zone ids are known")
	Net.world_scene = Net.ZONES["highcrown"]
	var err := Net.host_game()
	_ok(err == OK, "host started")
	var p := await _wait_player("Highcrown")
	_ok(p != null, "Highcrown loaded with a player")
	if p == null:
		return _end()
	await _secs(2.0)
	var t := get_tree().get_first_node_in_group(&"zone_terrain") as ZoneTerrain
	var ground := t.height_at(p.global_position.x, p.global_position.z)
	_ok(absf(p.global_position.y - ground) < 1.5, "player stands on the ground (%.1f vs %.1f)" % [p.global_position.y, ground])
	_ok(not p.is_dead(), "player alive")
	var kinds := {}
	for e in get_tree().get_nodes_in_group(&"enemies"):
		kinds[String(e.get(&"data").display_name)] = true
	print("  enemies: ", kinds.keys())
	_ok(kinds.size() >= 5, "at least 5 kinds of enemy in Highcrown (%d)" % kinds.size())
	for k in ["Sir Odo Vane, Warden of the Gate", "High Commander Aldous Grey", "Lord Censor Aubrecht", "White Knight Crossbowman"]:
		_ok(kinds.has(k), "%s is there" % k)
	_clear_enemies()

	# Into the Sluice: travel to the Tithelands.
	await _stand_in_exit("ToTithelands")
	p = await _wait_player("Tithelands")
	_ok(p != null, "arrived in the Tithelands")
	if p == null:
		return _end()
	await _secs(1.0)
	var a0 := get_tree().current_scene.get_node(^"Arrivals/from_highcrown/A0") as Node3D
	_ok(Net.arrival == "from_highcrown", "arrival is from_highcrown")
	_ok(a0 != null and Vector2(p.global_position.x, p.global_position.z).distance_to(Vector2(a0.global_position.x, a0.global_position.z)) < 6.0,
			"standing at the drain by the moat (%s)" % p.global_position)
	t = get_tree().get_first_node_in_group(&"zone_terrain") as ZoneTerrain
	ground = t.height_at(p.global_position.x, p.global_position.z)
	_ok(absf(p.global_position.y - ground) < 1.5, "on the ground there")
	var session := get_tree().get_first_node_in_group(&"game_session")
	_ok(String(session.call(&"world_data").zone) == "tithelands", "the world save would say the Tithelands")
	_clear_enemies()

	# And back through the drain to Highcrown.
	await _stand_in_exit("ToHighcrown")
	p = await _wait_player("Highcrown")
	_ok(p != null, "back in Highcrown")
	if p == null:
		return _end()
	await _secs(1.0)
	_ok(Vector2(p.global_position.x, p.global_position.z).distance_to(Vector2(107, 179)) < 8.0, "arrived in the Siege Lines (%s)" % p.global_position)
	_clear_enemies()

	# Out of the North Postern, down into the Sallow Mire.
	await _stand_in_exit("ToSallowMire")
	p = await _wait_player("SallowMire")
	_ok(p != null, "arrived in the Sallow Mire")
	if p == null:
		return _end()
	await _secs(2.0)
	_ok(Vector2(p.global_position.x, p.global_position.z).distance_to(Vector2(0, 158)) < 8.0, "at the foot of the Postern Stair (%s)" % p.global_position)
	t = get_tree().get_first_node_in_group(&"zone_terrain") as ZoneTerrain
	_ok(absf(p.global_position.y - t.height_at(p.global_position.x, p.global_position.z)) < 1.5, "on the ground there")
	_ok(not p.is_dead(), "alive")
	kinds = {}
	for e in get_tree().get_nodes_in_group(&"enemies"):
		kinds[String(e.get(&"data").display_name)] = true
	print("  enemies: ", kinds.keys())
	for k in ["Drowned", "Mire Witch", "Bog Brute", "Mire Hound", "The Bog Lantern"]:
		_ok(kinds.has(k), "%s is there" % k)
	_clear_enemies()

	# And back up the stair.
	await _stand_in_exit("ToHighcrown")
	p = await _wait_player("Highcrown")
	_ok(p != null, "back in Highcrown from the mire")
	if p:
		await _secs(1.0)
		_ok(Vector2(p.global_position.x, p.global_position.z).distance_to(Vector2(36, -121)) < 8.0, "inside the North Postern (%s)" % p.global_position)
	_end()


func _end() -> void:
	print("PASS: 0 problem(s)" if _fails == 0 else "FAIL: %d problem(s)" % _fails)
	get_tree().quit(0 if _fails == 0 else 1)


func _clear_enemies() -> void:
	for e in get_tree().get_nodes_in_group(&"enemies"):
		e.queue_free()


func _stand_in_exit(exit_name: String) -> void:
	var ex := get_tree().current_scene.find_child(exit_name, true, false) as Node3D
	_ok(ex != null, "exit %s exists" % exit_name)
	if ex == null:
		return
	var p := get_tree().get_first_node_in_group(&"local_player") as Node3D
	for i in 50:  # keep putting the player there until the zone changes
		if not is_instance_valid(p) or not is_instance_valid(ex):
			return
		p.global_position = ex.global_position + Vector3.UP * 0.6
		p.set(&"velocity", Vector3.ZERO)
		await _secs(0.1)


func _wait_player(scene_name: String) -> Player:
	for i in 900:
		await get_tree().process_frame
		var cs := get_tree().current_scene
		if cs and cs.name == scene_name:
			var p := get_tree().get_first_node_in_group(&"local_player") as Player
			if p and p.is_inside_tree():
				return p
	return null


func _secs(s: float) -> void:
	await get_tree().create_timer(s).timeout
