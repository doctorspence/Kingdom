class_name GroundFog
extends MultiMeshInstance3D
## Fog that rolls over the ground in layers (owner, 2026-12-27: "fog that you can see roll through on the ground
## in layers"). One per zone: torn sheets at three heights that follow the land and slide on the wind at different
## speeds, drawn round the camera (shaders/ground_fog.gdshader). The round mist banks (mist.gd) stay as they were;
## the engine's own volume fog is too coarse to show layers.
##
## - It follows DayNight's clock, so everyone in a shared world sees the same fog.
## - Thicker at night and in rain, none underground or indoors (DayNight.indoor_boxes), thinner in building yards.
## - The map of the ground is read a few rows a frame, so a zone that loads as you walk doesn't hitch.

const SHADER := preload("res://game/world/shaders/ground_fog.gdshader")
const STEP := 2.5         ## metres between ground samples
const ROWS_MS := 1.5      ## time spent reading the ground each frame
const SHEETS := 9         ## three layers of three (as in the shader)
const REACH := 85.0       ## how far from the camera it is drawn
const CELL := 2.5         ## metres between the points of a sheet
## Wind (metres a second) for each sheet, and the metres one tile of its noise covers (as in the shader).
const WINDS := {
	"slide_low": [Vector2(0.7, 0.45), 34.0], "slide_mid": [Vector2(1.25, 0.65), 46.0],
	"slide_high": [Vector2(1.8, 1.4), 62.0], "slide_bank": [Vector2(1.1, 0.75), 150.0],
}
## How solid one sheet is where the fog is thickest.
const THICK_DAY := 0.46
const THICK_NIGHT := 0.54
const COLOUR_DAY := Color(0.47, 0.51, 0.51)
const COLOUR_NIGHT := Color(0.23, 0.31, 0.365)
## The exposure these colours were chosen under: where the picture is exposed brighter (Blackthorn Vale) they are
## darkened to match, or the fog would glow white.
const EXPOSURE_DAY := 1.05
const EXPOSURE_NIGHT := 1.6
const IN_YARDS := 0.45

static var share := 1.0   ## the opening cinematic thins it with the rest of the mist
static var _noise: Texture2D
static var _sheet: MultiMesh

var terrain: ZoneTerrain
var _mat: ShaderMaterial
var _map: Image
var _texture: ImageTexture
var _row := 0
var _rect: Rect2
var _boxes := 0
var _day_night: DayNight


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
	custom_aabb = AABB(Vector3(-REACH, -200.0, -REACH), Vector3(REACH * 2.0, 400.0, REACH * 2.0))
	multimesh = _shared_sheet()
	visible = false
	_rect = terrain.rect()
	_map = Image.create(ceili(_rect.size.x / STEP) + 1, ceili(_rect.size.y / STEP) + 1, false, Image.FORMAT_RGF)
	_mat = ShaderMaterial.new()
	_mat.shader = SHADER
	_mat.set_shader_parameter(&"noise", _shared_noise())
	_mat.set_shader_parameter(&"reach", REACH)
	material_override = _mat


## A flat square grid as wide as the fog is drawn, once for each sheet.
static func _shared_sheet() -> MultiMesh:
	if _sheet == null:
		var plane := PlaneMesh.new()
		plane.size = Vector2.ONE * REACH * 2.0
		plane.subdivide_width = int(REACH * 2.0 / CELL) - 1
		plane.subdivide_depth = plane.subdivide_width
		_sheet = MultiMesh.new()
		_sheet.transform_format = MultiMesh.TRANSFORM_3D
		_sheet.mesh = plane
		_sheet.instance_count = SHEETS
		for i in SHEETS:
			_sheet.set_instance_transform(i, Transform3D.IDENTITY)
	return _sheet


## Smooth noise that repeats without a seam, made once.
static func _shared_noise() -> Texture2D:
	if _noise == null:
		var n := FastNoiseLite.new()
		n.seed = 31
		n.frequency = 0.022
		n.fractal_octaves = 3
		var t := NoiseTexture2D.new()
		t.width = 256
		t.height = 256
		t.seamless = true
		t.generate_mipmaps = true
		t.noise = n
		_noise = t
	return _noise


func _process(_delta: float) -> void:
	if not is_instance_valid(terrain):
		return
	if _row < _map.get_height():
		_read_ground()
	elif DayNight.indoor_boxes.size() != _boxes:
		_row = 0  # halls and crypts are noted as the castle loads: read the ground again, now with them
	if _texture:
		_blow()


func _read_ground() -> void:
	if _row == 0:
		_boxes = DayNight.indoor_boxes.size()
	var until := Time.get_ticks_usec() + int(ROWS_MS * 1000.0)
	var at := terrain.global_position
	var has_pads := terrain.has_method(&"in_pad")
	while _row < _map.get_height():
		var row_z := _rect.position.y + _row * _rect.size.y / (_map.get_height() - 1) + at.z
		var halls := DayNight.indoor_boxes.filter(func(b: Array) -> bool:
			return row_z >= (b[0] as AABB).position.z and row_z <= (b[0] as AABB).end.z)
		for ix in _map.get_width():
			var x := _rect.position.x + ix * _rect.size.x / (_map.get_width() - 1)
			var z := _rect.position.y + _row * _rect.size.y / (_map.get_height() - 1)
			var y := terrain.height_at(x, z)
			if terrain.river_distance(x, z) < terrain.river_width:
				y = maxf(y, terrain.water_level_at(x, z))  # it lies on the river, not on its bed
			var much := IN_YARDS if has_pads and terrain.call(&"in_pad", x, z) else 1.0
			var here := Vector3(x, y + 1.0, z) + at
			for b: Array in halls:
				if (b[0] as AABB).has_point(here):
					much = 0.0
					break
			_map.set_pixel(ix, _row, Color(here.y - 1.0, much, 0.0))
		_row += 1
		if Time.get_ticks_usec() > until:
			break
	if _row >= _map.get_height():
		_lay_out()


func _lay_out() -> void:
	if _texture:
		_texture.update(_map)
	else:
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
		# In whole cells, so the sheets don't swim over the ground as you walk.
		global_position = Vector3(snappedf(c.x, CELL), c.y, snappedf(c.z, CELL))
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
	var c := COLOUR_DAY.lerp(COLOUR_NIGHT, night) * dim
	_mat.set_shader_parameter(&"colour", Color(c.r, c.g, c.b))
