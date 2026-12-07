extends Node
## Topographic maps of the open world for the World Bible (docs/world_bible/maps/). Not a pass/fail check.
## Windowed (draws the labels in a SubViewport). Loads the open world (levels/realm/realm.tscn) with every zone,
## reads each zone's ground every 1 m in realm metres and saves user://shots/topo_<name>.png:
##   topo_realm.png       all three zones in place, north up
##   topo_<zone id>.png   one zone, 2 px per metre
## Colours: height tints (dark marsh green low, ochre, brown, pale stone high) over hill shading lit from the
## north-west; thin contours every 2 m, bold every 10 m. Labels: every shrine (its in-game name) plus the
## landmarks in LANDMARKS (realm metres).
##   Godot --path . --resolution 1600x900 --script res://tests/run.gd -- visual_world_topo

const ZONES := {"tithelands": "Tithelands", "highcrown": "Highcrown", "sallow_mire": "SallowMire"}
const ZONE_TITLES := {"tithelands": "The Tithelands", "highcrown": "Highcrown", "sallow_mire": "The Sallow Mire"}
const FONT_PATH := "C:/Windows/Fonts/georgia.ttf"

## [name, realm x, realm z]
const LANDMARKS := [
	["Village", -4.0, 118.0],
	["Ruined Chapel", -49.0, 160.0],
	["Watchtower Crag", 105.0, 26.0],
	["West Scarp", -150.0, -20.0],
	["The Gullet (quarry)", -150.0, -96.0],
	["Knight's Gap", 0.0, -120.0],
	["Outpost", 0.0, -160.0],
	["Great Gate", 0.0, -327.4],
	["Great Hall", 0.0, -458.8],
	["Chapel", -59.4, -455.2],
	["The Keep", 0.0, -496.5],
	["Sunken Chapel", 12.0, -958.0],
]

## The whole-realm map shows only these (realm metres).
const REALM_LABELS := [
	["THE TITHELANDS", -60.0, 60.0],
	["HIGHCROWN", -150.0, -380.0],
	["THE SALLOW MIRE", -40.0, -780.0],
	["Village", -4.0, 118.0],
	["The Gullet", -150.0, -96.0],
	["Watchtower Crag", 105.0, 26.0],
	["Outpost", 0.0, -160.0],
	["Great Gate", 0.0, -327.4],
	["The Keep", 0.0, -496.5],
	["Postern Stair", 36.0, -650.0],
	["Sunken Chapel", 12.0, -958.0],
]

var _font: FontFile
var _placed: Array[Rect2] = []
var _lo := INF
var _hi := -INF


func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("user://shots"))
	_font = FontFile.new()
	_font.load_dynamic_font(FONT_PATH)
	var scene: Node = load("res://levels/realm/realm.tscn").instantiate()
	get_tree().root.add_child(scene)
	await _frames(30)
	var realm := get_tree().get_first_node_in_group(&"realm")
	for id: String in ZONES:
		realm.call(&"ensure", id, 100000.0)
	var t0 := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < 180000:
		var all := true
		for id: String in ZONES:
			if not realm.call(&"is_loaded", id):
				all = false
		if all:
			break
		await get_tree().process_frame
	await _frames(120)

	# The zones' terrains and their squares in realm metres.
	var zones := []  # [id, ZoneTerrain, Rect2 (x, z)]
	for n in get_tree().get_nodes_in_group(&"zone_terrain"):
		var t := n as ZoneTerrain
		if t == null:
			continue
		for zid: String in ZONES:
			if t.get_parent().name == ZONES[zid]:
				var half := t.size * 0.5
				zones.append([zid, t, Rect2(t.global_position.x - half, t.global_position.z - half, t.size, t.size)])
	if zones.is_empty():
		push_error("no zone terrains")
		get_tree().quit()
		return
	var bounds: Rect2 = zones[0][2]
	for z in zones:
		bounds = bounds.merge(z[2])
	var w := int(bounds.size.x) + 1
	var hgt := int(bounds.size.y) + 1
	var h := PackedFloat32Array()
	h.resize(w * hgt)
	var zid_at := PackedByteArray()
	zid_at.resize(w * hgt)
	for j in hgt:
		for i in w:
			var x := bounds.position.x + i
			var zz := bounds.position.y + j
			var best := -1
			var best_d := INF
			for k in zones.size():
				var r: Rect2 = zones[k][2]
				if r.has_point(Vector2(x, zz)):
					var d := r.get_center().distance_squared_to(Vector2(x, zz))
					if d < best_d:
						best_d = d
						best = k
			if best < 0:
				h[j * w + i] = NAN
				zid_at[j * w + i] = 255
				continue
			var t: ZoneTerrain = zones[best][1]
			var v := t.height_at(x - t.global_position.x, zz - t.global_position.z) + t.global_position.y
			h[j * w + i] = v
			zid_at[j * w + i] = best
			_lo = minf(_lo, v)
			_hi = maxf(_hi, v)
	print("topo: %d x %d m, ground %.1f .. %.1f m" % [w, hgt, _lo, _hi])
	var img := _paint(h, w, hgt)

	var labels := []
	for n in get_tree().get_nodes_in_group(&"interactables"):
		if n is Shrine:
			var p := (n as Node3D).global_position
			labels.append([String((n as Shrine).shrine_name), p.x, p.z, true])
	for l in LANDMARKS:
		labels.append([l[0], l[1], l[2], false])

	var realm_labels := []
	for l in REALM_LABELS:
		realm_labels.append([l[0], l[1], l[2], false])
	await _compose(img, bounds, Rect2(bounds), 1.5, "The Realm", realm_labels, "topo_realm", 17)
	for z in zones:
		var r: Rect2 = z[2]
		await _compose(img, bounds, r, 2.0, ZONE_TITLES[z[0]], labels, "topo_" + String(z[0]), 15)
	get_tree().quit()


## Height tint x hill shade, with contours.
func _paint(h: PackedFloat32Array, w: int, hgt: int) -> Image:
	var img := Image.create(w, hgt, false, Image.FORMAT_RGB8)
	var light := Vector3(-1.0, 1.3, -1.0).normalized()
	for j in hgt:
		for i in w:
			var k := j * w + i
			var v := h[k]
			if is_nan(v):
				img.set_pixel(i, j, Color(0.09, 0.09, 0.10))
				continue
			var vr := h[j * w + mini(i + 1, w - 1)]
			var vl := h[j * w + maxi(i - 1, 0)]
			var vd := h[mini(j + 1, hgt - 1) * w + i]
			var vu := h[maxi(j - 1, 0) * w + i]
			if is_nan(vr): vr = v
			if is_nan(vl): vl = v
			if is_nan(vd): vd = v
			if is_nan(vu): vu = v
			var nrm := Vector3(-(vr - vl) * 0.5, 1.0, -(vd - vu) * 0.5).normalized()
			var shade := clampf(0.45 + 0.75 * nrm.dot(light), 0.25, 1.2)
			var c := _tint((v - _lo) / maxf(_hi - _lo, 0.01)) * shade
			var band := floori(v / 2.0)
			var edge := (floori(vr / 2.0) != band) or (floori(vd / 2.0) != band)
			if edge:
				var major := posmod(maxi(band, floori(vr / 2.0)), 5) == 0 or posmod(maxi(band, floori(vd / 2.0)), 5) == 0
				c = c.darkened(0.5 if major else 0.18)
			img.set_pixel(i, j, Color(clampf(c.r, 0, 1), clampf(c.g, 0, 1), clampf(c.b, 0, 1)))
	return img


func _tint(t: float) -> Color:
	var stops := [
		[0.0, Color(0.20, 0.30, 0.30)],
		[0.12, Color(0.33, 0.44, 0.33)],
		[0.30, Color(0.55, 0.60, 0.40)],
		[0.50, Color(0.72, 0.65, 0.44)],
		[0.72, Color(0.62, 0.48, 0.36)],
		[1.0, Color(0.88, 0.85, 0.80)],
	]
	t = clampf(t, 0.0, 1.0)
	for s in range(1, stops.size()):
		if t <= stops[s][0]:
			var a: float = stops[s - 1][0]
			var b: float = stops[s][0]
			return (stops[s - 1][1] as Color).lerp(stops[s][1], (t - a) / (b - a))
	return stops[-1][1]


## Crop `area` (realm metres) out of the full map, scale it, and draw title, labels, legend, scale bar and north.
func _compose(full: Image, bounds: Rect2, area: Rect2, scale: float, title: String, labels: Array, out: String, font_size: int) -> void:
	var ox := int(area.position.x - bounds.position.x)
	var oz := int(area.position.y - bounds.position.y)
	var crop := full.get_region(Rect2i(ox, oz, int(area.size.x), int(area.size.y)))
	var mw := int(area.size.x * scale)
	var mh := int(area.size.y * scale)
	crop.resize(mw, mh, Image.INTERPOLATE_BILINEAR)
	var top := 64
	var bottom := 92
	var side := 24
	var vp := SubViewport.new()
	vp.size = Vector2i(mw + side * 2, mh + top + bottom)
	vp.transparent_bg = false
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(vp)
	var bg := ColorRect.new()
	bg.color = Color(0.09, 0.09, 0.10)
	bg.size = Vector2(vp.size)
	vp.add_child(bg)
	var tr := TextureRect.new()
	tr.texture = ImageTexture.create_from_image(crop)
	tr.position = Vector2(side, top)
	tr.size = Vector2(mw, mh)
	vp.add_child(tr)
	_label(vp, title, Vector2(side, 14), 30, Color(0.93, 0.88, 0.76))
	_label(vp, "N", Vector2(vp.size.x - side - 26, 8), 26, Color(0.93, 0.88, 0.76))
	_label(vp, "▲", Vector2(vp.size.x - side - 25, 34), 18, Color(0.85, 0.72, 0.45))
	_placed.clear()
	for l in labels:
		var p := Vector2((l[1] - area.position.x) * scale + side, (l[2] - area.position.y) * scale + top)
		if p.x < side or p.y < top or p.x > side + mw or p.y > top + mh:
			continue
		var dot := ColorRect.new()
		dot.color = Color(0.95, 0.80, 0.40) if l[3] else Color(0.95, 0.93, 0.88)
		dot.size = Vector2(7, 7)
		dot.position = p - Vector2(3.5, 3.5)
		vp.add_child(dot)
		var tw := _font.get_string_size(l[0], HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x + 8.0
		var lp := p + Vector2(7, -font_size * 0.75)
		var tries := [Vector2.ZERO, Vector2(0, font_size + 3), Vector2(0, -(font_size + 3)), Vector2(-tw - 14, 0),
			Vector2(0, 2 * (font_size + 3)), Vector2(-tw - 14, font_size + 3), Vector2(0, -2 * (font_size + 3))]
		var chosen := lp
		for off: Vector2 in tries:
			var rr := Rect2(lp + off, Vector2(tw, font_size + 4))
			var hit := false
			for q in _placed:
				if q.intersects(rr):
					hit = true
					break
			if not hit:
				chosen = lp + off
				break
		_placed.append(Rect2(chosen, Vector2(tw, font_size + 4)))
		_label(vp, l[0], chosen, font_size, dot.color)
	# Legend: height bar.
	var ly := top + mh + 22
	var bar := Image.create(256, 1, false, Image.FORMAT_RGB8)
	for i in 256:
		bar.set_pixel(i, 0, _tint(i / 255.0))
	var bt := TextureRect.new()
	bt.texture = ImageTexture.create_from_image(bar)
	bt.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	bt.stretch_mode = TextureRect.STRETCH_SCALE
	bt.position = Vector2(side, ly)
	bt.size = Vector2(minf(260, mw * 0.4), 14)
	vp.add_child(bt)
	_label(vp, "%.0f m" % _lo, Vector2(side, ly + 18), 14, Color(0.8, 0.78, 0.72))
	_label(vp, "%.0f m" % _hi, Vector2(side + bt.size.x - 34, ly + 18), 14, Color(0.8, 0.78, 0.72))
	_label(vp, "contours 2 m, bold 10 m", Vector2(side, ly + 40), 13, Color(0.65, 0.63, 0.58))
	# Scale bar: 100 m.
	var sb := ColorRect.new()
	sb.color = Color(0.93, 0.88, 0.76)
	sb.size = Vector2(100.0 * scale, 4)
	sb.position = Vector2(vp.size.x - side - sb.size.x, ly + 6)
	vp.add_child(sb)
	_label(vp, "100 m", Vector2(sb.position.x, ly + 16), 14, Color(0.8, 0.78, 0.72))
	_label(vp, "shrines in gold", Vector2(sb.position.x - 4, ly + 40), 13, Color(0.95, 0.80, 0.40))
	await _frames(4)
	vp.get_texture().get_image().save_png("user://shots/%s.png" % out)
	print("saved ", out)
	vp.queue_free()
	await _frames(2)


func _label(parent: Node, text: String, pos: Vector2, size: int, col: Color) -> void:
	var l := Label.new()
	l.text = text
	l.position = pos
	l.add_theme_font_override(&"font", _font)
	l.add_theme_font_size_override(&"font_size", size)
	l.add_theme_color_override(&"font_color", col)
	l.add_theme_color_override(&"font_outline_color", Color(0.05, 0.05, 0.05))
	l.add_theme_constant_override(&"outline_size", 5)
	parent.add_child(l)


func _frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame
