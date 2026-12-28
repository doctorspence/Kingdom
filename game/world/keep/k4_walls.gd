extends RefCounted
## The Throne Hall's walls: a second skin 0.75 m thick before the old wall. Below a bench and a crossed arcade before painted niches, a gallery
## of small arches with candles burning in it, above the deep stepped window openings; between them clustered shafts.
## Pieces stand on y = 0 with the old wall at z = 0 and the room at +z, their middle at x = 0.

const M := preload("res://game/world/keep/k4_make.gd")
const F := 0.75        # the skin's face
const RISE := 3.52     # the arcade's top
const SILL := 5.72     # the gallery's top
const HEAD := 12.8     # where the window arches spring


static func attic(m: M, x: float, z: float, r: float, y: float, s := 1.0) -> void:   # a shaft's base
	m.mode = 0.0
	m.turn(M.Line2.new(r * 1.0 + 0.10 * s, y).to(r + 0.115 * s, y + 0.03 * s).to(r + 0.10 * s, y + 0.075 * s).to(r + 0.045 * s, y + 0.09 * s).to(r + 0.035 * s, y + 0.13 * s).to(r + 0.065 * s, y + 0.15 * s)
		.to(r + 0.07 * s, y + 0.18 * s).to(r + 0.045 * s, y + 0.205 * s).to(r, y + 0.22 * s), Vector3(x, 0, z), 20 if r > 0.1 else 12)


static func shaft(m: M, x: float, z: float, r: float, y0: float, y1: float, segs := 18) -> void:
	m.mode = 1.0
	m.turn(M.Line2.new(r, y0).to(r, y1), Vector3(x, 0, z), segs)


static func annulet(m: M, x: float, z: float, r: float, y: float) -> void:   # the ring that ties a shaft into the wall
	m.mode = 0.0
	m.paint = M.GOLD
	m.turn(M.Line2.new(r, y - 0.09).to(r + 0.035, y - 0.075).to(r + 0.03, y - 0.05).to(r + 0.075, y - 0.03).to(r + 0.085, y).to(r + 0.075, y + 0.03).to(r + 0.03, y + 0.05).to(r + 0.035, y + 0.075).to(r, y + 0.09), Vector3(x, 0, z), 18)
	m.paint = M.BARE


## A small capital: neck, a cushion cut to a square, a slab.
static func cap(m: M, x: float, z: float, r: float, y: float, s: float, col := M.RED) -> void:
	m.mode = 0.0
	m.paint = M.GOLD
	m.turn(M.Line2.new(r, y - 0.02 * s).to(r + 0.03 * s, y).to(r, y + 0.025 * s), Vector3(x, 0, z), 12)
	m.paint = col
	var rows := []
	var tx := []
	var t2 := []
	for j in 6:
		var t := j / 5.0
		var row := []
		var a := []
		var b := []
		for i in 25:
			var g := TAU * i / 24.0
			var d := Vector2(sin(g), cos(g))
			var sq := (r + 0.10 * s) / maxf(absf(d.x), absf(d.y))
			var o := lerpf(r, minf(sq, (r + 0.10 * s) * 1.32), sqrt(1.0 - (1.0 - t) * (1.0 - t)))
			row.append(Vector3(x + d.x * o, y + 0.025 * s + 0.17 * s * t, z + d.y * o))
			a.append(Vector2(g * r, t * 0.17))
			b.append(Vector2(0.62 + 0.38 * absf(cos(g * 2.0)), 0.0))
		rows.append(row)
		tx.append(a)
		t2.append(b)
	var at0 := m.v.size()
	m.sheet(rows, tx, t2, Vector3(x, y, z))
	for k in range(at0, m.v.size()):   # (seen from outside)
		m.nn[k] = -m.nn[k]
	for k in range(m.ix.size() - 24 * 5 * 6, m.ix.size(), 3):
		var q := m.ix[k + 1]
		m.ix[k + 1] = m.ix[k + 2]
		m.ix[k + 2] = q
	m.paint = M.BARE
	var w := (r + 0.10 * s) * 2.0
	m.block(Vector3(x, y + 0.225 * s, z), Vector3(w + 0.03 * s, 0.06 * s, w + 0.03 * s), 0.008)
	m.block(Vector3(x, y + 0.28 * s, z), Vector3(w + 0.09 * s, 0.06 * s, w + 0.09 * s), 0.02)


## The two lower storeys from x0 to x1 with `n` columns' spaces. dz moves the skin back into the wall; bench: with a seat.
static func low(x0: float, x1: float, n: int, dz := 0.0, bench := true) -> ArrayMesh:
	var m := M.new()
	var p := (x1 - x0) / n
	var f := F + dz
	var back := 0.36 + minf(dz, 0.0) * 0.95
	# the bench
	m.mode = 2.0
	var b := f + (0.30 if bench else 0.02)
	m.string(M.Line2.new(0.0, b).to(0.10, b).to(0.13, b - 0.05).to(0.36, b - 0.05).to(0.40, b).roll(0.46, b - 0.01, 0.05, 190, 20, 6).to(0.52, b - 0.06).to(0.54, back), x0, x1)
	# the niches' back and the top of the hollow
	m.mode = 3.0
	m.face(Vector3.BACK, Vector3(x0, 0.5, back), Vector3(x1, 0.5, back), Vector3(x1, RISE + 0.05, back), Vector3(x0, RISE + 0.05, back), 0.62)
	m.mode = 0.0
	m.face(Vector3.DOWN, Vector3(x0, RISE, back), Vector3(x1, RISE, back), Vector3(x1, RISE, f), Vector3(x0, RISE, f), 0.4)
	# crossed arches, every one leaping over its neighbour, on slender columns
	var spring := RISE - 0.16 - p
	for k in range(-1, n):
		var c := x0 + p * (k + 1)
		var a0 := PI * 0.5 if k == -1 else PI
		var a1 := PI * 0.5 if k == n - 1 else 0.0
		var z := f - 0.02 - 0.035 * (k & 1)
		m.mode = 1.0
		m.opening(M.Line2.new(p - 0.10, z - 0.26).to(p - 0.10, z - 0.10).roll(p - 0.045, z - 0.08, 0.05, 180, 20, 5, M.OCHRE).to(p + 0.01, z - 0.08, M.RED).to(p + 0.01, z - 0.02).to(p + 0.03, z).to(p + 0.085, z).to(p + 0.10, z - 0.02).to(p + 0.10, z - 0.26), c, spring, spring, 16 if k >= 0 and k < n - 1 else 9, a0, a1)
	for k in range(1, n):
		var x := x0 + p * k
		var z := f - 0.17
		m.block(Vector3(x, 0.56, z), Vector3(0.27, 0.09, 0.27), 0.015)
		attic(m, x, z, 0.068, 0.60, 0.7)
		shaft(m, x, z, 0.068, 0.75, spring - 0.31, 12)
	# a carved string between the storeys
	m.mode = 0.0
	m.string(M.Line2.new(RISE - 0.02, f - 0.10).to(RISE - 0.02, f + 0.03).to(RISE + 0.015, f + 0.10, M.RED).to(RISE + 0.045, f + 0.10).to(RISE + 0.05, f + 0.04).to(RISE + 0.25, f + 0.04, M.RED).to(RISE + 0.25, f + 0.12).roll(RISE + 0.285, f + 0.11, 0.035, 180, 0, 5, M.GOLD).to(RISE + 0.36, back), x0, x1)
	# the gallery
	var g0 := RISE + 0.36
	var ng := roundi((x1 - x0) / 0.60)
	var gp := (x1 - x0) / ng
	var gr := gp * 0.36
	var gs := SILL - 0.42 - gr
	var gb := minf(0.34, back)
	for k in ng:
		var c := x0 + gp * (k + 0.5)
		m.mode = 4.0
		m.paint = Color(0.52, 0.24, 0.18, 0.5)
		m.face(Vector3.BACK, Vector3(c - gp * 0.5, g0 - 0.05, gb), Vector3(c + gp * 0.5, g0 - 0.05, gb), Vector3(c + gp * 0.5, SILL, gb), Vector3(c - gp * 0.5, SILL, gb), 0.8, Vector3.RIGHT, Vector3(c, g0 + 0.42, gb))
		# the plate over the arch
		m.mode = 0.0
		m.paint = M.BARE
		var na := 10
		for i in na:
			var a := PI * i / na
			var e := PI * (i + 1) / na
			var q0 := Vector3(c + cos(a) * (gr + 0.03), gs + sin(a) * (gr + 0.03), f - 0.03)
			var q1 := Vector3(c + cos(e) * (gr + 0.03), gs + sin(e) * (gr + 0.03), f - 0.03)
			var x2 := c + (gp * 0.5 if i == 0 else cos(a) * (gr + 0.03))
			var x3 := c + (-gp * 0.5 if i == na - 1 else cos(e) * (gr + 0.03))
			m.face(Vector3.BACK, q0, q1, Vector3(x3, SILL + 0.02, f - 0.03), Vector3(x2, SILL + 0.02, f - 0.03))
			if i == 0:
				m.face(Vector3.BACK, q0, q0, Vector3(x2, SILL + 0.02, f - 0.03), Vector3(x2, gs, f - 0.03))
			if i == na - 1:
				m.face(Vector3.BACK, q1, q1, Vector3(x3, gs, f - 0.03), Vector3(x3, SILL + 0.02, f - 0.03))
		m.mode = 1.0
		m.opening(M.Line2.new(gr, f - 0.30).to(gr, f - 0.08).roll(gr + 0.045, f - 0.05, 0.045, 180, 0, 5, M.RED if k % 2 else M.OCHRE).to(gr + 0.10, f - 0.03), c, gs, gs, 14)
	for k in ng + 1:
		var x := x0 + gp * k
		if k > 0 and k < ng:
			m.mode = 0.0
			m.block(Vector3(x, g0 + 0.03, f - 0.15), Vector3(0.20, 0.07, 0.24), 0.012)
			attic(m, x, f - 0.13, 0.05, g0 + 0.06, 0.6)
			shaft(m, x, f - 0.13, 0.05, g0 + 0.19, gs - 0.25, 10)
	m.mode = 0.0
	return m.mesh()


## Where the sculpted things of a stretch of `low` go: [arcade capitals, gallery capitals, vine scroll, candles].
static func places(x0: float, x1: float, n: int, dz := 0.0) -> Array:
	var f := F + dz
	var p := (x1 - x0) / n
	var o := [[], [], [], []]
	for k in range(1, n):
		o[0].append(Transform3D(Basis.IDENTITY, Vector3(x0 + p * k, RISE - 0.47 - p, f - 0.17)))
	for k in n:
		o[2].append(Transform3D(Basis.from_scale(Vector3(p / 0.775, 1, 1)), Vector3(x0 + p * (k + 0.5), RISE + 0.15, f + 0.04)))
	var ng := roundi((x1 - x0) / 0.60)
	var gp := (x1 - x0) / ng
	for k in ng:
		if k > 0:
			o[1].append(Transform3D(Basis.from_scale(Vector3.ONE * 0.86), Vector3(x0 + gp * k, SILL - 0.67 - gp * 0.36, f - 0.13)))
		o[3].append(Transform3D(Basis(Vector3.UP, k * 1.7 + x0), Vector3(x0 + gp * (k + 0.5) + 0.03 * sin(k * 5.0), RISE + 0.46, f - 0.30)))
	return o


## The paintings in the arcade's niches from x0 to x1: `which` says which of the eight panels, one for each space.
static func panels(x0: float, x1: float, which: Array, dz := 0.0) -> ArrayMesh:
	var m := M.new()
	var p := (x1 - x0) / which.size()
	var z := 0.36 + minf(dz, 0.0) * 0.95 + 0.012
	for k in which.size():
		var c: int = which[k]
		var a := x0 + p * k
		var ids := []
		for q: Vector2 in [Vector2(0, 1), Vector2(1, 1), Vector2(1, 0), Vector2(0, 0)]:
			ids.append(m._add(Vector3(a + p * q.x, lerpf(RISE + 0.04, 0.53, q.y), z), Vector3.BACK, Vector2((c % 4 + lerpf(0.004, 0.996, q.x)) / 4.0, (c / 4 + lerpf(0.004, 0.996, q.y)) / 2.0), 1.0))
		m.quad(ids[0], ids[1], ids[2], ids[3])
	return m.mesh()


## A painted giant for a blind window: 0 or 1.
static func giant(which: int) -> ArrayMesh:
	var m := M.new()
	var ids := []
	for q: Vector2 in [Vector2(0, 1), Vector2(1, 1), Vector2(1, 0), Vector2(0, 0)]:
		ids.append(m._add(Vector3((q.x - 0.5) * 1.9, lerpf(13.78, 6.18, q.y), 0.035), Vector3.BACK, Vector2((which + lerpf(0.004, 0.996, q.x)) / 2.0, q.y), 1.0))
	m.quad(ids[0], ids[1], ids[2], ids[3])
	return m.mesh()


## The ledge under the windows, from x0 to x1, its foot at depth f0.
static func ledge(m: M, x0: float, x1: float, f0: float, window: bool) -> void:
	m.mode = 0.0
	m.string(M.Line2.new(SILL, f0).to(SILL + 0.02, f0 + 0.02).to(SILL + 0.10, F + 0.14, M.RED).to(SILL + 0.10, F + 0.18).to(SILL + 0.29, F + 0.18).roll(SILL + 0.34, F + 0.17, 0.05, 180, 0, 6, M.GOLD).to(SILL + 0.42, F + 0.05).to(SILL + 0.58, 0.02 if window else F), x0, x1)
	var n := roundi((x1 - x0) / 0.20)
	var pts := []
	var ups := []
	for k in n * 2 + 1:
		pts.append(Vector3(lerpf(x0, x1, k / (n * 2.0)), SILL + (0.13 if k % 2 else 0.26), F + 0.185))
		ups.append(Vector3.BACK)
	m.paint = M.IVORY
	m.cord(pts, ups, 0.022, 3)
	m.paint = M.BARE


## The window opening: four steps back to the glass, rolls and hollows between them, zigzag on the outer one, small shafts on the third.
static func window(f0 := F) -> ArrayMesh:
	var m := M.new()
	ledge(m, -2.0, 2.0, f0, true)
	m.mode = 1.0
	var l := M.Line2.new(0.90, 0.0).to(0.90, 0.05).to(0.985, 0.19, M.IVORY).roll(1.035, 0.205, 0.045, 200, 20, 5, M.OCHRE).to(1.09, 0.20, M.RED).to(1.09, 0.33).to(1.13, 0.37, M.IVORY)
	l.to(1.16, 0.37).to(1.20, 0.33, M.RED).to(1.33, 0.37, M.RED).to(1.33, 0.57).to(1.36, 0.60)
	l.to(1.52, 0.60).to(1.52, 0.70).roll(1.585, 0.73, 0.06, 200, 20, 6).to(1.66, 0.76, M.RED).to(1.66, 0.88).to(1.71, 0.92).to(1.80, 0.92).to(1.84, 0.80)
	m.opening(l, 0.0, SILL + 0.35, HEAD, 22)
	# the small shafts in the third step, and the roll that goes on over them
	m.opening(M.Line2.new(1.17, 0.36).roll(1.25, 0.42, 0.075, 210, -30, 9), 0.0, HEAD, HEAD, 22)
	for s: float in [-1.0, 1.0]:
		m.mode = 0.0
		m.block(Vector3(s * 1.25, SILL + 0.44, 0.42), Vector3(0.25, 0.14, 0.25), 0.015)
		attic(m, s * 1.25, 0.42, 0.075, SILL + 0.50, 0.75)
		shaft(m, s * 1.25, 0.42, 0.075, SILL + 0.66, HEAD - 0.32, 12)
		annulet(m, s * 1.25, 0.42, 0.075, 9.6)
		cap(m, s * 1.25, 0.42, 0.075, HEAD - 0.31, 1.0, M.BLUE)
	# zigzag on the outer step, jambs and arch
	m.mode = 0.0
	m.paint = M.IVORY
	var pts := []
	var ups := []
	var y := SILL + 0.7
	var k := 0
	while y < HEAD - 0.05:
		pts.append(Vector3(-(1.375 if k % 2 else 1.505), y, 0.605))
		y += 0.142
		k += 1
	for i in 31:
		var a := PI - PI * i / 30.0
		var r := 1.375 if (k + i) % 2 else 1.505
		pts.append(Vector3(cos(a) * r, HEAD + sin(a) * r, 0.605))
	k += 31
	y = HEAD - 0.142
	while y > SILL + 0.7:
		pts.append(Vector3(1.375 if k % 2 else 1.505, y, 0.605))
		y -= 0.142
		k += 1
	for i in pts.size():
		ups.append(Vector3.BACK)
	m.cord(pts, ups, 0.028, 3)
	m.paint = M.BARE
	return m.mesh()


## A great bundle of shafts from y0 to the capital at y1.
static func cluster(y0: float, y1: float, big: bool) -> ArrayMesh:
	var m := M.new()
	var sh := [[0.0, 0.985, 0.20], [-0.33, 0.87, 0.125], [0.33, 0.87, 0.125]] if big else [[0.0, 0.98, 0.15], [-0.24, 0.87, 0.085], [0.24, 0.87, 0.085]]
	var w := 0.49 if big else 0.35
	var foot := y0
	if y0 < 0.1:
		m.mode = 0.0
		m.string(M.Line2.new(0.0, 1.18).to(0.40, 1.18).to(0.46, 1.13).to(0.50, 1.13).to(0.52, 0.5), -w - 0.06, w + 0.06)
		for s: float in [-1.0, 1.0]:
			m.face(Vector3(s, 0, 0), Vector3(s * (w + 0.06), 0, 0.4), Vector3(s * (w + 0.06), 0, 1.18), Vector3(s * (w + 0.06), 0.46, 1.14), Vector3(s * (w + 0.06), 0.46, 0.4))
		foot = 0.5
		for q: Array in sh:
			attic(m, q[0], q[1], q[2], foot, 1.25)
	m.mode = 1.0
	# the pier behind the shafts, with hollows between
	m.sweep(M.Line2.new(-w, 0.30).to(-w, 0.80).to(-w + 0.03, 0.83).to(-0.14, 0.90 if big else 0.86, M.RED).to(0.14, 0.90 if big else 0.86).to(w - 0.03, 0.83, M.RED).to(w, 0.80).to(w, 0.30), [Vector3(0, foot, 0), Vector3(0, y1 + 0.05, 0)], [Vector3.RIGHT, Vector3.RIGHT], [Vector3.BACK, Vector3.BACK])
	for q: Array in sh:
		shaft(m, q[0], q[1], q[2], foot + (0.24 if y0 < 0.1 else 0.0), y1 + 0.03, 20 if q[2] > 0.16 else 14)
		for y: float in [RISE + 0.12, SILL + 0.18]:
			if y > foot + 0.3:
				annulet(m, q[0], q[1], q[2], y)
	return m.mesh()


## A plain piece of the skin with drawn masonry.
static func plain(x0: float, x1: float, y0: float, y1: float, z: float, painted := true) -> ArrayMesh:
	var m := M.new()
	m.mode = 3.0 if painted else 2.0
	m.face(Vector3.BACK, Vector3(x0, y0, z), Vector3(x1, y0, z), Vector3(x1, y1, z), Vector3(x0, y1, z), 0.9)
	for s: Array in [[x0, -1.0], [x1, 1.0]]:
		m.face(Vector3(s[1], 0, 0), Vector3(s[0], y0, 0), Vector3(s[0], y0, z), Vector3(s[0], y1, z), Vector3(s[0], y1, 0), 0.8)
	return m.mesh()
