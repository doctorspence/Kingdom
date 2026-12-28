extends RefCounted
## The Throne Hall's vault: eight equal ribs cross as an eight-pointed star, every one A metres from the room's middle, so all of them are
## the same arch and every crossing meets. They lie on one ball (heights by `h`). Inside the star the cells are night blue with gilt stars, the
## octagon in its middle rises as a low dome, outside it the cells over the windows are ivory with red masonry lines.
## Everything round the room's middle (0, floor, -84.5), wall to +x unless it says otherwise; heights over the floor.

const M := preload("res://game/world/keep/k4_make.gd")
const A := 4.1
const S0 := A * 2.41421356   # where two ribs meet over a shaft
const R := 11.2
const YC := 5.577
const SPRING := 8.84         # the great shafts' capitals end here
const SPRING2 := 10.09       # the slender shafts'
const WALL := 11.2 - 0.78    # the webs start here (the second skin of the walls stands 0.75 off the old wall)
const EYE := Vector3(0, 0, 0)


static func h(r: float) -> float:
	return YC + sqrt(maxf(R * R - r * r, 0.0))


static func on(x: float, z: float) -> Vector3:
	return Vector3(x, h(Vector2(x, z).length()), z)


## A rib's outline: across, and down into the room. big: the star's own ribs.
static func rib_line(big: bool) -> M.Line2:
	if big:
		return M.Line2.new(-0.27, -0.06).to(-0.27, 0.10).to(-0.24, 0.13).roll(-0.185, 0.135, 0.055, 170, 10, 5, M.OCHRE).to(-0.12, 0.10, M.RED).to(-0.105, 0.20, M.RED) \
			.to(-0.14, 0.23).to(-0.14, 0.27).roll(0, 0.30, 0.135, 172, 8, 12).to(0.14, 0.27).to(0.14, 0.23).to(0.105, 0.20).to(0.12, 0.10, M.RED).roll(0.185, 0.135, 0.055, 170, 10, 5, M.OCHRE).to(0.24, 0.13).to(0.27, 0.10).to(0.27, -0.06)
	return M.Line2.new(-0.18, -0.06).to(-0.18, 0.07).to(-0.15, 0.10).to(-0.10, 0.08, M.RED).to(-0.085, 0.15, M.RED).roll(0, 0.18, 0.095, 172, 8, 9).to(0.085, 0.15).to(0.10, 0.08, M.RED).to(0.15, 0.10, M.RED).to(0.18, 0.07).to(0.18, -0.06)


## A rib along points of the vault, standing down into the room, its side square to `side`.
static func rib(m: M, pts: Array, side: Vector3, big: bool, zig := 0.0) -> void:
	var sx := []
	var sy := []
	for i in pts.size():
		var d: Vector3 = (pts[mini(i + 1, pts.size() - 1)] - pts[maxi(i - 1, 0)]).normalized()
		var n := side.cross(d).normalized()
		if n.y > 0.0 or (absf(n.y) < 0.02 and n.dot(-pts[i]) < 0.0):
			n = -n
		sx.append(side)
		sy.append(n)
	m.mode = 1.0
	m.sweep(rib_line(big), pts, sx, sy)
	if zig > 0.0:   # zigzag along both flanks
		m.mode = 0.0
		m.paint = M.IVORY
		var run := 0.0
		var k := 0
		for s: float in [-1.0, 1.0]:
			var line := []
			var ups := []
			run = 0.0
			k = 0
			for i in range(1, pts.size()):
				var l: float = (pts[i - 1] as Vector3).distance_to(pts[i])
				while run + l >= zig * 0.5 * k:
					var t: float = (zig * 0.5 * k - run) / l
					var up: Vector3 = ((sy[i - 1] as Vector3).lerp(sy[i], t)).normalized()
					var o := Vector2(0.115, 0.235) if k % 2 == 0 else Vector2(0.255, 0.115)
					line.append((pts[i - 1] as Vector3).lerp(pts[i], t) + side * s * o.x + up * o.y)
					ups.append((side * s * 0.75 + up * 0.65).normalized())
					k += 1
				run += l
			m.cord(line, ups, 0.032, 3)
		m.paint = M.BARE


static func plan(a: Vector2, b: Vector2, n: int) -> Array:
	var o := []
	for i in n + 1:
		var p := a.lerp(b, float(i) / n)
		o.append(on(p.x, p.y))
	return o


# ---- the star: one eighth, turned eight times --------------------------------------------------------

static func star_rib() -> ArrayMesh:
	var m := M.new()
	var pts := plan(Vector2(A, -S0), Vector2(A, S0), 44)
	pts.push_front(Vector3(A, SPRING - 0.35, -S0 - 0.06))
	pts.push_back(Vector3(A, SPRING - 0.35, S0 + 0.06))
	rib(m, pts, Vector3.RIGHT, true, 0.46)
	# the dome's own thin rib, from an octagon corner to the middle
	var rv := A / cos(PI / 8.0)
	var dir := Vector3(cos(PI / 8.0), 0, sin(PI / 8.0))
	var line := []
	for i in 15:
		var q := i / 14.0 * 0.92
		line.append(dir * rv * (1.0 - q) + Vector3(0, dome(q) - 0.02, 0))
	rib(m, line, Vector3(-dir.z, 0, dir.x), false)
	return m.mesh()


static func dome(q: float) -> float:   # 0 at the octagon .. 1 in the middle
	return h(A / cos(PI / 8.0)) + 1.78 * sqrt(maxf(0.0, 1.0 - pow(1.0 - q, 2.2)))


static func _cell(m: M, c: Array, n: int, puff: float) -> void:   # four corners on the ball: the cell between, a little domed
	var rows := []
	var tx := []
	var t2 := []
	for j in n + 1:
		var row := []
		var a := []
		var b := []
		for i in n + 1:
			var u := float(i) / n
			var w := float(j) / n
			var p: Vector2 = (c[0] as Vector2).lerp(c[1], u).lerp((c[3] as Vector2).lerp(c[2], u), w)
			var up := 16.0 * u * (1.0 - u) * w * (1.0 - w) * puff
			row.append(on(p.x, p.y) + Vector3(p.x * 0.05, 1, p.y * 0.05).normalized() * up)
			a.append(p)
			var d := 99.0
			var al := 0.0
			for k in 4:
				var e0: Vector2 = c[k]
				var e1: Vector2 = c[(k + 1) % 4]
				if e0.distance_to(e1) < 0.01:
					continue
				var q := Geometry2D.get_closest_point_to_segment_uncapped(p, e0, e1)
				if q.distance_to(p) < d:
					d = q.distance_to(p)
					al = q.distance_to(e0)
			b.append(Vector2(d, al))
		rows.append(row)
		tx.append(a)
		t2.append(b)
	m.sheet(rows, tx, t2, EYE + Vector3(0, 6, 0))


static func star_web() -> ArrayMesh:
	var m := M.new()
	m.paint = Color(1, 0, 0, 1)
	var x2 := A * sqrt(2.0)
	var v2 := A * tan(PI / 8.0)
	_cell(m, [Vector2(S0, -A), Vector2(x2, 0), Vector2(A, -v2), Vector2(A, -A)], 16, 0.26)
	_cell(m, [Vector2(x2, 0), Vector2(x2, 0.001), Vector2(A, v2), Vector2(A, -v2)], 10, 0.12)
	var rows := []
	var tx := []
	var t2 := []
	for j in 15:
		var q := j / 14.0
		var row := []
		var a := []
		var b := []
		for i in 13:
			var g := lerpf(-1.0, 1.0, i / 12.0)
			var y := v2 * g
			var e := Vector3(A, 0, y)
			var p := e * (1.0 - q)
			var side := h(Vector2(A, y).length()) - h(A / cos(PI / 8.0))
			p.y = dome(q) + side * (1.0 - q) + 0.16 * (1.0 - g * g) * sin(PI * minf(1.0, q * 1.1))
			row.append(p)
			a.append(Vector2(p.x, p.z) * (1.0 + 0.25 * (1.0 - q)))
			b.append(Vector2(minf(A * q * 1.1, v2 * (1.0 - absf(g)) * (1.0 - q) + 0.05) if q < 0.9 else 0.8, y + 4.0 if A * q < v2 * (1.0 - absf(g)) * (1.0 - q) else A * q))
		rows.append(row)
		tx.append(a)
		t2.append(b)
	m.sheet(rows, tx, t2, Vector3(0, 6, 0))
	return m.mesh()


# ---- the cells over the walls -----------------------------------------------------------------------

## Points up a wall arch: from (x0, y0) up to the spring of a round arch about (c, cy), over it and down to (x1, y1), at depth WALL.
static func _arch(c: float, r: float, cy: float, y0: float, y1: float, n: int) -> Array:
	var o := []
	for side in 2:
		var base := y0 if side == 0 else y1
		var st := cy - base
		var ln := st + PI * 0.5 * r
		var part := []
		for i in n + 1:
			var s := ln * i / n
			if s < st:
				part.append(Vector2(c - r, base + s))
			else:
				var a := PI - (s - st) / r
				part.append(Vector2(c + cos(a) * r, cy + sin(a) * r))
		if side == 0:
			o = part
		else:
			part.reverse()
			for i in range(1, part.size()):
				o.append(Vector2(2.0 * c - part[i].x, part[i].y))
	return o


static func _web(m: M, base: Array, ribs: Array, nt: int, puff: float) -> void:
	var rows := []
	var tx := []
	var t2 := []
	var n := base.size()
	var run := [0.0]
	for i in range(1, n):
		run.append(run[i - 1] + (base[i] as Vector3).distance_to(base[i - 1]))
	for j in nt + 1:
		var t := float(j) / nt
		var row := []
		var a := []
		var b := []
		for i in n:
			var p0: Vector3 = base[i]
			var p1: Vector3 = ribs[i]
			var l := p0.distance_to(p1)
			var p := p0.lerp(p1, t)
			var mid := 1.0 - absf(2.0 * i / (n - 1.0) - 1.0)
			p += Vector3(0, 1, 0) * puff * sin(PI * t) * sqrt(mid)
			row.append(p)
			a.append(Vector2(float(run[i]) + 20.0, t * l))
			b.append(Vector2(minf(t * l + 0.12, (1.0 - t) * l), run[i]))
		rows.append(row)
		tx.append(a)
		t2.append(b)
	m.sheet(rows, tx, t2, Vector3(0, 4, 0))


static func _join(a: Array, b: Array) -> Array:   # up one rib, down the other
	var o := a.duplicate()
	var c := b.duplicate()
	c.reverse()
	o.append_array(c.slice(1))
	return o


static func _even(pts: Array, n: int) -> Array:   # n + 1 points evenly along a line of points
	var run := [0.0]
	for i in range(1, pts.size()):
		run.append(run[i - 1] + (pts[i] as Vector3).distance_to(pts[i - 1]))
	var o := []
	var k := 1
	for i in n + 1:
		var s: float = run[-1] * i / n
		while k < pts.size() - 1 and run[k] < s:
			k += 1
		o.append((pts[k - 1] as Vector3).lerp(pts[k], clampf((s - run[k - 1]) / maxf(run[k] - run[k - 1], 1e-5), 0.0, 1.0)))
	return o


static func _great(from: Vector2, to: Vector2, n: int) -> Array:   # up a great rib from its shaft
	return _even(plan(from, to, 24), n)


static func _corner_line(at_z: float) -> Array:   # from the slender shaft at (10.2, at_z) up to the crossing (A, A)
	var a := Vector3(10.22, SPRING2, at_z)
	var b := on(A, A)
	var o := []
	for i in 21:
		var s := i / 20.0
		var p := a.lerp(b, s)
		p.y = lerpf(a.y, b.y, lerpf(s, sqrt(1.0 - pow(1.0 - s, 2.0)), 0.72))
		o.append(p)
	return o


## East and west: two windows and the slender rib between them. [ribs, webs]
static func arm_windows() -> Array:
	var r := M.new()
	var w := M.new()
	w.paint = Color(0, 0, 0, 1)
	var x2 := A * sqrt(2.0)
	var mid := plan(Vector2(10.22, 0), Vector2(x2, 0), 18)
	mid.push_front(Vector3(10.27, SPRING2 - 0.3, 0))
	rib(r, mid, Vector3.BACK, false)
	var n := 18
	for s: float in [-1.0, 1.0]:
		var base := []
		for p: Vector2 in _arch(2.0, 1.64, 12.8, SPRING2, SPRING, n):
			base.append(Vector3(WALL, p.y, p.x * s))
		var up := _even(plan(Vector2(10.22, 0), Vector2(x2, 0), 20), n)
		var gr := _great(Vector2(S0, A * s), Vector2(x2, 0), n)
		_web(w, base, _join(up, gr), 12, 0.22)
	return [r.mesh(), w.mesh()]


## North and south: one great round arch, 7 m across, over the throne and over the hearth.
static func arm_great() -> Array:
	var r := M.new()
	var w := M.new()
	w.paint = Color(0, 0, 0, 1)
	var x2 := A * sqrt(2.0)
	var n := 22
	var base := []
	for p: Vector2 in _arch(0.0, 3.52, 10.9, SPRING, SPRING, n):
		base.append(Vector3(WALL, p.y, p.x))
	_web(w, base, _join(_great(Vector2(S0, -A), Vector2(x2, 0), n), _great(Vector2(S0, A), Vector2(x2, 0), n)), 14, 0.3)
	# the great arch itself, in three steps back to the wall
	r.at = Transform3D(Basis(Vector3.UP, -PI * 0.5), Vector3(11.2, 0, 0))
	r.mode = 1.0
	var l := M.Line2.new(3.02, 0.0).to(3.02, 0.20).roll(3.09, 0.22, 0.07, 180, 20, 6, M.OCHRE).to(3.18, 0.20, M.RED).to(3.18, 0.44).roll(3.27, 0.47, 0.09, 180, 20, 7).to(3.40, 0.44, M.RED).to(3.40, 0.72) \
		.to(3.46, 0.80).to(3.62, 0.80).to(3.66, 0.86).to(3.78, 0.86).to(3.82, 0.70)
	r.opening(l, 0.0, 7.0, 10.9, 40)
	r.mode = 0.0
	r.paint = M.IVORY
	var z := []
	var ups := []
	for k in 57:
		var a := PI * k / 56.0
		z.append(Vector3(cos(a), sin(a), 0) * (3.47 if k % 2 else 3.64) + Vector3(0, 10.9, 0.81))
		ups.append(Vector3.BACK)
	r.cord(z, ups, 0.034, 3)
	return [r.mesh(), w.mesh()]


## A corner: two windows' cells, two ribs, the cell between and the hollow squinch that carries it over the corner.
static func corner() -> Array:
	var r := M.new()
	var w := M.new()
	w.paint = Color(0, 0, 0, 1)
	var n := 18
	var up := _corner_line(8.0)
	var flip := func(p: Vector3) -> Vector3: return Vector3(p.z, p.y, p.x)
	for k in 2:
		var line: Array = up if k == 0 else up.map(flip)
		var full := line.duplicate()
		full.push_front((line[0] as Vector3) + Vector3(0.05 if k == 0 else 0.0, -0.3, 0.05 if k == 1 else 0.0))
		var d: Vector3 = (line[-1] as Vector3) - line[0]
		rib(r, full, Vector3(-d.z, 0, d.x).normalized(), false)
		var base := []
		for p: Vector2 in _arch(6.0, 1.64, 12.8, SPRING, SPRING2, n):
			var q := Vector3(WALL, p.y, p.x)
			base.append(q if k == 0 else flip.call(q))
		var gr := _great(Vector2(S0, A), Vector2(A, A), n)
		if k == 1:
			gr = gr.map(flip)
		_web(w, base, _join(gr, _even(line, n)), 12, 0.22)
	# the squinch: a round arch across the corner, a shell behind it
	var a := Vector3(10.30, SPRING2, 8.0)
	var b := Vector3(8.0, SPRING2, 10.30)
	var c := (a + b) * 0.5
	var u := (a - c)
	var rad := u.length() - 0.12
	u = u.normalized()
	var arch := []
	for i in n * 2 + 1:
		var g := PI * i / (n * 2.0)
		arch.append(c + u * cos(g) * rad + Vector3(0, sin(g) * rad, 0))
	_web(w, arch, _join(_even(up, n), _even(up.map(flip), n)), 12, 0.2)
	var tip := Vector3(11.0, SPRING2 - 0.1, 11.0)
	var rows := []
	var tx := []
	var t2 := []
	for j in 9:
		var t := j / 8.0
		var row := []
		var x := []
		var y := []
		for i in arch.size():
			var p := (arch[i] as Vector3).lerp(tip, t)
			p += (Vector3(1, 0.5, 1)).normalized() * 0.22 * sin(PI * t)
			row.append(p)
			x.append(Vector2(i * 0.14 * (1.0 - t * 0.7), t * 2.0))
			y.append(Vector2(minf(t * 2.0 + 0.1, 1.0), i * 0.14))
		rows.append(row)
		tx.append(x)
		t2.append(y)
	w.sheet(rows, tx, t2, Vector3(0, 8, 0))
	var side := Vector3(1, 0, 1).normalized()
	r.mode = 1.0
	r.at = Transform3D(Basis(u, Vector3.UP, u.cross(Vector3.UP)), c)
	if r.at.basis.z.dot(side) > 0.0:
		r.at = Transform3D(Basis(-u, Vector3.UP, (-u).cross(Vector3.UP)), c)
	r.opening(M.Line2.new(rad - 0.30, -0.35).to(rad - 0.30, -0.05).roll(rad - 0.20, 0.0, 0.09, 180, 10, 7).to(rad - 0.08, -0.02, M.RED).to(rad - 0.08, 0.10).to(rad + 0.08, 0.13).to(rad + 0.12, -0.05), 0.0, 0.0, 0.0, 26)
	return [r.mesh(), w.mesh()]
