extends SceneTree
## Highcrown's walls: rough stones in uneven courses, bedded in lime mortar (owner, 2026-12-26: "make the castle walls
## realistic stone too, not bricks"), and the plain dressed stone of its corners, corbels and steps.
##   castle_rubble   an 8 m square of wall: courses that wander, stones of every width, some split into two thin ones
##   castle_dressed  tooled stone with no joints (2 m): the pieces themselves are the blocks
##   castle_slates   a 4 m square of roof: overlapping stone slates, each course throwing a shadow on the next
##   castle_flags    a 5 m square of floor: worn flagstones of every size in earth joints
##   castle_macro    soft noise for stains and weather over tens of meters (game/world/castle_stone.gdshader)
## The stones' faces come from the cave_rock photo scan (see assets/CREDITS.md). Also writes the materials.
##   Godot_console.exe --headless --path . --script res://tools/paint_castle_stone.gd [-- rubble dressed slates flags macro materials]
## then --import (once more after the first run, so the materials find the pictures).

const DST := "res://assets/castle/stone/"
const N := 2048
const WALL := 8.0
const M := WALL / N
const ROOF := 4.0
const FLOOR := 5.0
const ROW := 0.2       # a course of slates
const STONES := [Color(0.560, 0.530, 0.470), Color(0.590, 0.550, 0.470), Color(0.500, 0.480, 0.435), Color(0.545, 0.530, 0.490),
	Color(0.560, 0.505, 0.420), Color(0.520, 0.490, 0.430), Color(0.610, 0.580, 0.510), Color(0.475, 0.455, 0.415)]
const MORTAR := Color(0.640, 0.600, 0.515)

var _scan: PackedFloat32Array
var _noise := {}
var _courses: Array = []     # [y0, y1, [stone, ...]]; a stone is [x0, x1, slant0, slant1, id, split (0 = whole)]
var _rows: Array = []
var _dst := DST
var _size := WALL      # the square _lay fills, and how far its joints lean and its beds tilt
var _lean := 0.22
var _bed := 0.045
var _slates: Array = []      # per course: [[x0, x1, how far it hangs, id], ...]


func _initialize() -> void:
	var t0 := Time.get_ticks_msec()
	var args := OS.get_cmdline_user_args()   # nothing = all; or some of: rubble dressed slates flags macro materials
	if args.is_empty() or args != PackedStringArray(["materials"]):
		_prepare()
		if args.is_empty() or "rubble" in args:
			_lay()
			_paint("castle_rubble", N, _wall_px, M)
		if args.is_empty() or "dressed" in args:
			_paint("castle_dressed", 1024, _dressed_px, 2.0 / 1024)
		if args.is_empty() or "slates" in args:
			_lay_slates()
			_paint("castle_slates", 1024, _slate_px, ROOF / 1024)
		if args.is_empty() or "flags" in args:
			_size = FLOOR
			_lean = 0.03
			_bed = 0.012
			_lay(0.42, 0.62, 0.62, 0.78, 0.7, 1.7, 1.15)
			_paint("castle_flags", 1024, _flag_px, FLOOR / 1024)
		if args.is_empty() or "macro" in args:
			_macro()
	_materials()
	print("castle stone done in %d ms" % (Time.get_ticks_msec() - t0))
	quit()


## The rock scan and the noises every picture is made from.
func _prepare() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(_dst))
	var img := Image.load_from_file(ProjectSettings.globalize_path("res://assets/textures/cave_rock/color.jpg"))
	img.resize(1024, 1024, Image.INTERPOLATE_LANCZOS)
	_scan = _floats(img)
	var mean := 0.0
	for v in _scan:
		mean += v
	mean /= _scan.size()
	for i in _scan.size():
		_scan[i] /= mean
	for k in [["blotch", 0.004, 11], ["mid", 0.012, 12], ["fine", 0.045, 13], ["grit", 0.22, 14], ["warp", 0.006, 15], ["warp2", 0.006, 16]]:
		var n := FastNoiseLite.new()
		n.frequency = k[1]
		n.seed = k[2]
		n.fractal_octaves = 4
		_noise[k[0]] = _floats(n.get_seamless_image(1024, 1024))


func _floats(img: Image) -> PackedFloat32Array:
	img.convert(Image.FORMAT_L8)
	var d := img.get_data()
	var out := PackedFloat32Array()
	out.resize(d.size())
	for i in d.size():
		out[i] = d[i] / 255.0
	return out


func _n(key: String, x: int, y: int) -> float:
	return _noise[key][(y & 1023) * 1024 + (x & 1023)]


func _hash(i: int, s: int) -> float:
	var h := (i * 374761393 + s * 668265263) & 0x7fffffff
	h = ((h ^ (h >> 13)) * 1274126177) & 0x7fffffff
	return float((h ^ (h >> 16)) & 0xffff) / 65535.0


func _paint(name: String, n: int, px: Callable, m: float) -> void:
	_rows = []
	_rows.resize(n)
	var id := WorkerThreadPool.add_group_task(func(y: int) -> void:
		var cols := PackedByteArray()
		var hs := PackedFloat32Array()
		cols.resize(n * 3)
		hs.resize(n)
		for x in n:
			var r: Array = px.call(x, y)
			var c: Color = r[0]
			cols[x * 3] = clampi(int(c.r * 255.0), 0, 255)
			cols[x * 3 + 1] = clampi(int(c.g * 255.0), 0, 255)
			cols[x * 3 + 2] = clampi(int(c.b * 255.0), 0, 255)
			hs[x] = r[1]
		_rows[y] = [cols, hs], n)
	WorkerThreadPool.wait_for_group_task_completion(id)
	var col := PackedByteArray()
	var nor: Array = []
	nor.resize(n)
	id = WorkerThreadPool.add_group_task(func(y: int) -> void:
		var up: PackedFloat32Array = _rows[posmod(y - 1, n)][1]
		var dn: PackedFloat32Array = _rows[(y + 1) % n][1]
		var me: PackedFloat32Array = _rows[y][1]
		var out := PackedByteArray()
		out.resize(n * 3)
		for x in n:
			var v := Vector3((me[posmod(x - 1, n)] - me[(x + 1) % n]) / (2.0 * m), (dn[x] - up[x]) / (2.0 * m), 1.0).normalized()
			out[x * 3] = int(v.x * 127.0 + 128.0)
			out[x * 3 + 1] = int(v.y * 127.0 + 128.0)
			out[x * 3 + 2] = int(v.z * 127.0 + 128.0)
		nor[y] = out, n)
	WorkerThreadPool.wait_for_group_task_completion(id)
	var nd := PackedByteArray()
	for y in n:
		col.append_array(_rows[y][0])
		nd.append_array(nor[y])
	Image.create_from_data(n, n, false, Image.FORMAT_RGB8, col).save_png(ProjectSettings.globalize_path(_dst + name + ".png"))
	Image.create_from_data(n, n, false, Image.FORMAT_RGB8, nd).save_png(ProjectSettings.globalize_path(_dst + name + "_n.png"))
	print("painted ", name)


# ---------------------------------------------------------------- the wall

func _lay(low := 0.17, mid := 0.27, mid2 := 0.27, high := 0.4, thin := 0.75, long := 2.6, most := 0.78) -> void:
	_courses = []
	var rng := RandomNumberGenerator.new()
	rng.seed = 1187
	var hs: Array[float] = []
	var tot := 0.0
	while tot < _size:
		hs.append(rng.randf_range(low, mid) if rng.randf() < 0.6 else rng.randf_range(mid2, high))
		tot += hs[-1]
	var y := 0.0
	var id := 0
	for hh in hs:
		var h := hh / tot * _size
		var ws: Array[float] = []
		var wt := 0.0
		while wt < _size - 0.2:
			ws.append(clampf(h * rng.randf_range(thin, long), 0.16, most))
			wt += ws[-1]
		var x := rng.randf_range(0.0, 0.5)
		var stones: Array = []
		for w in ws:
			var ww := w / wt * _size
			var split := rng.randf_range(0.36, 0.64) if _size == WALL and h > 0.25 and rng.randf() < 0.24 else 0.0
			stones.append([x, x + ww, 0.0, 0.0, id, split])
			id += 2
			x += ww
		for i in stones.size():   # joints lean, both stones at one alike
			var s := rng.randf_range(-_lean, _lean)
			stones[i][3] = s
			stones[(i + 1) % stones.size()][2] = s
		_courses.append([y, y + h, stones])
		y += h


## [distance to the stone's edge in meters, its number, the place on it].
func _stone_at(p: Vector2) -> Array:
	var py := fposmod(p.y, _size)
	var c: Array = _courses[-1]
	for k: Array in _courses:
		if py < k[1]:
			c = k
			break
	var ym: float = (c[0] + c[1]) * 0.5
	var x0: float = c[2][0][0]
	var px := x0 + fposmod(p.x - x0, _size)
	var stones: Array = c[2]
	var i := 0
	while i < stones.size() - 1 and px > float(stones[i][1]) + (py - ym) * float(stones[i][3]):
		i += 1
	var s: Array = stones[i]
	var left := px - (float(s[0]) + (py - ym) * float(s[2]))
	if left < 0.0:   # over the first joint's lean: the course's last stone, coming round
		s = stones[-1]
		px += _size
		left = px - (float(s[0]) + (py - ym) * float(s[2]))
	var right := float(s[1]) + (py - ym) * float(s[3]) - px
	var id: int = s[4]
	var y0: float = c[0]
	var y1: float = c[1]
	if float(s[5]) > 0.0:
		var cut := lerpf(y0, y1, s[5])
		if py > cut:
			y0 = cut
			id += 1
		else:
			y1 = cut
	var at := Vector2(px - (float(s[0]) + float(s[1])) * 0.5, py - (y0 + y1) * 0.5)
	# Each stone sits a little short of its place, and its bed is not level.
	var top := py - y0 - 0.010 * _hash(id, 21) - at.x * (_hash(id, 22) - 0.5) * _bed
	var bottom := y1 - py - 0.010 * _hash(id, 23) - at.x * (_hash(id, 24) - 0.5) * _bed
	left -= 0.010 * _hash(id, 25)
	right -= 0.010 * _hash(id, 26)
	var e := 1.0
	var r := 0.012 + 0.03 * _hash(id, 27)
	for d: float in [left, right, top, bottom]:
		var k := clampf(0.5 + 0.5 * (e - d) / r, 0.0, 1.0)
		e = lerpf(e, d, k) - r * k * (1.0 - k)
	return [e, id, at]


func _wall_px(x: int, y: int) -> Array:
	var p := Vector2(x, y) * M
	# The courses wander, and every edge is broken.
	p += Vector2((_n("warp", x >> 1, y >> 1) - 0.5) * 0.08, (_n("warp2", x >> 1, y >> 1) - 0.5) * 0.14)
	p += Vector2(_n("mid", x, y) - 0.5, _n("mid", x + 400, y + 200) - 0.5) * 0.024
	p += Vector2(_n("fine", x, y) - 0.5, _n("fine", x + 400, y + 200) - 0.5) * 0.020
	var s := _stone_at(p)
	var d: float = s[0]
	var id: int = s[1]
	var at: Vector2 = s[2]
	var grit := _n("grit", x, y)
	var fine := _n("fine", x + 130, y + 610)
	var mid := _n("mid", x + 90, y + 777)
	var joint := 0.002 + 0.012 * smoothstep(0.3, 0.75, mid)
	var on := smoothstep(joint, joint + 0.006, d)
	# The face: its own patch of the rock scan, its own tone.
	var c: Color = STONES[int(_hash(id, 1) * 7.999)]
	var q := at if _hash(id, 3) > 0.5 else -at
	q = q.rotated((_hash(id, 2) - 0.5) * 0.7) * 620.0
	var sc := _scan[(int(q.y + _hash(id, 4) * 1024.0) & 1023) * 1024 + (int(q.x + _hash(id, 5) * 1024.0) & 1023)]
	c = c * ((0.84 + 0.28 * _hash(id, 6)) * lerpf(1.0, clampf(sc, 0.45, 1.9), 0.62))
	c = c * lerpf(0.84, 1.14, _n("mid", x + 200, y)) * lerpf(0.92, 1.07, grit)
	# Pale lichen and brown iron stain, sparse.
	c = c.lerp(Color(0.60, 0.59, 0.51), smoothstep(0.62, 0.72, _n("fine", x + 700, y + 50)) * smoothstep(0.52, 0.66, _n("blotch", x + 200, y)) * 0.5)
	c = c.lerp(Color(0.40, 0.29, 0.18), smoothstep(0.58, 0.8, _n("mid", x + 500, y + 500)) * 0.2)
	# Dirt in the arris, light on the worn upper edge.
	c = c * lerpf(0.82, 1.0, smoothstep(0.0, 0.014, d - joint))
	var mo := MORTAR * lerpf(0.74, 1.16, grit) * lerpf(0.78, 1.12, fine) * lerpf(0.80, 1.0, smoothstep(0.0, 0.006, joint - d))
	mo = mo.lerp(Color(0.25, 0.27, 0.17), smoothstep(0.52, 0.7, _n("blotch", x + 600, y + 700)) * 0.35)
	c = mo.lerp(c, on)
	c = c * lerpf(0.86, 1.06, smoothstep(0.3, 0.7, _n("blotch", x, y)))
	var inside := maxf(d - joint, 0.0)
	var ht := 0.016 * (1.0 - exp(-inside / 0.014)) + 0.012 * (1.0 - exp(-inside / 0.07))
	ht += on * (at.x * (_hash(id, 7) - 0.5) * 0.10 + at.y * (_hash(id, 8) - 0.5) * 0.14)
	ht += on * (clampf(sc - 1.0, -0.6, 0.8) * 0.0045 + (_n("mid", x + 200, y) - 0.5) * 0.02 + (fine - 0.5) * 0.007)
	ht += (1.0 - on) * ((fine - 0.5) * 0.008 + (grit - 0.5) * 0.003)
	return [c, ht]


func _dressed_px(x: int, y: int) -> Array:
	var sc := _scan[y * 1024 + x]
	var c := Color(0.56, 0.53, 0.465) * lerpf(1.0, clampf(sc, 0.5, 1.8), 0.7)
	c = c * lerpf(0.80, 1.12, _n("blotch", x, y)) * lerpf(0.93, 1.07, _n("grit", x, y))
	c = c.lerp(Color(0.30, 0.31, 0.22), smoothstep(0.56, 0.74, _n("mid", x + 300, y)) * 0.35)
	c = c.lerp(Color(0.60, 0.59, 0.51), smoothstep(0.64, 0.73, _n("fine", x, y + 90)) * 0.4)
	# The mason's chisel: shallow slanting strokes, mostly worn away.
	var stroke := sin((x * 0.8 + y * 0.6) * TAU * 0.05 + _n("mid", x, y) * 9.0) * smoothstep(0.45, 0.65, _n("mid", x + 50, y + 640))
	return [c * (1.0 + stroke * 0.035), clampf(sc - 1.0, -0.6, 0.8) * 0.004 + (_n("mid", x, y) - 0.5) * 0.014 + (_n("fine", x, y) - 0.5) * 0.006 + stroke * 0.0009]


const SLATES := [Color(0.300, 0.305, 0.300), Color(0.345, 0.335, 0.310), Color(0.270, 0.285, 0.295), Color(0.360, 0.335, 0.290),
	Color(0.315, 0.325, 0.300), Color(0.250, 0.258, 0.262)]


func _lay_slates() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 1204
	var id := 0
	for r in int(ROOF / ROW):
		var ws: Array[float] = []
		var tot := 0.0
		while tot < ROOF - 0.12:
			ws.append(rng.randf_range(0.15, 0.36))
			tot += ws[-1]
		var x := rng.randf_range(0.0, 0.3)
		var row: Array = []
		for w in ws:
			row.append([x, x + w / tot * ROOF, rng.randf_range(0.0, 0.03), id])
			x += w / tot * ROOF
			id += 1
		_slates.append(row)


## The slate of course r at x: [distance to its nearer side, how far it hangs over the next course there, id, middle x].
func _slate_at(r: int, x: float) -> Array:
	var row: Array = _slates[posmod(r, _slates.size())]
	var x0: float = row[0][0]
	var px := x0 + fposmod(x - x0, ROOF)
	for s: Array in row:
		if px <= float(s[1]):
			var side := minf(px - float(s[0]), float(s[1]) - px)
			return [side, float(s[2]) - 0.02 * exp(-side / 0.016), s[3], px - (float(s[0]) + float(s[1])) * 0.5]
	return [0.0, 0.0, 0, 0.0]


func _slate_px(x: int, y: int) -> Array:
	var p := Vector2(x, y) * ROOF / 1024.0
	p += Vector2(_n("mid", x, y) - 0.5, _n("fine", x + 400, y + 200) - 0.5) * Vector2(0.012, 0.014)
	var r := floori(p.y / ROW)
	var v := p.y - r * ROW
	var over := _slate_at(r - 1, p.x)
	var s := over
	var shade := 1.0
	if v < float(over[1]):
		v += ROW   # the slate above hangs down to here
	else:
		s = _slate_at(r, p.x)
		shade = lerpf(0.34, 1.0, smoothstep(0.0, 0.030, v - float(over[1])))
	var id: int = s[2]
	var q := Vector2(float(s[3]), v).rotated((_hash(id, 2) - 0.5) * 0.5) * 500.0
	var sc := _scan[(int(q.y + _hash(id, 4) * 1024.0) & 1023) * 1024 + (int(q.x + _hash(id, 5) * 1024.0) & 1023)]
	var c: Color = SLATES[int(_hash(id, 1) * 5.999)]
	c = c * (0.78 + 0.42 * _hash(id, 6)) * lerpf(1.0, clampf(sc, 0.5, 1.7), 0.5) * lerpf(0.88, 1.1, _n("grit", x, y))
	# Lichen in pale rings, moss creeping up from the laps.
	c = c.lerp(Color(0.43, 0.43, 0.36), smoothstep(0.56, 0.78, _n("fine", x + 700, y + 50)) * smoothstep(0.50, 0.68, _n("blotch", x + 200, y)) * 0.45)
	c = c.lerp(Color(0.17, 0.20, 0.10), smoothstep(0.50, 0.78, _n("mid", x + 500, y + 300)) * (0.25 + 0.6 * (1.0 - smoothstep(0.0, 0.05, v))))
	var gap := smoothstep(0.002, 0.007, s[0])
	c = c * lerpf(0.30, 1.0, gap) * shade
	var ht := v / ROW * 0.016 + (_hash(id, 9) - 0.5) * 0.006 + gap * 0.005 + clampf(sc - 1.0, -0.6, 0.8) * 0.003 + (_n("mid", x + 200, y) - 0.5) * 0.006
	return [c, ht]


func _flag_px(x: int, y: int) -> Array:
	var p := Vector2(x, y) * FLOOR / 1024.0
	p += Vector2(_n("warp", x, y) - 0.5, _n("warp2", x, y) - 0.5) * 0.05 + Vector2(_n("fine", x, y) - 0.5, _n("fine", x + 400, y + 200) - 0.5) * 0.016
	var s := _stone_at(p)
	var id: int = s[1]
	var at: Vector2 = s[2]
	var d: float = s[0]
	var grit := _n("grit", x, y)
	var mid := _n("mid", x + 90, y + 777)
	var joint := 0.0005 + 0.006 * smoothstep(0.35, 0.8, mid)
	var on := smoothstep(joint, joint + 0.005, d)
	var q := at.rotated((_hash(id, 2) - 0.5) * 3.0) * 420.0
	var sc := _scan[(int(q.y + _hash(id, 4) * 1024.0) & 1023) * 1024 + (int(q.x + _hash(id, 5) * 1024.0) & 1023)]
	var c: Color = (STONES[int(_hash(id, 1) * 7.999)] as Color).lerp(Color(0.50, 0.49, 0.46), 0.45)
	c = c * (0.82 + 0.30 * _hash(id, 6)) * lerpf(1.0, clampf(sc, 0.5, 1.7), 0.42) * lerpf(0.93, 1.06, grit)
	# Feet have worn the middles smooth and pale; dirt lies toward the joints.
	c = c * lerpf(0.88, 1.0, smoothstep(0.0, 0.05, d)) * lerpf(0.72, 1.18, smoothstep(0.25, 0.75, _n("blotch", x, y)))
	c = c.lerp(Color(0.24, 0.21, 0.17), smoothstep(0.56, 0.76, _n("mid", x + 500, y + 500)) * 0.35)
	c = (Color(0.23, 0.21, 0.17) * lerpf(0.7, 1.2, grit)).lerp(c, on)
	var ht := on * (0.007 * (1.0 - exp(-maxf(d - joint, 0.0) / 0.012)) + at.x * (_hash(id, 7) - 0.5) * 0.022 + at.y * (_hash(id, 8) - 0.5) * 0.022)
	ht += on * (clampf(sc - 1.0, -0.6, 0.8) * 0.002 - 0.002 * smoothstep(0.05, 0.3, d) + (mid - 0.5) * 0.005)
	return [c, ht]


func _macro() -> void:
	var img := Image.create(256, 256, false, Image.FORMAT_RGB8)
	for y in 256:
		for x in 256:
			img.set_pixel(x, y, Color(_n("blotch", x * 4, y * 4), _n("mid", x * 4 + 300, y * 4), _n("warp", x * 4, y * 4 + 500)))
	img.save_png(ProjectSettings.globalize_path(DST + "castle_macro.png"))


# ---------------------------------------------------------------- the materials

func _materials() -> void:
	var sh := load("res://game/world/castle_stone.gdshader")
	for d: Array in [   # name, picture, meters a tile covers, tint, moss, mapped by UV (round things)
			["rubble", "castle_rubble", WALL, Color(1.16, 1.14, 1.09), 0.5, false],
			["rubble_round", "castle_rubble", WALL, Color(1.16, 1.14, 1.09), 0.5, true],
			["rubble_dark", "castle_rubble", WALL, Color(0.86, 0.86, 0.82), 1.0, false],
			["rubble_dark_round", "castle_rubble", WALL, Color(0.86, 0.86, 0.82), 1.0, true],
			["dressed", "castle_dressed", 2.0, Color(1.38, 1.34, 1.26), 0.1, false],
			["dressed_dark", "castle_dressed", 2.0, Color(0.82, 0.82, 0.79), 0.7, false],
			["band", "castle_dressed", 2.0, Color(1.28, 1.24, 1.16), 0.3, false],
			["band_dark", "castle_dressed", 2.0, Color(0.82, 0.82, 0.79), 0.8, false],
			["keep_rubble", "castle_rubble", WALL, Color(1.28, 1.24, 1.16), 0.3, false],
			["keep_rubble_round", "castle_rubble", WALL, Color(1.28, 1.24, 1.16), 0.3, true],
			["keep_rubble_north", "castle_rubble", WALL, Color(1.27, 1.27, 1.24), 0.5, false],
			["keep_rubble_south", "castle_rubble", WALL, Color(1.29, 1.22, 1.10), 0.2, false],
			["keep_foot", "castle_rubble", WALL, Color(0.92, 0.91, 0.87), 1.0, true],
			["slates", "castle_slates", ROOF, Color(1.1, 1.1, 1.1), 0.9, false],
			["flags", "castle_flags", FLOOR, Color(1.0, 0.98, 0.94), 0.15, false],
			["keep_dressed", "castle_dressed", 2.0, Color(1.44, 1.40, 1.30), 0.1, false]]:
		var m := ShaderMaterial.new()
		m.resource_name = d[0]
		m.shader = sh
		if ResourceLoader.exists(DST + d[1] + ".png"):
			m.set_shader_parameter(&"stone", load(DST + d[1] + ".png"))
			m.set_shader_parameter(&"stone_n", load(DST + d[1] + "_n.png"))
			m.set_shader_parameter(&"macro", load(DST + "castle_macro.png"))
		m.set_shader_parameter(&"tile", d[2])
		m.set_shader_parameter(&"tint", d[3])
		m.set_shader_parameter(&"moss", d[4])
		m.set_shader_parameter(&"by_uv", d[5])
		m.set_shader_parameter(&"flat_from", 0.97 if d[0] == "slates" else 0.75)
		m.set_shader_parameter(&"joints", 1.0 if (d[0] as String).begins_with("band") else 0.0)
		ResourceSaver.save(m, DST + d[0] + ".tres")
