extends RefCounted
## The Throne Hall's floor: the vault's great star laid out in stone under it. Bands of mosaic run where the ribs run above, discs lie under the
## bosses, and in the octagon under the crown the great wheel: a porphyry disc and eight more in an endless knot.
## Drawn 2 cm over the flags, no collision of its own. Pictures: tools/keep/pieces/k4_floor.py.

const M := preload("res://game/world/keep/k4_make.gd")
const V := preload("res://game/world/keep/k4_vault.gd")
const K4 := "res://assets/castle/keep/k4/"
const ROWS := 8.0
const IVORY := Color(0.80, 0.765, 0.67, 0.0)
const PORPHYRY := Color(0.46, 0.13, 0.14, 0.0)
const SLATE := Color(0.27, 0.30, 0.35, 0.0)
const COAL := Color(0.15, 0.155, 0.175, 0.0)
const OCHRE := Color(0.70, 0.56, 0.31, 0.0)

var m := M.new()
var o: Vector3
var holes: Array[PackedVector2Array] = []


static func mat() -> ShaderMaterial:
	var s := ShaderMaterial.new()
	s.shader = load(K4 + "k4_floor.gdshader")
	s.resource_name = "k4_floor"
	for k: String in ["strips", "dark", "pale"]:
		s.set_shader_parameter(k, load(K4 + "floor_" + k + "_c.png"))
		s.set_shader_parameter(k + "_n", load(K4 + "floor_" + k + "_n.png"))
	s.set_shader_parameter(&"hour", 0.0)   # (the reflection probe shows the windows)
	s.set_shader_parameter(&"mirror", 0.25)
	s.set_shader_parameter(&"marble", load(K4 + "floor_marble.png"))
	s.set_shader_parameter(&"macro", load("res://assets/castle/stone/castle_macro.png"))
	return s


func lay(room: RefCounted) -> void:
	o = Vector3(0, room.fy + 0.02, -84.5)
	var hole := Rect2(-9.8, -92.5 + 84.5, 2.4, 4.8)   # the stair well
	holes = [PackedVector2Array([hole.position, Vector2(hole.end.x, hole.position.y), hole.end, Vector2(hole.position.x, hole.end.y)])]
	var a := V.A
	var s0 := V.S0
	var x2 := a * sqrt(2.0)
	var v2 := a * tan(PI / 8.0)
	field([Vector2(-11.3, -11.3), Vector2(11.3, -11.3), Vector2(11.3, 11.3), Vector2(-11.3, 11.3)], 1.0, 0.0, 2.0)
	for k in 8:
		var t := Transform2D(PI * 0.25 * k, Vector2.ZERO)
		field([t * Vector2(s0, -a), t * Vector2(x2, 0), t * Vector2(a, -v2), t * Vector2(a, -a)], 0.66, 0.003, 2.0, PI * 0.25 * k)
		slab([t * Vector2(x2, 0), t * Vector2(a, v2), t * Vector2(a, -v2)], PORPHYRY, 1, 0.003)
	slab(range(8).map(func(k: int) -> Vector2: return Vector2(a / cos(PI / 8.0), 0).rotated(PI * 0.25 * k + PI / 8.0)), COAL, 2, 0.004)
	for k in 8:   # under the ribs
		var t := Transform2D(PI * 0.25 * k, Vector2.ZERO)
		band(t * Vector2(a, -s0 - 0.2), t * Vector2(a, s0 + 0.2), 0.60, 1 if k % 2 else 0, 0.006 + 0.001 * k)
	for c: Array in [[9.62, 3]]:   # round the room
		for k in 4:
			var t := Transform2D(PI * 0.5 * k, Vector2.ZERO)
			band(t * Vector2(c[0], -c[0] - 0.36), t * Vector2(c[0], c[0] + 0.36), 0.72, c[1], 0.015 + 0.0005 * k)
	for k in 8:   # under the bosses
		var t := Transform2D(PI * 0.25 * k, Vector2.ZERO)
		disc(t * Vector2(x2, 0), 0.44, [IVORY, PORPHYRY, OCHRE][0], SLATE if k % 2 else PORPHYRY, 0.018)
		disc(t.rotated(PI / 8.0) * Vector2(a / cos(PI / 8.0), 0), 0.40, IVORY, PORPHYRY if k % 2 else SLATE, 0.018)
	# the great wheel
	var h := 0.020
	ring(3.40, 3.96, 2, h)
	ring_slab(3.33, 3.43, IVORY, 0, h + 0.001)
	ring_slab(3.93, 4.02, IVORY, 0, h + 0.001)
	ring_slab(1.62, 3.34, SLATE, 2, h - 0.001)
	for k in 8:
		var p := Vector2(2.48, 0).rotated(PI * 0.25 * k)
		disc(p, 0.60, IVORY, [PORPHYRY, OCHRE][k % 2], h + 0.001)
	for s: float in [1.0, -1.0]:
		knot(2.48, 0.72 * s, 0.33, 4 if s > 0.0 else 5, h + 0.005, s)
	disc(Vector2.ZERO, 1.70, IVORY, SLATE, h + 0.002)
	ring(1.06, 1.60, 6, h + 0.003)
	disc(Vector2.ZERO, 1.10, IVORY, PORPHYRY, h + 0.004)
	disc(Vector2.ZERO, 0.42, OCHRE, PORPHYRY, h + 0.0052)
	var mi: MeshInstance3D = room.put(m.mesh(), Transform3D.IDENTITY, mat(), 0.0, false)
	mi.name = "K4Floor"


func _pt(p: Vector2, y: float, uv: Vector2, sort_: float) -> int:
	var i := m._add(o + Vector3(p.x, y, p.y), Vector3.UP, uv, 1.0)
	m.u2[i] = Vector2(sort_, 0)
	return i


func poly(pts: PackedVector2Array, y: float, uv: Callable, sort_ := 0.0) -> void:
	for piece: PackedVector2Array in Geometry2D.clip_polygons(pts, holes[0]):
		var t := Geometry2D.triangulate_polygon(piece)
		var ids := []
		for p in piece:
			ids.append(_pt(p, y, uv.call(p), sort_))
		for k in range(0, t.size(), 3):
			m.tri(ids[t[k]], ids[t[k + 1]], ids[t[k + 2]])


func field(pts: Array, kind: float, y: float, metres: float, turn := 0.0) -> void:
	m.paint = Color(1, 1, 1, kind)
	poly(PackedVector2Array(pts), y, func(p: Vector2) -> Vector2: return p.rotated(-turn) / metres)


func slab(pts: Array, col: Color, sort_: int, y: float) -> void:
	m.paint = col
	poly(PackedVector2Array(pts), y, func(p: Vector2) -> Vector2: return p, sort_)


## A straight band of the strip picture's row `row`, w wide with its ivory edges.
func band(a: Vector2, b: Vector2, w: float, row: int, y: float) -> void:
	m.paint = Color(1, 1, 1, 0.33)
	var d := (b - a).normalized()
	var s := Vector2(-d.y, d.x)
	var long := w * ROWS
	poly(PackedVector2Array([a - s * w * 0.5, b - s * w * 0.5, b + s * w * 0.5, a + s * w * 0.5]), y,
		func(p: Vector2) -> Vector2: return Vector2((p - a).dot(d) / long, (row + clampf((p - a).dot(s) / w + 0.5, 0.004, 0.996)) / ROWS))


func disc(c: Vector2, r: float, edge: Color, col: Color, y: float) -> void:
	for q: Array in [[r, edge, 0], [r * 0.86, col, 1 if col == PORPHYRY else (2 if col == SLATE else 0)]]:
		m.paint = q[1]
		var turn := c.angle() * 3.0 + r
		poly(PackedVector2Array(range(48).map(func(k: int) -> Vector2: return c + Vector2(q[0], 0).rotated(TAU * k / 48.0))), y + (0.0 if q[0] == r else 0.0008),
			func(p: Vector2) -> Vector2: return (p - c).rotated(turn) + c * 0.7, q[2])


func _strip(inner: Callable, outer: Callable, uv0: Callable, n: int, y: Callable, sort_ := 0.0) -> void:
	var last := []
	for k in n + 1:
		var g := TAU * k / n
		var ids := [_pt(inner.call(g), y.call(g), uv0.call(g, 0.0), sort_), _pt(outer.call(g), y.call(g), uv0.call(g, 1.0), sort_)]
		if k > 0:
			m.quad(last[0], last[1], ids[1], ids[0])
		last = ids


func ring(r0: float, r1: float, row: int, y: float) -> void:
	m.paint = Color(1, 1, 1, 0.33)
	var turns := maxf(1.0, roundf(TAU * (r0 + r1) * 0.5 / ((r1 - r0) * ROWS) * 4.0) / 4.0)
	_strip(func(g: float) -> Vector2: return Vector2(r0, 0).rotated(g), func(g: float) -> Vector2: return Vector2(r1, 0).rotated(g),
		func(g: float, v: float) -> Vector2: return Vector2(g / TAU * turns, (row + lerpf(0.004, 0.996, v)) / ROWS), 96, func(_g: float) -> float: return y)


func ring_slab(r0: float, r1: float, col: Color, sort_: int, y: float) -> void:
	m.paint = col
	_strip(func(g: float) -> Vector2: return Vector2(r0, 0).rotated(g), func(g: float) -> Vector2: return Vector2(r1, 0).rotated(g),
		func(g: float, v: float) -> Vector2: return Vector2(lerpf(r0, r1, v), 0).rotated(g), 72, func(_g: float) -> float: return y, sort_)


## One strand of the endless knot: it swings out round one disc and in round the next, over and under its fellow.
func knot(r: float, swing: float, w: float, row: int, y: float, s: float) -> void:
	m.paint = Color(1, 1, 1, 0.33)
	var at := func(g: float) -> Vector2:
		var c := cos(4.0 * g)
		return Vector2(r + swing * signf(c) * pow(absf(c), 0.8), 0).rotated(g)
	var nrm := func(g: float) -> Vector2:
		var d: Vector2 = (at.call(g + 0.01) - at.call(g - 0.01)).normalized()
		return Vector2(d.y, -d.x)
	var run := {0: 0.0}
	var n := 256
	for k in range(1, n + 1):
		run[k] = run[k - 1] + (at.call(TAU * k / n) as Vector2).distance_to(at.call(TAU * (k - 1) / n))
	var turns := roundf(float(run[n]) / (w * ROWS) * 2.0) / 2.0
	_strip(func(g: float) -> Vector2: return at.call(g) - nrm.call(g) * w * 0.5, func(g: float) -> Vector2: return at.call(g) + nrm.call(g) * w * 0.5,
		func(g: float, v: float) -> Vector2: return Vector2(float(run[clampi(roundi(g / TAU * n), 0, n)]) / float(run[n]) * turns, (row + lerpf(0.004, 0.996, v)) / ROWS), n,
		func(g: float) -> float: return y + 0.0025 * s * sin(4.0 * g))
