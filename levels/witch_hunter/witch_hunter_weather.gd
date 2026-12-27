extends Node3D
## Weather of the witch-hunter zone: a flat, overcast Van Helsing sky and rain that comes and
## goes. Works on the environment and moon light the zone scene already has, at runtime.
## Press F8 to flip the rain by hand, F10 (the host) to step through night, sunrise and sunset.
##
## The valley's clock (owner, 2026-12-25: "mostly night", the day only a sunrise and a sunset, always dark
## and cloudy, never really light). It is the same 48-minute clock as the other zones' (DayNight), saved
## with the world, but here the day is a third of it: 8 minutes of sunrise that turn straight into 8 of
## sunset, then 32 of night. The sun itself never shows. The host runs it and tells everyone else.

const ZONE := preload("res://levels/witch_hunter/witch_hunter_zone.gd")
const DRY_TIME := Vector2(50.0, 100.0)    # seconds of dry weather, min and max
const RAIN_TIME := Vector2(40.0, 80.0)
const FADE := 0.12                         # rain strength change per second

## In the open world: the valley's ground (vale.gd sets it). Then this is not the map's only sky: it follows the
## world's clock and eases its own light, haze and sky over the world's as you walk in (_blend).
var zone: ZoneTerrain
## How far the camera is in the valley, 0..1: from 35 m outside its edge to 20 m inside.
var share := 1.0
const ENV := "res://levels/witch_hunter/vale_env.tres"
## Everything DayNight sets every frame (blended over what it just set) ...
const DAILY := ["ambient_light_color", "ambient_light_energy", "ambient_light_sky_contribution", "fog_light_color",
	"fog_light_energy", "fog_density", "fog_height_density", "volumetric_fog_albedo", "volumetric_fog_anisotropy",
	"volumetric_fog_density", "volumetric_fog_ambient_inject", "adjustment_brightness", "adjustment_contrast",
	"adjustment_saturation", "ssao_intensity", "tonemap_exposure"]
## ... and what it leaves alone (blended over the values found at the start).
const FIXED := ["fog_height", "fog_sky_affect", "tonemap_white", "glow_intensity", "glow_strength", "glow_bloom",
	"glow_hdr_threshold", "ssil_intensity"]
## The open world's colours are worked out by another curve (AgX) than the test walk's (filmic), which comes out
## darker: this makes up for it.
const VALE_EXPOSURE := 1.35
var _day: DayNight
var _world_env: Environment
var _world_fixed := {}
var _world_sky: Sky

var raining := false
var time_name := "night"  # the nearest of the three looks
## 1 in full night, down to LIGHTEST at the height of sunrise and sunset.
var night_amount := 1.0
const LIGHTEST := 0.25
const DAY_SECONDS := 48.0 * 60.0
## The clock when a new world starts here (tests too): deep night.
const START := 0.6
## The looks through the 48 minutes, eased from one to the next.
const CLOCK := [[0.0, "night"], [0.06, "sunrise"], [0.13, "sunrise"], [0.20, "sunset"], [0.27, "sunset"], [0.333, "night"], [1.0, "night"]]
const JUMP := {"night": START, "sunrise": 0.095, "sunset": 0.235}
var time := START
var _shown := -1.0
var _sync_left := 0.0
var _other_rain := false                   # the other zones' weather, kept for the save
const TIMES := {
	"night": {"amb": Color(0.42, 0.47, 0.53), "ambient": 1.35, "fog": Color(0.25, 0.28, 0.31), "exposure": 1.1,
		"zenith": Color(0.045, 0.055, 0.072), "horizon": Color(0.20, 0.225, 0.255),
		"cloud_dark": Color(0.06, 0.07, 0.088), "cloud_light": Color(0.27, 0.30, 0.34),
		"moon_col": Color(0.62, 0.70, 0.80), "moon": 0.6, "pitch": -28.0},
	"sunrise": {"amb": Color(0.45, 0.46, 0.50), "ambient": 1.7, "fog": Color(0.335, 0.30, 0.275), "exposure": 1.1,
		"zenith": Color(0.075, 0.082, 0.100), "horizon": Color(0.44, 0.345, 0.27),
		"cloud_dark": Color(0.085, 0.088, 0.102), "cloud_light": Color(0.41, 0.355, 0.32),
		"moon_col": Color(0.66, 0.66, 0.72), "moon": 0.5, "pitch": -28.0},
	"sunset": {"amb": Color(0.47, 0.43, 0.46), "ambient": 1.5, "fog": Color(0.30, 0.255, 0.26), "exposure": 1.1,
		"zenith": Color(0.070, 0.066, 0.088), "horizon": Color(0.37, 0.225, 0.19),
		"cloud_dark": Color(0.088, 0.072, 0.086), "cloud_light": Color(0.36, 0.26, 0.245),
		"moon_col": Color(0.70, 0.60, 0.62), "moon": 0.45, "pitch": -28.0},
}
var strength := 0.0                        # 0 dry .. 1 full rain
var hold := false                          # tests: stop the automatic on/off cycle
var _left := 25.0
var _rng := RandomNumberGenerator.new()
var _env: Environment
var _sky: ShaderMaterial
var _moon: DirectionalLight3D
var _base := {}
var _moon_smear := Color(0.60, 0.68, 0.80)
var _rain: GPUParticles3D
var _mist: GPUParticles3D
var _sheltered := false
var _flash := 0.0
var _flash_wait := 20.0
var _sound: AudioStreamPlayer
var _wind: AudioStreamPlayer
var _shelter_timer := 0.0
var _cover := 0.0


func _ready() -> void:
	if zone:
		process_priority = -19  # right after DayNight, before everything that reads the night
		share = 0.0
	else:
		add_to_group(&"zone_clock")
	_rng.seed = 4242
	_rain = _make_rain()
	add_child(_rain)
	_mist = _make_mist()
	add_child(_mist)
	_sound = _make_loop("res://assets/audio/ambience/Dark_Rainy_Night.ogg")
	_wind = _make_loop("res://assets/audio/ambience/wind_loop.ogg")
	_find.call_deferred()


func _find() -> void:
	if zone:
		add_child(GroundFog.over(zone))  # the fog that rolls over the ground, as in the other zones
		_join_world()
		return
	# The environment actually in use (the scene can hold extra, unused ones).
	_env = get_world_3d().environment
	var root := get_tree().current_scene if get_tree().current_scene else get_parent()
	for node in root.find_children("*", "DirectionalLight3D", true, false):
		if node.name == "Sun" or _moon == null:
			_moon = node
	if _env == null:
		return
	if _env.sky and _env.sky.sky_material is ShaderMaterial:
		_sky = _env.sky.sky_material
		var smear: Variant = _sky.get_shader_parameter("moon_color")
		if smear is Color:
			_moon_smear = smear
	_show_time()


## The open world: a copy of the valley's own environment and moon to work on, and the world's to blend them into.
func _join_world() -> void:
	_day = get_tree().get_first_node_in_group(&"day_night") as DayNight
	if _day == null or _day._env == null:
		return
	_world_env = _day._env
	_world_sky = _world_env.sky
	for key: String in FIXED:
		_world_fixed[key] = _world_env.get(key)
	_env = (load(ENV) as Environment).duplicate(true)
	_env.fog_height += zone.global_position.y
	_env.ambient_light_sky_contribution = 0.0  # its light is one even colour
	_env.ssao_intensity = 0.0
	_env.ssil_intensity = 0.0
	_sky = _env.sky.sky_material as ShaderMaterial
	_moon_smear = _sky.get_shader_parameter("moon_color")
	_moon = DirectionalLight3D.new()
	_moon.basis = Basis.from_euler(Vector3(deg_to_rad(-28.0), deg_to_rad(40.0), 0.0))
	add_child(_moon)
	_moon.visible = false
	var r := zone.rect()
	DayNight.vale_square = Rect2(r.position + Vector2(zone.global_position.x, zone.global_position.z), r.size)
	_show_time()
	DayNight.vale_night = night_amount


func _exit_tree() -> void:
	if zone == null:
		return
	DayNight.vale_night = -1.0
	DayNight.away = 0.0
	if _world_env:  # (let go only when everyone is far away: put back what DayNight doesn't set)
		_world_env.sky = _world_sky
		for key: String in FIXED:
			_world_env.set(key, _world_fixed[key])


## Ease the valley's light, haze and sky over the open world's (DayNight has just set those for this frame).
func _blend() -> void:
	DayNight.vale_night = night_amount
	var cam := get_viewport().get_camera_3d()
	if cam:
		var l := zone.to_local(cam.global_position)
		share = smoothstep(35.0, -20.0, zone.outside(l.x, l.z))
	DayNight.away = share
	for key: String in DAILY:
		if share > 0.0:
			_world_env.set(key, lerp(_world_env.get(key), _env.get(key), share))
	for key: String in FIXED:
		_world_env.set(key, lerp(_world_fixed[key], _env.get(key), share))
	# The skies can't be mixed: the haze covers the sky completely at the moment they change over.
	_world_env.tonemap_exposure *= lerpf(1.0, VALE_EXPOSURE, share)
	_world_env.sky = _env.sky if share > 0.5 else _world_sky
	_world_env.fog_sky_affect = lerpf(_world_env.fog_sky_affect, 1.0, smoothstep(0.0, 1.0, 1.0 - absf(share * 2.0 - 1.0)))
	if share <= 0.0:
		return
	DayNight.night = lerpf(DayNight.open_night, night_amount, share)
	var sun := _day.sun
	if sun:
		sun.light_energy = lerpf(sun.light_energy, _moon.light_energy, share)
		sun.light_color = sun.light_color.lerp(_moon.light_color, share)
		sun.quaternion = sun.quaternion.slerp(_moon.quaternion, share)
		sun.shadow_enabled = sun.shadow_enabled if share < 0.5 else true


## Jump the clock to a look: "night", "sunrise" or "sunset" (F10 and the tests).
func set_time(look: String) -> void:
	time = JUMP.get(look, START)
	if _day:
		_day.set_time(time)
		_show_time()
		return
	_show_time()
	_tell_friends()


## The save's time (game_session.gd): the same number every zone uses.
func to_dict() -> Dictionary:
	return {"time": time, "raining": _other_rain}


func load_dict(d: Dictionary) -> void:
	time = fposmod(float(d.get("time", START)), 1.0)
	_other_rain = bool(d.get("raining", false))
	if _day:
		_day.load_dict(d)
	_show_time()


func _run_clock(delta: float) -> void:
	if zone:
		if _day:
			time = _day.time  # one clock for the whole world
		if absf(time - _shown) > 0.0004:
			_show_time()
		return
	time = fmod(time + delta / DAY_SECONDS, 1.0)
	if absf(time - _shown) > 0.0004:  # about once a second
		_show_time()
	if multiplayer.is_server():
		_sync_left -= delta
		if _sync_left <= 0.0:
			_tell_friends()


func _tell_friends() -> void:
	_sync_left = 10.0
	if multiplayer.has_multiplayer_peer() and multiplayer.is_server() and not multiplayer.get_peers().is_empty():
		_net_time.rpc(time)


@rpc("authority", "call_remote", "unreliable_ordered")
func _net_time(t: float) -> void:
	time = t


## The sky, haze and light for the clock's time.
func _show_time() -> void:
	if _env == null:
		return
	_shown = time
	var i := 0
	while i < CLOCK.size() - 2 and time >= float(CLOCK[i + 1][0]):
		i += 1
	var k := smoothstep(float(CLOCK[i][0]), float(CLOCK[i + 1][0]), time)
	var from: String = CLOCK[i][1]
	var to: String = CLOCK[i + 1][1]
	time_name = from if k < 0.5 else to
	night_amount = lerpf(1.0 if from == "night" else LIGHTEST, 1.0 if to == "night" else LIGHTEST, k)
	var t := {}
	for key: String in TIMES[from]:
		t[key] = lerp(TIMES[from][key], TIMES[to][key], k)
	_env.ambient_light_color = t["amb"]
	_env.ambient_light_energy = t["ambient"]
	_env.fog_light_color = t["fog"]
	_env.fog_sky_affect = 0.6
	_env.tonemap_exposure = t["exposure"]
	_env.adjustment_enabled = true
	_env.adjustment_saturation = 0.78
	if _sky:
		for key in ["zenith", "horizon", "cloud_dark", "cloud_light"]:
			_sky.set_shader_parameter(key, t[key])
		# The moon's faint smear behind the clouds goes with the night; the sun never gets one.
		_sky.set_shader_parameter("moon_color", _moon_smear * smoothstep(0.5, 1.0, night_amount))
	# Far mountains: darker shades of the horizon haze, nearest layer darkest.
	for hill in get_tree().get_nodes_in_group(&"far_hills"):
		var mat := (hill as MeshInstance3D).material_override as StandardMaterial3D
		if mat:
			var layer := int(hill.get_meta(&"layer", 0))
			var c: Color = t["horizon"]
			mat.albedo_color = c.darkened(0.62 - layer * 0.16).lerp(Color(0.05, 0.06, 0.08), 0.15)
	if _moon:
		_moon.light_color = t["moon_col"]
		_moon.light_energy = t["moon"]
		_moon.rotation_degrees.x = t["pitch"]
	_base = {
		"ambient": t["ambient"],
		"fog": _env.fog_density if _base.is_empty() else _base["fog"],
		"moon": t["moon"],
		"exposure": t["exposure"],
	}


func _unhandled_key_input(event: InputEvent) -> void:
	if zone:
		return  # (the open world has its own test keys)
	if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_F8:
		raining = not raining
		_left = _span()
	elif event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_F10 and multiplayer.is_server():
		var names := TIMES.keys()
		set_time(names[(names.find(time_name) + 1) % names.size()])


func _span() -> float:
	var window := RAIN_TIME if raining else DRY_TIME
	return _rng.randf_range(window.x, window.y)


func _process(delta: float) -> void:
	_run_clock(delta)
	_left -= delta
	if _left <= 0.0 and not hold:
		raining = not raining
		_left = _span()
	strength = move_toward(strength, 1.0 if raining else 0.0, FADE * delta)
	var camera := get_viewport().get_camera_3d()
	if camera:
		_rain.global_position = camera.global_position + Vector3(0, 9, 0)
		_mist.global_position = camera.global_position + Vector3(0, 0.5, 0)
	# Under a roof (inside a building footprint) the rain stops falling around the camera.
	_shelter_timer -= delta
	if _shelter_timer <= 0.0 and camera:
		_shelter_timer = 0.25
		_sheltered = _inside_building(camera.global_position)
	_cover = move_toward(_cover, 1.0 if _sheltered else 0.0, delta * 2.5)
	var falling := strength * (1.0 - _cover) * smoothstep(0.3, 0.8, share)
	_rain.emitting = falling > 0.02
	_rain.amount_ratio = clampf(falling, 0.05, 1.0)
	_mist.emitting = falling > 0.3
	# Rain is heard everywhere it falls, muffled under a roof; a low wind always blows.
	_sound.volume_db = linear_to_db(maxf(strength * (1.0 - 0.6 * _cover) * share, 0.0001)) - 4.0
	_wind.volume_db = linear_to_db(maxf((0.35 + 0.35 * strength) * share, 0.0001)) - 10.0 - 6.0 * _cover
	if _env == null or _base.is_empty():
		return
	var s := smoothstep(0.0, 1.0, strength)
	if _sky:
		_sky.set_shader_parameter("storm", s)
	# Now and then in heavy rain: a far lightning flash (two quick pulses), no bolt.
	_flash_wait -= delta
	if _flash_wait <= 0.0:
		_flash_wait = _rng.randf_range(18.0, 45.0)
		if strength > 0.8:
			_flash = 0.45
	_flash = maxf(_flash - delta, 0.0)
	var pulse := 0.0
	if _flash > 0.0:
		var t := 0.45 - _flash
		pulse = maxf(1.0 - absf(t - 0.05) / 0.05, 0.0) + 0.7 * maxf(1.0 - absf(t - 0.25) / 0.08, 0.0)
	_env.ambient_light_energy = _base["ambient"] * (1.0 - 0.28 * s) + pulse * 1.6
	_env.fog_density = _base["fog"] + 0.006 * s
	_env.tonemap_exposure = _base["exposure"] * (1.0 - 0.1 * s)
	if _moon:
		_moon.light_energy = _base["moon"] * (1.0 - 0.7 * s)
	if zone and _world_env:
		_blend()


func _make_loop(path: String) -> AudioStreamPlayer:
	var player := AudioStreamPlayer.new()
	var stream := load(path)
	if stream is AudioStreamOggVorbis:
		stream = stream.duplicate()
		stream.loop = true
	player.stream = stream
	player.bus = &"Ambience" if AudioServer.get_bus_index(&"Ambience") >= 0 else &"Master"
	player.volume_db = -60.0
	player.autoplay = true
	add_child(player)
	return player


func _inside_building(p: Vector3) -> bool:
	if zone:
		p = zone.to_local(p)  # (the footprints are in the valley's own metres)
	for k: Array in ZONE.no_grass:
		var l: Vector3 = (k[0] as Transform3D) * Vector3(p.x, 0.0, p.z)
		if absf(l.x) < k[1] and absf(l.z) < k[2]:
			return true
	return false


func _make_rain() -> GPUParticles3D:
	var p := GPUParticles3D.new()
	p.name = "Rain"
	p.amount = 3200
	p.lifetime = 0.9
	p.visibility_aabb = AABB(Vector3(-24, -14, -24), Vector3(48, 28, 48))
	p.local_coords = false
	p.emitting = false
	var m := ParticleProcessMaterial.new()
	m.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	m.emission_box_extents = Vector3(22, 0.5, 22)
	m.direction = Vector3(0.12, -1, 0.05)
	m.spread = 2.0
	m.initial_velocity_min = 24.0
	m.initial_velocity_max = 30.0
	m.gravity = Vector3(0, -6, 0)
	p.process_material = m
	var quad := QuadMesh.new()
	quad.size = Vector2(0.02, 0.9)
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.albedo_color = Color(0.62, 0.70, 0.78, 0.34)
	# Drops right in front of the lens would read as giant streaks.
	mat.distance_fade_mode = BaseMaterial3D.DISTANCE_FADE_PIXEL_ALPHA
	mat.distance_fade_min_distance = 1.5
	mat.distance_fade_max_distance = 5.0
	mat.billboard_mode = BaseMaterial3D.BILLBOARD_FIXED_Y
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mat.disable_receive_shadows = true
	quad.material = mat
	p.draw_pass_1 = quad
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return p


# Splash haze at ground level around the player while it pours.
func _make_mist() -> GPUParticles3D:
	var p := GPUParticles3D.new()
	p.name = "RainMist"
	p.amount = 90
	p.lifetime = 3.0
	p.visibility_aabb = AABB(Vector3(-20, -3, -20), Vector3(40, 6, 40))
	p.local_coords = false
	p.emitting = false
	var m := ParticleProcessMaterial.new()
	m.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	m.emission_box_extents = Vector3(16, 0.3, 16)
	m.direction = Vector3(1, 0, 0.3)
	m.spread = 25.0
	m.initial_velocity_min = 0.3
	m.initial_velocity_max = 0.8
	m.gravity = Vector3.ZERO
	m.scale_min = 4.0
	m.scale_max = 7.0
	p.process_material = m
	var quad := QuadMesh.new()
	quad.size = Vector2(1, 1)
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	var soft := GradientTexture2D.new()
	soft.fill = GradientTexture2D.FILL_RADIAL
	soft.fill_from = Vector2(0.5, 0.5)
	soft.fill_to = Vector2(1.0, 0.5)
	soft.gradient = Gradient.new()
	soft.gradient.colors = PackedColorArray([Color(1, 1, 1, 1), Color(1, 1, 1, 0)])
	mat.albedo_texture = soft
	mat.albedo_color = Color(0.42, 0.47, 0.52, 0.09)
	mat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	mat.disable_receive_shadows = true
	quad.material = mat
	p.draw_pass_1 = quad
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return p
