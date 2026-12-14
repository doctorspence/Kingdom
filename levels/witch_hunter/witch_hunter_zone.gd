extends ZoneTerrain
## Tells the game about the witch-hunter ground (Terrain3D draws it and gives it
## collision; this builds nothing). It answers "how high is the ground here",
## "is this water" and draws the picture for the map screen.

const DIR := "res://levels/witch_hunter/source/"
const RES := 505
const MAP_PIXELS := 512

var _heights: PackedFloat32Array
var _layout: Dictionary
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
	for k: Array in no_grass:
		var l: Vector3 = (k[0] as Transform3D) * Vector3(v.x, 0.0, v.z)
		if absf(l.x) < k[1] and absf(l.z) < k[2]:
			return Color(0, 1, 0, 0)
	for pad in _layout.pads:
		if Vector2((v.x + 180.0 - pad[0]) / pad[2], (180.0 - v.z - pad[1]) / pad[3]).length() < 1.0:
			return Color(0.15, 0.85, 0, 0)
	return Color(1, 0, 0, 0)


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
