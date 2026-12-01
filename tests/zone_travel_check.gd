extends Node
## Zone travel (CASTLE_SWAMP_PLAN.md stage 1, now with the open world), playing alone as the host:
## starts in the open world (levels/realm/realm.gd: the Tithelands and Highcrown side by side),
## checks Highcrown's enemies and bosses are there, walks into the North Postern's exit to the
## Sallow Mire (the one way that still loads), checks we arrive at the foot of the Postern Stair,
## then walks back up and checks we are inside the North Postern again, in the open world. Then
## fast travel from the Mire to the Tithelands' Crossroads shrine (found by hand: checks keep no
## save) loads the open world and puts us there. Prints "PASS" or "FAIL".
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
	_ok(Net.scene_for("highcrown") == Net.REALM_SCENE and Net.scene_for("tithelands") == Net.REALM_SCENE, "the Tithelands and Highcrown are played in the open world")
	_ok(Net.scene_for("sallow_mire") == Net.ZONES["sallow_mire"], "the Sallow Mire is still its own map")
	Net.world_scene = Net.REALM_SCENE
	_ok(Net.host_game() == OK, "host started")
	var p := await _wait_player("Realm")
	_ok(p != null, "the open world loaded with a player")
	if p == null:
		return _end()
	await _secs(2.0)
	var t := ZoneTerrain.at(get_tree(), p.global_position)
	_ok(t != null and absf(p.global_position.y - t.ground_y(p.global_position)) < 1.5, "player stands on the ground")
	var hc := get_tree().current_scene.get_node(^"Highcrown")
	var kinds := {}
	for e in get_tree().get_nodes_in_group(&"enemies"):
		if hc.is_ancestor_of(e):
			kinds[String(e.get(&"data").display_name)] = true
	print("  Highcrown enemies: ", kinds.keys())
	_ok(kinds.size() >= 5, "at least 5 kinds of enemy in Highcrown (%d)" % kinds.size())
	for k in ["Sir Odo Vane, Warden of the Gate", "High Commander Aldous Grey", "Lord Censor Aubrecht", "White Knight Crossbowman"]:
		_ok(kinds.has(k), "%s is there" % k)
	_clear_enemies()

	# Out of the North Postern, down into the Sallow Mire (loads).
	await _stand_in_exit("ToSallowMire")
	p = await _wait_player("SallowMire")
	_ok(p != null, "arrived in the Sallow Mire")
	if p == null:
		return _end()
	await _secs(2.0)
	_ok(Vector2(p.global_position.x, p.global_position.z).distance_to(Vector2(0, 158)) < 8.0, "at the foot of the Postern Stair (%s)" % p.global_position)
	t = get_tree().get_first_node_in_group(&"zone_terrain") as ZoneTerrain
	_ok(absf(p.global_position.y - t.height_at(p.global_position.x, p.global_position.z)) < 1.5, "on the ground there")
	var kinds_m := {}
	for e in get_tree().get_nodes_in_group(&"enemies"):
		kinds_m[String(e.get(&"data").display_name)] = true
	print("  enemies: ", kinds_m.keys())
	for k in ["Drowned", "Mire Witch", "Bog Brute", "Mire Hound", "The Bog Lantern"]:
		_ok(kinds_m.has(k), "%s is there" % k)
	_clear_enemies()

	# And back up the stair, into the open world.
	await _stand_in_exit("ToHighcrown")
	p = await _wait_player("Realm")
	_ok(p != null, "back in the open world from the mire")
	if p:
		await _secs(1.0)
		var postern := Vector3(36, 0, -121) + Net.ZONE_ORIGINS["highcrown"]
		_ok(Vector2(p.global_position.x, p.global_position.z).distance_to(Vector2(postern.x, postern.z)) < 8.0, "inside the North Postern (%s)" % p.global_position)
		_ok(p.zone() and String(p.zone().zone_id) == "highcrown", "in Highcrown")
		await _fast_travel_from_the_mire(p)
	_end()


## From the Mire, fast travel to the Tithelands' Crossroads shrine: loads the open world.
func _fast_travel_from_the_mire(p: Player) -> void:
	_clear_enemies()
	await _stand_in_exit("ToSallowMire")
	p = await _wait_player("SallowMire")
	if p == null:
		_ok(false, "back in the mire for fast travel")
		return
	await _secs(1.0)
	_clear_enemies()
	var tithe := "%s/tithelands" % Net.world_name
	_ok(p.travel_to_zone_shrine("tithelands", "crossroads") != "", "can't travel to a shrine you haven't found")
	p.exploration.discover_shrine(tithe, &"crossroads")
	p.exploration.note_shrine(tithe, &"crossroads", "The Crossroads", Vector3(0, 0, 40), 364.0)
	var hud := get_tree().current_scene.get_node_or_null(^"Hud")
	var map: MapPanel = hud.get(&"_map_panel") if hud else null
	_ok(map != null, "the mire has a map")
	if map == null:
		return
	map.open(p, true)
	await _secs(0.2)
	var names := map.travel_buttons().map(func(b: Button) -> String: return b.text)
	_ok(names.has("The Crossroads"), "the map offers the Tithelands' Crossroads from the mire (%s)" % [names])
	var tabs := (map.get(&"_tabs") as Node).get_children().filter(func(b: Node) -> bool: return not b.is_queued_for_deletion()).map(func(b: Node) -> String: return (b as Button).text)
	_ok(tabs.has("The Tithelands") and not tabs.has("Highcrown"), "a zone you've never been to isn't on the map (%s)" % [tabs])
	map.call(&"_zoom_by", 1.0 / MapPanel.ZOOM_STEP, Vector2(300, 300))
	_ok(map.view == MapPanel.REALM_VIEW, "zooming out past the zone shows the whole realm")
	map.call(&"_zoom_by", MapPanel.ZOOM_STEP, Vector2(300, 300))
	map.call(&"_zoom_by", MapPanel.ZOOM_STEP, Vector2(300, 300))
	_ok(map.view != MapPanel.REALM_VIEW and float(map.get(&"_zoom")) > 1.1, "and zooming in opens a zone, closer")
	map.choose("tithelands", "crossroads")
	p = await _wait_player("Realm")
	_ok(p != null, "fast travelled to the Tithelands (the open world)")
	if p == null:
		return
	await _secs(1.0)
	var shrine := Shrine.by_id(get_tree(), &"crossroads")
	_ok(shrine != null and p.global_position.distance_to(shrine.spawn_transform().origin) < 3.0,
			"standing at the Crossroads shrine (%s)" % p.global_position)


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
	for i in 1800:
		await get_tree().process_frame
		var cs := get_tree().current_scene
		if cs and cs.name == scene_name:
			var p := get_tree().get_first_node_in_group(&"local_player") as Player
			if p and p.is_inside_tree():
				return p
	return null


func _secs(s: float) -> void:
	await get_tree().create_timer(s).timeout
