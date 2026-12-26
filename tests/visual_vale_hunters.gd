extends Node
## Pictures of the witch hunters at their posts in Blackthorn Vale, plus the frame rate with a
## player among them.
##   Godot_console --path . --script res://tests/run.gd -- visual_vale_hunters <folder>

## [name, camera map x, y, metres up, looking at map x, y, metres up]
const VIEWS := [
	["marshwatch", 45.0, 91.0, 2.6, 33.0, 104.0, 2.0],
	["marsh_gallery", 38.0, 118.0, 3.0, 30.5, 110.0, 4.0],
	["gate", 174.0, 24.0, 2.4, 180.0, 8.0, 2.5],
	["gate_wall", 170.0, 17.0, 3.0, 168.5, 4.5, 7.0],
	["lore_board", 98.0, 173.8, 1.9, 100.8, 171.0, 1.2],
	["lore_cages", 105.6, 183.6, 2.0, 102.8, 188.6, 1.0],
	["lore_graves", 179.6, 227.2, 2.3, 176.4, 231.2, 0.1],
	["lore_hermit", 195.6, 105.4, 3.2, 193.2, 109.0, 2.4],
	["lore_ledger", 317.4, 323.0, 2.1, 320.6, 326.0, 0.8],
	["lore_steps", 300.4, 102.6, 2.5, 303.2, 105.6, 0.0],
	["last_brother", 292.6, 91.6, 1.7, 289.2, 95.6, 1.4],
	["ridge_camp_night", 50.0, 273.6, 2.4, 45.5, 277.4, 0.4],
	["witchfinder", 212.0, 273.0, 2.4, 224.5, 273.0, 1.9],
	["undercroft", 226.3, 270.4, 2.6, 229.6, 273.2, 0.6],
	["abbey_mist_north", 212.0, 281.5, 2.2, 214.0, 278.2, 1.9],
	["abbey_mist_aisle", 204.5, 260.0, 2.2, 203.2, 264.0, 1.9],
	["abbey_mist_transept", 221.0, 258.8, 2.2, 223.5, 262.6, 2.0],
	["abbey_mist", 180.0, 272.0, 2.2, 188.0, 273.0, 2.4],
	["mother", 303.5, 254.5, 1.9, 307.5, 261.5, 1.7],
	["keep_readers", 317.5, 313.5, 2.4, 309.0, 320.0, 1.0],
	["keep_guard", 291.0, 303.0, 2.4, 300.0, 313.0, 1.3],
	["graves", 178.0, 231.5, 2.4, 169.0, 227.0, 1.0],
	["camp", 52.0, 273.5, 2.0, 45.0, 277.0, 1.0],
	["camp_platform", 42.0, 258.0, 2.4, 34.5, 271.0, 6.0],
	["camp_east", 60.5, 280.5, 2.0, 66.5, 274.5, 1.0],
	["ridge", 86.0, 306.0, 2.6, 85.0, 320.0, 1.4],
	["monastery", 308.0, 111.0, 2.4, 300.5, 104.0, 1.0],
	["abbey_gate", 220.0, 238.0, 2.4, 225.5, 250.0, 1.8],
	["abbey_yard", 212.5, 261.0, 2.2, 205.0, 255.5, 1.2],
	["mire_fire", 24.0, 205.0, 2.2, 12.5, 198.0, 1.4],
	["mire_pool", 50.0, 192.0, 2.2, 42.0, 182.0, 1.2],
	["wood_circle", 316.0, 214.0, 2.4, 327.5, 208.0, 1.4],
	["wood_clearing", 301.0, 238.0, 2.4, 293.0, 246.0, 1.4],
	["wood_pack", 300.0, 231.0, 2.2, 308.0, 223.0, 0.9],
	["hollow_pack", 199.0, 116.5, 2.4, 205.0, 109.0, 0.8],
	["marsh_hounds", 59.0, 99.0, 2.2, 50.5, 104.5, 1.1],
	["town_keepers", 84.5, 181.0, 2.2, 92.0, 187.0, 1.3],
	["town_bell", 111.0, 176.0, 2.0, 119.0, 184.0, 1.4],
	["town_gate", 113.5, 134.5, 2.0, 110.5, 144.0, 1.6],
	["town_pyre", 103.0, 179.5, 2.2, 94.0, 187.5, 1.4],
	["town_hall", 111.0, 176.5, 2.2, 116.0, 188.0, 2.4],
	["town_stair", 131.0, 156.5, 2.2, 136.0, 165.0, 4.2],
]


func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	var args := OS.get_cmdline_user_args()
	var out: String = args[1] if args.size() > 1 else "user://vale_hunters"
	DirAccess.make_dir_recursive_absolute(out)
	get_window().size = Vector2i(1600, 900)
	Net.world_scene = Net.REALM_SCENE
	Net.start_zone = "witch_hunter"
	Net.arrival = "from_sallow_mire"
	Net.host_game()
	var p: Player = null
	while p == null:
		await get_tree().process_frame
		if get_tree().current_scene and get_tree().current_scene.name == "Realm" and get_tree().current_scene.call(&"is_loaded", "witch_hunter"):
			p = get_tree().get_first_node_in_group(&"local_player") as Player
	await _secs(4.0)
	var z := p.zone()
	var vale: Node3D = get_tree().current_scene.get(&"zones")["witch_hunter"]
	var cam := Camera3D.new()
	cam.fov = 60
	get_tree().current_scene.add_child(cam)
	if "open" in args:  # the undercroft after the Witchfinder's death
		WorldState.set_flag(&"vale_witchfinder_killed", true)
		await _secs(2.0)
	for look: String in ["sunrise", "sunset"]:
		if look in args:
			vale.get_node(^"Weather").set_time(look)
	for v: Array in VIEWS:  # after the folder: "fight" for only the frame rate in town, or view names
		if args.size() > 2 and not v[0] in args:
			continue
		var from := _at(z, v[1], v[2], v[3])
		EnemySleep.wake_points = [from] as Array[Vector3]
		cam.look_at_from_position(from, _at(z, v[4], v[5], v[6]))
		cam.current = true
		if v[0] == "lore_ledger" and "read" in args:
			var note: Node3D = vale.get_node(^"Lore").notes["Ledger"]
			p.global_position = note.global_position + Vector3(-1.2, -0.8, 1.2)
			note.interact(p)
		await _secs(2.5)
		await _shot(out.path_join(String(v[0]) + ".png"))
	if "old" in args:  # without the keepers and the bell-ringer, to compare
		for n: String in ["TownKeepers", "TownBell"]:
			for e: Node in vale.get_node("EnemyPosts/" + n).spawned:
				e.queue_free()
	cam.queue_free()
	EnemySleep.wake_points = []
	# The player's own view in the middle of the town, everyone after them.
	p.camera_rig.get_viewport()
	for c in p.find_children("*", "Camera3D", true, false):
		(c as Camera3D).current = true
	p.global_position = _at(z, 107.0, 173.0, 0.1)
	var frames := 0
	var t := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t < 8000:
		p.health = p.max_health()
		await get_tree().process_frame
		if Time.get_ticks_msec() - t > 3000:
			frames += 1
		if frames == 60:
			await _shot(out.path_join("town_fight.png"))
	print("enemies awake ", get_tree().get_nodes_in_group(&"enemies").filter(func(e) -> bool: return e.process_mode != Node.PROCESS_MODE_DISABLED).size())
	print("town fight: %.0f FPS on average" % (frames / 5.0))
	get_tree().quit()


func _at(z: ZoneTerrain, x: float, y: float, up: float) -> Vector3:
	return z.global_position + Vector3(x - 180.0, z.height_at(x - 180.0, 180.0 - y) + up, 180.0 - y)


func _shot(path: String) -> void:
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(path)
	print("shot ", path.get_file(), "  fps ", Engine.get_frames_per_second())


func _secs(s: float) -> void:
	await get_tree().create_timer(s).timeout
