extends Node3D
## The air of the Great Keep: how each floor feels. While the camera is on a floor that has a mood below, the picture settings (exposure, haze,
## the light in the shadows, reflections) ease toward it; when it leaves they are handed back. The zone's clock (day_night.gd) writes most of these
## every frame from its own table, so this runs just after it and only bends what it finds: nothing has to be put back there. What the clock never
## touches (glow, SSR) is remembered and restored. Built by CastleDressing._k_daylight; the reflection probe is a child with the meta "floor".
##
## To give another floor a mood: fill in its line in MOODS (any property of Environment; "day" by daylight, "night" over it after dark).

const ROOM := Rect2(-12.0, -96.5, 24.0, 24.0)
const FLOORS := [24.0, 35.0, 46.0, 57.0, 77.0]   # where each floor begins, and where the last one ends
const MOODS := [
	{},   # K1: cold and low
	{},   # K2: amber
	{},   # K3: candle-gold
	{     # K4: blue day against gold fire
		"day": {
			&"tonemap_exposure": 1.06, &"adjustment_contrast": 1.17, &"adjustment_saturation": 1.0, &"adjustment_brightness": 1.0,
			&"ambient_light_energy": 0.26, &"ambient_light_color": Color(0.42, 0.53, 0.82),
			&"fog_density": 0.001, &"fog_light_color": Color(0.10, 0.13, 0.20), &"fog_light_energy": 0.5,
			&"volumetric_fog_density": 0.005, &"volumetric_fog_albedo": Color(0.45, 0.45, 0.50),
			&"ssao_intensity": 1.7, &"glow_intensity": 0.75, &"glow_strength": 1.0, &"glow_bloom": 0.02,
			&"ssr_enabled": true,
		},
		"night": {
			&"tonemap_exposure": 1.24, &"adjustment_contrast": 1.09, &"ambient_light_energy": 0.30, &"ambient_light_color": Color(0.42, 0.42, 0.52),
			&"fog_light_color": Color(0.05, 0.045, 0.05), &"volumetric_fog_albedo": Color(0.42, 0.36, 0.32),
		},
	},
]
const EASE := 1.6   # seconds to settle into a floor

var _w := [0.0, 0.0, 0.0, 0.0]
var _base := {}    # what each setting would be without us
var _last := {}    # what we made of it
var _env: Environment
var _was := Vector3.INF
var _probes := {}
var _seen := -1.0


func _ready() -> void:
	process_priority = -10   # after day_night.gd (-20), before everything else
	for c in get_children():
		if c is ReflectionProbe:
			_probes[int(c.get_meta(&"floor", 3))] = c


func _exit_tree() -> void:
	_let_go()


## Which floor a point is on (-1: not in the keep).
static func floor_of(p: Vector3) -> int:
	if ROOM.has_point(Vector2(p.x, p.z)):
		for i in 4:
			if p.y >= FLOORS[i] - 0.4 and p.y < FLOORS[i + 1] - 0.4:
				return i
	return -1


func _process(dt: float) -> void:
	var cam := get_viewport().get_camera_3d()
	if cam == null or DisplayServer.get_name() == "headless":
		return
	var p := to_local(cam.global_position)
	var at := floor_of(p)
	var jump := p.distance_to(_was) > 6.0   # carried there (a shrine, a new game): no slow change
	_was = p
	var any := 0.0
	for i in 4:
		_w[i] = float(i == at) if jump else move_toward(_w[i], float(i == at), dt / EASE)
		any = maxf(any, _w[i])
	var env := get_world_3d().environment
	if env != _env:
		_let_go()
		_env = env
	if env and any > 0.0:
		_bend(env)
	elif not _last.is_empty():
		_let_go()
	# The reflections are taken anew when the light has changed enough to see.
	var probe := _probes.get(at) as ReflectionProbe
	if "probe" in OS.get_environment("KEEP_OFF"): at = -1   # TEST
	for i: int in _probes:
		(_probes[i] as ReflectionProbe).visible = i == at
	if probe:
		var now := snappedf(DayNight.night, 0.2) + (10.0 * at) + snappedf(float(get_meta(&"sun", 0.0)), 0.125) * 100.0
		if now != _seen:
			_seen = now
			probe.position.y += 0.001 if int(Time.get_ticks_msec()) % 2 == 0 else -0.001


func _bend(env: Environment) -> void:
	var want := {}
	for i in 4:
		if _w[i] <= 0.0 or (MOODS[i] as Dictionary).is_empty():
			continue
		var day: Dictionary = MOODS[i].day
		var night: Dictionary = MOODS[i].get("night", {})
		for k: StringName in day:
			var v: Variant = day[k]
			if night.has(k):
				v = lerp(v, night[k], DayNight.night)
			want[k] = [v, _w[i]]
	if "ssr" in OS.get_environment("KEEP_OFF"): want.erase(&"ssr_enabled")   # TEST
	for k: StringName in want:
		var now: Variant = env.get(k)
		if not _last.has(k) or now != _last[k]:
			_base[k] = now
		var w: float = smoothstep(0.0, 1.0, want[k][1])
		env.set(k, want[k][0] if want[k][0] is bool and w > 0.02 else (_base[k] if want[k][0] is bool else lerp(_base[k], want[k][0], w)))
		_last[k] = env.get(k)
	for k: StringName in _last.keys():
		if not want.has(k):
			if env.get(k) == _last[k]:
				env.set(k, _base[k])
			_last.erase(k)


func _let_go() -> void:
	if _env:
		for k: StringName in _last:
			if _env.get(k) == _last[k]:
				_env.set(k, _base[k])
	_last.clear()
	_base.clear()
