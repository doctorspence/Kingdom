extends "res://tests/watcher_check.gd"
## The Watcher in the real starting zone: he arrives out of sight, comes to where he can watch you, and hunts over real ground.
##   ... --headless --script res://tests/run.gd -- watcher_zone_check [x,z of one spot, or all three]


func _run() -> void:
	seed(11)
	scene = load("res://levels/tithelands/tithelands.tscn").instantiate()
	get_tree().root.add_child(scene)
	await _frames(40)
	player = get_tree().get_first_node_in_group(&"player") as Player
	var terrain: ZoneTerrain = scene.get_node("Terrain")
	var director: SpawnDirector = scene.get_node("SpawnDirector")
	_check("beginners are left alone", director._hunted() == null)
	var key := InputEventAction.new()
	key.action = &"debug_hunter"
	key.pressed = true
	Input.parse_input_event(key)
	Input.flush_buffered_events()
	for i in 5:
		await get_tree().process_frame
	var called := get_tree().get_nodes_in_group(&"hunters")
	_check("the F8 test key sends him at any level (%d, player at %s)" % [called.size(), player.global_position], called.size() == 1)
	for n in called:
		n.queue_free()
	await _frames(3)
	player.set_level(8)
	var spots := [Vector2(0, 60), Vector2(-60, -70), Vector2(60, 20)]
	var args := OS.get_cmdline_user_args()
	if args.size() > 1:
		spots = [Vector2(float(args[1].get_slice(",", 0)), float(args[1].get_slice(",", 1)))]
	for spot: Vector2 in spots:
		player.global_position = Vector3(spot.x, terrain.height_at(spot.x, spot.y) + 0.3, spot.y)
		await _frames(20)
		_check("the director finds you at %s" % spot, director._hunted() == player)
		him = director.send_hunter(player)
		_check("he arrives %s" % ("%.0f m off, out of sight" % _gap() if him else "NOWHERE"), him != null and _gap() > 45.0 and (not him._open_view(him.global_position, player) or player.camera_rig.camera.is_position_behind(him.global_position)))
		if him == null:
			continue
		_check("only one at a time", director.send_hunter(player) == null)
		him._patience = 1000.0
		Engine.time_scale = 4.0
		Engine.max_physics_steps_per_frame = 32
		var watched := 0
		for i in 60 * 30:
			await get_tree().physics_frame
			player.health = player.max_health()
			him._watched = 0.0   # only watching, whoever else is on you
			if him.state == Enemy.State.IDLE and him._can_see_cached(player) and _gap() < 55.0:
				watched += 1
		_check("in 30 s he found a place to watch from (%.0f m, watched %d s)" % [_gap(), watched / 60], watched > 60 * 8 and _gap() < 60.0)
		him._watched = 0.0
		him._begin(player)
		var struck := {}
		for i in 60 * 30:
			await get_tree().physics_frame
			player.health = player.max_health()
			if him.state == Enemy.State.ATTACK:
				struck[him._attack.attack.display_name.split(" (")[0]] = true
		Engine.time_scale = 1.0
		_check("30 s of hunting on this ground: %d attacks used, now %.0f m off, health %.0f" % [struck.size(), _gap(), him.health], struck.size() >= 2 and _gap() < 60.0)
		him.queue_free()
		await _frames(3)
	print("watcher_zone_check: %s" % ("ALL PASSED" if failures == 0 else "%d FAILED" % failures))
	get_tree().quit(failures)
