extends Node
## Zone travel in the open world (levels/realm/realm.gd: the Tithelands, Highcrown and the Sallow
## Mire side by side, walked between without loading). Playing alone as the host:
## - the Mire run on its own (as the checks do): walking up its Postern Stair loads the open
##   world and puts you inside Highcrown's North Postern;
## - every zone loads on request (realm.gd ensure), its enemies and Highcrown's bosses there,
##   each zone's under its own Enemies;
## - the map offers shrines in every zone and fast travel between them never loads (the same
##   scene): the Crossroads, the Siege Lines and the Stairfoot shrines in turn;
## - the map: the realm view and back, and a zone you've never been to isn't on it.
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
	for z in ["tithelands", "highcrown", "sallow_mire"]:
		_ok(Net.scene_for(z) == Net.REALM_SCENE, "%s is played in the open world" % z)

	# The Mire on its own: its way up the Postern Stair loads the open world.
	Net.world_scene = Net.ZONES["sallow_mire"]
	_ok(Net.host_game() == OK, "host started (the Mire on its own)")
	var p := await _wait_player("SallowMire")
	_ok(p != null, "the Mire loaded")
	if p == null:
		return _end()
	await _secs(1.0)
	_clear_enemies()
	await _stand_in_exit("ToHighcrown")
	p = await _wait_player("Realm")
	_ok(p != null, "walking up the stair loaded the open world")
	if p == null:
		return _end()
	await _secs(2.0)
	var postern := Vector3(36, 0, -121) + Net.ZONE_ORIGINS["highcrown"]
	_ok(Vector2(p.global_position.x, p.global_position.z).distance_to(Vector2(postern.x, postern.z)) < 8.0, "inside the North Postern (%s)" % p.global_position)
	_ok(p.zone() != null and String(p.zone().zone_id) == "highcrown", "in Highcrown")

	# Every zone's enemies, each under its own zone (zones are streamed: load each, then look).
	var realm := get_tree().current_scene
	var kinds := {}
	for z in [["tithelands", 15], ["highcrown", 50], ["sallow_mire", 10]]:
		realm.call(&"ensure", z[0], 60.0)
		var t := 0.0
		while not realm.call(&"is_loaded", z[0]) and t < 60.0:
			await _secs(0.1)
			t += 0.1
		await _secs(1.0)
		var root: Node = realm.get(&"zones").get(z[0])
		var mine := get_tree().get_nodes_in_group(&"enemies").filter(func(e: Node) -> bool: return root != null and root.is_ancestor_of(e))
		_ok(mine.size() >= z[1], "%s loads, and its enemies are there (%d)" % [z[0], mine.size()])
		for e in mine:
			kinds[String(e.get(&"data").display_name)] = true
	for k in ["Sir Odo Vane, Warden of the Gate", "High Commander Aldous Grey", "Lord Censor Aubrecht", "White Knight Crossbowman",
			"Drowned", "Mire Witch", "Bog Brute", "Mire Hound", "The Bog Lantern"]:
		_ok(kinds.has(k), "%s is there" % k)
	_clear_enemies()

	# The map and fast travel between the zones' shrines: never a loading screen.
	var scene := get_tree().current_scene
	var hud := scene.find_children("Hud", "", true, false)
	var map: MapPanel = (hud[0] as Node).get(&"_map_panel") if not hud.is_empty() else null
	_ok(map != null, "the open world has a map")
	if map == null:
		return _end()
	var tabs_before := _tabs(map, p)
	_ok(not tabs_before.has("The Tithelands") and not tabs_before.has("The Sallow Mire"), "zones you've never been to aren't on the map (%s)" % [tabs_before])
	for s in [["tithelands", &"crossroads"], ["highcrown", &"hc_siege"], ["sallow_mire", &"sm_stairfoot"]]:
		p.exploration.discover_shrine("%s/%s" % [Net.world_name, s[0]], s[1])
	# Exercise the moment a deferred trip finishes, with a player downed in transit.
	var before := p.global_position
	var state_before := p.state
	var messages: Array[String] = []
	p.travel_failed.connect(func(message: String) -> void: messages.append(message), CONNECT_ONE_SHOT)
	p.state = Player.State.DOWNED
	p._travel_when_loaded(realm, "tithelands", "crossroads")
	_ok(p.global_position == before and p.state == Player.State.DOWNED and messages.size() == 1,
			"a streamed trip refuses to move a downed player and explains why")
	p.state = state_before
	for s in [["tithelands", "crossroads"], ["highcrown", "hc_siege"], ["sallow_mire", "sm_stairfoot"], ["tithelands", "crossroads"]]:
		_clear_enemies()
		await _secs(0.3)
		map.open(p, true)
		await _secs(0.2)
		map.choose(s[0], s[1])
		await _secs(0.5)
		var shrine := Shrine.by_id(get_tree(), StringName(s[1]))
		var there := shrine != null and p.global_position.distance_to(shrine.spawn_transform().origin) < 3.0
		_ok(there and get_tree().current_scene == scene and p.zone() and String(p.zone().zone_id) == s[0],
				"fast travel to %s's %s, no loading (%s)" % [s[0], s[1], p.global_position.round()])
	map.open(p, true)
	await _secs(0.2)
	var headings := map._travel_buttons.get_children().filter(func(n: Node) -> bool:
		return n is Label and (n as Label).text.ends_with("(only you):"))
	_ok(headings.size() == 2, "both other zones say shrine travel moves only you")
	map.call(&"_zoom_by", 1.0 / MapPanel.ZOOM_STEP, Vector2(300, 300))
	_ok(map.view == MapPanel.REALM_VIEW, "zooming out past the zone shows the whole realm")
	map.call(&"_zoom_by", MapPanel.ZOOM_STEP, Vector2(300, 300))
	map.call(&"_zoom_by", MapPanel.ZOOM_STEP, Vector2(300, 300))
	_ok(map.view != MapPanel.REALM_VIEW and float(map.get(&"_zoom")) > 1.1, "and zooming in opens a zone, closer")
	map.close()
	_end()


func _tabs(map: MapPanel, p: Player) -> Array:
	map.open(p, false)
	await_none()
	var out := (map.get(&"_tabs") as Node).get_children().filter(func(b: Node) -> bool: return not b.is_queued_for_deletion()).map(func(b: Node) -> String: return (b as Button).text)
	map.close()
	return out


func await_none() -> void:
	pass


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
	for i in 80:  # keep putting the player there until the zone changes
		if not is_instance_valid(p) or not is_instance_valid(ex):
			return
		p.global_position = ex.global_position + Vector3.UP * 0.6
		p.set(&"velocity", Vector3.ZERO)
		await _secs(0.1)


func _wait_player(scene_name: String) -> Player:
	for i in 3600:
		await get_tree().process_frame
		var cs := get_tree().current_scene
		if cs and cs.name == scene_name:
			var p := get_tree().get_first_node_in_group(&"local_player") as Player
			if p and p.is_inside_tree():
				return p
	return null


func _secs(s: float) -> void:
	await get_tree().create_timer(s).timeout
