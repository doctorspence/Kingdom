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
	Net.world_scene = Net.ZONES["witch_hunter"]
	Net.arrival = "from_sallow_mire"
	Net.host_game()
	var p: Player = null
	while p == null:
		await get_tree().process_frame
		if get_tree().current_scene and get_tree().current_scene.name == "BlackthornVale":
			p = get_tree().get_first_node_in_group(&"local_player") as Player
	await _secs(4.0)
	var z := p.zone()
	var cam := Camera3D.new()
	cam.fov = 60
	get_tree().current_scene.add_child(cam)
	for v: Array in VIEWS:
		var from := _at(z, v[1], v[2], v[3])
		EnemySleep.wake_points = [from] as Array[Vector3]
		cam.look_at_from_position(from, _at(z, v[4], v[5], v[6]))
		cam.current = true
		await _secs(2.5)
		await _shot(out.path_join(String(v[0]) + ".png"))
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
	print("town fight: %.0f FPS on average" % (frames / 5.0))
	get_tree().quit()


func _at(z: ZoneTerrain, x: float, y: float, up: float) -> Vector3:
	return Vector3(x - 180.0, z.height_at(x - 180.0, 180.0 - y) + up, 180.0 - y)


func _shot(path: String) -> void:
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(path)
	print("shot ", path.get_file(), "  fps ", Engine.get_frames_per_second())


func _secs(s: float) -> void:
	await get_tree().create_timer(s).timeout
