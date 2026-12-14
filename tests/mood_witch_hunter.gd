extends SceneTree
## Screenshots of the witch-hunter zone as the player sees it, with frame rate and counts.
## Run (opens a window):  godot --path . -s tests/mood_witch_hunter.gd -- <output folder>
## Add "name x y look_x look_y height" (quoted, map metres) for one-off views instead.

# name, map spot (x, y), look toward (x, y), camera height above ground
const SHOTS := [
	["gate", [180, 14], [200, 220], 3.2],
	["main_road", [150, 168], [215, 270], 3.0],
	["abbey_approach", [189, 202], [222, 268], 2.8],
	["cemetery", [188, 222], [165, 220], 7.0],
	["blackwood", [286, 275], [301, 244], 3.0],
	["mire", [66, 168], [10, 196], 4.0],
	["hollow", [116, 44], [185, 110], 5.0],
	["ridge", [112, 305], [80, 326], 4.0],
	["ridge_camp", [74, 266], [50, 284], 5.0],
	["abbey_grounds", [212, 243], [224, 275], 4.5],
	["settlement", [128, 152], [100, 180], 6.0],
	["marshwatch", [58, 92], [32, 102], 4.5],
	["keep", [286, 298], [312, 322], 5.0],
	["monastery", [268, 108], [296, 94], 6.0],
]


func _init() -> void:
	_run.call_deferred()


func _run() -> void:
	var out := OS.get_cmdline_user_args()[0]
	var start := Time.get_ticks_msec()
	var scene: Node3D = load("res://levels/witch_hunter/witch_hunter_walk.tscn").instantiate()
	root.add_child(scene)
	current_scene = scene
	print("MOOD load %.1f s  %s" % [(Time.get_ticks_msec() - start) / 1000.0, scene.get_node("WitchHunter/Nature").get("counts")])
	for i in 60:
		await physics_frame
	var camera := Camera3D.new()
	camera.far = 1500.0
	camera.fov = 68.0
	scene.add_child(camera)
	var terrain: Node3D = scene.get_node("WitchHunter/Terrain")
	var zone: Node3D = scene.get_node("Zone")
	scene.get_node("Hud").visible = false
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	var shots := SHOTS.duplicate()
	if OS.get_cmdline_user_args().size() > 1:
		shots.clear()
		for arg in OS.get_cmdline_user_args().slice(1):
			var w := arg.split(" ")
			shots.append([w[0], [w[1].to_float(), w[2].to_float()], [w[3].to_float(), w[4].to_float()], w[5].to_float()])
	for shot in shots:
		var from := Vector3(shot[1][0] - 180.0, 0, 180.0 - shot[1][1])
		from.y = maxf(zone.height_at(from.x, from.z), 1.25) + shot[3]
		var to := Vector3(shot[2][0] - 180.0, 0, 180.0 - shot[2][1])
		to.y = zone.height_at(to.x, to.z) + 2.0
		camera.look_at_from_position(from, to)
		camera.make_current()
		terrain.set_camera(camera)
		for i in 90:
			await process_frame
		var time := Time.get_ticks_usec()
		for i in 60:
			await process_frame
		var fps := 60.0 / ((Time.get_ticks_usec() - time) / 1000000.0)
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png(out.path_join("mood_%s.png" % shot[0]))
		print("MOOD %-16s %.0f fps  %d draws" % [shot[0], fps, Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)])
	scene.queue_free()
	await process_frame
	quit()
