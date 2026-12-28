extends Node
## The Martial in the real game world, from the player's own camera and from the front.
##   ... --resolution 1280x720 --script res://tests/run.gd -- visual_martial_world [day|night ...]
## Saves user://shots/martial_world_<time>_<n>.png. Windowed, about a minute.

const VIEWS := [[-70, 110, 40, 5], [42, 100, 0, 5], [42, 100, 200, 4]]  # x, z, camera yaw, pitch


func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("user://shots"))
	var times := OS.get_cmdline_user_args().slice(1)
	if times.is_empty():
		times = PackedStringArray(["day", "night"])
	Net.save_settings_enabled = false
	Net.character = {"class": &"class_headsman", "body": 0, "color": 0, "face": ""}
	var scene: Node = load(Net.ZONES["tithelands"]).instantiate()
	get_tree().root.add_child(scene)
	for i in 240:
		await get_tree().process_frame
	var player := get_tree().get_first_node_in_group(&"player") as Player
	var terrain: ZoneTerrain = scene.get_node("Terrain")
	var dn := scene.get_node("DayNight") as DayNight
	for t: String in times:
		for n in VIEWS.size():
			var v: Array = VIEWS[n]
			player.global_position = Vector3(v[0], terrain.height_at(v[0], v[1]) + 0.2, v[1])
			player.velocity = Vector3.ZERO
			player.reset_physics_interpolation()
			dn.set_time(dn.day_share() + 0.1 if t == "night" else 0.3)
			player.camera_rig.yaw = deg_to_rad(v[2])
			player.camera_rig.pitch = deg_to_rad(v[3])
			await get_tree().create_timer(2.5).timeout
			await RenderingServer.frame_post_draw
			get_viewport().get_texture().get_image().save_png("user://shots/martial_world_%s_%d.png" % [t, n])
	get_tree().quit()
