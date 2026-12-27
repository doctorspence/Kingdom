extends Node
## Screenshots in the open world (levels/realm/realm.tscn) at hand-picked spots, loading it once.
## Not a pass/fail check. Windowed. Saves user://shots/spot_<name>.png.
##   Godot --path . --resolution 1280x720 --script res://tests/run.gd -- visual_spots x,z,yaw_deg,name ...
## Add  scene:res://levels/...tscn  to use one zone instead of the open world, or  start:sallow_mire  to begin there (quicker).
## Each spot may add  ,pitch_deg,height  (6 and 2.4 m if left out). Add  time:0.0  for another time of day (0.35 if left out; 0 is midnight),
## nofog  for a clear view of a layout.
## Yaw: 0 = north (-z), 90 = west, -90 = east, 180 = south.

func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("user://shots"))
	var path := "res://levels/realm/realm.tscn"
	var hour := 0.35
	for a in OS.get_cmdline_user_args():
		if String(a).begins_with("scene:"):
			path = String(a).substr(6)
		if String(a).begins_with("time:"):
			hour = float(String(a).substr(5))
		if String(a).begins_with("start:"):
			Net.start_zone = String(a).substr(6)
	var scene: Node = load(path).instantiate()
	get_tree().root.add_child(scene)
	await _frames(90)
	var cam := Camera3D.new()
	cam.fov = 70.0
	cam.far = 1500.0
	scene.add_child(cam)
	var dn := get_tree().get_first_node_in_group(&"day_night")
	if dn and dn.has_method(&"set_time"):
		dn.call(&"set_time", hour)
	var huds := scene.find_children("Hud", "", true, false)
	var hud := huds[0] as CanvasLayer if not huds.is_empty() else null
	if "nofog" in OS.get_cmdline_user_args():
		var env := Environment.new()
		env.background_mode = Environment.BG_COLOR
		env.background_color = Color(0.5, 0.55, 0.6)
		env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
		env.ambient_light_color = Color(0.8, 0.85, 0.9)
		env.ambient_light_energy = 0.9
		cam.environment = env
	for a in OS.get_cmdline_user_args().slice(1):
		var bits := String(a).split(",")
		if bits.size() < 4:
			continue
		var at := Vector3(float(bits[0]), 0, float(bits[1]))
		if scene.has_method(&"ensure"):  # the open world streams round the player: load what the picture shows
			for id: String in Net.REALM_ZONES:
				if (scene.call(&"_square", id) as Rect2).grow(120.0).has_point(Vector2(at.x, at.z)):
					scene.call(&"ensure", id, 60.0)
					var t := 0.0
					while not scene.call(&"is_loaded", id) and t < 60.0:
						await get_tree().create_timer(0.1).timeout
						t += 0.1
			await _frames(30)
		var terrain := ZoneTerrain.at(get_tree(), at)
		cam.global_position = Vector3(at.x, terrain.ground_y(at) + (float(bits[5]) if bits.size() > 5 else 2.4), at.z)
		cam.rotation = Vector3(deg_to_rad(float(bits[4]) if bits.size() > 4 else 6.0), deg_to_rad(float(bits[2])), 0)
		for i in 50:
			cam.make_current()
			if hud:
				hud.visible = false
			await get_tree().process_frame
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png("user://shots/spot_%s.png" % bits[3])
	get_tree().quit()


func _frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame
