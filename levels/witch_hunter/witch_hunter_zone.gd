extends ZoneTerrain
## Tells the game about the witch-hunter ground (Terrain3D draws it and gives it
## collision; this builds nothing). It answers "how high is the ground here",
## "is this water" and draws the picture for the map screen.

const DIR := "res://levels/witch_hunter/source/"
const RES := 505
const MAP_PIXELS := 512

var _heights: PackedFloat32Array
var _layout: Dictionary
var _road_pieces: Array = []  # [points, box]
const ROAD_NEAR := 12.0
var _roads_near := {}  # 10 m square -> the road stretches near it
var _built_near := {}  # 10 m square -> the footprints near it
var _built_count := -1
## The game's grass looks for a land script; this ground has none.
var land: RefCounted = null
## Building footprints (filled by witch_hunter_buildings.gd): no grass grows there.
## [Transform3D world -> footprint, half x, half z]
static var no_grass: Array = []


func _init() -> void:
	zone_id = &"witch_hunter"
	zone_name = "Witch-Hunter Zone"
	size = 360.0
	_heights = FileAccess.get_file_as_bytes(DIR + "witch_hunter_height_m.f32").to_float32_array()
	_layout = JSON.parse_string(FileAccess.get_file_as_string(DIR + "layout.json"))
	var lines: Array[PackedVector2Array] = []
	for road in _layout.roads:
		var line := PackedVector2Array()
		# Every 6th point is plenty (about 5 m) and keeps the grass quick.
		for i in range(0, road.points.size() + 5, 6):
			var p: Array = road.points[mini(i, road.points.size() - 1)]
			line.append(Vector2(p[0] - size * 0.5, size * 0.5 - p[1]))
		lines.append(line)
	roads = lines
	# The same roads in short stretches with their boxes, so the grass finds the nearest one quickly.
	for line in roads:
		for i in range(0, line.size() - 1, 4):
			var piece := line.slice(i, i + 5)
			var box := Rect2(piece[0], Vector2.ZERO)
			for p in piece:
				box = box.expand(p)
			_road_pieces.append([piece, box])


func _distance_to_lines(lines: Array[PackedVector2Array], p: Vector2) -> float:
	if not is_same(lines, roads):
		return super(lines, p)
	# Only the stretches within ROAD_NEAR m of this spot's 10 m square are looked at: farther off counts as "far".
	var cell := Vector2i(floori(p.x / 10.0), floori(p.y / 10.0))
	if not _roads_near.has(cell):
		var square := Rect2(Vector2(cell) * 10.0, Vector2(10, 10)).grow(ROAD_NEAR)
		_roads_near[cell] = _road_pieces.filter(func(r: Array) -> bool: return square.intersects(r[1], true)).map(func(r: Array) -> PackedVector2Array: return r[0])
	var best := ROAD_NEAR
	for line: PackedVector2Array in _roads_near[cell]:
		best = minf(best, _distance_to_line(line, p))
	return best


func _rebuild() -> void:
	_rebuild_queued = false


func height_at(x: float, z: float) -> float:
	var step := size / (RES - 1)
	var gx := clampf((x + size * 0.5) / step, 0.0, RES - 1.001)
	var gz := clampf((z + size * 0.5) / step, 0.0, RES - 1.001)
	var i := int(gx)
	var j := int(gz)
	var top := lerpf(_heights[j * RES + i], _heights[j * RES + i + 1], gx - i)
	var bottom := lerpf(_heights[(j + 1) * RES + i], _heights[(j + 1) * RES + i + 1], gx - i)
	return lerpf(top, bottom, gz - j)


func water_level() -> float:
	return _layout.water_level_m


## The player wades where this is small: anywhere the ground is under water.
func river_distance(x: float, z: float) -> float:
	return 0.0 if height_at(x, z) < water_level() else 1000.0


## Where grass grows (red = grass): not on roads, building ground, mud or rock.
func _ground_weights(v: Vector3, slope: float) -> Color:
	if v.y < water_level() + 0.5 or slope > 0.55 or _distance_to_lines(roads, Vector2(v.x, v.z)) < 2.6:
		return Color(0, 1, 0, 0)
	if _built_count != no_grass.size():
		_built_count = no_grass.size()
		_built_near.clear()
	var cell := Vector2i(floori(v.x / 10.0), floori(v.z / 10.0))
	if not _built_near.has(cell):
		var middle := Vector3(cell.x * 10.0 + 5.0, 0.0, cell.y * 10.0 + 5.0)
		_built_near[cell] = no_grass.filter(func(k: Array) -> bool:
			var l: Vector3 = (k[0] as Transform3D) * middle
			return absf(l.x) < k[1] + 7.1 and absf(l.z) < k[2] + 7.1)
	for k: Array in _built_near[cell]:
		var l: Vector3 = (k[0] as Transform3D) * Vector3(v.x, 0.0, v.z)
		if absf(l.x) < k[1] and absf(l.z) < k[2]:
			return Color(0, 1, 0, 0)
	for pad in _layout.pads:
		if Vector2((v.x + 180.0 - pad[0]) / pad[2], (180.0 - v.z - pad[1]) / pad[3]).length() < 1.0:
			return Color(0.15, 0.85, 0, 0)
	return Color(1, 0, 0, 0)


## The ground's own grid for the filler grass (game/world/turf_field.gd): what is painted where, and in which colour.
## Read off the finished ground by tools/build_vale.gd ("-- turf"), so nothing has to be worked out while you walk.
const TURF := "res://levels/witch_hunter/vale_turf.res"


func turf_ground() -> Dictionary:
	if not ResourceLoader.exists(TURF):
		return {}
	var made: Resource = load(TURF)
	# Those pictures are in the valley's own metres; the grass wants them as the valley stands in the realm.
	var turns := posmod(roundi(-global_rotation.y / (PI / 2.0)), 4) if is_inside_tree() else 0
	var pictures: Array[Image] = [Image.create_from_data(RES, RES, false, Image.FORMAT_RF, _heights.to_byte_array())]
	for part: StringName in [&"ground", &"litter", &"soil"]:
		pictures.append((made.get_meta(part) as Image).duplicate() if turns > 0 else made.get_meta(part))
	for i in turns:
		for p in pictures:
			p.rotate_90(CLOCKWISE)
	return {
		"n": RES, "cell": size / (RES - 1), "heights": pictures[0],
		"ground": pictures[1], "litter": pictures[2],
		"look": {&"soil_tex": ImageTexture.create_from_image(pictures[3]), &"soil_known": 1.0,
				&"noise_tex": (load("res://levels/common/materials/terrain_pbr.tres") as ShaderMaterial).get_shader_parameter(&"noise_tex")},
	}


func map_image(_px := 256) -> Image:
	var img := Image.create(MAP_PIXELS, MAP_PIXELS, false, Image.FORMAT_RGB8)
	var step := size / MAP_PIXELS
	var half := size * 0.5
	# height -> colour, from mire to ridge
	var bands := [[0.0, Color(0.22, 0.20, 0.15)], [6.0, Color(0.24, 0.30, 0.17)],
		[16.0, Color(0.36, 0.39, 0.21)], [26.0, Color(0.52, 0.45, 0.27)],
		[34.0, Color(0.50, 0.33, 0.24)], [45.0, Color(0.62, 0.58, 0.55)]]
	for j in MAP_PIXELS:
		for i in MAP_PIXELS:
			var x := -half + (i + 0.5) * step
			var z := -half + (j + 0.5) * step
			var h := height_at(x, z)
			var color: Color = bands[-1][1]
			for k in bands.size() - 1:
				if h < bands[k + 1][0]:
					var t := inverse_lerp(bands[k][0], bands[k + 1][0], h)
					color = (bands[k][1] as Color).lerp(bands[k + 1][1], t)
					break
			var dx := height_at(x + step, z) - h
			var dz := height_at(x, z + step) - h
			var shade := clampf(1.0 + (-dx - dz) * 0.55, 0.45, 1.55)
			color = Color(color.r * shade, color.g * shade, color.b * shade)
			if h < water_level():
				color = Color(0.16, 0.27, 0.35)
			img.set_pixel(i, j, color.lightened(0.08))
	for road in _layout.roads:
		var radius := 3 if road.kind == "main" else (2 if road.kind == "path" else 1)
		var color := Color(0.90, 0.76, 0.46) if road.kind == "main" else Color(0.74, 0.64, 0.44)
		for point in road.points:
			var cx := int(point[0] / step)
			var cy := int((size - point[1]) / step)
			for y in range(maxi(0, cy - radius), mini(MAP_PIXELS, cy + radius + 1)):
				for x in range(maxi(0, cx - radius), mini(MAP_PIXELS, cx + radius + 1)):
					if Vector2(x - cx, y - cy).length() <= radius:
						img.set_pixel(x, y, color)
	return img
