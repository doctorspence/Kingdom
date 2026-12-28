extends Node
## Vertical footage for YouTube Shorts / Reels / TikTok (CONTENT_PLAN.md). Not a check.
## Run it through tools/content/make_short.ps1: that script makes the window portrait
## (1080x1920, from an override.cfg it removes again), records with Godot's movie writer and
## cuts the shots with ffmpeg.
##   ... -- content_short scout [time=0.6] [rain=0] cx,cz,ch,tx,tz,th,name ... [time=0.645] cx,cz,...
##       portrait stills from camera (cx, cz, ch m above the ground) looking at (tx, tz, th),
##       time 0 = dawn, 0.6 = golden evening, 0.667 = dusk (DayNight); time=/rain= apply to the stills after them;
##       saved to user://shots/short_<name>.png
##   ... -- content_short intro
##       the opening cinematic with no letterbox bars, subtitles or skip hint
##   ... -- content_short brawl
##       White Knights and bandits fighting each other on the road, filmed from a moving
##       camera, then the player runs in and takes them on (driven by a simple autopilot)
##   ... -- content_short sweep shots=C:/path/shots.txt [port=31495]
##       camera moves from a list, for before/after Shorts: film the same list in two copies of the
##       game and every frame matches. One move a line, open-world metres, # for a remark:
##       name secs time  from_x,from_z,from_h to_x,to_z,to_h  look_x,look_z,look_h look2_x,look2_z,look2_h [fov]
##       or a circle round a spot, at heights above the ground in its middle:
##       orbit name secs time  x,z  radius,radius2 height,height2  from_deg,turn_deg  look_height fov
##       from_deg 0 = the camera starts south of the spot (+z), 90 = east. Add stills=1 for five stills of each circle and no video,
##       shift=x,z to move every circle (the castle sat 36 m further north before 23 Dec: shift=0,-36), clear=1 for
##       clear air (no rolling fog, thin haze) and bright=1.8 for a brighter exposure: use the same in both copies.
## Prints "SHOT_START <name> <frame>" and "SHOT_END <name> <frame>" around each usable shot.
## Saves nothing: the health-bar and damage-number settings are put back before it quits,
## and the player is kept alive by topping up health, never by changing their character.

const IntroScript := preload("res://game/cinematic/intro_cinematic.gd")

## Where the brawl happens (Tithelands metres) and which way the Knights face the bandits.
const BRAWL := Vector2(5, 72)  # the Tithe Road, 16 m short of the timber-framed cottage
const BRAWL_FACING := Vector2(0, 1)  # Knights come from the north (-z), so they face south
const KNIGHTS := ["zealot", "wk_sergeant", "zealot", "wk_templar"]
const BANDITS := ["marauder", "da_berserker", "bandit_sword", "da_raider", "marauder"]

var player: Player
var cam: Camera3D
var _shift := Vector2.ZERO  # moves every circle of a sweep (shift=x,z): a zone can sit elsewhere in an older version
var _clear := false  # clear=1: thin haze and no rolling fog
var _bars_before := true
var _numbers_before := true
var _spawned: Array[Enemy] = []


func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	var args := OS.get_cmdline_user_args().slice(1)
	var mode := String(args[0]) if args.size() > 0 else "scout"
	Net.world_scene = Net.REALM_SCENE
	Net.save_settings_enabled = false
	Net.port = 31495  # not the checks' ports, never the live game's
	for a in args:
		if String(a).begins_with("port="):
			Net.port = int(String(a).substr(5))
	Net.host_game()
	for i in 3000:
		await get_tree().process_frame
		player = get_tree().get_first_node_in_group(&"local_player") as Player
		if player and player.visible and Net.get(&"_loading_layer") == null:
			break
	if player == null:
		push_error("content_short: the world never loaded")
		get_tree().quit(1)
		return
	_bars_before = CombatFx.show_enemy_health_bars
	_numbers_before = CombatFx.show_damage_numbers
	CombatFx.show_enemy_health_bars = false
	CombatFx.show_damage_numbers = false
	_hide_hud()
	RenderingServer.frame_pre_draw.connect(_tidy)  # after every game script has run for the frame
	# The Short gets its own music in the edit: keep the zone's calm tracks from starting under it
	# (ambience and fight sounds stay).
	var za := get_tree().root.find_child("ZoneAudio", true, false)
	if za:
		za.set(&"_music_wait", 1.0e9)
		var m = za.get(&"_music")
		if m is AudioStreamPlayer:
			(m as AudioStreamPlayer).stop()
	await _secs(3.0)  # enemies settle into their idle life
	match mode:
		"scout":
			await _scout(args.slice(1))
		"intro":
			await _intro()
		"brawl":
			await _brawl(args.slice(1))
		"sweep":
			await _sweep(args.slice(1))
		_:
			push_error("content_short: unknown mode %s" % mode)
	CombatFx.show_enemy_health_bars = _bars_before
	CombatFx.show_damage_numbers = _numbers_before
	get_tree().quit()


# ---------------------------------------------------------------- helpers

func _secs(s: float) -> void:
	await get_tree().create_timer(s).timeout


func _mark(what: String, shot: String) -> void:
	print("SHOT_%s %s %d" % [what, shot, Engine.get_frames_drawn()])


func _hide_hud() -> void:
	for h in get_tree().root.find_children("*", "CanvasLayer", true, false):
		if h is Hud:
			(h as CanvasLayer).visible = false
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE


func _ground(x: float, z: float) -> float:
	var at := Vector3(x, 0, z)
	return ZoneTerrain.at(get_tree(), at).ground_y(at)


func _at(x: float, z: float, h: float) -> Vector3:
	return Vector3(x, _ground(x, z) + h, z)


func _day(args: Array) -> void:
	var dn := get_tree().get_first_node_in_group(&"day_night")
	for a in args:
		var s := String(a)
		if s.begins_with("time=") and dn:
			dn.call(&"set_time", float(s.substr(5)))
		elif s.begins_with("rain=") and dn:
			dn.call(&"set_rain", s.substr(5) == "1")
			dn.set(&"rain_amount", 1.0 if s.substr(5) == "1" else 0.0)  # no 20 s fade
			dn.set(&"_weather_timer", 9999.0)  # and no weather change mid-shot


func _own_camera() -> Camera3D:
	if cam == null:
		cam = Camera3D.new()
		cam.fov = 62.0
		cam.far = 900.0
		get_tree().current_scene.add_child(cam)
	cam.make_current()
	return cam


## The player stands still out of the way (but near enough that the area stays awake).
func _park_player(at: Vector3, face: Vector3) -> void:
	player.global_position = at + Vector3.UP * 0.3
	player.velocity = Vector3.ZERO
	player.reset_physics_interpolation()
	var d := face - at
	player.camera_rig.yaw = atan2(-d.x, -d.z)
	player.camera_rig.global_position = player.global_position + Vector3.UP * player.camera_rig.pivot_height


func _send(action: StringName, pressed: bool) -> void:
	var e := InputEventAction.new()
	e.action = action
	e.pressed = pressed
	Input.parse_input_event(e)


func _tap(action: StringName) -> void:
	_send(action, true)
	await get_tree().process_frame
	await get_tree().process_frame
	_send(action, false)


# ---------------------------------------------------------------- scout

func _scout(args: Array) -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("user://shots"))
	var c := _own_camera()
	for a in args:
		if String(a).contains("="):  # time= / rain= apply to the stills after them
			_day([a])
			continue
		var b := String(a).split(",")
		if b.size() < 7:
			continue
		var from := _at(float(b[0]), float(b[1]), float(b[2]))
		var to := _at(float(b[3]), float(b[4]), float(b[5]))
		var back := (from - to)
		back.y = 0
		var stand := from + back.normalized() * 6.0  # the player waits behind the camera
		stand.y = _ground(stand.x, stand.z)
		_park_player(stand, to)
		c.global_position = from
		c.look_at(to, Vector3.UP)
		await _secs(2.0)
		_hide_hud()
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png("user://shots/short_%s.png" % b[6])
		print("SCOUT %s" % b[6])


# ---------------------------------------------------------------- intro

func _intro() -> void:
	var cin: Node = IntroScript.new()
	cin.preview = true
	get_tree().current_scene.add_child(cin)
	await _secs(1.0)
	if cin.has_method(&"load_zones"):
		await cin.load_zones()
		await _secs(2.0)
	cin.build()
	cin.start()
	_mark("START", "intro")
	while is_instance_valid(cin) and cin.running:
		for n in [&"_hint", &"_subtitle", &"_bar_top", &"_bar_bottom"]:
			var c := cin.get(n) as CanvasItem
			if c:
				c.visible = false
		await get_tree().process_frame
	_mark("END", "intro")


# ---------------------------------------------------------------- sweep (before/after)

func _sweep(args: Array) -> void:
	var file := ""
	var stills := false
	for a in args:
		if String(a).begins_with("shots="):
			file = String(a).substr(6)
		elif String(a) == "stills=1":
			stills = true
		elif String(a).begins_with("shift="):
			var b := String(a).substr(6).split_floats(",")
			_shift = Vector2(b[0], b[1])
		elif String(a) == "clear=1":
			_clear = true
		elif String(a).begins_with("bright="):
			var look := CameraAttributesPractical.new()
			look.exposure_multiplier = float(String(a).substr(7))
			_own_camera().attributes = look
	var text := FileAccess.get_file_as_string(file)
	if text == "":
		push_error("content_short: no shot list at %s" % file)
		return
	_day(["rain=0"])
	var realm := get_tree().current_scene
	var c := _own_camera()
	var loaded := {}
	for line: String in text.split("\n"):
		var w := line.strip_edges().replace("\t", " ").split(" ", false)
		if w.size() < 7 or w[0].begins_with("#"):
			continue
		if w[0] == "orbit" and w.size() >= 10:
			await _sweep_orbit(c, realm, loaded, w, stills)
			continue
		var p: Array[Vector3] = []
		for k in range(3, 7):
			var b := w[k].split(",")
			p.append(Vector3(float(b[0]), float(b[2]), float(b[1])))  # y holds the height above the ground for now
		await _keep_zones(realm, loaded, Vector2(p[0].x, p[0].z))
		for k in 4:
			p[k].y += _ground(p[k].x, p[k].z)
		_day(["time=" + w[2]])
		c.fov = float(w[7]) if w.size() > 7 else 62.0
		var secs := float(w[1])
		c.global_position = p[0]
		c.look_at(p[2], Vector3.UP)
		await _secs(1.5)  # fog, lights and shadows settle on the new view
		_hide_hud()
		c.make_current()
		_mark("START", w[0])
		var n := int(round(secs * 30.0))
		for i in n + 1:  # by frame, not by clock, so two recordings match exactly
			var u := smoothstep(0.0, 1.0, float(i) / n) * 0.5 + float(i) / n * 0.5
			c.global_position = p[0].lerp(p[1], u)
			c.look_at(p[2].lerp(p[3], u), Vector3.UP)
			player.health = player.max_health()
			await get_tree().process_frame
		_mark("END", w[0])


## Every zone a shot can see, kept in for the whole recording.
func _keep_zones(realm: Node, loaded: Dictionary, at: Vector2) -> void:
	for id: String in Net.REALM_ZONES:
		if not loaded.has(id) and (realm.call(&"_square", id) as Rect2).grow(60.0).has_point(at):
			loaded[id] = true
			realm.call(&"ensure", id, 900.0)
			while not realm.call(&"is_loaded", id):
				await get_tree().process_frame
			await _secs(4.0)


## The camera circles a spot, for the split-screen Shorts. Its height is over the ground in the middle, not under
## the camera, so it glides level and the two halves line up.
func _sweep_orbit(c: Camera3D, realm: Node, loaded: Dictionary, w: PackedStringArray, stills: bool) -> void:
	var mid := w[4].split_floats(",")
	mid[0] += _shift.x
	mid[1] += _shift.y
	var r := w[5].split_floats(",")
	var h := w[6].split_floats(",")
	var turn := w[7].split_floats(",")
	await _keep_zones(realm, loaded, Vector2(mid[0], mid[1]))
	var base := _ground(mid[0], mid[1])
	print("GROUND %s %.2f" % [w[1], base])
	var look := Vector3(mid[0], base + float(w[8]), mid[1])
	_day(["time=" + w[3]])
	c.fov = float(w[9])
	var place := func(u: float) -> void:
		var a := deg_to_rad(turn[0] + turn[1] * u)
		var d := lerpf(r[0], r[1], u)
		c.global_position = Vector3(mid[0] + sin(a) * d, base + lerpf(h[0], h[1], u), mid[1] + cos(a) * d)
		c.look_at(look, Vector3.UP)
	place.call(0.0)
	await _secs(1.5)
	_hide_hud()
	c.make_current()
	if stills:
		DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("user://shots"))
		var tag := OS.get_environment("SHORT_LABEL")
		for i in 5:
			place.call(i / 4.0)
			player.health = player.max_health()
			await _secs(0.6)
			await RenderingServer.frame_post_draw
			get_viewport().get_texture().get_image().save_jpg("user://shots/orbit_%s_%s_%d.jpg" % [tag, w[1], i])
		return
	_mark("START", w[1])
	var n := int(round(float(w[2]) * 30.0))
	for i in n + 1:
		place.call(float(i) / n)
		player.health = player.max_health()
		await get_tree().process_frame
	_mark("END", w[1])


# ---------------------------------------------------------------- brawl

func _spawn(kind: String, at: Vector3, face: Vector3) -> Enemy:
	var e := (load("res://game/enemies/%s.tscn" % kind) as PackedScene).instantiate() as Enemy
	e.position = at
	var d := face - at
	d.y = 0
	e.basis = Basis.looking_at(d.normalized(), Vector3.UP)
	get_tree().current_scene.add_child(e, true)
	_spawned.append(e)
	return e


func _alive(list: Array[Enemy]) -> Array[Enemy]:
	var out: Array[Enemy] = []
	for e in list:
		if is_instance_valid(e) and e.state != Enemy.State.DEAD:
			out.append(e)
	return out


func _centre(list: Array[Enemy]) -> Vector3:
	var a := _alive(list)
	if a.is_empty():
		return _at(BRAWL.x, BRAWL.y, 0.0)
	var s := Vector3.ZERO
	for e in a:
		s += e.global_position
	return s / a.size()


func _brawl(args: Array) -> void:
	var day := ["time=0.6", "rain=0"]
	day.append_array(args)
	_day(day)
	var f := Vector3(BRAWL_FACING.x, 0, BRAWL_FACING.y).normalized()
	var side := f.cross(Vector3.UP)
	var mid := _at(BRAWL.x, BRAWL.y, 0.05)
	# The player watches from 30 m off to the side: close enough to start the fight
	# (EnemyRivals.WATCH_RANGE), too far to be noticed.
	_park_player(mid + side * 30.0, mid)
	await _secs(1.0)
	var knights: Array[Enemy] = []
	var bandits: Array[Enemy] = []
	for i in KNIGHTS.size():
		var o := side * (i - (KNIGHTS.size() - 1) * 0.5) * 1.8 - f * 3.2
		knights.append(_spawn(KNIGHTS[i], _at(mid.x + o.x, mid.z + o.z, 0.05), mid))
	for i in BANDITS.size():
		var o := side * (i - (BANDITS.size() - 1) * 0.5) * 1.6 + f * 3.2
		bandits.append(_spawn(BANDITS[i], _at(mid.x + o.x, mid.z + o.z, 0.05), mid))
	var all: Array[Enemy] = []
	all.append_array(knights)
	all.append_array(bandits)
	# Wait for the two lines to clash.
	for i in 240:
		await get_tree().process_frame
		var fighting := 0
		for e in all:
			if e.rival != null:
				fighting += 1
		if fighting >= 4:
			break
	await _secs(1.5)
	var c := _own_camera()

	# 1. Close and low, circling the melee.
	await _orbit(c, all, "brawl_close", 9.0, 5.5, 1.2, 0.0, 145.0, 70.0, 56.0)
	# 2. A crane shot: low, rising over the fight. A bandit falls on camera.
	var doomed := _alive(bandits)
	if doomed.size() > 0:
		doomed[0].health = minf(doomed[0].health, 2.0)
	await _orbit(c, all, "brawl_crane", 8.0, 7.5, 0.5, 3.8, 205.0, -40.0, 58.0)
	# 3. A low push-in on a Knight's helm as he fights.
	var k := _alive(knights)
	if k.size() > 0:
		await _hero(c, k[0], "knight_hero", 5.0)
	# 4. The player runs in.
	await _player_joins(all)


## Circles the fight's centre: radius r, height from h0 to h1 above the ground, turning
## `turn` degrees in `secs`, looking at chest height.
## `from` is where the camera starts round the fight, in degrees: 0 = south of it, 180 = north
## (north of the fight, looking south, the cottage stands behind it).
func _orbit(c: Camera3D, list: Array[Enemy], shot: String, secs: float, r: float, h0: float, h1: float, from: float, turn: float, fov: float) -> void:
	c.fov = fov
	var start := deg_to_rad(from)
	var centre := _centre(list)
	var t := 0.0
	var first := true
	while t < secs:
		centre = centre.lerp(_centre(list), 0.04)  # follows the fight, slowly
		var u := t / secs
		var a := start + deg_to_rad(turn) * u
		var h := lerpf(h0, h1 if h1 > 0.0 else h0, smoothstep(0.0, 1.0, u))
		var pos := centre + Vector3(sin(a), 0, cos(a)) * r
		pos.y = _ground(pos.x, pos.z) + h
		c.global_position = pos
		c.look_at(centre + Vector3.UP * (1.1 + h * 0.08), Vector3.UP)
		if first:
			_mark("START", shot)
			first = false
		await get_tree().process_frame
		t += get_process_delta_time()
	_mark("END", shot)


## A low push-in on one fighter from the front (from its rival's side), looking up at its head.
func _hero(c: Camera3D, e: Enemy, shot: String, secs: float) -> void:
	c.fov = 45.0
	var t := 0.0
	var face := -e.global_transform.basis.z
	_mark("START", shot)
	while t < secs and is_instance_valid(e):
		var fwd := -e.global_transform.basis.z
		face = face.slerp(fwd, 0.03).normalized()  # turns with it, slowly
		var dist := lerpf(4.6, 2.7, smoothstep(0.0, 1.0, t / secs))
		var pos := e.global_position + face * dist + face.cross(Vector3.UP) * 0.6
		pos.y = _ground(pos.x, pos.z) + 0.75
		c.global_position = pos
		c.look_at(e.global_position + Vector3.UP * 1.55, Vector3.UP)
		await get_tree().process_frame
		t += get_process_delta_time()
	_mark("END", shot)


## Just before each frame is drawn: loot dropped mid-fight (its floating name and rarity
## beam) is hidden, and so is the flat red "unblockable" glow, which reads as a glitch in a
## clip with no HUD around it.
func _tidy() -> void:
	if _clear:
		var env := get_viewport().find_world_3d().environment if get_viewport().find_world_3d() else null
		if env:
			env.fog_density = minf(env.fog_density, 0.002)
			env.fog_height_density = 0.0
			env.volumetric_fog_density = minf(env.volumetric_fog_density, 0.004)
		for f in get_tree().root.find_children("GroundFog*", "MultiMeshInstance3D", true, false):
			(f as Node3D).visible = false
	for n in get_tree().get_nodes_in_group(&"interactables"):
		if n is Node3D and n.get_script() and String((n.get_script() as Script).resource_path).ends_with("loot_drop.gd"):
			(n as Node3D).visible = false
	for e in _spawned:
		if is_instance_valid(e) and e.model and e.model.overlay_kind() == "danger":
			e.model.set_overlay("")


## The player runs in from behind, locks on and fights, seen through the game's own camera.
func _player_joins(all: Array[Enemy]) -> void:
	var centre := _centre(all)
	var f := Vector3(BRAWL_FACING.x, 0, BRAWL_FACING.y).normalized()
	var from := centre - f * 16.0 - f.cross(Vector3.UP) * 2.0  # from the north, behind the Knights, clear of the hedge
	from.y = _ground(from.x, from.z) + 0.1
	_park_player(from, centre)
	player.camera_rig.camera.make_current()
	player.camera_rig.pitch = deg_to_rad(-6.0)
	await _secs(0.6)
	_mark("START", "player_joins")
	var t := 0.0
	var next_swing := 0.0
	var swings := 0
	var roll_wait := 0.0
	var running := false
	while t < 16.0:
		player.health = player.max_health()  # never dies on camera
		var foes := _alive(all)
		if foes.is_empty():
			break
		var target: Enemy = foes[0]
		for e in foes:
			if e.global_position.distance_to(player.global_position) < target.global_position.distance_to(player.global_position):
				target = e
		var d := target.global_position.distance_to(player.global_position)
		# Steer the camera (movement follows it) toward the nearest enemy. No lock-on: it would
		# pick someone behind the first body in the way; the game's soft aim turns each swing.
		var to := target.global_position - player.global_position
		player.camera_rig.yaw = lerp_angle(player.camera_rig.yaw, atan2(-to.x, -to.z), 0.1)
		var want_run := d > 2.2
		if want_run != running:
			running = want_run
			_send(&"move_forward", running)
		# Roll away from a blow about to land (a little sideways), now and then.
		roll_wait -= get_process_delta_time()
		if roll_wait <= 0.0:
			for e in foes:
				if e.target == player and e.state == Enemy.State.ATTACK and e._attack.attack \
						and e._attack.t > e._attack.attack.hit_start - 0.28 and e._attack.t < e._attack.attack.hit_start - 0.12 \
						and e.global_position.distance_to(player.global_position) < 3.5:
					_send(&"move_left", true)
					await _tap(&"dodge_sprint")
					await _secs(0.25)
					_send(&"move_left", false)
					roll_wait = 1.6
					break
		if d <= 2.6 and t >= next_swing:
			swings += 1
			if swings % 4 == 0:
				_tap(&"heavy_attack")
				next_swing = t + 1.2
			else:
				_tap(&"light_attack")
				next_swing = t + 0.62
			# Long fights don't make good shorts: after a few blows the next one finishes it.
			if swings % 3 == 0:
				target.health = minf(target.health, 1.0)
		await get_tree().process_frame
		t += get_process_delta_time()
	_send(&"move_forward", false)
	_mark("END", "player_joins")
