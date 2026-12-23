extends Node
## Pictures of Highcrown's open yards (the Outer Bailey, the Gate Yard and the inner ward), for the yard-life
## plan (docs/highcrown/yards/). Not a pass/fail check. Windowed (needs the GPU), no enemies, daytime.
##   Godot --path . --resolution 1280x720 --script res://tests/run.gd -- visual_yards [only=name1,name2]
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
	for s: Array in SPOTS:
		if not only.is_empty() and not only.has(s[0]):
			continue
		var top: bool = s[4] is String
		var at := Vector3(s[1], 60.0, s[2])
		var ground := ZoneTerrain.at(get_tree(), at).ground_y(at)
		if top:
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
		get_viewport().get_texture().get_image().save_png("user://shots/yards_%s.png" % s[0])
		print("YARDS %s fps %.0f draws %d" % [s[0], Engine.get_frames_per_second(), Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)])
	get_tree().quit()


func _frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame
