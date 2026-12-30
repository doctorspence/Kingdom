extends SceneTree
## Screenshots of a thunderstorm over the Tithelands (game/world/storm.gd). Windowed, not a check.
##   Godot_console.exe --path . --resolution 1600x900 --script res://tests/visual_storm.gd -- <out dir>

func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var args := OS.get_cmdline_user_args()
	var out_dir := args[0] if args.size() > 0 else "user://shots"
	DirAccess.make_dir_recursive_absolute(out_dir)
	var scene: Node3D = load("res://levels/tithelands/tithelands.tscn").instantiate()
	for n in ["GameSession", "Hud", "Players", "PlayerSpawner", "Vignette"]:
		var c := scene.get_node_or_null(n)
		if c:
			scene.remove_child(c)
			c.free()
	root.add_child(scene)
	var dn: DayNight = scene.get_node("DayNight")
	var zt := ZoneTerrain.at(self, Vector3(0, 0, -140))
	var pos := Vector3(6, 0, -120)
	pos.y = (zt.ground_y(pos) if zt else 0.0) + 2.2
	var cam := Camera3D.new()
	cam.far = 600.0
	root.add_child(cam)
	cam.global_position = pos
	cam.look_at(pos + Vector3(-0.15, 0.32, -1.0))
	cam.current = true
	# Extra arguments: names of nodes to hide (to see what draws what).
	for hide_name: String in args.slice(1):
		for n in scene.find_children(hide_name, "", true, false):
			if n is Node3D:
				(n as Node3D).visible = false
				print("hid ", n.get_path())
	dn.raining = true
	dn.rain_amount = 1.0
	dn.wet_ground = 1.0
	dn.storm.strike_gap = Vector2(9999, 9999)
	dn.storm._wait = 9999.0
	for shot: Array in ([["day", 0.3]] if args.size() > 1 else [["day", 0.3], ["night", 0.8]]):
		dn.set_time(shot[1])
		for i in 90:
			await process_frame
		await _save(out_dir, "%s_rain" % shot[0])
		dn.storm.strike(true, Vector3(-0.3, 0, -1), 330.0)
		await process_frame
		await process_frame
		await _save(out_dir, "%s_bolt" % shot[0])
		for i in 150:
			await process_frame
		dn.storm.strike(false, Vector3(0.4, 0, -1), 900.0)
		await process_frame
		await process_frame
		await _save(out_dir, "%s_sheet" % shot[0])
		for i in 60:
			await process_frame
	print("FPS %d" % Engine.get_frames_per_second())
	quit()


func _save(out_dir: String, name: String) -> void:
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("%s/storm_%s.png" % [out_dir, name])
