extends Node
## Footage for social media (CONTENT_PLAN.md). Not a check. Run it through tools/content/capture_clip.ps1,
## which records the window with Godot's movie writer and cuts the result with ffmpeg.
##   ... --script res://tests/run.gd -- content_capture intro
##       the opening cinematic, voice-over included, exactly as a new character sees it
##   ... --script res://tests/run.gd -- content_capture pass <seconds> x,z,height,yaw,pitch x,z,height,yaw,pitch ...
##       a smooth camera flight through the open world (levels/realm) along the keys, <seconds> in all.
##       x,z in world metres, height above the ground, yaw 0 = north / 90 = west, pitch in degrees (negative looks down)
##   add  time=0.8  for the time of day (0 = midnight, 0.5 = noon) in pass mode
## Prints "CAPTURE_START <frame>" and "CAPTURE_END <frame>" so the recorder can trim the loading away.
## Saves nothing and never touches the owner's characters or settings.

const IntroScript := preload("res://game/cinematic/intro_cinematic.gd")


func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	var args := OS.get_cmdline_user_args().slice(1)
	var mode := String(args[0]) if args.size() > 0 else "intro"
	Net.world_scene = Net.REALM_SCENE
	Net.save_settings_enabled = false
	Net.port = 31496  # not the checks' ports, never the live game's
	Net.host_game()
	var p: Player = null
	for i in 3000:
		await get_tree().process_frame
		p = get_tree().get_first_node_in_group(&"local_player") as Player
		if p and p.visible and Net.get(&"_loading_layer") == null:
			break
	if p == null:
		push_error("content_capture: the world never loaded")
		get_tree().quit(1)
		return
	await _secs(3.0)  # enemies settle into their idle life
	match mode:
		"intro":
			await _intro()
		"pass":
			await _pass(args.slice(1))
		_:
			push_error("content_capture: unknown mode %s" % mode)
	get_tree().quit()


func _secs(s: float) -> void:
	await get_tree().create_timer(s).timeout


func _mark(what: String) -> void:
	print("CAPTURE_%s %d" % [what, Engine.get_frames_drawn()])


func _intro() -> void:
	var cin: Node = IntroScript.new()
	cin.preview = true
	get_tree().current_scene.add_child(cin)
	await _secs(1.0)
	if cin.has_method(&"load_zones"):  # Highcrown streams in only near a player: load every zone the route crosses
		await cin.load_zones()
		await _secs(2.0)  # enemies near the route spawn and settle
	cin.build()
	cin.start()
	_mark("START")
	# The game's own subtitles are hidden: the recorder draws them again, sized for each video shape
	# (a long line would be cut off in a vertical crop). Each change is printed as
	# "CAPTURE_SUB <frame> <text>" (empty text = the line ends).
	var shown := ""
	while is_instance_valid(cin) and cin.running:
		var hint := cin.get(&"_hint") as Label
		if hint:
			hint.visible = false  # no "Space skip" in a video
		var sub := cin.get(&"_subtitle") as Label
		if sub:
			sub.visible = false
			if sub.text != shown:
				shown = sub.text
				print("CAPTURE_SUB %d %s" % [Engine.get_frames_drawn(), shown])
		await get_tree().process_frame
	if shown != "":
		print("CAPTURE_SUB %d " % Engine.get_frames_drawn())
	_mark("END")


func _pass(args: Array) -> void:
	var total := float(args[0]) if args.size() > 0 else 10.0
	var keys: Array[Transform3D] = []
	for a in args.slice(1):
		var s := String(a)
		if s.begins_with("time="):
			var dn := get_tree().get_first_node_in_group(&"day_night")
			if dn and dn.has_method(&"set_time"):
				dn.call(&"set_time", float(s.substr(5)))
			continue
		var b := s.split(",")
		if b.size() < 4:
			continue
		var at := Vector3(float(b[0]), 0, float(b[1]))
		var ground := ZoneTerrain.at(get_tree(), at).ground_y(at)
		var t := Transform3D(Basis.from_euler(Vector3(deg_to_rad(float(b[4]) if b.size() > 4 else -5.0), deg_to_rad(float(b[3])), 0)),
				Vector3(at.x, ground + float(b[2]), at.z))
		keys.append(t)
	if keys.size() < 2:
		push_error("content_capture pass: give at least two keys")
		return
	for h in get_tree().root.find_children("*", "CanvasLayer", true, false):
		if h is Hud:
			(h as CanvasLayer).visible = false
	var cam := Camera3D.new()
	cam.fov = 60.0
	cam.far = 900.0
	get_tree().current_scene.add_child(cam)
	cam.global_transform = keys[0]
	cam.make_current()
	await _secs(0.5)
	_mark("START")
	var legs := keys.size() - 1
	var t := 0.0
	while t < total:
		var u := smoothstep(0.0, 1.0, t / total) * legs  # eases in and out over the whole flight
		var i := mini(int(u), legs - 1)
		var f := u - i
		var a := keys[i]
		var b := keys[i + 1]
		cam.global_transform = Transform3D(a.basis.slerp(b.basis, f), a.origin.lerp(b.origin, f))
		cam.make_current()
		await get_tree().process_frame
		t += get_process_delta_time()
	_mark("END")
