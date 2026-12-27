extends Node
## The opening cinematic (docs/INTRO_CINEMATIC.md): a camera flight through the real, live world.
##
## It starts in Highcrown's crypts and travels backwards (looking back at where it has been) out
## through the sewers, keep, castle, siege camp and outpost, down the road, to the player's
## shoulder, and hands the game over to the player's own camera without a jump. Every enemy it
## shows is the real one at its post. The route and timing are in intro_route.gd.
##
## Plays once per character, on the host (or alone), when a character begins at the start of the
## open world. `--novoice` leaves the narrator out. Any of Space / Esc / Enter / gamepad Start skips it. Start it by hand with
## `-- --intro` on the command line (always) or stop it with `-- --nointro`.

const Route := preload("res://game/cinematic/intro_route.gd")
## The cinematic's own grading, per shot (fog, light, rain): intro_look.gd.
const Look := preload("res://game/cinematic/intro_look.gd")
## The spot the game begins at, in the Tithelands (the SpawnPoints in tithelands.tscn).
const START_SPOT := Vector3(0.0, 0.0, 120.4)
const START_RADIUS := 30.0
const SETTINGS_SECTION := "intro"
## Enemies within this many seconds ahead of the camera are kept awake (EnemySleep.wake_points).
const LOOK_AHEAD := 3.0
## The camera does not move until the first shot's subject is on screen: the Hollow Templar,
## awake, drawn and in clear view for HOLD_SETTLE seconds. If that has not happened after
## HOLD_TIMEOUT seconds (he is dead, or the world is badly stuck) it goes ahead without him.
const HOLD_SUBJECT := &"enemy_hc_vigil_knight"
const HOLD_SETTLE := 1.2
const HOLD_TIMEOUT := 25.0
## No single frame may advance the cinematic by more than this, so a hitch while the world is
## still building cannot swallow the start.
const MAX_STEP := 0.05

signal finished(skipped: bool)

## Tests drive the clock themselves (seek) and do not touch the game's state.
var preview := false
## Seconds since the cinematic began (the pre-roll included).
var time := 0.0
var total := 0.0
var running := false

var _shots: Array = []
var _cam: Camera3D
var _layer: CanvasLayer
var _fade: ColorRect
var _bar_top: ColorRect
var _bar_bottom: ColorRect
var _subtitle: Label
var _hint: Label
var _title: Label
var _player: Player
var _huds: Array[Node] = []
var _gates: Array[Node3D] = []
var _saved_time := -1.0
var _eased_time := -1.0
var _mists: Array[FogMaterial] = []
## 1 = the cinematic's own look (thin fog, brighter), 0 = the game's.
var _look_blend := 1.0
var _saved_rain := false
var _voice: AudioStreamPlayer
var _music: AudioStreamPlayer
var _stretch := 1.0
var _ending := false
var _end_time := 0.0
var _skipped := false
var _final_xf := Transform3D.IDENTITY
var _final_fov := 75.0
## True while the screen is black and the camera waits for the first shot's subject.
var _holding := false
var _hold_time := 0.0
var _in_view_for := 0.0


# --- Starting it ---------------------------------------------------------------------------

## Called by GameSession when it comes up: plays the cinematic if it is due.
static func maybe_play(session: Node) -> void:
	if not wanted():
		return
	var c: Node = (load("res://game/cinematic/intro_cinematic.gd") as GDScript).new()
	c.name = "IntroCinematic"
	session.get_parent().add_child.call_deferred(c)   # the parent is still setting up its children


static func wanted() -> bool:
	if DisplayServer.get_name() == "headless":
		return false
	var args := OS.get_cmdline_user_args()
	if "--nointro" in args:
		return false
	if "--intro" in args:
		return true
	if not Net.save_settings_enabled or Net.world_scene != Net.REALM_SCENE:
		return false
	if Net.mode == Net.Mode.JOIN:
		return false  # a friend joining sees the host's world, whose far enemies are asleep
	return not has_seen(Net.player_name)


static func has_seen(character_name: String) -> bool:
	var cfg := ConfigFile.new()
	if cfg.load(Net.SETTINGS_PATH) != OK:
		return false
	return character_name in (cfg.get_value(SETTINGS_SECTION, "seen", []) as Array)


static func mark_seen(character_name: String) -> void:
	if not Net.save_settings_enabled:
		return
	var cfg := ConfigFile.new()
	cfg.load(Net.SETTINGS_PATH)
	var seen: Array = cfg.get_value(SETTINGS_SECTION, "seen", [])
	if not character_name in seen:
		seen.append(character_name)
	cfg.set_value(SETTINGS_SECTION, "seen", seen)
	cfg.save(Net.SETTINGS_PATH)


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	set_process(false)
	_begin.call_deferred()


## Wait for the world and the character, then start.
func _begin() -> void:
	# The player, placed, and the "Travelling..." screen gone.
	var waited := 0.0
	while waited < 60.0:
		_player = get_tree().get_first_node_in_group(&"local_player") as Player
		var loading: Variant = Net.get(&"_loading_layer")
		if _player and _player.is_inside_tree() and _player.visible and loading == null and _player.camera_rig.camera.current:
			break
		await get_tree().create_timer(0.2).timeout
		waited += 0.2
	if _player == null or not is_instance_valid(_player):
		queue_free()
		return
	await get_tree().create_timer(0.6).timeout  # the camera rig settles behind the player
	await _wait_player_settled()
	await load_zones()
	if not preview and not "--intro" in OS.get_cmdline_user_args():
		var flat := Vector3(_player.global_position.x, 0.0, _player.global_position.z)
		if flat.distance_to(START_SPOT) > START_RADIUS:
			queue_free()  # resuming somewhere else: the cinematic ends at the start, so not now
			return
	build()
	if not preview:
		start()


## The open world streams zones in only near a player (levels/realm/realm.gd), and the player starts
## far from Highcrown. Pin every zone the route flies through for as long as the cinematic lasts, and
## wait until they are all in (plus a moment for their builders: castle walls, dressing, enemies).
func load_zones() -> void:
	var realm := get_tree().get_first_node_in_group(&"realm")
	if realm == null or not realm.has_method(&"ensure"):
		return
	for id: String in Route.ZONES:
		realm.call(&"ensure", id, 900.0)
	var waited := 0.0
	while waited < 120.0:
		var all := true
		for id: String in Route.ZONES:
			if not realm.call(&"is_loaded", id):
				all = false
		if all:
			break
		await get_tree().process_frame
		waited += get_process_delta_time()
	await get_tree().create_timer(2.0).timeout


## Let the pinned zones go again (the realm unloads them once nobody is near).
func _release_zones() -> void:
	var realm := get_tree().get_first_node_in_group(&"realm")
	if realm == null:
		return
	var pinned: Variant = realm.get(&"_pinned")
	if pinned is Dictionary:
		for id: String in Route.ZONES:
			if (pinned as Dictionary).has(id):
				(pinned as Dictionary)[id] = 1.0


## The route ends exactly on the player's own camera, so it must be built from where that camera
## really is. Right after the player appears the camera rig is still gliding in from the origin
## (and the character may still be moved to its shrine), which made the last leg far too long.
## Wait until both have stood still for half a second, with the camera close behind the player.
func _wait_player_settled() -> void:
	var cam := _player.camera_rig.camera
	var last_player := _player.global_position
	var last_cam := cam.global_position
	var still := 0.0
	var waited := 0.0
	while waited < 10.0 and still < 0.5:
		await get_tree().process_frame
		var dt := get_process_delta_time()
		waited += dt
		var moved := _player.global_position.distance_to(last_player) > 0.02 or cam.global_position.distance_to(last_cam) > 0.02
		var near := cam.global_position.distance_to(_player.global_position) < 7.0
		still = 0.0 if (moved or not near) else still + dt
		last_player = _player.global_position
		last_cam = cam.global_position


# --- Building the route --------------------------------------------------------------------

## Turn the route into world-space keys and splines. Needs the zones to be loaded.
func build() -> void:
	_shots.clear()
	total = 0.0
	var cam := _player.camera_rig.camera
	_final_xf = cam.global_transform
	_final_fov = cam.fov
	var yaw := _player.camera_rig.yaw
	var t0 := 0.0
	var shot_list: Array = Route.shots()
	for si in shot_list.size():
		var s: Dictionary = shot_list[si]
		var pts: Array[Vector3] = []
		var aims: Array = []   # Vector3, or null where the aim follows the path
		var lags: Array[float] = []
		var fovs: Array[float] = []
		var ts: Array[float] = []
		var zone: String = s.zone
		var t := 0.0
		var fov_now := 70.0   # a key without a `fov` keeps the one before it
		var grade_now := String(s.get("grade", s.name))   # intro_look.gd's grade: a key may switch it
		var grades: Array[String] = []
		for k: Array in s.keys:
			var o: Dictionary = k[4] if k.size() > 4 else {}
			zone = String(o.get("zone", zone))
			t += float(k[3])
			var h := float(o.get("h", 1.7))
			var p: Vector3
			var aim: Variant = null
			if o.get("cam", false):
				p = _final_xf.origin
				aim = p - _final_xf.basis.z * 40.0
			elif zone == "player":
				var local := Vector3(k[0], 0.0, k[2])
				var ground := _player.global_position
				p = ground + Basis(Vector3.UP, yaw) * local
				p.y = _ground(p) + float(k[1])
			else:
				var origin: Vector3 = Net.ZONE_ORIGINS[zone]
				var y := float(k[1])
				if is_nan(y):
					y = _ground(origin + Vector3(k[0], 0.0, k[2])) - origin.y
				p = origin + Vector3(k[0], y + h, k[2])
				if o.has("look"):
					aim = origin + (o.look as Vector3)
			pts.append(p)
			aims.append(aim)
			lags.append(float(o.get("lag", 12.0)))
			fov_now = float(o.get("fov", _final_fov if o.get("cam", false) else fov_now))
			fovs.append(fov_now)
			grade_now = String(o.get("grade", grade_now))
			grades.append(grade_now)
			ts.append(t)
		# Constant speed: each key's time is the distance from the one before divided by the shot's speed.
		var speed := float(s.get("speed", 0.0))
		if speed > 0.0:
			t = 0.0
			ts[0] = 0.0
			for i in range(1, pts.size()):
				t += maxf(pts[i].distance_to(pts[i - 1]) / speed, 0.02)
				ts[i] = t
			# Slow down gradually over the last `ease_end` metres (to `ease_to` m/s at the very end).
			var ease_m := float(s.get("ease_end", 0.0))
			var start_m := float(s.get("ease_start", 0.0))
			if ease_m > 0.0 or start_m > 0.0:
				var total_len := 0.0
				for i in range(1, pts.size()):
					total_len += pts[i].distance_to(pts[i - 1])
				var vmin := float(s.get("ease_to", 2.0))
				var along := 0.0
				t = 0.0
				for i in range(1, pts.size()):
					var seg := pts[i].distance_to(pts[i - 1])
					var steps := 24
					for q in steps:
						var mid := along + seg * (q + 0.5) / steps
						var left := total_len - mid
						var v := speed
						if ease_m > 0.0 and left < ease_m:
							v = lerpf(vmin, speed, left / ease_m)
						if start_m > 0.0 and mid < start_m:   # starts slow and builds up to full speed
							v = minf(v, lerpf(float(s.get("ease_from", 1.0)), speed, mid / start_m))
						t += (seg / steps) / maxf(v, 0.1)
					along += seg
					ts[i] = maxf(t, ts[i - 1] + 0.02)
		# A fixed look direction (the way the player faces, a little down): the camera never turns or tilts.
		if s.get("look_player", false):
			var f := -_final_xf.basis.z
			f.y = 0.0
			f = f.normalized()
			for i in aims.size():
				if aims[i] == null:
					aims[i] = pts[i] + f * 30.0 + Vector3(0.0, -float(s.get("look_down", 2.0)), 0.0)
		var shot := {
			"name": s.name, "pre": float(s.get("pre", 0.0)), "fade_in": float(s.get("fade_in", 1.0)),
			"fade_out": float(s.get("fade_out", 1.0)), "dur": t, "pts": pts, "ts": ts, "fovs": fovs, "grades": grades,
		}
		_resolve_aims(shot, aims, lags)
		shot["t0"] = t0
		_shots.append(shot)
		t0 += shot.pre + shot.dur
	total = t0


func _ground(world: Vector3) -> float:
	var z := ZoneTerrain.at(get_tree(), world)
	return z.ground_y(world) if z else world.y


## Aim points: where a key has none, the camera looks back at the spot it passed `lag` metres ago.
func _resolve_aims(shot: Dictionary, aims: Array, lags: Array[float]) -> void:
	var pts: Array[Vector3] = shot.pts
	var ts: Array[float] = shot.ts
	var n := pts.size()
	# Arc length along the path, sampled finely.
	var step := 0.05
	var samples := int(ceil(float(shot.dur) / step)) + 1
	var arc: Array[float] = [0.0]
	var spots: Array[Vector3] = [pts[0]]
	var prev := pts[0]
	for i in range(1, samples):
		var p := _hermite(pts, ts, minf(i * step, shot.dur))
		arc.append(arc[i - 1] + p.distance_to(prev))
		spots.append(p)
		prev = p
	var look_pts: Array[Vector3] = []
	var first_aim: Vector3 = aims[0] if aims[0] != null else pts[0] + Vector3(0, 0, -10)
	for i in n:
		if aims[i] != null:
			look_pts.append(aims[i])
			continue
		var si := int(round(ts[i] / step))
		si = clampi(si, 0, samples - 1)
		var want := arc[si] - lags[i]
		var target: Vector3
		if want <= 0.0:
			target = first_aim.lerp(spots[0], clampf(arc[si] / maxf(lags[i], 0.01), 0.0, 1.0))
		else:
			var j := si
			while j > 0 and arc[j] > want:
				j -= 1
			target = spots[j]
		look_pts.append(target)
	shot["aims"] = look_pts


## A smooth curve through the values at the times (zero speed at both ends).
static func _hermite(vals: Array, ts: Array, t: float) -> Vector3:
	var n := vals.size()
	if n == 1:
		return vals[0]
	t = clampf(t, ts[0], ts[n - 1])
	var i := 0
	while i < n - 2 and t > ts[i + 1]:
		i += 1
	var dt: float = ts[i + 1] - ts[i]
	if dt <= 0.0001:
		return vals[i + 1]
	var u: float = (t - float(ts[i])) / dt
	# At the two ends of a shot the speed is the chord's, not zero: the camera never eases in or out.
	var m0: Vector3 = ((vals[1] as Vector3) - (vals[0] as Vector3)) / float(ts[1] - ts[0])
	var m1: Vector3 = ((vals[n - 1] as Vector3) - (vals[n - 2] as Vector3)) / float(ts[n - 1] - ts[n - 2])
	if i > 0:
		m0 = ((vals[i + 1] as Vector3) - (vals[i - 1] as Vector3)) / float(ts[i + 1] - ts[i - 1])
	if i + 1 < n - 1:
		m1 = ((vals[i + 2] as Vector3) - (vals[i] as Vector3)) / float(ts[i + 2] - ts[i])
	var u2: float = u * u
	var u3: float = u2 * u
	return (2.0 * u3 - 3.0 * u2 + 1.0) * (vals[i] as Vector3) + (u3 - 2.0 * u2 + u) * dt * m0 \
			+ (-2.0 * u3 + 3.0 * u2) * (vals[i + 1] as Vector3) + (u3 - u2) * dt * m1


# --- Sampling --------------------------------------------------------------------------------

## Which shot and local time a cinematic time falls in.
func _locate(t: float) -> Array:
	for i in _shots.size():
		var s: Dictionary = _shots[i]
		if t < s.t0 + s.pre + s.dur or i == _shots.size() - 1:
			return [i, clampf(t - s.t0 - s.pre, 0.0, s.dur)]
	return [0, 0.0]


## The camera at a cinematic time: [Transform3D, fov].
func sample(t: float) -> Array:
	var loc := _locate(t)
	var s: Dictionary = _shots[loc[0]]
	var lt: float = loc[1]
	var pos := _hermite(s.pts, s.ts, lt)
	var aim := _hermite(s.aims, s.ts, lt)
	var fov := _fov_at(s, lt)
	var dir := aim - pos
	if dir.length() < 0.05:
		dir = Vector3.FORWARD
	# A little breath and sway, so it is a camera on a rig and not a rail.
	var sway := Vector3(sin(t * 1.1), sin(t * 1.7 + 1.0) * 0.7, sin(t * 0.9 + 2.0)) * 0.025
	sway *= 1.0 - smoothstep(total - 2.0, total, t)  # still at the end: it must land exactly on the game camera
	var xf := Transform3D(Basis.looking_at(dir.normalized(), Vector3.UP), pos + sway)
	# The last moments follow the player's real camera as it is right now (not as it was when the route
	# was built), so the hand-over is exact even if the character has moved or settled since.
	var w := smoothstep(total - 1.6, total, t)
	if w > 0.0 and _player and is_instance_valid(_player) and _player.camera_rig:
		var live := _player.camera_rig.camera
		xf = xf.interpolate_with(live.global_transform, w)
		fov = lerpf(fov, live.fov, w)
	return [xf, fov]


func _fov_at(s: Dictionary, lt: float) -> float:
	var ts: Array[float] = s.ts
	var f: Array[float] = s.fovs
	for i in range(ts.size() - 1):
		if lt <= ts[i + 1]:
			var u := inverse_lerp(ts[i], ts[i + 1], lt) if ts[i + 1] > ts[i] else 1.0
			return lerpf(f[i], f[i + 1], smoothstep(0.0, 1.0, u))
	return f[f.size() - 1]


## The grade (intro_look.gd) at a time: the shot's, or the one its last key passed switched to.
func grade_at(t: float) -> String:
	if _shots.is_empty():
		return ""
	var loc := _locate(t)
	var sh: Dictionary = _shots[loc[0]]
	var g: String = sh.name
	for i in (sh.ts as Array).size():
		if float(sh.ts[i]) <= float(loc[1]) + 0.001:
			g = sh.grades[i]
	return g


## Black amount at a time: 1 = black.
func fade_at(t: float) -> float:
	var loc := _locate(t)
	var s: Dictionary = _shots[loc[0]]
	var since: float = t - s.t0 - s.pre
	if since < 0.0:
		return 1.0
	var a := 1.0 - smoothstep(0.0, maxf(s.fade_in, 0.01), since)
	var until: float = s.dur - since
	a = maxf(a, 1.0 - smoothstep(0.0, maxf(s.fade_out, 0.01), until)) if loc[0] < _shots.size() - 1 else a
	return a


# --- Running it ------------------------------------------------------------------------------

func start() -> void:
	if _shots.is_empty():
		build()
	_cam = Camera3D.new()
	_cam.name = "IntroCamera"
	_cam.far = 900.0
	_cam.near = 0.06
	add_child(_cam)
	var first := sample(0.0)
	_cam.global_transform = first[0]
	_cam.fov = first[1]
	_cam.make_current()
	_make_ui()
	_take_over_game()
	if not RenderingServer.frame_pre_draw.is_connected(_tune_look):
		RenderingServer.frame_pre_draw.connect(_tune_look)
	time = 0.0
	running = true
	# Black, the camera parked on its first frame, until the Hollow Templar is in view (_process);
	# the voice-over starts with the movement, not before. (Tests drive the clock and skip this.)
	_holding = not preview
	_hold_time = 0.0
	_in_view_for = 0.0
	if not _holding:
		_start_audio()
	set_process(true)


## Is the first shot's subject (the Hollow Templar) there, awake, drawn and in clear view?
## Returns "" when he is, else why not (for the log). `gone` is set when he will never show.
func _subject_state() -> String:
	var subject: Enemy = null
	for n in get_tree().get_nodes_in_group(&"enemies"):
		var e := n as Enemy
		if e and e.data and e.data.id == HOLD_SUBJECT:
			subject = e
			break
	if subject == null:
		return "not spawned yet"
	if subject.state == Enemy.State.DEAD:
		return "dead"
	if not subject.is_inside_tree() or not subject.is_visible_in_tree():
		return "hidden"
	if subject.process_mode == Node.PROCESS_MODE_DISABLED or subject.get_meta(&"asleep", false):
		return "asleep"
	var chest := subject.global_position + Vector3.UP * 1.3
	if not _cam.is_position_in_frustum(chest):
		return "out of frame"
	if _cam.global_position.distance_to(chest) > 40.0:
		return "too far"
	# Nothing solid between the lens and him (a wall, a door, a loading gap).
	var q := PhysicsRayQueryParameters3D.create(_cam.global_position, chest, 1)
	q.exclude = [subject.get_rid()]
	if not _cam.get_world_3d().direct_space_state.intersect_ray(q).is_empty():
		return "behind a wall"
	return ""


## While held: keep the camera on its first frame and look for the subject; let go when he has
## been in clear view for HOLD_SETTLE seconds in a row (or after HOLD_TIMEOUT).
func _hold(delta: float) -> void:
	_hold_time += delta
	_apply(0.0)
	var why := _subject_state()
	_in_view_for = _in_view_for + delta if why == "" else 0.0
	var settled := _in_view_for >= HOLD_SETTLE and _hold_time >= 0.5
	var gave_up := _hold_time >= HOLD_TIMEOUT or (why in ["dead"] and _hold_time >= 1.0)
	if settled or gave_up:
		if gave_up and not settled:
			push_warning("IntroCinematic: starting without the Hollow Templar (%s after %.0f s)" % [why, _hold_time])
		_holding = false
		time = 0.0
		_start_audio()


## Hide the HUD, stop the character, clear the weather, open the doors' way.
func _take_over_game() -> void:
	for h in get_tree().root.find_children("*", "CanvasLayer", true, false):
		if h is Hud:
			(h as CanvasLayer).visible = false
			h.process_mode = Node.PROCESS_MODE_DISABLED
			_huds.append(h)
	Net.in_menu = true
	for g in get_tree().root.find_children("*", "StaticBody3D", true, false):
		if g is ShortcutGate or g is FogGate:
			if (g as Node3D).visible:
				(g as Node3D).visible = false
				_gates.append(g)
	var dn := get_tree().get_first_node_in_group(&"day_night") as DayNight
	if dn and multiplayer.is_server():
		_saved_time = dn.time
		_saved_rain = DayNight.raining
		dn.set_time(Route.LOOK_TIME)
		dn.set_rain(Route.RAIN)
		if Route.RAIN:
			dn.rain_amount = 1.0   # pouring from the first frame, not fading in over 20 s
			dn.wet_ground = 1.0    # and the ground already soaked (it takes 25 s otherwise)
			dn.set(&"_weather_timer", 600.0)   # the random weather does not stop it for ten minutes


## The host's weather roll can change the rain at any moment; not while the cinematic plays.
func _hold_weather() -> void:
	if _saved_time < 0.0 or DayNight.raining == Route.RAIN:
		return
	var dn := get_tree().get_first_node_in_group(&"day_night") as DayNight
	if dn:
		dn.set_rain(Route.RAIN)


## Move the clock between the cinematic's time of day and the world's own as the look eases back.
func _ease_time() -> void:
	if _saved_time < 0.0:
		return
	var dn := get_tree().get_first_node_in_group(&"day_night") as DayNight
	if dn == null:
		return
	var want := lerpf(Route.LOOK_TIME, _saved_time, 1.0 - _look_blend)
	if absf(want - _eased_time) > 0.002:
		_eased_time = want
		dn.set_time(want)


## Thinner fog and a little more light outdoors while the cinematic plays (the game's own look is
## thick and dark; a camera 100 m away needs to see the place). Runs after DayNight has set the
## frame's values, just before the picture is drawn, so it never fights with it.
func _tune_look() -> void:
	var dn := get_tree().get_first_node_in_group(&"day_night") as DayNight
	if dn == null:
		return
	var env := dn.get(&"_env") as Environment
	if env == null:
		return
	var out := (1.0 - clampf(DayNight.cave, 0.0, 1.0)) * _look_blend
	if _mists.is_empty():
		for fv in get_tree().root.find_children("*", "FogVolume", true, false):
			var fm := (fv as FogVolume).material as FogMaterial
			if fm:
				_mists.append(fm)
	var shot := grade_at(minf(time, total))
	Look.tune(self, dn, env, shot, out, _mists)


func _put_game_back() -> void:
	GroundFog.share = 1.0
	_release_zones()
	# intro_look.gd fades the rain out near the lens; make sure that is off if the cinematic ended early.
	var dn_rain := get_tree().get_first_node_in_group(&"day_night")
	if dn_rain:
		dn_rain.set(&"day_shade", 1.0)
		var rm := dn_rain.get(&"_rain_mat") as BaseMaterial3D
		if rm:
			rm.distance_fade_mode = BaseMaterial3D.DISTANCE_FADE_DISABLED
	EnemySleep.wake_points = []
	if RenderingServer.frame_pre_draw.is_connected(_tune_look):
		RenderingServer.frame_pre_draw.disconnect(_tune_look)
	Look.Skyline.stand_back = 0.0
	for g in _gates:
		if is_instance_valid(g):
			g.visible = true
	_gates.clear()
	var dn := get_tree().get_first_node_in_group(&"day_night") as DayNight
	if dn and _saved_time >= 0.0:
		dn.set_time(_saved_time)
		if not Route.RAIN_STAYS:
			dn.set_rain(_saved_rain)   # (otherwise it keeps raining as the game begins)
	for h in _huds:
		if is_instance_valid(h):
			(h as CanvasLayer).visible = true
			h.process_mode = Node.PROCESS_MODE_INHERIT
	_huds.clear()
	Net.in_menu = false


func _process(delta: float) -> void:
	if not running:
		return
	if Net.in_menu == false:
		Net.in_menu = true
	delta = minf(delta, MAX_STEP)  # a hitch while the world builds must not eat the start
	_hold_weather()
	if _holding and not _ending:
		_hold(delta)
		return
	time += delta / _stretch
	if _ending:
		_end_time += delta
		_apply(minf(time, total))
		_fade.color.a = clampf(_end_time / 0.45, 0.0, 1.0) if _skipped else 0.0
		if _end_time >= 0.5:
			_finish()
		return
	_apply(minf(time, total))
	if time >= total:
		_ending = true
		_end_time = 0.0


func _apply(t: float) -> void:
	var xf := sample(t)
	_cam.global_transform = xf[0]
	_cam.fov = xf[1]
	if not _ending or not _skipped:
		_fade.color.a = fade_at(t)
	# The look (fog, light, time of day) eases back to the game's own over the last seconds, so the
	# hand-over to the player's camera has no pop.
	_look_blend = 1.0 - smoothstep(total - 3.0, total, t)
	_ease_time()
	for g in _gates:   # the boss fog gates switch themselves back on: keep them off
		if is_instance_valid(g) and g.visible:
			g.visible = false
	# Keep the enemies ahead of the camera awake and moving.
	var ahead := sample(minf(t + LOOK_AHEAD, total))
	var wake: Array[Vector3] = [(xf[0] as Transform3D).origin, (ahead[0] as Transform3D).origin]
	EnemySleep.wake_points = wake
	_update_ui(t)


func _unhandled_input(_event: InputEvent) -> void:
	pass


func _input(event: InputEvent) -> void:
	if not running or _ending:
		return
	var press := false
	if event is InputEventKey and event.pressed and not event.echo:
		press = event.keycode in [KEY_SPACE, KEY_ESCAPE, KEY_ENTER, KEY_KP_ENTER]
	elif event is InputEventJoypadButton and event.pressed:
		press = event.button_index in [JOY_BUTTON_START, JOY_BUTTON_A]
	if press:
		skip()
	if event is InputEventKey or event is InputEventMouse or event is InputEventJoypadButton:
		get_viewport().set_input_as_handled()  # the game does not see keys during the cinematic


func skip() -> void:
	if _ending or not running:
		return
	_skipped = true
	_ending = true
	_end_time = 0.0


func _finish() -> void:
	running = false
	set_process(false)
	if _voice:
		_voice.stop()
	if _music:
		_music.stop()
	_put_game_back()
	if is_instance_valid(_player):
		_player.camera_rig.camera.make_current()
		mark_seen(Net.player_name)
	if _layer:
		_layer.queue_free()
	if _cam:
		_cam.queue_free()
	finished.emit(_skipped)
	queue_free()


# --- The picture frame, subtitles, sound -------------------------------------------------------

func _make_ui() -> void:
	_layer = CanvasLayer.new()
	_layer.layer = 90
	add_child(_layer)
	_bar_top = _rect(Color.BLACK)
	_bar_bottom = _rect(Color.BLACK)
	_fade = _rect(Color.BLACK)
	_fade.color.a = 1.0
	_subtitle = _label(26, HORIZONTAL_ALIGNMENT_CENTER)
	_title = _label(72, HORIZONTAL_ALIGNMENT_CENTER)
	_title.modulate.a = 0.0
	_hint = _label(16, HORIZONTAL_ALIGNMENT_RIGHT)
	_hint.text = "Space  skip"
	_hint.modulate.a = 0.0


func _rect(c: Color) -> ColorRect:
	var r := ColorRect.new()
	r.color = c
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_layer.add_child(r)
	return r


func _label(size: int, align: HorizontalAlignment) -> Label:
	var l := Label.new()
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", Color(0.92, 0.88, 0.78))
	l.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.9))
	l.add_theme_constant_override("outline_size", 6)
	l.horizontal_alignment = align
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_layer.add_child(l)
	return l


func _update_ui(t: float) -> void:
	var size := _layer.get_viewport().get_visible_rect().size
	var bar := size.y * Route.BARS * smoothstep(0.0, 1.5, t) * (1.0 - smoothstep(total - 1.2, total, t))
	_bar_top.position = Vector2.ZERO
	_bar_top.size = Vector2(size.x, bar)
	_bar_bottom.size = Vector2(size.x, bar)
	_bar_bottom.position = Vector2(0, size.y - bar)
	_fade.position = Vector2.ZERO
	_fade.size = size
	_subtitle.position = Vector2(size.x * 0.1, size.y - bar - 70)
	_subtitle.size = Vector2(size.x * 0.8, 50)
	_subtitle.text = ""
	for line: Array in (Route.SUBTITLES if _voice else []):   # no narrator, no subtitles
		if t >= float(line[0]) and t <= float(line[1]):
			_subtitle.text = String(line[2])
	_title.position = Vector2(0, size.y * 0.42)
	_title.size = Vector2(size.x, 100)
	_title.text = Route.TITLE
	_title.modulate.a = smoothstep(total - 5.0, total - 3.0, t) * (1.0 - smoothstep(total - 0.8, total, t)) if Route.TITLE != "" else 0.0
	_hint.position = Vector2(size.x - 330, size.y - bar - 36)
	_hint.size = Vector2(300, 24)
	_hint.modulate.a = smoothstep(1.5, 2.5, t) * (1.0 - smoothstep(7.0, 8.0, t)) * 0.7


func _start_audio() -> void:
	# `-- --novoice` plays it without the narrator (the picture and the game's own sound only).
	# The voice-over is spoken story, so it follows the Interface slider; the cinematic music follows the Music slider.
	_voice = null if "--novoice" in OS.get_cmdline_user_args() else _load_player(Route.VOICE_FILES, Route.VOICE_DB, &"Interface")
	_music = _load_player(Route.MUSIC_FILES, Route.MUSIC_DB, &"Music")
	_stretch = 1.0
	if _voice and _voice.stream and _voice.stream.get_length() > total:
		_stretch = _voice.stream.get_length() / total  # the picture waits for the voice
	if _voice:
		_voice.play()
	if _music:
		_music.play()


func _load_player(files: Array, db: float, bus := &"Master") -> AudioStreamPlayer:
	for f: String in files:
		if ResourceLoader.exists(Route.AUDIO_DIR + f):
			var stream := load(Route.AUDIO_DIR + f) as AudioStream
			if stream:
				var p := AudioStreamPlayer.new()
				p.stream = stream
				p.volume_db = db
				p.bus = bus
				add_child(p)
				return p
	return null


## For tests: jump the clock and show that moment.
func seek(t: float) -> void:
	time = t
	if _cam == null:
		start()
		running = false
		set_process(false)
	_apply(t)


func _exit_tree() -> void:
	EnemySleep.wake_points = []
