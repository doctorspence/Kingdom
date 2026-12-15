extends Node3D
## Weather of the witch-hunter zone: a flat, overcast Van Helsing sky and rain that comes and
## goes. Works on the environment and moon light the zone scene already has, at runtime.
## Press F8 to flip the rain by hand, F10 to step through night, dusk and day.

const ZONE := preload("res://levels/witch_hunter/witch_hunter_zone.gd")
const DRY_TIME := Vector2(50.0, 100.0)    # seconds of dry weather, min and max
const RAIN_TIME := Vector2(40.0, 80.0)
const FADE := 0.12                         # rain strength change per second

var raining := false
var time_name := "night"
const TIMES := {
	"night": {"amb": Color(0.36, 0.46, 0.61), "ambient": 1.35, "fog": Color(0.19, 0.25, 0.38), "exposure": 1.1,
		"zenith": Color(0.045, 0.038, 0.115), "horizon": Color(0.21, 0.23, 0.38),
		"cloud_dark": Color(0.065, 0.067, 0.15), "cloud_light": Color(0.32, 0.34, 0.56),
		"moon_col": Color(0.59, 0.81, 1.0), "moon": 0.86, "pitch": -28.0},
	"dusk": {"amb": Color(0.50, 0.46, 0.48), "ambient": 1.5, "fog": Color(0.36, 0.30, 0.30), "exposure": 1.1,
		"zenith": Color(0.11, 0.11, 0.14), "horizon": Color(0.48, 0.34, 0.30),
		"cloud_dark": Color(0.13, 0.11, 0.13), "cloud_light": Color(0.55, 0.38, 0.32),
		"moon_col": Color(1.0, 0.62, 0.40), "moon": 1.0, "pitch": -9.0},
	"day": {"amb": Color(0.64, 0.65, 0.66), "ambient": 2.9, "fog": Color(0.46, 0.49, 0.51), "exposure": 1.2,
		"zenith": Color(0.30, 0.33, 0.37), "horizon": Color(0.52, 0.56, 0.59),
		"cloud_dark": Color(0.26, 0.29, 0.33), "cloud_light": Color(0.66, 0.70, 0.73),
		"moon_col": Color(0.90, 0.90, 0.88), "moon": 2.0, "pitch": -50.0},
}
var strength := 0.0                        # 0 dry .. 1 full rain
var hold := false                          # tests: stop the automatic on/off cycle
var _left := 25.0
var _rng := RandomNumberGenerator.new()
var _env: Environment
var _sky: ShaderMaterial
var _moon: DirectionalLight3D
var _base := {}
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
	_rng.seed = 4242
	_rain = _make_rain()
	add_child(_rain)
	_mist = _make_mist()
	add_child(_mist)
	_sound = _make_loop("res://assets/audio/ambience/Dark_Rainy_Night.ogg")
	_wind = _make_loop("res://assets/audio/ambience/wind_loop.ogg")
	_find.call_deferred()


func _find() -> void:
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
	set_time("night")


## Time of day: "night", "dusk" or "day". All of them stay overcast; F10 steps through them.
func set_time(name: String) -> void:
	if _env == null:
		return
	var t: Dictionary = TIMES.get(name, TIMES["night"])
	time_name = name
	_env.ambient_light_color = t["amb"]
	_env.ambient_light_energy = t["ambient"]
	_env.fog_light_color = t["fog"]
	_env.fog_sky_affect = 0.6
	_env.tonemap_exposure = t["exposure"]
	_env.adjustment_enabled = true
	_env.adjustment_saturation = 0.94 if name == "night" else 0.78
	if _sky:
		_sky.set_shader_parameter("night", name == "night")
		for key in ["zenith", "horizon", "cloud_dark", "cloud_light"]:
			_sky.set_shader_parameter(key, t[key])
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
	if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_F8:
		raining = not raining
		_left = _span()
	elif event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_F10:
		var names := TIMES.keys()
		set_time(names[(names.find(time_name) + 1) % names.size()])


func _span() -> float:
	var window := RAIN_TIME if raining else DRY_TIME
	return _rng.randf_range(window.x, window.y)


func _process(delta: float) -> void:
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
	var falling := strength * (1.0 - _cover)
	_rain.emitting = falling > 0.02
	_rain.amount_ratio = clampf(falling, 0.05, 1.0)
	_mist.emitting = falling > 0.3
	# Rain is heard everywhere it falls, muffled under a roof; a low wind always blows.
	_sound.volume_db = linear_to_db(maxf(strength * (1.0 - 0.6 * _cover), 0.0001)) - 4.0
	_wind.volume_db = linear_to_db(0.35 + 0.35 * strength) - 10.0 - 6.0 * _cover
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
