extends SceneTree
## A photo studio for the Great Keep: only the keep's shell, its rooms and the game's own sky, clock and haze, so a picture takes
## seconds instead of loading all of Highcrown. Not a pass/fail check. Windowed. Use tools/keep/keep.sh, which queues it.
##   -- <shots.json> <out folder> [only=name1,name2] [time=0.3] [size=1280x720] [scale=1.5] [stats] [nofigure] [floor=1..4: only that floor, faster]
## shots.json: {"shots": [["name", [camera x, y, z], [looks at x, y, z], field of view, {options}], ...]}
##   options: "time": 0.3 (0 dawn .. 0.667 dusk .. 1), "figure": [x, y, z, yaw degrees] puts a White Knight there for scale,
##   "lantern": 1 = the light the player carries, at the camera
## Highcrown's own metres: the rooms are x -11.2..11.2, z -95.7..-73.3 (north is -z); floors at y 24, 35, 46, 57; the eye is at floor + 1.75.
## Behind the player's back the game's camera is about 3.4 m from him, 2.1 m up, field of view 70.
## stats: per picture also prints triangles, draw calls and the frame time (1920x1080, no supersampling).

var _world: Node3D
var _dn: Node
var _cam: Camera3D
var _figure: Node3D


func _v(a: Array) -> Vector3:
	return Vector3(a[0], a[1], a[2])


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var a := OS.get_cmdline_user_args()
	var opt := {"only": "", "time": "0.3", "size": "1280x720", "scale": "1.5"}
	for s in a.slice(2):
		opt[s.get_slice("=", 0)] = s.get_slice("=", 1) if "=" in s else "1"
	var t0 := Time.get_ticks_msec()
	DirAccess.make_dir_recursive_absolute(a[1])
	root.content_scale_mode = Window.CONTENT_SCALE_MODE_DISABLED
	root.mode = Window.MODE_WINDOWED
	root.borderless = true
	root.size = Vector2i(int(String(opt.size).get_slice("x", 0)), int(String(opt.size).get_slice("x", 1)))
	root.scaling_3d_mode = Viewport.SCALING_3D_MODE_BILINEAR
	root.scaling_3d_scale = float(opt.scale)
	root.msaa_3d = Viewport.MSAA_2X
	_world = Node3D.new()
	_world.name = "Studio"
	var we := WorldEnvironment.new()
	we.environment = load("res://levels/common/tithelands_env.tres")
	_world.add_child(we)
	var sun := DirectionalLight3D.new()
	sun.transform = Transform3D(Basis(Vector3(0.81915206, 0, -0.57357645), Vector3(-0.43938506, 0.64278764, -0.62750685), Vector3(0.36868784, 0.76604444, 0.5265408)), Vector3.ZERO)
	sun.light_color = Color(0.76, 0.81, 0.84)
	sun.light_energy = 0.95
	sun.shadow_enabled = true
	sun.shadow_blur = 2.0
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
	sun.directional_shadow_max_distance = 130.0
	_world.add_child(sun)
	_dn = load("res://game/world/day_night.gd").new()
	_dn.environment = we
	_dn.sun = sun
	_dn.weather_minutes = Vector2(99, 99)
	_world.add_child(_dn)
	var land: Node3D = load("res://tests/keep_studio_land.gd").new()
	_world.add_child(land)
	var layout: Script = load("res://levels/highcrown/highcrown_layout.gd")
	var works: Node3D = load("res://tests/keep_studio_works.gd").new()
	works.layout = layout
	works.terrain = land
	works.name = "Works"
	_world.add_child(works)
	root.add_child(_world)
	current_scene = _world
	var dress: Node3D = load("res://tests/keep_studio_dressing.gd").new()
	dress.name = "Dressing"
	dress.layout = layout
	dress.terrain = land
	dress.works = works
	dress.only = int(opt.get("floor", 0))
	_world.add_child(dress)
	var shrine: Node3D = load("res://game/world/shrine.tscn").instantiate()   # the Keep Shrine, as the game places it
	shrine.position = Vector3(3.0, 46.0, -86.0)
	shrine.rotation.y = PI
	_world.add_child(shrine)
	_cam = Camera3D.new()
	_cam.near = 0.1
	_cam.far = 600.0
	_world.add_child(_cam)
	_cam.make_current()
	var lantern := OmniLight3D.new()
	lantern.light_color = Color(1.0, 0.72, 0.42)
	lantern.light_energy = 1.5
	lantern.omni_range = 9.0
	_cam.add_child(lantern)
	_dn.set(&"_weather_timer", 9999.0)
	print("STUDIO up in %d ms" % (Time.get_ticks_msec() - t0))
	var only := String(opt.only).split(",", false)
	for s: Array in (JSON.parse_string(FileAccess.get_file_as_string(a[0])) as Dictionary).shots:
		if not only.is_empty() and not s[0] in only:
			continue
		var o: Dictionary = s[4] if s.size() > 4 else {}
		_cam.fov = s[3]
		_cam.look_at_from_position(_v(s[1]), _v(s[2]))
		lantern.visible = o.has("lantern")
		if _figure:
			_figure.queue_free()
			_figure = null
		if o.has("figure") and not opt.has("nofigure"):
			_figure = load("res://assets/characters/white_knight/WK_white_knight.scn").instantiate()
			_world.add_child(_figure)
			_figure.position = _v(o.figure)
			_figure.rotation.y = deg_to_rad(float(o.figure[3]))
		_dn.process_mode = Node.PROCESS_MODE_INHERIT
		_dn.set_time(float(o.time) if o.has("time") else float(opt.time))
		_dn.raining = false
		_dn.rain_amount = 0.0
		for i in 3:
			await process_frame
		var cv := 0.0
		for b: Array in _dn.get_script().get(&"indoor_boxes"):
			if (b[0] as AABB).has_point(_cam.global_position):
				cv = maxf(cv, b[1])
		_dn.get_script().set(&"cave", cv)
		_dn.call(&"_apply")
		_dn.process_mode = Node.PROCESS_MODE_DISABLED
		for i in 40:   # haze and light settle, particles start
			await process_frame
		for lb: Node3D in _world.find_children("*", "Label3D", true, false):
			lb.visible = false
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_jpg("%s/%s.jpg" % [a[1], s[0]], 0.93)
		var line := "SHOT %s" % s[0]
		if opt.has("stats"):
			line += " " + await _measure()
		print(line)
		if opt.has("costs"):
			await _costs()
	print("STUDIO done in %d ms" % (Time.get_ticks_msec() - t0))
	quit()


func _measure() -> String:
	var was := [root.size, root.scaling_3d_scale]
	root.size = Vector2i(1920, 1080)
	root.scaling_3d_scale = 1.0
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	var vp := root.get_viewport_rid()
	RenderingServer.viewport_set_measure_render_time(vp, true)
	for i in 10:
		await process_frame
	var gpu := 0.0
	var cpu := 0.0
	for i in 40:
		await process_frame
		gpu += RenderingServer.viewport_get_measured_render_time_gpu(vp)
		cpu += RenderingServer.viewport_get_measured_render_time_cpu(vp)
	var out := "tris %d  draws %d  gpu %.1f ms  cpu %.1f ms" % [
		RenderingServer.viewport_get_render_info(vp, RenderingServer.VIEWPORT_RENDER_INFO_TYPE_VISIBLE, RenderingServer.VIEWPORT_RENDER_INFO_PRIMITIVES_IN_FRAME),
		RenderingServer.viewport_get_render_info(vp, RenderingServer.VIEWPORT_RENDER_INFO_TYPE_VISIBLE, RenderingServer.VIEWPORT_RENDER_INFO_DRAW_CALLS_IN_FRAME), gpu / 40.0, cpu / 40.0]
	root.size = was[0]
	root.scaling_3d_scale = was[1]
	return out


## What each part of the picture costs: the frame time without it.
func _costs() -> void:
	var env: Environment = (_world.find_children("*", "WorldEnvironment", true, false)[0] as WorldEnvironment).environment
	var omnis := _world.find_children("*", "OmniLight3D", true, false).filter(func(l: Node) -> bool: return (l as Node3D).is_visible_in_tree() and l.get_parent() != _cam)
	var spots := _world.find_children("*", "SpotLight3D", true, false).filter(func(l: Node) -> bool: return (l as Node3D).is_visible_in_tree())
	for part: Array in [["omni shadows", omnis, &"shadow_enabled"], ["%d omni lights" % omnis.size(), omnis, &"visible"], ["spot shadows", spots, &"shadow_enabled"], ["%d spot lights" % spots.size(), spots, &"visible"],
			["fog", [env], &"volumetric_fog_enabled"], ["ssao", [env], &"ssao_enabled"], ["ssil", [env], &"ssil_enabled"], ["ssr", [env], &"ssr_enabled"], ["glow", [env], &"glow_enabled"]]:
		var was := []
		for o: Object in part[1]:
			was.append(o.get(part[2]))
			o.set(part[2], false)
		print("  without %s: %s" % [part[0], await _measure()])
		for i in was.size():
			part[1][i].set(part[2], was[i])
