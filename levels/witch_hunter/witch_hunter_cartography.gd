extends Control
## A standalone, parchment-dark topographic atlas for the Witch-Hunter zone.
## Run this scene on its own (F6). It is intentionally not wired into gameplay.

const ZONE_SCRIPT := preload("res://levels/witch_hunter/witch_hunter_zone.gd")
const MAP_SIZE := 512
const GRID_STEPS := 90
const GOLD := Color("e5bd72")
const PALE := Color("f0e6d0")
const MUTED := Color("b9b19e")
const INK := Color("100e0b")

const HEIGHT_BANDS := [
	[0.0, Color("176493")],
	[5.0, Color("28a4a1")],
	[9.0, Color("4b962e")],
	[17.0, Color("9bac24")],
	[24.0, Color("e4a31b")],
	[30.0, Color("d65c17")],
	[40.0, Color("b92e25")],
	[45.0, Color("d8b545")],
]

const LEGEND_ROWS := [
	["40–45 m", "Highest peaks · ridge / watchtower", Color("b92e25")],
	["30–40 m", "High cliffs · old keep ruins", Color("d65c17")],
	["24–30 m", "Abbey plateau · highlands", Color("e4a31b")],
	["17–23 m", "Hills · forest ridges", Color("9bac24")],
	["9–16 m", "Settlement terraces", Color("4b962e")],
	["5–8 m", "Low hills · outposts", Color("28a4a1")],
	["0–4 m", "Valley · swamp · waterlands", Color("176493")],
]

const LANDMARKS := [
	["Hunter's Ridge", 85.0, 325.0, "40–45 m", Vector2(20, 30), "HUNTER'S\nRIDGE"],
	["Ridge Camp", 55.0, 280.0, "27–32 m", Vector2(-18, -42), "RIDGE\nCAMP"],
	["Blackthorn Abbey", 215.0, 270.0, "24–30 m", Vector2(12, -42), "BLACKTHORN\nABBEY"],
	["Cemetery Hill", 170.0, 220.0, "17–22 m", Vector2(-10, 44), "CEMETERY\nHILL"],
	["Witch-Hunter Settlement", 105.0, 175.0, "9–15 m", Vector2(20, 38), "WITCH-HUNTER\nSETTLEMENT"],
	["Blackwood Forest", 305.0, 225.0, "18–30 m", Vector2(-26, 38), "BLACKWOOD\nFOREST"],
	["Old Keep Ruins", 310.0, 320.0, "30–36 m", Vector2(-34, 42), "OLD KEEP\nRUINS"],
	["Drowned Mire", 25.0, 190.0, "0–4 m", Vector2(24, 38), "DROWNED\nMIRE"],
	["Marshwatch Outpost", 35.0, 100.0, "5–9 m", Vector2(20, -40), "MARSHWATCH\nOUTPOST"],
	["The Hollow", 200.0, 105.0, "0–6 m", Vector2(12, -42), "THE HOLLOW"],
	["Forgotten Monastery", 295.0, 95.0, "16–23 m", Vector2(-24, 40), "FORGOTTEN\nMONASTERY"],
	["Southern Exit", 180.0, 0.0, "7–12 m", Vector2(16, -44), "SOUTHERN\nEXIT"],
]

var _zone: Node3D
var _layout: Dictionary
var _map_texture: ImageTexture
var _heights := PackedFloat32Array()
var _map_rect := Rect2()
var _font: Font


func _ready() -> void:
	_zone = ZONE_SCRIPT.new()
	_layout = JSON.parse_string(FileAccess.get_file_as_string("res://levels/witch_hunter/source/layout.json"))
	_font = ThemeDB.fallback_font
	_build_height_grid()
	_map_texture = ImageTexture.create_from_image(_build_map_image())
	anchors_preset = Control.PRESET_FULL_RECT
	queue_redraw()


func _notification(what: int) -> void:
	if what == NOTIFICATION_RESIZED:
		queue_redraw()


func _build_height_grid() -> void:
	_heights.resize((GRID_STEPS + 1) * (GRID_STEPS + 1))
	for j in GRID_STEPS + 1:
		var northing := 360.0 - float(j) * 4.0
		for i in GRID_STEPS + 1:
			var easting := float(i) * 4.0
			var world_x := easting - 180.0
			var world_z := 180.0 - northing
			_heights[j * (GRID_STEPS + 1) + i] = _zone.height_at(world_x, world_z)


func _build_map_image() -> Image:
	var image := Image.create(MAP_SIZE, MAP_SIZE, false, Image.FORMAT_RGBA8)
	for py in MAP_SIZE:
		var northing := 360.0 * (1.0 - float(py) / float(MAP_SIZE - 1))
		for px in MAP_SIZE:
			var easting := 360.0 * float(px) / float(MAP_SIZE - 1)
			var world_x := easting - 180.0
			var world_z := 180.0 - northing
			var height: float = _zone.height_at(world_x, world_z)
			var color := _height_color(height)
			var east_delta: float = _zone.height_at(world_x + 1.2, world_z) - height
			var south_delta: float = _zone.height_at(world_x, world_z - 1.2) - height
			var shade := clampf(1.0 + (south_delta - east_delta) * 0.075, 0.78, 1.22)
			var grain := 0.97 + 0.03 * sin(float(px) * 0.13 + float(py) * 0.07)
			color = Color(color.r * shade * grain, color.g * shade * grain,
				color.b * shade * grain, 1.0)
			image.set_pixel(px, py, color)
	return image


func _height_color(height: float) -> Color:
	for i in HEIGHT_BANDS.size() - 1:
		var low: Array = HEIGHT_BANDS[i]
		var high: Array = HEIGHT_BANDS[i + 1]
		if height <= float(high[0]):
			return (low[1] as Color).lerp(high[1], inverse_lerp(float(low[0]), float(high[0]), height))
	return HEIGHT_BANDS[-1][1]


func _draw() -> void:
	var viewport := size
	draw_rect(Rect2(Vector2.ZERO, viewport), Color("080a0a"), true)
	draw_rect(Rect2(Vector2(15, 15), viewport - Vector2(30, 30)), Color("c99b51", 0.58), false, 1.0)
	_draw_sidebar()
	_draw_map()
	_draw_compass_and_scale()


func _draw_sidebar() -> void:
	var x := 34.0
	var width := 352.0
	var top := 34.0
	var height := size.y - 68.0
	draw_rect(Rect2(Vector2(x, top), Vector2(width, height)), Color("100e0b"), true)
	draw_rect(Rect2(Vector2(x, top), Vector2(width, height)), Color("bb8944"), false, 1.2)
	_draw_text(Vector2(x + 20, top + 47), "KINGDOM", 32, GOLD)
	_draw_text(Vector2(x + 20, top + 78), "WITCH-HUNTER ZONE", 20, PALE)
	_draw_text(Vector2(x + 20, top + 103), "TOPOGRAPHY  ·  FIELD MAP", 13, MUTED)
	_draw_text(Vector2(x + 20, top + 128), "360 m × 360 m REGION", 14, PALE)
	_draw_rule(x + 16, top + 144, width - 32)

	var legend_y := top + 169.0
	_draw_text(Vector2(x + 18, legend_y), "ELEVATION  /  Z IN METRES", 15, GOLD)
	for i in LEGEND_ROWS.size():
		var row: Array = LEGEND_ROWS[i]
		var y := legend_y + 28.0 + i * 25.0
		draw_rect(Rect2(Vector2(x + 19, y - 13), Vector2(24, 16)), row[2], true)
		_draw_text(Vector2(x + 53, y), str(row[0]), 13, PALE)
		_draw_text(Vector2(x + 120, y), str(row[1]), 12, MUTED)

	var sites_y := legend_y + 226.0
	_draw_rule(x + 16, sites_y - 16, width - 32)
	_draw_text(Vector2(x + 18, sites_y), "LANDMARKS  /  CENTER & ELEVATION", 14, GOLD)
	for i in LANDMARKS.size():
		var site: Array = LANDMARKS[i]
		var y := sites_y + 24.0 + i * 22.2
		var badge := Vector2(x + 28, y - 5)
		draw_circle(badge, 8.0, INK)
		draw_arc(badge, 8.0, 0.0, TAU, 24, GOLD, 1.2, true)
		_draw_text(Vector2(badge.x - 4.0, y - 1.0), str(i + 1), 10, GOLD)
		_draw_text(Vector2(x + 44, y), str(site[0]), 12, PALE)
		var coord := "(%03d, %03d)   %s" % [int(site[1]), int(site[2]), str(site[3])]
		_draw_text(Vector2(x + width - 128, y), coord, 10, MUTED)

	var bottom := top + height - 116.0
	_draw_rule(x + 16, bottom, width - 32)
	_draw_text(Vector2(x + 18, bottom + 24), "TRAVERSAL ROUTES", 14, GOLD)
	_draw_line_sample(Vector2(x + 22, bottom + 45), Vector2(x + 76, bottom + 45), "main", 3.2)
	_draw_text(Vector2(x + 86, bottom + 49), "Main road · primary progression", 11, PALE)
	_draw_line_sample(Vector2(x + 22, bottom + 67), Vector2(x + 76, bottom + 67), "path", 2.0)
	_draw_text(Vector2(x + 86, bottom + 71), "Secondary path · exploration", 11, PALE)
	_draw_line_sample(Vector2(x + 22, bottom + 89), Vector2(x + 76, bottom + 89), "trail", 1.4)
	_draw_text(Vector2(x + 86, bottom + 93), "Trail · highland route", 11, PALE)
	_draw_text(Vector2(x + 18, bottom + 111), "BASE DATUM  Z = 0 m  ·  HEIGHT RANGE  0–45 m", 10, MUTED)


func _draw_map() -> void:
	var map_size := minf(size.y - 86.0, size.x - 470.0)
	map_size = maxf(400.0, map_size)
	var map_x := 404.0 + maxf(0.0, (size.x - 404.0 - map_size) * 0.5)
	var map_y := (size.y - map_size) * 0.5
	_map_rect = Rect2(Vector2(map_x, map_y), Vector2(map_size, map_size))
	draw_rect(_map_rect.grow(7.0), Color("0a0907"), true)
	draw_texture_rect(_map_texture, _map_rect, false)
	_draw_routes()
	_draw_contours()
	_draw_coordinate_grid()
	draw_rect(_map_rect, Color("ecd5a0"), false, 2.0)
	_draw_landmarks()
	_draw_text(Vector2(map_x, map_y - 14.0), "NORTH  ↑", 13, PALE)
	_draw_text(Vector2(map_x + map_size, map_y + map_size + 27.0),
		"360 m × 360 m   ·   129,600 m²", 12, MUTED, HORIZONTAL_ALIGNMENT_RIGHT)


func _draw_routes() -> void:
	for stream in _layout.get("streams", []):
		var line := PackedVector2Array()
		for point in stream.points:
			line.append(_map_point(float(point[0]), float(point[1])))
		if line.size() > 1:
			draw_polyline(line, Color("3aabc4", 0.86), maxf(1.6, _map_rect.size.x / 360.0 * 1.5), true)
	for road in _layout.get("roads", []):
		var points: Array = road.points
		var kind := str(road.kind)
		var route_color := Color("f3d28e") if kind == "main" else Color("e2bd75")
		var line := PackedVector2Array()
		for point in points:
			line.append(_map_point(float(point[0]), float(point[1])))
		if line.size() < 2:
			continue
		if kind == "main":
			draw_polyline(line, Color("35271b", 0.95), maxf(3.0, _map_rect.size.x / 360.0 * 2.4), true)
			draw_polyline(line, route_color, maxf(1.6, _map_rect.size.x / 360.0 * 1.2), true)
		else:
			var dash := 10.0 if kind == "path" else 2.5
			var gap := 5.0 if kind == "path" else 3.5
			for i in line.size() - 1:
				var a := line[i]
				var b := line[i + 1]
				var length := a.distance_to(b)
				var cursor := 0.0
				while cursor < length:
					var end := minf(cursor + dash, length)
					draw_line(a.lerp(b, cursor / length), a.lerp(b, end / length), route_color, 1.4, true)
					cursor += dash + gap


func _draw_contours() -> void:
	var stride := GRID_STEPS + 1
	for level in range(5, 46, 5):
		var color := Color("fff0c8", 0.32) if level % 10 == 0 else Color("fff0c8", 0.19)
		var width := 1.1 if level % 10 == 0 else 0.7
		for j in GRID_STEPS:
			for i in GRID_STEPS:
				var x0 := i * 4.0
				var y0 := 360.0 - j * 4.0
				var vals := [
					_heights[j * stride + i],
					_heights[j * stride + i + 1],
					_heights[(j + 1) * stride + i + 1],
					_heights[(j + 1) * stride + i],
				]
				var corners := [Vector2(x0, y0), Vector2(x0 + 4, y0),
					Vector2(x0 + 4, y0 - 4), Vector2(x0, y0 - 4)]
				var crossings: Array[Vector2] = []
				for edge in 4:
					var next := (edge + 1) % 4
					if (float(vals[edge]) < level) == (float(vals[next]) < level):
						continue
					var t := inverse_lerp(float(vals[edge]), float(vals[next]), float(level))
					crossings.append(corners[edge].lerp(corners[next], t))
				if crossings.size() >= 2:
					draw_line(_map_point(crossings[0].x, crossings[0].y),
						_map_point(crossings[1].x, crossings[1].y), color, width, true)
				if crossings.size() == 4:
					draw_line(_map_point(crossings[2].x, crossings[2].y),
						_map_point(crossings[3].x, crossings[3].y), color, width, true)


func _draw_coordinate_grid() -> void:
	var scale := _map_rect.size.x / 360.0
	for metres in range(0, 361, 25):
		var x := _map_rect.position.x + metres * scale
		var y := _map_rect.position.y + (360 - metres) * scale
		var alpha := 0.34 if metres % 50 == 0 else 0.17
		draw_line(Vector2(x, _map_rect.position.y), Vector2(x, _map_rect.end.y), Color(1, 0.92, 0.75, alpha), 0.8, true)
		draw_line(Vector2(_map_rect.position.x, y), Vector2(_map_rect.end.x, y), Color(1, 0.92, 0.75, alpha), 0.8, true)
		var x_label := "%d" % metres
		var y_label := "%d" % (360 - metres)
		_draw_text(Vector2(x - 7, _map_rect.position.y - 8), x_label, 10, PALE)
		_draw_text(Vector2(_map_rect.position.x - 10, y + 4), y_label, 10, PALE, HORIZONTAL_ALIGNMENT_RIGHT)
	_draw_text(Vector2(_map_rect.position.x + _map_rect.size.x, _map_rect.position.y - 8), "EAST  /  m", 10, PALE, HORIZONTAL_ALIGNMENT_RIGHT)
	_draw_text(Vector2(_map_rect.position.x - 10, _map_rect.end.y + 13), "SOUTH", 9, MUTED, HORIZONTAL_ALIGNMENT_RIGHT)


func _draw_landmarks() -> void:
	var box_w := clampf(_map_rect.size.x * 0.19, 120.0, 170.0)
	var box_h := 48.0
	var font_size := int(clampf(_map_rect.size.x * 0.018, 10.0, 14.0))
	for i in LANDMARKS.size():
		var site: Array = LANDMARKS[i]
		var marker := _map_point(float(site[1]), float(site[2]))
		var offset: Vector2 = site[4] * (_map_rect.size.x / 920.0)
		var panel_center := marker + offset
		var panel := Rect2(panel_center - Vector2(box_w * 0.5, box_h * 0.5), Vector2(box_w, box_h))
		panel.position.x = clampf(panel.position.x, _map_rect.position.x + 3, _map_rect.end.x - box_w - 3)
		panel.position.y = clampf(panel.position.y, _map_rect.position.y + 3, _map_rect.end.y - box_h - 3)
		var anchor := Vector2(clampf(marker.x, panel.position.x, panel.end.x), clampf(marker.y, panel.position.y, panel.end.y))
		draw_line(marker, anchor, Color("f2d48d", 0.92), 1.0, true)
		draw_rect(panel, Color("0d0c09", 0.93), true)
		draw_rect(panel, Color("d2a752"), false, 1.0)
		draw_circle(marker, 11.0, Color("100e0b"))
		draw_arc(marker, 11.0, 0.0, TAU, 32, GOLD, 1.7, true)
		_draw_text(marker + Vector2(0, 4), str(i + 1), 12, GOLD, HORIZONTAL_ALIGNMENT_CENTER, 18)
		var lines := str(site[5]).split("\n")
		var text_y := panel.position.y + (14.0 if lines.size() > 1 else 21.0)
		for line in lines:
			_draw_text(Vector2(panel.position.x + 4, text_y), line.to_upper(), font_size, PALE,
				HORIZONTAL_ALIGNMENT_CENTER, box_w - 8)
			text_y += font_size + 1
		_draw_text(Vector2(panel.position.x + 4, panel.end.y - 4), str(site[3]), font_size - 1, GOLD,
			HORIZONTAL_ALIGNMENT_CENTER, box_w - 8)


func _draw_compass_and_scale() -> void:
	var compass := Vector2(minf(size.x - 72.0, _map_rect.end.x + 50.0), _map_rect.position.y + 55.0)
	_draw_text(compass + Vector2(0, -22), "N", 18, PALE, HORIZONTAL_ALIGNMENT_CENTER, 24)
	draw_line(compass + Vector2(0, -12), compass + Vector2(0, 17), GOLD, 2.0, true)
	draw_colored_polygon(PackedVector2Array([compass + Vector2(0, -12), compass + Vector2(-6, 3), compass + Vector2(0, 0), compass + Vector2(6, 3)]), PALE)
	draw_colored_polygon(PackedVector2Array([compass + Vector2(0, 17), compass + Vector2(-4, 5), compass + Vector2(0, 8), compass + Vector2(4, 5)]), GOLD)
	var scale_y := _map_rect.end.y + 30.0
	var scale_x := _map_rect.position.x + _map_rect.size.x - 165.0
	var scale_width := _map_rect.size.x * 100.0 / 360.0
	draw_line(Vector2(scale_x, scale_y), Vector2(scale_x + scale_width, scale_y), PALE, 2.0, true)
	for f in [0.0, 0.5, 1.0]:
		var tick_x: float = scale_x + scale_width * float(f)
		draw_line(Vector2(tick_x, scale_y - 5), Vector2(tick_x, scale_y + 5), PALE, 1.2, true)
	_draw_text(Vector2(scale_x, scale_y + 19), "0", 10, PALE)
	_draw_text(Vector2(scale_x + scale_width * 0.5, scale_y + 19), "50", 10, PALE, HORIZONTAL_ALIGNMENT_CENTER, 20)
	_draw_text(Vector2(scale_x + scale_width, scale_y + 19), "100 m", 10, PALE, HORIZONTAL_ALIGNMENT_RIGHT)


func _draw_line_sample(a: Vector2, b: Vector2, kind: String, thickness: float) -> void:
	var color := Color("f3d28e") if kind == "main" else Color("e2bd75")
	if kind == "main":
		draw_line(a, b, Color("35271b"), thickness + 2.0, true)
		draw_line(a, b, color, thickness, true)
	else:
		var dash := 8.0 if kind == "path" else 1.5
		var gap := 4.0 if kind == "path" else 3.0
		var length := a.distance_to(b)
		var cursor := 0.0
		while cursor < length:
			var end := minf(cursor + dash, length)
			draw_line(a.lerp(b, cursor / length), a.lerp(b, end / length), color, thickness, true)
			cursor += dash + gap


func _map_point(easting: float, northing: float) -> Vector2:
	var scale := _map_rect.size.x / 360.0
	return _map_rect.position + Vector2(easting * scale, (360.0 - northing) * scale)


func _draw_rule(x: float, y: float, width: float) -> void:
	draw_line(Vector2(x, y), Vector2(x + width, y), Color("b88741", 0.72), 1.0)


func _draw_text(pos: Vector2, text: String, font_size: int, color: Color,
		alignment: HorizontalAlignment = HORIZONTAL_ALIGNMENT_LEFT, width: float = -1.0) -> void:
	draw_string(_font, pos, text, alignment, width, font_size, color)
