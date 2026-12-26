extends "res://tools/paint_castle_stone.gd"
## The Great Hall's painted and woven surfaces, as an English hall of the 12th century had them (owner, 2026-12-26):
##   hall_tiles     a 2 m square of inlaid clay floor tiles: buff clay in red, worn by feet
##   hall_limewash  a 4 m square of old limewashed wall, faint red lines painted on it to look like cut blocks
##   hall_dado      a 2 m square for the foot of the walls: painted drapery under a painted leaf scroll (its foot = the floor)
##   hall_linen     a 2 m square of heavy hung linen: banner cloth, with folds, smoke and dust
##   hall_runner    a woven runner, one width square: madder red, dull ochre and indigo
##   Godot_console.exe --headless --path . --script res://tools/paint_great_hall.gd [-- tiles limewash dado linen runner materials]
## then --import (once more with "materials" after the first run, so the materials find the pictures).

const HALL := "res://assets/castle/hall/"
const RED := Color(0.52, 0.25, 0.17)
const OCHRE := Color(0.63, 0.49, 0.29)
const INDIGO := Color(0.17, 0.20, 0.25)
const WASH := Color(0.735, 0.695, 0.60)


func _initialize() -> void:
	var t0 := Time.get_ticks_msec()
	var args := OS.get_cmdline_user_args()
	_dst = HALL
	if args != PackedStringArray(["materials"]):
		_prepare()
		for k: Array in [["tiles", _tiles_px, 2.0], ["limewash", _wash_px, 4.0], ["dado", _dado_px, 2.0], ["linen", _linen_px, 2.0], ["runner", _runner_px, 3.2]]:
			if args.is_empty() or k[0] in args:
				_paint("hall_" + str(k[0]), 1024, k[1], float(k[2]) / 1024.0)
	_hall_materials()
	print("great hall painted in %d ms" % (Time.get_ticks_msec() - t0))
	quit()


## 1 inside, 0 outside, over a soft edge `w`.
func _in(d: float, w := 0.02) -> float:
	return 1.0 - smoothstep(-w, w, d)


func _cross(u: float, v: float, size: float) -> float:
	var a := absf(u)
	var b := absf(v)
	if b > a:
		var t := a
		a = b
		b = t
	return maxf(b - (0.10 + 0.30 * a) * size, a - size)


func _tiles_px(x: int, y: int) -> Array:
	var p := Vector2(x, y) * 15.0 / 1024.0
	var ti := Vector2i(floori(p.x), floori(p.y))
	var f := p - Vector2(ti)
	var g := Vector2i(ti.x % 5, ti.y % 5)
	var id := ti.y * 15 + ti.x
	var soft := Vector2(_n("fine", x, y) - 0.5, _n("fine", x + 400, y + 200) - 0.5) * 0.05
	var inlay := 0.0
	var ground := Color(0.41, 0.215, 0.145)
	if g.x == 4 or g.y == 4:
		ground = Color(0.235, 0.215, 0.175)   # dark strips between the panels
		if g.x == 4 and g.y == 4:
			inlay = _in(absf(f.x - 0.5) + absf(f.y - 0.5) - 0.3, 0.04)
	else:
		var u := (g.x + f.x) * 0.5 - 1.0 + soft.x
		var v := (g.y + f.y) * 0.5 - 1.0 + soft.y
		var r := sqrt(u * u + v * v)
		match (ti.x / 5 + 2 * (ti.y / 5)) % 3:
			0:   # a cross pattee in a double ring
				inlay = maxf(_in(absf(r - 0.86) - 0.05), maxf(_in(absf(r - 0.73) - 0.02), _in(_cross(u, v, 0.58))))
				inlay = maxf(inlay, _in(Vector2(1.0 - absf(u), 1.0 - absf(v)).length() - 0.17))
			1:   # a quatrefoil with a berry in every lobe
				var a := maxf(absf(u), absf(v))
				var b := minf(absf(u), absf(v))
				var lobe := Vector2(a - 0.42, b).length()
				inlay = maxf(_in(absf(lobe - 0.38) - 0.05) * (1.0 - _in(b - a * 1.02 + 0.10)) if a - b < 0.1 else _in(absf(lobe - 0.38) - 0.05), _in(lobe - 0.12))
				inlay = maxf(inlay, maxf(_in(r - 0.10), _in(absf(Vector2(1.0 - absf(u), 1.0 - absf(v)).length() - 0.30) - 0.045)))
			2:   # an eight-petal flower in a lozenge
				var l := absf(u) + absf(v)
				var pet := cos(atan2(v, u) * 8.0)
				inlay = maxf(_in(absf(l - 0.92) - 0.05), _in(maxf(r - 0.44 - 0.06 * pet, 0.10 - r) + (0.0 if pet > -0.35 else 0.2)))
				inlay = maxf(inlay, _in(Vector2(1.0 - absf(u), 1.0 - absf(v)).length() - 0.24))
	var grit := _n("grit", x, y)
	var worn := smoothstep(0.42, 0.68, _n("mid", x + 77, y + 301) * 0.6 + _n("blotch", x, y) * 0.4 + (_hash(id, 3) - 0.5) * 0.16)
	var c := ground.lerp(Color(0.66, 0.53, 0.345), inlay)
	c = c.lerp(Color(0.455, 0.315, 0.22), worn * 0.72) * (0.84 + 0.28 * _hash(id, 1)) * lerpf(0.90, 1.08, grit)
	var d := minf(minf(f.x, 1.0 - f.x), minf(f.y, 1.0 - f.y)) * 0.133
	d -= 0.004 * _n("fine", x + 60, y) - 0.001
	var on := smoothstep(0.0005, 0.003, d)
	c = c * lerpf(0.72, 1.0, smoothstep(0.0, 0.018, d)) * lerpf(0.82, 1.08, _n("blotch", x + 300, y))
	c = (Color(0.25, 0.225, 0.185) * lerpf(0.7, 1.15, grit)).lerp(c, on)
	var ht := on * (0.0022 * smoothstep(0.0, 0.008, d) + (f.x - 0.5) * (_hash(id, 5) - 0.5) * 0.0028 + (f.y - 0.5) * (_hash(id, 6) - 0.5) * 0.0028)
	return [c, ht - worn * 0.0008 + (_n("fine", x, y) - 0.5) * 0.0008]


func _old_wash(x: int, y: int) -> Array:
	var blotch := _n("blotch", x, y)
	var mid := _n("mid", x + 210, y)
	var c := WASH * lerpf(0.92, 1.05, smoothstep(0.25, 0.75, blotch)) * lerpf(0.95, 1.04, _n("grit", x, y))
	c = c.lerp(Color(0.55, 0.47, 0.34), smoothstep(0.52, 0.75, _n("blotch", x + 400, y + 90)) * 0.16)   # smoke and damp
	# Where the lime has flaked: the coarser coat under it.
	var flake := smoothstep(0.70, 0.72, mid * 0.75 + _n("fine", x + 33, y + 71) * 0.25)
	c = c.lerp(Color(0.52, 0.455, 0.36) * lerpf(0.82, 1.12, _n("grit", x + 9, y)), flake)
	# Hair cracks along the noise's own contour.
	var crack := (1.0 - smoothstep(0.0, 0.0035, absf(_n("warp", x, y) - 0.47))) * smoothstep(0.45, 0.6, _n("mid", x + 600, y + 10))
	c = c * (1.0 - 0.45 * crack)
	return [c, (blotch - 0.5) * 0.05 + (mid - 0.5) * 0.018 + (_n("fine", x, y) - 0.5) * 0.004 - flake * 0.004 - crack * 0.002, flake]


func _paint_on(c: Color, paint: Color, amount: float, x: int, y: int, flake: float) -> Color:
	var left := smoothstep(0.30, 0.62, _n("mid", x + 640, y + 380) * 0.55 + _n("fine", x + 240, y + 480) * 0.45)
	return c.lerp(paint * lerpf(0.88, 1.08, _n("blotch", x + 150, y)), clampf(amount, 0.0, 1.0) * lerpf(0.55, 1.0, left) * (1.0 - flake))


func _wash_px(x: int, y: int) -> Array:
	var o := _old_wash(x, y)
	var p := Vector2(x, y) * 4.0 / 1024.0 + Vector2(_n("mid", x, y) - 0.5, _n("mid", x + 300, y) - 0.5) * 0.016
	var row := floori(p.y / 0.5)
	var ly := absf(p.y - (row + 0.5) * 0.5)
	var px := p.x + (0.5 if posmod(row, 2) == 1 else 0.0)
	var lx := absf(fposmod(px, 1.0) - 0.5)
	# A pair of thin lines all round every "block".
	var e := minf(0.25 - ly, 0.5 - lx)
	var line := _in(absf(e - 0.012) - 0.005, 0.003)
	var c := _paint_on(o[0], RED, line * 0.62, x, y, o[2])
	if posmod(floori(px) + row / 2, 2) == 0:   # a five-petal flower in every other one
		var q := Vector2(fposmod(px, 1.0) - 0.5, p.y - (row + 0.5) * 0.5)
		var r := q.length()
		var pet := 0.052 + 0.016 * cos(q.angle() * 5.0)
		c = _paint_on(c, RED, _in(absf(r - pet) - 0.004, 0.003) * 0.6 + _in(r - 0.013, 0.003) * 0.6, x, y, o[2])
	return [c, o[1]]


func _dado_px(x: int, y: int) -> Array:
	var o := _old_wash(x, y)
	var p := Vector2(x, y) * 2.0 / 1024.0 + Vector2(_n("mid", x, y) - 0.5, _n("mid", x + 300, y) - 0.5) * 0.014
	var up := 2.0 - p.y   # above the floor
	var c: Color = o[0]
	if up < 1.5:
		# A cloth hung from rings every half meter: it sags between them, and its folds fan out from each ring.
		var k := fposmod(p.x, 0.5) - 0.25
		var sag := 1.46 - 0.17 * cos(k * TAU)
		var under := _in(up - sag, 0.004)
		var fan := k * (1.0 + 0.55 * clampf((sag - up) / 1.2, 0.0, 1.0))
		var fold := absf(fposmod(fan * 11.0 + 0.5, 1.0) - 0.5) * 2.0
		var cloth := RED.lerp(Color(0.40, 0.175, 0.125), smoothstep(0.55, 0.95, fold))
		cloth = cloth.lerp(Color(0.66, 0.40, 0.27), 1.0 - smoothstep(0.05, 0.22, fold))
		c = _paint_on(c, cloth, under * 0.86, x, y, o[2])
		c = _paint_on(c, OCHRE, _in(absf(up - sag + 0.05) - 0.018, 0.004) * 0.8, x, y, o[2])
		c = _paint_on(c, Color(0.30, 0.15, 0.11), _in(absf(up - sag) - 0.006, 0.003) * 0.8, x, y, o[2])
		c = c.lerp(Color(0.25, 0.20, 0.15), (1.0 - smoothstep(0.0, 0.30, up + (_n("mid", x + 80, y) - 0.5) * 0.3)) * 0.55)   # splashes and damp off the floor
	else:
		# Between two bands, a stem that waves and curls a leaf into every hollow.
		for b: float in [1.53, 1.95]:
			c = _paint_on(c, RED, _in(absf(up - b) - 0.020, 0.003) * 0.85, x, y, o[2])
			c = _paint_on(c, OCHRE, _in(absf(up - b - (0.035 if b < 1.7 else -0.035)) - 0.007, 0.003) * 0.85, x, y, o[2])
		var w := p.x * TAU / 0.5
		c = _paint_on(c, RED, _in(absf(up - 1.74 - 0.085 * sin(w)) - 0.011, 0.004) * 0.85, x, y, o[2])
		var q := Vector2(fposmod(p.x, 0.5) - 0.125, up - 1.71)
		if q.x > 0.125:
			q = Vector2(q.x - 0.25, 1.77 - up)
		var r := q.length()
		var turn := fposmod(q.angle() + 0.6, TAU)
		c = _paint_on(c, RED, _in(absf(r - 0.072 + 0.006 * turn) - 0.007, 0.004) * (0.85 if turn > 0.7 else 0.0), x, y, o[2])
		c = _paint_on(c, OCHRE, _in(r - 0.030 - 0.012 * cos(q.angle() * 3.0), 0.004) * 0.85, x, y, o[2])
	return [c, o[1] * 0.6]


func _runner_px(x: int, y: int) -> Array:
	# Threads: the pattern steps from one to the next, as woven patterns do.
	var u := (floorf(x / 1024.0 * 256.0) + 0.5) / 256.0
	var v := (floorf(y / 1024.0 * 256.0) + 0.5) / 256.0
	var d := minf(u, 1.0 - u)
	var madder := Color(0.42, 0.135, 0.105)
	var dark := Color(0.31, 0.10, 0.085)
	var c := madder
	if d < 0.045:
		c = INDIGO
	elif d < 0.057 or (d > 0.155 and d < 0.165):
		c = OCHRE * 0.92
	elif d < 0.155:
		c = dark
		var l := absf(fposmod(v * 12.0, 1.0) - 0.5) * 2.0 + absf(d - 0.106) / 0.040
		if l < 0.95:
			c = OCHRE * 0.88 if floori(v * 12.0) % 2 == 0 else Color(0.33, 0.35, 0.27)
		if l < 0.42:
			c = dark
	elif d < 0.175:
		c = INDIGO
	else:
		var q := Vector2(u - 0.5, (fposmod(v * 2.0, 1.0) - 0.5) * 0.5)
		var r := q.length()
		if r < 0.205:
			c = OCHRE * 0.9 if r > 0.188 or (r < 0.150 and r > 0.140) else (dark if r > 0.150 else INDIGO)
			var pet := cos(q.angle() * 8.0)
			if r < 0.115 + 0.012 * pet and r > 0.035 and pet > -0.45:
				c = OCHRE * 0.9
			if r < 0.024:
				c = madder
		else:
			var s := Vector2(absf(u - 0.5) - 0.235, (fposmod(v * 2.0 + 0.5, 1.0) - 0.5) * 0.5)
			var cr := _cross(s.x, s.y, 0.055)
			if cr < 0.0:
				c = OCHRE * 0.85
			elif absf(u - 0.5) < 0.018 and absf(s.y) < 0.018:
				c = OCHRE * 0.85
	# Every dye lot a little different across the width, feet down the middle, the whole of it dusty.
	var row := _n("mid", 40, y) * 0.6 + _n("fine", 300, y) * 0.4
	c = c * lerpf(0.80, 1.18, row) * lerpf(0.86, 1.10, _n("grit", x, y))
	var walked := smoothstep(0.38, 0.10, absf(u - 0.5)) * smoothstep(0.30, 0.66, _n("mid", x + 500, y + 120) * 0.5 + _n("blotch", x, y) * 0.5)
	c = c.lerp(Color(0.33, 0.235, 0.175), 0.16 + 0.42 * walked)
	c = c * lerpf(0.80, 1.08, _n("blotch", x + 90, y + 700))
	var rib := 0.5 + 0.5 * sin(y * TAU / 8.0)
	var ht := rib * 0.0016 + (_n("blotch", x, y) - 0.5) * 0.035 + (_n("mid", x, y) - 0.5) * 0.010
	return [c * lerpf(0.90, 1.04, rib), ht]


func _linen_px(x: int, y: int) -> Array:
	var u := x / 1024.0
	# Soft hanging folds, never quite upright, a few to the meter; they run on over the square's edges.
	var lean := 0.012 * sin(y * TAU / 1024.0) + (_n("warp", x, y) - 0.5) * 0.012
	var f := 0.0
	for k: Array in [[3.0, 0.1, 0.5], [5.0, 0.43, 0.3], [11.0, 0.7, 0.2]]:
		f += (0.5 + 0.5 * sin(TAU * (k[0] * (u + lean) + k[1]))) * k[2]
	var thread := 0.5 + 0.25 * sin(x * TAU / 4.0) + 0.25 * sin(y * TAU / 4.0)
	var c := Color(0.655, 0.615, 0.52) * lerpf(0.88, 1.05, smoothstep(0.15, 0.85, f))
	c = c.lerp(Color(0.44, 0.375, 0.27), smoothstep(0.50, 0.78, _n("blotch", x + 520, y + 60)) * 0.38)
	c = c * lerpf(0.94, 1.05, _n("mid", x + 20, y)) * lerpf(0.93, 1.05, _n("grit", x, y)) * lerpf(0.94, 1.03, thread)
	return [c, f * 0.022 + thread * 0.0008]


func _hall_materials() -> void:
	var sh := load("res://game/world/castle_stone.gdshader")
	for d: Array in [   # name, folder and picture, meters a tile covers, tint, moss, by UV, chevrons
			["tiles", HALL + "hall_tiles", 2.0, Color(1, 1, 1), 0.0, false, 0.0],
			["limewash", HALL + "hall_limewash", 4.0, Color(1, 1, 1), 0.0, false, 0.0],
			["dado", HALL + "hall_dado", 2.0, Color(1, 1, 1), 0.0, false, 0.0],
			["linen", HALL + "hall_linen", 2.0, Color(1, 1, 1), 0.0, false, 0.0],
			["pillar", DST + "castle_dressed", 2.0, Color(1.34, 1.30, 1.20), 0.0, true, 0.0],
			["pillar_chevron", DST + "castle_dressed", 2.0, Color(1.34, 1.30, 1.20), 0.0, true, 1.0]]:
		var m := ShaderMaterial.new()
		m.resource_name = d[0]
		m.shader = sh
		if ResourceLoader.exists(d[1] + ".png"):
			m.set_shader_parameter(&"stone", load(d[1] + ".png"))
			m.set_shader_parameter(&"stone_n", load(d[1] + "_n.png"))
			m.set_shader_parameter(&"macro", load(DST + "castle_macro.png"))
		m.set_shader_parameter(&"tile", d[2])
		m.set_shader_parameter(&"tint", d[3])
		m.set_shader_parameter(&"moss", d[4])
		m.set_shader_parameter(&"by_uv", d[5])
		m.set_shader_parameter(&"chevron", d[6])
		m.set_shader_parameter(&"rain", 0.3)
		ResourceSaver.save(m, HALL + d[0] + ".tres")
	# The windows from inside: the sky behind the same leaded panes (keep_daylight.gd turns it down at night).
	var g := ShaderMaterial.new()
	g.resource_name = "glass"
	g.shader = load("res://game/world/leaded_glass.gdshader")
	g.set_shader_parameter(&"fire", Color(0.72, 0.80, 0.86))
	g.set_shader_parameter(&"glow", 0.9)
	ResourceSaver.save(g, HALL + "glass.tres")
	var r := StandardMaterial3D.new()
	r.resource_name = "runner"
	if ResourceLoader.exists(HALL + "hall_runner.png"):
		r.albedo_texture = load(HALL + "hall_runner.png")
		r.normal_enabled = true
		r.normal_texture = load(HALL + "hall_runner_n.png")
	r.roughness = 1.0
	r.metallic_specular = 0.1
	r.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	ResourceSaver.save(r, HALL + "runner.tres")
