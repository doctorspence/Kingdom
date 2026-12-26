extends RefCounted
## Hay, the way it was kept before balers: trusses (soft rectangular bundles bound with two twists of
## straw rope), loose heaps and haycocks. Every shape is lumpy, the rope sits in a groove it has pulled
## into the hay, and single stalks stick out all over so the outline is never a clean edge.
## Meters, +Y up. Textures: painter.gd "hay" (strands along U) and "hay_end" (cut stalk ends).

const HK := preload("res://assets/hideout/Materials/kit.gd")
const K := preload("res://assets/outpost/materials/outpost_kit.gd")

## Half size of one truss: 58 cm wide, 42 cm high, 94 cm long (long axis = Z).
const HALF := Vector3(0.29, 0.21, 0.47)
const ROUND := 0.09  # corner radius
const TIES := [-0.23, 0.23]  # where the two ropes go round (z)


static func body() -> StandardMaterial3D:
	return K.painted("hay_body", "hay", 0.6, {"normal": 1.4, "rough": 1.0, "spec": 0.05, "tint": Color(0.9, 0.86, 0.76)})


static func ends() -> StandardMaterial3D:
	return K.painted("hay_ends", "hay_end", 0.4, {"rough": 1.0, "spec": 0.03, "tint": Color(0.96, 0.92, 0.82)})


## Loose stalks: flat blades seen from both sides. kind 0 pale, 1 brown.
static func stalk(kind: int) -> StandardMaterial3D:
	var m := K.painted("hay_stalk_%d" % kind, "hay", 0.6, {"rough": 1.0, "spec": 0.05, "tint": [Color(1.12, 1.05, 0.88), Color(0.78, 0.7, 0.55)][kind]})
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	return m


static func twine() -> StandardMaterial3D:
	return K.painted("hay_twine", "rope", 1.0, {"rough": 1.0, "spec": 0.08, "uv": Vector2(5.0, 1.0), "tint": Color(0.4, 0.33, 0.24)})


static func _noise(seed_: int, freq: float) -> FastNoiseLite:
	var n := FastNoiseLite.new()
	n.seed = seed_
	n.frequency = freq
	n.fractal_octaves = 2
	return n


## A tapered blade from `base` to `tip`.
static func blade(b: HK.MB, m: Material, base: Vector3, tip: Vector3, width: float, n: Vector3) -> void:
	var side := (tip - base).cross(n)
	if side.length_squared() < 1e-9:
		side = (tip - base).cross(Vector3.RIGHT)
	side = side.normalized() * width * 0.5
	var u := b.rng.randf() * 3.0
	var v := b.rng.randf() * 3.0
	b.tri(m, base - side, base + side, tip, n, Vector2(u, v), Vector2(u, v + width), Vector2(u + base.distance_to(tip), v))


# ---------------------------------------------------------------- truss

## A point on the plain box surface pushed to the finished, soft, roped shape.
static func _soft(p: Vector3, noise: FastNoiseLite) -> Vector3:
	var inner := HALF - Vector3.ONE * ROUND
	var q := p.clamp(-inner, inner)
	var nrm := (p - q).normalized()
	var out := q + nrm * ROUND
	# The cut ends bulge a little past the ropes.
	out.z *= 1.0 + 0.07 * maxf(0.0, 1.0 - pow(out.x / HALF.x, 2.0) - pow(out.y / HALF.y, 2.0) * 0.6)
	# The sides and top belly out between the corners.
	out.x *= 1.0 + 0.07 * cos(clampf(out.y / HALF.y, -1.0, 1.0) * PI * 0.5)
	if out.y > 0.0:
		out.y *= 1.0 + 0.08 * cos(clampf(out.x / HALF.x, -1.0, 1.0) * PI * 0.5) - 0.06 * absf(out.z / HALF.z)
	# Each rope pulls a groove in.
	var pinch := 0.0
	for tz: float in TIES:
		pinch += exp(-pow((out.z - tz) / 0.04, 2.0))
	out.x *= 1.0 - 0.1 * pinch
	if out.y > 0.0:
		out.y *= 1.0 - 0.14 * pinch
	out += nrm * (noise.get_noise_3dv(out * 7.0) * 0.045 + noise.get_noise_3dv(out * 23.0 + Vector3(9, 3, 1)) * 0.018) * (1.0 - 0.7 * minf(pinch, 1.0))
	out.y = maxf(out.y, -HALF.y)
	return out


## One truss, its centre at xf.origin.
static func truss(b: HK.MB, xf: Transform3D, seed_: int) -> void:
	var noise := _noise(seed_, 1.0)
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_ * 7919 + 3
	b.push(xf)
	var uvo := Vector2(rng.randf(), rng.randf())
	# The six faces, each a grid over the plain box, softened.
	for axis in 3:
		var j := (axis + 1) % 3
		var k := (axis + 2) % 3
		var nj := maxi(6, int(HALF[j] * 2.0 / 0.055))
		var nk := maxi(6, int(HALF[k] * 2.0 / 0.055))
		var m := ends() if axis == 2 else body()
		for s: float in [-1.0, 1.0]:
			var pts := PackedVector3Array()
			var uvs := PackedVector2Array()
			for a in nk + 1:
				for c in nj + 1:
					var p := Vector3.ZERO
					p[axis] = s * HALF[axis]
					p[j] = lerpf(-HALF[j], HALF[j], float(c) / nj)
					p[k] = lerpf(-HALF[k], HALF[k], float(a) / nk)
					pts.append(_soft(p, noise))
					# U runs along the bundle (z) on the long faces, so the strands lie lengthwise.
					var uv := Vector2(p.x, p.y) if axis == 2 else Vector2(p.z, p.y if axis == 0 else p.x)
					uvs.append(uv + uvo)
			# Winding follows the grid, never the lumps: a lumpy triangle must not turn inside out.
			var tris: Array = []
			var nrm := PackedVector3Array()
			nrm.resize(pts.size())
			for a in nk:
				for c in nj:
					var i0 := a * (nj + 1) + c
					var i1 := i0 + 1
					var i2 := i0 + nj + 1
					var i3 := i2 + 1
					for t: Array in [[i0, i1, i3], [i0, i3, i2]]:
						if s < 0.0:
							t = [t[0], t[2], t[1]]
						tris.append(t)
						var g := (pts[t[1]] - pts[t[0]]).cross(pts[t[2]] - pts[t[0]])
						for v: int in t:
							nrm[v] += g
			for t: Array in tris:
				for v: int in [t[0], t[2], t[1]]:
					b._put(m, pts[v], nrm[v].normalized(), uvs[v])
	# Two twists of straw rope, lying in their grooves, and a knot with short tails on top.
	var rope := twine()
	for tz: float in TIES:
		var ring: Array = []
		var corners := [Vector2(-HALF.x, -HALF.y), Vector2(-HALF.x, HALF.y), Vector2(HALF.x, HALF.y), Vector2(HALF.x, -HALF.y)]
		for e in 4:
			var from: Vector2 = corners[e]
			var to: Vector2 = corners[(e + 1) % 4]
			var steps := 8 if e % 2 == 0 else 10
			for i in steps:
				var c := from.lerp(to, float(i) / steps)
				var at := _soft(Vector3(c.x, c.y, tz), noise)
				ring.append(at + Vector3(at.x, at.y, 0).normalized() * 0.004)
		for i in ring.size():
			b.cyl(rope, ring[i], ring[(i + 1) % ring.size()], 0.014, 0.014, 4, 0.0, false)
		var top := _soft(Vector3(rng.randf_range(-0.1, 0.1), HALF.y, tz), noise) + Vector3(0, 0.012, 0)
		b.cyl(rope, top + Vector3(-0.016, 0, 0), top + Vector3(0.016, 0.004, 0), 0.02, 0.018, 5, 0.2)
		for s: float in [-1.0, 1.0]:
			b.cyl(rope, top, top + Vector3(s * rng.randf_range(0.03, 0.07), -0.012, rng.randf_range(-0.05, 0.05)), 0.008, 0.004, 4, 0.2, false)
	# Stalks: along the long faces mostly lying with the bundle, on the cut ends poking out.
	for i in 220:
		var pick := rng.randf()
		var axis := 0 if pick < 0.35 else (1 if pick < 0.68 else 2)
		var s := 1.0 if axis == 1 or rng.randf() < 0.5 else -1.0
		var p := Vector3(rng.randf_range(-HALF.x, HALF.x), rng.randf_range(-HALF.y, HALF.y), rng.randf_range(-HALF.z, HALF.z))
		p[axis] = s * HALF[axis]
		var inner := HALF - Vector3.ONE * ROUND
		var n := (p - p.clamp(-inner, inner)).normalized()
		var base := _soft(p, noise) - n * 0.006
		var tip: Vector3
		if axis == 2:
			var d := (n + Vector3(rng.randf_range(-0.6, 0.6), rng.randf_range(-0.6, 0.4), 0)).normalized()
			tip = base + d * rng.randf_range(0.03, 0.085)
		else:
			var along := Vector3(rng.randf_range(-0.55, 0.55), rng.randf_range(-0.55, 0.55), 1.0 if rng.randf() < 0.5 else -1.0)
			along = (along - n * along.dot(n)).normalized()
			tip = base + along * rng.randf_range(0.07, 0.17) + n * rng.randf_range(0.008, 0.045)
		tip.y = maxf(tip.y, -HALF.y + 0.004)
		blade(b, stalk(0 if rng.randf() < 0.65 else 1), base, tip, rng.randf_range(0.005, 0.009), n)
	b.pop()


## Stalks trodden and dropped on the ground round c, within radii.
static func litter(b: HK.MB, c: Vector3, radii: Vector2, count: int, seed_: int) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_
	for i in count:
		var a := rng.randf() * TAU
		var r := sqrt(rng.randf())
		var p := c + Vector3(cos(a) * radii.x * r, rng.randf_range(0.004, 0.035), sin(a) * radii.y * r)
		var d := Vector3(cos(rng.randf() * TAU), 0, sin(rng.randf() * TAU)).normalized()
		blade(b, stalk(0 if rng.randf() < 0.4 else 1), p, p + d * rng.randf_range(0.08, 0.2) + Vector3(0, rng.randf_range(-0.003, 0.03), 0), rng.randf_range(0.006, 0.011), Vector3.UP)


# ---------------------------------------------------------------- heaps and cocks

## A heap of loose hay with a round foot. profile: (radius, height) pairs from the foot to the crown, in
## units of 1; size scales them (x, z = radius, y = height). The foot goes `skirt` m into the ground so a
## heap on a slope never shows a gap. fall: how much the stalks hang (0 lie round, 1 comb straight down).
static func heap(b: HK.MB, c: Vector3, size: Vector3, profile: Array, seed_: int, stalks: int, fall := 0.4, skirt := 0.0) -> void:
	var noise := _noise(seed_, 1.0)
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_ * 104729 + 11
	var segs := 28
	var rows := 14
	var at := func(t: float, th: float) -> Vector3:
		var f := clampf(t, 0.0, 1.0) * (profile.size() - 1)
		var i := mini(int(f), profile.size() - 2)
		var pr: Vector2 = (profile[i] as Vector2).lerp(profile[i + 1], f - i)
		var p := Vector3(cos(th) * pr.x * size.x, pr.y * size.y, sin(th) * pr.x * size.z)
		var lump := noise.get_noise_3dv(p * 3.2) * 0.16 + noise.get_noise_3dv(p * 11.0) * 0.07
		p.x *= 1.0 + lump
		p.z *= 1.0 + lump
		p.y += lump * 0.12 * minf(t * 4.0, 1.0)
		return c + p
	var normal := func(t: float, th: float) -> Vector3:
		var tt := clampf(t, 0.02, 0.98)
		var n: Vector3 = (at.call(tt, th + 0.06) - at.call(tt, th - 0.06)).cross(at.call(tt + 0.02, th) - at.call(tt - 0.02, th))
		var out: Vector3 = at.call(tt, th) - c - Vector3(0, size.y * 0.3, 0)
		if n.length_squared() < 1e-12:
			return out.normalized()
		n = n.normalized()
		return n if n.dot(out) > 0.0 else -n
	var round_ := TAU * size.x
	for r in rows:
		var t0 := float(r) / rows
		var t1 := float(r + 1) / rows
		for s in segs:
			var a0 := TAU * s / segs
			var a1 := TAU * ((s + 1) % segs) / segs
			var u0 := float(s) / segs * round_
			var u1 := float(s + 1) / segs * round_
			var q := [[t0, a0, u0], [t0, a1, u1], [t1, a1, u1], [t1, a0, u0]]
			for tri: Array in [[0, 1, 2], [0, 2, 3]]:
				var v: Array = []
				var n: Array = []
				var uv: Array = []
				for i: int in tri:
					v.append(at.call(q[i][0], q[i][1]))
					n.append(normal.call(q[i][0], q[i][1]))
					# U down the slope: the strands hang.
					uv.append(Vector2(q[i][0] * size.y * 1.4, q[i][2]))
				b.tri_smooth(body(), v[0], v[1], v[2], n[0], n[1], n[2], uv[0], uv[1], uv[2])
	if skirt > 0.0:
		for s in segs:
			var p0: Vector3 = at.call(0.0, TAU * s / segs)
			var p1: Vector3 = at.call(0.0, TAU * ((s + 1) % segs) / segs)
			var down := Vector3(0, skirt, 0)
			var out := (p0 + p1) * 0.5 - c
			b.tri(body(), p0, p1, p1 - down, out, Vector2(0, p0.x), Vector2(0, p1.x), Vector2(skirt, p1.x))
			b.tri(body(), p0, p1 - down, p0 - down, out, Vector2(0, p0.x), Vector2(skirt, p1.x), Vector2(skirt, p0.x))
	for i in stalks:
		var t := rng.randf() * rng.randf() if rng.randf() < 0.35 else rng.randf()
		var th := rng.randf() * TAU
		var n: Vector3 = normal.call(t, th)
		var base: Vector3 = at.call(t, th) - n * 0.008
		var round_dir := Vector3(-sin(th), 0, cos(th)) * (1.0 if rng.randf() < 0.5 else -1.0)
		var down_dir: Vector3 = (at.call(t - 0.05, th) - at.call(t + 0.05, th))
		if down_dir.length_squared() < 1e-9:
			down_dir = Vector3.DOWN
		var d := (round_dir * (1.0 - fall) + down_dir.normalized() * fall + Vector3(rng.randf_range(-0.4, 0.4), rng.randf_range(-0.3, 0.3), rng.randf_range(-0.4, 0.4))).normalized()
		d = (d - n * d.dot(n)).normalized()
		var tip := base + d * rng.randf_range(0.07, 0.2) + n * rng.randf_range(0.01, 0.06)
		tip.y = maxf(tip.y, c.y + 0.004)
		blade(b, stalk(0 if rng.randf() < 0.6 else 1), base, tip, rng.randf_range(0.005, 0.01), n)
