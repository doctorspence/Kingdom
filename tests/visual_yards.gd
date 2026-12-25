extends Node
## Pictures of Highcrown's open yards (the Outer Bailey, the Gate Yard and the inner ward), for the yard-life
## plan (docs/highcrown/yards/). Not a pass/fail check. Windowed (needs the GPU), no enemies, daytime.
##   Godot --path . --resolution 1280x720 --script res://tests/run.gd -- visual_yards [only=name1,name2] [preview]
## Saves user://shots/yards_<name>.png. Spots: [name, x, z, target x, target z] in Highcrown metres, eye height;
## "top" spots look straight down with the fog off: [name, x, z, metres shown top to bottom, "top"].

const SPOTS := [
	["bailey_from_ramp", 0.0, 40.0, 0.0, -5.0],
	["bailey_west", -45.0, 34.0, -126.0, 34.0],
	["bailey_sw", -40.0, 60.0, -120.0, 74.0],
	["bailey_east", 45.0, 34.0, 130.0, 30.0],
	["bailey_se", 30.0, 60.0, 110.0, 72.0],
	["bailey_ne", 40.0, 12.0, 120.0, 0.0],
	["gate_yard", 0.0, 80.0, 0.0, 54.0],
	["ward_from_gate", 0.0, -14.0, -60.0, -40.0],
	["ward_west", -46.0, -66.0, -100.0, -60.0],
	["ward_graves", -76.0, -14.0, -92.0, -36.0],
	["ward_east", 18.0, -14.0, 60.0, -40.0],
	["ward_ne", 30.0, -66.0, 90.0, -94.0],
	["ward_far_east", 80.0, -12.0, 88.0, -90.0],
	# The plan's quarters. Run with "preview" for before (_a) and after (_b) pictures of these.
	["q_drill", -25.0, 20.0, -8.0, 3.0],
	["q_archery", 20.5, 12.0, 29.0, -1.0],
	["q_justice", 38.5, 15.0, 49.0, 8.5],
	["q_food", -73.0, 34.0, -92.0, 12.0],
	["q_works", -46.0, 54.5, -33.0, 60.5],
	["q_tents", -100.0, 62.5, -78.0, 72.0],
	["q_smiths", 50.0, 61.0, 57.0, 69.5],
	["q_horses", 58.0, 36.0, 82.0, 26.0],
	["q_beasts", 97.0, 60.0, 84.0, 74.0],
	["q_breach", 112.0, 11.0, 129.0, 5.5],
	["q_ramp", 0.0, -9.0, 0.0, -30.0],
	["q_kitchen", 17.0, -28.0, 28.0, -42.0],
	["q_wellcourt", 41.0, -59.0, 58.0, -74.0],
	["q_orchard", 62.5, -75.5, 82.0, -90.0],
	["q_graves", -73.0, -15.0, -90.0, -38.0],
	["q_infirmary", -64.0, -74.0, -90.0, -68.0],
	["y_pells", -20.5, 14.0, -12.0, 9.5],
	["y_tilt", -33.0, 24.0, -39.5, 17.0],
	["y_muster", 7.5, 6.5, 15.5, -1.5],
	["y_targets", 27.5, 11.0, 27.0, 2.0],
	["y_bowstand", 24.0, 27.5, 26.5, 32.5],
	["y_ovens", -92.0, 17.5, -99.5, 9.0],
	["y_brew", -80.0, 17.0, -88.0, 9.0],
	["y_well", -88.5, 28.0, -83.0, 21.0],
	["y_garden", -65.0, 32.0, -65.0, 14.0],
	["y_wash", -111.0, 62.0, -118.0, 69.0],
	["y_latrine", -106.0, 72.0, -114.0, 80.0],
	["y_arms", -98.0, 41.0, -103.0, 34.0],
	["y_camp", -79.0, 66.5, -80.0, 76.0],
	["y_carpenter", -57.5, 59.5, -67.0, 50.0],
	["y_saw", -57.0, 68.0, -50.0, 60.0],
	["y_engine", -24.5, 67.5, -36.0, 58.0],
	["y_hoist", -46.5, 69.5, -34.0, 76.5],
	["y_wagons", -44.0, 34.0, -51.0, 22.0],
	["over_bailey_w", -22.0, 74.0, -80.0, 30.0, 58.0],
	["over_bailey_e", 22.0, 74.0, 80.0, 30.0, 58.0],
	["over_ward_w", -20.0, -8.0, -64.0, -56.0, 78.0],
	["over_ward_e", 22.0, -10.0, 58.0, -60.0, 82.0],
	["top_bailey_w", -68.0, 39.0, 98.0, "top"],
	["top_bailey_e", 68.0, 39.0, 98.0, "top"],
	["top_ward_w", -52.0, -54.0, 104.0, "top"],
	["top_ward_e", 52.0, -54.0, 104.0, "top"],
]


func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("user://shots"))
	var only := PackedStringArray()
	for a in OS.get_cmdline_user_args():
		if String(a).begins_with("only="):
			only = String(a).substr(5).split(",")
	Net.world_scene = Net.ZONES["highcrown"]
	var scene: Node = load(Net.ZONES["highcrown"]).instantiate()
	get_tree().root.add_child(scene)
	await _frames(60)
	for n in scene.find_children("*", "", true, false):
		if n is SpawnDirector:
			n.free()
	for e in get_tree().get_nodes_in_group(&"enemies"):
		(e as Node).queue_free()
	var player := get_tree().get_first_node_in_group(&"player") as Player
	var huds := scene.find_children("Hud", "", true, false)
	var cam := Camera3D.new()
	cam.fov = 70.0
	cam.far = 1500.0
	get_tree().root.add_child(cam)
	var env: Environment = (scene.find_children("*", "WorldEnvironment", true, false)[0] as WorldEnvironment).environment
	var preview := "preview" in OS.get_cmdline_user_args()
	var shots: Array = []
	for pass_ in (2 if preview else 1):
		for s: Array in SPOTS:
			if not preview or String(s[0]).begins_with("q_") or String(s[0]).begins_with("over_"):
				shots.append([s, ("_a" if pass_ == 0 else "_b") if preview else ""])
	var fog := [env.fog_enabled, env.volumetric_fog_enabled]
	var built := false
	for shot: Array in shots:
		var s: Array = shot[0]
		if shot[1] == "_b" and not built:
			built = true
			var pv: Node3D = load("res://tests/yards_preview.gd").new()
			pv.terrain = ZoneTerrain.at(get_tree(), Vector3(0, 60, 0))
			scene.add_child(pv)
			var t0 := Time.get_ticks_msec()
			pv.build()
			print("YARDS preview built in %d ms" % (Time.get_ticks_msec() - t0))
			await _frames(20)
			pv.size_trees()
		if not only.is_empty() and not only.has(s[0]):
			continue
		var top: bool = s[4] is String
		var at := Vector3(s[1], 60.0, s[2])
		var ground := ZoneTerrain.at(get_tree(), at).ground_y(at)
		var high := s.size() > 5   # from high up, fog off
		cam.projection = Camera3D.PROJECTION_PERSPECTIVE
		env.fog_enabled = fog[0] and not high
		env.volumetric_fog_enabled = fog[1] and not high
		if high:
			cam.position = Vector3(s[1], s[5], s[2])
			cam.look_at(Vector3(s[3], ground, s[4]))
		elif top:
			env.fog_enabled = false
			env.volumetric_fog_enabled = false
			cam.projection = Camera3D.PROJECTION_ORTHOGONAL
			cam.size = s[3]
			cam.position = Vector3(s[1], 180.0, s[2])
			cam.rotation = Vector3(-PI * 0.5, 0, 0)
		else:
			cam.position = Vector3(s[1], ground + 1.75, s[2])
			cam.rotation = Vector3(0.03, atan2(-(s[3] - s[1]), -(float(s[4]) - s[2])), 0)
		var dn := get_tree().get_first_node_in_group(&"day_night")
		if dn and dn.has_method(&"set_time"):
			dn.call(&"set_time", 0.3)
		for i in 25:
			cam.make_current()
			for h in huds:
				(h as CanvasLayer).visible = false
			player.visible = false
			player.global_position = Vector3(s[1], ground + 0.3, s[2])
			player.velocity = Vector3.ZERO
			await get_tree().process_frame
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png("user://shots/yards_%s%s.png" % [s[0], shot[1]])
		print("YARDS %s%s fps %.0f draws %d" % [s[0], shot[1], Engine.get_frames_per_second(), Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)])
	get_tree().quit()


func _frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame
