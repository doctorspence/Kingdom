extends Node
## Pictures and checks for the opening cinematic (docs/INTRO_CINEMATIC.md). Windowed (needs the GPU).
##   Godot --path . --resolution 1280x720 --script res://tests/run.gd -- visual_intro sheets [from] [to] [step]
##       plays the cinematic on a fixed clock and saves contact sheets of frames every `step` seconds
##       (default 1.0) to user://shots/intro_sheet_N.png (12 frames a sheet)
##   ... -- visual_intro spots zone x,y,z,yaw,pitch,name ...
##       free-camera pictures at hand-picked spots (zone-local metres, y = camera height, yaw 0 = north)
##   ... -- visual_intro walls
##       checks the route against the level's collision: where does the camera pass through a wall?
##   ... -- visual_intro real --intro   /   ... -- visual_intro skip --intro
##       the real game start: the cinematic plays by itself (or is skipped at 6 s) and gives the game
##       back (camera, HUD, input, time of day); prints PASS / FAIL lines, saves a few pictures
##   ... -- visual_intro frames [from] [to] [step]
##       single full-size frames user://shots/intro_<time>.png
## Enemies need a moment to settle; the first thing it does is let the world run for a few seconds.

## Where the pictures go (see INTRO_SHOTS below).
var SHOTS := "user://shots/" + (OS.get_environment("INTRO_SHOTS") + "/" if OS.has_environment("INTRO_SHOTS") else "")
const IntroScript := preload("res://game/cinematic/intro_cinematic.gd")
var _cin: Node


func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(SHOTS))
	var args := OS.get_cmdline_user_args().slice(1)
	var mode := String(args[0]) if args.size() > 0 else "sheets"
	Net.world_scene = Net.REALM_SCENE
	Net.save_settings_enabled = false
	# Own port and picture folder, so several of these can run at once: INTRO_PORT (default 31497; never
	# the checks' 31499 or the live game's 31415) and INTRO_SHOTS (a sub-folder of user://shots).
	Net.port = int(OS.get_environment("INTRO_PORT")) if OS.has_environment("INTRO_PORT") else 31497
	Net.host_game()
	var p: Player = null
	for i in 600:
		await get_tree().process_frame
		p = get_tree().get_first_node_in_group(&"local_player") as Player
		if p and p.visible and Net.get(&"_loading_layer") == null:
			break
	if mode == "hold":
		await _hold_test()
		get_tree().quit()
		return
	if mode == "real" or mode == "skip":
		await _real(mode == "skip")
		get_tree().quit()
		return
	await _secs(3.0)
	_cin = IntroScript.new()
	_cin.preview = true
	get_tree().current_scene.add_child(_cin)
	await _secs(1.0)
	await _cin.load_zones()
	await _secs(2.0)   # enemies near the route spawn and settle
	_cin.build()
	print("intro: %d shots, %.1f s" % [_cin._shots.size(), _cin.total])
	match mode:
		"sheets":
			await _sheets(args)
		"frames":
			await _frames(args)
		"spots":
			await _spots(args)
		"walls":
			_walls()
		"speeds":
			_speeds()
		"heights":
			_heights()
	get_tree().quit()


func _secs(s: float) -> void:
	await get_tree().create_timer(s).timeout


func _num(args: Array, i: int, d: float) -> float:
	return float(args[i]) if args.size() > i else d


## Play the whole thing on the real clock (so enemies move as they will), grabbing frames.
func _sheets(args: Array) -> void:
	var t0 := _num(args, 1, 0.0)
	var t1 := minf(_num(args, 2, _cin.total), _cin.total)
	var step := _num(args, 3, 1.0)
	_cin.start()
	_cin.running = false
	_cin.set_process(false)
	var thumbs: Array[Image] = []
	var sheet := 0
	var t := 0.0
	var next := t0
	# Warm-up from the very start, so enemies near the route are awake and settled when it gets there.
	while t <= t1:
		# Step the clock by hand in small frames, like a fixed-fps recording.
		_cin.seek(t)
		await get_tree().process_frame
		if t >= next - 0.0001:
			next += step
			await RenderingServer.frame_post_draw
			var img := get_viewport().get_texture().get_image()
			img.resize(480, 270, Image.INTERPOLATE_BILINEAR)
			_stamp(img, "%.1f" % t)
			thumbs.append(img)
			if thumbs.size() == 12:
				_save_sheet(thumbs, sheet)
				sheet += 1
				thumbs.clear()
		t += 1.0 / 30.0
	if not thumbs.is_empty():
		_save_sheet(thumbs, sheet)


func _stamp(img: Image, text: String) -> void:
	# A tiny readable time label burned into the corner (blocky 3x5 digits).
	var font := {"0": "111101101101111", "1": "010110010010111", "2": "111001111100111", "3": "111001111001111",
		"4": "101101111001001", "5": "111100111001111", "6": "111100111101111", "7": "111001001001001",
		"8": "111101111101111", "9": "111101111001111", ".": "000000000000010"}
	var x := 6
	for ch in text:
		var bits: String = font.get(ch, "000000000000000")
		for i in 15:
			if bits[i] == "1":
				var px := x + (i % 3) * 3
				var py := 6 + (i / 3) * 3
				for dx in 3:
					for dy in 3:
						img.set_pixel(px + dx, py + dy, Color(1, 1, 0))
		x += 11


func _save_sheet(thumbs: Array[Image], n: int) -> void:
	var sheet := Image.create(480 * 4, 270 * 3, false, Image.FORMAT_RGB8)
	for i in thumbs.size():
		sheet.blit_rect(thumbs[i], Rect2i(0, 0, 480, 270), Vector2i((i % 4) * 480, (i / 4) * 270))
	sheet.save_png(SHOTS + "intro_sheet_%d.png" % n)
	print("saved intro_sheet_%d.png" % n)


func _frames(args: Array) -> void:
	var t0 := _num(args, 1, 0.0)
	var t1 := minf(_num(args, 2, _cin.total), _cin.total)
	var step := _num(args, 3, 1.0)
	_cin.start()
	_cin.running = false
	_cin.set_process(false)
	var t := 0.0
	var next := t0
	while t <= t1:
		_cin.seek(t)
		await get_tree().process_frame
		if t >= next:
			await RenderingServer.frame_post_draw
			get_viewport().get_texture().get_image().save_png(SHOTS + "intro_%05.1f.png" % t)
			next += step
		t += 1.0 / 30.0


func _spots(args: Array) -> void:
	var zone := String(args[1])
	var origin: Vector3 = Net.ZONE_ORIGINS[zone]
	_cin.start()
	_cin.running = false
	_cin.set_process(false)
	_cin._fade.color.a = 0.0
	_cin._bar_top.visible = false
	_cin._bar_bottom.visible = false
	var cam: Camera3D = _cin._cam
	cam.fov = 75.0
	for a in args.slice(2):
		var b := String(a).split(",")
		if b.size() < 6:
			continue
		var pos := origin + Vector3(float(b[0]), float(b[1]), float(b[2]))
		EnemySleep.wake_points = [pos]
		cam.global_position = pos
		cam.global_rotation = Vector3(deg_to_rad(float(b[4])), deg_to_rad(float(b[3])), 0.0)
		await _secs(1.5)
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png(SHOTS + "spot_%s.png" % b[5])


## Camera height over the ground (outdoors) every 0.25 s, flagging anything under 2 m.
func _heights() -> void:
	var t := 0.0
	while t <= _cin.total:
		var p: Vector3 = (_cin.sample(t)[0] as Transform3D).origin
		# Down to whatever is solid under the camera (the land, or a mesh lying on it).
		var space := get_tree().root.get_world_3d().direct_space_state
		var hit := space.intersect_ray(PhysicsRayQueryParameters3D.create(p, p + Vector3.DOWN * 30.0, 1))
		if not hit.is_empty() and t > 17.0:
			var over: float = p.y - (hit.position as Vector3).y
			if over < 2.4:
				print("  low: t %.2f  world %s  %.2f m over %s" % [t, p.round(), over, (hit.collider as Node).name])
		t += 0.25
	# The ground profile behind the camera through a stretch (INTRO_PROFILE=from,to seconds).
	if OS.has_environment("INTRO_PROFILE"):
		var r := OS.get_environment("INTRO_PROFILE").split(",")
		var tt := float(r[0])
		while tt <= float(r[1]):
			var p: Vector3 = (_cin.sample(tt)[0] as Transform3D).origin
			var zt := ZoneTerrain.at(get_tree(), p)
			var line := "  t %.2f cam %s  ground under %.1f  behind:" % [tt, p.round(), zt.ground_y(p)]
			for back in [5.0, 10.0, 15.0, 20.0, 30.0]:
				var q := p + Vector3(0, 0, -back)
				line += " %.0fm %.1f" % [back, zt.ground_y(q)]
			print(line)
			tt += 0.25
	print("heights done")


## Camera speed (m/s) and height every second, so a leg that is too fast or too slow shows up.
func _speeds() -> void:
	var prev: Vector3 = (_cin.sample(0.0)[0] as Transform3D).origin
	var line := ""
	for i in range(1, int(_cin.total) + 1):
		var p: Vector3 = (_cin.sample(float(i))[0] as Transform3D).origin
		line += "%d:%.0f " % [i, p.distance_to(prev)]
		prev = p
		if i % 12 == 0:
			print(line)
			line = ""
	print(line)
	print("(seconds : metres per second)")
	# The shot windows, for the narration tool (tools/narrate_intro.py): name=seconds,...
	var parts: Array[String] = []
	for sh: Dictionary in _cin._shots:
		parts.append("%s=%.2f" % [sh.name, float(sh.pre) + float(sh.dur)])
	print("windows: " + ",".join(parts))


## Where does the camera path go through geometry? Rays between samples, and short rays round it.
func _walls() -> void:
	var space := get_tree().root.get_world_3d().direct_space_state
	var prev: Vector3 = (_cin.sample(0.0)[0] as Transform3D).origin
	var bad := 0
	var t := 0.0
	var last_report := -10.0
	while t <= _cin.total:
		var xf: Transform3D = _cin.sample(t)[0]
		var pos := xf.origin
		var hit := false
		var q := PhysicsRayQueryParameters3D.create(prev, pos, 1)
		if not space.intersect_ray(q).is_empty() and prev.distance_to(pos) > 0.001:
			hit = true
		for d in [Vector3.LEFT, Vector3.RIGHT, Vector3.FORWARD, Vector3.BACK, Vector3.UP]:
			var rq := PhysicsRayQueryParameters3D.create(pos, pos + (d as Vector3) * 0.35, 1)
			if not space.intersect_ray(rq).is_empty():
				hit = true
		if hit and t - last_report > 0.4:
			print("  too close to a wall at %.2f s  %s" % [t, pos.round()])
			last_report = t
			bad += 1
		prev = pos
		t += 0.05
	print("walls: %d trouble spots" % bad)


## The real thing: GameSession starts the cinematic by itself (give `-- --intro` after the mode).
func _real(skip: bool) -> void:
	var cin: Node = null
	for i in 600:
		await get_tree().process_frame
		cin = get_tree().root.find_child("IntroCinematic", true, false)
		if cin:
			break
	_check(cin != null, "the cinematic starts by itself with the game")
	if cin == null:
		return
	var waited := 0.0
	while not cin.running and waited < 60.0 and is_instance_valid(cin):
		await _secs(0.25)
		waited += 0.25
	_check(cin.running, "it is running (%.0f s of waiting for the world)" % waited)
	var dn := get_tree().get_first_node_in_group(&"day_night") as DayNight
	var time_before: float = float(cin.get(&"_saved_time"))
	var p := get_tree().get_first_node_in_group(&"local_player") as Player
	_check(Net.in_menu, "the game's input is held")
	_check(not p.camera_rig.camera.current, "the cinematic camera is the current one")
	var shots_dir := SHOTS + ""
	if skip:
		await _secs(6.0)
		var ev := InputEventKey.new()
		ev.keycode = KEY_SPACE
		ev.pressed = true
		Input.parse_input_event(ev)
		await _secs(0.3)
		get_viewport().get_texture().get_image().save_png(shots_dir + "intro_real_skip.png")
	else:
		var n := 0
		while is_instance_valid(cin) and n < 40:
			await _secs(8.0)
			n += 1
			if is_instance_valid(cin):
				get_viewport().get_texture().get_image().save_png(shots_dir + "intro_real_%02d.png" % n)
	var left := 0.0
	while is_instance_valid(cin) and left < 12.0:
		await _secs(0.25)
		left += 0.25
	_check(not is_instance_valid(cin), "it ends and removes itself")
	await _secs(0.5)
	_check(p.camera_rig.camera.current, "the player's own camera is the current one again")
	_check(not Net.in_menu, "the game's input is back")
	var hud_ok := true
	for h in get_tree().root.find_children("*", "CanvasLayer", true, false):
		if h is Hud and not (h as CanvasLayer).visible:
			hud_ok = false
	_check(hud_ok, "the HUD is back")
	_check(absf(dn.time - time_before) < 0.01, "the time of day is the world's again (%.3f vs %.3f)" % [dn.time, time_before])
	get_viewport().get_texture().get_image().save_png(shots_dir + "intro_real_end.png")
	_check(EnemySleep.wake_points.is_empty(), "no leftover wake points")


## The camera must not move until the Hollow Templar is in clear view.
##   ... -- visual_intro hold --intro
func _hold_test() -> void:
	var cin: Node = null
	for i in 900:
		await get_tree().process_frame
		cin = get_tree().root.find_child("IntroCinematic", true, false)
		if cin and cin.running:
			break
	_check(cin != null and cin.running, "the cinematic is running")
	if cin == null:
		return
	var t0 := Time.get_ticks_msec()
	var moved_early := false
	var start_pos: Vector3 = cin._cam.global_position
	while cin._holding and (Time.get_ticks_msec() - t0) < 40000:
		await get_tree().process_frame
		if cin._cam.global_position.distance_to(start_pos) > 0.15:
			moved_early = true
	print("held for %.1f s; subject: [%s]; route %.1f s" % [(Time.get_ticks_msec() - t0) / 1000.0, cin._subject_state(), cin.total])
	for sh: Dictionary in cin._shots:
		print("shot %s starts %.2f lasts %.2f (pre %.2f)" % [sh.name, sh.t0, sh.dur, sh.pre])
	_check(absf(cin.total - 48.1) < 1.5, "the route is the expected length, ending on the player's camera (%.1f s, expected 48.1)" % cin.total)
	_check(not cin._holding, "the hold ended")
	_check(not moved_early, "the camera did not move while holding")
	_check(cin._subject_state() == "", "the Hollow Templar is in clear view when it starts")
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(SHOTS + "intro_hold_start.png")
	await _secs(3.0)
	get_viewport().get_texture().get_image().save_png(SHOTS + "intro_hold_3s.png")
	_check(cin.time > 1.0, "it is playing (time %.1f)" % cin.time)
	_check(DayNight.raining, "it is raining")
	_check(cin._voice != null and cin._voice.playing, "the voice-over is playing")


func _check(ok: bool, what: String) -> void:
	print("%s  %s" % ["PASS" if ok else "FAIL", what])
