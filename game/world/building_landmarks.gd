extends RefCounted
## The Tithelands' landmark buildings, built from the building kit (game/world/building_kit.gd):
## the stone tithe barn, the water mill and the round watchtower. Each keeps the footprint,
## doorways and walkable floors of the old blockout so gameplay is unchanged.

const BK := preload("res://game/world/building_kit.gd")
const Kit := preload("res://assets/hideout/Materials/kit.gd")
const SPIN := preload("res://game/world/spin.gd")


# ---------------------------------------------------------------- shared pieces

## Six faces of an eight-corner block (corner index bits: 1 = x/angle, 2 = y, 4 = z/radius).
static func block8(c: BK.Ctx, mat: Material, cs: Array[Vector3]) -> void:
	var cen := Vector3.ZERO
	for p in cs:
		cen += p
	cen /= 8.0
	for axis: int in [1, 2, 4]:
		var others: Array[int] = []
		for b: int in [1, 2, 4]:
			if b != axis:
				others.append(b)
		for s in 2:
			var base := axis if s == 1 else 0
			var idx := [base, base | others[0], base | others[0] | others[1], base | others[1]]
			var fc := (cs[idx[0]] + cs[idx[1]] + cs[idx[2]] + cs[idx[3]]) * 0.25
			c.mb.quad(mat, cs[idx[0]], cs[idx[1]], cs[idx[2]], cs[idx[3]], fc - cen)


## Ring-segment block between angles a0..a1, radii r0..r1, heights y0..y1 (p = (cos a, y, sin a) * r).
static func seg(c: BK.Ctx, mat: Material, a0: float, a1: float, r0: float, r1: float, y0: float, y1: float, jit := 0.0) -> void:
	var cs: Array[Vector3] = []
	for i in 8:
		var a := a1 if (i & 1) else a0
		var y := y1 if (i & 2) else y0
		var r := r1 if (i & 4) else r0
		var p := Vector3(cos(a) * r, y, sin(a) * r)
		if jit > 0.0:
			p += Vector3(c.rng.randf_range(-jit, jit), c.rng.randf_range(-jit, jit), c.rng.randf_range(-jit, jit))
		cs.append(p)
	block8(c, mat, cs)


## Free angle spans in [A0, A0 + TAU) for a course, minus holes Vector4(a0, a1, y0, y1).
const A0 := -PI * 0.75


static func _free_angles(ya: float, yb: float, holes: Array, jag: float, rng: RandomNumberGenerator) -> Array:
	var spans: Array = [Vector2(A0, A0 + TAU)]
	for h: Vector4 in holes:
		if h.z >= yb - 0.01 or h.w <= ya + 0.01:
			continue
		var j0 := 0.0
		var j1 := 0.0
		if jag > 0.0 and h.y - h.x > 0.3 and h.z > 3.0:
			j0 = rng.randf_range(-jag, jag)
			j1 = rng.randf_range(-jag, jag)
		var next: Array = []
		for s: Vector2 in spans:
			var x0 := h.x + j0
			var x1 := h.y + j1
			if x1 <= s.x or x0 >= s.y:
				next.append(s)
				continue
			if x0 > s.x + 0.02:
				next.append(Vector2(s.x, x0))
			if x1 < s.y - 0.02:
				next.append(Vector2(x1, s.y))
		spans = next
	return spans


## Round wall of dressed blocks. batter: extra outer radius per meter below batter_top.
static func ring_wall(c: BK.Ctx, r0: float, r1: float, y0: float, y1: float, holes: Array = [], jag := 0.0,
		batter := 0.0, batter_top := 0.0, course := Vector2(0.27, 0.36), cols := true) -> void:
	var y := y0
	var row := 0
	while y < y1 - 0.03:
		var h := c.rng.randf_range(course.x, course.y)
		for hl: Vector4 in holes:
			for e: float in [hl.z, hl.w]:
				if e > y + 0.08 and e < y + h:
					h = e - y
		if y1 - (y + h) < 0.1:
			h = y1 - y
		var ro := r1 + maxf(0.0, batter_top - (y + h * 0.5)) * batter
		for sp: Vector2 in _free_angles(y, y + h, holes, jag, c.rng):
			# mortar core in pieces that follow the curve
			var n := int(ceil((sp.y - sp.x) / 0.35))
			for k in n:
				var a := sp.x + (sp.y - sp.x) * k / n
				var b := sp.x + (sp.y - sp.x) * (k + 1) / n
				seg(c, c.m.mortar, a, b, r0 + 0.05, ro - 0.05, y, y + h)
			var a := sp.x
			var first := true
			while a < sp.y - 0.01:
				var ln := c.rng.randf_range(0.42, 0.78)
				if first and row % 2 == 1:
					ln *= 0.55
				var da := minf(ln / ro, sp.y - a)
				if sp.y - (a + da) < 0.22 / ro:
					da = sp.y - a
				var out := c.rng.randf_range(-0.01, 0.03)
				seg(c, c.stone(), a + 0.006, a + da - 0.006, r0 - 0.01, ro + out, y + 0.012, y + h - 0.012, 0.018)
				a += da
				first = false
		y += h
		row += 1
	if not cols:
		return
	var ys: Array[float] = [y0, y1]
	for hl: Vector4 in holes:
		for e: float in [hl.z, hl.w]:
			if e > y0 and e < y1:
				ys.append(e)
	ys.sort()
	for i in ys.size() - 1:
		if ys[i + 1] - ys[i] < 0.05:
			continue
		for sp: Vector2 in _free_angles(ys[i], ys[i + 1], holes, 0.0, c.rng):
			var n := int(ceil((sp.y - sp.x) / 0.4))
			for k in n:
				var a := sp.x + (sp.y - sp.x) * (k + 0.5) / n
				var w := (sp.y - sp.x) / n * (r0 + r1) * 0.5 + 0.08
				c.col(Vector3(cos(a), 0, sin(a)) * (r0 + r1) * 0.5 + Vector3(0, (ys[i] + ys[i + 1]) * 0.5, 0),
					Vector3(r1 - r0, ys[i + 1] - ys[i], w), Basis(Vector3.UP, -a))


## Plank door leaf in the current frame: hinge at the origin, leaf along +x, w by hh, studded.
static func door_leaf(c: BK.Ctx, w: float, hh: float, studs := false) -> void:
	var n := maxi(3, roundi(w / 0.26))
	for i in n:
		var pw := w / n
		c.mb.box(c.m.planks, Vector3(pw * (i + 0.5), hh * 0.5 + c.rng.randf_range(-0.01, 0.01), 0), Vector3(pw - 0.012, hh, 0.08), Basis(), 0.006)
	for yy: float in [0.35, hh * 0.5, hh - 0.4]:
		c.mb.box(c.m.planks, Vector3(w * 0.5, yy, -0.07), Vector3(w - 0.1, 0.18, 0.06))
		c.mb.box(c.m.iron, Vector3(w * 0.42, yy, 0.05), Vector3(w * 0.84, 0.07, 0.015))
		if studs:
			var k := 0.15
			while k < w - 0.1:
				c.mb.box(c.m.iron, Vector3(k, yy + 0.16, 0.05), Vector3(0.05, 0.05, 0.03))
				k += 0.3
	BK.beam(c, c.m.planks, Vector3(0.1, 0.45, -0.07), Vector3(w - 0.1, hh * 0.5 - 0.1, -0.07), 0.05, 0.16, 0.0)
	BK.beam(c, c.m.planks, Vector3(0.1, hh * 0.5 + 0.1, -0.07), Vector3(w - 0.1, hh - 0.5, -0.07), 0.05, 0.16, 0.0)


## Stone-slate roof, ridge along x: boarded under, overlapping slates laid from the eave up, ridge tiles.
static func slate_roof(c: BK.Ctx, hx: float, hz: float, plate_y: float, pitch_deg: float, over := 0.45) -> float:
	var p := deg_to_rad(pitch_deg)
	var yr := plate_y + hz * tan(p)
	var S := (hz + over) / cos(p)
	var X := Vector3.RIGHT
	for sgn: float in [1.0, -1.0]:
		var down := Vector3(0, -sin(p), sgn * cos(p))
		var n := Vector3(0, cos(p), sgn * sin(p))
		var bas := Basis(X, n, X.cross(n))
		var R := Vector3(0, yr, 0)
		c.mb.box(c.m.planks_grey, R + down * (S * 0.5) + n * 0.06, Vector3(hx * 2.0, 0.12, S), bas)
		c.col(R + down * (S * 0.5) + n * 0.15, Vector3(hx * 2.0, 0.3, S), bas)
		var s := S
		var row := 0
		while s > 0.2:
			var ex := lerpf(0.2, 0.3, s / S)
			var x := -hx + (0.0 if row % 2 == 0 else -0.2)
			while x < hx - 0.02:
				var w := minf(c.rng.randf_range(0.26, 0.46), hx - x)
				var x0 := maxf(x, -hx)
				var lift := c.rng.randf_range(0.03, 0.05)
				var top := 0.125
				var sl := c.rng.randf_range(-0.03, 0.04)
				var ll := Vector3(x0 + 0.006, 0, 0) + R + down * (s + sl) + n * (top + lift)
				var lr := Vector3(x + w - 0.006, 0, 0) + R + down * (s + sl + c.rng.randf_range(-0.02, 0.02)) + n * (top + lift + c.rng.randf_range(-0.01, 0.01))
				var ul := Vector3(x0 + 0.006, 0, 0) + R + down * (s - 0.5) + n * (top + 0.005)
				var ur := Vector3(x + w - 0.006, 0, 0) + R + down * (s - 0.5) + n * (top + 0.005)
				var mat: Material = c.m.slate if c.rng.randf() < 0.75 else c.m.slate_b
				c.mb.quad(mat, ll, lr, ur, ul, n)
				c.mb.quad(mat, ll, lr, lr - n * 0.03, ll - n * 0.03, down)
				x += w
			s -= ex
			row += 1
	var ry := yr + 0.2 / cos(p)
	var x := -hx
	while x < hx - 0.05:
		var l := minf(0.42, hx - x)
		c.mb.cyl(c.m.slate, Vector3(x + 0.01, ry, 0), Vector3(x + l - 0.01, ry, 0), 0.2, 0.19, 8, 0.03)
		x += l
	return ry + 0.2


## Stone gable wall a→b (centerline) with a triangle rising under the roof line and coping on top.
static func stone_gable(c: BK.Ctx, a: Vector2, b: Vector2, y0: float, plate: float, th: float, hz: float, pitch_deg: float, holes: Array = []) -> void:
	BK.rubble(c, a, b, y0, plate, th, holes)
	var tp := tan(deg_to_rad(pitch_deg))
	var L := BK._push_wall(c, a, b)
	var y := plate
	while true:
		var h := c.rng.randf_range(0.2, 0.3)
		var half := hz - (y + h - plate) / tp
		if half < 0.2:
			break
		var u := L * 0.5 - half
		var u1 := L * 0.5 + half
		c.mb.box(c.m.mortar, Vector3(L * 0.5, y + h * 0.5, 0), Vector3(half * 2.0, h, th * 0.84))
		while u < u1 - 0.04:
			var ln := minf(c.rng.randf_range(0.3, 0.7), u1 - u)
			if u1 - (u + ln) < 0.15:
				ln = u1 - u
			c.mb.box(c.stone(), Vector3(u + ln * 0.5, y + h * 0.5, c.rng.randf_range(-0.01, 0.015)), Vector3(ln - 0.03, h - 0.028, th + c.rng.randf_range(-0.02, 0.04)), Basis(), 0.02)
			u += ln
		y += h
	# coping along both rakes, kneelers at the feet, a finial at the apex
	var apex := Vector3(L * 0.5, plate + hz * tp + 0.05, 0)
	for e: float in [0.0, L]:
		var foot := Vector3(e, plate + (hz - L * 0.5) * tp + 0.05, 0)
		BK.beam(c, c.m.stone_q, foot, apex, th + 0.14, 0.7, 0.01)
		c.mb.box(c.m.stone_q, foot + Vector3(0.25 if e == 0.0 else -0.25, -0.25, 0), Vector3(0.7, 0.5, th + 0.16), Basis(), 0.02)
	c.mb.box(c.m.stone_q, apex + Vector3(0, 0.45, 0), Vector3(0.4, 0.5, 0.4), Basis(), 0.02)
	c.mb.pop()


# ---------------------------------------------------------------- tithe barn

## Long stone barn: buttressed walls with slits, stone gables with coping, slate roof, oak trusses,
## great double doors (one standing open) on the +z gable. Walls 9 x 15 m, drawn real-world size and scaled
## HOUSE_K (1.3, buildings are 1.3x, DESIGN.md 12.1) on the model's root, so the baked file is 1.3x.
const HOUSE_K := 1.3
static func tithe_barn(mats: Dictionary, seed_: int) -> Node3D:
	var c := BK.Ctx.new(seed_, mats)
	var hx := 7.5  # along world z (the barn's length), built with the ridge along local x
	var hz := 4.5
	var th := 0.7
	var plate := 4.4
	var pitch := 47.0
	c.mb.push(Transform3D(Basis(Vector3.UP, -PI * 0.5), Vector3.ZERO))  # local x -> +z
	var L := hz * 2.0 + th
	var door := Vector4(L * 0.5 - 2.0, L * 0.5 + 2.0, 0.0, 4.4)
	# long walls with slits and buttresses
	for sgn: float in [1.0, -1.0]:
		var a := Vector2(-hx + th * 0.5, hz) if sgn > 0 else Vector2(hx - th * 0.5, -hz)
		var b := Vector2(hx - th * 0.5, hz) if sgn > 0 else Vector2(-hx + th * 0.5, -hz)
		var Lw := a.distance_to(b)
		var slits: Array = []
		for k in 4:
			var u := Lw * (k + 0.5) / 4.0
			slits.append(Vector4(u - 0.1, u + 0.1, 1.7, 3.2))
		BK.rubble(c, a, b, -0.5, plate, th, slits, false)
		BK._push_wall(c, a, b)
		for s: Vector4 in slits:
			c.mb.box(mats.dark, Vector3((s.x + s.y) * 0.5, (s.z + s.w) * 0.5, -0.05), Vector3(0.22, s.w - s.z + 0.02, 0.06))
		for k in 3:
			_buttress(c, Lw * (k + 1) / 4.0, -0.5, 3.4, th * 0.5)
		c.mb.pop()
	stone_gable(c, Vector2(hx, hz + th * 0.5), Vector2(hx, -hz - th * 0.5), -0.5, plate, th, hz, pitch, [door])
	stone_gable(c, Vector2(-hx, -hz - th * 0.5), Vector2(-hx, hz + th * 0.5), -0.5, plate, th, hz, pitch, [Vector4(L * 0.5 - 0.12, L * 0.5 + 0.12, 5.0, 6.4)])
	# great doors
	BK._push_wall(c, Vector2(hx, hz + th * 0.5), Vector2(hx, -hz - th * 0.5))
	c.mb.box(mats.oak, Vector3(L * 0.5, 4.2, 0.05), Vector3(4.0, 0.4, th - 0.1), Basis(), 0.015)
	for e: float in [door.x + 0.13, door.y - 0.13]:
		c.mb.box(mats.oak, Vector3(e, 2.0, 0.1), Vector3(0.26, 4.0, 0.34), Basis(), 0.012)
	var lw := (4.0 - 0.52) * 0.5
	c.mb.push(Transform3D(Basis(), Vector3(door.x + 0.26, 0.02, 0.1)))
	door_leaf(c, lw, 3.95, true)
	c.col(Vector3(lw * 0.5, 2.0, 0), Vector3(lw, 4.0, 0.12))
	c.mb.pop()
	c.mb.push(Transform3D(Basis(Vector3.UP, PI + deg_to_rad(105)), Vector3(door.y - 0.26, 0.02, 0.2)))
	door_leaf(c, lw, 3.95, true)
	c.col(Vector3(lw * 0.5, 2.0, 0), Vector3(lw, 4.0, 0.12))
	c.mb.pop()
	c.mb.pop()
	# floor, trusses, roof
	c.mb.box(mats.mortar, Vector3(0, -0.05, 0), Vector3(hx * 2.0 - th, 0.2, hz * 2.0 - th))
	var tp := tan(deg_to_rad(pitch))
	var x := -hx + 2.5
	while x < hx - 1.5:
		var zi := hz - th * 0.5
		BK.beam(c, mats.oak, Vector3(x, plate - 0.15, -zi), Vector3(x, plate - 0.15, zi), 0.3, 0.36)
		var top := Vector3(x, plate + hz * tp - 0.25, 0)
		BK.beam(c, mats.oak, Vector3(x, plate, 0), top, 0.28, 0.26)
		for s: float in [-1.0, 1.0]:
			BK.beam(c, mats.oak, Vector3(x, plate + 0.05, s * (zi - 0.1)), top + Vector3(0, -0.05, s * 0.1), 0.26, 0.3)
			BK.beam(c, mats.oak, Vector3(x, plate + 0.2, s * 0.2), Vector3(x, plate + hz * tp * 0.5, s * hz * 0.5), 0.2, 0.18)
		x += 3.0
	slate_roof(c, hx, hz, plate + 0.05, pitch)
	# mounting stones and a trough by the door
	c.mb.box(mats.stone_q, Vector3(hx + 1.3, 0.15, -hz + 0.6), Vector3(1.0, 0.5, 0.7), Basis(Vector3.UP, 0.1), 0.04)
	c.mb.box(mats.stone_q, Vector3(hx + 1.0, 0.35, -hz + 0.55), Vector3(0.6, 0.45, 0.6), Basis(Vector3.UP, 0.05), 0.04)
	c.mb.pop()
	var root := BK.finish(c, "Building")
	root.scale = Vector3.ONE * HOUSE_K  # round 6: 1.3x like the outpost (the Tithelands is its only user)
	return root


## Stepped buttress against a wall (in the wall's frame: x along it, z out from face `face`).
static func _buttress(c: BK.Ctx, u: float, y0: float, y1: float, face: float) -> void:
	var y := y0
	var w := 0.85
	while y < y1:
		var h := minf(c.rng.randf_range(0.26, 0.36), y1 - y)
		var d := 0.95 if y < y1 * 0.55 else 0.6
		c.mb.box(c.m.mortar, Vector3(u, y + h * 0.5, face + d * 0.5 - 0.02), Vector3(w - 0.06, h, d - 0.06))
		var split := c.rng.randf_range(0.35, 0.6)
		for part in 2:
			var w0 := -w * 0.5 if part == 0 else -w * 0.5 + w * split
			var w1 := -w * 0.5 + w * split if part == 0 else w * 0.5
			c.mb.box(c.m.stone_q if part == 0 else c.stone(), Vector3(u + (w0 + w1) * 0.5, y + h * 0.5, face + d * 0.5), Vector3(w1 - w0 - 0.03, h - 0.025, d + c.rng.randf_range(-0.02, 0.03)), Basis(), 0.02)
		y += h
	# sloped weathering on the steps
	c.mb.box(c.m.stone_q, Vector3(u, y1 * 0.55 + 0.05, face + 0.78), Vector3(w + 0.04, 0.16, 0.5), Basis(Vector3.RIGHT, 0.55), 0.015)
	c.mb.box(c.m.stone_q, Vector3(u, y1 + 0.1, face + 0.3), Vector3(w + 0.04, 0.16, 0.7), Basis(Vector3.RIGHT, 0.6), 0.015)
	c.col(Vector3(u, (y0 + y1) * 0.5, face + 0.45), Vector3(w, y1 - y0, 0.9))


# ---------------------------------------------------------------- mill

## Water mill: stone ground floor, framed upper floor with a loft door and hoist beam, thatch,
## a turning wheel on +x in a stone wheel pit. The house is 7 x 7 m real-world size with a 1.1 x 2.0 m door
## on +z, built in a child "House" scaled HOUSE_K (1.3: doors 1.4 x 2.6 m like the outpost); the race (pit,
## sluice, tailrace, wheel) is NOT scaled: its stones are props and its place is fixed by the terrain cut in
## tithelands_land.gd. The wheel pit hangs on the house's wheel-side wall, so the race is laid out from
## pit_x = the scaled wall face (the Mill node sits 1.14 m further +z than before to keep the race where it was).
static func mill(mats: Dictionary, seed_: int) -> Node3D:
	var c := BK.Ctx.new(seed_, mats)
	var hx := 3.5
	var hz := 3.5
	var th := 0.6
	var stone_top := 3.0
	var plate := 5.9
	var pitch := 50.0
	var daub: Material = mats.daub_grey
	c.mb.push(Transform3D(Basis(Vector3.UP, -PI * 0.5), Vector3.ZERO))  # local x -> +z (front gable)
	var L := hz * 2.0 + th
	# ground floor in stone: door in the front gable, window at the back, axle through the -z side
	BK.rubble(c, Vector2(hx, hz + th * 0.5), Vector2(hx, -hz - th * 0.5), -0.6, stone_top, th, [Vector4(L * 0.5 - 0.55, L * 0.5 + 0.55, 0.1, 2.1)])
	BK.rubble(c, Vector2(hx - th * 0.5, -hz), Vector2(-hx + th * 0.5, -hz), -0.6, stone_top, th, [Vector4(hx - th * 0.5 - 0.3, hx - th * 0.5 + 0.3, 0.65, 1.35)], false)
	BK.rubble(c, Vector2(-hx, -hz - th * 0.5), Vector2(-hx, hz + th * 0.5), -0.6, stone_top, th, [Vector4(L * 0.5 - 0.4, L * 0.5 + 0.4, 1.3, 2.0)])
	BK.rubble(c, Vector2(-hx + th * 0.5, hz), Vector2(hx - th * 0.5, hz), -0.6, stone_top, th, [], false)
	BK._push_wall(c, Vector2(hx, hz + th * 0.5), Vector2(hx, -hz - th * 0.5))
	c.mb.box(mats.oak, Vector3(L * 0.5, 2.02, 0.05), Vector3(1.3, 0.26, th + 0.04), Basis(), 0.012)
	c.mb.push(Transform3D(Basis(Vector3.UP, deg_to_rad(-70)), Vector3(L * 0.5 - 0.53, 0.12, -0.15)))
	door_leaf(c, 1.05, 1.9)
	c.mb.pop()
	c.mb.pop()
	BK._push_wall(c, Vector2(-hx, -hz - th * 0.5), Vector2(-hx, hz + th * 0.5))
	c.mb.box(mats.dark, Vector3(L * 0.5, 1.65, -0.05), Vector3(0.82, 0.72, 0.06))
	c.mb.box(mats.stone_q, Vector3(L * 0.5, 1.22, 0.05), Vector3(1.1, 0.14, th + 0.12), Basis(), 0.015)
	c.mb.pop()
	c.mb.box(mats.planks, Vector3(0, 0.0, 0), Vector3(hx * 2.0 - th, 0.2, hz * 2.0 - th))
	c.col(Vector3(0, -0.3, 0), Vector3(hx * 2.0 - th, 0.6, hz * 2.0 - th))
	# floor joists showing between stone and frame, then the timber upper floor
	BK.frame_wall(c, Vector2(-hx, hz), Vector2(hx, hz), stone_top, plate, [Vector4(hx - 0.45, hx + 0.45, stone_top + 0.8, stone_top + 1.45)], daub)
	BK.frame_wall(c, Vector2(hx, hz), Vector2(hx, -hz), stone_top, plate, [Vector4(hz - 0.65, hz + 0.65, stone_top + 0.75, stone_top + 2.25)], daub, false, {})
	BK.frame_wall(c, Vector2(hx, -hz), Vector2(-hx, -hz), stone_top, plate, [], daub)
	BK.frame_wall(c, Vector2(-hx, -hz), Vector2(-hx, hz), stone_top, plate, [Vector4(hz - 0.4, hz + 0.4, stone_top + 0.85, stone_top + 1.5)], daub, false)
	BK.gable(c, hx, hz, plate, pitch, daub)
	BK.gable(c, -hx, hz, plate, pitch, daub)
	var top := BK.thatch_roof(c, hx + 0.02, hz, plate, pitch, mats.thatch_old, 0.45, 0.65, 0.5)
	# hoist beam out of the front gable with a pulley, rope and hook
	var hy := plate + hz * tan(deg_to_rad(pitch)) * 0.62
	BK.beam(c, mats.oak, Vector3(hx - 1.0, hy, 0), Vector3(hx + 1.55, hy, 0), 0.24, 0.26)
	BK.beam(c, mats.oak, Vector3(hx + 0.1, hy - 1.2, 0), Vector3(hx + 1.0, hy - 0.1, 0), 0.16, 0.16)
	c.mb.cyl(mats.oak_grey, Vector3(hx + 1.3, hy - 0.3, -0.06), Vector3(hx + 1.3, hy - 0.3, 0.06), 0.16, 0.16, 10)
	c.mb.cyl(mats.iron, Vector3(hx + 1.3, hy - 0.13, 0), Vector3(hx + 1.3, hy - 0.3, 0), 0.03, 0.03, 4)
	# the rope runs down to a hook with a sack of grain half way up to the loft
	c.mb.cyl(mats.rope, Vector3(hx + 1.46, hy - 0.3, 0), Vector3(hx + 1.46, 4.5, 0), 0.02, 0.02, 4, 0.0, false)
	c.mb.cyl(mats.iron, Vector3(hx + 1.46, 4.5, 0), Vector3(hx + 1.46, 4.28, 0.05), 0.025, 0.02, 4)
	c.mb.blob(mats.canvas, Vector3(hx + 1.46, 3.92, 0.05), Vector3(0.3, 0.4, 0.27), 5, 0.12, 1.5, 6, 9)
	c.mb.cyl(mats.rope, Vector3(hx + 1.46, 4.2, 0.05), Vector3(hx + 1.46, 4.28, 0.05), 0.045, 0.03, 5)
	c.mb.pop()
	var house := BK.finish(c, "House")
	house.scale = Vector3.ONE * HOUSE_K
	# Wheel pit and race (scene axes from here: local x -> world -z toward the pond, local z -> world +x
	# downstream). The ground is cut away around the pit (land script, "late" cuts). Round 5, measured on the
	# relief-pass ground (mill floor 8.16): the pond is 6.75, so 1.4 m below the floor, and the sluice lets it
	# into the pit at that level; the wheel is hung low enough to dip about 0.3 m into it; a stone lip drops
	# the water 0.75 m into the tailrace (river level below the weir, 6.0, 2.16 m below the floor), which runs
	# on between two walls and out through a culvert in the weir's south abutment (see weir()).
	# Round 6: the race keeps its world place exactly. The house's wheel-side wall face moved from scene x 3.8 to
	# 4.94 (x1.3), so the Mill node moved 1.14 m to +z and everything here sits 1.14 m further out in scene x.
	var rc := BK.Ctx.new(seed_ + 2, mats)
	var root_water: Array[Node3D] = []
	var pit_x := (hx + th * 0.5) * HOUSE_K
	var wx0 := pit_x
	var wx1 := pit_x + 2.0
	var wcx := (wx0 + wx1) * 0.5
	var pond_y := -1.39
	var tail_y := -2.16
	var tail_len := 6.2
	var wheel_y := 1.0
	var ch_x := wx0 + 0.175 + 0.875  # centre of the tailrace channel between its two walls
	# water: pit and sluice stub at pond level (flowing in and on), tailrace lower and faster
	root_water.append(_sheet("PitWater", Vector3(wcx, pond_y, 0), Vector2(wx1 - wx0, 6.4), Vector2(0, 1), 0.5))
	root_water.append(_sheet("SluiceWater", Vector3(wx1 + 0.6, pond_y, -2.0), Vector2(1.2, 1.6), Vector2(-1, 0), 1.0))
	root_water.append(_sheet("TailWater", Vector3(ch_x, tail_y, 3.6 + (tail_len - 0.4) * 0.5), Vector2(1.9, tail_len - 0.4), Vector2(0, 1), 2.2))
	# floors under the water (the pit floor meets the cut ground at 6.3, the tail floor sits just above the 5.85 cut)
	rc.mb.box(mats.dark, Vector3(wcx, -1.89, 0), Vector3(wx1 - wx0, 0.1, 6.4))
	rc.mb.box(mats.dark, Vector3(ch_x, -2.34, 3.6 + (tail_len - 0.4) * 0.5), Vector3(1.9, 0.12, tail_len - 0.4))
	# the lip the water spills over, between pit and tailrace (foam below it shows the fall)
	rc.mb.box(rc.stone(), Vector3(ch_x, -1.93, 3.35), Vector3(1.9, 0.94, 0.5), Basis(), 0.02)
	# pit walls: west end closed; the mill side and pond side run on as the tailrace walls (stepping down
	# with the ground toward the weir so they never stand free of it)
	BK.rubble(rc, Vector2(wx0, -3.2), Vector2(wx1 + 0.2, -3.2), -2.0, 0.3, 0.4, [], false)
	_race_south_kerb(rc, wx0, tail_len)
	_race_footbridge(rc, mats, wx0, wx1)
	BK.rubble(rc, Vector2(wx1 + 0.12, 3.2), Vector2(wx1 + 0.12, 3.2 + tail_len - 1.1), -2.7, -0.45, 0.4, [], false)  # round 6: stops short of the weir crest deck (it poked through the deck's edge)
	# pond side of the pit, with a 1.6 m opening for the sluice
	BK.rubble(rc, Vector2(wx1 + 0.12, 3.3), Vector2(wx1 + 0.12, -1.2), -2.7, 0.55, 0.45, [], false)
	BK.rubble(rc, Vector2(wx1 + 0.12, -2.8), Vector2(wx1 + 0.12, -3.3), -2.7, 0.55, 0.45, [], false)
	# sluice stub: two short walls out to the pond edge
	BK.rubble(rc, Vector2(wx1 + 0.12, -1.2), Vector2(wx1 + 1.3, -1.2), -2.7, 0.0, 0.35, [], false)
	BK.rubble(rc, Vector2(wx1 + 1.3, -2.8), Vector2(wx1 + 0.12, -2.8), -2.7, 0.0, 0.35, [], false)
	# sluice gate: two oak posts down into the wall ends, a cross beam with a winch drum and a chain, and a
	# plank gate raised well clear of the water so the pond runs in under it
	for zz: float in [-1.2, -2.8]:
		rc.mb.box(mats.oak, Vector3(wx1 + 0.12, 0.15, zz), Vector3(0.3, 4.1, 0.3), Basis(), 0.015)
	rc.mb.box(mats.oak, Vector3(wx1 + 0.12, 1.8, -2.0), Vector3(0.28, 0.26, 1.9), Basis(), 0.015)
	rc.mb.box(mats.planks, Vector3(wx1 + 0.12, 0.2, -2.0), Vector3(0.1, 1.6, 1.3), Basis(), 0.01)
	rc.mb.cyl(mats.oak_grey, Vector3(wx1 - 0.12, 1.95, -2.55), Vector3(wx1 - 0.12, 1.95, -1.45), 0.09, 0.09, 8)
	rc.mb.box(mats.iron, Vector3(wx1 + 0.12, 1.38, -2.0), Vector3(0.04, 1.2, 0.05))
	rc.mb.box(mats.iron, Vector3(wx1 + 0.12, -0.55, -2.0), Vector3(0.14, 0.05, 1.32))
	# axle through the mill wall at wheel height, bearing post down to the pit floor on the pond side
	rc.mb.cyl(mats.oak, Vector3(pit_x - 0.7, wheel_y, 0), Vector3(pit_x + 1.6, wheel_y, 0), 0.2, 0.2, 10, 0.02, true)
	for xx: float in [pit_x + 0.08, pit_x + 1.5]:
		rc.mb.cyl(mats.iron, Vector3(xx, wheel_y, 0), Vector3(xx + 0.12, wheel_y, 0), 0.23, 0.23, 10)
	rc.mb.box(mats.oak, Vector3(pit_x + 1.75, (wheel_y + 0.5 - 1.89) * 0.5, 0), Vector3(0.3, wheel_y + 0.5 + 1.89, 0.36), Basis(), 0.015)
	# collision: the wheel, and the sluice end
	rc.col(Vector3(pit_x + 0.95, wheel_y + 0.2, 0), Vector3(0.8, 5.0, 5.4))
	rc.col(Vector3(wx1 + 0.12, 0.2, 2.0), Vector3(0.45, 2.4, 2.4))
	rc.col(Vector3(wx1 + 0.12, 0.2, -3.1), Vector3(0.45, 2.4, 0.6))
	# details by the door (props stay real-world size): a millstone leaning on the wall, a worn one lying
	# flat, a stone mounting block
	var ez := pit_x + 0.0  # the front wall's face (the house is square, so it is the same distance from the centre)
	var lean := Vector3(0, 0.3, 0.95).normalized()
	var mc := Vector3(2.8, 0.58, ez + 0.35)
	rc.mb.cyl(mats.stone_c, mc - lean * 0.11, mc + lean * 0.11, 0.6, 0.6, 14, 0.02)
	rc.mb.cyl(mats.dark, mc + lean * 0.105, mc + lean * 0.115, 0.12, 0.12, 8)
	rc.mb.cyl(mats.stone_b, Vector3(-3.6, 0.0, ez + 0.7), Vector3(-3.6, 0.27, ez + 0.7), 0.62, 0.6, 14, 0.02)
	rc.mb.cyl(mats.dark, Vector3(-3.6, 0.265, ez + 0.7), Vector3(-3.6, 0.285, ez + 0.7), 0.12, 0.12, 8)
	rc.mb.box(mats.stone_a, Vector3(-2.0, 0.2, ez + 0.5), Vector3(1.0, 0.44, 0.55), Basis(Vector3.UP, 0.08), 0.03)
	rc.mb.box(mats.stone_q, Vector3(-2.0, 0.45, ez + 0.5), Vector3(0.92, 0.08, 0.5), Basis(Vector3.UP, 0.08), 0.015)
	rc.col(Vector3(-2.0, 0.22, ez + 0.5), Vector3(1.0, 0.44, 0.55), Basis(Vector3.UP, 0.08))
	var root := BK.finish(rc, "Building")
	root.add_child(house)
	for w: Node3D in root_water:
		root.add_child(w)
	var wc := BK.Ctx.new(seed_ + 1, mats)
	_wheel(wc, 2.7, 0.7)
	var wheel := MeshInstance3D.new()
	wheel.name = "Wheel"
	wheel.mesh = wc.mb.build()
	wheel.position = Vector3(pit_x + 0.95, wheel_y, 0)
	wheel.set_script(SPIN)
	wheel.set("speed", -0.35)
	root.add_child(wheel)
	# foam where the paddles cut the water, where it falls over the lip and where it spreads into the tailrace
	root.add_child(_foam(Vector3(pit_x + 0.95, pond_y + 0.03, 0.0), Vector2(2.8, 0.95), 0.8, -PI * 0.5))
	root.add_child(_foam(Vector3(ch_x, tail_y + 0.04, 3.7 + 1.2), Vector2(2.4, 1.75), 0.9, -PI * 0.5))
	return root


## The tailrace's mill-side (south) wall, from the pit to the weir, as a stone kerb 0.4-0.55 m above the yard
## (the yard is the mill pad at 8.16, falling away toward the weir): it keeps the yard and the lane out of the
## trench. Heights are scene-y (the mill floor is 0), measured on the round-6 ground at the trench's south
## edge; one 1.2 m gap at BRIDGE_Z for the footbridge. East of the weir the kerb goes on in weir().
const BRIDGE_Z := 5.9
const _KERB := [[3.2, 5.3, 0.55], [6.5, 7.0, 0.55], [7.0, 8.0, 0.4], [8.0, 8.8, 0.0], [8.8, 9.4, -0.45]]


static func _race_south_kerb(rc: BK.Ctx, wx0: float, _tail_len: float) -> void:
	for k: Array in _KERB:
		BK.rubble(rc, Vector2(wx0, k[1]), Vector2(wx0, k[0]), -2.7, k[2], 0.35, [], false)


## A plank footbridge over the tailrace between the yard (south bank) and a stone landing built out from the
## pond-side wall: oak bearers, cross planks, one rope-and-post rail on the downstream side and a low log on
## the other, so nobody steps off by accident. Collision: the deck, the landing and the rail.
static func _race_footbridge(rc: BK.Ctx, mats: Dictionary, wx0: float, wx1: float) -> void:
	var zc := BRIDGE_Z
	var xa := wx0 - 0.35  # on the yard bank (the kerb is open here)
	var xb := wx1 + 0.45  # on the landing
	var ty := 0.04        # deck top (the yard is 0; a 4 cm lip the player walks over)
	for zz: float in [zc - 0.45, zc + 0.45]:
		rc.mb.box(mats.oak, Vector3((xa + xb) * 0.5, ty - 0.2, zz), Vector3(xb - xa, 0.26, 0.2), Basis(), 0.01)
	var x := xa + 0.1
	while x < xb - 0.05:
		rc.mb.box(mats.planks, Vector3(x + 0.12, ty - 0.035, zc + rc.rng.randf_range(-0.02, 0.02)), Vector3(0.23, 0.07, 1.26), Basis(Vector3.UP, rc.rng.randf_range(-0.02, 0.02)), 0.006)
		x += 0.245
	rc.col(Vector3((xa + xb) * 0.5, ty - 0.21, zc), Vector3(xb - xa, 0.42, 1.25))
	# landing: a paved top on a stone pier with a low parapet on the three pond-side faces
	var lx1 := wx1 + 1.3
	rc.mb.box(mats.planks, Vector3((wx1 + 0.12 + lx1) * 0.5, ty - 0.07, zc), Vector3(lx1 - wx1 - 0.12, 0.1, 1.5))
	rc.col(Vector3((wx1 + 0.12 + lx1) * 0.5, ty - 0.22, zc), Vector3(lx1 - wx1 - 0.12, 0.4, 1.5))
	# (no parapet on the north face: the miller's walkway leaves the landing there)
	BK.rubble(rc, Vector2(lx1, zc - 0.78), Vector2(lx1, zc + 0.78), -2.7, 0.5, 0.3, [], false)
	BK.rubble(rc, Vector2(lx1, zc + 0.78), Vector2(wx1 + 0.3, zc + 0.78), -2.7, 0.5, 0.3, [], false)
	# rail on the downstream (+z) side: posts, a top rail and a lower rope, collision along its length
	var zr := zc + 0.64
	var n := 5
	for i in n:
		var px := lerpf(xa + 0.1, wx1 - 0.15, float(i) / (n - 1))
		rc.mb.box(mats.oak, Vector3(px, ty + 0.47, zr), Vector3(0.12, 1.0, 0.12), Basis(), 0.008)
	rc.mb.box(mats.oak, Vector3((xa + 0.1 + wx1 - 0.15) * 0.5, ty + 0.98, zr), Vector3(wx1 - xa - 0.25, 0.1, 0.14), Basis(), 0.008)
	rc.mb.cyl(mats.rope, Vector3(xa + 0.1, ty + 0.55, zr), Vector3(wx1 - 0.15, ty + 0.5, zr), 0.022, 0.022, 4, 0.0, false)
	rc.col(Vector3((xa + 0.1 + wx1 - 0.15) * 0.5, ty + 0.5, zr), Vector3(wx1 - xa - 0.25, 1.0, 0.14))
	# the other side: a low log along the edge
	rc.mb.cyl(mats.oak_grey, Vector3(xa + 0.1, ty + 0.1, zc - 0.64), Vector3(wx1 - 0.15, ty + 0.1, zc - 0.64), 0.09, 0.09, 6, 0.01)
	rc.col(Vector3((xa + 0.1 + wx1 - 0.15) * 0.5, ty + 0.12, zc - 0.64), Vector3(wx1 - xa - 0.25, 0.28, 0.16))

	_miller_walk(rc, mats, wx1, zc, lx1, ty)


## Round 6: the miller's walkway. From the footbridge's landing along the pond side of the race wall to the sluice
## gate, so the miller can reach the winch (drum at x wx1 - 0.12, z -2.0): an oak deck on piles driven into the pond bed, level with
## the landing (ty), 1 m wide, the race wall (top 0.55) as a kerb on the mill side, a rope-and-post rail on the pond side,
## a rope rail where the wall drops away beside the tailrace, and an end rail past the sluice posts. It crosses the sluice
## stub walls (top 0.0) and the sluice channel on bearers. Collision: the deck and the rails.
const WALK_Z_END := -3.1


static func _miller_walk(rc: BK.Ctx, mats: Dictionary, wx1: float, zc: float, lx1: float, ty: float) -> void:
	var x0 := wx1 + 0.3   # the deck's mill-side edge (the race wall's pond face is at wx1 + 0.32)
	var x1 := lx1         # the pond-side edge, flush with the landing
	var xc := (x0 + x1) * 0.5
	var z0 := zc - 0.75   # the landing's north edge
	var z1 := WALK_Z_END
	var zm := (z0 + z1) * 0.5
	var len_z := z0 - z1
	# bearers along the deck, cross planks on top
	for bx: float in [x0 + 0.2, x1 - 0.2]:
		rc.mb.box(mats.oak, Vector3(bx, ty - 0.2, zm), Vector3(0.2, 0.26, len_z), Basis(), 0.01)
	var z := z0 - 0.08
	while z > z1 + 0.05:
		rc.mb.box(mats.planks, Vector3(xc + rc.rng.randf_range(-0.01, 0.01), ty - 0.035, z - 0.12), Vector3(x1 - x0, 0.07, 0.23), Basis(Vector3.UP, rc.rng.randf_range(-0.02, 0.02)), 0.006)
		z -= 0.245
	rc.col(Vector3(xc, ty - 0.21, zm), Vector3(x1 - x0, 0.42, len_z))
	# piles into the pond bed under the deck, where there is no wall beneath (the sluice channel is left open)
	for pz: float in [z0 - 0.5, z0 - 2.0, z0 - 3.6, -0.3, -3.0]:
		for px: float in [x0 + 0.2, x1 - 0.2]:
			rc.mb.box(mats.oak_grey, Vector3(px, (ty - 0.33 - 2.7) * 0.5, pz), Vector3(0.22, ty - 0.33 + 2.7, 0.22), Basis(), 0.01)
	# pond-side rail: posts, top rail, a lower rope, collision along its length
	var xr := x1 - 0.06
	var n := 6
	for i in n:
		var pz := lerpf(z0 - 0.1, z1 + 0.1, float(i) / (n - 1))
		rc.mb.box(mats.oak, Vector3(xr, ty + 0.47, pz), Vector3(0.12, 1.0, 0.12), Basis(), 0.008)
	rc.mb.box(mats.oak, Vector3(xr, ty + 0.98, zm), Vector3(0.14, 0.1, len_z - 0.1), Basis(), 0.008)
	rc.mb.cyl(mats.rope, Vector3(xr, ty + 0.55, z0 - 0.1), Vector3(xr, ty + 0.5, z1 + 0.1), 0.022, 0.022, 4, 0.0, false)
	rc.col(Vector3(xr, ty + 0.5, zm), Vector3(0.14, 1.0, len_z))
	# mill-side rail where the race wall is low (z > 3.3): the tailrace is open on the other side of the wall
	var zw0 := z0
	var zw1 := 3.3
	var xw := x0 + 0.04
	for pz: float in [zw0 - 0.08, (zw0 + zw1) * 0.5, zw1 + 0.08]:
		rc.mb.box(mats.oak, Vector3(xw, ty + 0.47, pz), Vector3(0.12, 1.0, 0.12), Basis(), 0.008)
	rc.mb.box(mats.oak, Vector3(xw, ty + 0.98, (zw0 + zw1) * 0.5), Vector3(0.14, 0.1, zw0 - zw1), Basis(), 0.008)
	rc.mb.cyl(mats.rope, Vector3(xw, ty + 0.55, zw0 - 0.08), Vector3(xw, ty + 0.5, zw1 + 0.08), 0.022, 0.022, 4, 0.0, false)
	rc.col(Vector3(xw, ty + 0.5, (zw0 + zw1) * 0.5), Vector3(0.14, 1.0, zw0 - zw1))
	# the end: a rail across past the sluice posts (the winch is the last thing the miller reaches)
	rc.mb.box(mats.oak, Vector3(xc, ty + 0.98, z1), Vector3(x1 - x0, 0.1, 0.14), Basis(), 0.008)
	for px: float in [x0 + 0.06, x1 - 0.06]:
		rc.mb.box(mats.oak, Vector3(px, ty + 0.47, z1), Vector3(0.12, 1.0, 0.12), Basis(), 0.008)
	rc.col(Vector3(xc, ty + 0.5, z1), Vector3(x1 - x0, 1.0, 0.14))


## Water wheel turning about local x: two rims, crossed spokes, hub, paddles.
static func _wheel(c: BK.Ctx, r: float, w: float) -> void:
	var segs := 18
	for side: float in [-1.0, 1.0]:
		var x := side * (w * 0.5 - 0.05)
		for i in segs:
			var a0 := TAU * i / segs
			var a1 := TAU * (i + 1) / segs
			var cs: Array[Vector3] = []
			for k in 8:
				var a := a1 if (k & 1) else a0
				var yy := (r if (k & 2) else r - 0.24)
				var xx := x + (0.05 if (k & 4) else -0.05)
				cs.append(Vector3(xx, cos(a) * yy, sin(a) * yy))
			block8(c, c.m.oak, cs)
		for i in 4:
			var a := TAU * i / 8.0 + (0.0 if side < 0 else PI / 8.0)
			c.mb.box(c.m.oak, Vector3(x, 0, 0), Vector3(0.12, (r - 0.1) * 2.0, 0.16), Basis(Vector3.RIGHT, a), 0.01)
	c.mb.cyl(c.m.oak, Vector3(-w * 0.5 - 0.1, 0, 0), Vector3(w * 0.5 + 0.1, 0, 0), 0.38, 0.38, 10, 0.03)
	for xx: float in [-w * 0.5 - 0.02, w * 0.5 - 0.06]:
		c.mb.cyl(c.m.iron, Vector3(xx, 0, 0), Vector3(xx + 0.08, 0, 0), 0.41, 0.41, 10)
	var n := 20
	for i in n:
		var a := TAU * i / n
		var mid := r - 0.12
		c.mb.box(c.m.planks_grey, Vector3(0, cos(a) * mid, sin(a) * mid), Vector3(w - 0.12, 0.42, 0.05), Basis(Vector3.RIGHT, a), 0.01)


# ---------------------------------------------------------------- watchtower

## Round tower of dressed stone (r 3.2, walls to 12 m) with a battered base, doors north and south,
## arrow slits, a breach high on +x, a plank floor at 10 m with a ladder hole, corbels, parapet and
## merlons. The ladder itself is a separate node in levels/tithelands/props/watchtower.tscn.
static func watchtower(mats: Dictionary, seed_: int) -> Node3D:
	var c := BK.Ctx.new(seed_, mats)
	var r0 := 2.7
	var r1 := 3.2
	var dw := 0.82 / r1  # half door width in radians
	var holes := [
		Vector4(-PI * 0.5 - dw, -PI * 0.5 + dw, -1.0, 2.85),
		Vector4(PI * 0.5 - dw, PI * 0.5 + dw, -1.0, 2.85),
		Vector4(-0.36, 0.36, 8.2, 13.0),  # breach
		Vector4(PI * 0.5 - 0.03, PI * 0.5 + 0.03, 5.5, 6.6),
		Vector4(-PI * 0.5 - 0.03, -PI * 0.5 + 0.03, 7.3, 8.4),
		Vector4(PI - 0.03, PI + 0.03, 4.9, 6.0),
		Vector4(PI * 0.75 - 0.03, PI * 0.75 + 0.03, 9.0, 9.9),
	]
	ring_wall(c, r0, r1, -0.8, 11.84, holes, 0.12, 0.35, 1.3)
	# lintels over the doors, dark backing in the slits
	for a: float in [-PI * 0.5, PI * 0.5]:
		seg(c, mats.stone_q, a - dw - 0.05, a + dw + 0.05, r0 - 0.02, r1 + 0.05, 2.4, 2.85, 0.015)
		for s: float in [-1.0, 1.0]:
			var p := Vector3(cos(a + s * dw * 0.92), 0, sin(a + s * dw * 0.92)) * (r1 - 0.12)
			c.mb.box(mats.oak, p + Vector3(0, 1.2, 0), Vector3(0.22, 2.4, 0.22), Basis(Vector3.UP, -a), 0.012)
	for h: Vector4 in holes.slice(3):
		var a := (h.x + h.y) * 0.5
		c.mb.box(mats.dark, Vector3(cos(a), 0, sin(a)) * (r0 + 0.25) + Vector3(0, (h.z + h.w) * 0.5, 0), Vector3(0.05, h.w - h.z, 0.24), Basis(Vector3.UP, -a), 0.0)
	# corbels, parapet and merlons
	var nc := 26
	for i in nc:
		var a := TAU * i / nc
		if absf(wrapf(a, -PI, PI)) < 0.5:
			continue
		seg(c, mats.stone_q, a - 0.07, a + 0.07, r1 - 0.02, r1 + 0.16, 11.4, 11.62, 0.012)
		seg(c, mats.stone_q, a - 0.06, a + 0.06, r1 - 0.02, r1 + 0.3, 11.62, 11.84, 0.012)
	var par := [Vector4(-0.6, 0.6, 0.0, 20.0)]
	ring_wall(c, r0 + 0.25, r1 + 0.28, 11.84, 12.6, par, 0.15)
	for i in 10:
		var a := TAU * i / 10.0
		if absf(wrapf(a, -PI, PI)) < 0.75:
			continue
		var hw := 0.5 / (r1 + 0.1)
		var mh := 1.0 if c.rng.randf() < 0.8 else c.rng.randf_range(0.4, 0.7)
		var y := 12.6
		while y < 12.6 + mh - 0.05:
			var h := minf(c.rng.randf_range(0.28, 0.38), 12.6 + mh - y)
			seg(c, c.stone(), a - hw, a + hw, r0 + 0.28, r1 + 0.27, y, y + h - 0.02, 0.015)
			y += h
		seg(c, mats.stone_q, a - hw - 0.02, a + hw + 0.02, r0 + 0.24, r1 + 0.32, y, y + 0.14, 0.01)
		c.col(Vector3(cos(a), 0, sin(a)) * (r1 + 0.05) + Vector3(0, 12.6 + mh * 0.5, 0), Vector3(0.5, mh, 1.0), Basis(Vector3.UP, -a))
	# plank floor at 10 m with joists and the ladder hole at (0, -1.5)
	var fy := 10.025
	var z := -r0 + 0.1
	while z < r0 - 0.05:
		var hw := sqrt(maxf(r0 * r0 - z * z, 0.0)) + 0.05
		var spans: Array = [Vector2(-hw, hw)]
		if z > -2.1 and z < -0.9:
			spans = [Vector2(-hw, -0.6), Vector2(0.6, hw)]
		for sp: Vector2 in spans:
			if sp.y - sp.x > 0.1:
				c.mb.box(mats.planks_grey, Vector3((sp.x + sp.y) * 0.5, fy - 0.03, z + 0.11), Vector3(sp.y - sp.x, 0.06, 0.205), Basis(), 0.006)
		z += 0.22
	for x: float in [-1.9, -0.7, 0.7, 1.9]:
		var hl := sqrt(r0 * r0 - x * x) + 0.1
		c.mb.box(mats.oak, Vector3(x, fy - 0.17, 0), Vector3(0.18, 0.22, hl * 2.0), Basis(), 0.01)
	for b: Array in [[Vector3(0, 0, 0.9), Vector3(5.6, 0.25, 3.6)], [Vector3(-1.65, 0, -1.8), Vector3(2.1, 0.25, 1.8)],
			[Vector3(1.65, 0, -1.8), Vector3(2.1, 0.25, 1.8)], [Vector3(0, 0, -2.45), Vector3(1.3, 0.25, 0.7)]]:
		c.col(b[0] + Vector3(0, fy - 0.125, 0), b[1])
	# railing round the ladder hatch (getting on and off the ladder teleports, so it only stops falls)
	var hx0 := -0.68
	var hx1 := 0.68
	var hz0 := -2.18
	var hz1 := -0.82
	for p: Vector2 in [Vector2(hx0, hz0), Vector2(hx1, hz0), Vector2(hx0, hz1), Vector2(hx1, hz1)]:
		c.mb.box(mats.oak_grey, Vector3(p.x, fy + 0.5, p.y), Vector3(0.1, 1.0, 0.1), Basis(), 0.01)
	var sides := [[Vector3(hx0, 0, hz0), Vector3(hx1, 0, hz0)], [Vector3(hx0, 0, hz1), Vector3(hx1, 0, hz1)],
		[Vector3(hx0, 0, hz0), Vector3(hx0, 0, hz1)], [Vector3(hx1, 0, hz0), Vector3(hx1, 0, hz1)]]
	for sd: Array in sides:
		for ry: float in [0.5, 0.95]:
			BK.beam(c, mats.oak_grey, sd[0] + Vector3(0, fy + ry, 0), sd[1] + Vector3(0, fy + ry, 0), 0.06, 0.08, 0.01)
		var mid: Vector3 = (sd[0] + sd[1]) * 0.5
		var size := Vector3(absf(sd[1].x - sd[0].x) + 0.1, 1.0, absf(sd[1].z - sd[0].z) + 0.1)
		c.col(mid + Vector3(0, fy + 0.5, 0), size)
	# ground: earth floor inside, fallen blocks under the breach
	c.mb.box(mats.ash, Vector3(0, -0.06, 0), Vector3(r0 * 1.9, 0.12, r0 * 1.9))
	for i in 12:
		var a := c.rng.randf_range(-0.7, 0.7)
		var d := c.rng.randf_range(r1 + 0.4, r1 + 3.5)
		var p := Vector3(cos(a) * d, c.rng.randf_range(-0.12, 0.05), sin(a) * d)
		var sz := Vector3(c.rng.randf_range(0.35, 0.6), c.rng.randf_range(0.25, 0.35), c.rng.randf_range(0.3, 0.45))
		var rot := Basis(Vector3.UP, c.rng.randf() * TAU) * Basis(Vector3.FORWARD, c.rng.randf_range(-0.35, 0.35))
		c.mb.box(c.stone(), p + Vector3(0, sz.y * 0.4, 0), sz, rot, 0.03)
	var root := BK.finish(c, "Building")
	root.scale = Vector3.ONE * HOUSE_K  # round 6: 1.3x (only the Tithelands uses this bake); the ladder numbers in props/watchtower.tscn are x1.3 too
	return root


## The mill weir: a stone crest across the river with an oak capping beam and posts on the
## pond side, a stone apron sloping down under the sheeting water, boulders and foam at the
## foot. Local x runs downstream, z across; y = 0 is the water level below the drop, the crest
## top is at +0.94 (capping beam). Round 6: the crest is walkable (plank deck at +1.0, collision, a hemp rope
## rail on the pond side, plank ramps down to Mill Lane on both banks, see _weir_crest); the stone work
## itself and the apron have no collision (you can still wade the river below).
## Round 5: a culvert through the crest's south end where the mill's tailrace comes out, and the Mill
## Lane crossing marked just below the apron (see _weir_crossing).
const WEIR_GAP := Vector2(4.5, 6.2)  # the tailrace culvert through the crest (local z)

static func weir(mats: Dictionary, seed_: int) -> Node3D:
	var c := BK.Ctx.new(seed_, mats)
	var r := c.rng
	var half := 8.0
	# crest wall: courses of squared stones, bedded into both banks, with the culvert left open low down
	var y := -0.75
	var row := 0
	while y < 0.74:
		var h := r.randf_range(0.22, 0.3)
		var z := -half
		while z < half:
			var l := r.randf_range(0.55, 0.95)
			l = minf(l, half - z)
			var zc := z + l * 0.5
			var in_gap := zc > WEIR_GAP.x - 0.2 and zc < WEIR_GAP.y + 0.2 and y > -0.4 and y + h * 0.5 < 0.45
			if not in_gap:
				c.mb.box(c.stone(), Vector3(-0.05 + r.randf_range(-0.03, 0.03), y + h * 0.5, zc), Vector3(0.9, h, l - 0.025), Basis(), 0.018)
			z += l
		y += h
		row += 1
	# the stone lintel over the culvert, and dark inside it
	c.mb.box(c.stone(), Vector3(-0.05, 0.58, (WEIR_GAP.x + WEIR_GAP.y) * 0.5), Vector3(0.86, 0.3, WEIR_GAP.y - WEIR_GAP.x + 0.5), Basis(), 0.012)
	c.mb.box(mats.dark, Vector3(0.3, 0.1, (WEIR_GAP.x + WEIR_GAP.y) * 0.5), Vector3(0.05, 0.7, WEIR_GAP.y - WEIR_GAP.x), Basis())
	# capping beam and the posts holding it on the pond side
	c.mb.box(mats.oak, Vector3(-0.05, 0.86, 0), Vector3(0.5, 0.16, half * 2.0), Basis(), 0.012)
	var zp := -half + 0.6
	while zp < half:
		if zp < WEIR_GAP.x - 0.5 or zp > WEIR_GAP.y + 0.5:
			c.mb.box(mats.oak, Vector3(-0.62, 0.8, zp), Vector3(0.2, 2.4, 0.2), Basis(), 0.012)  # also the rail posts of the walk
			c.mb.box(mats.iron, Vector3(-0.52, 1.15, zp), Vector3(0.05, 0.3, 0.22))
		zp += 1.9
	_weir_crest(c, mats)
	# stone apron: a ramp from the crest down to the stream bed below, under the water (open where the
	# tailrace comes out)
	var ang := atan2(-0.5, 2.85)
	var xr := 0.45
	while xr < 3.3:
		var yy := lerpf(0.3, -0.2, (xr - 0.45) / 2.85)
		var zz := -5.6
		while zz < 5.6:
			var l := r.randf_range(0.5, 0.9)
			l = minf(l, 5.6 - zz)
			var zc := zz + l * 0.5
			if not (xr < 2.7 and zc > WEIR_GAP.x - 0.3 and zc < WEIR_GAP.y + 0.3):
				c.mb.box(c.stone(), Vector3(xr + 0.2, yy - 0.1, zc), Vector3(0.42, 0.28, l - 0.03), Basis(Vector3(0, 0, 1), ang), 0.02)
			zz += l
		xr += 0.4
	# the tailrace's outfall: a low stone kerb along both sides of the channel down the apron
	for side: float in [WEIR_GAP.x - 0.12, WEIR_GAP.y + 0.12]:
		var kx := 0.5
		while kx < 2.6:
			var kl := r.randf_range(0.5, 0.75)
			var ky := lerpf(0.3, -0.2, (kx - 0.45) / 2.85)
			c.mb.box(c.stone(), Vector3(kx + kl * 0.5, ky - 0.18, side), Vector3(kl - 0.03, 0.62, 0.26), Basis(Vector3(0, 0, 1), ang), 0.02)
			kx += kl
	# boulders below the drop (kept clear of the crossing, which runs about 4.6 m below the crest)
	for i in 7:
		var rr := r.randf_range(0.25, 0.5)
		c.mb.blob(c.stone(), Vector3(r.randf_range(2.8, 3.8), -0.05, r.randf_range(-5.0, 5.0)), Vector3(rr * 1.2, rr * 0.8, rr), 3, 0.25)
	_weir_crossing(c, mats)
	var root := BK.finish(c, "Weir")
	root.add_child(_foam(Vector3(3.9, 0.04, 0.0), Vector2(3.4, 12.0)))
	root.add_child(_foam(Vector3(0.75, 0.52, 0.0), Vector2(0.9, 11.4), 0.55))
	# the mill's tailrace water running out through the culvert and down the apron, with foam at the foot
	var gz := (WEIR_GAP.x + WEIR_GAP.y) * 0.5
	root.add_child(_sheet("OutfallWater", Vector3(0.95, 0.035, gz), Vector2(3.7, WEIR_GAP.y - WEIR_GAP.x), Vector2(1, 0), 2.2))
	root.add_child(_foam(Vector3(2.7, 0.07, gz), Vector2(2.2, 1.9), 0.9))
	return root


# ---- the walk along the crest (round 6)

## Ground height above the weir's water level (0), weir-local, measured on the round-6 ground like the
## tables above: rows lx = -2 .. 5 step 1, columns lz = -16 .. -5 (north bank) and lz = 5 .. 14 (south bank).
## If the banks are reshaped, re-measure with `visual_mill.gd probe2` and update these.
const _CN := [
	[4.19, 3.81, 3.47, 3.16, 2.87, 2.61, 2.36, 2.03, 1.58, 1.09, 0.71, 0.49],
	[4.36, 3.97, 3.60, 3.26, 2.95, 2.67, 2.41, 2.04, 1.55, 1.02, 0.63, 0.41],
	[4.44, 4.05, 3.69, 3.36, 3.05, 2.77, 2.50, 2.13, 1.56, 0.94, 0.47, 0.23],
	[4.41, 4.05, 3.70, 3.38, 3.09, 2.82, 2.55, 2.16, 1.49, 0.73, 0.17, -0.06],
	[4.35, 4.00, 3.67, 3.37, 3.09, 2.83, 2.57, 2.15, 1.41, 0.59, 0.01, -0.20],
	[4.26, 3.92, 3.61, 3.32, 3.06, 2.81, 2.58, 2.12, 1.34, 0.49, -0.05, -0.24],
	[4.14, 3.82, 3.52, 3.25, 2.99, 2.76, 2.53, 2.04, 1.25, 0.44, -0.05, -0.27],
	[4.00, 3.70, 3.40, 3.14, 2.90, 2.68, 2.44, 1.94, 1.17, 0.39, -0.08, -0.32],
]
const _CS := [
	[-0.15, 0.40, 0.98, 1.51, 2.09, 2.54, 2.84, 3.12, 3.41, 3.71],
	[-0.15, 0.26, 1.05, 1.60, 2.14, 2.56, 2.85, 3.12, 3.42, 3.72],
	[-0.15, 0.13, 1.03, 1.65, 2.23, 2.63, 2.89, 3.17, 3.46, 3.76],
	[-0.15, 0.00, 1.02, 1.74, 2.37, 2.74, 3.00, 3.29, 3.59, 3.90],
	[0.03, 0.34, 1.09, 1.89, 2.55, 2.87, 3.14, 3.42, 3.74, 4.07],
	[0.03, 0.48, 1.25, 2.05, 2.65, 2.96, 3.23, 3.51, 3.83, 4.16],
	[0.01, 0.57, 1.41, 2.22, 2.72, 3.01, 3.27, 3.55, 3.86, 4.20],
	[0.08, 0.70, 1.55, 2.31, 2.75, 3.01, 3.27, 3.55, 3.86, 4.20],
]
const CREST_TOP := 1.0  # the plank deck's top, weir-local
const CREST_END := 7.0  # the deck runs lz -7 .. +7; the ramps take over from there
const CREST_HALF := 8.0  # the crest wall runs lz -8 .. +8
const CREST_W := 1.14   # deck width, x -0.52 .. +0.62
const N_RAMP: Array[Vector2] = [Vector2(0.0, -7.0), Vector2(0.8, -8.0), Vector2(1.6, -9.0), Vector2(2.4, -9.9), Vector2(3.2, -10.6)]
const S_RAMP: Array[Vector2] = [Vector2(0.0, 7.0), Vector2(1.0, 7.7), Vector2(2.2, 8.1), Vector2(3.4, 8.4), Vector2(4.7, 8.8)]


static func _bilerp(t: Array, lx: float, i0: float, i1: float, lz: float) -> float:
	var fx := clampf(lx + 2.0, 0.0, 6.999)
	var fz := clampf(lz - i0, 0.0, i1 - i0 - 0.001)
	var ix := int(fx)
	var iz := int(fz)
	var a := lerpf(t[ix][iz], t[ix][iz + 1], fz - iz)
	var b := lerpf(t[ix + 1][iz], t[ix + 1][iz + 1], fz - iz)
	return lerpf(a, b, fx - ix)


## Weir-local height of the ground near the crest's ends (north bank lz < -5, south bank lz > 5).
static func _ground_end(lx: float, lz: float) -> float:
	return _bilerp(_CN, lx, -16.0, -5.0, lz) if lz < 0.0 else _bilerp(_CS, lx, 5.0, 14.0, lz)


## Weir-local points the walk runs between (the far ends of the two ramps, where they meet Mill Lane).
static func weir_crest_ends() -> Array[Vector2]:
	return [N_RAMP[N_RAMP.size() - 1], S_RAMP[S_RAMP.size() - 1]]


## A plank walk along the crest top with a hemp rope rail on the pond side, ramps of planks laid on the
## banks at both ends, and a low stone kerb on the south side of the outfall so nobody drops into the
## tailrace trench from the lane.
static func _weir_crest(c: BK.Ctx, mats: Dictionary) -> void:
	var r := c.rng
	var x0 := -0.52
	var xc := x0 + CREST_W * 0.5
	# deck: cross planks on two oak bearers, with the odd one a little raised or warped
	for bx: float in [x0 + 0.12, x0 + CREST_W - 0.12]:
		c.mb.box(mats.oak, Vector3(bx, CREST_TOP - 0.1, 0), Vector3(0.14, 0.12, CREST_END * 2.0 + 0.1), Basis(), 0.008)
	var z := -CREST_END
	while z < CREST_END - 0.05:
		var l := minf(r.randf_range(0.26, 0.34), CREST_END - z)
		c.mb.box(mats.planks, Vector3(xc + r.randf_range(-0.02, 0.02), CREST_TOP - 0.03 + r.randf_range(-0.01, 0.012), z + l * 0.5), Vector3(CREST_W, 0.07, l - 0.025), Basis(Vector3.UP, r.randf_range(-0.012, 0.012)), 0.006)
		z += l
	c.col(Vector3(xc, CREST_TOP - 0.21, 0), Vector3(CREST_W, 0.42, CREST_END * 2.0))
	# hemp rope rail along the pond side on the (taller) posts, two strands, sagging between them
	var pz: Array[float] = []
	var zq := -CREST_HALF + 0.6
	while zq < CREST_HALF:
		if zq < WEIR_GAP.x - 0.5 or zq > WEIR_GAP.y + 0.5:
			pz.append(zq)
		zq += 1.9
	for ez: float in [WEIR_GAP.x - 0.8, WEIR_GAP.y + 0.7]:  # two more posts flanking the culvert, so the rail runs across it
		pz.append(ez)
		c.mb.box(mats.oak, Vector3(-0.62, 0.8, ez), Vector3(0.2, 2.4, 0.2), Basis(), 0.012)
		c.mb.box(mats.iron, Vector3(-0.52, 1.15, ez), Vector3(0.05, 0.3, 0.22))
	pz.sort()
	for ry: float in [CREST_TOP + 0.9, CREST_TOP + 0.5]:
		for i in pz.size() - 1:
			var a := Vector3(-0.62, ry, pz[i])
			var b := Vector3(-0.62, ry, pz[i + 1])
			var span := b.z - a.z
			var segs := 4 if span < 2.5 else 8
			var prev := a
			for k in range(1, segs + 1):
				var t := float(k) / segs
				var p := a.lerp(b, t)
				p.y -= (0.06 if span < 2.5 else 0.22) * sin(PI * t)
				c.mb.cyl(mats.rope, prev, p, 0.024, 0.024, 4, 0.0, false)
				prev = p
	# plank ramps on the banks
	_plank_ramp(c, mats, N_RAMP, true)
	_plank_ramp(c, mats, S_RAMP, false)
	# kerb: south side of the outfall channel, from just east of the crest to the trench's east end
	var ky0 := 0.25
	var ky1 := 1.45
	var kx := 0.75
	while kx < 2.05:
		var kl := minf(r.randf_range(0.5, 0.72), 2.05 - kx)
		c.mb.box(c.stone(), Vector3(kx + kl * 0.5, (ky0 + ky1) * 0.5 + r.randf_range(-0.03, 0.03), 6.62), Vector3(kl - 0.03, ky1 - ky0, 0.3), Basis(Vector3.UP, r.randf_range(-0.03, 0.03)), 0.02)
		kx += kl
	c.col(Vector3(1.4, (ky0 + ky1) * 0.5, 6.62), Vector3(1.3, ky1 - ky0, 0.3))


## A ramp of planks laid along the ground through `pts` (weir-local x, z; the first point is on the deck's
## end, at CREST_TOP). Each section is a plank panel with cross cleats and an oak log along each side, and
## a collision slab whose top is the plank top, bedded below it.
static func _plank_ramp(c: BK.Ctx, mats: Dictionary, pts: Array[Vector2], north: bool) -> void:
	var ps: Array[Vector3] = []
	for i in pts.size():
		var g := CREST_TOP if i == 0 else _ground_end(pts[i].x, pts[i].y) + 0.05
		ps.append(Vector3(pts[i].x + 0.0, g, pts[i].y))
	var w := 1.3
	for i in ps.size() - 1:
		var a: Vector3 = ps[i]
		var b: Vector3 = ps[i + 1]
		var d := b - a
		var ln := d.length()
		var fwd := d / ln
		var right := Vector3.UP.cross(fwd).normalized()
		var up := fwd.cross(right).normalized()
		var bas := Basis(right, up, fwd)
		var mid := (a + b) * 0.5
		c.mb.box(mats.planks, mid - up * 0.05, Vector3(w, 0.1, ln + 0.12), bas, 0.008)
		for sd: float in [-1.0, 1.0]:
			c.mb.box(mats.oak, mid + right * sd * (w * 0.5 + 0.05) - up * 0.02, Vector3(0.16, 0.2, ln + 0.1), bas, 0.01)
		var t := 0.2
		while t < ln - 0.1:
			c.mb.box(mats.oak_grey, a + fwd * t + up * 0.015, Vector3(w - 0.1, 0.05, 0.1), bas, 0.006)
			t += 0.46
		c.col(mid - up * 0.3, Vector3(w + 0.3, 0.5, ln + 0.14), bas)
	# two posts and a rope at the far end, so the head of each ramp reads from the lane
	var e: Vector3 = ps[ps.size() - 1]
	var dirv := (ps[ps.size() - 1] - ps[ps.size() - 2]).normalized()
	var rt := Vector3.UP.cross(dirv).normalized()
	for sd: float in [-1.0, 1.0]:
		var pp := e + rt * sd * 0.85
		c.mb.box(mats.oak_grey, pp + Vector3(0, 0.5, 0), Vector3(0.2, 1.3, 0.2), Basis(Vector3.UP, e.x * 3.1), 0.012)
		c.mb.box(mats.rope, pp + Vector3(0, 0.95, 0), Vector3(0.24, 0.05, 0.24))


# Mill Lane's wading place, measured on the relief-pass ground (weir-local height of the ground along
# the crossing at x = 3.5, 4.7 and 6.0, for z = -10 .. 9). If the river banks are reshaped, re-measure
# with tests/visual_mill.gd probe and update these.
const _G35 := [2.57, 2.09, 1.29, 0.47, -0.05, -0.25, -0.39, -0.49, -0.56, -0.59, -0.58, -0.54, -0.46, -0.35, -0.23, -0.01, 0.52, 1.33, 2.14, 2.69]
const _G47 := [2.47, 1.97, 1.19, 0.40, -0.07, -0.30, -0.46, -0.57, -0.63, -0.65, -0.64, -0.58, -0.49, -0.37, -0.21, 0.05, 0.66, 1.51, 2.28, 2.75]
const _G60 := [2.33, 1.83, 1.08, 0.34, -0.12, -0.37, -0.54, -0.66, -0.72, -0.74, -0.71, -0.64, -0.53, -0.38, -0.19, 0.17, 0.84, 1.68, 2.37, 2.74]


static func _gtab(t: Array, lz: float) -> float:
	var f := clampf(lz + 10.0, 0.0, 18.999)
	var i := int(f)
	return lerpf(t[i], t[i + 1], f - i)


static func _ground(lx: float, lz: float) -> float:
	var a := _gtab(_G35, lz)
	var b := _gtab(_G47, lz)
	var d := _gtab(_G60, lz)
	if lx < 4.7:
		return lerpf(a, b, clampf((lx - 3.5) / 1.2, -0.5, 1.0))
	return lerpf(b, d, clampf((lx - 4.7) / 1.3, 0.0, 1.5))


## Where the lane meets the water: x of the crossing line for a given z (it leans a little downstream
## on the south bank and away from the crest on the north).
static func _path_x(lz: float) -> float:
	return 4.7 if lz >= -1.0 else 4.7 + 0.12 * (lz + 1.0)


## Weir-local points the crossing runs between (the heads of the two ramps), for the report and the checks.
static func weir_crossing_ends() -> Array[Vector2]:
	return [Vector2(_path_x(-9.0), -9.0), Vector2(_path_x(8.6), 8.6)]


## The wading place just below the apron: a stepped ramp of packed stones into the water on each bank and a
## line of guide posts with a sagging hemp rope handline (plain wood and plain rope: no cloth, round 6).
## Everything here is visual (the player wades the river bed as before).
static func _weir_crossing(c: BK.Ctx, mats: Dictionary) -> void:
	var r := c.rng
	# stepped ramps up each bank, each step a stone slab bedded into the slope
	for bank: float in [-1.0, 1.0]:
		var lz := 5.3 if bank > 0.0 else -5.7
		var n := 0
		while n < 7:
			var lx := _path_x(lz)
			var top := _ground(lx, lz) + 0.05
			c.mb.box(c.stone(), Vector3(lx + r.randf_range(-0.08, 0.08), top - 0.3, lz), Vector3(r.randf_range(2.2, 2.6), 0.6, 0.5), Basis(Vector3.UP, r.randf_range(-0.05, 0.05)), 0.02)
			for k: float in [-1.0, 1.0]:  # loose cobbles and packed gravel at the sides
				if r.randf() < 0.75:
					var cx := lx + k * r.randf_range(1.45, 1.9)
					var cz := lz + r.randf_range(-0.25, 0.25)
					var cs := Vector3(r.randf_range(0.28, 0.5), 0.34, r.randf_range(0.26, 0.45))
					c.mb.box(c.stone(), Vector3(cx, _ground(cx, cz) - 0.02, cz), cs, Basis(Vector3.UP, r.randf() * PI), 0.04)
			lz += bank * 0.55
			n += 1
	# (round 5 laid flat stones awash along the line here; round 6 took them out: the crest is the dry way across
	# now, and stones with no collision under the water only suggested a second, false one)
	# guide posts on the downstream side with a rope strung between them
	var zs: Array[float] = [-8.6, -6.2, -3.8, -1.4, 1.0, 3.4, 5.8, 8.2]
	var pts: Array[Vector3] = []
	for i in zs.size():
		var pz := zs[i]
		var px := _path_x(pz) + 1.35
		var g := _ground(px, pz)
		var hr := maxf(0.85, g + 0.95)
		var end := i == 0 or i == zs.size() - 1
		var top := hr + (1.0 if end else 0.15)
		var bot := g - 0.5
		var w := 0.28 if end else 0.2
		c.mb.box(mats.oak_grey, Vector3(px, (top + bot) * 0.5, pz), Vector3(w, top - bot, w), Basis(Vector3.UP, r.randf() * 0.4), 0.012)
		c.mb.box(mats.iron, Vector3(px, hr, pz), Vector3(w + 0.03, 0.05, w + 0.03))
		pts.append(Vector3(px, hr, pz))
		if end:
			c.mb.box(mats.rope, Vector3(px, top - 0.12, pz), Vector3(w + 0.04, 0.05, w + 0.04))
	for i in pts.size() - 1:
		var a: Vector3 = pts[i]
		var b: Vector3 = pts[i + 1]
		var prev := a
		for k in range(1, 5):
			var t := k / 4.0
			var p := a.lerp(b, t)
			p.y -= 0.16 * sin(PI * t)
			c.mb.cyl(mats.rope, prev, p, 0.022, 0.022, 4, 0.0, false)
			prev = p


static func _foam(at: Vector3, size: Vector2, strength := 1.0, yaw := 0.0) -> MeshInstance3D:
	var sh := Shader.new()
	sh.code = """shader_type spatial;
render_mode cull_disabled, depth_draw_never, specular_schlick_ggx;
uniform float strength = 1.0;
uniform vec2 size = vec2(3.0, 3.0);
float h(vec2 p) { vec3 p3 = fract(vec3(p.xyx) * 0.1031); p3 += dot(p3, p3.yzx + 33.33); return fract((p3.x + p3.y) * p3.z); }
float vn(vec2 p) {
	vec2 i = floor(p); vec2 f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(h(i), h(i + vec2(1, 0)), f.x), mix(h(i + vec2(0, 1)), h(i + vec2(1, 1)), f.x), f.y);
}
void fragment() {
	vec2 q = UV * size * vec2(2.2, 0.9) + vec2(-TIME * 1.3, 0.0);
	float n = vn(q) * 0.5 + vn(q * 2.3 + vec2(-TIME * 0.9, 3.0)) * 0.3 + vn(q * 5.1 + vec2(1.0, -TIME * 0.5)) * 0.2;
	float edge = smoothstep(0.0, 0.2, UV.x) * (1.0 - smoothstep(0.35, 1.0, UV.x)) * smoothstep(0.0, 0.08, UV.y) * (1.0 - smoothstep(0.92, 1.0, UV.y));
	ALBEDO = vec3(0.62, 0.67, 0.68);
	ROUGHNESS = 1.0;
	SPECULAR = 0.0;
	ALPHA = smoothstep(0.5, 0.78, n) * edge * 0.6 * strength;
}
"""
	var m := ShaderMaterial.new()
	m.shader = sh
	m.set_shader_parameter("strength", strength)
	m.set_shader_parameter("size", size)
	var pm := PlaneMesh.new()
	pm.size = size
	var am := ArrayMesh.new()
	am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, pm.get_mesh_arrays())
	am.surface_set_material(0, m)
	var mi := MeshInstance3D.new()
	mi.name = "Foam"
	mi.mesh = am
	mi.position = at
	mi.rotation.y = yaw
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return mi


## A flat sheet of moving water for the mill race (a local material: the shared water shader is not touched).
## dir is the way it runs in the sheet's own x/z (x across the plane's UV.x, z along UV.y), speed in m/s.
## Lit, so it darkens at night; dark river-green with pale streaks stretched along the flow.
static func _sheet(nm: String, at: Vector3, size: Vector2, dir: Vector2, speed: float) -> MeshInstance3D:
	var sh := Shader.new()
	sh.code = """shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_disabled, specular_schlick_ggx;
uniform vec2 size = vec2(1.0);
uniform vec2 dir = vec2(0.0, 1.0);
uniform float speed = 1.0;
float h(vec2 p) { vec3 p3 = fract(vec3(p.xyx) * 0.1031); p3 += dot(p3, p3.yzx + 33.33); return fract((p3.x + p3.y) * p3.z); }
float vn(vec2 p) {
	vec2 i = floor(p); vec2 f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(h(i), h(i + vec2(1, 0)), f.x), mix(h(i + vec2(0, 1)), h(i + vec2(1, 1)), f.x), f.y);
}
void fragment() {
	vec2 sc = vec2(2.4) * (vec2(1.0) - 0.7 * abs(dir));
	vec2 q = UV * size * sc - dir * TIME * speed * 0.9;
	float n = vn(q) * 0.6 + vn(q * 2.1 + vec2(7.0, 3.0)) * 0.4;
	float streak = smoothstep(0.52, 0.85, n);
	ALBEDO = mix(vec3(0.05, 0.068, 0.066), vec3(0.2, 0.25, 0.25), streak);
	ROUGHNESS = mix(0.35, 0.7, streak);
	SPECULAR = 0.12;
	ALPHA = 0.88;
}
"""
	var m := ShaderMaterial.new()
	m.shader = sh
	m.set_shader_parameter("size", size)
	m.set_shader_parameter("dir", dir)
	m.set_shader_parameter("speed", speed)
	var pm := PlaneMesh.new()
	pm.size = size
	var am := ArrayMesh.new()
	am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, pm.get_mesh_arrays())
	am.surface_set_material(0, m)
	var mi := MeshInstance3D.new()
	mi.name = nm
	mi.mesh = am
	mi.position = at
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return mi


# ---------------------------------------------------------------- Hobb's lookout

## A timber watch platform on four splayed oak legs: cross braces, a plank floor 3.1 m up, a waist rail on three
## sides with a brush-and-hurdle screen along it, a gap in the front rail for the ladder (the Ladder node is
## in levels/tithelands/props/lookout.tscn at x 0.6, z 1.5), a rope coil and a water skin on the rail. Plain
## timber, no colours, no marks. The ladder side is +z. Collision: the legs, the floor and the rails.
static func lookout(mats: Dictionary, seed_: int) -> Node3D:
	var c := BK.Ctx.new(seed_, mats)
	var r := c.rng
	var fy := 3.1       # floor top
	var h := 1.45       # half width of the floor
	var lg := 1.2       # legs' ground spread (they lean in toward the top)
	var lt := 1.05
	for sx: float in [-1.0, 1.0]:
		for sz: float in [-1.0, 1.0]:
			var foot := Vector3(sx * lg, -0.45, sz * lg)
			var head := Vector3(sx * lt, fy + 1.15, sz * lt)
			c.mb.cyl(mats.oak_grey, foot, head, 0.15, 0.12, 7, 0.02)
			c.col(Vector3(sx * (lg + lt) * 0.5, (fy + 0.7) * 0.5, sz * (lg + lt) * 0.5), Vector3(0.32, fy + 1.6, 0.32))
	# cross braces (horizontal at two heights, X braces on the sides) lashed to the legs
	for yy: float in [0.9, 2.1]:
		var half := lerpf(lg, lt, (yy + 0.45) / (fy + 1.6))
		for sd in 4:
			var a := Vector3(-half, yy, half) if sd == 0 else (Vector3(half, yy, half) if sd == 1 else (Vector3(half, yy, -half) if sd == 2 else Vector3(-half, yy, -half)))
			var b := Vector3(half, yy, half) if sd == 0 else (Vector3(half, yy, -half) if sd == 1 else (Vector3(-half, yy, -half) if sd == 2 else Vector3(-half, yy, half)))
			BK.beam(c, mats.oak, a, b, 0.12, 0.14)
	for sx: float in [-1.0, 1.0]:
		var hs := 1.12
		BK.beam(c, mats.oak, Vector3(sx * hs, 0.9, -hs), Vector3(sx * hs, 2.1, hs), 0.1, 0.1)
		BK.beam(c, mats.oak, Vector3(sx * hs, 0.9, hs), Vector3(sx * hs, 2.1, -hs), 0.1, 0.1)
	for sd: float in [-1.0, 1.0]:  # lashings at the brace joints
		for yy: float in [0.9, 2.1]:
			for sx: float in [-1.0, 1.0]:
				c.mb.box(mats.rope, Vector3(sx * lerpf(lg, lt, (yy + 0.45) / (fy + 1.6)), yy, sd * lerpf(lg, lt, (yy + 0.45) / (fy + 1.6))), Vector3(0.2, 0.06, 0.2), Basis(Vector3.UP, 0.7))
	# floor: joists, then planks side by side
	for i in 4:
		BK.beam(c, mats.oak, Vector3(-h - 0.1, fy - 0.2, -h + 0.35 + i * 0.9), Vector3(h + 0.1, fy - 0.2, -h + 0.35 + i * 0.9), 0.14, 0.2)
	var px := -h
	while px < h - 0.02:
		var w := minf(r.randf_range(0.22, 0.3), h - px)
		c.mb.box(mats.planks_grey, Vector3(px + w * 0.5, fy - 0.05, r.randf_range(-0.02, 0.02)), Vector3(w - 0.02, 0.09, h * 2.0 + 0.05 + r.randf_range(-0.03, 0.03)), Basis(), 0.006)
		px += w
	c.col(Vector3(0, fy - 0.2, 0), Vector3(h * 2.0 + 0.1, 0.34, h * 2.0 + 0.1))
	# rails: posts at the corners and the ends of the ladder gap, two rails, and a brush screen on the three closed sides
	var gap := Vector2(0.1, 1.1)  # the ladder gap in the front rail (x)
	var segs: Array = [  # [a, b] along each rail line, y of the floor
		[Vector2(-h, -h), Vector2(h, -h)],
		[Vector2(-h, -h), Vector2(-h, h)],
		[Vector2(h, -h), Vector2(h, h)],
		[Vector2(-h, h), Vector2(gap.x, h)],
		[Vector2(gap.y, h), Vector2(h, h)],
	]
	for sg: Array in segs:
		var a2: Vector2 = sg[0]
		var b2: Vector2 = sg[1]
		for yy: float in [fy + 1.0, fy + 0.55]:
			BK.beam(c, mats.oak, Vector3(a2.x, yy, a2.y), Vector3(b2.x, yy, b2.y), 0.1, 0.1)
		for pp: Vector2 in [a2, b2]:
			c.mb.box(mats.oak, Vector3(pp.x, fy + 0.5, pp.y), Vector3(0.14, 1.1, 0.14), Basis(), 0.008)
		var mid := (a2 + b2) * 0.5
		var dv := b2 - a2
		var bas := Basis(Vector3.UP, atan2(-dv.y, dv.x))
		c.col(Vector3(mid.x, fy + 0.55, mid.y), Vector3(dv.length() + 0.14, 1.1, 0.14), bas)
	# brush and hurdle screen: upright hazel withies woven between the rails, a ragged bundle of old brush on top
	for sg: Array in segs.slice(0, 3):
		var a3: Vector2 = sg[0]
		var b3: Vector2 = sg[1]
		var dv3 := b3 - a3
		var ln := dv3.length()
		var n := int(ln / 0.16)
		for i in n:
			var t := (i + 0.5) / n
			var q := a3 + dv3 * t
			var hy := r.randf_range(0.7, 1.0)
			c.mb.cyl(mats.oak_grey, Vector3(q.x, fy + 0.02, q.y), Vector3(q.x + r.randf_range(-0.03, 0.03), fy + 0.55 + hy * 0.8, q.y + r.randf_range(-0.03, 0.03)), 0.025, 0.02, 4, 0.0, false)
		for i in int(ln / 0.55):
			var t := (i + 0.5) / int(ln / 0.55)
			var q := a3 + dv3 * t
			c.mb.blob(mats.canvas_dark, Vector3(q.x, fy + 1.15, q.y), Vector3(0.38, 0.22, 0.2), 5, 0.14, 1.5, 6, 9 + i)
	# a coil of rope and a water skin hung on the rail
	var rp := Vector3(-0.7, fy + 0.52, h - 0.04)
	c.mb.cyl(mats.rope, rp + Vector3(0, 0, 0.0), rp + Vector3(0, 0.05, 0.0), 0.2, 0.2, 10, 0.01)
	c.mb.cyl(mats.rope, rp + Vector3(0, 0.1, 0.0), rp + Vector3(0, 0.15, 0.0), 0.17, 0.17, 10, 0.01)
	c.mb.cyl(mats.rope, Vector3(h - 0.5, fy + 1.0, h - 0.02), Vector3(h - 0.5, fy + 0.8, h - 0.02), 0.02, 0.02, 4, 0.0, false)
	c.mb.blob(mats.hide, Vector3(h - 0.5, fy + 0.6, h - 0.02), Vector3(0.17, 0.26, 0.1), 5, 0.1, 1.5, 6, 11)
	# a low stool-block and a quiver-less spare stave leaned in a corner: plain timber only
	c.mb.box(mats.oak, Vector3(-0.85, fy + 0.2, -0.8), Vector3(0.4, 0.4, 0.4), Basis(Vector3.UP, 0.3), 0.01)
	c.col(Vector3(-0.85, fy + 0.2, -0.8), Vector3(0.4, 0.4, 0.4), Basis(Vector3.UP, 0.3))
	return BK.finish(c, "Building")


# ---------------------------------------------------------------- ruined chapel

## Wall a→b with a broken top: profile = [Vector2(u_end, top_y), ...] from the start. Holes are in the
## whole wall's frame (Vector4 u0, u1, y0, y1); each piece gets the part that falls inside it.
static func ruin_wall(c: BK.Ctx, a: Vector2, b: Vector2, y0: float, profile: Array, th: float, holes: Array = []) -> void:
	var dir := (b - a).normalized()
	var u0 := 0.0
	for k in profile.size():
		var p: Vector2 = profile[k]
		var u1 := p.x
		var hs: Array = []
		for h: Vector4 in holes:
			if h.y <= u0 + 0.02 or h.x >= u1 - 0.02:
				continue
			hs.append(Vector4(maxf(h.x, u0) - u0, minf(h.y, u1) - u0, h.z, h.w))
		BK.rubble(c, a + dir * u0, a + dir * u1, y0, p.y, th, hs, k == 0 or k == profile.size() - 1)
		u0 = u1


static func _top_at(profile: Array, u: float) -> float:
	for p: Vector2 in profile:
		if u <= p.x:
			return p.y
	return (profile[profile.size() - 1] as Vector2).y


## Pointed (equilateral) arch opening as stepped holes: width w from u_c, springing at ys, sill y0.
static func arch_holes(u_c: float, w: float, y0: float, ys: float, step := 0.2) -> Array:
	var out: Array = [Vector4(u_c - w * 0.5, u_c + w * 0.5, y0, ys)]
	var apex := w * sqrt(3.0) * 0.5
	var dy := 0.0
	while dy < apex - 0.05:
		var top := minf(dy + step, apex)
		var half := (sqrt(maxf(w * w - top * top, 0.0)) - w * 0.5)
		if half < 0.06:
			break
		out.append(Vector4(u_c - half, u_c + half, ys + dy, ys + top))
		dy = top
	return out


## Dressed stones round the arch on the outer face of wall a→b, plus a sill and jamb stones.
static func arch_ring(c: BK.Ctx, a: Vector2, b: Vector2, th: float, u_c: float, w: float, y0: float, ys: float, top_y: float) -> void:
	var apex := ys + w * sqrt(3.0) * 0.5
	if top_y < apex + 0.15:
		return
	BK._push_wall(c, a, b)
	var n := 7
	for side: float in [1.0, -1.0]:
		var cen := Vector2(u_c + side * w * 0.5, ys)
		for i in n:
			var f := (float(i) + 0.5) / n
			var phi := lerpf(PI, PI * 2.0 / 3.0, f) if side > 0.0 else lerpf(0.0, PI / 3.0, f)
			var rad := w + 0.15
			var pos := cen + Vector2(cos(phi), sin(phi)) * rad
			c.mb.box(c.m.stone_q, Vector3(pos.x, pos.y, th * 0.5 + 0.01), Vector3(0.3, 0.37, 0.12), Basis(Vector3(0, 0, 1), phi), 0.01)
	for sx: float in [-1.0, 1.0]:  # jamb stones
		var yy := y0 + 0.2
		while yy < ys - 0.1:
			c.mb.box(c.m.stone_q, Vector3(u_c + sx * (w * 0.5 + 0.16), yy, th * 0.5 + 0.01), Vector3(0.3, 0.34, 0.12), Basis(), 0.01)
			yy += 0.4
	c.mb.box(c.m.stone_q, Vector3(u_c, y0 - 0.04, th * 0.5 + 0.02), Vector3(w + 0.5, 0.1, 0.3), Basis(), 0.01)
	c.mb.pop()


static func _grave(c: BK.Ctx, at: Vector3, yaw: float, h: float) -> void:
	var r := c.rng
	c.mb.push(Transform3D(Basis(Vector3.UP, yaw) * Basis(Vector3.RIGHT, r.randf_range(-0.12, 0.12)) * Basis(Vector3(0, 0, 1), r.randf_range(-0.1, 0.1)), at))
	c.mb.box(c.stone(), Vector3(0, h * 0.5 - 0.1, 0), Vector3(0.62, h + 0.1, 0.14), Basis(), 0.03)
	c.mb.box(c.stone(), Vector3(0, h - 0.05, 0), Vector3(0.5, 0.16, 0.12), Basis(), 0.04)
	c.mb.pop()
	c.col(at + Vector3(0, h * 0.5, 0), Vector3(0.62, h, 0.3), Basis(Vector3.UP, yaw))


## Ruined chapel on the south ridge: a stone nave and chancel with pointed lancet windows, the west
## gable and bell-cote still standing, the north wall mostly down, roof beams fallen, flagged floor,
## altar, rubble, a stone cross and leaning gravestones. Nave along x, west door at x = -5.
## Origin at the nave's centre; the whole footprint spans x -5.5 .. 9.3 (z +-3.4).
static func chapel(mats: Dictionary, seed_: int) -> Node3D:
	var c := BK.Ctx.new(seed_, mats)
	var r := c.rng
	var hx := 5.0
	var hz := 2.95
	var th := 0.75
	var y0 := -0.55
	# --- nave south wall: three lancets
	var south_p: Array = [Vector2(1.0, 6.3), Vector2(2.6, 6.0), Vector2(3.4, 4.9), Vector2(4.6, 5.8), Vector2(6.0, 6.1), Vector2(7.1, 3.6), Vector2(8.4, 5.2), Vector2(9.2, 6.0), Vector2(10.0, 6.3)]
	var south_h: Array = []
	var wins_s := [2.1, 5.0, 7.9]
	for u: float in wins_s:
		south_h.append_array(arch_holes(u, 0.9, 1.7, 3.6))
	var sa := Vector2(-hx, hz)
	var sb := Vector2(hx, hz)
	ruin_wall(c, sa, sb, y0, south_p, th, south_h)
	for u: float in wins_s:
		arch_ring(c, sa, sb, th, u, 0.9, 1.7, 3.6, _top_at(south_p, u))
	# --- nave north wall: low, one window stump
	var north_p: Array = [Vector2(1.4, 2.2), Vector2(3.0, 1.4), Vector2(4.2, 3.8), Vector2(5.3, 2.6), Vector2(6.6, 4.6), Vector2(7.8, 1.8), Vector2(10.0, 3.2)]
	ruin_wall(c, Vector2(hx, -hz), Vector2(-hx, -hz), y0, north_p, th, arch_holes(5.0, 0.9, 1.7, 3.6))
	# --- west gable: door and a window above, stepped gable rising to the bell-cote
	var wl := hz * 2.0
	var west_p: Array = []
	var uu := 0.0
	while uu < wl - 0.01:
		uu = minf(uu + 0.6, wl)
		var mid := uu - 0.3
		west_p.append(Vector2(uu, 5.9 + (wl * 0.5 - absf(mid - wl * 0.5)) * 0.62))
	var west_h: Array = []
	west_h.append_array(arch_holes(wl * 0.5, 1.5, -0.55, 2.2))
	west_h.append_array(arch_holes(wl * 0.5, 0.8, 4.3, 5.2))
	var wa := Vector2(-hx, -hz)
	var wb := Vector2(-hx, hz)
	ruin_wall(c, wa, wb, y0, west_p, th, west_h)
	arch_ring(c, wa, wb, th, wl * 0.5, 1.5, 0.0, 2.2, _top_at(west_p, wl * 0.5))
	arch_ring(c, wa, wb, th, wl * 0.5, 0.8, 4.3, 5.2, _top_at(west_p, wl * 0.5))
	# bell-cote on the apex: two piers, a pointed top and a bell
	var apex_y := 5.9 + hz * 0.62
	c.mb.push(Transform3D(Basis(Vector3.UP, PI * 0.5), Vector3(-hx, apex_y - 0.4, 0)))
	for sx: float in [-0.42, 0.42]:
		c.mb.box(c.m.stone_q, Vector3(sx, 0.7, 0), Vector3(0.36, 1.4, 0.55), Basis(), 0.015)
	for i in 5:
		var f := float(i) / 4.0
		c.mb.box(c.m.stone_q, Vector3(0, 1.45 + (1.0 - absf(f - 0.5) * 2.0) * 0.28, 0), Vector3(0.9 - absf(f - 0.5) * 1.3, 0.2, 0.55), Basis(), 0.015)
	c.mb.cyl(mats.iron, Vector3(0, 1.2, 0), Vector3(0, 0.62, 0), 0.1, 0.3, 10, 0.01)
	c.mb.cyl(mats.iron, Vector3(-0.42, 1.28, 0), Vector3(0.42, 1.28, 0), 0.03, 0.03, 6)
	c.mb.pop()
	c.col(Vector3(-hx, apex_y + 0.3, 0), Vector3(0.6, 1.4, 1.3))
	# --- nave east wall with the chancel arch
	var east_p: Array = [Vector2(1.3, 6.3), Vector2(2.0, 5.7), Vector2(3.9, 6.6), Vector2(4.6, 6.0), Vector2(5.9, 5.5)]
	var ea := Vector2(hx, hz)
	var eb := Vector2(hx, -hz)
	ruin_wall(c, ea, eb, y0, east_p, th, arch_holes(hz, 2.2, -0.55, 3.3))
	arch_ring(c, ea, eb, th, hz, 2.2, 0.0, 3.3, 6.0)
	# --- chancel
	var chx := 8.8
	var chz := 2.15
	var cth := 0.7
	ruin_wall(c, Vector2(hx, chz), Vector2(chx, chz), y0, [Vector2(1.0, 4.5), Vector2(2.0, 3.4), Vector2(3.8, 4.2)], cth, arch_holes(2.4, 0.6, 1.8, 3.2))
	var ce_p: Array = [Vector2(1.0, 4.2), Vector2(1.7, 5.0), Vector2(2.6, 5.8), Vector2(3.3, 5.0), Vector2(4.3, 4.0)]
	ruin_wall(c, Vector2(chx, chz), Vector2(chx, -chz), y0, ce_p, cth, arch_holes(chz, 1.1, 1.6, 3.8))
	arch_ring(c, Vector2(chx, chz), Vector2(chx, -chz), cth, chz, 1.1, 1.6, 3.8, 5.8)
	ruin_wall(c, Vector2(chx, -chz), Vector2(hx, -chz), y0, [Vector2(1.5, 3.0), Vector2(2.4, 1.2), Vector2(3.8, 2.4)], cth)
	# --- flagged floor: nave and chancel, some stones missing or heaved
	for fx in range(-4, 5):
		for fz in range(-2, 3):
			if r.randf() < 0.22:
				continue
			c.mb.box(c.m.stone_b, Vector3(fx * 0.95 + r.randf_range(-0.04, 0.04), 0.03 + r.randf_range(0.0, 0.05), fz * 0.95 + r.randf_range(-0.04, 0.04)), Vector3(0.9, 0.12, 0.9), Basis(Vector3.UP, r.randf_range(-0.05, 0.05)), 0.02)
	for fx in range(0, 4):
		for fz in range(-1, 2):
			if r.randf() < 0.2:
				continue
			c.mb.box(c.m.stone_b, Vector3(5.85 + fx * 0.95, 0.06, fz * 0.95), Vector3(0.9, 0.14, 0.9), Basis(Vector3.UP, r.randf_range(-0.05, 0.05)), 0.02)
	# altar block with a cracked top slab
	c.mb.box(c.m.stone_q, Vector3(8.0, 0.45, 0), Vector3(0.9, 0.9, 1.7), Basis(), 0.02)
	c.mb.box(c.m.stone_q, Vector3(8.0, 0.97, 0.35), Vector3(1.05, 0.14, 1.0), Basis(Vector3.UP, 0.04), 0.02)
	c.mb.box(c.m.stone_q, Vector3(8.05, 0.99, -0.5), Vector3(1.0, 0.1, 0.62), Basis(Vector3(0, 0, 1), 0.22), 0.02)
	c.col(Vector3(8.0, 0.5, 0), Vector3(0.9, 1.0, 1.7))
	# --- fallen roof timbers and rubble
	for i in 6:
		var p0 := Vector3(r.randf_range(-3.8, 4.0), r.randf_range(0.2, 1.2), r.randf_range(-2.0, 2.0))
		var d := Vector3(r.randf_range(-1.0, 1.0), 0.0, r.randf_range(-1.0, 1.0)).normalized()
		var p1 := p0 + d * r.randf_range(2.2, 4.2) + Vector3(0, r.randf_range(-0.7, 0.2), 0)
		p1.y = maxf(p1.y, 0.25)
		BK.beam(c, mats.oak_grey if i % 2 == 0 else mats.charred, p0, p1, 0.26, 0.3, 0.02)
		c.col((p0 + p1) * 0.5, Vector3(p0.distance_to(p1), 0.3, 0.3), Kit.basis_x(p1 - p0))
	for i in 16:
		var side := 1.0 if r.randf() < 0.5 else -1.0
		var px := r.randf_range(-4.6, 9.0)
		var inside := r.randf() < 0.45
		var pz := side * (r.randf_range(0.8, 2.0) if inside else r.randf_range(3.5, 4.6))
		var rr := r.randf_range(0.28, 0.75)
		c.mb.blob(c.stone(), Vector3(px, rr * 0.25, pz), Vector3(rr * 1.4, rr * 0.7, rr), r.randi() % 997, 0.3, 1.5, 6, 10, Basis(Vector3.UP, r.randf() * TAU), true, 0.7)
		c.col(Vector3(px, rr * 0.25, pz), Vector3(rr * 1.6, rr * 1.0, rr * 1.4))
	# --- west cross, graves
	c.mb.box(c.m.stone_q, Vector3(-8.2, 0.12, 1.4), Vector3(1.0, 0.25, 1.0), Basis(), 0.02)
	c.mb.box(c.m.stone_q, Vector3(-8.2, 0.37, 1.4), Vector3(0.7, 0.25, 0.7), Basis(), 0.02)
	c.mb.box(c.m.stone_q, Vector3(-8.2, 1.4, 1.4), Vector3(0.3, 2.0, 0.3), Basis(Vector3(0, 0, 1), 0.03), 0.015)
	c.mb.box(c.m.stone_q, Vector3(-8.2, 2.05, 1.4), Vector3(0.28, 0.3, 1.0), Basis(), 0.015)
	c.col(Vector3(-8.2, 1.1, 1.4), Vector3(0.9, 2.2, 0.9))
	for i in 11:
		var gx := -4.0 + i * 1.15 + r.randf_range(-0.2, 0.2)
		_grave(c, Vector3(gx, 0.0, hz + 2.1 + r.randf_range(0.0, 2.4)), PI + r.randf_range(-0.25, 0.25), r.randf_range(0.55, 1.1))
	for i in 4:
		_grave(c, Vector3(-6.5 - i * 0.2, 0.0, -hz - 1.4 - i * 1.2), r.randf_range(-0.3, 0.3), r.randf_range(0.5, 0.9))
	return BK.finish(c, "Chapel")


# ---------------------------------------------------------------- old barrow

## Grassed burial mound (radius 7.6, 3 m high) ringed with kerbstones, a crescent facade of upright
## stones with a sealed trilithon portal on +z, a ring of leaning standing stones and a flat altar slab.
## Origin at the mound's centre on the ground. The dome has its own collision, so it can be climbed.
static func barrow(mats: Dictionary, seed_: int) -> Node3D:
	var c := BK.Ctx.new(seed_, mats)
	var r := c.rng
	var R := 7.6
	var H := 3.0
	var prof := PackedVector2Array()
	for i in 13:
		var f := float(i) / 12.0
		prof.append(Vector2(R * (1.0 - f) + 0.01, -0.3 + (H + 0.3) * (0.5 + 0.5 * cos(PI * (1.0 - f)))))
	prof[prof.size() - 1] = Vector2(0.01, H)
	c.mb.lathe(mats.turf, prof, 28, true)
	# kerbstones round the foot (the forecourt side stays open)
	for i in 26:
		var a := TAU * float(i) / 26.0 + r.randf_range(-0.04, 0.04)
		if absf(wrapf(a - PI * 0.5, -PI, PI)) < 1.0:
			continue
		var rr := r.randf_range(0.55, 0.85)
		var kp := Vector3(cos(a) * (R - 0.1), rr * 0.2, sin(a) * (R - 0.1))
		c.mb.blob(mats.stone_a if i % 2 == 0 else mats.stone_c, kp, Vector3(rr * 1.2, rr * 0.8, rr), r.randi() % 997, 0.22, 1.4, 6, 10, Basis(Vector3.UP, -a), true, 0.65)
		c.col(kp + Vector3(0, 0.1, 0), Vector3(rr * 1.3, rr * 1.0, rr * 1.3), Basis(Vector3.UP, -a))
	# facade: upright slabs in a crescent, the portal in the middle
	var fr := 5.7
	for k: int in [-2, -1, 1, 2]:
		var a := PI * 0.5 + k * 0.42
		_menhir(c, Vector3(cos(a) * fr, 0.0, sin(a) * fr), r.randf_range(2.0, 2.9), r.randf_range(0.9, 1.3), -a + PI * 0.5)
	for sx: float in [-1.0, 1.0]:
		_menhir(c, Vector3(sx * 1.1, 0.0, fr), 2.3, 0.7, 0.0)
	c.mb.box(mats.stone_c, Vector3(0, 2.55, fr), Vector3(3.0, 0.6, 0.9), Basis(Vector3(0, 0, 1), 0.015), 0.03)
	c.col(Vector3(0, 2.55, fr), Vector3(3.0, 0.6, 0.9))
	c.mb.box(mats.stone_b, Vector3(0.05, 1.0, fr + 0.05), Vector3(1.6, 2.1, 0.55), Basis(Vector3(1, 0, 0), -0.05), 0.04)
	c.mb.box(mats.dark, Vector3(0, 1.0, fr - 0.45), Vector3(1.5, 2.0, 0.2))
	c.col(Vector3(0, 1.0, fr), Vector3(1.6, 2.1, 0.6))
	# standing stones in a wide ring, one fallen
	for i in 9:
		var a := TAU * float(i) / 9.0 + r.randf_range(-0.08, 0.08)
		var rad := r.randf_range(11.2, 12.4)
		var pos := Vector3(cos(a) * rad, 0.0, sin(a) * rad)
		if i == 4:
			c.mb.blob(mats.stone_b, pos + Vector3(0, 0.45, 0), Vector3(1.7, 0.55, 0.6), 91, 0.12, 1.2, 7, 12, Basis(Vector3.UP, -a + 0.4), true)
			c.col(pos + Vector3(0, 0.5, 0), Vector3(3.2, 1.0, 1.1), Basis(Vector3.UP, -a + 0.4))
		else:
			_menhir(c, pos, r.randf_range(1.9, 3.3), r.randf_range(0.8, 1.2), -a + PI * 0.5)
	# altar slab in the forecourt
	c.mb.box(mats.stone_q, Vector3(0.9, 0.35, 8.6), Vector3(0.5, 0.7, 0.9), Basis(), 0.03)
	c.mb.box(mats.stone_q, Vector3(-0.9, 0.35, 8.6), Vector3(0.5, 0.7, 0.9), Basis(), 0.03)
	c.mb.box(mats.stone_b, Vector3(0, 0.82, 8.6), Vector3(2.9, 0.22, 1.3), Basis(Vector3.UP, 0.05), 0.03)
	c.col(Vector3(0, 0.5, 8.6), Vector3(2.9, 1.0, 1.3))
	var root := BK.finish(c, "Barrow")
	# the mound's own collision: a trimesh of the dome so the slope can be walked
	var dome := BK.Ctx.new(1, mats)
	dome.mb.lathe(mats.turf, prof, 28, true)
	var cs := CollisionShape3D.new()
	cs.name = "Dome"
	cs.shape = dome.mb.build().create_trimesh_shape()
	root.get_node("Collision").add_child(cs)
	return root


## One upright standing stone: a faceted block leaning a little, with its collision.
static func _menhir(c: BK.Ctx, at: Vector3, h: float, w: float, yaw: float) -> void:
	var r := c.rng
	var lean := Basis(Vector3.UP, yaw) * Basis(Vector3.RIGHT, r.randf_range(-0.07, 0.07)) * Basis(Vector3(0, 0, 1), r.randf_range(-0.07, 0.07))
	c.mb.blob(c.stone(), at + Vector3(0, h * 0.45, 0), Vector3(w * 0.55, h * 0.55, w * 0.3), r.randi() % 997, 0.16, 1.3, 7, 10, lean, true)
	c.col(at + Vector3(0, h * 0.45, 0), Vector3(w * 0.9, h * 0.9, w * 0.55), Basis(Vector3.UP, yaw))


# ---------------------------------------------------------------- barrow glade stones (round 6, A8)

## Weathered stones in the glade round the barrow, outside its standing ring (radius 11-12.5): worn, leaning and
## broken, some half sunk in the turf. No carving, no writing, no marks (the barrow's meaning stays open).
## Baked on their own (barrow_stones_0.scn) so the Sallow Mire's barrow is unchanged; the node sits on the Barrow's own
## transform, so these are barrow-frame metres. [angle deg from +x, radius, height, width, tilt rad, kind, ground dy]
## "ground dy" is the ground's height above the barrow origin there (measured on the round-6 terrain).
const BARROW_STONES := [
	[12.0, 15.5, 1.9, 0.9, 0.16, "lean", 1.15],
	[40.0, 17.5, 0.8, 1.3, 0.05, "stump", 0.05],
	[62.0, 14.8, 1.4, 0.8, -0.12, "lean", -0.5],
	[128.0, 15.2, 0.7, 1.2, 0.04, "stump", -1.25],
	[150.0, 17.8, 2.1, 1.0, 0.2, "lean", -3.0],
	[176.0, 14.6, 0.0, 2.3, 0.0, "slab", -1.1],
	[205.0, 18.6, 1.1, 1.1, -0.1, "stump", -1.5],
	[238.0, 15.6, 1.7, 0.85, 0.14, "lean", 0.65],
	[268.0, 19.2, 0.6, 1.5, 0.03, "stump", 4.3],
	[300.0, 16.2, 0.0, 2.0, 0.0, "slab", 3.0],
	[328.0, 14.4, 1.5, 0.9, -0.18, "lean", 1.55],
]


static func barrow_stone_local(k: int) -> Vector3:
	var d: Array = BARROW_STONES[k]
	var a := deg_to_rad(float(d[0]))
	return Vector3(cos(a) * float(d[1]), float(d[6]), sin(a) * float(d[1]))


static func barrow_stones(mats: Dictionary, seed_: int) -> Node3D:
	var c := BK.Ctx.new(seed_, mats)
	var r := c.rng
	for k in BARROW_STONES.size():
		var d: Array = BARROW_STONES[k]
		var at := barrow_stone_local(k)
		var yaw := r.randf() * TAU
		var h: float = d[2]
		var w: float = d[3]
		var tilt: float = d[4]
		var tilt_b := Basis(Vector3.UP, yaw) * Basis(Vector3.RIGHT, tilt) * Basis(Vector3(0, 0, 1), r.randf_range(-0.06, 0.06))
		var mat: Material = mats.stone_a if k % 2 == 0 else mats.stone_c
		match String(d[5]):
			"slab":
				# fallen and sunk: a long low block with a second broken piece beside it
				c.mb.blob(mat, at + Vector3(0, 0.12, 0), Vector3(w * 0.5, 0.26, w * 0.2), r.randi() % 997, 0.14, 1.3, 7, 10, Basis(Vector3.UP, yaw), true)
				c.col(at + Vector3(0, 0.15, 0), Vector3(w, 0.5, w * 0.42), Basis(Vector3.UP, yaw))
				var off := Basis(Vector3.UP, yaw) * Vector3(w * 0.5 + 0.5, 0, 0.3)
				c.mb.blob(mats.stone_b, at + off + Vector3(0, 0.08, 0), Vector3(0.45, 0.22, 0.38), r.randi() % 997, 0.16, 1.3, 6, 9, Basis(Vector3.UP, yaw + 0.7), true)
			"stump":
				# snapped off short and rounded by weather, the foot buried
				c.mb.blob(mat, at + Vector3(0, h * 0.4 - 0.1, 0), Vector3(w * 0.5, h * 0.5, w * 0.34), r.randi() % 997, 0.2, 1.35, 7, 10, tilt_b, true)
				c.col(at + Vector3(0, h * 0.4 - 0.1, 0), Vector3(w * 0.85, h * 0.8, w * 0.6), Basis(Vector3.UP, yaw))
			_:
				# a tall stone gone out of true, narrow and worn, sunk to the knee
				c.mb.blob(mat, at + Vector3(0, h * 0.42 - 0.2, 0), Vector3(w * 0.5, h * 0.55, w * 0.3), r.randi() % 997, 0.18, 1.3, 7, 10, tilt_b, true)
				c.col(at + Vector3(0, h * 0.42 - 0.2, 0), Vector3(w * 0.8, h * 0.9, w * 0.5), Basis(Vector3.UP, yaw))
	return BK.finish(c, "BarrowStones")
