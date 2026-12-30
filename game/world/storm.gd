class_name Storm
extends Node3D
## Thunderstorms: whenever it rains (DayNight.rain_amount), a low, dark cloud deck closes
## over the sky, lightning flashes now and then, and the thunder follows a few seconds
## later, later and deeper the further away the strike was (sound covers about 343 m a
## second).
##
## Strikes are either sheet lightning (a flicker inside the clouds, often far away) or a
## bolt you can see come down within a few hundred metres. Each flash lights the world
## (DayNight._apply reads `flash`), the clouds around the strike and a cold light from
## its direction. Underground you hear only a dull rumble and see nothing.
##
## The thunder is made here in code (no sound files): a sharp crack and rolling rumble
## for near strikes, rumble alone for far ones. It is built on a worker thread when the
## storm is first made, so it never stalls a frame.
##
## Each player's strikes are their own (the rain itself is shared by the host).

## Seconds between strikes in a full storm (min, max). Lighter rain waits longer.
@export var strike_gap := Vector2(7.0, 24.0)
## Share of strikes that are bolts you can see (the rest flicker inside the clouds).
@export_range(0.0, 1.0) var bolt_chance := 0.4
const SPEED_OF_SOUND := 343.0
const CLOUD_HEIGHT := 170.0  ## above the camera
const MIX_RATE := 22050

## How bright the lightning is right now, 0..1 (read by DayNight._apply).
var flash := 0.0
## Strikes so far and thunder claps heard (for the checks).
var strikes := 0
var claps := 0

var day_night: DayNight
var _rng := RandomNumberGenerator.new()
var _wait := 8.0
var _t := 0.0  ## seconds since the last strike
var _pulses: Array[Vector3] = []  ## (start, peak, decay) of each flicker in the current strike
var _dir := Vector3.FORWARD  ## toward the last strike, flat
var _strike_xz := Vector2.ZERO
var _pending: Array = []  ## [seconds left, distance] of thunder on its way
var _clouds: MeshInstance3D
var _cloud_mat: ShaderMaterial
var _bolt: MeshInstance3D
var _bolt_mat: ShaderMaterial
var _light: DirectionalLight3D
var _players: Array[AudioStreamPlayer3D] = []
var _next_player := 0
var _sounds_near: Array[AudioStreamWAV] = []
var _sounds_far: Array[AudioStreamWAV] = []
var _task := -1
var _made: Array = []  ## filled by the worker: [near sounds, far sounds]


func _ready() -> void:
	_rng.randomize()
	_wait = _rng.randf_range(3.0, 8.0)
	if DisplayServer.get_name() == "headless":
		return  # the checks drive strikes by hand; no pictures or sound needed
	_build_clouds()
	_build_bolt()
	_light = DirectionalLight3D.new()
	_light.name = "LightningLight"
	_light.light_color = Color(0.78, 0.84, 1.0)
	_light.light_energy = 0.0
	_light.shadow_enabled = false
	_light.visible = false
	add_child(_light)
	for i in 3:
		var p := AudioStreamPlayer3D.new()
		p.name = "Thunder%d" % i
		p.bus = &"Ambience"
		p.attenuation_model = AudioStreamPlayer3D.ATTENUATION_DISABLED
		p.panning_strength = 0.6
		p.doppler_tracking = AudioStreamPlayer3D.DOPPLER_TRACKING_DISABLED
		add_child(p)
		_players.append(p)
	_task = WorkerThreadPool.add_task(_make_sounds)


func _exit_tree() -> void:
	if _task != -1:
		WorkerThreadPool.wait_for_task_completion(_task)
		_task = -1


func _process(delta: float) -> void:
	if _task != -1 and WorkerThreadPool.is_task_completed(_task):
		WorkerThreadPool.wait_for_task_completion(_task)
		_task = -1
		if _made.size() == 2:
			_sounds_near.assign(_made[0])
			_sounds_far.assign(_made[1])
	var rain := day_night.rain_amount if day_night else 0.0
	var cave := DayNight.cave
	# Next strike: only in real rain, more often the heavier it falls.
	if rain > 0.45:
		_wait -= delta * rain
		if _wait <= 0.0:
			_wait = _rng.randf_range(strike_gap.x, strike_gap.y)
			strike(_rng.randf() < bolt_chance)
	_t += delta
	flash = 0.0
	for p: Vector3 in _pulses:
		if _t >= p.x:
			flash = maxf(flash, p.y * exp(-(_t - p.x) * p.z))
	if _t > 3.0:
		_pulses.clear()
	# Thunder on its way.
	for i in range(_pending.size() - 1, -1, -1):
		_pending[i][0] -= delta
		if _pending[i][0] <= 0.0:
			_thunder(_pending[i][1], cave)
			_pending.remove_at(i)
	var cam := get_viewport().get_camera_3d()
	var shown := flash * (1.0 - cave)
	if _light:
		_light.visible = shown > 0.01
		_light.light_energy = shown * 2.2
		if _light.visible:
			_light.look_at_from_position(Vector3.ZERO, -_dir + Vector3.DOWN * 0.8)
	if _bolt:
		_bolt.visible = _bolt.visible and shown > 0.02
		_bolt_mat.set_shader_parameter("amount", sqrt(shown) * lerpf(1.8, 1.0, DayNight.night))
	if _clouds and cam:
		_clouds.global_position = cam.global_position
		_clouds.visible = rain > 0.01 and cave < 0.99
		var night := DayNight.night
		_cloud_mat.set_shader_parameter("cover", smoothstep(0.0, 0.8, rain))
		_cloud_mat.set_shader_parameter("dark_col", Color(0.15, 0.16, 0.19).lerp(Color(0.018, 0.022, 0.032), night))
		_cloud_mat.set_shader_parameter("lit_col", Color(0.34, 0.36, 0.4).lerp(Color(0.04, 0.05, 0.07), night))
		_cloud_mat.set_shader_parameter("flash", shown)
		_cloud_mat.set_shader_parameter("flash_xz", _strike_xz)
		var sky := day_night.get(&"_sky") as ProceduralSkyMaterial if day_night else null
		if sky:
			_cloud_mat.set_shader_parameter("haze_col", sky.sky_horizon_color)


## Lightning now: a bolt you can see come down, or a flicker in the clouds.
## toward: a flat direction to strike in (pictures and checks), or zero for anywhere.
func strike(bolt: bool, toward := Vector3.ZERO, dist := 0.0) -> void:
	strikes += 1
	var cam := get_viewport().get_camera_3d()
	var here := cam.global_position if cam else Vector3.ZERO
	var ang := _rng.randf() * TAU
	_dir = Vector3(cos(ang), 0.0, sin(ang)) if toward == Vector3.ZERO else Vector3(toward.x, 0.0, toward.z).normalized()
	# Bolts stay inside what the camera can draw (far plane 600 m); sheet lightning can be miles off.
	if dist <= 0.0:
		dist = _rng.randf_range(180.0, 520.0) if bolt else _rng.randf_range(400.0, 4000.0)
	var at := here + _dir * dist
	var glow_at := here + _dir * minf(dist, 900.0)
	_strike_xz = Vector2(glow_at.x, glow_at.z)
	# Two to four flickers over half a second; near bolts are brightest.
	var peak := lerpf(1.0, 0.35, clampf((dist - 180.0) / 3800.0, 0.0, 1.0))
	if not bolt:
		peak *= 0.7
	_t = 0.0
	_pulses.clear()
	var start := 0.0
	for i in _rng.randi_range(2, 4):
		_pulses.append(Vector3(start, peak * _rng.randf_range(0.55, 1.0), _rng.randf_range(9.0, 16.0)))
		start += _rng.randf_range(0.06, 0.2)
	_pulses[0].y = peak
	flash = peak
	if bolt and _bolt and cam:
		_draw_bolt(at, cam)
	_pending.append([dist / SPEED_OF_SOUND, dist])


## Seconds until the thunder of strikes already seen arrives (for the checks).
func thunder_due() -> Array:
	return _pending.map(func(p: Array) -> float: return p[0])


func _thunder(dist: float, cave: float) -> void:
	claps += 1
	if _players.is_empty():
		return
	var near := dist < 700.0
	var pool := _sounds_near if near else _sounds_far
	if pool.is_empty():
		return
	var p := _players[_next_player]
	_next_player = (_next_player + 1) % _players.size()
	p.stream = pool[_rng.randi() % pool.size()]
	# Further: quieter and deeper. Underground: a dull, distant rumble.
	var k := clampf((dist - 180.0) / 3800.0, 0.0, 1.0)
	p.volume_db = lerpf(2.0, -14.0, k) - 12.0 * cave
	p.pitch_scale = lerpf(1.0, 0.72, k) * lerpf(1.0, 0.75, cave) * _rng.randf_range(0.93, 1.07)
	var cam := get_viewport().get_camera_3d()
	if cam:
		p.global_position = cam.global_position + _dir * 30.0 + Vector3.UP * 10.0
	p.play()


# ---- clouds -------------------------------------------------------------------

const CLOUD_SHADER := "
shader_type spatial;
render_mode unshaded, cull_front, depth_draw_never, fog_disabled, shadows_disabled;
uniform sampler2D noise_tex : repeat_enable, filter_linear;
uniform float cover = 0.0;
uniform float height = 170.0;
uniform vec3 dark_col : source_color = vec3(0.15, 0.16, 0.19);
uniform vec3 lit_col : source_color = vec3(0.34, 0.36, 0.4);
uniform vec3 haze_col : source_color = vec3(0.1);
uniform float flash = 0.0;
uniform vec2 flash_xz = vec2(0.0);
varying vec3 dir;
void vertex() { dir = VERTEX; }
void fragment() {
	// The dome follows the camera; each direction looks up at a flat cloud deck `height` above.
	vec3 d = normalize(dir);
	float up = max(d.y, 0.0);
	vec2 rel = d.xz / max(up, 0.03) * height;
	vec2 wxz = rel + CAMERA_POSITION_WORLD.xz;
	vec2 uv = wxz / 650.0 + vec2(TIME * 0.009, TIME * 0.0035);
	float n = texture(noise_tex, uv).r * 0.62 + texture(noise_tex, uv * 2.6 + 0.41).r * 0.38;
	float lo = mix(0.72, 0.18, cover);
	float c = smoothstep(lo, lo + 0.22, n);
	float thick = smoothstep(lo, lo + 0.55, n);
	// Thick cloud is dark underneath, the thin edges catch a little more light.
	vec3 col = mix(lit_col, dark_col, thick);
	// Lightning lights the cloud around the strike from inside, the thin parts most.
	float glow = flash * exp(-length(wxz - flash_xz) / 260.0);
	col += vec3(0.72, 0.78, 1.0) * (glow * (0.5 + 0.9 * (1.0 - thick)) + flash * 0.1);
	// Toward the horizon the deck thickens into one grey haze, the colour of the sky there.
	float haze = smoothstep(150.0, 1500.0, length(rel));
	col = mix(col, haze_col + vec3(0.72, 0.78, 1.0) * glow * 0.3, haze * 0.85);
	ALBEDO = col;
	ALPHA = clamp(mix(c, 1.0, haze) * 0.97 * cover * smoothstep(0.0, 0.06, d.y), 0.0, 1.0);
}
"


func _build_clouds() -> void:
	var noise := FastNoiseLite.new()
	noise.frequency = 0.01
	noise.fractal_octaves = 5
	noise.seed = 7177
	var tex := NoiseTexture2D.new()
	tex.noise = noise
	tex.seamless = true
	tex.width = 512
	tex.height = 512
	var sh := Shader.new()
	sh.code = CLOUD_SHADER
	_cloud_mat = ShaderMaterial.new()
	_cloud_mat.shader = sh
	_cloud_mat.set_shader_parameter("noise_tex", tex)
	_cloud_mat.set_shader_parameter("height", CLOUD_HEIGHT)
	# Just inside the camera's far plane (600 m), so all but the farthest hills sit in front of it.
	var dome := SphereMesh.new()
	dome.radius = 570.0
	dome.height = 1140.0
	dome.radial_segments = 48
	dome.rings = 24
	_clouds = MeshInstance3D.new()
	_clouds.name = "StormClouds"
	_clouds.mesh = dome
	_clouds.material_override = _cloud_mat
	_clouds.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_clouds.extra_cull_margin = 16384.0
	_clouds.visible = false
	add_child(_clouds)


# ---- the bolt -----------------------------------------------------------------

const BOLT_SHADER := "
shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, fog_disabled, shadows_disabled;
uniform float amount = 0.0;
varying float core;
void vertex() { core = UV.x; }
void fragment() {
	// Hot white core, cold blue edges.
	float edge = 1.0 - abs(core * 2.0 - 1.0);
	ALBEDO = mix(vec3(0.35, 0.45, 1.0), vec3(1.0), edge * edge) * amount * 6.0 * edge;
}
"


func _build_bolt() -> void:
	var sh := Shader.new()
	sh.code = BOLT_SHADER
	_bolt_mat = ShaderMaterial.new()
	_bolt_mat.shader = sh
	_bolt = MeshInstance3D.new()
	_bolt.name = "Bolt"
	_bolt.material_override = _bolt_mat
	_bolt.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_bolt.extra_cull_margin = 16384.0
	_bolt.visible = false
	add_child(_bolt)


## A jagged bolt from the cloud deck down to the ground at `at`, flat toward the camera.
func _draw_bolt(at: Vector3, cam: Camera3D) -> void:
	var top_y := cam.global_position.y + CLOUD_HEIGHT
	var zt := ZoneTerrain.at(get_tree(), at)
	var ground := zt.ground_y(at) if zt else cam.global_position.y - 20.0
	ground = minf(ground, top_y - 40.0)
	var view := (at - cam.global_position).normalized()
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var main := _jag(Vector3(at.x, top_y, at.z) + _flat(view) * _rng.randf_range(-40.0, 40.0), Vector3(at.x, ground - 2.0, at.z), 18, 14.0)
	_ribbon(st, main, view, 5.0, 1.8)
	# A few forks that die out partway down.
	for i in _rng.randi_range(2, 4):
		var from_i := _rng.randi_range(2, maxi(2, main.size() >> 1))
		var a: Vector3 = main[from_i]
		var fork_len := (top_y - ground) * _rng.randf_range(0.18, 0.4)
		var b := a + Vector3(_rng.randf_range(-0.7, 0.7) * fork_len, -fork_len, 0.0).rotated(Vector3.UP, _rng.randf() * TAU)
		_ribbon(st, _jag(a, b, 8, 7.0), view, 2.4, 0.2)
	_bolt.mesh = st.commit()
	_bolt.global_transform = Transform3D.IDENTITY
	_bolt.visible = true


func _flat(view: Vector3) -> Vector3:
	return view.cross(Vector3.UP).normalized()


func _jag(a: Vector3, b: Vector3, steps: int, wander: float) -> PackedVector3Array:
	var pts := PackedVector3Array()
	var side := Vector3(_rng.randf_range(-1, 1), 0, _rng.randf_range(-1, 1)).normalized()
	for i in steps + 1:
		var t := float(i) / steps
		var p := a.lerp(b, t)
		if i > 0 and i < steps:
			p += Vector3(_rng.randf_range(-wander, wander), _rng.randf_range(-wander, wander) * 0.3, _rng.randf_range(-wander, wander))
			p += side * sin(t * PI) * wander * 0.8
		pts.append(p)
	return pts


## A strip of quads along the points, widest at the top and narrowing to `end_w`, facing the camera.
func _ribbon(st: SurfaceTool, pts: PackedVector3Array, view: Vector3, w0: float, end_w: float) -> void:
	for i in pts.size() - 1:
		var a := pts[i]
		var b := pts[i + 1]
		var along := (b - a).normalized()
		var side := along.cross(view).normalized()
		var wa := lerpf(w0, end_w, float(i) / (pts.size() - 1)) * 0.5
		var wb := lerpf(w0, end_w, float(i + 1) / (pts.size() - 1)) * 0.5
		var q := [a - side * wa, a + side * wa, b + side * wb, b - side * wb]
		for k: int in [0, 1, 2, 0, 2, 3]:
			st.set_uv(Vector2(0.0 if k == 0 or k == 3 else 1.0, 0.0))
			st.add_vertex(q[k])


# ---- thunder ------------------------------------------------------------------

## Worker thread: two near claps (crack + rumble) and two far rumbles.
func _make_sounds() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 90210
	var near: Array[AudioStreamWAV] = []
	var far: Array[AudioStreamWAV] = []
	for i in 2:
		near.append(_thunder_wav(rng, true))
		far.append(_thunder_wav(rng, false))
	_made = [near, far]


static func _thunder_wav(rng: RandomNumberGenerator, near: bool) -> AudioStreamWAV:
	var secs := rng.randf_range(6.5, 8.5) if near else rng.randf_range(7.0, 9.5)
	var n := int(secs * MIX_RATE)
	var out := PackedFloat32Array()
	out.resize(n)
	# Rolling rumble: a handful of swells at random moments, each a fast rise and a slow fall.
	var swells: Array[Vector3] = []  # (start s, height, fall rate)
	var t0 := 0.0 if near else rng.randf_range(0.1, 0.5)
	for i in rng.randi_range(4, 7):
		swells.append(Vector3(t0, rng.randf_range(0.5, 1.0), rng.randf_range(0.9, 2.2)))
		t0 += rng.randf_range(0.25, 1.3)
	swells[0].y = 1.0
	var brown := 0.0
	var low := 0.0
	var low2 := 0.0
	var crack_lp := 0.0
	var wobble := 0.0
	var peak := 0.001
	for i in n:
		var t := float(i) / MIX_RATE
		var white := rng.randf() * 2.0 - 1.0
		# Deep rumble: brown noise, smoothed twice more so only the low end is left.
		brown = (brown + white * 0.06) * 0.996
		low += (brown - low) * 0.06
		low2 += (low - low2) * 0.08
		var env := 0.0
		for s: Vector3 in swells:
			if t >= s.x:
				var u := t - s.x
				env += s.y * (1.0 - exp(-u * 14.0)) * exp(-u * s.z)
		env *= 1.0 - smoothstep(secs - 1.2, secs, t)
		# Slow random loudness wobble: the roll of the thunder.
		if i % 400 == 0:
			wobble = lerpf(wobble, rng.randf_range(0.55, 1.0), 0.6)
		var v := low2 * env * wobble * 9.0
		if near:
			# The crack: bright noise that snaps on and is gone in a moment, with a few after-snaps.
			crack_lp += (white - crack_lp) * 0.35
			var c := 0.0
			for k in 3:
				var st := k * 0.085
				if t >= st:
					c += exp(-(t - st) * (30.0 + k * 10.0)) * (1.0 - 0.3 * k)
			v += (white - crack_lp * 0.6) * c * 0.9
		out[i] = v
		peak = maxf(peak, absf(v))
	var bytes := PackedByteArray()
	bytes.resize(n * 2)
	var g := 0.9 / peak
	for i in n:
		bytes.encode_s16(i * 2, int(clampf(out[i] * g, -1.0, 1.0) * 32767.0))
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = MIX_RATE
	wav.stereo = false
	wav.data = bytes
	return wav
