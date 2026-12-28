class_name GroundFog
extends MeshInstance3D
## Fog that rolls over the ground in layers (owner, 2026-12-27: "fog that you can see roll through on the ground
## in layers"; 2026-12-28: "make the fog way better"). One per zone. The shader (shaders/ground_fog.gdshader) walks
## along every line of sight through a heavy blanket that follows the land and pools in hollows, and thin veils above
## it on a faster wind, so the fog has depth and rounded tops instead of being flat sheets seen on edge. The round
## mist banks (mist.gd) stay as they were; the engine's own volume fog is too coarse to show layers.
##
## - It follows DayNight's clock, so everyone in a shared world sees the same fog.
## - Thicker at night and in rain, none underground or indoors (DayNight.indoor_boxes), thinner in building yards.
## - The sun or moon and the nearest fires light it, and it parts round you as you walk.
## - The map of the ground is read a few rows a frame, so a zone that loads as you walk doesn't hitch.

const SHADER := preload("res://game/world/shaders/ground_fog.gdshader")
const STEP := 2.5         ## metres between ground samples
const ROWS_MS := 1.5      ## time spent reading the ground each frame
const REACH := 130.0      ## how far from the camera it is drawn
const VALLEY := 12        ## the blurred land has this many times fewer samples
const PEAKS := 20.0       ## metres between the notes of how high the land is
## Wind (metres a second) for each layer, and the metres one tile of its noise covers (as in the shader). "churn" is how
## fast the billows turn over: the blanket's, then the veils'.
const WINDS := {
	"slide_low": [Vector2(0.75, 0.5), 30.0], "slide_high": [Vector2(1.6, 1.15), 44.0],
	"slide_bank": [Vector2(1.1, 0.75), 150.0], "churn": [Vector2(0.16, 0.24), 13.0],
}
## How much of the light one metre of the thickest fog stops.
const THICK_DAY := 0.085
const THICK_NIGHT := 0.1
## Its top, and the shade deep inside it.
const LIT_DAY := Color(0.56, 0.575, 0.57)
const SHADE_DAY := Color(0.35, 0.375, 0.38)
const LIT_NIGHT := Color(0.235, 0.315, 0.37)
const SHADE_NIGHT := Color(0.1, 0.15, 0.185)
const OWN_AIR := 0.75
## How much brighter it is towards the sun and the moon.
const GLOW_DAY := 0.1
const GLOW_NIGHT := 0.09
## The exposure these colours were chosen under: where the picture is exposed brighter (Blackthorn Vale) they are
## darkened to match, or the fog would glow white.
const EXPOSURE_DAY := 1.05
const EXPOSURE_NIGHT := 1.6
const IN_YARDS := 0.45
## Firelight in the fog: how many fires at once (as in the shader), how far off they still show, how strong.
const FIRES := 8
const FIRE_FAR := 75.0
const FIRE_GLOW := 0.05
const SEARCH_MS := 0.3    ## time spent each frame looking for fires

static var share := 1.0   ## the opening cinematic thins it with the rest of the mist
static var _noise: Texture2D
static var _billow: Texture3D

var terrain: ZoneTerrain
var _mat: ShaderMaterial
var _map: Image
var _texture: ImageTexture
var _valley: ImageTexture
var _peaks := {}
var _peak_cell := Vector2i.MAX
var _row := 0
var _rect: Rect2
var _boxes := 0
var _day_night: DayNight
var _fires: Array[OmniLight3D] = []
var _found: Array[OmniLight3D] = []
var _to_search: Array[Node] = []
var _near_fires: Array = []
var _wait := 0.0
var _wake := Vector3.INF


static func over(land: ZoneTerrain) -> GroundFog:
	var f := GroundFog.new()
	f.name = "GroundFog"
	f.terrain = land
	return f


func _ready() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	gi_mode = GeometryInstance3D.GI_MODE_DISABLED
	top_level = true
	custom_aabb = AABB(Vector3.ONE * -REACH, Vector3.ONE * REACH * 2.0)  # always in the picture, which it covers
	var quad := QuadMesh.new()
	quad.size = Vector2.ONE * 2.0
	mesh = quad
	visible = false
	_rect = terrain.rect()
	_map = Image.create(ceili(_rect.size.x / STEP) + 1, ceili(_rect.size.y / STEP) + 1, false, Image.FORMAT_RGF)
	_make_noise()
	_mat = ShaderMaterial.new()
	_mat.shader = SHADER
	_mat.set_shader_parameter(&"noise", _noise)
	_mat.set_shader_parameter(&"billow", _billow)
	_mat.set_shader_parameter(&"reach", REACH)
	material_override = _mat


## Noise that repeats without a seam, made once: flat for the big banks, solid for the billows.
static func _make_noise() -> void:
	if _noise:
		return
	var n := FastNoiseLite.new()
	n.seed = 31
	n.frequency = 0.022
	n.fractal_octaves = 3
	var t := NoiseTexture2D.new()
	t.width = 256
	t.height = 256
	t.seamless = true
	t.noise = n
	_noise = t
	var b := FastNoiseLite.new()
	b.seed = 57
	b.frequency = 0.055
	b.fractal_octaves = 3
	b.fractal_gain = 0.45
	var v := NoiseTexture3D.new()
	v.width = 64
	v.height = 64
	v.depth = 64
	v.seamless = true
	v.noise = b
	_billow = v


func _process(delta: float) -> void:
	if not is_instance_valid(terrain):
		return
	if _row < _map.get_height():
		_read_ground()
	elif DayNight.indoor_boxes.size() != _boxes:
		_row = 0  # halls and crypts are noted as the castle loads: read the ground again, now with them
	if _texture:
		_blow()
		if visible:
			_light(delta)
			_part(delta)


func _read_ground() -> void:
	if _row == 0:
		_boxes = DayNight.indoor_boxes.size()
		_peaks.clear()
		_peak_cell = Vector2i.MAX
	var until := Time.get_ticks_usec() + int(ROWS_MS * 1000.0)
	var at := terrain.global_position
	var own := terrain.global_basis.inverse()  # (a zone may stand turned)
	var has_pads := terrain.has_method(&"in_pad")
	while _row < _map.get_height():
		var row_z := _rect.position.y + _row * _rect.size.y / (_map.get_height() - 1) + at.z
		var halls := DayNight.indoor_boxes.filter(func(b: Array) -> bool:
			return row_z >= (b[0] as AABB).position.z and row_z <= (b[0] as AABB).end.z)
		for ix in _map.get_width():
			var x := _rect.position.x + ix * _rect.size.x / (_map.get_width() - 1)
			var z := _rect.position.y + _row * _rect.size.y / (_map.get_height() - 1)
			var q := own * Vector3(x, 0.0, z)
			var y := terrain.height_at(q.x, q.z)
			if terrain.river_distance(q.x, q.z) < terrain.river_width:
				y = maxf(y, terrain.water_level_at(q.x, q.z))  # it lies on the river, not on its bed
			var much := IN_YARDS if has_pads and terrain.call(&"in_pad", q.x, q.z) else 1.0
			var here := Vector3(x, y + 1.0, z) + at
			for b: Array in halls:
				if (b[0] as AABB).has_point(here):
					much = 0.0
					break
			var peak := _peak_at(here)
			_peaks[peak] = maxf(_peaks.get(peak, -INF), here.y - 1.0)
			_map.set_pixel(ix, _row, Color(here.y - 1.0, much, 0.0))
		_row += 1
		if Time.get_ticks_usec() > until:
			break
	if _row >= _map.get_height():
		_lay_out()


func _peak_at(p: Vector3) -> Vector2i:
	return Vector2i(floori(p.x / PEAKS), floori(p.z / PEAKS))


func _lay_out() -> void:
	var wide := _map.duplicate() as Image
	wide.resize(maxi(2, _map.get_width() / VALLEY), maxi(2, _map.get_height() / VALLEY), Image.INTERPOLATE_TRILINEAR)
	wide.clear_mipmaps()
	if _texture:
		_texture.update(_map)
		_valley.update(wide)
	else:
		_valley = ImageTexture.create_from_image(wide)
		_mat.set_shader_parameter(&"valley", _valley)
		_texture = ImageTexture.create_from_image(_map)
		_mat.set_shader_parameter(&"ground", _texture)
	# The outer samples lie on the zone's edges, so the picture reaches half a sample past them.
	var step := _rect.size / Vector2(_map.get_width() - 1, _map.get_height() - 1)
	var from := _rect.position - step * 0.5 + Vector2(terrain.global_position.x, terrain.global_position.z)
	var full := _rect.size + step
	_mat.set_shader_parameter(&"area", Vector4(from.x, from.y, full.x, full.y))


func _blow() -> void:
	var cam := get_viewport().get_camera_3d()
	var near := false
	if cam and share * (1.0 - DayNight.cave) > 0.01:
		var c := cam.global_position
		near = terrain.outside(c.x - terrain.global_position.x, c.z - terrain.global_position.z) < REACH
		global_position = c
		_look_up_highest(c)
	visible = near
	if not near:
		return
	if _day_night == null:
		_day_night = get_tree().get_first_node_in_group(&"day_night") as DayNight
	var day := _day_night.time if _day_night else fposmod(Time.get_ticks_msec() / 2880000.0, 1.0)
	var seconds := _day_night.day_length() if _day_night else 2880.0
	for key: String in WINDS:
		# Whole tiles a day, so nothing jumps when the day starts over.
		var tiles: Vector2 = (WINDS[key][0] * seconds / WINDS[key][1]).round() * day
		_mat.set_shader_parameter(StringName(key), tiles - tiles.floor())
	var night := DayNight.night
	var rain := _day_night.rain_amount if _day_night else 0.0
	_mat.set_shader_parameter(&"thickness", lerpf(THICK_DAY, THICK_NIGHT, night) * lerpf(1.0, 1.25, rain) * (1.0 - DayNight.cave) * share)
	var env := get_world_3d().environment
	var dim := minf(1.0, lerpf(EXPOSURE_DAY, EXPOSURE_NIGHT, night) / env.tonemap_exposure) if env else 1.0
	# It takes on the hue of the zone's own air: grey in the Tithelands, green in the Mire.
	var hue := Color.WHITE
	if env:
		var a := env.fog_light_color
		hue = Color.WHITE.lerp(a / maxf(maxf(a.r, a.g), maxf(a.b, 0.01)), OWN_AIR * (1.0 - night))
	_mat.set_shader_parameter(&"colour_lit", _dimmed(LIT_DAY.lerp(LIT_NIGHT, night) * hue, dim))
	_mat.set_shader_parameter(&"colour_shade", _dimmed(SHADE_DAY.lerp(SHADE_NIGHT, night) * hue, dim))
	if env:
		var air := env.fog_light_color.srgb_to_linear() * env.fog_light_energy
		_mat.set_shader_parameter(&"air_colour", Vector3(air.r, air.g, air.b))
		_mat.set_shader_parameter(&"air_density", env.fog_density if env.fog_enabled else 0.0)
	var sun := _day_night.sun if _day_night else null
	var glow := Color.BLACK
	if sun:
		glow = sun.light_color.srgb_to_linear() * (lerpf(GLOW_DAY, GLOW_NIGHT, night) * lerpf(1.0, 0.3, rain) * dim)
		_mat.set_shader_parameter(&"to_light", sun.global_basis.z)
	_mat.set_shader_parameter(&"glow", Vector3(glow.r, glow.g, glow.b))


static func _dimmed(c: Color, by: float) -> Color:
	return Color(c.r * by, c.g * by, c.b * by)


## The highest land within reach: above it there is no fog to look for, which keeps the sky cheap.
func _look_up_highest(c: Vector3) -> void:
	var cell := _peak_at(c)
	if cell == _peak_cell or _row < _map.get_height():
		return
	_peak_cell = cell
	var r := ceili(REACH / PEAKS) + 1
	var most := -INF
	for x in range(cell.x - r, cell.x + r + 1):
		for y in range(cell.y - r, cell.y + r + 1):
			most = maxf(most, _peaks.get(Vector2i(x, y), -INF))
	_mat.set_shader_parameter(&"highest", most if is_finite(most) else 1000.0)


## Fires, torches and lamps light the fog round them. The zone is searched a little each frame, over and over, so
## those that come and go are found too.
func _light(delta: float) -> void:
	_search()
	var c := global_position
	_wait -= delta
	if _wait <= 0.0:
		_wait = 0.25
		_near_fires.clear()
		for l in _fires:
			if is_instance_valid(l) and l.is_visible_in_tree() and l.light_energy > 0.05 and not l.light_negative:
				var d := l.global_position.distance_to(c)
				if d < FIRE_FAR:
					_near_fires.append([d, l])
		_near_fires.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0])
		_near_fires.resize(mini(_near_fires.size(), FIRES + 1))
	# The one that just misses out sets where the rest have faded, so none pops in or out.
	var last := FIRE_FAR
	if _near_fires.size() > FIRES:
		var next: Variant = _near_fires[FIRES][1]
		if is_instance_valid(next):
			last = (next as OmniLight3D).global_position.distance_to(c)
	var places := PackedVector4Array()
	var colours := PackedVector3Array()
	for f: Array in _near_fires.slice(0, FIRES):
		if not is_instance_valid(f[1]) or not (f[1] as OmniLight3D).is_inside_tree():
			continue
		var l := f[1] as OmniLight3D
		var at := l.global_position
		var strong := l.light_energy * FIRE_GLOW * clampf((last - at.distance_to(c)) / 8.0, 0.0, 1.0)
		var tint := l.light_color.srgb_to_linear()
		places.append(Vector4(at.x, at.y, at.z, l.omni_range))
		colours.append(Vector3(tint.r, tint.g, tint.b) * strong)
	_mat.set_shader_parameter(&"fires", places.size())
	if not places.is_empty():
		places.resize(FIRES)
		colours.resize(FIRES)
		_mat.set_shader_parameter(&"fire_at", places)
		_mat.set_shader_parameter(&"fire_colour", colours)


func _search() -> void:
	if _to_search.is_empty():
		_fires = _found
		_found = []
		_to_search = [terrain.get_parent()]
	var until := Time.get_ticks_usec() + int(SEARCH_MS * 1000.0)
	while not _to_search.is_empty() and Time.get_ticks_usec() < until:
		var n: Variant = _to_search.pop_back()
		if not is_instance_valid(n) or n is Player:  # (your own lantern would light the fog in your face)
			continue
		if n is OmniLight3D:
			_found.append(n)
		_to_search.append_array((n as Node).get_children())


## Where you walk the fog is pushed aside, and it closes again behind you.
func _part(delta: float) -> void:
	var p := get_tree().get_first_node_in_group(&"player") as Node3D
	if p == null:
		return
	var at := p.global_position
	if _wake.distance_to(at) > 12.0 or not _wake.is_finite():
		_wake = at
	_wake = _wake.lerp(at, 1.0 - exp(-delta * 1.1))
	_mat.set_shader_parameter(&"body", at)
	_mat.set_shader_parameter(&"wake", _wake)
