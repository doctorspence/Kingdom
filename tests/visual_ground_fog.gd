extends Node
## Pictures of the rolling ground fog (game/world/ground_fog.gd), with "move" each spot twice, 1.5 s apart.
## visual_ground_fog [zone] [day|night|rain|dusk ...] [speed] [move]. Saves user://shots/gfog_<zone>_<time>_<spot>_<a|b>.png. Windowed.

const SPOTS := {  # x, z, yaw, pitch
	"tithelands": [[-70, 110, 40, 5], [42, 100, 0, 5], [148, 60, 0, 5]],
	"highcrown": [[0, 160, 0, 4], [0, 60, 0, 5]],
	"sallow_mire": [[0, 100, 0, 5], [40, 0, 90, 5]],
}


func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("user://shots"))
	var args := OS.get_cmdline_user_args().slice(1)
	var zone := "tithelands"
	var times := []
	var speed := args.has("speed")  # also time the graphics card
	if speed:
		args.remove_at(args.find("speed"))
	var move := args.has("move")
	if move:
		args.remove_at(args.find("move"))
	for a in args:
		if SPOTS.has(a):
			zone = a
		else:
			times.append(a)
	if times.is_empty():
		times = ["day", "night"]
	var scene: Node = load(Net.ZONES[zone]).instantiate()
	get_tree().root.add_child(scene)
	var dn := scene.get_node("DayNight") as DayNight
	var fog: GroundFog = null
	for i in 900:
		await get_tree().process_frame
		var found := scene.find_children("*", "GroundFog", true, false)
		if found and (found[0] as Node3D).visible:
			fog = found[0]
			break
	print("ground fog ready: %s" % [fog != null])
	var player := get_tree().get_first_node_in_group(&"player") as Player
	var terrain: ZoneTerrain = scene.get_node("Terrain")
	for t: String in times:
		var n := 0
		for s: Array in SPOTS[zone]:
			player.global_position = Vector3(s[0], terrain.height_at(s[0], s[1]) + 0.2, s[1])
			player.velocity = Vector3.ZERO
			player.reset_physics_interpolation()
			dn.set_time(dn.day_share() + 0.1 if t == "night" else (dn.day_share() * 0.93 if t == "dusk" else 0.3))
			dn.set_rain(t == "rain")
			dn.rain_amount = 1.0 if t == "rain" else 0.0
			player.camera_rig.yaw = deg_to_rad(s[2])
			player.camera_rig.pitch = deg_to_rad(s[3])
			for half: String in (["a", "b"] if move else ["a"]):
				await get_tree().create_timer(1.3 if half == "a" else 1.5).timeout
				await RenderingServer.frame_post_draw
				get_viewport().get_texture().get_image().save_png("user://shots/gfog_%s_%s_%d_%s.png" % [zone, t, n, half])
			n += 1
		if not speed:
			continue
		# What it costs the graphics card: the same view with and without it, by turns.
		var vp := get_viewport().get_viewport_rid()
		RenderingServer.viewport_set_measure_render_time(vp, true)
		var ms := [0.0, 0.0]
		for i in 160:
			fog.set_process(i % 40 < 20)
			fog.visible = i % 40 < 20
			await RenderingServer.frame_post_draw
			if i % 20 >= 8:
				ms[int(i % 40 >= 20)] += RenderingServer.viewport_get_measured_render_time_gpu(vp) / 48.0
		fog.set_process(true)
		print("%s: %d fps; graphics card %.2f ms a frame with the fog, %.2f without" % [t, Engine.get_frames_per_second(), ms[0], ms[1]])
	get_tree().quit()
