extends "res://tools/paint_great_hall.gd"
## The Noble Wing's surfaces, by the same painters and weavers as the Great Hall's (owner, 2026-12-26):
##   noble_boards  a 3 m square of old oak floorboards, broad ones and narrow ones, pegged at their ends, trodden pale
##   noble_dado    a 2 m square for the foot of the walls: a painted arcade of crossing round arches under a zigzag band
##   noble_rug     a 3.2 m woven rug: a 0.6 m border round a 2 m middle that castle_dressing.gd (_rug) repeats to any size
##   noble_rush    a 1 m square of plaited rush matting
##   noble_silk    a 2 m square of hanging: birds either side of a tree, and flowers, by turns in beaded rings
##   Godot_console.exe --headless --path . --script res://tools/paint_noble_wing.gd [-- boards dado rug rush silk materials]
## then --import (once more with "materials" after the first run, so the materials find the pictures).

const NOBLE := "res://assets/castle/noble/"
const GREEN := Color(0.33, 0.36, 0.26)
const BLUE := Color(0.165, 0.205, 0.265)
const MADDER := Color(0.40, 0.135, 0.10)

var _cols: Array = []   # floorboards: [x0, x1, [joint, ...]]


func _initialize() -> void:
	var t0 := Time.get_ticks_msec()
	var args := OS.get_cmdline_user_args()
	_dst = NOBLE
	if args != PackedStringArray(["materials"]):
		_prepare()
		var x := 0
		var k := 0
		while x < 1024:
			var x1 := x + 78 + int(_hash(k, 61) * 64.0)
			if x1 > 960:
				x1 = 1024
			var j := int(_hash(k, 62) * 1024.0)
			_cols.append([x, x1, [j, (j + 420 + int(_hash(k, 63) * 200.0)) % 1024]])
			_cols[-1][2].sort()
			x = x1
			k += 1
		for t: Array in [["boards", _boards_px, 3.0], ["dado", _arcade_px, 2.0], ["rug", _rug_px, 3.2], ["rush", _rush_px, 1.0], ["silk", _silk_px, 2.0]]:
			if args.is_empty() or t[0] in args:
				_paint("noble_" + str(t[0]), 1024, t[1], float(t[2]) / 1024.0)
	_noble_materials()
	print("noble wing painted in %d ms" % (Time.get_ticks_msec() - t0))
	quit()


func _boards_px(x: int, y: int) -> Array:
	var k := 0
	while x >= int(_cols[k][1]):
		k += 1
	var bd: Array = _cols[k]
	var js: Array = bd[2]
	var second := y >= int(js[0]) and y < int(js[1])
	var id := k * 2 + (1 if second else 0)
	var wob := (_n("mid", 77 * k, y) - 0.5) * 3.0
	var dx := minf(x - int(bd[0]) + wob, int(bd[1]) - x - wob)
	var dy := 1024.0
	for j: int in js:
		dy = minf(dy, minf(posmod(y - j, 1024), posmod(j - y, 1024)))
	var ox := int(_hash(id, 71) * 1000.0)
	var oy := int(_hash(id, 72) * 1000.0)
	# The grain runs down the board; round knots push it aside.
	var knot := smoothstep(0.74, 0.84, _n("fine", x + ox, y + oy))
	var gx := x * 7 + ox + int((_n("mid", x + ox, y + oy) - 0.5) * 80.0)
	var grain := _n("mid", gx, y + oy) * 0.55 + _n("fine", gx, y + oy) * 0.45
	var pore := smoothstep(0.60, 0.72, _n("fine", x * 13 + ox, y + oy))
	var c := Color(0.375, 0.285, 0.190) * lerpf(0.72, 1.22, _hash(id, 73))
	c = c.lerp(Color(0.40, 0.335, 0.25) * lerpf(0.8, 1.1, _hash(id, 75)), _hash(id, 74) * 0.6)   # some boards greyer
	c = c * lerpf(0.70, 1.22, smoothstep(0.28, 0.72, grain)) * (1.0 - 0.30 * pore) * (1.0 - 0.45 * knot)
	var worn := smoothstep(0.45, 0.72, _n("blotch", x + 210, y + 80) * 0.7 + _n("mid", x + 90, y) * 0.3)
	c = c.lerp(Color(0.50, 0.415, 0.30) * lerpf(0.88, 1.08, grain), worn * 0.42)
	c = c.lerp(Color(0.19, 0.145, 0.10), smoothstep(0.55, 0.78, _n("blotch", x + 620, y + 480)) * 0.45)
	var gap := smoothstep(1.0, 3.4, minf(dx, dy * 1.2))
	c = c * lerpf(0.75, 1.0, smoothstep(2.0, 13.0, minf(dx, dy)))
	# Two oak pegs hold each end.
	var peg := 0.0
	var wide := float(int(bd[1]) - int(bd[0]))
	for side: float in [0.24, 0.76]:
		peg = maxf(peg, 1.0 - smoothstep(3.6, 4.8, Vector2(x - int(bd[0]) - wide * side, dy - 15.0).length()))
	c = c.lerp(Color(0.17, 0.12, 0.08), peg * 0.75)
	c = Color(0.055, 0.043, 0.032).lerp(c, gap)
	var u := (x - int(bd[0])) / wide - 0.5
	return [c, gap * (0.004 - 0.0045 * u * u * (0.5 + _hash(id, 76))) + (grain - 0.5) * 0.0022 + (_hash(id, 77) - 0.5) * 0.0015 - worn * 0.0006]


## The wall's foot: slim columns, round arches that cross each other, a zigzag band over them.
func _arcade_px(x: int, y: int) -> Array:
	var o := _old_wash(x, y)
	var p := Vector2(x, y) * 2.0 / 1024.0 + Vector2(_n("mid", x, y) - 0.5, _n("mid", x + 300, y) - 0.5) * 0.012
	var up := 2.0 - p.y
	var c: Color = o[0]
	var fl: float = o[2]
	const STEP := 0.25
	const SPRING := 0.98
	var dark := Color(0.26, 0.15, 0.11)
	if up < 1.42:
		var k := floori(p.x / STEP)
		var fx := p.x - (k + 0.5) * STEP   # columns stand at the middle of every step
		# What is seen between the columns: a dull green field, lighter where the arches cross.
		var under := 0.0
		for j: int in [k - 1, k, k + 1]:
			var q := Vector2(p.x - (j + 0.5) * STEP, up - SPRING)
			if q.y < 0.0:
				under = 1.0
			elif q.length() < STEP:
				under = 1.0
		c = _paint_on(c, GREEN, under * 0.62 * smoothstep(0.17, 0.19, up), x, y, fl)
		if up > SPRING:
			# Odd arches pass over even ones on their left side, under them on their right, as if woven.
			for turn: int in [0, 1, 2]:
				for j: int in [k - 2, k - 1, k, k + 1]:
					var q := Vector2(p.x - (j + 0.5) * STEP, up - SPRING)
					var odd := posmod(j, 2)
					var layer := odd if turn < 2 else 0
					if (turn < 2 and layer != turn) or (turn == 2 and (odd == 1 or q.x < 0.0)):
						continue
					var r := absf(q.length() - STEP)
					c = _paint_on(c, dark, _in(r - 0.030, 0.003), x, y, fl)
					c = _paint_on(c, RED if odd else OCHRE, _in(r - 0.023, 0.003) * 0.95, x, y, fl)
		else:
			var a := absf(fx)
			var cap := smoothstep(SPRING - 0.10, SPRING - 0.01, up)
			var half := 0.022 + 0.030 * cap * cap
			if up < 0.27:
				half = 0.040 if up > 0.235 or up < 0.21 else 0.030
			if up > 0.17:
				c = _paint_on(c, dark, _in(a - half - 0.006, 0.003), x, y, fl)
				var shaft := Color(0.70, 0.62, 0.47).lerp(OCHRE * 0.82, smoothstep(-0.02, 0.025, fx))
				if posmod(k, 2) == 1 and cap < 0.05 and up > 0.27:   # every other shaft twisted like a rope
					shaft = shaft.lerp(RED, _in(absf(fposmod(up * 11.0 + fx * 14.0, 1.0) - 0.5) - 0.2, 0.04) * 0.85)
				c = _paint_on(c, shaft, _in(a - half, 0.003), x, y, fl)
				c = _paint_on(c, dark, _in(absf(up - SPRING + 0.11) - 0.004, 0.002) * _in(a - 0.034, 0.003), x, y, fl)
		c = _paint_on(c, dark, _in(absf(up - 0.175) - 0.006, 0.003), x, y, fl)
		if up < 0.17:
			c = _paint_on(c, RED * 0.8, 0.8, x, y, fl)
			c = _paint_on(c, OCHRE, _in(absf(fposmod(p.x + up, 0.125) - 0.0625) - 0.018, 0.004) * 0.6, x, y, fl)
		c = c.lerp(Color(0.22, 0.18, 0.135), (1.0 - smoothstep(0.0, 0.34, up + (_n("mid", x + 80, y) - 0.5) * 0.35)) * 0.6)
	else:
		for b: float in [1.46, 1.90]:
			c = _paint_on(c, RED, _in(absf(up - b) - 0.022, 0.003) * 0.9, x, y, fl)
			c = _paint_on(c, OCHRE, _in(absf(up - b - (0.042 if b < 1.6 else -0.042)) - 0.009, 0.003) * 0.9, x, y, fl)
		if up > 1.52 and up < 1.84:
			var zig := absf(fposmod(p.x, 0.25) - 0.125) * 2.0   # 0 to 0.25
			var h := up - 1.555 - zig
			c = _paint_on(c, RED, _in(absf(h) - 0.020, 0.003) * 0.88, x, y, fl)
			c = _paint_on(c, GREEN, _in(absf(h - 0.045) - 0.012, 0.003) * 0.8, x, y, fl)
			c = _paint_on(c, OCHRE, _in(Vector2(fposmod(p.x + 0.125, 0.25) - 0.125, up - 1.575).length() - 0.020, 0.003) * 0.9, x, y, fl)
			c = _paint_on(c, OCHRE, _in(Vector2(fposmod(p.x, 0.25) - 0.125, up - 1.78).length() - 0.020, 0.003) * 0.9, x, y, fl)
	return [c, o[1] * 0.6]


## The rug. The middle (from pixel 192 to 832) holds two by two patterns, and every noise comes round with it.
func _rug_px(x: int, y: int) -> Array:
	var tx := (floorf(x / 4.0) + 0.5) * 4.0   # threads
	var ty := (floorf(y / 4.0) + 0.5) * 4.0
	var d := minf(minf(tx, 1024.0 - tx), minf(ty, 1024.0 - ty))
	var side := absf(tx - 512.0) > absf(ty - 512.0)
	var along := (ty if side else tx) - 192.0
	var c := MADDER
	if d < 192.0:
		var corner := (tx < 192.0 or tx > 832.0) and (ty < 192.0 or ty > 832.0)
		if d < 14.0 or (d > 170.0 and d < 182.0):
			c = BLUE * 0.8
		elif d < 20.0 or (d > 164.0 and d < 170.0) or d > 182.0:
			c = OCHRE * 0.86
		elif d < 46.0 or d > 140.0:
			c = Color(0.27, 0.095, 0.08)
			var t := absf(fposmod(along / 40.0, 1.0) - 0.5) * 2.0
			var m := absf(d - (33.0 if d < 90.0 else 152.0)) / 12.0
			if t + m < 0.85:
				c = OCHRE * 0.8
		elif d < 51.0 or d > 135.0:
			c = BLUE * 0.8
		else:
			c = MADDER * 0.95
			if corner:
				var q := Vector2(absf(tx - 512.0) - 419.0, absf(ty - 512.0) - 419.0)
				var r := q.length()
				if r < 38.0:
					c = OCHRE * 0.86 if r > 31.0 or (r < 24.0 and cos(q.angle() * 8.0) > -0.3 and r > 7.0) else BLUE
			else:
				# A stem that waves along the border with a leaf curled into every bend.
				var w := along * TAU / 160.0
				var m := d - 93.0
				if absf(m - 20.0 * sin(w)) < 4.5:
					c = OCHRE * 0.86
				var q := Vector2(fposmod(along, 80.0) - 40.0, m * (1.0 if fposmod(along, 160.0) < 80.0 else -1.0) + 12.0)
				var r := q.length()
				var pet := 13.0 + 5.0 * cos(q.angle() * 3.0 + PI * 0.5)
				if r < pet:
					c = Color(0.36, 0.38, 0.29) if r > 6.0 else OCHRE * 0.9
	else:
		var u := fposmod(tx - 192.0, 320.0) / 160.0 - 1.0
		var v := fposmod(ty - 192.0, 320.0) / 160.0 - 1.0
		var l := absf(u) + absf(v)
		var r := sqrt(u * u + v * v)
		c = BLUE
		if absf(l - 0.96) < 0.035:
			c = OCHRE * 0.8
		elif absf(l - 0.87) < 0.028:
			c = MADDER
		elif l < 0.60:
			c = MADDER * 0.95 if l < 0.55 else OCHRE * 0.84
			if _cross(u, v, 0.40) < 0.0:
				c = OCHRE * 0.9
			if r < 0.07:
				c = BLUE
		elif l < 0.8:
			if absf(absf(u) - absf(v)) < 0.05 and l > 0.66:
				c = OCHRE * 0.74
		else:
			var q := Vector2(1.0 - absf(u), 1.0 - absf(v))
			var pet := 0.24 + 0.07 * cos(q.angle() * 8.0)
			if q.length() < pet:
				c = MADDER * 1.05 if q.length() > 0.09 else OCHRE * 0.9
	# Dye that took unevenly, dust, and the paths feet have worn, all on noise as wide as the middle.
	var nx := int((x - 192) * 1.6)
	var ny := int((y - 192) * 1.6)
	var row := _n("mid", 40, ny) * 0.55 + _n("fine", 300, ny) * 0.45
	c = c * lerpf(0.78, 1.20, row) * lerpf(0.84, 1.12, _n("grit", x, y))
	c = c.lerp(Color(0.32, 0.25, 0.185), 0.14 + 0.34 * smoothstep(0.42, 0.70, _n("mid", nx + 500, ny + 120) * 0.5 + _n("blotch", nx, ny) * 0.5))
	c = c * lerpf(0.84, 1.08, _n("blotch", nx + 90, ny + 700))
	var rib := 0.5 + 0.5 * sin(y * TAU / 8.0)
	return [c * lerpf(0.88, 1.04, rib), rib * 0.0016 + (_n("mid", nx, ny) - 0.5) * 0.012]


func _rush_px(x: int, y: int) -> Array:
	# Plaits sewn side by side, each a hand's breadth.
	var w := 128
	var k := x / w
	var lx := (x % w) / float(w) - 0.5
	var s := y / 64.0 + absf(lx) * 1.7 + (0.5 if k % 2 else 0.0)
	var strand := floori(s) * 2 + (1 if lx > 0.0 else 0)
	var id := posmod(strand, 32) + k * 40
	var f := s - floorf(s)
	var c := Color(0.52, 0.425, 0.255).lerp(Color(0.44, 0.395, 0.25), _hash(id, 81)) * lerpf(0.74, 1.18, _hash(id, 82))
	var fibre := absf(fposmod(f * 5.0, 1.0) - 0.5) * 2.0
	c = c * lerpf(0.80, 1.06, fibre) * lerpf(0.84, 1.12, _n("grit", x, y))
	var round_ := sqrt(maxf(0.0, 1.0 - pow(absf(f - 0.5) * 2.0, 2.0)))
	var edge := smoothstep(0.0, 0.05, 0.5 - absf(lx))
	c = c * lerpf(0.42, 1.0, round_) * lerpf(0.45, 1.0, edge)
	c = c.lerp(Color(0.26, 0.205, 0.14), smoothstep(0.48, 0.74, _n("blotch", x, y)) * 0.45)
	return [c, round_ * 0.006 * edge + fibre * 0.0006]


func _seg(p: Vector2, a: Vector2, b: Vector2) -> float:
	var t := clampf((p - a).dot(b - a) / (b - a).length_squared(), 0.0, 1.0)
	return p.distance_to(a + (b - a) * t)


## A long-tailed bird that looks at the tree (toward -x), as silk weavers drew them; under 0 is inside.
func _bird(p: Vector2) -> float:
	var q := (p - Vector2(0.36, 0.06)).rotated(0.45)
	var d := Vector2(q.x / 0.20, q.y / 0.125).length() * 0.125 - 0.125
	d = minf(d, _seg(p, Vector2(0.27, -0.03), Vector2(0.20, -0.24)) - 0.052)
	d = minf(d, p.distance_to(Vector2(0.195, -0.27)) - 0.068)
	d = minf(d, _seg(p, Vector2(0.14, -0.265), Vector2(0.075, -0.235)) - 0.018)
	d = minf(d, _seg(p, Vector2(0.50, 0.10), Vector2(0.60, 0.36)) - 0.050)
	d = minf(d, _seg(p, Vector2(0.52, 0.10), Vector2(0.50, 0.40)) - 0.032)
	for lx: float in [0.30, 0.40]:
		d = minf(d, _seg(p, Vector2(lx, 0.16), Vector2(lx - 0.03, 0.40)) - 0.015)
		d = minf(d, _seg(p, Vector2(lx - 0.03, 0.40), Vector2(lx - 0.10, 0.41)) - 0.014)
	return d


func _silk_px(x: int, y: int) -> Array:
	var tx := floorf(x / 3.0) * 3.0 + 1.5
	var ty := floorf(y / 3.0) * 3.0 + 1.5
	var cell := Vector2i(int(tx) / 512, int(ty) / 512)
	var p := Vector2(fposmod(tx, 512.0) / 256.0 - 1.0, fposmod(ty, 512.0) / 256.0 - 1.0)
	var r := p.length()
	var gold := Color(0.60, 0.465, 0.265)
	var pale := Color(0.62, 0.55, 0.42)
	var c := MADDER * 0.98
	if r < 0.93:
		c = gold
		if r < 0.90 and r > 0.74:
			c = BLUE
			var a := fposmod(p.angle() * 20.0 / TAU, 1.0) - 0.5
			if Vector2(a * TAU * 0.82 / 20.0, r - 0.82).length() < 0.046:
				c = pale
		elif r <= 0.70:
			c = MADDER * 0.82
			if (cell.x + cell.y) % 2 == 0:
				# A tree with leaves in pairs, a bird on either side.
				var m := Vector2(absf(p.x), p.y)
				if m.x < 0.022 and p.y > -0.46 and p.y < 0.50:
					c = gold
				for k in 5:
					var ly := -0.42 + 0.19 * k
					if k > 2:
						ly += 0.02
					var q := (m - Vector2(0.07, ly)).rotated(0.7)
					if Vector2(q.x / 0.075, q.y / 0.032).length() < 1.0:
						c = Color(0.40, 0.42, 0.29)
				if _seg(m, Vector2(0.0, 0.50), Vector2(0.42, 0.50)) < 0.022:
					c = gold
				var b := _bird(m)
				if b < 0.0:
					c = pale
					var wing := (m - Vector2(0.40, 0.07)).rotated(0.45)
					if Vector2(wing.x / 0.125, wing.y / 0.058).length() < 1.0:
						c = BLUE if absf(fposmod(wing.x * 16.0, 1.0) - 0.5) > 0.16 else gold
					if m.distance_to(Vector2(0.187, -0.28)) < 0.018 or absf(_seg(m, Vector2(0.21, -0.20), Vector2(0.27, -0.18))) < 0.013:
						c = BLUE
				elif b < 0.014:
					c = BLUE * 0.8
			else:
				var pet := cos(p.angle() * 8.0)
				if r < 0.50 + 0.12 * pet and pet > -0.55:
					c = gold
				if r < 0.40 + 0.10 * pet and pet > -0.2:
					c = BLUE
				if r < 0.24:
					c = pale
				if r < 0.19:
					c = MADDER
				if _cross(p.x, p.y, 0.15) < 0.0:
					c = pale
	else:
		var q := Vector2(1.0 - absf(p.x), 1.0 - absf(p.y))
		var pet := cos(q.angle() * 4.0)
		if q.length() < 0.25 + 0.10 * pet:
			c = gold if q.length() > 0.12 else BLUE
		if q.length() < 0.05:
			c = pale
	# Old: faded where the light falls, smoky, darker in the soft folds it hangs in.
	var f := 0.5 + 0.32 * sin(TAU * (3.0 * x / 1024.0 + (_n("warp", x, y) - 0.5) * 0.5)) + 0.18 * sin(TAU * (7.0 * x / 1024.0 + 0.3))
	c = c.lerp(Color(0.42, 0.33, 0.24), 0.12 + 0.30 * smoothstep(0.45, 0.72, _n("blotch", x + 300, y + 40)))
	c = c * lerpf(0.76, 1.08, f) * lerpf(0.86, 1.10, _n("grit", x, y)) * lerpf(0.9, 1.06, _n("fine", x, y))
	return [c, f * 0.020 + 0.0008 * sin(y * TAU / 4.0)]


func _noble_materials() -> void:
	var sh := load("res://game/world/castle_stone.gdshader")
	for d: Array in [   # name, picture, meters a tile covers, tint
			["boards", NOBLE + "noble_boards", 3.0, Color(1, 1, 1)],
			["dado", NOBLE + "noble_dado", 2.0, Color(1, 1, 1)],
			["rush", NOBLE + "noble_rush", 1.0, Color(1, 1, 1)],
			["silk", NOBLE + "noble_silk", 2.0, Color(1, 1, 1)],
			["coverlet", NOBLE + "noble_silk", 1.1, Color(0.92, 0.95, 1.0)],
			["wool", HALL + "hall_linen", 2.0, Color(0.60, 0.20, 0.16)]]:
		var m := ShaderMaterial.new()
		m.resource_name = d[0]
		m.shader = sh
		if ResourceLoader.exists(d[1] + ".png"):
			m.set_shader_parameter(&"stone", load(d[1] + ".png"))
			m.set_shader_parameter(&"stone_n", load(d[1] + "_n.png"))
			m.set_shader_parameter(&"macro", load(DST + "castle_macro.png"))
		m.set_shader_parameter(&"tile", d[2])
		m.set_shader_parameter(&"tint", d[3])
		m.set_shader_parameter(&"moss", 0.0)
		m.set_shader_parameter(&"rain", 0.3)
		ResourceSaver.save(m, NOBLE + d[0] + ".tres")
	var r := StandardMaterial3D.new()
	r.resource_name = "rug"
	if ResourceLoader.exists(NOBLE + "noble_rug.png"):
		r.albedo_texture = load(NOBLE + "noble_rug.png")
		r.normal_enabled = true
		r.normal_texture = load(NOBLE + "noble_rug_n.png")
	r.roughness = 1.0
	r.metallic_specular = 0.1
	r.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	ResourceSaver.save(r, NOBLE + "rug.tres")
