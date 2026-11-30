extends Node
## Highcrown's skyline seen from the Tithelands, by day and night (not pass/fail).
## Saves user://shots/<prefix>_*.png and prints FPS. Pass a file prefix after the check name.

func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("user://shots"))
	var prefix := "hcsky"
	var args := OS.get_cmdline_user_args()
	if args.size() > 1:
		prefix = String(args[1])
	var scene: Node = load("res://levels/tithelands/tithelands.tscn").instantiate()
	get_tree().root.add_child(scene)
	await _frames(60)
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	Engine.max_fps = 0
	var player := get_tree().get_first_node_in_group(&"player") as Player
	var dn := scene.get_node("DayNight") as DayNight
	var terrain: ZoneTerrain = scene.get_node("Terrain")
	var ds := dn.day_share()
	var shots := [
		["outpost_day", 0.3, 0, -140, 0, 12],
		["outpost_night", ds + 0.1, 0, -140, 0, 12],
		["far_day", 0.3, 0, 120, 0, 6],
		["far_night", ds + 0.1, 0, 120, 0, 6],
		["high_day", 0.3, 0, -100, 0, 30],
		["high_night", ds + 0.1, 0, -100, 0, 30],
		
	]
	for shot in shots:
		var x: float = shot[2]
		var z: float = shot[3]
		player.global_position = Vector3(x, terrain.height_at(x, z) + 0.2, z)
		player.velocity = Vector3.ZERO
		player.reset_physics_interpolation()
		dn.set_time(shot[1])
		player.camera_rig.yaw = deg_to_rad(shot[4])
		player.camera_rig.pitch = deg_to_rad(shot[5])
		await get_tree().create_timer(2.0).timeout
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png("user://shots/%s_%s.png" % [prefix, shot[0]])
		var t0 := Time.get_ticks_usec()
		await _frames(90)
		var fps := 90.0 / ((Time.get_ticks_usec() - t0) / 1e6)
		print("FPS %s: %.1f (%d draws, %dk prims)" % [shot[0], fps, Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME), Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME) / 1000])
	get_tree().quit()


func _frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame
