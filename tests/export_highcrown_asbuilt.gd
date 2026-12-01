extends Node
## Highcrown's as-built maps, drawn from the layout (levels/highcrown/highcrown_layout.gd) and the route
## data (tests/highcrown_routes.gd): MASTER_PLAN section 0 convention: north up, x east, z south, a 50 m
## grid, pixel = (world + 230) x 4.4522 on the 2048 x 2048 whole-zone map. Every label is the scene's name
## (the HALLS / ROOMS / GATE_DOORS / SHRINES / CHESTS names). tests/highcrown_map_check.gd compares those
## names and numbers with the real scene.
##   Godot --path . --script res://tests/run.gd -- export_highcrown_asbuilt
## Writes docs/highcrown/HIGHCROWN_AS_BUILT.png and docs/highcrown/HIGHCROWN_AS_BUILT_FLOORS.png.

const L := preload("res://levels/highcrown/highcrown_layout.gd")
const R := preload("res://tests/highcrown_routes.gd")
const PX := 2048
const SC := 2048.0 / 460.0

const C_BG := Color(0.07, 0.075, 0.07)
const C_MAIN := Color(1.0, 0.82, 0.2)        # the main route (R1)
const C_ALT := Color(0.3, 0.8, 1.0)          # alternate routes (R2 to R8)
const C_SECRET := Color(1.0, 0.3, 0.9)       # secret walls
const C_LOCK := Color(1.0, 0.55, 0.1)        # locked doors that open by hand
const C_FLAG := Color(1.0, 0.25, 0.2)        # gates that open on a boss's death
const C_SHRINE := Color(0.35, 1.0, 0.45)
const C_BOSS := Color(1.0, 0.1, 0.1)
const C_CHEST := Color(1.0, 0.95, 0.35)
const C_TEXT := Color(1.0, 0.97, 0.85)

var c: Control
var win := Rect2(-230, -230, 460, 460)
var org := Vector2.ZERO
var sc := SC
var placed: Array[Rect2] = []
var font: Font
var routes_data: Array = []
var ug_alpha := 0.8


func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	font = ThemeDB.fallback_font
	routes_data = R.routes()
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://docs/highcrown"))
	await _export_main()
	await _export_floors()
	print("RESULT done")
	get_tree().quit()


func _viewport(size: Vector2i) -> SubViewport:
	var vp := SubViewport.new()
	vp.size = size
	vp.transparent_bg = false
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(vp)
	return vp


func _save(vp: SubViewport, rel: String) -> void:
	for i in 6:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	var path := ProjectSettings.globalize_path("res://" + rel)
	vp.get_texture().get_image().save_png(path)
	print("RESULT saved ", path)
	vp.queue_free()


# ---- helpers ------------------------------------------------------------------------------------

func _p(x: float, z: float) -> Vector2:
	return org + (Vector2(x, z) - win.position) * sc


func _pv(v: Vector2) -> Vector2:
	return _p(v.x, v.y)


func _rect_w(x0: float, z0: float, x1: float, z1: float, fill: Color, line := Color(0, 0, 0, 0), lw := 1.5) -> void:
	var a := _p(minf(x0, x1), minf(z0, z1))
	var b := _p(maxf(x0, x1), maxf(z0, z1))
	if fill.a > 0.0:
		c.draw_rect(Rect2(a, b - a), fill, true)
	if line.a > 0.0:
		c.draw_rect(Rect2(a, b - a), line, false, lw)


func _centered(cx: float, cz: float, w: float, d: float, fill: Color, line := Color(0, 0, 0, 0), lw := 1.5) -> void:
	_rect_w(cx - w * 0.5, cz - d * 0.5, cx + w * 0.5, cz + d * 0.5, fill, line, lw)


## Outlined text. `anchor` is the pixel point; the label is centred on it and nudged until it clears the
## labels already placed (so the map stays readable).
func _text(s: String, anchor: Vector2, size: int, col := C_TEXT, nudge := true) -> void:
	var lines := s.split("\n")
	var w := 0.0
	for ln in lines:
		w = maxf(w, font.get_string_size(ln, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x)
	var h := float(size) * 1.15 * lines.size()
	var best := Rect2(anchor - Vector2(w * 0.5, h * 0.5), Vector2(w, h))
	if nudge:
		var tries: Array[Vector2] = [Vector2.ZERO]
		for k in range(1, 7):
			var dy := h * 0.95 * k
			tries.append(Vector2(0, dy))
			tries.append(Vector2(0, -dy))
			tries.append(Vector2((w * 0.5 + 6.0) * k * 0.7, 0))
			tries.append(Vector2(-(w * 0.5 + 6.0) * k * 0.7, 0))
		for t in tries:
			var r := Rect2(anchor + t - Vector2(w * 0.5, h * 0.5), Vector2(w, h))
			var hit := false
			for q in placed:
				if q.intersects(r):
					hit = true
					break
			if not hit:
				best = r
				break
	placed.append(best.grow(1.0))
	var y := best.position.y + size
	for ln in lines:
		var lw := font.get_string_size(ln, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x
		var pos := Vector2(best.position.x + (w - lw) * 0.5, y)
		c.draw_string_outline(font, pos, ln, HORIZONTAL_ALIGNMENT_LEFT, -1, size, 5, Color(0, 0, 0, 0.95))
		c.draw_string(font, pos, ln, HORIZONTAL_ALIGNMENT_LEFT, -1, size, col)
		y += size * 1.15


func _label_at(s: String, x: float, z: float, size: int, col := C_TEXT) -> void:
	_text(s, _p(x, z), size, col)


func _poly(pts: Array, col: Color, width: float, closed := false) -> void:
	var arr := PackedVector2Array()
	for q in pts:
		arr.append(_pv(q))
	if closed and arr.size() > 0:
		arr.append(arr[0])
	if arr.size() >= 2:
		c.draw_polyline(arr, col, width, true)


func _dashed(a: Vector2, b: Vector2, col: Color, width: float) -> void:
	c.draw_dashed_line(_pv(a), _pv(b), col, width, 8.0)


func _level_of(y: float, z: float) -> String:
	if is_nan(y):
		return "L1" if z > -5.4 else "L2"
	if y <= 0.0:
		return "B1"
	if y < 22.0:
		return "L1"
	if y < 28.0:
		return "L2"
	if y < 44.0:
		return "L1" if z > -5.4 else "L3"
	if y < 56.0:
		return "L3"
	return "L4"


func _marker(x: float, z: float, shape: String, col: Color, r: float) -> void:
	var q := _p(x, z)
	match shape:
		"sq":
			c.draw_rect(Rect2(q - Vector2(r, r), Vector2(r, r) * 2.0), col, true)
			c.draw_rect(Rect2(q - Vector2(r, r), Vector2(r, r) * 2.0), Color.BLACK, false, 1.5)
		"dia":
			var pts := PackedVector2Array([q + Vector2(0, -r * 1.3), q + Vector2(r * 1.3, 0), q + Vector2(0, r * 1.3), q + Vector2(-r * 1.3, 0)])
			c.draw_colored_polygon(pts, col)
			pts.append(pts[0])
			c.draw_polyline(pts, Color.BLACK, 1.5)
		"star":
			var pts2 := PackedVector2Array()
			for i in 10:
				var ang := -PI * 0.5 + i * PI / 5.0
				var rr := r * 1.6 if i % 2 == 0 else r * 0.7
				pts2.append(q + Vector2(cos(ang), sin(ang)) * rr)
			c.draw_colored_polygon(pts2, col)
			pts2.append(pts2[0])
			c.draw_polyline(pts2, Color.BLACK, 1.5)
		_:
			c.draw_circle(q, r, col)
			c.draw_arc(q, r, 0, TAU, 20, Color.BLACK, 1.5)


func _arrow(a: Vector2, b: Vector2, col: Color, width: float) -> void:
	var pa := _pv(a)
	var pb := _pv(b)
	c.draw_line(pa, pb, col, width, true)
	var d := (pb - pa).normalized()
	if d == Vector2.ZERO:
		return
	var n := Vector2(-d.y, d.x)
	var h := width * 2.6 + 4.0
	c.draw_colored_polygon(PackedVector2Array([pb, pb - d * h + n * h * 0.55, pb - d * h - n * h * 0.55]), col)


## Which way a gate's "open from here" side points, in the world (yaw degrees about y; local -Z).
func _open_dir(yaw_deg: float) -> Vector2:
	var t := deg_to_rad(yaw_deg)
	return Vector2(-sin(t), -cos(t))


func _grid(step: float, major: float, label_size: int) -> void:
	var x0 := floorf(win.position.x / step) * step
	var x := x0
	while x <= win.end.x:
		var maj := fmod(absf(x), major) < 0.01
		c.draw_line(_p(x, win.position.y), _p(x, win.end.y), Color(1, 1, 1, 0.22 if maj else 0.08), 1.2 if maj else 1.0)
		if maj:
			_text("x %d" % int(x), _p(x, win.position.y) + Vector2(0, label_size + (60 if win.size.x > 400 else 0)), label_size, Color(0.75, 0.8, 0.9), false)
		x += step
	var z0 := floorf(win.position.y / step) * step
	var z := z0
	while z <= win.end.y:
		var maj2 := fmod(absf(z), major) < 0.01
		c.draw_line(_p(win.position.x, z), _p(win.end.x, z), Color(1, 1, 1, 0.22 if maj2 else 0.08), 1.2 if maj2 else 1.0)
		if maj2:
			_text("z %d" % int(z), _p(win.position.x, z) + Vector2(label_size * 1.6, -2), label_size, Color(0.75, 0.8, 0.9), false)
		z += step


# ---- what is where (shared by the main map and the floor panels) ------------------------------------

func _ground_of_hall(h: Array) -> float:
	return 24.0 if float(h[2]) < -5.4 else 12.0


func _hall_fill(h: Array) -> Color:
	var opened: bool = h[8].has("open") if h.size() > 8 else false
	var base := Color(0.62, 0.55, 0.42) if _ground_of_hall(h) < 20.0 else Color(0.55, 0.55, 0.62)
	return Color(base.r, base.g, base.b, 0.45 if opened else 0.85)


func _depth_col(y: float) -> Color:
	var t := clampf((12.0 - y) / 18.0, 0.0, 1.0)
	return Color(0.35, 0.55, 0.85).lerp(Color(0.6, 0.15, 0.2), t)


func _draw_terrain(detail: bool) -> void:
	for t: Array in L.TERRACES:
		var col := Color(0.27, 0.3, 0.2, 0.9)
		match int(t[4]):
			6: col = Color(0.3, 0.32, 0.2) if float(t[1]) > 90.0 else Color(0.34, 0.33, 0.26)
			1: col = Color(0.14, 0.14, 0.12)
			12: col = Color(0.40, 0.37, 0.30)
			24: col = Color(0.36, 0.37, 0.40)
		_rect_w(t[0], t[1], t[2], t[3], col)
	# the gorge of the Crown Water (east), the North Ravine, the Midden and Westfoot
	_rect_w(L.RIVER_X - 14.0, -230, 230, 230, Color(0.12, 0.2, 0.3, 0.9))
	_rect_w(-222.0, -128.0, -96.0, -104.6, Color(0.05, 0.05, 0.05), Color(0.7, 0.3, 0.2), 1.5)
	_rect_w(-150.0, -112.0, -106.0, -8.0, Color(0.30, 0.25, 0.2, 0.9), Color(0.5, 0.4, 0.3), 1.2)
	_rect_w(-150.0, -8.0, -137.5, 101.0, Color(0.32, 0.30, 0.22, 0.9), Color(0.5, 0.45, 0.3), 1.2)
	if detail:
		_label_at("Crown Water gorge", 190.0, -60.0, 17, Color(0.6, 0.8, 1.0))
		_label_at("NORTH RAVINE (X8)", -160.0, -116.0, 15, Color(1.0, 0.6, 0.5))
		_label_at("MIDDEN (X6)", -128.0, -60.0, 15)
		_label_at("WESTFOOT (X5)", -144.0, 40.0, 14)


func _draw_walls(width_scale := 1.0) -> void:
	for w: Array in L.WALLS:
		var a: Vector2 = w[0]
		var b: Vector2 = w[1]
		c.draw_line(_pv(a), _pv(b), Color(0.78, 0.76, 0.7), maxf(2.0, float(w[3]) * sc * width_scale))
	for t: Array in L.TOWERS:
		var q := _p(t[0], t[1])
		var r: float = float(t[2]) * sc
		if String(t[5]) == "round":
			c.draw_circle(q, r, Color(0.86, 0.84, 0.78))
			c.draw_arc(q, r, 0, TAU, 28, Color.BLACK, 1.5)
		else:
			c.draw_rect(Rect2(q - Vector2(r, r), Vector2(r, r) * 2.0), Color(0.86, 0.84, 0.78))
			c.draw_rect(Rect2(q - Vector2(r, r), Vector2(r, r) * 2.0), Color.BLACK, false, 1.5)
	for g: Array in L.GATES:
		var q2 := _p(g[1], g[2])
		c.draw_rect(Rect2(q2 - Vector2(float(g[4]) * sc * 0.5, 4.0), Vector2(float(g[4]) * sc, 8.0)), Color(0.15, 0.1, 0.05))
	for b: Array in L.BREACHES:
		c.draw_circle(_p(b[0], b[1]), 5.0, Color(0.9, 0.3, 0.2))


func _draw_halls(only_ground := -1.0, size := 15, with_names := true) -> void:
	for h: Array in L.HALLS:
		var gy := _ground_of_hall(h)
		if only_ground > 0.0 and absf(gy - only_ground) > 0.5:
			continue
		_centered(h[1], h[2], h[4], h[5], _hall_fill(h), Color(0.1, 0.08, 0.05), 2.0)
		if with_names:
			_label_at(String(h[0]), h[1], h[2], size)


func _draw_keep(fill: Color, name_label := true, size := 17) -> void:
	_centered(L.KEEP.x, L.KEEP.y, L.KEEP_SIZE.x, L.KEEP_SIZE.z, fill, Color(0.1, 0.08, 0.05), 2.5)
	if name_label:
		_label_at("KEEP\nK1 24 / K2 35\nK3 46 / K4 57", L.KEEP.x, L.KEEP.y, size, Color(1, 1, 1))


func _draw_rooms(size := 14, with_names := true) -> void:
	for r: Array in L.ROOMS:
		var col := _depth_col(float(r[3]))
		col.a = ug_alpha
		_centered(r[1], r[2], r[4], r[5], col, Color(0.05, 0.05, 0.1), 2.0)
		if with_names:
			_label_at("%s\n%d m" % [r[0], int(r[3])], r[1], r[2], size)
	for t: Array in L.TUNNELS:
		var pts: Array = t[1]
		var miny := 99.0
		for q: Vector3 in pts:
			miny = minf(miny, q.y)
		if miny > 0.0:
			continue
		var col2 := _depth_col(miny)
		col2.a = ug_alpha
		for i in pts.size() - 1:
			var a: Vector3 = pts[i]
			var b: Vector3 = pts[i + 1]
			c.draw_line(_p(a.x, a.z), _p(b.x, b.z), col2, maxf(2.5, float(t[2]) * sc), true)
	# stairs / ladders
	for lad: Array in L.LADDERS:
		var f: Vector3 = lad[1]
		_marker(f.x, f.z, "sq", Color(0.9, 0.9, 0.9), 4.0)


func _draw_tunnel_names(size := 13) -> void:
	for t: Array in L.TUNNELS:
		var pts: Array = t[1]
		var miny := 99.0
		for q: Vector3 in pts:
			miny = minf(miny, q.y)
		if miny > 0.0:
			continue
		var best := 0.0
		var at := Vector2.ZERO
		for i in pts.size() - 1:
			var a: Vector3 = pts[i]
			var b: Vector3 = pts[i + 1]
			var ln := Vector2(a.x - b.x, a.z - b.z).length()
			if ln > best:
				best = ln
				at = Vector2((a.x + b.x) * 0.5, (a.z + b.z) * 0.5)
		var rise := ""
		var first: Vector3 = pts[0]
		var last: Vector3 = pts[pts.size() - 1]
		if absf(first.y - last.y) > 1.0:
			rise = "  %d to %d" % [int(first.y), int(last.y)]
		_label_at(String(t[0]) + rise, at.x, at.y, size, Color(0.8, 0.9, 1.0))


func _draw_stairs(level: String, size := 12) -> void:
	for s: Array in L.STAIRS:
		var a: Vector3 = s[0]
		var b: Vector3 = s[1]
		if level != "" and _level_of(a.y, a.z) != level and _level_of(b.y, b.z) != level:
			continue
		_arrow(Vector2(a.x, a.z), Vector2(b.x, b.z), Color(1, 1, 1, 0.9), 3.0)
		if size > 0:
			_label_at("%d>%d" % [int(a.y), int(b.y)], (a.x + b.x) * 0.5 + 3.0, (a.z + b.z) * 0.5, size, Color(1, 1, 0.9))
	for br: Array in L.BRIDGES:
		var a2: Vector3 = br[0]
		var b2: Vector3 = br[1]
		if level != "" and _level_of(a2.y, a2.z) != level and _level_of(b2.y, b2.z) != level:
			continue
		c.draw_line(_p(a2.x, a2.z), _p(b2.x, b2.z), Color(0.7, 0.45, 0.2), maxf(4.0, float(br[2]) * sc), true)
		c.draw_line(_p(a2.x, a2.z), _p(b2.x, b2.z), Color(0, 0, 0), 1.0, true)
	for i in L.LEDGES.size():
		var pts: Array = L.LEDGES[i]
		var arr: Array = []
		for q: Vector3 in pts:
			arr.append(Vector2(q.x, q.z))
		var lo: Vector3 = pts[0]
		var hi: Vector3 = pts[pts.size() - 1]
		if level == "" or _level_of(lo.y, lo.z) == level or _level_of(hi.y, hi.z) == level:
			_poly(arr, Color(0.75, 0.55, 0.3), 5.0)
			if size > 0:
				var mid: Vector3 = pts[pts.size() / 2]
				_label_at("LEDGES[%d] %d to %d" % [i, int(lo.y), int(hi.y)], mid.x + (14.0 if i == 0 else 16.0), mid.z, size, Color(0.95, 0.8, 0.55))


func _draw_locks(level: String, size := 12) -> void:
	for g: Array in L.GATE_DOORS:
		var pos: Vector3 = g[1]
		if level != "" and _level_of(pos.y, pos.z) != level:
			continue
		var flag_gate := String(g[5]) != ""
		var col := C_FLAG if flag_gate else C_LOCK
		_marker(pos.x, pos.z, "sq", col, 6.0)
		if not flag_gate:
			var d := _open_dir(float(g[6]))
			_arrow(Vector2(pos.x, pos.z), Vector2(pos.x, pos.z) + d * 4.0, col, 2.0)
		if size > 0:
			_label_at(String(g[0]), pos.x, pos.z, size, col.lightened(0.35))
	for sw: Array in L.SECRET_WALLS:
		var pos2: Vector3 = sw[2]
		if level != "" and _level_of(pos2.y, pos2.z) != level:
			continue
		_marker(pos2.x, pos2.z, "dia", C_SECRET, 6.0)
		if size > 0:
			_label_at(String(sw[0]), pos2.x, pos2.z, size, C_SECRET.lightened(0.3))
	for f: Array in L.FOG_GATES:
		var pos3: Vector3 = f[2]
		if level != "" and _level_of(pos3.y, pos3.z) != level:
			continue
		var half := float(f[3]) * 0.5
		c.draw_line(_p(pos3.x - half, pos3.z), _p(pos3.x + half, pos3.z), Color(0.9, 0.9, 1.0), 4.0)
		if size > 0:
			_label_at(String(f[0]), pos3.x, pos3.z + 3.0, size, Color(0.85, 0.9, 1.0))
	for lv: Array in L.LEVERS:
		var pl: Vector3 = lv[1]
		if level != "" and _level_of(pl.y, pl.z) != level:
			continue
		_marker(pl.x, pl.z, "circle", C_LOCK, 4.0)
		if size > 0:
			_label_at(String(lv[0]), pl.x, pl.z + 2.5, size, C_LOCK.lightened(0.35))


func _draw_shrines_bosses_chests(level: String, size := 12, chest_labels := true) -> void:
	for s: Array in L.SHRINES:
		var y: float = s[6]
		var lv := _level_of(y, float(s[4]))
		if level != "" and lv != level:
			continue
		_marker(s[3], s[4], "circle", C_SHRINE, 7.0)
		if size > 0:
			_label_at(String(s[0]), s[3], s[4], size, C_SHRINE.lightened(0.3))
	for b: Array in L.BOSS_ROOMS:
		var ctr: Vector3 = b[1]
		var sz: Vector3 = b[2]
		var lv2 := _level_of(ctr.y - sz.y * 0.5 + 1.0, ctr.z)
		if level != "" and lv2 != level and not (level == "L3" and String(b[0]) == "GreatHallArena"):
			continue
		_centered(ctr.x, ctr.z, sz.x, sz.z, Color(0, 0, 0, 0), C_BOSS, 2.5)
	var bosses := {"Warden": "Sir Odo Vane", "Aldous": "Aldous Grey", "Aubrecht": "Aubrecht"}
	for pk: Array in L.PACKS:
		if not bosses.has(String(pk[0])):
			continue
		var opts: Dictionary = pk[3]
		var py: float = opts.get("y", NAN)
		if String(pk[0]) == "Warden":
			py = 6.0
		if level != "" and _level_of(py, float(pk[2])) != level:
			continue
		_marker(pk[1], pk[2], "star", C_BOSS, 7.0)
		if size > 0:
			_label_at("BOSS " + String(bosses[String(pk[0])]), pk[1], pk[2] + 4.0, size + 1, Color(1.0, 0.6, 0.55))
	for ch: Array in L.CHESTS:
		var cp: Vector3 = ch[1]
		if level != "" and _level_of(cp.y, cp.z) != level:
			continue
		_marker(cp.x, cp.z, "sq", C_CHEST, 4.0)
		if chest_labels and size > 0:
			_label_at(String(ch[0]).trim_prefix("Chest"), cp.x, cp.z + 2.5, maxi(10, size - 2), C_CHEST)


func _draw_routes(level: String, thick := 1.0, tags := true, tag_size := 15) -> void:
	for r: Dictionary in routes_data:
		var id := String(r["id"])
		var col := C_MAIN if id == "R1" else C_ALT
		var width := (6.0 if id == "R1" else 3.4) * thick
		var first_pt := Vector2.INF
		var last_pt := Vector2.INF
		for leg: Dictionary in r["legs"]:
			var pts: Array = leg["pts"]
			for i in pts.size() - 1:
				var a: Vector3 = pts[i]
				var b: Vector3 = pts[i + 1]
				var la := _level_of(a.y, a.z)
				var lb := _level_of(b.y, b.z)
				if level != "" and (la != level or lb != level):
					continue
				var pa := _p(a.x, a.z)
				var pb := _p(b.x, b.z)
				if id == "R1":
					c.draw_line(pa, pb, Color(0, 0, 0, 0.7), width + 3.0, true)
				else:
					c.draw_line(pa, pb, Color(0, 0, 0, 0.6), width + 2.0, true)
				c.draw_line(pa, pb, col, width, true)
				if first_pt == Vector2.INF:
					first_pt = Vector2(a.x, a.z)
				last_pt = Vector2(b.x, b.z)
		if tags and first_pt != Vector2.INF:
			_tag(id, first_pt, col, tag_size)
			if last_pt.distance_to(first_pt) > 12.0:
				_tag(id, last_pt, col, tag_size)


func _tag(text: String, wp: Vector2, col: Color, size: int) -> void:
	var q := _pv(wp)
	var w := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x + 10.0
	var r := Rect2(q - Vector2(w * 0.5, size * 0.7), Vector2(w, size * 1.4))
	for k in 6:
		var hit := false
		for qq in placed:
			if qq.intersects(r):
				hit = true
				break
		if not hit:
			break
		r.position.y += size * 1.5 * (1 if k % 2 == 0 else -1) * (k / 2 + 1)
	placed.append(r)
	c.draw_rect(r, Color(0, 0, 0, 0.85), true)
	c.draw_rect(r, col, false, 2.0)
	c.draw_string(font, Vector2(r.position.x + 5.0, r.position.y + size * 1.05), text, HORIZONTAL_ALIGNMENT_LEFT, -1, size, col)


func _title(s: String, size: int, pos: Vector2, col := Color(1, 1, 1)) -> void:
	c.draw_string_outline(font, pos, s, HORIZONTAL_ALIGNMENT_LEFT, -1, size, 6, Color.BLACK)
	c.draw_string(font, pos, s, HORIZONTAL_ALIGNMENT_LEFT, -1, size, col)


func _legend(origin: Vector2, size: int) -> void:
	var items: Array = [
		["line", C_MAIN, "R1 main route"],
		["line", C_ALT, "R2 to R8 alternate routes (tags show the id)"],
		["sq", C_LOCK, "locked door, opens by hand (arrow = the side you open it from)"],
		["sq", C_FLAG, "gate that opens on a boss's death (flag)"],
		["dia", C_SECRET, "secret wall (push to open)"],
		["circle", C_SHRINE, "shrine (checkpoint)"],
		["star", C_BOSS, "boss (red box = boss arena)"],
		["sq", C_CHEST, "chest"],
		["stair", Color.WHITE, "stairs (from y > to y)"],
		["bridge", Color(0.7, 0.45, 0.2), "bridge / ledge path"],
	]
	var y := origin.y
	for it: Array in items:
		var kind := String(it[0])
		var col: Color = it[1]
		var q := Vector2(origin.x + 14.0, y - size * 0.35)
		match kind:
			"line":
				c.draw_line(q - Vector2(12, 0), q + Vector2(12, 0), col, 5.0)
			"stair":
				c.draw_line(q - Vector2(12, 0), q + Vector2(10, 0), col, 3.0)
				c.draw_colored_polygon(PackedVector2Array([q + Vector2(14, 0), q + Vector2(5, -5), q + Vector2(5, 5)]), col)
			"bridge":
				c.draw_line(q - Vector2(12, 0), q + Vector2(12, 0), col, 5.0)
			"sq":
				c.draw_rect(Rect2(q - Vector2(6, 6), Vector2(12, 12)), col)
			"dia":
				c.draw_colored_polygon(PackedVector2Array([q + Vector2(0, -8), q + Vector2(8, 0), q + Vector2(0, 8), q + Vector2(-8, 0)]), col)
			"star":
				c.draw_circle(q, 7.0, col)
			_:
				c.draw_circle(q, 7.0, col)
		_title(String(it[2]), size, Vector2(origin.x + 36.0, y), Color(0.95, 0.95, 0.9))
		y += size * 1.5


# ---- the whole-zone map ---------------------------------------------------------------------------------

func _export_main() -> void:
	var vp := _viewport(Vector2i(PX, PX))
	c = Control.new()
	c.size = Vector2(PX, PX)
	c.clip_contents = true
	vp.add_child(c)
	c.draw.connect(_paint_main)
	c.queue_redraw()
	await _save(vp, "docs/highcrown/HIGHCROWN_AS_BUILT.png")


func _paint_main() -> void:
	win = Rect2(-230, -230, 460, 460)
	org = Vector2.ZERO
	sc = SC
	placed.clear()
	c.draw_rect(Rect2(0, 0, PX, PX), C_BG)
	_draw_terrain(true)
	_grid(50.0, 50.0, 14)
	_draw_walls()
	ug_alpha = 0.4
	_draw_rooms(14, false)
	ug_alpha = 0.8
	_draw_halls(-1.0, 15, true)
	_draw_keep(Color(0.5, 0.5, 0.58, 0.9), false)
	_label_at("KEEP (K1-K4)", L.KEEP.x, L.KEEP.y, 15, Color.WHITE)
	for r: Array in L.ROOMS:
		_label_at("%s (%d)" % [r[0], int(r[3])], r[1], r[2], 13, Color(0.6, 0.8, 1.0))
	_draw_stairs("", 0)
	_draw_routes("", 1.0, true, 16)
	_draw_locks("", 11)
	_draw_shrines_bosses_chests("", 12, false)
	# a few named places that are not in a list
	_label_at("SIEGE LINES (ground 6)", 0.0, 175.0, 22, Color(1, 1, 0.8))
	_label_at("OUTER APPROACH: drawbridge", 0.0, 104.0, 14)
	_label_at("Great Gate (GreatGate)", 0.0, 90.0, 14)
	_label_at("YardGate", 0.0, 51.0, 13)
	_label_at("OUTER BAILEY (12) / Drill Court", 0.0, 22.0, 20, Color(1, 1, 0.8))
	_label_at("INNER CASTLE (24)\ninner ward", -45.0, -12.0, 18, Color(1, 1, 0.8))
	_label_at("RuleGate (Rule Wall 44)", 0.0, -2.0, 13)
	_label_at("Scarp Ledges (X7)", -108.0, -45.0, 13, Color(0.95, 0.8, 0.55))
	_label_at("Cliff Path (X3)", 152.0, 52.0, 13, Color(0.95, 0.8, 0.55))
	_label_at("Gorge Tower", 135.0, 26.0, 12, Color(0.9, 0.9, 1.0))
	_label_at("Armoury Tower", 100.8, -5.4, 12, Color(0.9, 0.9, 1.0))
	_label_at("Noble Tower", 74.6, -57.0, 12, Color(0.9, 0.9, 1.0))
	_label_at("Scarp Tower", -100.8, -79.2, 12, Color(0.9, 0.9, 1.0))
	_label_at("to Tithelands", 120.6, 192.6, 16, Color(0.8, 1, 0.8))
	_label_at("to Sallow Mire", 36.0, -136.8, 16, Color(0.8, 1, 0.8))
	_label_at("Westscar (west hill, dead end)", -190.0, 20.0, 15)
	# the title and the legend
	_title("HIGHCROWN, AS BUILT (commit 15079f3)   north up, x east, z south, 50 m grid; px = (m + 230) x 4.4522", 22, Vector2(14, 28))
	_title("Rooms are labelled by their scene names. Beige = bailey (12), grey = inner castle (24), blue to red = underground (-1 to -6).", 16, Vector2(14, 52), Color(0.85, 0.85, 0.8))
	_legend(Vector2(24.0, PX - 330.0), 15)


# ---- the floor plans ---------------------------------------------------------------------------------------

func _export_floors() -> void:
	var vp := _viewport(Vector2i(PX, PX))
	var root := Control.new()
	root.size = Vector2(PX, PX)
	vp.add_child(root)
	var bg := ColorRect.new()
	bg.color = C_BG
	bg.size = Vector2(PX, PX)
	root.add_child(bg)
	var pw := PX / 2.0
	var ph := PX / 3.0
	var panels: Array = [
		["B1", "B1: crypts, depths and culverts (floor -1 and -6)", Rect2(-125, -118, 290, 178)],
		["L1", "L1: Outer Bailey, Gate Yard, outer walls (6 to 34)  [Siege Lines, z > 100, not shown]", Rect2(-160, -116, 330, 218)],
		["L2", "L2: Inner Castle ground and the keep's K1 (24)", Rect2(-112, -112, 224, 120)],
		["L3", "L3: Upper Keep, roofs, galleries and the high walls (30 to 46)", Rect2(-112, -112, 224, 120)],
		["L4", "L4: Throne Hall K4 (57), Spire Stair, Spire Walk (78)", Rect2(-26, -104, 52, 40)],
	]
	for i in panels.size():
		var pn: Array = panels[i]
		var ctl := Control.new()
		ctl.position = Vector2((i % 2) * pw, (i / 2) * ph)
		ctl.size = Vector2(pw, ph)
		ctl.clip_contents = true
		root.add_child(ctl)
		ctl.draw.connect(_paint_panel.bind(ctl, String(pn[0]), String(pn[1]), pn[2]))
		ctl.queue_redraw()
	var leg := Control.new()
	leg.position = Vector2(pw, 2 * ph)
	leg.size = Vector2(pw, ph)
	leg.clip_contents = true
	root.add_child(leg)
	leg.draw.connect(_paint_legend_panel.bind(leg))
	leg.queue_redraw()
	await _save(vp, "docs/highcrown/HIGHCROWN_AS_BUILT_FLOORS.png")


func _frame(ctl: Control, title: String, w: Rect2, margin_top: float) -> void:
	c = ctl
	placed.clear()
	win = w
	var avail := Vector2(ctl.size.x - 6.0, ctl.size.y - margin_top - 6.0)
	sc = minf(avail.x / w.size.x, avail.y / w.size.y)
	org = Vector2(3.0 + (avail.x - w.size.x * sc) * 0.5, margin_top + (avail.y - w.size.y * sc) * 0.5)
	c.draw_rect(Rect2(0, 0, ctl.size.x, ctl.size.y), Color(0.09, 0.1, 0.09))
	c.draw_rect(Rect2(0, 0, ctl.size.x, ctl.size.y), Color(0.5, 0.5, 0.5), false, 2.0)
	var inner := Rect2(org, w.size * sc)
	c.draw_rect(inner, Color(0.05, 0.055, 0.05))


func _paint_panel(ctl: Control, level: String, title: String, w: Rect2) -> void:
	_frame(ctl, title, w, 48.0)
	match level:
		"B1":
			_grid(10.0, 50.0, 12)
			# the castle above, faint
			for h: Array in L.HALLS:
				if float(h[2]) < -5.4:
					_centered(h[1], h[2], h[4], h[5], Color(0.3, 0.3, 0.33, 0.35), Color(0.4, 0.4, 0.45, 0.5), 1.0)
			for wl: Array in L.WALLS:
				c.draw_line(_pv(wl[0]), _pv(wl[1]), Color(0.5, 0.5, 0.5, 0.35), 3.0)
			_centered(L.KEEP.x, L.KEEP.y, L.KEEP_SIZE.x, L.KEEP_SIZE.z, Color(0.3, 0.3, 0.33, 0.35), Color(0.4, 0.4, 0.45, 0.5), 1.0)
			_draw_rooms(13, true)
			_draw_tunnel_names(11)
			for wt: Array in L.WATERS:
				var cp: Vector3 = wt[1]
				var sz: Vector2 = wt[2]
				_centered(cp.x, cp.z, sz.x, sz.y, Color(0.2, 0.5, 0.9, 0.35), Color(0.4, 0.7, 1.0), 1.5)
			_draw_routes(level, 0.6, true, 13)
			_draw_locks(level, 11)
			_draw_shrines_bosses_chests(level, 11, true)
			_label_at("Midden Drain mouth\n(surface, 8)", -118.0, -27.0 + 7.0, 11, Color(0.9, 0.9, 0.8))
		"L1":
			_grid(10.0, 50.0, 12)
			_draw_terrain(false)
			_grid(10.0, 50.0, 12)
			_draw_walls()
			_draw_halls(12.0, 12, true)
			_centered(0.0, 69.3, 34.2, 28.8, Color(0.3, 0.3, 0.25, 0.7), Color(0.8, 0.3, 0.3), 2.0)
			_label_at("Gate Yard (6)\nOdo's arena", 0.0, 66.0, 13)
			_label_at("Drill Court", 0.0, 20.0, 14)
			_label_at("Outer curtain walks (34)", 0.0, 84.6, 12, Color(0.9, 0.9, 0.9))
			_label_at("Rule Wall walk (44)", 0.0, -5.4, 12, Color(0.9, 0.9, 0.9))
			_label_at("Midden (8)", -128.0, -60.0, 13)
			_label_at("Westfoot", -144.0, 30.0, 11)
			_label_at("Cliff Path", 150.0, 60.0, 12)
			_label_at("Gorge Tower (12 to 34)", 135.0, 26.0, 11)
			_label_at("Armoury Tower (12 to 24)", 101.0, -7.0, 11)
			_draw_stairs(level, 11)
			_draw_routes(level, 0.6, true, 13)
			_draw_locks(level, 10)
			_draw_shrines_bosses_chests(level, 10, true)
		"L2":
			_grid(10.0, 50.0, 12)
			_rect_w(-102.6, -104.4, 102.6, -6.3, Color(0.2, 0.21, 0.24, 0.9))
			for wl2: Array in L.WALLS:
				c.draw_line(_pv(wl2[0]), _pv(wl2[1]), Color(0.5, 0.5, 0.5, 0.5), 3.0)
			_draw_halls(24.0, 13, true)
			_draw_keep(Color(0.5, 0.5, 0.58, 0.9), false)
			_label_at("KEEP K1 Guardroom (24)", L.KEEP.x, L.KEEP.y, 13, Color.WHITE)
			_centered(74.6, -57.0, 10.0, 10.0, Color(0.55, 0.5, 0.45), Color.BLACK, 2.0)
			_label_at("NobleTower\nstrongroom", 74.6, -57.0, 11)
			for gv: Vector2 in L.GRAVES:
				c.draw_circle(_pv(gv), 2.5, Color(0.6, 0.6, 0.6))
			_label_at("Graves", -90.0, -28.8, 11)
			_label_at("keep forecourt", 0.0, -69.7, 11)
			_label_at("inner ward", -30.0, -12.0, 13)
			_label_at("Scarp Ledges end (24)", -107.0, -79.2, 11, Color(0.95, 0.8, 0.55))
			_draw_stairs(level, 11)
			_draw_routes(level, 0.6, true, 13)
			_draw_locks(level, 10)
			_draw_shrines_bosses_chests(level, 10, true)
			_label_at("NorthPostern (36, -102.6)", 36.0, -99.0, 11, C_FLAG.lightened(0.3))
		"L3":
			_grid(10.0, 50.0, 12)
			for wl3: Array in L.WALLS:
				if float(wl3[2]) >= 44.0:
					c.draw_line(_pv(wl3[0]), _pv(wl3[1]), Color(0.78, 0.76, 0.7), maxf(3.0, float(wl3[3]) * sc))
			for t: Array in L.TOWERS:
				if float(t[3]) >= 44.0:
					var q := _p(t[0], t[1])
					var r := float(t[2]) * sc
					c.draw_circle(q, r, Color(0.86, 0.84, 0.78))
					c.draw_arc(q, r, 0, TAU, 24, Color.BLACK, 1.5)
			# roofs and upper floors
			_centered(33.0, -21.0, 12.0, 10.0, Color(0.5, 0.42, 0.35, 0.9), Color.BLACK, 2.0)
			_label_at("Commandery roof (31.4)\nhatch (35.5, -18.5)", 33.0, -21.0, 12)
			_centered(61.2, -45.0, 16.2, 30.6, Color(0.5, 0.42, 0.35, 0.7), Color.BLACK, 2.0)
			_label_at("NobleWing roof (36.4)\nupper floor (30)", 61.2, -45.0, 12)
			_centered(-33.0, -68.0, 12.0, 16.0, Color(0.5, 0.42, 0.35, 0.5), Color.BLACK, 2.0)
			_label_at("Archive upper (30)\nCensor's Cabinet", -33.0, -72.0, 12)
			for g: Dictionary in (L.HALLS[0][9] as Dictionary)["galleries"]:
				var rc: Rect2 = g["rect"]
				_rect_w(rc.position.x, rc.position.y, rc.end.x, rc.end.y, Color(0.6, 0.45, 0.25, 0.9), Color.BLACK, 1.5)
			_label_at("GreatHall galleries (35)", 0.0, -56.0, 12)
			_draw_keep(Color(0.5, 0.5, 0.58, 0.8), false)
			_label_at("KEEP K2 Knights' Quarters (35)\nK3 Command Chambers (46)", L.KEEP.x, L.KEEP.y, 12, Color.WHITE)
			_label_at("Rule Wall (44)", 0.0, -5.4, 12)
			_label_at("inner west walk (46)", -100.8, -30.0, 11)
			_label_at("inner east walk (46)", 100.8, -30.0, 11)
			_label_at("north walk (46)", 60.0, -102.6, 11)
			_label_at("Sky Bridge", 87.0, -52.0, 11)
			_draw_stairs(level, 11)
			_draw_routes(level, 0.6, true, 13)
			_draw_locks(level, 10)
			_draw_shrines_bosses_chests(level, 10, true)
		"L4":
			_grid(5.0, 10.0, 11)
			_centered(L.KEEP.x, L.KEEP.y, L.KEEP_SIZE.x, L.KEEP_SIZE.z, Color(0.45, 0.45, 0.52, 0.8), Color.BLACK, 2.5)
			_centered(0.0, -84.5, 9.0, 9.0, Color(0.3, 0.3, 0.38), Color.BLACK, 2.0)
			_label_at("Spire (-4.5..4.5, -89..-80)", 0.0, -84.5, 11)
			_label_at("Throne Hall K4 (57)\nThroneGuard pack, no boss", 0.0, -92.5, 13)
			_label_at("Spire Walk (78)", 0.0, -75.0, 13)
			var kc := Vector2(L.KEEP.x - L.KEEP_SIZE.x * 0.5, L.KEEP.y + L.KEEP_SIZE.z * 0.5)
			c.draw_circle(_pv(kc), 4.0 * sc, Color(0.75, 0.7, 0.55, 0.9))
			c.draw_circle(_pv(kc), 1.0 * sc, Color(0.2, 0.2, 0.2))
			_label_at("Spire Stair\n(SW turret) 57 to 78", kc.x, kc.y - 2.0, 11)
			c.draw_dashed_line(_p(-9.5, -92.3), _p(-7.7, -92.3), Color(0.9, 0.9, 1.0), 3.0, 6.0)
			_label_at("ThroneFog: not built (D-005)", -8.6, -95.0, 10, Color(0.8, 0.8, 1.0))
			_draw_stairs(level, 11)
			_draw_routes(level, 0.7, true, 13)
			_draw_locks(level, 10)
			_draw_shrines_bosses_chests(level, 11, true)
	_header(ctl, title, w)



func _paint_legend_panel(ctl: Control) -> void:
	c = ctl
	placed.clear()
	c.draw_rect(Rect2(0, 0, ctl.size.x, ctl.size.y), Color(0.09, 0.1, 0.09))
	c.draw_rect(Rect2(0, 0, ctl.size.x, ctl.size.y), Color(0.5, 0.5, 0.5), false, 2.0)
	_title("HIGHCROWN, AS BUILT: floor plans (commit 15079f3)", 19, Vector2(12, 28))
	var lines: Array = [
		"Same metres as the whole-zone map: x east, z south, y up. Each panel names its own x/z window.",
		"Levels: B1 below ground (-1 culverts, -6 depths), L1 Outer Bailey (12; Gate Yard 6; outer walks 34),",
		"L2 Inner Castle (24), L3 Upper Keep and high walls (30 to 46), L4 Throne Hall and Spire (57 to 78).",
		"Labels are the scene's own names (HALLS, ROOMS, GATE_DOORS, SHRINES, CHESTS in highcrown_layout.gd).",
		"Route lines are drawn only on the level they run on; stairs are labelled (from y > to y).",
	]
	var y := 56.0
	for ln: String in lines:
		_title(ln, 13, Vector2(12, y), Color(0.85, 0.85, 0.8))
		y += 20.0
	_legend(Vector2(12, y + 14.0), 14)


func _header(ctl: Control, title: String, w: Rect2) -> void:
	c.draw_rect(Rect2(0, 0, ctl.size.x, 46.0), Color(0.09, 0.1, 0.09))
	c.draw_rect(Rect2(0, 0, ctl.size.x, ctl.size.y), Color(0.5, 0.5, 0.5), false, 2.0)
	_title(title, 17, Vector2(8, 22))
	_title("window x %d..%d, z %d..%d, %.1f px/m" % [int(w.position.x), int(w.end.x), int(w.position.y), int(w.end.y), sc], 13, Vector2(8, 40), Color(0.8, 0.8, 0.75))
