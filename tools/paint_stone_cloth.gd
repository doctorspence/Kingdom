extends SceneTree
## Rough stones stacked in lime mortar, dressed stone gone dirty, and the White Knights' cloth after years of rain
## (owner, 2026-12-25: "too white and clean", "stones stacked with mortar and not bricks"). Each surface gets a
## colour picture and a normal map, so light rakes across the stones and the creases.
##   Godot_console.exe --headless --path . --script res://tools/paint_stone_cloth.gd [-- rubble linen_aged ...]
## then --import, then tools/export_outpost.gd to bake the Outpost pieces again.
## The heraldry is painted by painter.gd first and weathered here, so running this twice gives the same pictures.

const Painter := preload("res://assets/outpost/materials/painter.gd")
const DST := "res://assets/outpost/materials/textures/"
const N := 1024
## Meters one tile of the wall covers, and how much flatter than wide the stones lie.
const WALL := 2.5
const FLAT := 1.45
const BINS := 12

const STONES := [Color(0.40, 0.385, 0.35), Color(0.45, 0.40, 0.32), Color(0.32, 0.31, 0.29), Color(0.37, 0.375, 0.37),
	Color(0.42, 0.35, 0.27), Color(0.35, 0.33, 0.28), Color(0.48, 0.45, 0.39)]
const MORTAR := Color(0.45, 0.405, 0.325)

var _scan: PackedFloat32Array
var _noise := {}
var _sites: Array[Vector2] = []
var _bins: Array = []
var _rows: Array = []
var _only: Array = []


func _initialize() -> void:
	var t0 := Time.get_ticks_msec()
	_only = Array(OS.get_cmdline_user_args())
	_scan = _floats(_load_grey("res://assets/textures/cliff/color.jpg"))
	for k in [["blotch", 0.006, 11], ["mid", 0.02, 12], ["fine", 0.07, 13], ["grit", 0.3, 14], ["warp", 0.012, 15], ["warp2", 0.012, 16]]:
		var n := FastNoiseLite.new()
		n.frequency = k[1]
		n.seed = k[2]
		n.fractal_octaves = 4
		_noise[k[0]] = _floats(n.get_seamless_image(N, N))
	_lay_stones()
	_paint("rubble", N, N, _wall_px, WALL / N)
	_paint("limestone_rough", 512, 512, _dressed_px, 1.0 / 512)
	_paint("linen_aged", N, N, _cloth_px.bind(null, 2.0, false), 2.0 / N)
	for h in [["heraldry_banner", 512, 1024, Painter.heraldry_banner, 1.8], ["heraldry_pennant", 640, 256, Painter.heraldry_pennant, 1.4],
			["heraldry_square", 512, 512, Painter.heraldry_square, 0.0], ["stripes", 512, 512, Painter.stripes, 1.0]]:
		if not _only.is_empty() and not _only.has(h[0]):
			continue
		var src := _source(h[1], h[2], h[3])
		_paint(h[0], h[1], h[2], _cloth_px.bind(src, h[4], h[0] == "heraldry_banner"), maxf(h[4], 0.7) / h[1])
	print("done in %d ms" % (Time.get_ticks_msec() - t0))
	quit()


# ---------------------------------------------------------------- tools

func _load_grey(path: String) -> Image:
	var img := Image.load_from_file(ProjectSettings.globalize_path(path))
	img.resize(N, N, Image.INTERPOLATE_LANCZOS)
	return img


func _floats(img: Image) -> PackedFloat32Array:
	img.convert(Image.FORMAT_L8)
	var out := PackedFloat32Array()
	out.resize(N * N)
	var d := img.get_data()
	for i in N * N:
		out[i] = d[i] / 255.0
	return out


func _n(key: String, x: int, y: int) -> float:
	return _noise[key][posmod(y, N) * N + posmod(x, N)]


func _hash(i: int, s: int) -> float:
	return Painter._hash(i, s, 977)


## Runs `px` (x, y, w, h) -> [Color, height in meters] over the picture on all cores, then writes the colour and the
## normal map worked out from the heights. `m` is the meters one pixel covers.
func _paint(name: String, w: int, h: int, px: Callable, m: float) -> void:
	if not _only.is_empty() and not _only.has(name):
		return
	_rows = []
	_rows.resize(h)
	var id := WorkerThreadPool.add_group_task(func(y: int) -> void:
		var cols := PackedColorArray()
		var hs := PackedFloat32Array()
		cols.resize(w)
		hs.resize(w)
		for x in w:
			var r: Array = px.call(x, y, w, h)
			cols[x] = r[0]
			hs[x] = r[1]
		_rows[y] = [cols, hs], h)
	WorkerThreadPool.wait_for_group_task_completion(id)
	var img := Image.create(w, h, false, Image.FORMAT_RGBA8)
	var nor := Image.create(w, h, false, Image.FORMAT_RGB8)
	for y in h:
		var up: PackedFloat32Array = _rows[posmod(y - 1, h)][1]
		var dn: PackedFloat32Array = _rows[(y + 1) % h][1]
		var me: PackedFloat32Array = _rows[y][1]
		for x in w:
			img.set_pixel(x, y, _rows[y][0][x])
			var v := Vector3((me[posmod(x - 1, w)] - me[(x + 1) % w]) / (2.0 * m), (dn[x] - up[x]) / (2.0 * m), 1.0).normalized()
			nor.set_pixel(x, y, Color(v.x * 0.5 + 0.5, v.y * 0.5 + 0.5, v.z * 0.5 + 0.5))
	if img.detect_alpha() == Image.ALPHA_NONE:
		img.convert(Image.FORMAT_RGB8)
	img.save_png(ProjectSettings.globalize_path(DST + name + ".png"))
	nor.save_png(ProjectSettings.globalize_path(DST + name + "_n.png"))
	print("painted ", name)


func _source(w: int, h: int, f: Callable) -> Image:
	_rows = []
	_rows.resize(h)
	var id := WorkerThreadPool.add_group_task(func(y: int) -> void:
		var cols := PackedColorArray()
		cols.resize(w)
		for x in w:
			cols[x] = f.call((x + 0.5) / w, (y + 0.5) / h, x, y, w, h)
		_rows[y] = cols, h)
	WorkerThreadPool.wait_for_group_task_completion(id)
	var img := Image.create(w, h, false, Image.FORMAT_RGBA8)
	for y in h:
		for x in w:
			img.set_pixel(x, y, _rows[y][x])
	return img


# ---------------------------------------------------------------- the wall

## The stones: rough courses of uneven height, stones of very different widths, each shoved off its line, and small
## packing stones pushed into the gaps.
func _lay_stones() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 1187
	var hs: Array[float] = []
	var tot := 0.0
	for i in 11:
		hs.append(rng.randf_range(0.65, 1.45))
		tot += hs[-1]
	var y := 0.0
	for hh in hs:
		var rh := hh / tot * WALL
		var ws: Array[float] = []
		var wt := 0.0
		while wt < WALL:
			ws.append(rh * rng.randf_range(0.8, 2.3))
			wt += ws[-1]
		var x := rng.randf() * WALL
		for ww in ws:
			var real := ww / wt * WALL
			_sites.append(Vector2(fposmod(x + real * 0.5, WALL), fposmod(y + rh * (0.5 + rng.randf_range(-0.24, 0.24)), WALL)))
			x += real
		y += rh
		for k in 3:
			_sites.append(Vector2(rng.randf() * WALL, fposmod(y + rng.randf_range(-0.03, 0.03), WALL)))
	_bins.resize(BINS * BINS)
	for i in _bins.size():
		_bins[i] = []
	for i in _sites.size():
		_bins[int(_sites[i].y / WALL * BINS) * BINS + int(_sites[i].x / WALL * BINS)].append(i)


## [distance to the stone's edge in meters, the stone, the place on it].
func _stone_at(p: Vector2) -> Array:
	var near: Array = []
	var bx := floori(p.x / WALL * BINS)
	var by := floori(p.y / WALL * BINS)
	var best := 9.0
	var at := Vector2.ZERO
	var id := 0
	for j in range(by - 2, by + 3):
		for i in range(bx - 2, bx + 3):
			for s: int in _bins[posmod(j, BINS) * BINS + posmod(i, BINS)]:
				var q := _sites[s] + Vector2(floorf(float(i) / BINS), floorf(float(j) / BINS)) * WALL
				var d := Vector2(q.x - p.x, (q.y - p.y) * FLAT)
				near.append(d)
				var l := d.length()
				if l < best:
					best = l
					at = d
					id = s
	var e := 1.0
	for d: Vector2 in near:
		var ab := d - at
		var l := ab.length()
		if l < 0.0001:
			continue
		ab /= l
		var dist := ((d + at) * 0.5).dot(ab) / Vector2(ab.x, ab.y * FLAT).length()
		# A soft minimum rounds the corners off.
		var k := clampf(0.5 + 0.5 * (e - dist) / 0.03, 0.0, 1.0)
		e = lerpf(e, dist, k) - 0.03 * k * (1.0 - k)
	return [e, id, -at]


func _wall_px(x: int, y: int, _w: int, _h: int) -> Array:
	var m := WALL / N
	var p := Vector2(x, y) * m
	p += Vector2(_n("warp", x, y) - 0.5, _n("warp2", x, y) - 0.5) * 0.085
	p += Vector2(_n("fine", x, y) - 0.5, _n("fine", x + 400, y + 200) - 0.5) * 0.016
	var s := _stone_at(p)
	var d: float = s[0]
	var id: int = s[1]
	var at: Vector2 = s[2]
	var grit := _n("grit", x, y)
	var fine := _n("fine", x, y)
	# Mortar: wide and narrow by turns, smeared over an edge here and there.
	var joint := 0.004 + 0.018 * _n("mid", x + 90, y) + 0.012 * smoothstep(0.58, 0.75, _n("blotch", x, y + 300))
	var on := smoothstep(joint, joint + 0.005, d)
	# The stone: its own tone, its own patch of the rock scan, turned its own way.
	var c: Color = STONES[int(_hash(id, 1) * STONES.size()) % STONES.size()]
	var turned := at.rotated((_hash(id, 2) - 0.5) * 1.2 + (PI if _hash(id, 3) > 0.5 else 0.0)) / m * 1.3
	var sc := _scan[posmod(int(turned.y + _hash(id, 4) * N), N) * N + posmod(int(turned.x + _hash(id, 5) * N), N)]
	var tone := 0.82 + 0.34 * _hash(id, 6)
	c = c * (tone * lerpf(0.62, 1.42, clampf((sc - 0.12) / 0.5, 0.0, 1.0)))
	c = c * lerpf(0.86, 1.12, _n("mid", x, y)) * lerpf(0.93, 1.06, grit)
	# Lichen and rust-brown stains, sparse.
	c = c.lerp(Color(0.46, 0.46, 0.38), smoothstep(0.66, 0.74, _n("fine", x + 700, y + 50)) * smoothstep(0.5, 0.65, _n("blotch", x + 200, y)) * 0.55)
	c = c.lerp(Color(0.33, 0.24, 0.15), smoothstep(0.55, 0.8, _n("mid", x + 500, y + 500)) * 0.35)
	var grey := c.get_luminance()
	c = c.lerp(Color(grey * 1.03, grey, grey * 0.93), 0.42)
	# Dirt gathers where stone meets mortar.
	c = c * lerpf(0.55, 1.0, smoothstep(0.0, 0.03, d - joint))
	var mo := MORTAR * lerpf(0.7, 1.2, grit) * lerpf(0.8, 1.12, fine)
	mo = mo * lerpf(0.72, 1.0, smoothstep(0.0, 0.012, joint - d))
	mo = mo.lerp(Color(0.2, 0.22, 0.12), smoothstep(0.55, 0.72, _n("blotch", x + 600, y + 700)) * 0.6)
	c = mo.lerp(c, on)
	# Years of rain and smoke over everything.
	c = c * lerpf(0.72, 1.08, smoothstep(0.3, 0.7, _n("blotch", x, y)))
	c.a = 1.0
	# Heights: a rounded shoulder, a face tipped a little its own way, the rock's own broken surface.
	var inside := maxf(d - joint, 0.0)
	var ht := 0.024 * (1.0 - exp(-inside / 0.016))
	ht += on * (at.x * (_hash(id, 7) - 0.5) * 0.12 + at.y * (_hash(id, 8) - 0.5) * 0.12)
	ht += on * ((sc - 0.35) * 0.013 + (_n("mid", x, y) - 0.5) * 0.016 + (fine - 0.5) * 0.004)
	ht += (1.0 - on) * ((fine - 0.5) * 0.006 + (grit - 0.5) * 0.003)
	return [c, ht]


## Dressed stone (caps, footings, steps, milestones): tooled once, worn and grubby now. One tile is a meter.
func _dressed_px(x: int, y: int, w: int, _h: int) -> Array:
	var k := N / w
	var X := x * k
	var Y := y * k
	var sc := _scan[posmod(Y + 128, N) * N + X]
	var c := Color(0.42, 0.395, 0.345) * lerpf(0.72, 1.28, clampf((sc - 0.15) / 0.45, 0.0, 1.0))
	c = c * lerpf(0.75, 1.1, _n("blotch", X, Y)) * lerpf(0.9, 1.08, _n("grit", X, Y))
	c = c.lerp(Color(0.24, 0.25, 0.16), smoothstep(0.55, 0.72, _n("mid", X + 300, Y)) * 0.45)
	c = c.lerp(Color(0.47, 0.46, 0.39), smoothstep(0.66, 0.74, _n("fine", X, Y + 90)) * 0.5)
	c.a = 1.0
	return [c, (sc - 0.35) * 0.012 + (_n("mid", X, Y) - 0.5) * 0.012 + (_n("fine", X, Y) - 0.5) * 0.004]


# ---------------------------------------------------------------- cloth

## Cloth that has hung outside for years: `src` (or bare linen) gone grey-brown, streaked by rain, ringed by damp,
## specked with mildew, creased. `size` is its width in meters (0 = paint on wood: grime, no creases).
func _cloth_px(x: int, y: int, w: int, h: int, src: Image, size: float, hung: bool) -> Array:
	var k := float(N) / w
	var X := int(x * k)
	var Y := int(y * k)
	var c := Color(0.62, 0.565, 0.455) if src == null else src.get_pixel(x, y)
	var alpha := c.a
	var grit := _n("grit", X, Y)
	var fine := _n("fine", X, Y)
	var blotch := _n("blotch", X, Y)
	# White goes to the colour of an old sack; the red dulls with it.
	if src != null:
		var grey := c.get_luminance()
		c = c.lerp(Color(grey, grey, grey), 0.22)
		c = Color(c.r * 0.72, c.g * 0.66, c.b * 0.55)
	# Broad dirt, then streaks where the rain runs down.
	c = c * lerpf(0.8, 1.05, smoothstep(0.2, 0.8, blotch * 0.7 + _n("mid", X + 70, Y + 30) * 0.3))
	var streak := _n("mid", X * 2, int(Y * 0.12)) * 0.6 + _n("fine", X * 2, int(Y * 0.1) + 300) * 0.4
	c = c * lerpf(1.0, 0.68, smoothstep(0.48, 0.72, streak) * (0.6 if src != null else 0.35))
	# Tide marks round dried damp.
	var tide := _n("blotch", X + 333, Y + 555)
	c = c.lerp(Color(0.27, 0.205, 0.13), (1.0 - smoothstep(0.0, 0.016, absf(tide - 0.60))) * 0.24)
	c = c.lerp(Color(0.36, 0.29, 0.19), smoothstep(0.56, 0.78, tide) * 0.26)
	# Mildew.
	c = c.lerp(Color(0.13, 0.135, 0.10), smoothstep(0.63, 0.72, grit * 0.45 + fine * 0.55) * smoothstep(0.48, 0.62, _n("mid", X + 640, Y)) * 0.6)
	# The weave.
	c = c * (1.0 + 0.05 * (1.0 if (x + y) % 2 == 0 else -1.0)) * lerpf(0.93, 1.05, grit)
	if hung:
		var v := float(y) / h
		c = c.lerp(Color(0.14, 0.11, 0.075), smoothstep(0.66, 1.05, v + (fine - 0.5) * 0.3) * 0.66)
		c = c * lerpf(0.6, 1.0, smoothstep(0.0, 0.10, v))
		# A few moth holes and a torn, uneven hem.
		if v > 0.45 and _n("fine", X + 210, Y + 77) > 0.765:
			alpha = 0.0
		if v > 1.0 - 0.012 - 0.05 * smoothstep(0.42, 0.72, _n("mid", X, 40)):
			alpha = 0.0
	c.a = alpha
	if size <= 0.0:
		return [c, (fine - 0.5) * 0.0015]
	var crease := pow(1.0 - absf(_n("warp", X, Y) * 2.0 - 1.0), 5.0) + 0.7 * pow(1.0 - absf(_n("mid", X + 50, Y) * 2.0 - 1.0), 6.0)
	return [c, crease * 0.006 + (blotch - 0.5) * 0.02 + (fine - 0.5) * 0.0022]
