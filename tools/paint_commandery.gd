extends "res://tools/paint_chapel.gd"
## The Commandery's painted surfaces, by the same painters as the other halls' (owner, 2026-12-27):
##   commandery_dado  a 2 m square for the foot of the walls: painted shields hung on a rail over a zigzag field
##   commandery_map   the campaign map on the table (2.0 x 3.2 m): ink and colour on joined skins
##   Godot_console.exe --headless --path . --script res://tools/paint_commandery.gd [-- dado map materials]
## then --import (once more with "materials" after the first run, so the materials find the pictures).

const COMMANDERY := "res://assets/castle/commandery/"
const INK := Color(0.13, 0.09, 0.065)


func _initialize() -> void:
	var t0 := Time.get_ticks_msec()
	var args := OS.get_cmdline_user_args()
	_dst = COMMANDERY
	if args != PackedStringArray(["materials"]):
		_prepare()
		for t: Array in [["dado", _shields_px, 2.0], ["map", _map_px, 2.6]]:
			if args.is_empty() or t[0] in args:
				_paint("commandery_" + str(t[0]), 1024, t[1], float(t[2]) / 1024.0)
	_commandery_materials()
	print("commandery painted in %d ms" % (Time.get_ticks_msec() - t0))
	quit()


func _shields_px(x: int, y: int) -> Array:
	var o := _old_wash(x, y)
	var fl: float = o[2]
	var p := Vector2(x, y) * 2.0 / 1024.0 + Vector2(_n("mid", x, y) - 0.5, _n("mid", x + 300, y) - 0.5) * 0.012
	var up := 2.0 - p.y
	var c: Color = o[0]
	if up < 0.86:   # the field below: broad zigzags, red and ochre by turns
		var zig := absf(fposmod(p.x, 0.25) - 0.125) * 1.1
		var band := (up + zig) / 0.17
		var f := absf(fposmod(band, 1.0) - 0.5)
		c = _paint_on(c, RED if posmod(floori(band), 2) == 0 else OCHRE, 0.88, x, y, fl)
		c = _paint_on(c, DARK, _in(0.47 - f, 0.03) * 0.8, x, y, fl)
	for b: float in [0.89, 1.90]:
		c = _paint_on(c, RED, _in(absf(up - b) - 0.034, 0.003) * 0.92, x, y, fl)
		c = _paint_on(c, OCHRE, _in(absf(up - b - (0.052 if b < 1.0 else -0.052)) - 0.010, 0.003) * 0.9, x, y, fl)
	if up > 0.96 and up < 1.83:
		c = _paint_on(c, LEAF, 0.55, x, y, fl)
		c = _paint_on(c, OCHRE * 0.7, _in(absf(up - 1.735) - 0.018, 0.003) * 0.95, x, y, fl)   # the rail they hang from
		c = _paint_on(c, DARK, _in(absf(absf(up - 1.735) - 0.021) - 0.004, 0.002) * 0.9, x, y, fl)
		var k := posmod(floori(p.x / 0.5), 4)
		var q := Vector2(fposmod(p.x, 0.5) - 0.25, up - 1.40)
		var strap := absf(absf(q.x) - (1.735 - up) * 0.55) - 0.007
		c = _paint_on(c, DARK, _in(strap, 0.002) * _in(up - 1.735, 0.002) * _in(1.60 - up, 0.002), x, y, fl)
		# A long shield: square shoulders a little bowed, sides drawing in to a point.
		var hw := 0.185
		if q.y < 0.04:
			hw *= sqrt(maxf(0.0, 1.0 - pow((0.04 - q.y) / 0.43, 2.0)))
		var top := 0.20 - q.x * q.x * 0.9
		var d := maxf(absf(q.x) - hw, q.y - top)
		if q.y < -0.36:
			d = maxf(d, -0.39 - q.y)
		if d < 0.02:
			var a := WASH
			var b := RED
			var mark := 1.0
			match k:
				0:
					mark = _cross(q.x / 0.17, (q.y - 0.02) / 0.17, 0.95) * 0.17
				1:
					a = RED
					b = OCHRE
					mark = absf(fposmod(q.y + absf(q.x) * 0.9, 0.19) - 0.095) - 0.036
				2:
					a = BLUE
					b = WASH
					mark = absf(absf(q.x) - absf(q.y - 0.0) * 0.62) - 0.028
				3:
					a = OCHRE
					b = DARK.lerp(RED, 0.35)
					mark = maxf(-q.x, -q.y) if q.x * q.y > 0.0 and q.x > 0.0 else (maxf(q.x, q.y) if q.x * q.y > 0.0 else 0.05)
			c = _paint_on(c, DARK, _in(d - 0.012, 0.003), x, y, fl)
			c = _paint_on(c, a, _in(d + 0.006, 0.003), x, y, fl * 0.6)
			c = _paint_on(c, b, _in(mark, 0.003) * _in(d + 0.006, 0.003), x, y, fl * 0.6)
			c = _paint_on(c, DARK, _in(absf(d + 0.022) - 0.003, 0.002) * 0.7, x, y, fl)
			var boss := q - Vector2(0, 0.02)
			if k != 0:
				c = _paint_on(c, Color(0.36, 0.35, 0.33), _in(boss.length() - 0.036, 0.003), x, y, 0.0)
				c = _paint_on(c, DARK, _in(absf(boss.length() - 0.037) - 0.004, 0.002), x, y, 0.0)
	c = c.lerp(Color(0.22, 0.18, 0.135), (1.0 - smoothstep(0.0, 0.34, up + (_n("mid", x + 80, y) - 0.5) * 0.35)) * 0.6)
	return [c, o[1] * 0.6]


func _line(p: Vector2, a: Vector2, b: Vector2) -> float:
	var t := clampf((p - a).dot(b - a) / (b - a).length_squared(), 0.0, 1.0)
	return p.distance_to(a.lerp(b, t))


## A little drawn castle or tower: distance to its ink lines.
func _keep_mark(q: Vector2, s: float, towers: int) -> float:
	var d := 1.0
	for k in towers:
		var m := Vector2((k - (towers - 1) * 0.5) * s * 0.75, 0)
		var h := s * (1.0 if towers > 1 and k == 1 else 0.7)
		var r := q - m
		d = minf(d, minf(_line(r, Vector2(-s * 0.28, 0), Vector2(-s * 0.28, -h)), _line(r, Vector2(s * 0.28, 0), Vector2(s * 0.28, -h))))
		d = minf(d, minf(_line(r, Vector2(-s * 0.36, -h), Vector2(s * 0.36, -h)), _line(r, Vector2(-s * 0.34, 0), Vector2(s * 0.34, 0))))
		for j in 3:
			d = minf(d, _line(r, Vector2((j - 1) * s * 0.3, -h), Vector2((j - 1) * s * 0.3, -h - s * 0.13)) - 0.004)
		d = minf(d, _line(r, Vector2(0, 0), Vector2(0, -s * 0.22)) - 0.006)
	return d


func _map_px(x: int, y: int) -> Array:
	var p := Vector2(x / 1024.0 * 2.0, y / 1024.0 * 3.2) + Vector2(_n("fine", x, y) - 0.5, _n("fine", x + 300, y) - 0.5) * 0.012
	var c := Color(0.62, 0.52, 0.355) * lerpf(0.86, 1.10, _n("blotch", x, y)) * lerpf(0.95, 1.04, _n("grit", x, y))
	c = c.lerp(Color(0.40, 0.29, 0.17), smoothstep(0.55, 0.78, _n("mid", x + 90, y + 40) * 0.5 + _n("blotch", x + 200, y) * 0.5) * 0.5)
	var ink := 0.0
	var pen := func(d: float, w: float) -> float:
		return _in(d - w, 0.003)
	# The skins' seams, sewn.
	for sy: float in [1.07, 2.13]:
		ink = maxf(ink, pen.call(absf(p.y - sy), 0.0015) * 0.6)
		if absf(p.y - sy) < 0.018:
			ink = maxf(ink, pen.call(absf(fposmod(p.x, 0.05) - 0.025), 0.002) * 0.7)
	var e := minf(minf(p.x, 2.0 - p.x), minf(p.y, 3.2 - p.y))
	# A river and its feeder, washed blue between inked banks.
	var rx := 1.12 + 0.24 * sin(p.y * 2.3) + 0.07 * sin(p.y * 6.1 + 1.0)
	var rw := 0.020 + 0.018 * p.y / 3.2
	var rd := absf(p.x - rx) * 0.85
	var ry := 1.72 + 0.16 * sin(p.x * 3.6)
	if p.x < 1.12 + 0.24 * sin(ry * 2.3):
		rd = minf(rd, absf(p.y - ry) + 0.012)
	c = c.lerp(BLUE * 1.35, _in(rd - rw, 0.004) * 0.75)
	ink = maxf(ink, pen.call(absf(rd - rw), 0.0025))
	var far := rd - rw
	# Hills in rows of humps, hatched on their dark side; woods of small round trees.
	var hill := smoothstep(0.50, 0.60, _n("blotch", x / 2 + 700, y / 2 + 200)) if far > 0.10 and e > 0.2 else 0.0
	var g := Vector2(floorf(p.x / 0.17), floorf(p.y / 0.11))
	var id := int(g.y) * 40 + int(g.x)
	var at := (g + Vector2(0.5 + (_hash(id, 91) - 0.5) * 0.4, 0.75)) * Vector2(0.17, 0.11)
	var q := p - at
	var keeps: Array = [[Vector2(0.95, 0.42), 0.17, 3], [Vector2(0.42, 1.38), 0.10, 1], [Vector2(1.62, 1.30), 0.10, 1], [Vector2(0.52, 2.42), 0.12, 2], [Vector2(1.58, 2.62), 0.10, 1]]
	var clear := true
	for kp: Array in keeps:
		if (at - (kp[0] as Vector2) + Vector2(0, float(kp[1]) * 0.4)).length() < float(kp[1]) * 1.9:
			clear = false
	var spot := _hash(id, 95)
	var near_river := absf(at.x - (1.12 + 0.24 * sin(at.y * 2.3))) < 0.17 or absf(at.y - 1.72 - 0.16 * sin(at.x * 3.6)) < 0.10
	if clear and not near_river and at.x > 0.2 and at.x < 1.8 and at.y > 0.2 and at.y < 3.0:
		var region := sin(at.x * 2.9 + 0.6) + sin(at.y * 2.2 + at.x)
		if region > 0.55 and spot < 0.85:
			var r := 0.050 + 0.018 * spot
			var up := -q.y
			if up > -0.004:
				ink = maxf(ink, pen.call(absf(Vector2(q.x, up * 0.95).length() - r), 0.0028))
				if q.x > 0.006 and Vector2(q.x, up).length() < r:
					ink = maxf(ink, pen.call(absf(fposmod(q.x * 0.8 + up * 0.5, 0.014) - 0.007), 0.0012) * 0.75)
					c = c.lerp(Color(0.42, 0.28, 0.15), 0.25)
		elif region < -0.35:
			for j in 3:
				var t := q - Vector2((j - 1) * 0.048, -0.022 - 0.014 * (j % 2))
				c = c.lerp(LEAF, _in(t.length() - 0.019, 0.003) * 0.7)
				ink = maxf(ink, pen.call(absf(t.length() - 0.020), 0.002))
				ink = maxf(ink, pen.call(_line(t, Vector2(0, 0.02), Vector2(0, 0.036)), 0.002))
	# Dotted roads between the holds, and the holds.
	for r: Array in [[0, 1], [0, 2], [1, 3], [2, 4], [3, 4]]:
		var a: Vector2 = keeps[r[0]][0]
		var b: Vector2 = keeps[r[1]][0]
		var ln := b - a
		var bow := p + ln.orthogonal().normalized() * 0.05 * sin(clampf((p - a).dot(ln) / ln.length_squared(), 0.0, 1.0) * PI)
		var t := (bow - a).dot(ln) / ln.length_squared()
		if t > 0.10 and t < 0.86 and fposmod(t * ln.length(), 0.045) < 0.028:
			var on := pen.call(_line(bow, a, b), 0.0035) as float
			c = c.lerp(RED * 0.9, on * 0.95)
			ink *= 1.0 - on
	for kp: Array in keeps:
		var d := _keep_mark(p - (kp[0] as Vector2), kp[1], kp[2])
		c = c.lerp(RED, _in((p - (kp[0] as Vector2) + Vector2(0, float(kp[1]) * 1.32)).length() - 0.018, 0.003) * 0.95)
		ink = maxf(ink, pen.call(d, 0.0032))
	# A border: two lines with a zigzag between.
	ink = maxf(ink, pen.call(absf(e - 0.055), 0.003))
	ink = maxf(ink, pen.call(absf(e - 0.115), 0.003))
	if e > 0.055 and e < 0.115:
		var run := p.y if minf(p.x, 2.0 - p.x) < minf(p.y, 3.2 - p.y) else p.x
		var z := e - 0.065 - absf(fposmod(run, 0.08) - 0.04)
		c = c.lerp(RED, _in(z, 0.003) * 0.7)
	c = c.lerp(INK, ink * lerpf(0.55, 0.95, _n("mid", x + 70, y)))
	c = c * lerpf(0.55, 1.0, smoothstep(0.0, 0.03, e + (_n("fine", x + 40, y) - 0.5) * 0.02))
	return [c, (_n("blotch", x, y) - 0.5) * 0.03 + (_n("mid", x, y) - 0.5) * 0.008]


func _commandery_materials() -> void:
	var m := ShaderMaterial.new()
	m.resource_name = "dado"
	m.shader = load("res://game/world/castle_stone.gdshader")
	if ResourceLoader.exists(COMMANDERY + "commandery_dado.png"):
		m.set_shader_parameter(&"stone", load(COMMANDERY + "commandery_dado.png"))
		m.set_shader_parameter(&"stone_n", load(COMMANDERY + "commandery_dado_n.png"))
		m.set_shader_parameter(&"macro", load(DST + "castle_macro.png"))
	m.set_shader_parameter(&"tile", 2.0)
	m.set_shader_parameter(&"tint", Color(1, 1, 1))
	m.set_shader_parameter(&"moss", 0.0)
	m.set_shader_parameter(&"rain", 0.3)
	ResourceSaver.save(m, COMMANDERY + "dado.tres")
	var r := StandardMaterial3D.new()
	r.resource_name = "map"
	if ResourceLoader.exists(COMMANDERY + "commandery_map.png"):
		r.albedo_texture = load(COMMANDERY + "commandery_map.png")
	r.roughness = 0.9
	r.metallic_specular = 0.2
	r.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	ResourceSaver.save(r, COMMANDERY + "map.tres")
