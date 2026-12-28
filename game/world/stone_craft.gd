extends RefCounted
## The mason's kit: carved stone, castle pieces and church pieces, to stand beside the oak and iron of oak_craft.gd as if
## the same workshop made them all (owner, 2026-12-28: "a craftsman kit for the castle and church kind of assets").
## 12th-century work: round arches cut with zigzags, cushion, scalloped and leaf capitals, crossed arcades, corbels with
## carved heads, the six-petal rose and the splayed cross. Any oak or iron in a piece is the first kit's.
## Every function returns one mesh, its front at +Z, standing on y = 0 round x = z = 0 unless it says otherwise.
## The reference sheets: tests/visual_stone_kit.gd (docs/craft_kit/5 to 7).

const C := preload("res://game/world/oak_craft.gd")
const CH := preload("res://game/world/chest_models.gd")
const RUBBLE: Material = preload("res://assets/castle/stone/rubble.tres")
const RUBBLE_ROUND: Material = preload("res://assets/castle/stone/rubble_round.tres")
const FIELD: Material = preload("res://assets/castle/chapel/field.tres")
const STAINED: Material = preload("res://assets/castle/chapel/stained.tres")
const LEADED: Material = preload("res://assets/castle/stone/leaded.tres")
const LINEN: Material = preload("res://assets/castle/hall/linen.tres")

static var _mats := {}


## The kit's own materials: three tones of the castle's dressed stone, gilding, bronze and the small plain colours.
static func mat(key: StringName) -> Material:
	if _mats.has(key):
		return _mats[key]
	var m: Material
	var tones := {&"stone": Color(0.90, 0.87, 0.81), &"pale": Color(1.08, 1.04, 0.96), &"dark": Color(0.60, 0.58, 0.54)}
	if tones.has(key):
		var s := load("res://assets/castle/hall/pillar.tres").duplicate() as ShaderMaterial
		s.set_shader_parameter(&"tint", tones[key])
		s.set_shader_parameter(&"uv_both", true)
		s.set_shader_parameter(&"tile", 1.3)
		s.set_shader_parameter(&"rain", 0.0)   # its streaks run wild on small curved carving
		m = s
	else:
		var p := StandardMaterial3D.new()
		var looks := {   # colour, metal, roughness
			&"gilt": [Color(0.56, 0.39, 0.15), 0.5, 0.46], &"bronze": [Color(0.25, 0.20, 0.12), 0.65, 0.55],
			&"black": [Color(0.012, 0.011, 0.01), 0.0, 1.0], &"wax": [Color(0.72, 0.62, 0.42), 0.0, 0.55],
			&"garnet": [Color(0.36, 0.02, 0.03), 0.1, 0.15], &"sapphire": [Color(0.03, 0.08, 0.32), 0.1, 0.15],
			&"enamel": [Color(0.035, 0.075, 0.17), 0.1, 0.42], &"page": [Color(0.66, 0.58, 0.42), 0.0, 0.95],
			&"ink": [Color(0.16, 0.11, 0.08), 0.0, 0.95], &"calf": [Color(0.24, 0.11, 0.06), 0.0, 0.8],
			&"coal": [Color(0.035, 0.03, 0.028), 0.0, 0.9], &"ember": [Color(0.5, 0.09, 0.02), 0.0, 1.0], &"bark": [Color(0.12, 0.085, 0.06), 0.0, 1.0], &"rope": [Color(0.42, 0.33, 0.2), 0.0, 1.0], &"water": [Color(0.03, 0.045, 0.05), 0.0, 0.06],
			&"red": [Color(0.42, 0.05, 0.04), 0.0, 0.9]}
		var l: Array = looks[key]
		p.albedo_color = l[0]
		p.metallic = l[1]
		p.roughness = l[2]
		if key == &"ember":
			p.emission_enabled = true
			p.emission = Color(1.0, 0.22, 0.03)
			p.emission_energy_multiplier = 1.3
		m = p
	m.resource_name = key
	_mats[key] = m
	return m


# ---- the mason's tools ----------------------------------------------------------------------------

## The chests' oak and iron, with cut stone beside them.
class Cut extends CH.Oak:
	var sts := {}
	var fine := 1.0   # 1 for the sheets and for what you stand before; less for what fills a wall

	func st(m: Material) -> SurfaceTool:
		if not sts.has(m):
			var s := SurfaceTool.new()
			s.begin(Mesh.PRIMITIVE_TRIANGLES)
			sts[m] = s
		return sts[m]

	func to_mesh() -> ArrayMesh:
		var mesh := super()
		for m: Material in sts:
			sts[m].commit(mesh)
			mesh.surface_set_material(mesh.get_surface_count() - 1, m)
		return mesh

	## A flat face a-b-c-d that looks toward `out`.
	func q(m: Material, out: Vector3, a: Vector3, b: Vector3, c: Vector3, d: Vector3) -> void:
		var n := (c - a).cross(d - b)
		if n.length_squared() < 1e-14:
			return
		n = n.normalized()
		var pts := [a, b, c, a, c, d]
		if n.dot(out) < 0.0:
			n = -n
		else:
			pts = [a, c, b, a, d, c]
		var s := st(m)
		var t := Vector3(n.z, 0, -n.x)
		t = t.normalized() if t.length() > 0.01 else Vector3.RIGHT
		var down := t.cross(n)
		for p: Vector3 in pts:
			s.set_normal(n)
			s.set_color(Color.WHITE)
			s.set_uv(Vector2(p.dot(t), p.dot(down)))
			s.add_vertex(p)

	## A block of stone with its edges rubbed off, so they catch the light.
	func block(m: Material, c: Vector3, size: Vector3, rot := Basis.IDENTITY, bev := 0.012) -> void:
		var h := size * 0.5
		var e := minf(bev, minf(h.x, minf(h.y, h.z)) * 0.6)
		var ax := [Vector3.RIGHT, Vector3.UP, Vector3.BACK]
		for i in 3:
			var u: Vector3 = ax[(i + 1) % 3]
			var v: Vector3 = ax[(i + 2) % 3]
			var n: Vector3 = ax[i]
			var hu := h[(i + 1) % 3]
			var hv := h[(i + 2) % 3]
			for s: float in [-1.0, 1.0]:
				var f := n * s * h[i]
				q(m, rot * n * s, c + rot * (f + u * (hu - e) + v * (hv - e)), c + rot * (f - u * (hu - e) + v * (hv - e)),
						c + rot * (f - u * (hu - e) - v * (hv - e)), c + rot * (f + u * (hu - e) - v * (hv - e)))
				for s2: float in [-1.0, 1.0]:   # the edge between this face and the next axis'
					var f1 := f + u * s2 * (hu - e)
					var f2 := n * s * (h[i] - e) + u * s2 * hu
					q(m, rot * (n * s + u * s2), c + rot * (f1 + v * (hv - e)), c + rot * (f1 - v * (hv - e)), c + rot * (f2 - v * (hv - e)), c + rot * (f2 + v * (hv - e)))
		for k in 8:
			var s := Vector3(1 if k & 1 else -1, 1 if k & 2 else -1, 1 if k & 4 else -1)
			var a := c + rot * (s * Vector3(h.x, h.y - e, h.z - e))
			q(m, rot * s, a, c + rot * (s * Vector3(h.x - e, h.y, h.z - e)), c + rot * (s * Vector3(h.x - e, h.y - e, h.z)), a)

	## `light`(u, v) is how clean the stone is there, 0 to 1.
	## A surface through f(u 0..1, v 0..1). Closed ones are seen from outside the line from `axis` up; others from both sides.
	func skin(m: Material, nu: int, nv: int, f: Callable, axis := Vector3.INF, light := Callable()) -> void:
		var p: Array[PackedVector3Array] = []
		for j in nv + 1:
			var row := PackedVector3Array()
			for i in nu + 1:
				row.append(f.call(float(i) / nu, float(j) / nv))
			p.append(row)
		var closed := axis != Vector3.INF
		var s := st(m)
		var wide := Vector2(p[nv / 2][0].x - axis.x, p[nv / 2][0].z - axis.z).length() if closed else 0.0
		var along := [PackedFloat32Array([0.0]), PackedFloat32Array([0.0])]   # lengths over the surface both ways
		for i in nu:
			along[0].append(along[0][i] + p[nv / 2][i].distance_to(p[nv / 2][i + 1]))
		for j in nv:
			along[1].append(along[1][j] + p[j][nu / 2].distance_to(p[j + 1][nu / 2]))
		var nrm := func(i: int, j: int) -> Vector3:
			var i0 := i - 1 if i > 0 else (nu - 1 if closed else 0)
			var i1 := i + 1 if i < nu else (1 if closed else nu)
			var n: Vector3 = (p[j][i1] - p[j][i0]).cross(p[mini(j + 1, nv)][i] - p[maxi(j - 1, 0)][i])
			return n.normalized() if n.length_squared() > 1e-16 else Vector3.UP
		var flip := 1.0
		if closed:
			var mid := nv / 2
			var o := p[mid][0] - axis
			o.y = 0
			flip = 1.0 if (nrm.call(0, mid) as Vector3).dot(o) >= 0.0 else -1.0
		for side: float in ([1.0] if closed else [1.0, -1.0]):
			var g := flip * side
			for j in nv:
				for i in nu:
					var ks := [Vector2i(i, j), Vector2i(i, j + 1), Vector2i(i + 1, j + 1), Vector2i(i, j), Vector2i(i + 1, j + 1), Vector2i(i + 1, j)]
					if g < 0.0:
						ks = [ks[0], ks[2], ks[1], ks[3], ks[5], ks[4]]
					for k: Vector2i in ks:
						var pt := p[k.y][k.x]
						s.set_normal((nrm.call(k.x, k.y) as Vector3) * g)
						var l: float = light.call(float(k.x) / nu, float(k.y) / nv) if light.is_valid() else 1.0
						s.set_color(Color(l, l, l))
						s.set_uv(Vector2(-TAU * k.x / nu * wide if closed else along[0][k.x], -along[1][k.y]))
						s.add_vertex(pt)

	## Anything turned: `prof` is (radius, height) from the foot up, laid out by `xf`.
	func turned(m: Material, xf: Transform3D, prof: Array, segs := 0) -> void:
		if segs == 0:
			var big := 0.0
			for v: Vector2 in prof:
				big = maxf(big, v.x)
			segs = clampi(int((10.0 + big * 70.0) * fine), 6, 32)
		var s := st(m)
		var fat := 0.0
		for v: Vector2 in prof:
			fat = maxf(fat, v.x)
		var run := xf.origin.dot(Vector3(3.1, 1.7, 2.3))   # no two pieces cut from the same spot of stone
		for j in prof.size() - 1:
			var p0: Vector2 = prof[j]
			var p1: Vector2 = prof[j + 1]
			var step := p0.distance_to(p1)
			var o := Vector2(p1.y - p0.y, p0.x - p1.x).normalized()
			for i in segs:
				var a0 := TAU * i / segs
				var a1 := TAU * (i + 1) / segs
				for v: Array in [[a1, p0], [a0, p1], [a0, p0], [a1, p0], [a1, p1], [a0, p1]]:
					var dir := Vector3(cos(v[0]), 0, sin(v[0]))
					s.set_normal((xf.basis * (dir * o.x + Vector3.UP * o.y)).normalized())
					s.set_color(Color.WHITE)
					s.set_uv(Vector2(-float(v[0]) * fat, -run - (step if v[1] == p1 else 0.0)))
					s.add_vertex(xf * (dir * (v[1] as Vector2).x + Vector3.UP * (v[1] as Vector2).y))
			run += step

	## A round moulding from a to c, its ends rounded so bent runs join.
	func roll(m: Material, a: Vector3, c: Vector3, r: float, segs := 8) -> void:
		var d := c - a
		var l := d.length()
		if l < 0.0005:
			return
		var y := d / l
		var x := y.cross(Vector3.UP if absf(y.y) < 0.9 else Vector3.RIGHT).normalized()
		if fine < 1.0:
			turned(m, Transform3D(Basis(x, y, x.cross(y)), a), [Vector2(0, -r * 0.8), Vector2(r, 0), Vector2(r, l), Vector2(0, l + r * 0.8)], mini(segs, 6))
			return
		turned(m, Transform3D(Basis(x, y, x.cross(y)), a), [Vector2(0, -r * 0.8), Vector2(r * 0.7, -r * 0.6), Vector2(r, 0), Vector2(r, l), Vector2(r * 0.7, l + r * 0.6), Vector2(0, l + r * 0.8)], segs)

	## The same with open ends, a little long so gentle bends stay closed.
	func pipe(m: Material, a: Vector3, c: Vector3, r: float, segs := 6) -> void:
		var d := c - a
		if d.length() < 0.0005:
			return
		var y := d.normalized()
		var x := y.cross(Vector3.UP if absf(y.y) < 0.9 else Vector3.RIGHT).normalized()
		turned(m, Transform3D(Basis(x, y, x.cross(y)), a), [Vector2(r, -r * 0.1), Vector2(r, d.length() + r * 0.1)], segs)

	func rolls(m: Material, pts: Array, r: float, segs := 8) -> void:
		for k in pts.size() - 1:
			roll(m, pts[k], pts[k + 1], r, segs)

	## Wedge stones from angle a0 to a1 round c in the XY plane, between two radii and two depths, a hair of joint between.
	func ring(ms: Array, c: Vector3, r0: float, r1: float, z0: float, z1: float, n: int, a0 := 0.0, a1 := PI, gap := 0.006) -> void:
		for k in n:
			var m: Material = ms[k % ms.size()]
			var s := lerpf(a0, a1, float(k) / n) + gap / r1 * 0.5
			var e := lerpf(a0, a1, float(k + 1) / n) - gap / r1 * 0.5
			var u := Vector3(cos(s), sin(s), 0)
			var v := Vector3(cos(e), sin(e), 0)
			for z: float in [z0, z1]:
				var d := Vector3(0, 0, z)
				q(m, Vector3(0, 0, 1.0 if z == z1 else -1.0), c + u * r0 + d, c + u * r1 + d, c + v * r1 + d, c + v * r0 + d)
			var f := Vector3(0, 0, z0)
			var g := Vector3(0, 0, z1)
			q(m, -u - v, c + u * r0 + f, c + v * r0 + f, c + v * r0 + g, c + u * r0 + g)
			q(m, u + v, c + u * r1 + f, c + v * r1 + f, c + v * r1 + g, c + u * r1 + g)
			q(m, u - v, c + u * r0 + f, c + u * r1 + f, c + u * r1 + g, c + u * r0 + g)
			q(m, v - u, c + v * r0 + f, c + v * r1 + f, c + v * r1 + g, c + v * r0 + g)

	## A flat outline (any shape, in xf's XY plane) `th` thick from xf's plane outward.
	func plate(m: Material, xf: Transform3D, pts: PackedVector2Array, th: float) -> void:
		var tri := Geometry2D.triangulate_polygon(pts)
		var n := xf.basis.z
		for k in range(0, tri.size(), 3):
			var w: Array[Vector3] = []
			for j in 3:
				w.append(xf * Vector3(pts[tri[k + j]].x, pts[tri[k + j]].y, th))
			q(m, n, w[0], w[1], w[2], w[0])
		var turn := -1.0 if Geometry2D.is_polygon_clockwise(pts) else 1.0
		for k in pts.size():
			var a := pts[k]
			var c := pts[(k + 1) % pts.size()]
			var o := Vector2(c.y - a.y, a.x - c.x) * turn
			q(m, xf.basis * Vector3(o.x, o.y, 0), xf * Vector3(a.x, a.y, 0), xf * Vector3(c.x, c.y, 0), xf * Vector3(c.x, c.y, th), xf * Vector3(a.x, a.y, th))

	## The wall over a round opening: from the arch's outside (radius r round c) up to `top` and out to +-half.
	func spandrel(m: Material, c: Vector3, r: float, half: float, top: float, z0: float, z1: float) -> void:
		var n := 24
		for k in n:
			var a := PI * k / n
			var e := PI * (k + 1) / n
			var p := c + Vector3(cos(a), sin(a), 0) * r
			var w := c + Vector3(cos(e), sin(e), 0) * r
			for z: float in [z0, z1]:
				var f := Vector3(0, 0, z)
				q(m, Vector3(0, 0, 1.0 if z == z1 else -1.0), p + f, w + f, Vector3(w.x, top, z), Vector3(p.x, top, z))
			q(m, c - (p + w) * 0.5, p + Vector3(0, 0, z0), w + Vector3(0, 0, z0), w + Vector3(0, 0, z1), p + Vector3(0, 0, z1))
		var y := (c.y + top) * 0.5
		if half - r > 0.02:
			for s: float in [-1.0, 1.0]:
				block(m, Vector3(c.x + s * (half + r) * 0.5, y, (z0 + z1) * 0.5), Vector3(half - r, top - c.y, z1 - z0), Basis.IDENTITY, 0.002)
		q(m, Vector3.UP, Vector3(c.x - r, top, z0), Vector3(c.x + r, top, z0), Vector3(c.x + r, top, z1), Vector3(c.x - r, top, z1))


static func _new(seed_: int, fine := 1.0) -> Cut:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_
	var b := Cut.new(rng, 0.0)
	b.fine = fine
	return b


static func _at(p: Vector3, rot := Basis.IDENTITY) -> Transform3D:
	return Transform3D(rot, p)


# ---- carving --------------------------------------------------------------------------------------

## The six-petal rose of the oak kit, raised in a ring of stone. It lies in xf's XY plane, `r` its radius.
static func rose(b: Cut, m: Material, xf: Transform3D, r: float) -> void:
	_hoop(b, m, xf, r * 0.92, r * 0.085)
	for k in 6:
		var a := TAU * k / 6.0 + PI / 6.0
		var d := Vector2(cos(a), sin(a))
		var s := Vector2(-d.y, d.x)
		var tip := d * r * 0.8
		for e: float in [-1.0, 1.0]:   # each half petal slopes up to the ridge down its middle
			var last := Vector2.ZERO
			for j in range(1, 7):
				var f := j / 6.0
				var p := tip * f + s * e * sin(PI * f) * r * 0.15
				var mid0 := tip * (f - 1.0 / 6.0)
				var mid1 := tip * f
				b.q(m, xf.basis.z, xf * _v(last, 0.0), xf * _v(p, 0.0), xf * _v(mid1, r * 0.09 * sin(PI * f)), xf * _v(mid0, r * 0.09 * sin(PI * (f - 1.0 / 6.0))))
				last = p
	b.turned(m, xf * _at(Vector3.ZERO, Basis(Vector3.RIGHT, PI * 0.5)), [Vector2(r * 0.13, 0), Vector2(r * 0.11, r * 0.09), Vector2(0, r * 0.13)], 12)


static func _v(p: Vector2, z: float) -> Vector3:
	return Vector3(p.x, p.y, z)


static func _hoop(b: Cut, m: Material, xf: Transform3D, r: float, w: float, from := 0.0, to := TAU, segs := 32) -> void:
	var last := Vector3.ZERO
	for k in segs + 1:
		var a := lerpf(from, to, float(k) / segs)
		var p := xf * Vector3(cos(a) * r, sin(a) * r, 0)
		if k > 0:
			b.pipe(m, last, p, w, 6)
		last = p


## The splayed cross, `s` across, standing `th` out of xf's plane.
static func cross(b: Cut, m: Material, xf: Transform3D, s: float, th: float, foot := 0.0) -> void:
	var o := PackedVector2Array()
	for k in 4:
		var u := Vector2.RIGHT.rotated(k * PI * 0.5)
		var v := Vector2(-u.y, u.x)
		var l := 0.5 * s + (foot if k == 3 else 0.0)
		o.append_array([u * l - v * 0.21 * s, u * l + v * 0.21 * s, (u + v) * 0.075 * s])
	b.plate(m, xf, o, th)


## A run of zigzag from p to q0 (a straight band) `h` high, standing out toward n.
static func zigzag(b: Cut, m: Material, p: Vector3, q0: Vector3, up: Vector3, h: float, teeth: int, r: float) -> void:
	var pts := []
	for k in teeth * 2 + 1:
		pts.append(p.lerp(q0, k / (teeth * 2.0)) + up * h * (0.5 if k % 2 else -0.5))
	b.rolls(m, pts, r)


## Zigzag cut round an arch.
static func zigzag_arch(b: Cut, m: Material, c: Vector3, r0: float, r1: float, teeth: int, r: float) -> void:
	var pts := []
	for k in teeth * 2 + 1:
		var a := PI * k / (teeth * 2.0)
		pts.append(c + Vector3(cos(a), sin(a), 0) * (r0 if k % 2 == 0 else r1))
	b.rolls(m, pts, r)


## A wall shaft from y = 0 to h: base, shaft and capital. shaft 0 plain, 1 spiral, 2 zigzag, 3 lozenges. cap as capital().
static func column(b: Cut, foot: Vector3, r: float, h: float, shaft := 0, cap := 0, m: Material = null) -> void:
	if m == null:
		m = mat(&"stone")
	var k := r / 0.1
	var bh := 0.17 * k
	var ch := r * 3.3
	b.block(m, foot + Vector3(0, 0.03 * k, 0), Vector3(3.2 * r, 0.06 * k, 3.2 * r), Basis.IDENTITY, 0.008 * k)
	b.turned(m, _at(foot), [Vector2(1.5 * r, 0.06 * k), Vector2(1.56 * r, 0.08 * k), Vector2(1.5 * r, 0.1 * k), Vector2(1.2 * r, 0.112 * k), Vector2(1.17 * r, 0.128 * k), Vector2(1.32 * r, 0.14 * k), Vector2(1.3 * r, 0.155 * k), Vector2(r, bh)])
	var top := h - ch
	if shaft == 0:
		b.turned(m, _at(foot), [Vector2(r, bh), Vector2(r, top)])
	else:
		var l := top - bh
		var turns := l / (TAU * r)
		var cut := func(u: float, v: float) -> float:   # 0 in a groove, 1 on the swell between
			var g := v * l / (TAU * r)
			var t := 0.0
			match shaft:
				1:
					t = absf(sin(PI * (u * 3.0 + g * 2.4)))
				2:
					t = absf(sin(PI * (absf(fposmod(u * 4.0, 1.0) - 0.5) * 1.5 + g * 3.0)))
				3:
					t = minf(absf(sin(PI * (u * 4.0 + g * 2.6))), absf(sin(PI * (u * 4.0 - g * 2.6)))) * 1.4
			return lerpf(1.0, sqrt(minf(1.0, t)), clampf(minf(v, 1.0 - v) * l / (r * 0.4), 0.0, 1.0))
		var f := func(u: float, v: float) -> Vector3:
			var out: float = r * lerpf(0.74, 1.04, cut.call(u, v))
			return foot + Vector3(cos(TAU * u) * out, bh + v * l, sin(TAU * u) * out)
		var clean := func(u: float, v: float) -> float:
			return lerpf(0.28, 1.0, smoothstep(0.15, 0.75, cut.call(u, v)))
		var fine := clampf(r / 0.12, 0.45, 1.0) * b.fine   # small shafts need fewer facets
		b.skin(m, int(72 * fine), maxi(12, int(turns * 60.0 * fine * fine)), f, foot, clean)
	capital(b, foot + Vector3(0, top, 0), r, cap, m)


## A capital 3.3 r high on a shaft of radius r: 0 cushion, 1 scalloped, 2 leaves.
static func capital(b: Cut, at: Vector3, r: float, kind: int, m: Material) -> void:
	var h := r * 2.4
	var half := r * 1.62
	var near := r > 0.11 and b.fine > 0.9
	b.turned(m, _at(at), [Vector2(r, 0), Vector2(1.2 * r, 0.1 * r), Vector2(1.24 * r, 0.2 * r), Vector2(1.2 * r, 0.3 * r), Vector2(r, 0.38 * r)])
	var from := 0.34 * r
	if kind == 2:
		var bell := func(t: float) -> float:
			return lerpf(r, 1.45 * r, t * t)
		var prof := []
		for k in 9:
			prof.append(Vector2(bell.call(k / 8.0), from + (h - from) * k / 8.0))
		b.turned(mat(&"dark"), _at(at), prof)
		for tier in 2:
			for k in 8:
				var a := TAU * (k + 0.5 * tier) / 8.0
				var tall := (h - from) * (0.58 if tier == 0 else 0.98)
				var wide := r * (0.46 if tier == 0 else 0.46)
				var push := (1.35 if tier == 1 and k % 2 == 0 else 1.0)
				var leaf := func(u: float, v: float) -> Vector3:
					var x := (u - 0.5) * 2.0
					var w: float = wide * sin(PI * (0.28 + 0.72 * v)) * (1.0 + 0.16 * cos(v * PI * 7.0)) * (1.0 if v < 0.98 else 0.3)
					var curl := maxf(0.0, v - 0.62) / 0.38
					var y: float = tall * (v if v < 0.8 else 0.8 + (v - 0.8) * 0.9) - curl * curl * tall * 0.30
					var out: float = bell.call(clampf(y / (h - from), 0.0, 1.0)) + r * (0.02 + 0.55 * curl * curl * push)
					out += r * 0.30 * (1.0 - x * x) - r * 0.10 * absf(sin(x * PI * 2.0))
					return at + Basis(Vector3.UP, -a) * Vector3(out, from + y, x * w)
				var clean := func(u: float, v: float) -> float:
					var x := absf(u - 0.5) * 2.0
					return lerpf(0.30, 1.0, clampf((1.0 - x) * 1.5 + maxf(0.0, v - 0.7), 0.0, 1.0)) * lerpf(0.6, 1.0, minf(1.0, v * 3.0)) * (0.62 if absf(x - 0.5) < 0.13 else 1.0)
				b.skin(m, 8 if near else 4, 12 if near else 6, leaf, Vector3.INF, clean)
	else:
		var f := func(u: float, v: float) -> Vector3:
			var a := TAU * u
			var d := Vector2(cos(a), sin(a))
			var big := maxf(absf(d.x), absf(d.y))
			var sq := half / big
			var out := lerpf(r, sq, sqrt(1.0 - (1.0 - v) * (1.0 - v)))
			if kind == 1:
				out = lerpf(r, sq, minf(1.0, v / 0.66))
				var along := (minf(absf(d.x), absf(d.y)) / big)          # 0 at a side's middle, 1 at its corner
				var lobe := fposmod(along * 1.5 + 0.5, 1.0) * 2.0 - 1.0   # three cones on every side
				out -= half * 0.34 * (1.0 - sqrt(maxf(0.0, 1.0 - lobe * lobe))) * smoothstep(0.0, 0.3, v) * (1.0 - smoothstep(0.60, 0.68, v))
			return at + Vector3(d.x * out, from + (h - from) * v, d.y * out)
		var clean := func(u: float, v: float) -> float:
			if kind == 0:
				return 1.0
			var d := Vector2(absf(cos(TAU * u)), absf(sin(TAU * u)))
			var lobe := fposmod(minf(d.x, d.y) / maxf(d.x, d.y) * 1.5 + 0.5, 1.0) * 2.0 - 1.0
			return lerpf(1.0, 0.35, pow(absf(lobe), 4.0) * smoothstep(0.0, 0.2, v) * (1.0 - smoothstep(0.60, 0.70, v)))
		b.skin(m, 96 if near else (48 if b.fine > 0.9 else 24 + 24 * kind), 18 if near else (8 if b.fine > 0.9 else 5), f, at, clean)
		if kind == 0:   # the shield cut on every side
			for k in 4:
				var rot := Basis(Vector3.UP, PI * 0.5 * k)
				_hoop(b, m, _at(at + rot * Vector3(0, h, half + 0.002), rot), half * 0.78, r * 0.05, PI, TAU, 14)
	b.block(m, at + Vector3(0, h + r * 0.2, 0), Vector3(half * 2.1, r * 0.4, half * 2.1), Basis.IDENTITY, r * 0.05)
	b.block(m, at + Vector3(0, h + r * 0.65, 0), Vector3(half * 2.4, r * 0.5, half * 2.4), Basis.IDENTITY, r * 0.16)


## A row of round arches on little columns standing out of a wall that faces rot's +Z; `foot` is its middle. Crossed: every
## arch leaps over its neighbour.
static func arcade(b: Cut, foot: Vector3, rot: Basis, length: float, h: float, n: int, crossed := false, cap := 0, m: Material = null) -> void:
	if m == null:
		m = mat(&"stone")
	var step := length / n
	var r := step * (1.0 if crossed else 0.5)
	var cr := minf(step * 0.11, h * 0.055)
	var spring := h - r - cr * 1.1
	var sub := Cut.new(b.rng, 0.0)
	sub.fine = b.fine
	for k in n + 1:
		var x := clampf(step * k - length * 0.5, -length * 0.5 + cr * 1.6, length * 0.5 - cr * 1.6)
		column(sub, Vector3(x, 0, cr * 1.3), cr, spring, 0, cap, m)
	var w := cr * (0.7 if crossed else 1.0)
	for k in (n - 1 if crossed else n):
		var c := Vector3(step * (k + (1.0 if crossed else 0.5)) - length * 0.5, spring, 0)
		for j: Array in [[r, w], [r - w * 1.5, w * 0.55]]:
			_hoop(sub, m, _at(c + Vector3(0, 0, cr * (1.2 + 0.25 * (k % 2 if crossed else 0)))), j[0], j[1], 0.0, PI, 20 if r > 0.2 and b.fine > 0.9 else 12)
	_take(b, sub, _at(foot, rot))


## Adds what `sub` holds of stone to `b`, moved by xf.
static func _take(b: Cut, sub: Cut, xf: Transform3D) -> void:
	for m: Material in sub.sts:
		var arr: ArrayMesh = sub.sts[m].commit()
		b.st(m).append_from(arr, 0, xf)


## A corbel under a cornice, `s` high, its back on z = 0 and its top at y = 0: 0 rolls, 1 a ram, 2 a man, 3 a rose block, 4 a hound.
static func corbel(b: Cut, at: Vector3, s: float, kind: int, m: Material) -> void:
	m = mat(&"pale") if m == mat(&"stone") else m   # they hang in the ledge's shadow
	b.block(m, at + Vector3(0, -s * 0.09, s * 0.42), Vector3(s * 0.8, s * 0.18, s * 0.84), Basis.IDENTITY, s * 0.03)
	match kind:
		0:
			for k in 3:
				var z := s * (0.62 - 0.2 * k)
				b.block(m, at + Vector3(0, -s * (0.3 + 0.22 * k), z * 0.5), Vector3(s * 0.56, s * 0.24, z))
				b.roll(m, at + Vector3(-s * 0.3, -s * (0.3 + 0.22 * k), z), at + Vector3(s * 0.3, -s * (0.3 + 0.22 * k), z), s * 0.115, 12)
		3:
			var tip := Basis(Vector3.RIGHT, 0.55)
			b.block(m, at + Vector3(0, -s * 0.46, s * 0.2), Vector3(s * 0.62, s * 0.62, s * 0.5), tip, s * 0.04)
			rose(b, m, _at(at + Vector3(0, -s * 0.46, s * 0.2) + tip * Vector3(0, 0, s * 0.25), tip), s * 0.27)
		_:
			# A head: a rounded block, its brow, nose and jaw, looking out and a little down.
			var rot := Basis(Vector3.RIGHT, 0.32)
			var c := at + Vector3(0, -s * 0.5, s * 0.30)
			var long := 0.30 if kind == 2 else 0.40
			var head := func(u: float, v: float) -> Vector3:
				var a := TAU * u
				var y := (v - 0.5) * 2.0
				var w := pow(maxf(0.0, 1.0 - pow(absf(y), 3.0)), 0.4)
				var narrow := lerpf(0.62 if kind != 2 else 0.78, 1.0, smoothstep(-0.9, 0.2, y))
				var out := Vector3(cos(a) * 0.3 * w * narrow, y * 0.37, sin(a) * 0.30 * w)
				if out.z > 0.0:
					out.z += long * 0.45 * exp(-pow((y + (0.35 if kind != 2 else 0.05)) * 2.2, 2.0)) * pow(maxf(0.0, sin(a)), 3.0 if kind == 2 else 1.4)
				return c + rot * (out * s)
			b.skin(m, 24, 14, head, c)
			for e: float in [-1.0, 1.0]:
				b.turned(mat(&"dark"), _at(c + rot * Vector3(e * 0.125, 0.10, 0.25) * s, rot * Basis(Vector3.RIGHT, PI * 0.5)), [Vector2(0.055, 0.0) * s, Vector2(0.045, 0.045) * s, Vector2(0, 0.06) * s], 10)
				b.roll(m, c + rot * Vector3(e * 0.05, 0.19, 0.31) * s, c + rot * Vector3(e * 0.22, 0.165, 0.22) * s, s * 0.035)
				if kind == 1:   # ram's horns, the oak kit's own sign
					var last := Vector3.ZERO
					for k in 13:
						var a := 1.9 - 0.45 * k
						var rr := s * 0.21 * (1.0 - 0.055 * k)
						var p := c + rot * (Vector3(e * (0.29 + 0.012 * k), 0.12, 0.0) * s + Vector3(0, sin(a) * rr, cos(a) * rr))
						if k > 0:
							b.roll(m, last, p, s * 0.075 * (1.0 - 0.055 * k), 8)
						last = p
				elif kind == 4:
					b.block(m, c + rot * Vector3(e * 0.23, 0.33, 0.02) * s, Vector3(0.13, 0.26, 0.09) * s, rot * Basis(Vector3.BACK, -e * 0.35), s * 0.03)
				else:
					b.block(m, c + rot * Vector3(e * 0.29, 0.02, 0.02) * s, Vector3(0.06, 0.18, 0.12) * s, rot, s * 0.02)
			b.block(mat(&"black"), c + rot * Vector3(0, -0.20, 0.335 if kind == 2 else 0.41) * s, Vector3(0.20, 0.022, 0.06) * s, rot, 0.001)
			if kind == 2:
				b.block(m, c + rot * Vector3(0, 0.0, 0.40) * s, Vector3(0.075, 0.2, 0.09) * s, rot, s * 0.025)


## Bands cut along a wall: 0 billets, 1 four-petal stars, 2 zigzag, 3 cable. p to q0, its middle line, facing +Z.
static func band(b: Cut, p: Vector3, q0: Vector3, h: float, kind: int, m: Material) -> void:
	var l := p.distance_to(q0)
	var x := (q0 - p) / l
	var n := maxi(2, roundi(l / h))
	match kind:
		0:
			for row in 2:
				for k in n * 2:
					if (k + row) % 2 == 0:
						var c := p + x * l * (k + 0.5) / (n * 2.0) + Vector3(0, h * (0.25 - 0.5 * row), 0)
						b.roll(m, c - x * l / (n * 5.6), c + x * l / (n * 5.6), h * 0.2, 10)
		1:
			for k in n:
				var c := p + x * l * (k + 0.5) / n
				var s := l / n * 0.48
				for j in 4:
					var a := PI * 0.5 * j
					var d := Vector3(cos(a + PI * 0.25), sin(a + PI * 0.25), 0) * s * 1.36
					for e: float in [-1.0, 1.0]:
						var side := Vector3(cos(a + PI * 0.25 + e * PI * 0.25), sin(a + PI * 0.25 + e * PI * 0.25), 0) * s * 0.62
						b.q(m, Vector3(0, 0, 1), c + Vector3(0, 0, s * 0.62), c + side, c + d, c + Vector3(0, 0, s * 0.62))
		2:
			zigzag(b, m, p, q0, Vector3.UP, h * 0.7, n, h * 0.13)
		3:
			var f := func(u: float, v: float) -> Vector3:
				var a := TAU * u
				var g := v * l / (h * 1.1)
				var r := h * 0.5 * (0.72 + 0.28 * sqrt(absf(sin(PI * (u * 2.0 + g)))))
				return p + x * v * l + Vector3(0, cos(a) * r, sin(a) * r)
			var rows := int(l / h * 10.0)
			for j in rows:
				for i in 20:
					var c := p + x * l * (j + 0.5) / rows
					var g := [f.call(i / 20.0, float(j) / rows), f.call((i + 1) / 20.0, float(j) / rows), f.call((i + 1) / 20.0, float(j + 1) / rows), f.call(i / 20.0, float(j + 1) / rows)]
					b.q(m, (g[0] + g[2]) * 0.5 - c, g[0], g[1], g[2], g[3])


# ---- samples of the carving (sheet 5) -------------------------------------------------------------

static func sample(kind: String) -> ArrayMesh:
	var b := _new(kind.hash())
	var m := mat(&"stone")
	var pale := mat(&"pale")
	match kind:
		"bands":
			b.block(RUBBLE, Vector3(0, 0.75, -0.2), Vector3(2.0, 1.5, 0.4), Basis.IDENTITY, 0.01)
			for k in 4:
				var y := 1.28 - 0.34 * k
				b.block(m, Vector3(0, y, 0.0), Vector3(2.02, 0.26, 0.1), Basis.IDENTITY, 0.01)
				band(b, Vector3(-0.96, y, 0.055), Vector3(0.96, y, 0.055), 0.18, k, pale)
		"arch":
			var c := Vector3(0, 0.95, 0)
			b.ring([m, pale], c, 0.62, 0.80, -0.25, 0.05, 13)
			b.ring([m], c, 0.80, 1.06, -0.25, 0.16, 17)
			zigzag_arch(b, pale, c + Vector3(0, 0, 0.17), 0.83, 1.03, 15, 0.028)
			zigzag_arch(b, pale, c + Vector3(0, 0, 0.055), 0.645, 0.775, 13, 0.02)
			b.ring([m], c, 1.06, 1.17, -0.25, 0.24, 21)
			for k in 31:
				var a := PI * (k + 0.5) / 31.0
				b.turned(pale, _at(c + Vector3(cos(a), sin(a), 0) * 1.115 + Vector3(0, 0, 0.235), Basis(Vector3.RIGHT, PI * 0.5)), [Vector2(0.036, 0), Vector2(0.028, 0.026), Vector2(0, 0.036)], 8)
			for s: float in [-1.0, 1.0]:
				b.block(m, Vector3(s * 0.9, 0.475, -0.12), Vector3(0.54, 0.95, 0.24), Basis.IDENTITY, 0.01)
				column(b, Vector3(s * 0.92, 0, 0.1), 0.075, 0.95, 1, 1, pale)
		"cushion", "scallop", "leaf":
			var kind_n: int = {"cushion": 0, "scallop": 1, "leaf": 2}[kind]
			b.turned(m, _at(Vector3.ZERO), [Vector2(0.2, 0), Vector2(0.2, 0.42)])
			capital(b, Vector3(0, 0.4, 0), 0.2, kind_n, m)
		"crossed":
			b.block(FIELD, Vector3(0, 0.62, -0.06), Vector3(2.1, 1.24, 0.12), Basis.IDENTITY, 0.01)
			b.block(m, Vector3(0, 0.04, 0.04), Vector3(2.2, 0.08, 0.26))
			b.block(m, Vector3(0, 1.22, 0.02), Vector3(2.2, 0.1, 0.24))
			arcade(b, Vector3(0, 0.08, 0.0), Basis.IDENTITY, 2.0, 1.09, 6, true, 1)
		"corbels":
			b.block(RUBBLE, Vector3(0, 0.5, -0.2), Vector3(2.5, 1.0, 0.4), Basis.IDENTITY, 0.01)
			b.block(m, Vector3(0, 1.06, 0.04), Vector3(2.6, 0.12, 0.9))
			band(b, Vector3(-1.25, 1.06, 0.49), Vector3(1.25, 1.06, 0.49), 0.1, 0, pale)
			var n := 0
			for k: int in [1, 0, 2, 3, 4]:
				corbel(b, Vector3((n - 2) * 0.5, 1.0, 0), 0.44, k, m)
				n += 1
		"pillars":
			for k in 3:
				column(b, Vector3((k - 1) * 0.72, 0, 0), 0.15, 1.9, k + 1, [1, 0, 2][k], m)
		"roundel":
			b.block(m, Vector3(0, 0, -0.07), Vector3(1.0, 1.0, 0.1), Basis.IDENTITY, 0.015)
			var o := PackedVector2Array()
			for k in 40:
				o.append(Vector2.from_angle(TAU * k / 40.0) * 0.44)
			b.plate(FIELD, _at(Vector3(0, 0, -0.025)), o, 0.01)
			_hoop(b, pale, _at(Vector3(0, 0, 0.0)), 0.44, 0.032, 0, TAU, 40)
			cross(b, pale, _at(Vector3(0, 0, -0.015)), 0.66, 0.045)
			rose(b, m, _at(Vector3(0, 0, 0.03)), 0.085)
			for k in 4:
				var a := PI * 0.5 * k + PI * 0.25
				rose(b, pale, _at(Vector3(cos(a), sin(a), 0) * 0.285 + Vector3(0, 0, -0.012)), 0.085)
	return b.to_mesh()


# ---- the castle (sheet 6) -------------------------------------------------------------------------

## A gate arch 2.8 m wide with its portcullis half down: oak bars, iron plated, spiked at the foot.
static func gate(drop := 1.5) -> ArrayMesh:
	var b := _new(7101)
	var m := mat(&"stone")
	var c := Vector3(0, 2.3, 0)
	for s: float in [-1.0, 1.0]:
		b.block(m, Vector3(s * 1.75, 1.15, -0.1), Vector3(0.7, 2.3, 1.0), Basis.IDENTITY, 0.03)
		b.block(RUBBLE, Vector3(s * 2.6, 2.3, -0.2), Vector3(1.0, 4.6, 0.8), Basis.IDENTITY, 0.02)
		b.block(m, Vector3(s * 1.77, 2.27, -0.1), Vector3(0.8, 0.14, 1.1), Basis.IDENTITY, 0.03)
		b.block(m, Vector3(s * 1.79, 0.12, -0.1), Vector3(0.84, 0.24, 1.14), Basis.IDENTITY, 0.04)
		column(b, Vector3(s * 1.52, 0.24, 0.42), 0.1, 1.96, 0, 1, m)
	b.ring([m, mat(&"pale")], c, 1.4, 1.78, -0.6, 0.34, 15)
	b.ring([m], c, 1.78, 2.0, -0.6, 0.44, 19)
	zigzag_arch(b, mat(&"pale"), c + Vector3(0, 0, 0.45), 1.81, 1.97, 21, 0.028)
	b.spandrel(RUBBLE, c, 1.98, 2.1, 4.6, -0.6, 0.2)
	b.block(m, Vector3(0, 4.66, -0.2), Vector3(6.3, 0.16, 0.95), Basis.IDENTITY, 0.03)
	var z := -0.1
	for k in 7:
		var x := (k - 3) * 0.42
		C.wood(b, Vector3(x, drop + 1.35, z), Vector3(0.12, 2.7, 0.12), Basis.IDENTITY, true)
		b.turned(b.material(&"iron"), _at(Vector3(x, drop, z), Basis(Vector3.RIGHT, PI)), [Vector2(0.075, -0.16), Vector2(0.07, 0.0), Vector2(0.0, 0.24)], 4)
		C.iron(b, Vector3(x, drop + 0.08, z), Vector3(0.135, 0.18, 0.135))
	for k in 6:
		var y := drop + 0.32 + 0.42 * k
		C.wood(b, Vector3(0, y, z + 0.06), Vector3(2.8, 0.1, 0.07), Basis.IDENTITY, true)
		for j in 7:
			C.nail(b, Vector3((j - 3) * 0.42, y, z + 0.095), Vector3(0, 0, 1), 0.06)
	return b.to_mesh()


## Four meters of battlements: a walk on carved corbels, merlons with sloped caps, an arrow slit in the middle one.
static func battlements() -> ArrayMesh:
	var b := _new(7102)
	var m := mat(&"stone")
	b.block(RUBBLE, Vector3(0, 0.8, -0.35), Vector3(4.4, 1.6, 0.7), Basis.IDENTITY, 0.02)
	for k in 7:
		corbel(b, Vector3((k - 3) * 0.64, 1.62, 0), 0.42, [0, 1, 0, 2, 0, 4, 0][k], m)
	b.block(m, Vector3(0, 1.7, -0.1), Vector3(4.5, 0.16, 1.2), Basis.IDENTITY, 0.03)
	b.block(RUBBLE, Vector3(0, 2.08, 0.1), Vector3(4.4, 0.6, 0.5), Basis.IDENTITY, 0.02)
	for k in 3:
		var x := (k - 1) * 1.65
		if k == 1:
			for s: float in [-1.0, 1.0]:
				b.block(RUBBLE, Vector3(x + s * 0.29, 2.88, 0.1), Vector3(0.5, 1.0, 0.5), Basis.IDENTITY, 0.02)
			b.block(mat(&"black"), Vector3(x, 2.88, 0.0), Vector3(0.1, 1.0, 0.1))
		else:
			b.block(RUBBLE, Vector3(x, 2.88, 0.1), Vector3(1.08, 1.0, 0.5), Basis.IDENTITY, 0.02)
		_coping(b, m, Vector3(x, 3.38, 0.1), 1.2, 0.66)
	for k in 2:
		_coping(b, m, Vector3((k - 0.5) * 1.65, 2.38, 0.1), 0.56, 0.64)
	return b.to_mesh()


## A sloped capstone, l long and d deep, on top of a wall at `at`.
static func _coping(b: Cut, m: Material, at: Vector3, l: float, d: float) -> void:
	b.block(m, at + Vector3(0, 0.05, 0), Vector3(l, 0.1, d), Basis.IDENTITY, 0.02)
	var x := Vector3(l * 0.5, 0, 0)
	var y := at + Vector3(0, 0.1, 0)
	var top := at + Vector3(0, 0.3, 0)
	var e := Vector3(0, 0, d * 0.46)
	for s: float in [-1.0, 1.0]:
		b.q(m, Vector3(0, 1, s), y - x + e * s, y + x + e * s, top + x, top - x)
		b.q(m, Vector3(s, 0, 0), y + x * s + e, y + x * s - e, top + x * s, y + x * s + e)
	b.roll(m, top - x, top + x, 0.05)


## An arrow loop in its dressed surround, a cross slit with round ends, round its own middle.
static func arrow_loop() -> ArrayMesh:
	var b := _new(7103)
	var m := mat(&"stone")
	b.block(mat(&"black"), Vector3(0, -0.1, -0.32), Vector3(1.0, 2.5, 0.04))
	b.spandrel(RUBBLE, Vector3(0, 0.72, 0), 0.5, 1.0, 1.5, -0.3, 0.0)
	for s: float in [-1.0, 1.0]:
		b.block(RUBBLE, Vector3(s * 0.75, -0.39, -0.15), Vector3(0.5, 2.22, 0.3), Basis.IDENTITY, 0.005)
	b.block(RUBBLE, Vector3(0, -1.35, -0.15), Vector3(1.0, 0.3, 0.3), Basis.IDENTITY, 0.005)
	b.ring([m, mat(&"pale")], Vector3(0, 0.72, 0), 0.34, 0.5, -0.3, 0.07, 9)
	# The slab inside: two halves with the slit between them, a round hole at the end of every arm.
	var half := PackedVector2Array([Vector2(0.0, -1.22)])
	for k in 7:
		half.append(Vector2(0, -0.92) + Vector2.from_angle(-PI * 0.5 + PI * 0.8 * k / 6.0) * 0.085)
	half.append(Vector2(0.03, -0.035))
	for k in 9:
		half.append(Vector2(0.235, 0) + Vector2.from_angle(-PI * 0.86 + PI * 1.72 * k / 8.0) * 0.07)
	half.append(Vector2(0.03, 0.035))
	for k in 7:
		half.append(Vector2(0, 0.72) + Vector2.from_angle(-PI * 0.3 + PI * 0.8 * k / 6.0) * 0.085)
	for k in 9:
		half.append(Vector2(0, 0.72) + Vector2.from_angle(PI * 0.5 - PI * 0.5 * k / 8.0) * 0.36)
	half.append(Vector2(0.36, -1.22))
	for sx: float in [-1.0, 1.0]:
		var pts := PackedVector2Array()
		for v in half:
			pts.append(Vector2(v.x * sx, v.y))
		b.plate(m, _at(Vector3(0, 0, -0.2)), pts, 0.14)
		for k in 6:
			var wide := 0.2 if k % 2 else 0.3
			b.block(m if k % 3 else mat(&"pale"), Vector3(sx * (0.34 + wide * 0.5), 0.53 - 0.345 * k, -0.12), Vector3(wide, 0.335, 0.38), Basis.IDENTITY, 0.012)
	b.block(m, Vector3(0, -1.28, -0.08), Vector3(1.24, 0.16, 0.46), Basis.IDENTITY, 0.03)
	return b.to_mesh()


## A lord's window: two round lights on a carved column under one great arch, leaded glass behind.
static func twin_window() -> ArrayMesh:
	var b := _new(7104)
	var m := mat(&"stone")
	var pale := mat(&"pale")
	var c := Vector3(0, 1.75, 0)
	b.block(RUBBLE, Vector3(-1.4, 1.45, -0.2), Vector3(0.5, 2.9, 0.4), Basis.IDENTITY, 0.005)
	b.block(RUBBLE, Vector3(1.4, 1.45, -0.2), Vector3(0.5, 2.9, 0.4), Basis.IDENTITY, 0.005)
	b.spandrel(RUBBLE, c, 1.12, 1.16, 2.9, -0.4, 0.0)
	b.block(RUBBLE, Vector3(0, 0.2, -0.2), Vector3(2.4, 0.4, 0.4), Basis.IDENTITY, 0.005)
	b.block(m, Vector3(0, 0.46, 0.0), Vector3(2.5, 0.14, 0.56), Basis.IDENTITY, 0.03)
	b.ring([m, pale], c, 0.92, 1.14, -0.4, 0.1, 15)
	zigzag_arch(b, pale, c + Vector3(0, 0, 0.105), 0.95, 1.1, 14, 0.022)
	b.block(LEADED, Vector3(0, 1.45, -0.34), Vector3(1.9, 2.0, 0.02), Basis.IDENTITY, 0.001)
	for s: float in [-1.0, 1.0]:
		b.block(m, Vector3(s * 1.03, 1.14, -0.15), Vector3(0.22, 1.22, 0.5), Basis.IDENTITY, 0.02)
		column(b, Vector3(s * 0.84, 0.53, -0.1), 0.06, 1.22, 0, 0, m)
		b.ring([m, pale], Vector3(s * 0.43, 1.75, -0.14), 0.33, 0.45, -0.14, 0.1, 9)
	column(b, Vector3(0, 0.53, -0.1), 0.075, 1.22, 1, 2, pale)
	# The stone over the two lights, with a rose in it.
	var o := PackedVector2Array()
	for k in 21:
		o.append(Vector2.from_angle(PI * k / 20.0) * 0.93)
	for s: float in [-1.0, 1.0]:
		for k in 11:
			var a := PI * k / 10.0
			o.append(Vector2(s * 0.43 - cos(a) * 0.43, sin(a) * 0.43 + 0.0005))
	b.plate(m, _at(c + Vector3(0, 0, -0.24)), o, 0.16)
	rose(b, pale, _at(c + Vector3(0, 0.6, -0.07)), 0.2)
	return b.to_mesh()


## A hall fireplace: columns, a zigzag lintel on carved brackets and a tall sloping hood.
static func fireplace() -> ArrayMesh:
	var b := _new(7105)
	var m := mat(&"stone")
	var pale := mat(&"pale")
	b.block(RUBBLE, Vector3(0, 1.8, -0.35), Vector3(3.4, 3.6, 0.3), Basis.IDENTITY, 0.005)
	b.block(mat(&"dark"), Vector3(0, 0.8, -0.19), Vector3(1.8, 1.6, 0.04))
	b.block(m, Vector3(0, 0.05, 0.35), Vector3(2.9, 0.1, 1.2), Basis.IDENTITY, 0.03)
	for s: float in [-1.0, 1.0]:
		b.block(m, Vector3(s * 1.08, 0.85, 0.0), Vector3(0.36, 1.5, 0.4), Basis.IDENTITY, 0.02)
		column(b, Vector3(s * 1.08, 0.1, 0.36), 0.09, 1.3, 1, 2, pale)
		b.block(m, Vector3(s * 1.08, 1.5, 0.3), Vector3(0.38, 0.2, 0.95), Basis.IDENTITY, 0.05)
	b.block(m, Vector3(0, 1.76, 0.3), Vector3(2.66, 0.34, 0.96), Basis.IDENTITY, 0.02)
	zigzag(b, pale, Vector3(-1.25, 1.76, 0.79), Vector3(1.25, 1.76, 0.79), Vector3.UP, 0.18, 13, 0.024)
	b.block(m, Vector3(0, 1.98, 0.3), Vector3(2.8, 0.1, 1.06), Basis.IDENTITY, 0.03)
	var lo := [Vector3(-1.3, 2.03, -0.2), Vector3(-1.3, 2.03, 0.74), Vector3(1.3, 2.03, 0.74), Vector3(1.3, 2.03, -0.2)]
	var hi := [Vector3(-0.55, 3.5, -0.2), Vector3(-0.55, 3.5, 0.08), Vector3(0.55, 3.5, 0.08), Vector3(0.55, 3.5, -0.2)]
	for k in 3:
		b.q(m, [Vector3(-1, 0.3, 0), Vector3(0, 0.3, 1), Vector3(1, 0.3, 0)][k], lo[k], lo[k + 1], hi[k + 1], hi[k])
		b.roll(pale, lo[k], hi[k], 0.035) if k > 0 else b.roll(pale, lo[1], hi[1], 0.035)
	b.block(m, Vector3(0, 3.55, -0.05), Vector3(1.24, 0.12, 0.4), Basis.IDENTITY, 0.03)
	var tilt := Basis(Vector3.RIGHT, -atan2(0.66, 1.47))
	var face := Vector3(0, 2.62, 0.485)
	var o := PackedVector2Array()
	for k in 32:
		o.append(Vector2.from_angle(TAU * k / 32.0) * 0.27)
	b.plate(FIELD, _at(face, tilt), o, 0.01)
	_hoop(b, pale, _at(face, tilt), 0.28, 0.025)
	cross(b, pale, _at(face, tilt), 0.42, 0.035)
	for s: float in [-1.0, 1.0]:   # fire irons and logs
		C.iron(b, Vector3(s * 0.45, 0.2, 0.3), Vector3(0.05, 0.05, 0.6))
		C.iron(b, Vector3(s * 0.45, 0.32, 0.6), Vector3(0.05, 0.46, 0.05))
		C.horns(b, Vector3(s * 0.45, 0.53, 0.6), Vector3.UP, Vector3(0, 0, 1), 0.06, 0.03)
	for k in 4:
		b.turned(mat(&"bark"), _at(Vector3(-0.7, 0.3 + 0.13 * (k / 3), 0.12 + 0.16 * (k % 3) + 0.08 * (k / 3)), Basis(Vector3.BACK, -PI * 0.5)), [Vector2(0, 0), Vector2(0.07, 0), Vector2(0.075, 1.4), Vector2(0, 1.4)], 10)
	return b.to_mesh()


## The castle well: a round kerb with a rolled lip, an oak windlass under a little boarded roof, a hooped bucket.
static func well() -> ArrayMesh:
	var b := _new(7106)
	var m := mat(&"stone")
	b.turned(RUBBLE_ROUND, _at(Vector3.ZERO), [Vector2(0.95, 0), Vector2(0.92, 0.72)], 36)
	b.turned(m, _at(Vector3.ZERO), [Vector2(1.08, 0), Vector2(1.06, 0.1), Vector2(0.95, 0.14)], 36)
	b.turned(m, _at(Vector3.ZERO), [Vector2(0.92, 0.70), Vector2(1.03, 0.74), Vector2(1.05, 0.81), Vector2(1.01, 0.88), Vector2(0.72, 0.89), Vector2(0.68, 0.84), Vector2(0.68, 0.2)], 36)
	b.turned(mat(&"water"), _at(Vector3.ZERO), [Vector2(0.69, 0.32), Vector2(0, 0.321)], 24)
	for s: float in [-1.0, 1.0]:
		C.wood(b, Vector3(s * 0.9, 1.5, 0), Vector3(0.17, 1.35, 0.19), Basis.IDENTITY, true)
		C.wood(b, Vector3(s * 0.9, 2.2, 0), Vector3(0.14, 0.13, 1.2), Basis.IDENTITY, true)
		C.iron(b, Vector3(s * 0.9, 0.95, 0), Vector3(0.19, 0.1, 0.21))
		for z: float in [-1.0, 1.0]:
			C.wood(b, Vector3(s * 0.9, 2.02, z * 0.24), Vector3(0.09, 0.5, 0.09), Basis(Vector3.RIGHT, z * 0.8))
			for k in 5:   # the roof's boards, each lapping the one below
				var f := (k + 0.5) / 5.0
				if s > 0.0:
					C.wood(b, Vector3(0, 2.86 - 0.62 * f, z * (0.04 + 0.70 * f)), Vector3(2.3, 0.035, 0.24), Basis(Vector3.RIGHT, z * 0.62))
		C.wood(b, Vector3(s * 0.9, 2.55, 0), Vector3(0.1, 0.6, 0.12), Basis.IDENTITY, true)
	C.wood(b, Vector3(0, 2.9, 0), Vector3(2.36, 0.09, 0.12), Basis.IDENTITY, true)
	var along := Basis(Vector3.BACK, PI * 0.5)
	for k in 2:
		C.wood(b, Vector3(0, 1.72, 0), Vector3(1.66, 0.19, 0.19), Basis(Vector3.RIGHT, PI * 0.25 * k))
	for k in 9:
		b.turned(mat(&"rope"), _at(Vector3(0.22 - 0.045 * k, 1.72, 0), along), [Vector2(0.12, -0.022), Vector2(0.15, 0), Vector2(0.12, 0.022)], 12)
	b.roll(mat(&"rope"), Vector3(0.02, 1.7, 0.14), Vector3(0.02, 1.22, 0.14), 0.02)
	C.iron(b, Vector3(1.08, 1.72, 0), Vector3(0.24, 0.045, 0.045))
	C.iron(b, Vector3(1.19, 1.58, 0), Vector3(0.045, 0.32, 0.045))
	C.iron(b, Vector3(1.3, 1.44, 0), Vector3(0.26, 0.05, 0.05))
	b.turned(b.material(&"iron"), _at(Vector3(0.02, 0.86, 0.14)), [Vector2(0.145, 0.05), Vector2(0.15, 0.09)], 16)
	for k in 12:
		var a := TAU * k / 12.0
		C.wood(b, Vector3(0.02 + cos(a) * 0.135, 1.0, 0.14 + sin(a) * 0.135), Vector3(0.022, 0.3, 0.072), Basis(Vector3.UP, -a))
	for y: float in [0.92, 1.08]:
		for k in 16:
			var a := TAU * k / 16.0
			C.iron(b, Vector3(0.02 + cos(a) * 0.15, y, 0.14 + sin(a) * 0.15), Vector3(0.01, 0.03, 0.062), Basis(Vector3.UP, -a))
	_hoop(b, b.material(&"iron"), _at(Vector3(0.02, 1.13, 0.14)), 0.14, 0.009, 0, PI, 12)
	return b.to_mesh()


## An iron fire basket on a tall stem with three horned feet, full of coals.
static func fire_basket() -> ArrayMesh:
	var b := _new(7107)
	var n := 8
	for k in 3:
		var d := Vector3.BACK.rotated(Vector3.UP, TAU * k / 3.0)
		var side := d.cross(Vector3.UP)
		var last := Vector3(0, 0.5, 0)
		for j in range(1, 8):
			var f := j / 7.0
			var p := d * 0.42 * f + Vector3(0, 0.5 * pow(1.0 - f, 1.6) + 0.02, 0)
			C._bar(b, last, p, side, 0.045, 0.045)
			last = p
		C._curl(b, last + Vector3(0, 0.06, 0), d, Vector3.UP, 0.06, -PI * 0.5, PI * 1.5, 0.03, 0.045, side)
	C.iron(b, Vector3(0, 0.82, 0), Vector3(0.055, 0.72, 0.055))
	C.iron(b, Vector3(0, 0.8, 0), Vector3(0.10, 0.10, 0.10), Basis(Vector3.UP, PI * 0.25))
	C.iron(b, Vector3(0, 1.17, 0), Vector3(0.30, 0.03, 0.30))
	C.iron(b, Vector3(0, 1.17, 0), Vector3(0.30, 0.031, 0.30), Basis(Vector3.UP, PI * 0.25))
	for k in n:
		var d := Vector3.BACK.rotated(Vector3.UP, TAU * k / n)
		var side := d.cross(Vector3.UP)
		C._bar(b, d * 0.15 + Vector3(0, 1.17, 0), d * 0.23 + Vector3(0, 1.32, 0), side, 0.03, 0.022)
		C._bar(b, d * 0.23 + Vector3(0, 1.32, 0), d * 0.26 + Vector3(0, 1.62, 0), side, 0.03, 0.022)
		C._curl(b, d * 0.31 + Vector3(0, 1.62, 0), d, Vector3.UP, 0.05, PI, -PI * 1.4, 0.024, 0.022, side)
	for y: Array in [[1.35, 0.24], [1.55, 0.262]]:
		for k in 24:
			var a := TAU * k / 24.0
			C.iron(b, Vector3(cos(a) * float(y[1]), y[0], sin(a) * float(y[1])), Vector3(0.012, 0.045, 0.072), Basis(Vector3.UP, -a))
	for k in 46:   # charcoal, red in the cracks between the black
		var a := b.rng.randf() * TAU
		var r := sqrt(b.rng.randf()) * 0.18
		var hot := k % 3 == 0
		b.block(mat(&"ember") if hot else mat(&"coal"), Vector3(cos(a) * r, 1.21 + 0.0045 * k + (0.0 if hot else 0.012), sin(a) * r), Vector3(0.075, 0.06, 0.06) * b.rng.randf_range(0.8, 1.3),
				Basis(Vector3(1, 1, 0).normalized(), a) * Basis(Vector3.UP, r * 20.0), 0.012)
	return b.to_mesh()


## An iron grille gate for a strongroom or a tomb: bars, C-scrolls clasped back to back, the rose at its head, a lock.
static func grille(w := 1.3, h := 2.3) -> ArrayMesh:
	var b := _new(7108)
	var n := Vector3(0, 0, 1)
	var m := mat(&"stone")
	for s: float in [-1.0, 1.0]:
		b.block(m, Vector3(s * (w * 0.5 + 0.17), h * 0.5, 0), Vector3(0.28, h, 0.4), Basis.IDENTITY, 0.03)
	b.block(m, Vector3(0, h + 0.14, 0), Vector3(w + 0.8, 0.28, 0.44), Basis.IDENTITY, 0.03)
	zigzag(b, mat(&"pale"), Vector3(-w * 0.5 - 0.3, h + 0.14, 0.225), Vector3(w * 0.5 + 0.3, h + 0.14, 0.225), Vector3.UP, 0.13, 10, 0.017)
	var bars := 4
	for k in bars + 1:
		C.iron(b, Vector3((float(k) / bars - 0.5) * (w - 0.05), h * 0.5, 0), Vector3(0.036, h - 0.03, 0.036))
	for y: float in [0.05, 0.72, 1.4, h - 0.05]:
		C.iron(b, Vector3(0, y, 0), Vector3(w, 0.055, 0.045))
		for k in bars + 1:
			C.nail(b, Vector3((float(k) / bars - 0.5) * (w - 0.05), y, 0.022), n, 0.045)
	var bay := (w - 0.05) / bars
	for k in bars:
		var x := (float(k) + 0.5) / bars * (w - 0.05) - (w - 0.05) * 0.5
		for y: Array in [[0.385, 0.31], [1.06, 0.31], [1.825, 0.4]]:
			for s: float in [-1.0, 1.0]:
				var r := bay * 0.23
				for e: float in [-1.0, 1.0]:   # each scroll: a stem and a curl at either end
					var c := Vector3(x + s * r * 1.08, float(y[0]) + e * (float(y[1]) - r), 0)
					C._curl(b, c, Vector3(-s, 0, 0), Vector3(0, e, 0), r, 0.0, PI * 1.55, 0.02, 0.026, n)
				C._bar(b, Vector3(x + s * 0.014, float(y[0]) - float(y[1]) + r, 0), Vector3(x + s * 0.014, float(y[0]) + float(y[1]) - r, 0), n, 0.02, 0.026)
			C.iron(b, Vector3(x, y[0], 0), Vector3(0.062, 0.045, 0.04), Basis.IDENTITY, C.HI)
	C.lock_plate(b, Vector3(w * 0.5 - 0.17, 1.06, 0.03), n, 0.17)
	C.ring(b, Vector3(w * 0.5 - 0.17, 0.72, 0.03), n, 0.07)
	return b.to_mesh()


## A turret stair: wedge steps winding up round a stone newel.
static func turret_stair(steps := 13) -> ArrayMesh:
	var b := _new(7109)
	var m := mat(&"stone")
	var rise := 0.2
	var turn := TAU / 14.0
	b.turned(m, _at(Vector3.ZERO), [Vector2(0.17, 0), Vector2(0.17, steps * rise + 0.7), Vector2(0.22, steps * rise + 0.74), Vector2(0.22, steps * rise + 0.82), Vector2(0.16, steps * rise + 0.88), Vector2(0, steps * rise + 0.96)], 20)
	for k in steps:
		var a := -turn * k + 0.4
		var o := PackedVector2Array([Vector2.ZERO])
		for j in 6:
			o.append(Vector2.from_angle(a - (turn + 0.05) * j / 5.0) * 1.25)
		var xf := _at(Vector3(0, rise * k, 0), Basis(Vector3.RIGHT, Vector3.BACK, Vector3.UP))
		b.plate(m if k % 3 else mat(&"pale"), xf, o, rise - 0.004)
		b.roll(m, Vector3(cos(a) * 0.2, rise * (k + 0.9), sin(a) * 0.2), Vector3(cos(a) * 1.23, rise * (k + 0.9), sin(a) * 1.23), 0.022)
	return b.to_mesh()


# ---- the church (sheet 7) -------------------------------------------------------------------------

## A church doorway for a door w wide and h high: three stepped arches on columns, the cross carved over the door.
## Without `wall` it is a porch to set against one: its back at z = -0.36, the opening under its lintel left clear.
static func church_door(w := 1.6, h := 2.3, fine := 1.0, wall := true) -> ArrayMesh:
	var b := _new(7201, fine)
	var m := mat(&"stone")
	var pale := mat(&"pale")
	var half := w * 0.5
	var c := Vector3(0, h + 0.2, 0)
	b.block(m, Vector3(0, h + 0.1, -0.2), Vector3(w + 0.3, 0.2, 0.34), Basis.IDENTITY, 0.015)
	band(b, Vector3(-half, h + 0.1, -0.03), Vector3(half, h + 0.1, -0.03), 0.13, 1, pale)
	var o := PackedVector2Array()
	for k in 25:
		o.append(Vector2.from_angle(PI * k / 24.0) * (half + 0.02))
	b.plate(FIELD, _at(c + Vector3(0, 0, -0.32)), o, 0.2)
	var mid := c + Vector3(0, half * 0.44, -0.12)
	cross(b, pale, _at(mid), half * 0.72, 0.05)
	_hoop(b, pale, _at(mid + Vector3(0, 0, 0.02)), half * 0.43, 0.022)
	for s: float in [-1.0, 1.0]:
		rose(b, pale, _at(c + Vector3(s * half * 0.66, half * 0.27, -0.12)), half * 0.19)
	var r := half
	var z := 0.0
	for k in 3:
		b.ring([m, pale] if k != 1 else [m], c, r, r + 0.24, -0.36, z, roundi((11 + k * 4) * sqrt(half / 0.8)))
		match k:
			0:
				_hoop(b, pale, _at(c + Vector3(0, 0, z)), r + 0.07, 0.045, 0, PI, 32)
			1:
				zigzag_arch(b, pale, c + Vector3(0, 0, z + 0.005), r + 0.03, r + 0.21, roundi(16 * half / 0.8), 0.028)
			2:
				zigzag_arch(b, pale, c + Vector3(0, 0, z + 0.005), r + 0.02, r + 0.12, roundi(21 * half / 0.8), 0.02)
				zigzag_arch(b, pale, c + Vector3(0, 0, z + 0.005), r + 0.12, r + 0.22, roundi(21 * half / 0.8), 0.02)
		for s: float in [-1.0, 1.0]:
			b.block(m, Vector3(s * (r + 0.12), h * 0.5 + 0.1, (z - 0.12 - 0.36) * 0.5), Vector3(0.24, h + 0.2, z - 0.12 + 0.36), Basis.IDENTITY, 0.01)
			column(b, Vector3(s * (r + 0.115), 0.12, z - 0.10), 0.066, h + 0.08, [0, 1, 2][k], [0, 1, 2][k], pale if k == 1 else m)
			b.block(m, Vector3(s * (r + 0.12), 0.06, z - 0.16), Vector3(0.27, 0.12, 0.42), Basis.IDENTITY, 0.02)
		r += 0.24
		z += 0.17
	b.ring([m], c, r, r + 0.1, -0.36, z - 0.06, 25)
	if not wall:
		return b.to_mesh()
	b.spandrel(RUBBLE, c, r + 0.08, r + 0.45, c.y + r + 0.35, -0.36, z - 0.17)
	for s: float in [-1.0, 1.0]:
		b.block(RUBBLE, Vector3(s * (r + 0.225), c.y * 0.5, (z - 0.17 - 0.36) * 0.5), Vector3(0.45, c.y, z - 0.17 + 0.36), Basis.IDENTITY, 0.005)
	b.block(m, Vector3(0, c.y + r + 0.41, 0.04), Vector3(r * 2.0 + 1.0, 0.13, z + 0.5), Basis.IDENTITY, 0.03)
	return b.to_mesh()


## A round-headed church window, w by h of coloured glass in a stepped surround with little columns; its sill at y = 0.5.
static func church_window(w := 0.9, h := 2.4) -> ArrayMesh:
	var b := _new(7202)
	var m := mat(&"stone")
	var pale := mat(&"pale")
	var hw := w * 0.5
	var foot := Vector3(0, 0.5, -0.24)
	var c := Vector3(0, 0.5 + h - hw, 0)
	var s := b.st(STAINED)
	var o := [Vector2(-hw, 0), Vector2(hw, 0)]
	for k in 21:
		o.append(Vector2(cos(PI * k / 20.0) * hw, h - hw + sin(PI * k / 20.0) * hw))
	for k in range(1, o.size() - 1):
		for p: Vector2 in [o[0], o[k + 1], o[k]]:
			s.set_normal(Vector3(0, 0, 1))
			s.set_uv(p)
			s.set_uv2(Vector2(w, h))
			s.add_vertex(foot + Vector3(p.x, p.y, 0))
	b.ring([m, pale], c, hw, hw + 0.16, -0.3, -0.06, 11)
	b.ring([m], c, hw + 0.16, hw + 0.38, -0.3, 0.08, 15)
	zigzag_arch(b, pale, c + Vector3(0, 0, 0.085), hw + 0.19, hw + 0.35, 14, 0.022)
	b.ring([pale], c, hw + 0.38, hw + 0.45, -0.3, 0.14, 19)
	b.spandrel(RUBBLE, c, hw + 0.43, hw + 0.75, c.y + hw + 0.7, -0.3, 0.0)
	for e: float in [-1.0, 1.0]:
		b.block(m, Vector3(e * (hw + 0.08), (0.5 + c.y) * 0.5, -0.18), Vector3(0.16, c.y - 0.5, 0.24), Basis.IDENTITY, 0.01)
		b.block(m, Vector3(e * (hw + 0.29), (0.5 + c.y) * 0.5, -0.14), Vector3(0.27, c.y - 0.5, 0.32), Basis.IDENTITY, 0.01)
		column(b, Vector3(e * (hw + 0.24), 0.5, 0.03), 0.06, c.y - 0.5, 0, 2, pale)
		b.block(RUBBLE, Vector3(e * (hw + 0.59), c.y * 0.5, -0.15), Vector3(0.34, c.y, 0.3), Basis.IDENTITY, 0.005)
	b.block(RUBBLE, Vector3(0, 0.2, -0.15), Vector3(w + 0.86, 0.4, 0.3), Basis.IDENTITY, 0.005)
	b.block(m, Vector3(0, 0.44, -0.02), Vector3(w + 0.95, 0.13, 0.5), Basis.IDENTITY, 0.03)
	return b.to_mesh()


## The altar: a slab on a painted chest of stone with a carved arcade round it.
static func altar(l := 2.4, fine := 1.0, wax := true) -> ArrayMesh:
	var b := _new(7203, fine)
	var m := mat(&"stone")
	var pale := mat(&"pale")
	b.block(m, Vector3(0, 0.07, 0), Vector3(l + 0.3, 0.14, 1.3), Basis.IDENTITY, 0.03)
	b.block(FIELD, Vector3(0, 0.54, 0), Vector3(l - 0.14, 0.82, 0.86), Basis.IDENTITY, 0.005)
	arcade(b, Vector3(0, 0.14, 0.43), Basis.IDENTITY, l - 0.02, 0.78, 6, false, 2, pale)
	for s: float in [-1.0, 1.0]:
		arcade(b, Vector3(s * (l * 0.5 - 0.07), 0.14, 0), Basis(Vector3.UP, s * PI * 0.5), 0.9, 0.78, 2, false, 2, pale)
		for k in 3:
			rose(b, pale, _at(Vector3(s * (k + 0.5) * (l - 0.02) / 6.0, 0.6, 0.435)), 0.1)
	b.block(m, Vector3(0, 0.98, 0), Vector3(l + 0.12, 0.1, 1.12), Basis.IDENTITY, 0.02)
	b.block(m, Vector3(0, 1.08, 0), Vector3(l + 0.26, 0.12, 1.24), Basis.IDENTITY, 0.035)
	band(b, Vector3(-l * 0.5 - 0.08, 1.08, 0.61), Vector3(l * 0.5 + 0.08, 1.08, 0.61), 0.09, 0, pale)
	var y := 1.14
	b.block(LINEN, Vector3(0, y + 0.008, 0), Vector3(l * 0.62, 0.016, 1.27), Basis.IDENTITY, 0.004)
	b.block(LINEN, Vector3(0, y - 0.17, 0.643), Vector3(l * 0.62, 0.37, 0.016), Basis.IDENTITY, 0.004)
	b.block(mat(&"red"), Vector3(0, y - 0.29, 0.653), Vector3(l * 0.62, 0.045, 0.01), Basis.IDENTITY, 0.002)
	for k in 3:
		cross(b, mat(&"red"), _at(Vector3((k - 1) * l * 0.2, y - 0.14, 0.652)), 0.15, 0.004)
	var g := mat(&"gilt")
	b.turned(g, _at(Vector3(0, y + 0.015, -0.2)), [Vector2(0.15, 0), Vector2(0.13, 0.03), Vector2(0.045, 0.07), Vector2(0.022, 0.12), Vector2(0.045, 0.165), Vector2(0.02, 0.2), Vector2(0.018, 0.34)])
	cross(b, g, _at(Vector3(0, y + 0.55, -0.215)), 0.44, 0.03)
	b.turned(mat(&"garnet"), _at(Vector3(0, y + 0.55, -0.187), Basis(Vector3.RIGHT, PI * 0.5)), [Vector2(0.04, 0), Vector2(0.03, 0.018), Vector2(0, 0.025)], 12)
	for s: float in [-1.0, 1.0]:
		_candlestick(b, Vector3(s * 0.55, y + 0.015, -0.1), 0.28 if wax else 0.0)
	return b.to_mesh()


static func _candlestick(b: Cut, at: Vector3, wax: float) -> void:
	b.turned(mat(&"gilt"), _at(at), [Vector2(0.09, 0), Vector2(0.075, 0.025), Vector2(0.022, 0.06), Vector2(0.02, 0.1), Vector2(0.042, 0.13), Vector2(0.02, 0.16), Vector2(0.02, 0.23), Vector2(0.065, 0.25), Vector2(0.068, 0.265), Vector2(0, 0.262)], 16)
	if wax > 0.0:
		_candle(b, at + Vector3(0, 0.26, 0), wax)


static func _candle(b: Cut, at: Vector3, h: float) -> void:
	b.turned(mat(&"wax"), _at(at), [Vector2(0.026, 0), Vector2(0.023, h), Vector2(0.012, h + 0.004), Vector2(0, h - 0.004)], 10)
	b.turned(b.material(&"flame"), _at(at + Vector3(0, h + 0.004, 0)), [Vector2(0, 0), Vector2(0.011, 0.014), Vector2(0.008, 0.035), Vector2(0, 0.07)], 7)


## The font: a round tub ringed with crossed arches on five columns, under an oak lid with iron straps.
static func font(fine := 1.0) -> ArrayMesh:
	var b := _new(7204, fine)
	var m := mat(&"stone")
	var pale := mat(&"pale")
	b.block(m, Vector3(0, 0.08, 0), Vector3(1.3, 0.16, 1.3), Basis.IDENTITY, 0.03)
	b.block(m, Vector3(0, 0.2, 0), Vector3(1.06, 0.1, 1.06), Basis.IDENTITY, 0.03)
	b.turned(m, _at(Vector3(0, 0.25, 0)), [Vector2(0.24, 0), Vector2(0.2, 0.05), Vector2(0.2, 0.36), Vector2(0.26, 0.42)])
	for k in 4:
		column(b, Vector3(0.36, 0.25, 0).rotated(Vector3.UP, PI * 0.25 + PI * 0.5 * k), 0.06, 0.42, 1, 1, pale)
	b.turned(m, _at(Vector3(0, 0.67, 0)), [Vector2(0, 0), Vector2(0.44, 0), Vector2(0.52, 0.05), Vector2(0.52, 0.1), Vector2(0.49, 0.12), Vector2(0.49, 0.44), Vector2(0.54, 0.47), Vector2(0.55, 0.54), Vector2(0.44, 0.55), Vector2(0.44, 0.4)], 36)
	var n := 12
	for k in n:   # crossed arches bent round the tub
		var last := Vector3.ZERO
		for j in 15:
			var a := PI * j / 14.0
			var u := TAU * (k + cos(a)) / n
			var p := Vector3(sin(u) * (0.5 + 0.01 * (k % 2)), 0.87 + sin(a) * 0.23, cos(u) * (0.5 + 0.01 * (k % 2)))
			if j > 0:
				b.roll(pale, last, p, 0.018, 6)
			last = p
		var u2 := TAU * k / n
		b.roll(pale, Vector3(sin(u2) * 0.5, 0.79, cos(u2) * 0.5), Vector3(sin(u2) * 0.5, 0.88, cos(u2) * 0.5), 0.024)
	var y := 1.24
	for k in 24:   # planks along Z, their ends sawn to the round
		var x := (k - 11.5) * 0.043
		C.wood(b, Vector3(x, y, 0), Vector3(0.0432 if k % 4 else 0.041, 0.045, 2.0 * sqrt(0.29 - x * x)))
	for z: float in [-0.2, 0.2]:
		C.strap(b, Vector3(-0.42, y + 0.022, z), Vector3.RIGHT, Vector3.UP, 0.76, 0.05, 0.6)
	C.wood(b, Vector3(0, y + 0.06, 0), Vector3(0.18, 0.08, 0.18), Basis.IDENTITY, true)
	b.turned(b.material(&"iron"), _at(Vector3(0, y + 0.09, 0)), [Vector2(0.05, 0), Vector2(0.03, 0.03)], 12)
	_hoop(b, b.material(&"iron"), _at(Vector3(0, y + 0.18, 0)), 0.06, 0.012, 0, TAU, 16)
	return b.to_mesh()


## A knight's tomb: a carved chest under a coped slab with the cross, a sword and a shield in relief. Long side along X.
static func tomb(fine := 1.0) -> ArrayMesh:
	var b := _new(7205, fine)
	var m := mat(&"stone")
	var pale := mat(&"pale")
	b.block(m, Vector3(0, 0.08, 0), Vector3(2.5, 0.16, 1.16), Basis.IDENTITY, 0.035)
	b.block(m, Vector3(0, 0.44, 0), Vector3(2.1, 0.6, 0.76), Basis.IDENTITY, 0.01)
	arcade(b, Vector3(0, 0.16, 0.38), Basis.IDENTITY, 2.1, 0.55, 7, false, 0, pale)
	for s: float in [-1.0, 1.0]:
		rose(b, pale, _at(Vector3(s * 1.05, 0.45, 0), Basis(Vector3.UP, s * PI * 0.5)), 0.22)
	b.block(m, Vector3(0, 0.77, 0), Vector3(2.4, 0.1, 1.04), Basis.IDENTITY, 0.03)
	band(b, Vector3(-1.16, 0.77, 0.515), Vector3(1.16, 0.77, 0.515), 0.075, 1, pale)
	# The slab slopes up to a ridge down its length: two sides and two ends.
	var lo := Vector3(1.14, 0.82, 0.47)
	var hx := 0.9
	var hy := 1.02
	for s: float in [-1.0, 1.0]:
		b.q(m, Vector3(0, 1, s), Vector3(-lo.x, lo.y, s * lo.z), Vector3(lo.x, lo.y, s * lo.z), Vector3(hx, hy, 0), Vector3(-hx, hy, 0))
		b.q(m, Vector3(s, 1, 0), Vector3(s * lo.x, lo.y, lo.z), Vector3(s * lo.x, lo.y, -lo.z), Vector3(s * hx, hy, 0), Vector3(s * lo.x, lo.y, lo.z))
	b.roll(pale, Vector3(-hx, hy, 0), Vector3(hx, hy, 0), 0.032)
	var slope := atan2(hy - lo.y, lo.z)
	var up := Vector3(0, sin(slope), -cos(slope))   # up the front slope
	var out := Vector3(0, cos(slope), sin(slope))
	var face := Vector3(0, (lo.y + hy) * 0.5, lo.z * 0.5)
	var rot := Basis(Vector3.RIGHT, up, out)
	cross(b, pale, _at(face + Vector3(-0.75, 0, 0), rot * Basis(Vector3.BACK, PI * 0.5)), 0.36, 0.05)
	# The sword, its point to the foot of the tomb.
	var blade := PackedVector2Array([Vector2(-0.12, -0.05), Vector2(0.72, -0.035), Vector2(0.86, 0), Vector2(0.72, 0.035), Vector2(-0.12, 0.05)])
	b.plate(pale, _at(face + Vector3(-0.1, 0, 0), rot), blade, 0.045)
	b.block(pale, face + Vector3(-0.23, 0, 0) + out * 0.02, Vector3(0.06, 0.32, 0.08), rot, 0.012)
	b.roll(pale, face + Vector3(-0.25, 0, 0) + out * 0.025, face + Vector3(-0.40, 0, 0) + out * 0.025, 0.03)
	b.turned(pale, _at(face + Vector3(-0.43, 0, 0), Basis(Vector3.RIGHT, out, -up)), [Vector2(0.05, 0), Vector2(0.045, 0.035), Vector2(0, 0.045)], 14)
	return b.to_mesh()


## A gilt shrine shaped like a little church, for holy bones: enamel panels, arches, a crest and stones set along it.
static func shrine(fine := 1.0) -> ArrayMesh:
	var b := _new(7206, fine)
	var g := mat(&"gilt")
	var en := mat(&"enamel")
	C.wood(b, Vector3(0, 0.04, 0), Vector3(1.02, 0.08, 0.5), Basis.IDENTITY, true)
	for s: float in [-1.0, 1.0]:
		for z: float in [-1.0, 1.0]:
			b.block(g, Vector3(s * 0.44, 0.33, z * 0.18), Vector3(0.05, 0.5, 0.05), Basis.IDENTITY, 0.008)
			b.turned(g, _at(Vector3(s * 0.44, 0.58, z * 0.18)), [Vector2(0.02, 0), Vector2(0.035, 0.03), Vector2(0.02, 0.055), Vector2(0, 0.065)], 12)
	b.block(g, Vector3(0, 0.105, 0), Vector3(0.96, 0.05, 0.44), Basis.IDENTITY, 0.01)
	b.block(en, Vector3(0, 0.33, 0), Vector3(0.86, 0.42, 0.34), Basis.IDENTITY, 0.004)
	b.block(g, Vector3(0, 0.55, 0), Vector3(0.94, 0.04, 0.42), Basis.IDENTITY, 0.008)
	for z: float in [-1.0, 1.0]:
		arcade(b, Vector3(0, 0.13, z * 0.17), Basis(Vector3.UP, 0.0 if z > 0.0 else PI), 0.84, 0.4, 5, false, 0, g)
		for k in 5:
			var p := Vector3((k - 2) * 0.168, 0.3, z * 0.172)
			b.turned(mat(&"garnet") if k % 2 == 0 else mat(&"sapphire"), _at(p, Basis(Vector3.RIGHT, z * PI * 0.5)), [Vector2(0.026, 0), Vector2(0.02, 0.014), Vector2(0, 0.02)], 10)
			_hoop(b, g, _at(p), 0.032, 0.006, 0, TAU, 14)
		# The roof: gilt frame, enamel tiles with crosses.
		var ridge := Vector3(0, 0.83, 0)
		var eave := Vector3(0, 0.57, z * 0.2)
		var x := Vector3(0.45, 0, 0)
		b.q(en, Vector3(0, 1, z), eave - x, eave + x, ridge + x, ridge - x)
		var dn := (ridge - eave).normalized()
		var out := Vector3.RIGHT.cross(dn) * z
		out = out if out.y > 0.0 else -out
		var rot := Basis(dn.cross(out), dn, out)
		for k in 4:
			b.roll(g, eave + Vector3((k - 1.5) * 0.3, 0, 0), ridge + Vector3((k - 1.5) * 0.3, 0, 0), 0.014)
			if k < 3:
				cross(b, g, _at((eave + ridge) * 0.5 + Vector3((k - 1) * 0.3, 0, 0), rot), 0.17, 0.008)
		b.roll(g, eave - x, eave + x, 0.016)
	for s: float in [-1.0, 1.0]:
		b.q(g, Vector3(s, 0, 0), Vector3(s * 0.45, 0.57, 0.2), Vector3(s * 0.45, 0.57, -0.2), Vector3(s * 0.45, 0.83, 0), Vector3(s * 0.45, 0.57, 0.2))
		rose(b, g, _at(Vector3(s * 0.452, 0.655, 0), Basis(Vector3.UP, s * PI * 0.5)), 0.06)
		b.turned(g, _at(Vector3(s * 0.45, 0.83, 0)), [Vector2(0.018, 0), Vector2(0.03, 0.03), Vector2(0.04, 0.06), Vector2(0.025, 0.09), Vector2(0, 0.1)], 12)
	b.roll(g, Vector3(-0.45, 0.835, 0), Vector3(0.45, 0.835, 0), 0.018)
	for k in 11:   # the pierced crest
		_hoop(b, g, _at(Vector3((k - 5) * 0.075, 0.855, 0)), 0.032, 0.007, 0, PI, 8)
	return b.to_mesh()


## The reading desk: an oak box carved with arches, a sloping top under an open book, on a stone step.
static func lectern() -> ArrayMesh:
	var b := _new(7207)
	b.block(mat(&"stone"), Vector3(0, 0.06, 0), Vector3(0.95, 0.12, 0.85), Basis.IDENTITY, 0.025)
	for s: float in [-1.0, 1.0]:
		for z: float in [-1.0, 1.0]:
			C.wood(b, Vector3(s * 0.3, 0.64, z * 0.2), Vector3(0.09, 1.04, 0.09), Basis.IDENTITY, true)
	for z: float in [-1.0, 1.0]:
		C.wood(b, Vector3(0, 0.6, z * 0.2), Vector3(0.52, 0.9, 0.04))
		C.arcade(b, Vector3(0, 0.55, z * 0.221), Vector3(z, 0, 0), Vector3(0, 0, z), 0.48, 0.56, 3)
		C.wood(b, Vector3(0, 1.12 - z * 0.02, z * 0.2), Vector3(0.52, 0.2 - z * 0.08, 0.04))
		C.chevron(b, Vector3(0, 0.98, z * 0.221), Vector3(z, 0, 0), Vector3(0, 0, z), 0.48, 0.09, 6)
	for s: float in [-1.0, 1.0]:
		C.wood(b, Vector3(s * 0.3, 0.6, 0), Vector3(0.04, 0.9, 0.32))
		C.rose(b, Vector3(s * 0.321, 0.72, 0), Vector3(s, 0, 0), 0.12)
		C.wood(b, Vector3(s * 0.33, 1.2, 0), Vector3(0.04, 0.3, 0.42))
	C.wood(b, Vector3(0, 0.17, 0), Vector3(0.78, 0.09, 0.58), Basis.IDENTITY, true)
	var rot := Basis(Vector3.RIGHT, 0.55)
	var c := Vector3(0, 1.32, 0)
	C.wood(b, c, Vector3(0.86, 0.045, 0.62), rot)
	C.wood(b, c + rot * Vector3(0, 0.05, 0.29), Vector3(0.86, 0.07, 0.04), rot, true)
	for s: float in [-1.0, 1.0]:
		C.iron(b, c + rot * Vector3(s * 0.40, 0.026, -0.27), Vector3(0.09, 0.008, 0.1), rot)
		C.nail(b, c + rot * Vector3(s * 0.40, 0.03, -0.27), rot.y, 0.025)
	var at := c + rot * Vector3(0, 0.035, 0.02)
	b.block(mat(&"calf"), at, Vector3(0.64, 0.02, 0.44), rot, 0.004)
	for s: float in [-1.0, 1.0]:   # leaves bowed up from the spine
		var leaf := func(u: float, v: float) -> Vector3:
			var bow := 0.055 * sin(PI * pow(u, 0.6)) + 0.012
			return at + rot * Vector3(s * u * 0.30, bow, (v - 0.5) * 0.4)
		b.skin(mat(&"page"), 12, 1, leaf)
		for k in 9:
			var line := func(u: float, v: float) -> Vector3:
				var uu := 0.18 + (0.7 if (k * 3) % 4 else 0.45) * u
				return at + rot * Vector3(s * uu * 0.30, 0.055 * sin(PI * pow(uu, 0.6)) + 0.0135, -0.14 + 0.034 * k + 0.009 * v)
			b.skin(mat(&"ink"), 6, 1, line)
	b.block(mat(&"red"), at + rot * Vector3(0.0, 0.045, 0.24), Vector3(0.025, 0.004, 0.14), rot, 0.001)
	return b.to_mesh()


## A candle crown: an iron hoop pierced with arches, twelve candles, hung on three chains; its hoop at y = 0.
## `hang` is how long its chain is above the three; without `wax` whoever hangs it lights it, a candle every TAU / n at 0.21.
static func candle_crown(r := 0.75, up := 1.1, n := 12, hang := 0.44, wax := true) -> ArrayMesh:
	var b := _new(7208)
	var g := mat(&"gilt")
	var segs := 48
	for y: Array in [[0.0, 0.045], [0.17, 0.03]]:
		for k in segs:
			var a := TAU * k / segs
			C.iron(b, Vector3(cos(a) * r, y[0], sin(a) * r), Vector3(0.014, y[1], TAU * r / segs * 1.04), Basis(Vector3.UP, -a))
	var f := b.material(&"iron")
	for k in n:
		var a := TAU * k / n
		var d := Vector3(cos(a), 0, sin(a))
		var last := Vector3.ZERO
		for j in 9:   # an arch between every two candles
			var t := PI * j / 8.0
			var u := a + TAU / n * (0.5 - 0.5 * cos(t))
			var p := Vector3(cos(u) * r, 0.02 + 0.135 * sin(t), sin(u) * r)
			if j > 0:
				b.roll(f, last, p, 0.007, 5)
			last = p
		b.turned(g if k % 4 == 0 else f, _at(d * r), [Vector2(0, -0.09), Vector2(0.022, -0.06), Vector2(0.03, -0.02), Vector2(0.028, 0.17), Vector2(0.075, 0.2), Vector2(0.078, 0.215), Vector2(0, 0.21)], 14)
		if wax:
			_candle(b, d * r + Vector3(0, 0.21, 0), 0.13 + 0.025 * ((k * 5) % 4))
		if k % 2 == 0:
			C._bar(b, Vector3.ZERO, d * r, Vector3.UP, 0.035, 0.014)
	b.turned(g, _at(Vector3.ZERO), [Vector2(0, -0.13), Vector2(0.03, -0.1), Vector2(0.09, -0.04), Vector2(0.1, 0.02), Vector2(0.04, 0.06), Vector2(0.02, 0.1), Vector2(0, 0.11)], 18)
	var top := Vector3(0, up, 0)
	for k in 3:
		var a := TAU * k / 3.0 + PI / 6.0
		var from := Vector3(cos(a) * r, 0.17, sin(a) * r)
		_chain(b, from, top, 0.10 if hang < 1.0 else 0.15)
	b.turned(g, _at(top - Vector3(0, 0.06, 0)), [Vector2(0, 0), Vector2(0.05, 0.02), Vector2(0.06, 0.07), Vector2(0.03, 0.12), Vector2(0, 0.13)], 16)
	_chain(b, top + Vector3(0, 0.06, 0), top + Vector3(0, 0.06 + hang, 0), 0.10 if hang < 1.0 else 0.17)
	return b.to_mesh()


static func _chain(b: Cut, p: Vector3, q0: Vector3, pitch: float) -> void:
	var l := p.distance_to(q0)
	var n := maxi(1, roundi(l / pitch))
	var link := C._link_arrays(l / n, 0.009)
	var x := (q0 - p) / l
	var y := (Vector3.BACK if absf(x.z) < 0.9 else Vector3.RIGHT).cross(x).normalized()
	for k in n:
		b._push(&"iron", link, Transform3D(Basis(x, y, x.cross(y)) * Basis(Vector3.RIGHT, PI * 0.5 * (k % 2)), p.lerp(q0, (k + 0.5) / n)), Vector3.ONE, C.IRON, 0.0)


## A bronze bell hung in its oak frame, a rope on the wheel.
static func bell() -> ArrayMesh:
	var b := _new(7209)
	var br := mat(&"bronze")
	for s: float in [-1.0, 1.0]:
		C.wood(b, Vector3(s * 0.8, 0.09, 0), Vector3(0.2, 0.18, 1.5), Basis.IDENTITY, true)
		C.wood(b, Vector3(s * 0.8, 1.02, 0), Vector3(0.2, 1.7, 0.2))
		for z: float in [-1.0, 1.0]:
			C.wood(b, Vector3(s * 0.8, 0.62, z * 0.36), Vector3(0.14, 1.15, 0.14), Basis(Vector3.RIGHT, -z * 0.5))
			C.peg(b, Vector3(s * 0.905, 1.03, z * 0.13), Vector3(s, 0, 0), 0.035)
		C.iron(b, Vector3(s * 0.8, 1.92, 0), Vector3(0.24, 0.1, 0.24))
	C.wood(b, Vector3(0, 0.09, -0.62), Vector3(1.8, 0.16, 0.16), Basis.IDENTITY, true)
	C.wood(b, Vector3(0, 0.09, 0.62), Vector3(1.8, 0.16, 0.16), Basis.IDENTITY, true)
	C.wood(b, Vector3(0, 1.98, 0), Vector3(1.24, 0.24, 0.2), Basis.IDENTITY, true)
	C.iron(b, Vector3(0, 1.98, 0), Vector3(1.96, 0.06, 0.06))
	for s: float in [-0.13, 0.13]:
		C.iron(b, Vector3(s, 1.95, 0), Vector3(0.045, 0.34, 0.215))
	var y := 0.92
	b.turned(br, _at(Vector3(0, y, 0)), [Vector2(0.36, 0.02), Vector2(0.43, 0), Vector2(0.445, 0.03), Vector2(0.40, 0.1), Vector2(0.405, 0.115), Vector2(0.39, 0.13), Vector2(0.34, 0.25), Vector2(0.295, 0.42), Vector2(0.272, 0.6), Vector2(0.282, 0.612),
			Vector2(0.28, 0.63), Vector2(0.266, 0.64), Vector2(0.258, 0.72), Vector2(0.268, 0.73), Vector2(0.262, 0.748), Vector2(0.21, 0.80), Vector2(0.1, 0.835), Vector2(0.09, 0.90), Vector2(0, 0.9)], 40)
	b.turned(mat(&"black"), _at(Vector3(0, y, 0), Basis(Vector3.RIGHT, PI)), [Vector2(0.37, -0.02), Vector2(0, -0.06)], 24)
	for k in 14:   # the zigzag cast round its shoulder
		var a := TAU * k / 14.0
		var e := TAU * (k + 0.5) / 14.0
		var f := TAU * (k + 1) / 14.0
		b.rolls(br, [Vector3(sin(a) * 0.274, y + 0.645, cos(a) * 0.274), Vector3(sin(e) * 0.268, y + 0.715, cos(e) * 0.268), Vector3(sin(f) * 0.274, y + 0.645, cos(f) * 0.274)], 0.006, 5)
	cross(b, br, _at(Vector3(0, y + 0.40, 0.294), Basis(Vector3.RIGHT, -0.16)), 0.17, 0.015)
	b.roll(b.material(&"iron"), Vector3(0, y + 0.3, 0), Vector3(0, y - 0.06, 0), 0.022)
	b.turned(b.material(&"iron"), _at(Vector3(0, y - 0.1, 0)), [Vector2(0, -0.06), Vector2(0.05, -0.03), Vector2(0.06, 0.02), Vector2(0.03, 0.08), Vector2(0, 0.09)], 12)
	return b.to_mesh()


# ---- set into a building ---------------------------------------------------------------------------

## One column as a piece of its own.
static func column_piece(r: float, h: float, shaft: int, cap: int, fine := 0.6) -> ArrayMesh:
	var b := _new(7301, fine)
	column(b, Vector3.ZERO, r, h, shaft, cap)
	return b.to_mesh()


## The crossed arcade along the foot of a wall that faces +Z, its middle at 0: plinth, `n` bays, a moulding cut with billets.
static func wall_arcade(l: float, h: float, n: int) -> ArrayMesh:
	var b := _new(7302, 0.55)
	var m := mat(&"stone")
	b.block(m, Vector3(0, 0.07, 0.11), Vector3(l, 0.14, 0.26), Basis.IDENTITY, 0.02)
	b.block(m, Vector3(0, h - 0.06, 0.09), Vector3(l, 0.14, 0.24), Basis.IDENTITY, 0.02)
	band(b, Vector3(-l * 0.5, h - 0.06, 0.21), Vector3(l * 0.5, h - 0.06, 0.21), 0.11, 0, mat(&"pale"))
	arcade(b, Vector3(0, 0.14, 0), Basis.IDENTITY, l, h - 0.26, n, true, 1)
	return b.to_mesh()


## Two zigzags and a row of beads round a great arch of inner radius r, its middle at 0, standing out toward +Z.
static func arch_carving(r: float) -> ArrayMesh:
	var b := _new(7303, 0.6)
	var pale := mat(&"pale")
	zigzag_arch(b, pale, Vector3(0, 0, 0.03), r + 0.52, r + 0.76, 30, 0.055)
	zigzag_arch(b, pale, Vector3(0, 0, 0.03), r + 0.72, r + 0.96, 30, 0.055)
	for k in 45:
		var a := PI * (k + 0.5) / 45.0
		b.turned(pale, _at(Vector3(cos(a), sin(a), 0) * (r + 0.23) + Vector3(0, 0, -0.1), Basis(Vector3.RIGHT, PI * 0.5)), [Vector2(0.09, 0), Vector2(0.075, 0.05), Vector2(0, 0.08)], 8)
	return b.to_mesh()


## The surround of a round-headed window w by h on a wall that faces +Z: the middle of the opening's foot at 0.
static func window_frame(w: float, h: float) -> ArrayMesh:
	var b := _new(7304, 0.6)
	var m := mat(&"stone")
	var pale := mat(&"pale")
	var hw := w * 0.5
	var c := Vector3(0, h - hw, 0)
	b.ring([m, pale], c, hw, hw + 0.13, 0.0, 0.1, 13)
	b.ring([m], c, hw + 0.13, hw + 0.37, 0.0, 0.2, 17)
	zigzag_arch(b, pale, c + Vector3(0, 0, 0.205), hw + 0.16, hw + 0.34, 15, 0.024)
	b.ring([pale], c, hw + 0.37, hw + 0.45, 0.0, 0.27, 21)
	for e: float in [-1.0, 1.0]:
		b.block(m, Vector3(e * (hw + 0.065), c.y * 0.5, 0.05), Vector3(0.13, c.y, 0.1), Basis.IDENTITY, 0.01)
		b.block(m, Vector3(e * (hw + 0.26), c.y * 0.5, 0.04), Vector3(0.28, c.y, 0.08), Basis.IDENTITY, 0.01)
		column(b, Vector3(e * (hw + 0.25), 0, 0.17), 0.075, c.y, 1, 2, pale)
	b.block(m, Vector3(0, -0.08, 0.15), Vector3(w + 1.0, 0.16, 0.34), Basis.IDENTITY, 0.03)
	return b.to_mesh()


## The frame of a square doorway seen from inside: a column each side and a lintel cut with stars. w by h is the opening.
static func door_surround(w: float, h: float) -> ArrayMesh:
	var b := _new(7305, 0.6)
	var m := mat(&"stone")
	var pale := mat(&"pale")
	for e: float in [-1.0, 1.0]:
		b.block(m, Vector3(e * (w * 0.5 + 0.2), h * 0.5, 0.04), Vector3(0.4, h, 0.08), Basis.IDENTITY, 0.01)
		column(b, Vector3(e * (w * 0.5 + 0.2), 0, 0.2), 0.105, h, 2, 1, pale)
	for e: float in [-1.0, 1.0]:   # dressed stone down the thickness of the wall (1 m), and over your head
		for k in 7:
			b.block(m if k % 2 else pale, Vector3(e * (w * 0.5 - 0.02), h * (k + 0.5) / 7.0, -0.5), Vector3(0.06, h / 7.0 - 0.008, 1.02), Basis.IDENTITY, 0.012)
	b.block(m, Vector3(0, h - 0.02, -0.5), Vector3(w, 0.06, 1.02), Basis.IDENTITY, 0.012)
	b.block(m, Vector3(0, h + 0.17, 0.17), Vector3(w + 0.96, 0.34, 0.36), Basis.IDENTITY, 0.02)
	band(b, Vector3(-w * 0.5 - 0.4, h + 0.17, 0.355), Vector3(w * 0.5 + 0.4, h + 0.17, 0.355), 0.22, 1, pale)
	b.block(m, Vector3(0, h + 0.39, 0.2), Vector3(w + 1.1, 0.1, 0.46), Basis.IDENTITY, 0.02)
	return b.to_mesh()


## A carved stone table for a shrine: a slab 1.1 m up on four twisted columns round a block.
static func shrine_stand() -> ArrayMesh:
	var b := _new(7306, 0.7)
	var m := mat(&"stone")
	b.block(m, Vector3(0, 0.08, 0), Vector3(1.4, 0.16, 0.86), Basis.IDENTITY, 0.03)
	b.block(FIELD, Vector3(0, 0.55, 0), Vector3(0.9, 0.8, 0.4), Basis.IDENTITY, 0.01)
	for x: float in [-1.0, 1.0]:
		for z: float in [-1.0, 1.0]:
			column(b, Vector3(x * 0.52, 0.16, z * 0.27), 0.07, 0.8, 1, 2, mat(&"pale"))
	for z: float in [-1.0, 1.0]:
		cross(b, mat(&"pale"), _at(Vector3(0, 0.55, z * 0.2), Basis(Vector3.UP, 0.0 if z > 0.0 else PI)), 0.5, 0.04)
	b.block(m, Vector3(0, 1.03, 0), Vector3(1.4, 0.14, 0.86), Basis.IDENTITY, 0.03)
	band(b, Vector3(-0.66, 1.03, 0.425), Vector3(0.66, 1.03, 0.425), 0.09, 0, mat(&"pale"))
	return b.to_mesh()
