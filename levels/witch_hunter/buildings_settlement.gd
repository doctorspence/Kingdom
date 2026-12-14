extends RefCounted
## Witch-hunter zone, area 5: the settlement (BUILDINGS_PLAN.md section 5, T1-T12).
## One static func per building, plus small helpers for walls with openings, timber
## framing that steps round windows, window trim and shutters, roofs with ridge and
## barge boards, chimneys and doors. Local frame: origin = footprint centre at the lowest
## ground, +Z = the front. Light budget for the whole village: 6 real lights
## (inn sign lantern, inn hearth, forge, hall porch lantern, chapel candles, shop lantern).

const BLD := preload("res://levels/witch_hunter/witch_hunter_bld.gd")
const KIT := preload("res://levels/witch_hunter/witch_hunter_kit.gd")


static func build(k) -> void:
	_inn(k)
	_house_h2(k)
	_cottage_h1(k)
	_granary(k)
	_house_h3(k)
	_shop_h5(k)
	_hall_house_h6(k)
	_smithy(k)
	_aisled_h7(k)
	_hunters_hall(k)
	_lodging_h8(k)
	_byre_h9(k)


# ======================================================================================
# Helpers
# ======================================================================================

## The four wall lines of a rectangle (clockwise seen from above, outward = left normal).
static func _side(r: Rect2, key: String) -> Array:
	var x0 := r.position.x
	var x1 := r.end.x
	var z0 := r.position.y
	var z1 := r.end.y
	match key:
		"f":
			return [Vector2(x0, z1), Vector2(x1, z1)]
		"r":
			return [Vector2(x1, z1), Vector2(x1, z0)]
		"b":
			return [Vector2(x1, z0), Vector2(x0, z0)]
	return [Vector2(x0, z0), Vector2(x0, z1)]


## Position along the wall (local x for f/b, local z for r/l) -> distance from the wall start.
static func _u(r: Rect2, key: String, pos: float) -> float:
	match key:
		"f":
			return pos - r.position.x
		"r":
			return r.end.y - pos
		"b":
			return r.end.x - pos
	return pos - r.position.y


static func _head_rise(h: Array) -> float:
	var style: String = h[4] if h.size() > 4 else "flat"
	match style:
		"arch":
			return h[1] * 0.85
		"lancet":
			return h[1] * 1.2
		"round":
			return h[1] * 0.5
	return 0.0


## Walls of a rectangle with openings. holes: {"f": [[pos, width, sill, spring, style, pane, opts]]}.
static func walls(b: BLD, mb: KIT.MB, mat: Material, r: Rect2, y0: float, y1: float, t: float, holes := {}, only := "frbl", collide := true) -> void:
	for key: String in only:
		var s := _side(r, key)
		var hs := []
		for h: Array in holes.get(key, []):
			var hh := h.duplicate()
			hh[0] = _u(r, key, h[0])
			hs.append(hh)
		b.wall(mb, mat, s[0], s[1], y0, y1, t, hs, collide)


static func _stud(mb: KIT.MB, mat: Material, key: String, p: Vector3, y0: float, y1: float, wid: float, dep: float) -> void:
	if y1 - y0 < 0.05:
		return
	var sx := wid if (key == "f" or key == "b") else dep
	var sz := dep if (key == "f" or key == "b") else wid
	mb.box(mat, Vector3(p.x, (y0 + y1) * 0.5, p.z), Vector3(sx, y1 - y0, sz))


## Timber framing laid over a rectangle's walls. It steps round the openings and puts a
## frame round each one. style: "close" (close studding), "square" (square panels with
## down-braces), "cross" (St Andrew's crosses), "curved" (square panels, big curved braces),
## "plain". `out` = distance of the frame centre from the wall centre line.
static func timber(b: BLD, mb: KIT.MB, mat: Material, r: Rect2, y0: float, y1: float, out: float, style := "close", holes := {}, only := "frbl", post := 0.18, spacing := 0.0) -> void:
	for key: String in only:
		var s := _side(r, key)
		var a: Vector2 = s[0]
		var c: Vector2 = s[1]
		var length := a.distance_to(c)
		if length < 0.3:
			continue
		var dir := (c - a) / length
		var nrm := Vector2(-dir.y, dir.x) * out
		var P := func(u: float, y: float) -> Vector3:
			var p := a + dir * u + nrm
			return Vector3(p.x, y, p.y)
		var hs := []
		for h: Array in holes.get(key, []):
			var u: float = _u(r, key, h[0])
			hs.append([u - h[1] * 0.5 - 0.07, u + h[1] * 0.5 + 0.07, h[2], h[3] + _head_rise(h) + 0.06])
		# Horizontal rails, cut where an opening interrupts them.
		var rails := [y0 + post * 0.5, y1 - post * 0.5]
		if style != "close":
			rails.append((y0 + y1) * 0.5)
		for y: float in rails:
			var cuts := []
			for hh: Array in hs:
				if hh[2] < y + post * 0.5 and hh[3] > y - post * 0.5:
					cuts.append(hh)
			cuts.sort_custom(func(p: Array, q: Array) -> bool: return p[0] < q[0])
			var cur := 0.0
			for cu: Array in cuts:
				if cu[0] - cur > 0.05:
					b.beam(mb, mat, P.call(cur, y), P.call(cu[0], y), Vector2(0.12, post))
				cur = maxf(cur, cu[1])
			if length - cur > 0.05:
				b.beam(mb, mat, P.call(cur, y), P.call(length, y), Vector2(0.12, post))
		# Frames round the openings.
		for hh: Array in hs:
			var sill: float = maxf(hh[2] - 0.04, y0)
			var head: float = minf(hh[3], y1)
			for u: float in [hh[0], hh[1]]:
				var p: Vector3 = P.call(u, 0.0)
				_stud(mb, mat, key, p, sill, head, post * 0.8, 0.12)
			if hh[2] > y0 + 0.3:
				b.beam(mb, mat, P.call(hh[0], hh[2] - 0.06), P.call(hh[1], hh[2] - 0.06), Vector2(0.12, 0.1))
			if hh[3] < y1 - 0.3:
				b.beam(mb, mat, P.call(hh[0], hh[3]), P.call(hh[1], hh[3]), Vector2(0.12, 0.12))
		# Uprights.
		var sp := spacing if spacing > 0.0 else (0.52 if style == "close" else 1.55)
		var bays := maxi(1, roundi(length / sp))
		for i in bays + 1:
			var u := length * i / bays
			var corner := i == 0 or i == bays
			var wd := post * 1.25 if corner else (post * 0.75 if style == "close" else post)
			var segs := [[y0, y1]]
			for hh: Array in hs:
				if u > hh[0] and u < hh[1]:
					var nxt := []
					for sg: Array in segs:
						if hh[2] > sg[0]:
							nxt.append([sg[0], minf(sg[1], hh[2])])
						if hh[3] < sg[1]:
							nxt.append([maxf(sg[0], hh[3]), sg[1]])
					segs = nxt
			var p: Vector3 = P.call(u, 0.0)
			for sg: Array in segs:
				_stud(mb, mat, key, p, sg[0], sg[1], wd, 0.13 if corner else 0.11)
		# Bracing.
		if style == "square" or style == "cross" or style == "curved":
			var mid := (y0 + y1) * 0.5
			for i in bays:
				var u0 := length * i / bays
				var u1 := length * (i + 1) / bays
				var blocked := false
				for hh: Array in hs:
					if hh[1] > u0 and hh[0] < u1:
						blocked = true
				if blocked:
					continue
				if style == "cross":
					b.beam(mb, mat, P.call(u0, y0 + post), P.call(u1, y1 - post), Vector2(0.1, 0.14))
					b.beam(mb, mat, P.call(u1, y0 + post), P.call(u0, y1 - post), Vector2(0.1, 0.14))
				elif style == "curved":
					# Big curved braces: an arc from the post up to the rail, in short straight runs.
					for sd: float in [-1.0, 1.0]:
						var ub := u0 if sd > 0.0 else u1
						var prev := Vector2(ub, mid - 0.15 - (mid - y0) * 0.75)
						for q in range(1, 5):
							var f := float(q) / 4.0
							var cur2 := Vector2(ub + sd * (u1 - u0) * 0.42 * (1.0 - cos(f * PI * 0.5)) * 1.0, mid - 0.15 - (mid - y0) * 0.75 * (1.0 - sin(f * PI * 0.5)))
							b.beam(mb, mat, P.call(prev.x, prev.y), P.call(cur2.x, cur2.y), Vector2(0.11, 0.16))
							prev = cur2
				else:
					if i % 2 == 0:
						b.beam(mb, mat, P.call(u0, y0 + 0.1), P.call(lerpf(u0, u1, 0.55), mid), Vector2(0.1, 0.14))
					else:
						b.beam(mb, mat, P.call(u1, y0 + 0.1), P.call(lerpf(u1, u0, 0.55), mid), Vector2(0.1, 0.14))


## Sills, lintels and shutters for the openings of a rectangle. h[6] options: "s" = open
## shutters either side, "S" = closed shutters over the opening, "b" = iron bars.
static func trim(b: BLD, r: Rect2, holes: Dictionary, t: float, only := "frbl", sill_mat: Material = null, lintel_mat: Material = null) -> void:
	var d: KIT.MB = b.d
	var sillm: Material = sill_mat if sill_mat else b.mat("ashlar")
	var lintm: Material = lintel_mat if lintel_mat else b.mat("wood")
	var plank := b.mat("plank")
	var iron := b.mat("iron")
	for key: String in only:
		var s := _side(r, key)
		var a: Vector2 = s[0]
		var c: Vector2 = s[1]
		var length := a.distance_to(c)
		var dir := (c - a) / length
		var nrm := Vector2(-dir.y, dir.x)
		var P := func(u: float, y: float, o: float) -> Vector3:
			var p := a + dir * u + nrm * o
			return Vector3(p.x, y, p.y)
		for h: Array in holes.get(key, []):
			var u: float = _u(r, key, h[0])
			var wid: float = h[1]
			var sill: float = h[2]
			var spring: float = h[3]
			var style: String = h[4] if h.size() > 4 else "flat"
			var opts: String = h[6] if h.size() > 6 else ""
			var o := t * 0.5
			if sill > 0.0 and not "n" in opts:
				b.beam(d, sillm, P.call(u - wid * 0.5 - 0.14, sill - 0.07, o + 0.07), P.call(u + wid * 0.5 + 0.14, sill - 0.07, o + 0.07), Vector2(0.26, 0.13))
			if style == "flat" and not "n" in opts:
				b.beam(d, lintm, P.call(u - wid * 0.5 - 0.12, spring + 0.09, o + 0.04), P.call(u + wid * 0.5 + 0.12, spring + 0.09, o + 0.04), Vector2(0.16, 0.18))
			var top := spring + _head_rise(h)
			if "s" in opts:
				for sd: float in [-1.0, 1.0]:
					var uu := u + sd * (wid * 0.5 + 0.22)
					_stud(d, plank, key, P.call(uu, 0.0, o + 0.05), sill, spring + 0.05, 0.4, 0.05)
					_stud(d, iron, key, P.call(uu, 0.0, o + 0.09), sill + 0.2, sill + 0.28, 0.4, 0.02)
					_stud(d, iron, key, P.call(uu, 0.0, o + 0.09), spring - 0.3, spring - 0.22, 0.4, 0.02)
			if "S" in opts:
				_stud(d, plank, key, P.call(u, 0.0, o + 0.06), sill - 0.03, top + 0.03, wid + 0.08, 0.06)
				for yy: float in [sill + 0.25, top - 0.25]:
					b.beam(d, iron, P.call(u - wid * 0.45, yy, o + 0.1), P.call(u + wid * 0.45, yy, o + 0.1), Vector2(0.03, 0.07))
			if "b" in opts:
				for q in 3:
					var uu := u + (q - 1) * wid * 0.28
					_stud(d, iron, key, P.call(uu, 0.0, o + 0.03), sill, spring, 0.035, 0.035)


## A ridge beam, plus (for hips) arrises to the corners. Roof frame: centre at eave line.
static func roof_gable(b: BLD, mat: Material, cap: Material, centre: Vector3, w_: float, dd: float, rise: float, along_z := false, over := 0.45, end_over := 0.35, thick := 0.18, hip := 0.0, barge := true) -> void:
	var basis := Basis(Vector3.UP, PI * 0.5) if along_z else Basis.IDENTITY
	b.roof(b.m, mat, centre, w_, dd, rise, over, end_over, thick, hip, basis)
	var hx := w_ * 0.5 + end_over
	var hz := dd * 0.5 + over
	var slope := rise / (dd * 0.5)
	var e := -over * slope
	var ridge_x := maxf(0.0, hx - hz * hip)
	var P := func(x: float, y: float, z: float) -> Vector3: return centre + basis * Vector3(x, y, z)
	b.beam(b.d, cap, P.call(-ridge_x - 0.2, rise + 0.07, 0), P.call(ridge_x + 0.2, rise + 0.07, 0), Vector2(0.24, 0.16))
	if hip > 0.0:
		for sx: float in [-1.0, 1.0]:
			for sz: float in [-1.0, 1.0]:
				b.beam(b.d, cap, P.call(sx * ridge_x, rise + 0.05, 0), P.call(sx * hx, e + 0.05, sz * hz), Vector2(0.16, 0.12))
	elif barge:
		for sx: float in [-1.0, 1.0]:
			for sz: float in [-1.0, 1.0]:
				b.beam(b.d, cap, P.call(sx * (hx + 0.04), e + 0.02, sz * hz), P.call(sx * (hx + 0.04), rise + 0.02, 0), Vector2(0.14, 0.2))


## A slab (roof plane) through four points, `thick` metres thick toward the sky.
static func slab(mb: KIT.MB, mat: Material, p0: Vector3, p1: Vector3, p2: Vector3, p3: Vector3, thick := 0.18) -> void:
	var n := (p1 - p0).cross(p3 - p0).normalized()
	if n.y < 0.0:
		n = -n
	var up := n * thick
	mb.hexa(mat, [p0, p1, p2, p3, p0 + up, p1 + up, p2 + up, p3 + up])


## Chimney stack from y0 up to y1 centred at (x, z): shaft, stepped cap, dark flue.
static func chimney(b: BLD, x: float, z: float, y0: float, y1: float, sx: float, sz: float, mat: Material, flare := true) -> void:
	b.m.box(mat, Vector3(x, (y0 + y1) * 0.5, z), Vector3(sx, y1 - y0, sz))
	b.d.box(b.mat("ashlar"), Vector3(x, y1 + 0.1, z), Vector3(sx + 0.3, 0.2, sz + 0.3))
	b.d.box(b.mat("ashlar"), Vector3(x, y1 + 0.3, z), Vector3(sx + 0.16, 0.2, sz + 0.16))
	b.d.box(b.mat("void"), Vector3(x, y1 + 0.41, z), Vector3(sx * 0.55, 0.03, sz * 0.55))
	if flare:
		b.d.box(b.mat("ashlar"), Vector3(x, y0 + (y1 - y0) * 0.55, z), Vector3(sx + 0.12, 0.12, sz + 0.12))


## Dressed corner stones (long and short alternating) up a corner.
static func quoins(b: BLD, cx: float, cz: float, sx: float, sz: float, y0: float, y1: float, t: float, mat: Material = null) -> void:
	var m: Material = mat if mat else b.mat("ashlar")
	var y := y0
	var i := 0
	while y < y1 - 0.2:
		var hgt := 0.42
		var lx := 0.78 if i % 2 == 0 else 0.42
		var lz := 0.42 if i % 2 == 0 else 0.78
		var px := cx + sx * (t * 0.5 + 0.04 - lx * 0.5)
		var pz := cz + sz * (t * 0.5 + 0.04 - lz * 0.5)
		b.d.box(m, Vector3(px, y + hgt * 0.5, pz), Vector3(lx, hgt - 0.03, lz))
		y += hgt
		i += 1


## Wall mass of a gable end with a framed triangle: the gable plus barge-board timber.
static func gable_frame(b: BLD, plaster: Material, wood: Material, a: Vector2, c: Vector2, y: float, rise: float, t: float, out: float, studs := true) -> void:
	b.gable(b.m, plaster, a, c, y, rise, t)
	var dir := (c - a).normalized()
	var nrm := Vector2(-dir.y, dir.x) * out
	var mid := (a + c) * 0.5
	var len_ := a.distance_to(c)
	var P := func(u: float, yy: float) -> Vector3:
		var p := a + dir * u + nrm
		return Vector3(p.x, yy, p.y)
	if not studs:
		return
	var n := maxi(2, roundi(len_ / 0.6))
	for i in range(1, n):
		var u := len_ * i / n
		var f := 1.0 - absf(u / len_ * 2.0 - 1.0)
		var top := y + rise * f - 0.08
		if top - y > 0.25:
			b.beam(b.d, wood, P.call(u, y), P.call(u, top), Vector2(0.1, 0.1))
	b.beam(b.d, wood, P.call(0.0, y + 0.05), P.call(len_, y + 0.05), Vector2(0.12, 0.14))


## A plank door set in a wall opening: leaf at the wall's mid plane, hood, iron.
static func door_leaf(b: BLD, centre: Vector3, w_: float, h_: float, basis: Basis, arched := false) -> void:
	b.door(b.d, centre, w_, h_, basis, arched)


## A step block or stoop in front of a door (stone).
static func stoop(b: BLD, mat: Material, x: float, z_front: float, y_top: float, width: float, depth: float, toward := Vector2(0, -1), count := 0) -> void:
	var foot_z := z_front + (depth if toward.y < 0 else -depth)
	var g := b.ground(x, foot_z)
	var rise := y_top - g
	if rise < 0.08:
		return
	b.steps(b.d, mat, Vector3(x, g, foot_z), toward, rise, depth, width, count)


## A set of staddle-style posts or a short fence: uprights from a to b.
static func posts(b: BLD, mat: Material, a: Vector3, c: Vector3, n: int, wid := 0.16) -> void:
	for i in n:
		var p := a.lerp(c, float(i) / maxf(1.0, n - 1.0))
		b.d.box(mat, p + Vector3(0, 0.5, 0), Vector3(wid, 1.0, wid))


## Iron-ring door handle plate etc are in BLD.door(); this adds a stone door surround (jambs + lintel).
static func door_surround(b: BLD, mat: Material, x: float, z: float, w_: float, h_: float, y0: float, t: float, front := 1.0, basis := Basis.IDENTITY) -> void:
	var o := t * 0.5 + 0.08
	var jw := 0.3
	for sd: float in [-1.0, 1.0]:
		b.d.box(mat, Vector3(x, y0 + h_ * 0.5, z) + basis * Vector3(sd * (w_ * 0.5 + jw * 0.5), 0, front * (o - t * 0.5)), Vector3(jw, h_ + 0.1, t + 0.16), basis)
	b.d.box(mat, Vector3(x, y0 + h_ + 0.12, z) + basis * Vector3(0, 0, front * (o - t * 0.5)), Vector3(w_ + jw * 2.0, 0.26, t + 0.2), basis)


## Mullions and a transom across a window on a front or back wall.
static func mullions(b: BLD, mat: Material, x: float, z: float, y_sill: float, y_top: float, w_: float, n: int, transom := true, along_x := true) -> void:
	for i in range(1, n):
		var u := -w_ * 0.5 + w_ * i / n
		var p := Vector3(x + (u if along_x else 0.0), (y_sill + y_top) * 0.5, z + (0.0 if along_x else u))
		b.d.box(mat, p, Vector3(0.09, y_top - y_sill, 0.1) if along_x else Vector3(0.1, y_top - y_sill, 0.09))
	if transom:
		var p := Vector3(x, (y_sill + y_top) * 0.58, z)
		b.d.box(mat, p, Vector3(w_, 0.08, 0.1) if along_x else Vector3(0.1, 0.08, w_))


## A stave barrel with iron hoops.
static func barrel(b: BLD, p: Vector3, r := 0.42, h := 0.95) -> void:
	b.d.tube(b.mat("plank"), p, p + Vector3(0, h, 0), r * 0.9, r * 0.9, 8)
	b.d.tube(b.mat("plank"), p + Vector3(0, h * 0.25, 0), p + Vector3(0, h * 0.75, 0), r, r, 8)
	for y: float in [0.18, 0.5, 0.82]:
		var rr := r * (0.92 + 0.08 * sin(y * PI))
		b.d.tube(b.mat("iron"), p + Vector3(0, h * y - 0.02, 0), p + Vector3(0, h * y + 0.03, 0), rr + 0.015, rr + 0.015, 8)


# ======================================================================================
# T1 The inn: H-plan, jettied, close studding, red-brown tile, hanging sign, lit hall
# ======================================================================================

static func _inn(k) -> void:
	var b: BLD = k.begin("Inn", 97.0, 157.5, 270, 12, 10)
	var plaster := b.mat("plaster")
	var wood := b.mat("wood")
	var tile := b.mat("tile")
	var dark := b.mat("dark")
	var stone := b.mat("stone")
	var glow := b.mat("glow")
	var vd := b.mat("void")
	var dim := b.mat("glow_dim")
	var y0 := b.hi + 0.35
	var ya := y0 + 3.8
	var ye := ya + 3.6
	b.plinth(b.m, dark, 0, 0, 12, 10, y0)
	# --- ground floor holes
	var gw := {   # west (south) wing ground floor: x -6..-1.6
		"f": [[-3.8, 1.1, y0 + 1.1, y0 + 2.3, "flat", vd, "s"]],
		"l": [[-3.0, 0.9, y0 + 1.2, y0 + 2.3, "flat", vd, "S"], [1.2, 0.9, y0 + 1.2, y0 + 2.3, "flat", glow, "s"]],
		"b": [[-3.8, 1.0, y0 + 1.2, y0 + 2.3, "flat", vd, "S"]],
	}
	var gn := {   # east (north) wing
		"f": [[3.8, 1.1, y0 + 1.1, y0 + 2.3, "flat", vd, "s"]],
		"r": [[-3.0, 0.9, y0 + 1.2, y0 + 2.3, "flat", vd, "s"], [1.2, 0.9, y0 + 1.2, y0 + 2.3, "flat", vd, "S"]],
		"b": [[3.8, 1.0, y0 + 1.2, y0 + 2.3, "flat", vd, "S"]],
	}
	var gh := {
		"f": [[0.0, 1.6, y0, y0 + 1.34, "arch", null, "n"], [-1.05, 0.0, 0, 0, "flat"]],
	}
	gh["f"].pop_back()
	var uw := {   # upper floors
		"f": [[-3.8, 1.5, ya + 0.95, ya + 2.35, "flat", dim, "s"]],
		"l": [[-3.0, 0.9, ya + 0.95, ya + 2.35, "flat", vd, "s"], [1.2, 0.9, ya + 0.95, ya + 2.35, "flat", vd, "S"]],
		"b": [[-3.8, 0.9, ya + 0.95, ya + 2.35, "flat", vd, "s"]],
	}
	var un := {
		"f": [[3.8, 1.5, ya + 0.95, ya + 2.35, "flat", vd, "s"]],
		"r": [[-3.0, 0.9, ya + 0.95, ya + 2.35, "flat", vd, "S"], [1.2, 0.9, ya + 0.95, ya + 2.35, "flat", dim, "s"]],
		"b": [[3.8, 0.9, ya + 0.95, ya + 2.35, "flat", vd, "s"]],
	}
	var uh := {"f": [[0.0, 2.1, ya + 0.8, ya + 2.5, "flat", glow, ""]]}
	var wings := [
		[Rect2(-6.0, -5.0, 4.4, 10.0), Rect2(-6.0, -5.0, 4.4, 10.6), gw, uw, -3.8],
		[Rect2(1.6, -5.0, 4.4, 10.0), Rect2(1.6, -5.0, 4.4, 10.6), gn, un, 3.8],
	]
	for wg: Array in wings:
		var rg: Rect2 = wg[0]
		var ru: Rect2 = wg[1]
		walls(b, b.m, plaster, rg, y0, ya, 0.3, wg[2])
		walls(b, b.m, plaster, ru, ya, ye, 0.26, wg[3], "frbl", false)
		timber(b, b.d, wood, rg, y0, ya, 0.2, "close", wg[2])
		timber(b, b.d, wood, ru, ya, ye, 0.18, "close", wg[3])
		trim(b, rg, wg[2], 0.3)
		trim(b, ru, wg[3], 0.26)
		var cx: float = wg[4]
		# Jetty: bressummer and joist ends under the overhang.
		b.beam(b.d, wood, Vector3(cx - 2.3, ya - 0.14, 5.4), Vector3(cx + 2.3, ya - 0.14, 5.4), Vector2(0.34, 0.3))
		for i in 9:
			var jx := cx - 2.0 + i * 0.5
			b.d.box(wood, Vector3(jx, ya - 0.08, 5.3), Vector3(0.15, 0.22, 0.7))
		gable_frame(b, plaster, wood, Vector2(cx - 2.2, 5.6), Vector2(cx + 2.2, 5.6), ye, 3.7, 0.28, 0.19)
		gable_frame(b, plaster, wood, Vector2(cx + 2.2, -5.0), Vector2(cx - 2.2, -5.0), ye, 3.7, 0.28, 0.19)
		roof_gable(b, tile, wood, Vector3(cx, ye, 0.3), 10.6, 4.4, 3.7, true, 0.45, 0.4)
		# Attic windows in the gables.
		b.d.box(vd, Vector3(cx, ye + 1.15, 5.77), Vector3(0.6, 0.8, 0.04))
		b.d.box(wood, Vector3(cx, ye + 1.6, 5.79), Vector3(0.8, 0.1, 0.1))
		b.d.box(vd, Vector3(cx, ye + 1.15, -5.17), Vector3(0.6, 0.8, 0.04))
		quoins(b, cx - 2.2, 5.0, -1.0 if cx < 0 else -1.0, 1.0, y0, ya, 0.3, dark)
		quoins(b, cx + 2.2, 5.0, 1.0, 1.0, y0, ya, 0.3, dark)
		quoins(b, cx - 2.2, -5.0, -1.0, -1.0, y0, ya, 0.3, dark)
		quoins(b, cx + 2.2, -5.0, 1.0, -1.0, y0, ya, 0.3, dark)
	# --- the hall between the wings
	var hg := Rect2(-1.6, -2.6, 3.2, 6.2)
	var hu := Rect2(-1.6, -2.6, 3.2, 6.8)
	walls(b, b.m, plaster, hg, y0, ya, 0.3, gh, "fb")
	walls(b, b.m, plaster, hu, ya, ye, 0.26, uh, "fb", false)
	timber(b, b.d, wood, hg, y0, ya, 0.2, "close", gh, "fb")
	timber(b, b.d, wood, hu, ya, ye, 0.18, "close", uh, "fb")
	trim(b, hu, uh, 0.26, "f", b.mat("ashlar"), wood)
	mullions(b, wood, 0.0, 4.26, ya + 0.8, ya + 2.5, 2.1, 4)
	b.beam(b.d, wood, Vector3(-1.6, ya - 0.14, 3.85), Vector3(1.6, ya - 0.14, 3.85), Vector2(0.3, 0.28))
	for i in 6:
		b.d.box(wood, Vector3(-1.3 + i * 0.52, ya - 0.08, 3.9), Vector3(0.15, 0.22, 0.7))
	roof_gable(b, tile, wood, Vector3(0, ye, 0.8), 7.0, 6.8, 3.2, false, 0.45, 0.0, 0.18, 0.0, false)
	# Smoke louvre on the hall ridge.
	var ry := ye + 3.2
	b.m.box(wood, Vector3(0, ry + 0.45, 0.8), Vector3(1.0, 0.9, 1.0))
	for sd: float in [-1.0, 1.0]:
		b.d.box(vd, Vector3(sd * 0.51, ry + 0.45, 0.8), Vector3(0.04, 0.55, 0.7))
		b.d.box(vd, Vector3(0, ry + 0.45, 0.8 + sd * 0.51), Vector3(0.7, 0.55, 0.04))
	b.roof(b.m, tile, Vector3(0, ry + 0.9, 0.8), 1.0, 1.0, 0.55, 0.15, 0.15, 0.1)
	# The front door: pointed stone arch, open leaf, steps.
	b.arch_ring(b.d, b.mat("ashlar"), Vector3(0, y0 + 1.34, 3.6 + 0.04), 1.6, 1.36, 0.3, 0.5, 9)
	for sd: float in [-1.0, 1.0]:
		b.d.box(b.mat("ashlar"), Vector3(sd * 0.95, y0 + 0.67, 3.64), Vector3(0.3, 1.34, 0.5))
	var leaf_basis := Basis(Vector3.UP, PI * 0.5)
	b.door(b.d, Vector3(-0.78, y0, 3.2 - 0.8), 1.6, 2.7, leaf_basis, true)
	var gz := b.ground(0, 6.4)
	b.steps(b.d, stone, Vector3(0, gz, 6.4), Vector2(0, -1), y0 - gz, 1.4, 3.6)
	# --- the hall inside: planks, ceiling beams, a hearth and a table
	b.d.box(b.mat("plank"), Vector3(0, y0 + 0.03, 0.5), Vector3(3.0, 0.06, 5.8))
	b.d.box(wood, Vector3(0, ya - 0.2, 0.5), Vector3(3.0, 0.4, 5.8))
	for i in 5:
		b.d.box(wood, Vector3(0, ya - 0.42, -1.9 + i * 1.3), Vector3(3.0, 0.16, 0.22))
	b.d.box(b.mat("stone"), Vector3(0, y0 + 0.65, -2.2), Vector3(1.9, 1.3, 0.6))
	b.d.box(vd, Vector3(0, y0 + 0.5, -1.88), Vector3(1.2, 0.8, 0.03))
	b.d.box(b.mat("fire"), Vector3(0, y0 + 0.22, -1.86), Vector3(0.7, 0.28, 0.05))
	b.d.box(b.mat("stone"), Vector3(0, y0 + 1.5, -2.15), Vector3(1.5, 0.4, 0.5), Basis.IDENTITY, 0.8)
	b.light(Vector3(0, y0 + 1.3, -1.2), 1.5, 7.0)
	b.d.box(wood, Vector3(0.3, y0 + 0.78, 1.4), Vector3(0.9, 0.08, 2.4))
	for z: float in [0.5, 2.3]:
		for xs: float in [-0.1, 0.7]:
			b.d.box(wood, Vector3(xs, y0 + 0.38, z), Vector3(0.1, 0.76, 0.1))
	b.d.box(wood, Vector3(-0.85, y0 + 0.4, 1.4), Vector3(0.35, 0.06, 2.4))
	# --- chimneys: gable-end stack on the north wing, central stack behind the hall
	chimney(b, 3.8, -5.55, y0 - 0.4, ye + 3.7 + 1.0, 1.3, 1.1, b.mat("stone"))
	b.m.box(b.mat("stone"), Vector3(3.8, y0 + 1.4, -5.45), Vector3(1.7, 2.8, 1.6), Basis.IDENTITY, 0.8)
	chimney(b, 0.0, -3.25, y0 - 0.4, ye + 3.2 + 1.2, 1.4, 1.0, b.mat("stone"))
	# --- hanging sign on an iron bracket on the north wing, lantern beside it
	var by := y0 + 3.15
	b.beam(b.d, b.mat("iron"), Vector3(2.4, by, 5.2), Vector3(2.4, by, 7.0), Vector2(0.07, 0.07))
	b.beam(b.d, b.mat("iron"), Vector3(2.4, by - 0.9, 5.2), Vector3(2.4, by - 0.05, 6.3), Vector2(0.05, 0.05))
	b.d.box(wood, Vector3(2.4, by - 0.62, 6.35), Vector3(0.07, 0.75, 1.0))
	b.d.box(b.mat("cloth_red"), Vector3(2.4, by - 0.62, 6.35), Vector3(0.1, 0.5, 0.78))
	b.d.box(b.mat("glow_dim"), Vector3(2.4, by - 0.5, 6.35), Vector3(0.12, 0.3, 0.12))   # the tallow candle
	b.d.box(b.mat("ashlar"), Vector3(2.4, by - 0.78, 6.35), Vector3(0.12, 0.12, 0.42))
	for dz: float in [-0.4, 0.4]:
		b.d.box(b.mat("iron"), Vector3(2.4, by - 0.12, 6.35 + dz), Vector3(0.03, 0.26, 0.03))
	b.lantern(b.d, Vector3(2.4, by - 0.35, 6.95), true, 1.5, 7.0)
	# Bench and barrels by the door.
	b.d.box(wood, Vector3(-3.8, 0.55, 5.95), Vector3(2.2, 0.1, 0.45))
	for xs: float in [-4.7, -2.9]:
		b.d.box(wood, Vector3(xs, 0.27, 5.95), Vector3(0.12, 0.55, 0.4))
	barrel(b, Vector3(-5.5, b.ground(-5.5, 5.9), 5.9))
	barrel(b, Vector3(-5.9, b.ground(-5.9, 5.3), 5.3), 0.38, 0.85)
	b.keep_out(0, 0, 12.2, 10.2)
	b.finish()


# ---- more helpers ----------------------------------------------------------------------

## walls + timber + trim of one storey of a rectangle.
static func storey(b: BLD, plaster: Material, wood: Material, r: Rect2, y0: float, y1: float, t: float, holes: Dictionary, style: String, collide := true, only := "frbl", post := 0.18) -> void:
	walls(b, b.m, plaster, r, y0, y1, t, holes, only, collide)
	timber(b, b.d, wood, r, y0, y1, t * 0.5 + 0.05, style, holes, only, post)
	trim(b, r, holes, t, only)


## The overhang of an upper floor on side `key` of the lower rectangle: bressummer + joist ends.
static func jetty(b: BLD, mat: Material, r: Rect2, key: String, y: float, depth: float, t := 0.3, inset := 0.2) -> void:
	var s := _side(r, key)
	var a: Vector2 = s[0]
	var c: Vector2 = s[1]
	var length := a.distance_to(c)
	var dir := (c - a) / length
	var nrm := Vector2(-dir.y, dir.x)
	var P := func(u: float, yy: float, o: float) -> Vector3:
		var p := a + dir * u + nrm * o
		return Vector3(p.x, yy, p.y)
	b.beam(b.d, mat, P.call(0.0, y - 0.15, depth - 0.02), P.call(length, y - 0.15, depth - 0.02), Vector2(0.34, 0.3))
	var n := maxi(2, int((length - inset * 2.0) / 0.5))
	for i in n + 1:
		var u := inset + (length - inset * 2.0) * i / n
		var p0: Vector3 = P.call(u, y - 0.08, (t * 0.5 + depth) * 0.5)
		var yaw := atan2(-nrm.x, -nrm.y)
		b.d.box(mat, p0, Vector3(0.15, 0.22, depth - t * 0.5 + 0.1), Basis(Vector3.UP, atan2(nrm.x, nrm.y)))
	# Curved knee brackets under the bressummer.
	for u: float in [0.25, length - 0.25]:
		b.beam(b.d, mat, P.call(u, y - 1.05, t * 0.5 + 0.02), P.call(u, y - 0.3, depth - 0.02), Vector2(0.15, 0.17))


## Horizontal boards (weatherboarding) laid on the walls, skipping the openings.
static func slats(b: BLD, mat: Material, r: Rect2, y0: float, y1: float, out: float, holes: Dictionary, only := "frbl", step := 0.3) -> void:
	for key: String in only:
		var s := _side(r, key)
		var a: Vector2 = s[0]
		var c: Vector2 = s[1]
		var length := a.distance_to(c)
		var dir := (c - a) / length
		var nrm := Vector2(-dir.y, dir.x)
		var cuts := []
		for h: Array in holes.get(key, []):
			var u := _u(r, key, h[0])
			cuts.append([u - h[1] * 0.5 - 0.02, u + h[1] * 0.5 + 0.02, h[2] - 0.05, h[3] + _head_rise(h) + 0.05])
		var y := y0 + step * 0.5
		var i := 0
		while y < y1:
			var o := out + (0.02 if i % 2 else 0.0)
			var segs := [[0.0, length]]
			for cu: Array in cuts:
				if y > cu[2] - 0.15 and y < cu[3] + 0.15:
					var nxt := []
					for sg: Array in segs:
						if cu[0] > sg[0]:
							nxt.append([sg[0], minf(sg[1], cu[0])])
						if cu[1] < sg[1]:
							nxt.append([maxf(sg[0], cu[1]), sg[1]])
					segs = nxt
			for sg: Array in segs:
				if sg[1] - sg[0] > 0.1:
					var p0: Vector2 = a + dir * sg[0] + nrm * o
					var p1: Vector2 = a + dir * sg[1] + nrm * o
					b.beam(b.d, mat, Vector3(p0.x, y, p0.y), Vector3(p1.x, y, p1.y), Vector2(0.07 + (0.03 if i % 2 else 0.0), step * 1.04))
			y += step
			i += 1


## A curved timber brace (quadratic curve) from a post up to a rail.
static func arc_brace(b: BLD, mat: Material, a: Vector3, c: Vector3, ctrl: Vector3, size := Vector2(0.12, 0.17), segs := 5) -> void:
	var prev := a
	for i in range(1, segs + 1):
		var t := float(i) / segs
		var p := a * (1.0 - t) * (1.0 - t) + ctrl * 2.0 * t * (1.0 - t) + c * t * t
		b.beam(b.d, mat, prev, p, size)
		prev = p


## A convex polygon wall panel in a vertical plane x = const (pts: Vector2(z, y)), thickness t.
static func poly_x(mb: KIT.MB, mat: Material, x: float, pts: Array, t: float) -> void:
	var inside := Vector3(x, 0.0, 0.0)
	for p: Vector2 in pts:
		inside.y += p.y / pts.size()
		inside.z += p.x / pts.size()
	for s: float in [-1.0, 1.0]:
		for i in range(1, pts.size() - 1):
			mb.tri(mat, Vector3(x + s * t * 0.5, pts[0].y, pts[0].x), Vector3(x + s * t * 0.5, pts[i].y, pts[i].x), Vector3(x + s * t * 0.5, pts[i + 1].y, pts[i + 1].x), inside)
	for i in pts.size():
		var j := (i + 1) % pts.size()
		mb.quad(mat, Vector3(x - t * 0.5, pts[i].y, pts[i].x), Vector3(x + t * 0.5, pts[i].y, pts[i].x), Vector3(x + t * 0.5, pts[j].y, pts[j].x), Vector3(x - t * 0.5, pts[j].y, pts[j].x), inside)


## A small gabled dormer with a window, on the front (+Z) slope of a ridge-along-X roof.
## cx: x centre, z_front: front plane, y_base: wall bottom there, h: wall height.
static func dormer(b: BLD, cx: float, z_front: float, y_base: float, h: float, wid: float, roof_mat: Material, plaster: Material, wood: Material, pane: Material, length := 1.6) -> void:
	var yt := y_base + h
	var hw := wid * 0.5
	for sd: float in [-1.0, 1.0]:
		b.d.box(plaster, Vector3(cx + sd * (hw - 0.07), (y_base - 0.6 + yt) * 0.5, z_front - length * 0.5), Vector3(0.14, h + 0.6, length))
	b.d.box(plaster, Vector3(cx, y_base + h * 0.2, z_front), Vector3(wid, h * 0.4, 0.16))
	b.d.box(plaster, Vector3(cx, yt - 0.2, z_front), Vector3(wid, 0.4, 0.16))
	b.d.box(pane, Vector3(cx, y_base + h * 0.62, z_front + 0.02), Vector3(wid - 0.5, h * 0.42, 0.03))
	for xs: float in [-1.0, 1.0]:
		b.d.box(wood, Vector3(cx + xs * (wid * 0.5 - 0.2), y_base + h * 0.5, z_front + 0.04), Vector3(0.1, h, 0.12))
	b.d.box(b.mat("ashlar"), Vector3(cx, y_base + h * 0.4 - 0.05, z_front + 0.1), Vector3(wid - 0.2, 0.1, 0.2))
	b.gable(b.d, plaster, Vector2(cx - hw, z_front), Vector2(cx + hw, z_front), yt, wid * 0.6, 0.16)
	var r0 := Vector3(cx, yt + wid * 0.6, z_front + 0.25)
	var r1 := Vector3(cx, yt + wid * 0.6, z_front - length)
	slab(b.d, roof_mat, Vector3(cx - hw - 0.2, yt - 0.2, z_front + 0.25), Vector3(cx - hw - 0.2, yt - 0.2, z_front - length), Vector3(cx, yt + wid * 0.6 + 0.12, z_front - length), Vector3(cx, yt + wid * 0.6 + 0.12, z_front + 0.25), 0.1)
	slab(b.d, roof_mat, Vector3(cx + hw + 0.2, yt - 0.2, z_front + 0.25), Vector3(cx + hw + 0.2, yt - 0.2, z_front - length), Vector3(cx, yt + wid * 0.6 + 0.12, z_front - length), Vector3(cx, yt + wid * 0.6 + 0.12, z_front + 0.25), 0.1)
	b.beam(b.d, wood, r0, r1, Vector2(0.18, 0.14))


# ======================================================================================
# T2 House H2: gable-fronted town house, double jetty, steep stone-slate
# ======================================================================================

static func _house_h2(k) -> void:
	var b: BLD = k.begin("House H2", 94.0, 169.9, 180, 6, 8.5)
	var plaster := b.mat("plaster")
	var wood := b.mat("wood")
	var vd := b.mat("void")
	var y0 := b.hi + 0.3
	var ya := y0 + 3.2
	var yb := ya + 2.9
	var yc := yb + 2.5
	b.plinth(b.m, b.mat("stone"), 0, 0, 6, 8.5, y0)
	var g := Rect2(-3, -4.25, 6, 8.5)
	var f1 := Rect2(-3, -4.25, 6, 8.9)
	var f2 := Rect2(-3, -4.25, 6, 9.3)
	var hg := {
		"f": [[0.0, 1.3, y0, y0 + 2.5, "flat", null, "n"]],
		"l": [[-1.8, 0.8, y0 + 1.1, y0 + 2.2, "flat", vd, "s"], [1.6, 0.8, y0 + 1.1, y0 + 2.2, "flat", vd, "S"]],
		"r": [[-1.8, 0.8, y0 + 1.1, y0 + 2.2, "flat", vd, "S"], [1.6, 0.8, y0 + 1.1, y0 + 2.2, "flat", vd, "s"]],
		"b": [[0.0, 1.0, y0 + 1.1, y0 + 2.2, "flat", vd, "s"]],
	}
	var h1 := {
		"f": [[0.0, 1.9, ya + 0.85, ya + 2.2, "flat", vd, "s"]],
		"l": [[-1.8, 0.8, ya + 0.8, ya + 2.1, "flat", vd, "s"], [1.6, 0.8, ya + 0.8, ya + 2.1, "flat", vd, "s"]],
		"r": [[-1.8, 0.8, ya + 0.8, ya + 2.1, "flat", vd, "s"], [1.6, 0.8, ya + 0.8, ya + 2.1, "flat", vd, "S"]],
		"b": [[0.0, 1.0, ya + 0.8, ya + 2.1, "flat", vd, "s"]],
	}
	var h2 := {
		"f": [[0.0, 1.3, yb + 0.55, yb + 1.85, "flat", vd, "s"]],
		"l": [[-0.2, 0.8, yb + 0.55, yb + 1.8, "flat", vd, "S"]],
		"r": [[-0.2, 0.8, yb + 0.55, yb + 1.8, "flat", vd, "s"]],
		"b": [[0.0, 0.9, yb + 0.55, yb + 1.8, "flat", vd, "s"]],
	}
	storey(b, plaster, wood, g, y0, ya, 0.3, hg, "close")
	storey(b, plaster, wood, f1, ya, yb, 0.28, h1, "close", false)
	storey(b, plaster, wood, f2, yb, yc, 0.26, h2, "close", false)
	jetty(b, wood, g, "f", ya, 0.4)
	jetty(b, wood, f1, "f", yb, 0.4)
	gable_frame(b, plaster, wood, Vector2(-3, 5.05), Vector2(3, 5.05), yc, 3.5, 0.26, 0.17)
	gable_frame(b, plaster, wood, Vector2(3, -4.25), Vector2(-3, -4.25), yc, 3.5, 0.26, 0.17)
	roof_gable(b, b.mat("slate"), b.mat("lead"), Vector3(0, yc, 0.4), 9.3, 6.0, 3.5, true, 0.4, 0.35, 0.2)
	# Loft door and hoist beam in the street gable.
	b.d.box(b.mat("plank"), Vector3(0, yc + 1.0, 5.2), Vector3(0.9, 1.25, 0.08))
	b.d.box(b.mat("iron"), Vector3(0, yc + 1.0, 5.26), Vector3(0.86, 0.05, 0.02))
	b.beam(b.d, wood, Vector3(0, yc + 2.55, 5.0), Vector3(0, yc + 2.55, 6.1), Vector2(0.17, 0.2))
	b.d.tube(b.mat("iron"), Vector3(-0.1, yc + 2.35, 5.9), Vector3(0.1, yc + 2.35, 5.9), 0.1, 0.1, 6)
	# Door: plank leaf, timber surround, a pent hood.
	b.door(b.d, Vector3(0, y0, 4.23), 1.3, 2.5, Basis.IDENTITY, false)
	door_surround(b, wood, 0.0, 4.25, 1.3, 2.5, y0, 0.3)
	stoop(b, b.mat("stone"), 0.0, 4.6, y0, 1.8, 0.9)
	# Oriel-ish sill shelf on the first floor, a lantern bracket for the path.
	b.d.box(b.mat("ashlar"), Vector3(0, ya + 0.78, 4.85), Vector3(2.2, 0.1, 0.34))
	# A central stack through the ridge, offset.
	chimney(b, 0.9, -1.8, yb + 1.0, yc + 3.5 + 1.0, 1.1, 1.5, b.mat("stone"))
	b.keep_out(0, 0, 6.2, 8.8)
	b.finish()


# ======================================================================================
# T3 House H1: cruck cottage, limewashed wattle, thatch hipped low
# ======================================================================================

static func _cottage_h1(k) -> void:
	var b: BLD = k.begin("House H1", 85.75, 170.5, 180, 7, 6)
	var lime := b.mat("lime")
	var wood := b.mat("wood")
	var vd := b.mat("void")
	var y0 := b.hi + 0.25
	var ye := y0 + 3.0
	b.plinth(b.m, b.mat("rock"), 0, 0, 7, 6, y0 + 0.45, 0.15)
	var r := Rect2(-3.5, -3.0, 7, 6)
	var holes := {
		"f": [[0.0, 1.1, y0 + 0.45, y0 + 2.4, "flat", vd, "n"], [-2.3, 0.8, y0 + 1.2, y0 + 2.0, "flat", b.mat("glow_dim"), "s"]],
		"r": [[0.6, 0.7, y0 + 1.2, y0 + 2.0, "flat", vd, "S"]],
		"l": [[-0.6, 0.7, y0 + 1.2, y0 + 2.0, "flat", vd, "s"]],
		"b": [[1.2, 0.7, y0 + 1.2, y0 + 2.0, "flat", vd, "S"]],
	}
	walls(b, b.m, lime, r, y0 + 0.45, ye, 0.5, holes)
	timber(b, b.d, wood, r, y0 + 0.45, ye, 0.3, "plain", holes, "frbl", 0.15, 1.8)
	trim(b, r, holes, 0.5, "frbl", b.mat("rock"), wood)
	# Exposed cruck blades on the front and back faces: curved, from sill to wall plate.
	for zz: float in [3.3, -3.3]:
		for xs: float in [-1.0, 1.0]:
			var pts := [Vector3(xs * 2.75, y0 + 0.5, zz), Vector3(xs * 2.35, y0 + 1.4, zz), Vector3(xs * 2.0, y0 + 2.1, zz), Vector3(xs * 1.7, y0 + 2.45, zz)]
			for i in 3:
				b.beam(b.d, wood, pts[i], pts[i + 1], Vector2(0.2, 0.3))
		b.beam(b.d, wood, Vector3(-1.9, y0 + 2.2, zz), Vector3(1.9, y0 + 2.2, zz), Vector2(0.16, 0.2))
	# Daub has fallen off in one place: bare wattle.
	for i in 6:
		b.d.box(wood, Vector3(1.6 + i * 0.13, y0 + 1.3, 3.27), Vector3(0.05, 0.9, 0.05))
	for j in 4:
		b.d.box(wood, Vector3(1.9, y0 + 0.9 + j * 0.24, 3.28), Vector3(0.8, 0.045, 0.045))
	roof_gable(b, b.mat("thatch"), b.mat("thatch"), Vector3(0, ye, 0), 7.0, 6.0, 4.3, false, 0.55, 0.55, 0.55, 0.9, false)
	# Smoke hood on the ridge.
	b.m.box(b.mat("thatch"), Vector3(0, ye + 4.3 + 0.1, 0), Vector3(0.9, 0.5, 0.7))
	b.d.box(vd, Vector3(0, ye + 4.3 + 0.1, 0.36), Vector3(0.5, 0.25, 0.03))
	# Closed door: leaf flush with the outer face (it sat deep in the reveal, in shadow), collision.
	b.door(b.d, Vector3(0, y0 + 0.45, 3.3), 1.1, 1.95, Basis.IDENTITY, false)
	b.solid(Vector3(0, y0 + 1.42, 3.0), Vector3(1.1, 1.95, 0.5))
	door_surround(b, wood, 0.0, 3.0, 1.1, 1.95, y0 + 0.45, 0.5)
	stoop(b, b.mat("rock"), 0.0, 3.35, y0 + 0.45, 1.5, 0.8)
	barrel(b, Vector3(2.7, b.ground(2.7, 3.9), 3.9), 0.36, 0.8)
	b.keep_out(0, 0, 7.2, 6.2)
	b.finish()


# ======================================================================================
# T4 Granary on staddle stones, weatherboarded, half-hipped thatch
# ======================================================================================

static func _granary(k) -> void:
	var b: BLD = k.begin("Granary", 82.0, 159.0, 0, 6.5, 5)
	var plank := b.mat("plank")
	var wood := b.mat("wood")
	var rock := b.mat("rock")
	var vd := b.mat("void")
	var y0 := b.hi + 0.95
	var ye := y0 + 2.7
	var r := Rect2(-3.25, -2.5, 6.5, 5.0)
	# Staddle stones: stalk and mushroom cap, nine of them, and the sill frame on top.
	for xs: float in [-2.6, 0.0, 2.6]:
		for zs: float in [-1.8, 0.0, 1.8]:
			var gy := b.ground(xs, zs) - 0.4
			b.m.tube(rock, Vector3(xs, gy, zs), Vector3(xs, y0 - 0.3, zs), 0.27, 0.2, 7)
			b.m.box(rock, Vector3(xs, y0 - 0.22, zs), Vector3(1.0, 0.2, 1.0), Basis.IDENTITY, 0.8)
			b.solid(Vector3(xs, y0 * 0.5 - 0.3, zs), Vector3(0.7, y0 - 0.5, 0.7))
	for zs: float in [-2.2, 0.0, 2.2]:
		b.m.box(wood, Vector3(0, y0 - 0.45, zs), Vector3(6.6, 0.22, 0.3))
	for xs: float in [-3.1, -1.6, 0.0, 1.6, 3.1]:
		b.d.box(wood, Vector3(xs, y0 - 0.2, 0), Vector3(0.2, 0.2, 5.0))
	b.m.box(plank, Vector3(0, y0 - 0.05, 0), Vector3(6.6, 0.1, 5.1))
	b.solid(Vector3(0, y0 - 0.2, 0), Vector3(6.6, 0.4, 5.1))
	var holes := {
		"f": [[0.0, 1.2, y0, y0 + 2.2, "flat", vd, "n"]],
		"r": [[0.0, 0.25, y0 + 1.5, y0 + 2.3, "flat", vd, "n"], [-1.2, 0.25, y0 + 1.5, y0 + 2.3, "flat", vd, "n"], [1.2, 0.25, y0 + 1.5, y0 + 2.3, "flat", vd, "n"]],
		"l": [[0.0, 0.25, y0 + 1.5, y0 + 2.3, "flat", vd, "n"], [-1.2, 0.25, y0 + 1.5, y0 + 2.3, "flat", vd, "n"], [1.2, 0.25, y0 + 1.5, y0 + 2.3, "flat", vd, "n"]],
		"b": [[-1.6, 0.25, y0 + 1.5, y0 + 2.3, "flat", vd, "n"], [1.6, 0.25, y0 + 1.5, y0 + 2.3, "flat", vd, "n"]],
	}
	walls(b, b.m, plank, r, y0, ye, 0.22, holes)
	slats(b, plank, r, y0, ye, 0.14, holes, "frbl", 0.32)
	for sx: float in [-1.0, 1.0]:
		for sz: float in [-1.0, 1.0]:
			b.d.box(wood, Vector3(sx * 3.3, (y0 + ye) * 0.5, sz * 2.55), Vector3(0.22, ye - y0, 0.22))
	b.beam(b.d, wood, Vector3(-3.3, ye - 0.1, 2.55), Vector3(3.3, ye - 0.1, 2.55), Vector2(0.2, 0.22))
	roof_gable(b, b.mat("thatch"), b.mat("thatch"), Vector3(0, ye, 0), 6.5, 5.0, 3.2, false, 0.6, 0.55, 0.45, 0.5, false)
	# Small gablet (smoke / air) in each half-hip.
	for sx: float in [-1.0, 1.0]:
		b.d.box(wood, Vector3(sx * 1.85, ye + 3.2 - 0.15, 0), Vector3(0.12, 0.55, 0.9))
	# Door with ironwork, loose timber steps down, a hoist beam.
	# Closed (locked) granary door: leaf flush with the outer face, collision.
	b.door(b.d, Vector3(0, y0, 2.68), 1.2, 2.2, Basis.IDENTITY, false)
	b.solid(Vector3(0, y0 + 1.1, 2.5), Vector3(1.2, 2.2, 0.3))
	for xs: float in [-0.75, 0.75]:
		b.d.box(wood, Vector3(xs, y0 + 1.1, 2.6), Vector3(0.16, 2.3, 0.16))
	b.d.box(wood, Vector3(0, y0 + 2.28, 2.6), Vector3(1.7, 0.18, 0.16))
	b.d.box(plank, Vector3(0, y0 + 0.04, 3.0), Vector3(1.5, 0.1, 1.0))
	var gz := b.ground(0, 5.6)
	b.steps(b.d, plank, Vector3(0, gz, 5.6), Vector2(0, -1), y0 - gz, 2.1, 1.0, 5)
	b.d.box(wood, Vector3(-0.55, y0 - 0.4, 4.4), Vector3(0.1, 0.1, 2.3), Basis(Vector3.RIGHT, -0.38))
	b.keep_out(0, 0, 6.8, 5.4)
	b.finish()


# ======================================================================================
# T5 House H3: junction corner house, rubble ground floor, jettied on two sides
# ======================================================================================

static func _house_h3(k) -> void:
	var b: BLD = k.begin("House H3", 116.35, 171.7, 52, 8, 6.5)
	var plaster := b.mat("plaster")
	var wood := b.mat("wood")
	var stone := b.mat("stone")
	var vd := b.mat("void")
	var y0 := b.hi + 0.35
	var ya := y0 + 3.5
	var ye := ya + 3.3
	b.plinth(b.m, b.mat("dark"), 0, 0, 8, 6.5, y0)
	# Stepped footing at the front where the ground falls away.
	b.m.box(b.mat("dark"), Vector3(0, y0 - 0.25, 3.5), Vector3(8.6, 0.5, 0.5))
	var g := Rect2(-4, -3.25, 8, 6.5)
	var u := Rect2(-4, -3.25, 8.5, 7.25)
	var hg := {
		"f": [[0.0, 1.4, y0, y0 + 2.1, "round", vd, "n"], [-2.6, 0.7, y0 + 1.3, y0 + 2.3, "flat", vd, "b"], [2.6, 0.7, y0 + 1.3, y0 + 2.3, "flat", vd, "b"]],
		"r": [[-0.5, 0.7, y0 + 1.3, y0 + 2.3, "flat", vd, "b"], [1.5, 0.7, y0 + 1.3, y0 + 2.3, "flat", vd, "b"]],
		"l": [[0.0, 0.7, y0 + 1.3, y0 + 2.3, "flat", vd, "b"]],
		"b": [[0.0, 0.7, y0 + 1.3, y0 + 2.3, "flat", vd, "b"]],
	}
	var hu := {
		"f": [[-2.2, 1.3, ya + 0.85, ya + 2.25, "flat", vd, "s"], [0.0, 1.0, ya + 0.85, ya + 2.25, "flat", vd, "S"], [2.2, 1.3, ya + 0.85, ya + 2.25, "flat", vd, "s"]],
		"r": [[-0.8, 1.3, ya + 0.85, ya + 2.25, "flat", vd, "s"], [1.8, 1.3, ya + 0.85, ya + 2.25, "flat", vd, "s"]],
		"l": [[0.0, 1.0, ya + 0.85, ya + 2.25, "flat", vd, "S"]],
		"b": [[0.0, 1.0, ya + 0.85, ya + 2.25, "flat", vd, "s"]],
	}
	walls(b, b.m, stone, g, y0, ya, 0.5, hg)
	trim(b, g, hg, 0.5, "frbl", b.mat("ashlar"), b.mat("ashlar"))
	for sx: float in [-1.0, 1.0]:
		for sz: float in [-1.0, 1.0]:
			quoins(b, sx * 4.0, sz * 3.25, sx, sz, y0, ya, 0.5)
	b.arch_ring(b.d, b.mat("ashlar"), Vector3(0, y0 + 2.1, 3.3), 1.4, 0.7, 0.28, 0.6, 7, Basis.IDENTITY, "round")
	storey(b, plaster, wood, u, ya, ye, 0.28, hu, "square", false)
	# String course of the ground floor and the two jetties (front and right).
	jetty(b, wood, g, "f", ya, 0.5, 0.5)
	jetty(b, wood, g, "r", ya, 0.5, 0.5)
	# Carved corner post at the front-right corner.
	var cp := Vector3(4.3, 0, 3.55)
	b.d.box(wood, Vector3(cp.x, ya + 1.85, cp.z), Vector3(0.36, 3.5, 0.36))
	b.d.box(wood, Vector3(cp.x, ya - 0.4, cp.z), Vector3(0.5, 0.7, 0.5), Basis.IDENTITY, 0.7)
	b.d.box(b.mat("plank"), Vector3(cp.x, ya + 1.0, cp.z), Vector3(0.46, 0.3, 0.46))
	b.d.box(b.mat("plank"), Vector3(cp.x, ya + 2.1, cp.z), Vector3(0.46, 0.3, 0.46))
	b.d.box(b.mat("plank"), Vector3(cp.x, ya + 3.0, cp.z), Vector3(0.46, 0.22, 0.46))
	roof_gable(b, b.mat("tile"), b.mat("tile"), Vector3(0.25, ye, 0.5), 8.5, 7.25, 3.5, false, 0.45, 0.35, 0.18, 1.0)
	# Stack in the roof, clay-pot top.
	# Stack rises from the ground-floor hearth (it started just under the roof and hung in the attic).
	chimney(b, -1.7, -1.3, y0, ye + 3.5 + 0.2, 1.1, 1.0, stone)
	b.door(b.d, Vector3(0, y0, 3.55), 1.4, 2.1, Basis.IDENTITY, false)
	b.solid(Vector3(0, y0 + 1.05, 3.25), Vector3(1.4, 2.1, 0.5))
	var gz := b.ground(0, 4.2)
	if y0 - gz > 0.08:
		b.steps(b.d, stone, Vector3(0, gz, 4.2), Vector2(0, -1), y0 - gz, 0.95, 2.0)
	b.keep_out(0, 0, 8.5, 7.0)
	b.finish()


# ======================================================================================
# T6 House H5: shop house, square frame with curved braces, drop-down shutter counters
# ======================================================================================

static func _shop_h5(k) -> void:
	var b: BLD = k.begin("House H5", 126.5, 168.75, 0, 7, 7.5)
	var plaster := b.mat("plaster")
	var wood := b.mat("wood")
	var plank := b.mat("plank")
	var vd := b.mat("void")
	var y0 := b.hi + 0.3
	var ye := y0 + 3.6
	var yl := y0 + 2.3
	var R := y0 + 7.7
	b.plinth(b.m, b.mat("stone"), 0, 0, 7, 7.5, y0)
	var r := Rect2(-3.5, -3.75, 7.0, 7.5)
	var holes := {
		"f": [[0.0, 1.2, y0, y0 + 2.5, "flat", vd, "n"], [-2.2, 2.0, y0 + 1.1, y0 + 2.4, "flat", vd, "n"], [2.2, 2.0, y0 + 1.1, y0 + 2.4, "flat", vd, "n"]],
		"r": [[-0.5, 0.8, y0 + 1.2, y0 + 2.3, "flat", vd, "s"]],
		"l": [[-0.5, 0.8, y0 + 1.2, y0 + 2.3, "flat", vd, "S"]],
	}
	walls(b, b.m, plaster, r, y0, ye, 0.3, holes, "fr")
	walls(b, b.m, plaster, r, y0, yl, 0.3, holes, "bl")
	timber(b, b.d, wood, r, y0, ye, 0.2, "square", holes, "fr")
	timber(b, b.d, wood, r, y0, yl, 0.2, "square", holes, "bl")
	trim(b, r, holes, 0.3, "frbl")
	# Gable ends: wall up to the catslide roof outline.
	for sx: float in [-1.0, 1.0]:
		poly_x(b.m, plaster, sx * 3.5, [Vector2(3.75, ye), Vector2(0.9, R), Vector2(-3.75, yl), Vector2(-3.75, ye - 0.01)], 0.3)
	# Curved braces beside the door and at the corners (front face).
	for sd: float in [-1.0, 1.0]:
		arc_brace(b, wood, Vector3(sd * 0.75, y0 + 1.3, 3.9), Vector3(sd * 1.6, ye - 0.1, 3.9), Vector3(sd * 0.75, ye - 0.1, 3.9), Vector2(0.12, 0.2))
		arc_brace(b, wood, Vector3(sd * 3.45, y0 + 1.2, 3.9), Vector3(sd * 2.75, ye - 0.1, 3.9), Vector3(sd * 3.45, ye - 0.1, 3.9), Vector2(0.12, 0.2))
	# Catslide: short front slope, long back slope down to the low back wall.
	var hx := 3.9
	slab(b.m, b.mat("shingle"), Vector3(-hx, ye - 0.5, 4.2), Vector3(hx, ye - 0.5, 4.2), Vector3(hx, R, 0.9), Vector3(-hx, R, 0.9), 0.2)
	slab(b.m, b.mat("shingle"), Vector3(-hx, R, 0.9), Vector3(hx, R, 0.9), Vector3(hx, yl - 0.2, -4.2), Vector3(-hx, yl - 0.2, -4.2), 0.2)
	b.beam(b.d, wood, Vector3(-hx, R + 0.1, 0.9), Vector3(hx, R + 0.1, 0.9), Vector2(0.24, 0.16))
	# A dormer window in the front slope.
	var dz := 3.0
	var dy := ye - 0.5 + (4.2 - dz) / (4.2 - 0.9) * (R - ye + 0.5)
	dormer(b, 0.0, dz, dy - 0.1, 1.5, 1.8, b.mat("shingle"), plaster, wood, vd, 1.2)
	# Door, drop-down counters, raised awning shutters, chains.
	b.door(b.d, Vector3(0, y0, 3.95), 1.2, 2.5, Basis.IDENTITY, false)
	b.solid(Vector3(0, y0 + 1.25, 3.75), Vector3(1.2, 2.5, 0.3))
	door_surround(b, wood, 0.0, 3.75, 1.2, 2.5, y0, 0.3)
	for sd: float in [-1.0, 1.0]:
		var cx := sd * 2.2
		b.d.box(plank, Vector3(cx, y0 + 1.05, 4.2), Vector3(2.0, 0.07, 0.8))
		for dx: float in [-0.9, 0.9]:
			b.d.box(b.mat("iron"), Vector3(cx + dx, y0 + 1.6, 4.58), Vector3(0.025, 1.0, 0.025), Basis(Vector3.RIGHT, 0.0))
		slab(b.d, plank, Vector3(cx - 1.05, y0 + 2.5, 3.9), Vector3(cx + 1.05, y0 + 2.5, 3.9), Vector3(cx + 1.05, y0 + 3.0, 4.9), Vector3(cx - 1.05, y0 + 3.0, 4.9), 0.07)
		for dx: float in [-0.95, 0.95]:
			b.d.box(wood, Vector3(cx + dx, y0 + 2.05, 4.85), Vector3(0.07, 1.9, 0.07))
		# a few wares on the counter
		b.d.box(b.mat("canvas"), Vector3(cx - 0.4, y0 + 1.25, 4.2), Vector3(0.5, 0.3, 0.4))
		barrel(b, Vector3(cx + 0.5, y0 + 1.09, 4.25), 0.18, 0.35)
	# Shop lantern on a bracket by the door (the sixth real light).
	b.beam(b.d, b.mat("iron"), Vector3(1.2, y0 + 3.0, 3.95), Vector3(1.2, y0 + 3.0, 4.6), Vector2(0.06, 0.06))
	b.lantern(b.d, Vector3(1.2, y0 + 2.7, 4.6), true, 1.3, 6.0)
	# Stack at the east gable end.
	chimney(b, 3.9, -1.0, y0 - 0.4, R + 0.6, 1.0, 1.4, b.mat("stone"))
	b.m.box(b.mat("stone"), Vector3(3.9, y0 + 1.4, -1.0), Vector3(1.4, 2.8, 1.8), Basis.IDENTITY, 0.85)
	stoop(b, b.mat("stone"), 0.0, 4.0, y0, 2.2, 0.8)
	b.keep_out(0, 0, 7.2, 7.7)
	b.finish()


# ======================================================================================
# T7 House H6: first-floor hall house, stone undercroft, outside stair
# ======================================================================================

static func _hall_house_h6(k) -> void:
	var b: BLD = k.begin("House H6", 135.0, 169.0, 0, 7, 8)
	var plaster := b.mat("plaster")
	var wood := b.mat("wood")
	var stone := b.mat("stone")
	var vd := b.mat("void")
	var y0 := b.hi + 0.3
	var ya := y0 + 3.0
	var ye := ya + 3.4
	b.plinth(b.m, b.mat("dark"), 0, 0, 7, 8, y0 + 0.01)
	var g := Rect2(-3.5, -4.0, 7, 8)
	var hg := {
		"f": [[-1.5, 0.4, y0 + 1.3, y0 + 2.2, "lancet", vd, "n"]],
		"r": [[0.0, 0.4, y0 + 1.3, y0 + 2.2, "lancet", vd, "n"]],
		"l": [[0.0, 0.4, y0 + 1.3, y0 + 2.2, "lancet", vd, "n"]],
		"b": [[0.0, 0.4, y0 + 1.3, y0 + 2.2, "lancet", vd, "n"]],
	}
	var hu := {
		"f": [[-2.0, 1.2, ya + 0.9, ya + 2.3, "flat", vd, "s"], [0.0, 1.2, ya + 0.9, ya + 2.3, "flat", b.mat("glow_dim"), "s"]],
		"r": [[0.0, 1.0, ya + 0.9, ya + 2.3, "flat", vd, "S"]],
		"l": [[0.0, 1.0, ya + 0.9, ya + 2.3, "flat", vd, "s"]],
		"b": [[-1.0, 1.0, ya + 0.9, ya + 2.3, "flat", vd, "s"], [1.5, 1.0, ya + 0.9, ya + 2.3, "flat", vd, "S"]],
	}
	walls(b, b.m, stone, g, y0, ya, 0.6, hg)
	for sx: float in [-1.0, 1.0]:
		for sz: float in [-1.0, 1.0]:
			quoins(b, sx * 3.5, sz * 4.0, sx, sz, y0, ya, 0.6)
	b.beam(b.d, b.mat("ashlar"), Vector3(-3.9, ya + 0.05, 4.35), Vector3(3.9, ya + 0.05, 4.35), Vector2(0.2, 0.18))
	# Upper floor: the bare square frame with plaster panels, slightly set out on a stone course.
	walls(b, b.m, plaster, g, ya, ye, 0.28, hu, "frbl", false)
	timber(b, b.d, wood, g, ya, ye, 0.19, "square", hu)
	trim(b, g, hu, 0.28)
	for sx: float in [-1.0, 1.0]:
		gable_frame(b, plaster, wood, Vector2(sx * 3.5, 4.0 if sx < 0 else 4.0), Vector2(sx * 3.5, -4.0), ye, 3.6, 0.28, 0.0, false)
	roof_gable(b, b.mat("slate"), b.mat("lead"), Vector3(0, ye, 0), 7.0, 8.0, 3.7, false, 0.5, 0.4, 0.2)
	# Outside stair along the front: 12 steps from the west up to a landing at the upper door.
	var sg := b.ground(-3.4, 4.9)
	var rise := ya - sg
	var srun := 3.55
	var sn := maxi(2, int(rise / 0.22))
	b.steps(b.d, stone, Vector3(-3.4, sg, 4.85), Vector2(1, 0), rise, srun, 1.0, sn)
	# Dressed nosing on every tread, so the flight reads as steps and not as a stack of blocks.
	for i in sn:
		var th := rise * (i + 1) / sn
		b.d.box(b.mat("ashlar"), Vector3(-3.4 + srun * i / sn + 0.05, sg + th - 0.05, 4.85), Vector3(0.14, 0.11, 1.04))
	# Raking parapet wall on the open side with a sloped coping, and an iron-strapped hand rail.
	var x0 := -3.55
	var x1 := -3.4 + srun
	var zb := 5.35
	var zf := 5.65
	var yl := sg - 0.6
	b.m.hexa(stone, [Vector3(x0, yl, zb), Vector3(x1, yl, zb), Vector3(x1, yl, zf), Vector3(x0, yl, zf),
		Vector3(x0, sg + 0.55, zb), Vector3(x1, ya + 0.55, zb), Vector3(x1, ya + 0.55, zf), Vector3(x0, sg + 0.55, zf)])
	b.beam(b.d, b.mat("ashlar"), Vector3(x0 - 0.05, sg + 0.6, 5.5), Vector3(x1 + 0.05, ya + 0.6, 5.5), Vector2(0.4, 0.12))
	b.beam(b.d, wood, Vector3(x0 + 0.3, sg + 1.45, 5.5), Vector3(x1, ya + 1.45, 5.5), Vector2(0.09, 0.09))
	for t: float in [0.15, 0.5, 0.85]:
		var px := lerpf(x0, x1, t)
		var py := lerpf(sg + 0.6, ya + 0.6, t)
		b.d.box(b.mat("iron"), Vector3(px, py + 0.42, 5.5), Vector3(0.05, 0.85, 0.05))
	b.solid_basis(Vector3((x0 + x1) * 0.5, (sg + ya) * 0.5 + 0.9, 5.5), Vector3(0.3, 1.0, Vector2(srun, rise).length()), Basis(Vector3.UP, PI * 0.5) * Basis(Vector3.RIGHT, -atan2(rise, srun)))
	var lx := 0.2
	# The landing runs the full width under the upper door (it used to stop half-way across
	# it and half block the undercroft door below, which now opens on the east side).
	var lw := 3.95 - (lx - 0.05)
	var lc := (lx - 0.05 + 3.95) * 0.5
	var lb := b.low(lc, 4.9, lw, 1.1) - 0.4
	b.m.box(stone, Vector3(lc, (lb + ya - 0.15) * 0.5, 4.9), Vector3(lw, ya - 0.15 - lb, 1.1))
	b.d.box(b.mat("ashlar"), Vector3(lc, ya - 0.05, 4.9), Vector3(lw + 0.2, 0.14, 1.3))
	b.solid(Vector3(lc, (lb + ya - 0.15) * 0.5, 4.9), Vector3(lw, ya - 0.15 - lb, 1.1))
	# Parapet / rail on the landing and a pent hood over the upper door.
	b.d.box(wood, Vector3(lc, ya + 0.5, 5.5), Vector3(lw, 0.08, 0.08))
	for dx: float in [0.0, lw * 0.5, lw - 0.1]:
		b.d.box(wood, Vector3(lx - 0.05 + dx, ya + 0.3, 5.5), Vector3(0.1, 0.6, 0.1))
	b.door(b.d, Vector3(2.7, ya, 4.17), 1.2, 2.3, Basis.IDENTITY, false)
	door_surround(b, wood, 2.7, 4.0, 1.2, 2.3, ya, 0.28)
	for dx: float in [-0.9, 0.9]:
		b.d.box(wood, Vector3(2.7 + dx, ya + 1.9, 5.3), Vector3(0.14, 3.8, 0.14))
	slab(b.d, b.mat("slate"), Vector3(1.6, ya + 3.6, 5.5), Vector3(3.8, ya + 3.6, 5.5), Vector3(3.8, ya + 2.85, 4.0), Vector3(1.6, ya + 2.85, 4.0), 0.12)
	# Undercroft door (closed) on the east end wall, its leaf flush with the outer face.
	b.door(b.d, Vector3(3.82, y0, 1.6), 1.1, 2.2, Basis(Vector3.UP, PI * 0.5), false)
	door_surround(b, wood, 3.5, 1.6, 1.1, 2.2, y0, 0.6, 1.0, Basis(Vector3.UP, PI * 0.5))
	chimney(b, -4.0, 0.0, y0 - 0.4, ye + 3.7 + 0.9, 1.3, 1.6, stone)
	b.m.box(stone, Vector3(-4.0, y0 + 2.0, 0.0), Vector3(1.8, 4.0, 2.0), Basis.IDENTITY, 0.85)
	b.keep_out(0, 0, 8.8, 9.0)
	b.finish()


# ======================================================================================
# T8 Smithy: rubble workshop at the back, open forge bay to the road, big forge stack
# ======================================================================================

static func _smithy(k) -> void:
	var b: BLD = k.begin("Smithy", 129.25, 145.6, 180, 8.5, 8)
	var stone := b.mat("stone")
	var wood := b.mat("wood")
	var iron := b.mat("iron")
	var vd := b.mat("void")
	var y0 := b.hi + 0.25
	var ye := y0 + 3.4
	b.plinth(b.m, b.mat("dark"), 0, 0, 8.5, 8, y0)
	var X := 4.25
	# Workshop (back half, z -4..0.5): walls with small barred windows, a doorway through the divider.
	b.wall(b.m, stone, Vector2(X, -4.0), Vector2(-X, -4.0), y0, ye, 0.6, [[4.25, 0.8, y0 + 1.3, y0 + 2.4, "flat", b.mat("glow_dim"), "x"]])
	b.wall(b.m, stone, Vector2(-X, -4.0), Vector2(-X, 0.5), y0, ye, 0.6, [[2.0, 0.7, y0 + 1.3, y0 + 2.3, "flat", vd]])
	b.wall(b.m, stone, Vector2(X, 0.5), Vector2(X, -4.0), y0, ye, 0.6, [[2.0, 0.7, y0 + 1.3, y0 + 2.3, "flat", vd]])
	b.wall(b.m, stone, Vector2(-X, 0.5), Vector2(X, 0.5), y0, ye, 0.6, [[1.2, 1.1, y0, y0 + 2.3, "flat", null]])
	# Low side walls round the bay.
	b.wall(b.m, stone, Vector2(X, 4.0), Vector2(X, 0.5), y0, y0 + 1.0, 0.6)
	b.wall(b.m, stone, Vector2(-X, 0.5), Vector2(-X, 4.0), y0, y0 + 1.0, 0.6)
	for sx: float in [-1.0, 1.0]:
		b.gable(b.m, stone, Vector2(sx * X, 4.0 if sx < 0 else 4.0), Vector2(sx * X, -4.0), ye, 4.0, 0.6)
		quoins(b, sx * X, -4.0, sx, -1.0, y0, ye, 0.6)
		quoins(b, sx * X, 0.5, sx, 1.0, y0, ye, 0.6)
	# Timber posts and plate of the open bay.
	for px: float in [-4.0, -1.4, 1.4, 4.0]:
		b.m.box(wood, Vector3(px, (y0 + ye) * 0.5, 3.8), Vector3(0.34, ye - y0, 0.34))
	b.beam(b.m, wood, Vector3(-4.3, ye - 0.15, 3.8), Vector3(4.3, ye - 0.15, 3.8), Vector2(0.34, 0.34))
	for px: float in [-4.0, -1.4, 1.4, 4.0]:
		for sd: float in [-1.0, 1.0]:
			if (px > 0.0) == (sd > 0.0) or absf(px) < 2.0:
				b.beam(b.d, wood, Vector3(px, ye - 1.0, 3.8), Vector3(px + sd * 0.9, ye - 0.15, 3.8), Vector2(0.14, 0.18))
	roof_gable(b, b.mat("slate"), b.mat("lead"), Vector3(0, ye, 0), 8.5, 8.0, 4.0, false, 0.5, 0.4, 0.2)
	# The forge: stone hearth against the divider, hood, and the big stack.
	var fx := 1.6
	b.m.box(stone, Vector3(fx, y0 + 0.55, 1.15), Vector3(2.4, 1.1, 1.3))
	b.d.box(b.mat("dark"), Vector3(fx, y0 + 1.12, 1.3), Vector3(2.0, 0.08, 1.0))
	b.d.box(b.mat("fire"), Vector3(fx, y0 + 1.2, 1.35), Vector3(1.3, 0.14, 0.6))
	b.d.box(vd, Vector3(fx, y0 + 0.5, 1.81), Vector3(1.0, 0.6, 0.04))
	b.d.box(b.mat("fire"), Vector3(fx, y0 + 0.3, 1.8), Vector3(0.7, 0.2, 0.05))
	b.m.box(stone, Vector3(fx, y0 + 2.3, 0.95), Vector3(2.4, 2.4, 1.0), Basis.IDENTITY, 0.55)
	chimney(b, fx, 0.3, y0 + 3.2, 10.3, 1.5, 1.2, stone)
	b.m.box(stone, Vector3(fx, ye + 2.0, 0.3), Vector3(1.9, 4.0, 1.6), Basis.IDENTITY, 0.8)
	b.d.box(b.mat("glow_dim"), Vector3(fx, 10.3 + 0.44, 0.3), Vector3(0.8, 0.03, 0.6))
	b.light(Vector3(fx, y0 + 1.5, 1.9), 2.5, 9.5)
	# Bellows, anvil on a stump, quench trough, hanging tools.
	b.d.box(wood, Vector3(-0.2, y0 + 0.7, 0.95), Vector3(0.7, 0.14, 0.5), Basis(Vector3.FORWARD, 0.0))
	b.d.box(b.mat("canvas"), Vector3(-0.2, y0 + 0.5, 0.95), Vector3(0.7, 0.3, 0.45), Basis.IDENTITY, 0.5)
	b.beam(b.d, iron, Vector3(0.1, y0 + 0.62, 0.95), Vector3(0.5, y0 + 0.9, 1.1), Vector2(0.08, 0.08))
	b.d.tube(wood, Vector3(-1.0, y0, 2.3), Vector3(-1.0, y0 + 0.65, 2.3), 0.4, 0.36, 8)
	b.d.box(iron, Vector3(-1.0, y0 + 0.75, 2.3), Vector3(0.5, 0.22, 0.28))
	b.d.box(iron, Vector3(-1.0, y0 + 0.93, 2.3), Vector3(0.95, 0.14, 0.26), Basis.IDENTITY, 0.8)
	b.d.box(iron, Vector3(-1.62, y0 + 0.9, 2.3), Vector3(0.4, 0.1, 0.14), Basis(Vector3.BACK, 0.0), 0.5)
	b.d.box(b.mat("plank"), Vector3(-3.0, y0 + 0.4, 2.8), Vector3(1.7, 0.8, 0.7))
	b.d.box(b.mat("glass_dark"), Vector3(-3.0, y0 + 0.81, 2.8), Vector3(1.5, 0.03, 0.5))
	b.beam(b.d, iron, Vector3(-3.6, y0 + 2.2, 0.25), Vector3(0.4, y0 + 2.2, 0.25), Vector2(0.06, 0.06))
	for tx: float in [-3.2, -2.5, -1.7, -1.0, -0.3]:
		b.d.box(iron, Vector3(tx, y0 + 1.85, 0.27), Vector3(0.05, 0.7, 0.04))
	b.d.box(b.mat("rock"), Vector3(0.1, y0 + 0.2, 2.8), Vector3(0.9, 0.4, 0.7), Basis.IDENTITY, 0.5)
	# Tyre-plate outside the bay, on the ground.
	b.d.tube(iron, Vector3(-1.2, b.ground(-1.2, 6.3) + 0.04, 6.3), Vector3(-1.2, b.ground(-1.2, 6.3) + 0.1, 6.3), 1.15, 1.15, 12)
	b.d.tube(b.mat("dark"), Vector3(-1.2, b.ground(-1.2, 6.3) + 0.1, 6.3), Vector3(-1.2, b.ground(-1.2, 6.3) + 0.12, 6.3), 0.95, 0.95, 12)
	# Floor step at the open front.
	var gz := b.ground(0, 5.6)
	if y0 - gz > 0.08:
		b.steps(b.d, b.mat("dark"), Vector3(0, gz, 5.6), Vector2(0, -1), y0 - gz, 1.5, 6.0)
	b.keep_out(0, 0, 8.7, 8.2)
	b.finish()


# ======================================================================================
# T9 House H7: aisled hall house, low walls with heavy posts, huge half-hipped thatch
# ======================================================================================

static func _aisled_h7(k) -> void:
	var b: BLD = k.begin("House H7", 140.0, 147.25, 180, 10, 7.5)
	var lime := b.mat("lime")
	var wood := b.mat("wood")
	var vd := b.mat("void")
	var y0 := b.hi + 0.3
	var ye := y0 + 2.9
	b.plinth(b.m, b.mat("rock"), 0, 0, 10, 7.5, y0 + 0.3, 0.15)
	var r := Rect2(-5, -3.75, 10, 7.5)
	var holes := {
		"f": [[0.0, 1.5, y0 + 0.3, y0 + 2.3, "flat", vd, "n"], [-3.3, 0.8, y0 + 1.1, y0 + 2.0, "flat", vd, "S"], [3.3, 0.8, y0 + 1.1, y0 + 2.0, "flat", vd, "s"]],
		"b": [[0.0, 1.5, y0 + 0.3, y0 + 2.3, "flat", vd, "n"], [-3.3, 0.8, y0 + 1.1, y0 + 2.0, "flat", vd, "s"]],
		"l": [[0.0, 0.8, y0 + 1.1, y0 + 2.0, "flat", vd, "S"]],
		"r": [[0.0, 0.8, y0 + 1.1, y0 + 2.0, "flat", vd, "s"]],
	}
	walls(b, b.m, lime, r, y0 + 0.3, ye, 0.4, holes)
	timber(b, b.d, wood, r, y0 + 0.3, ye, 0.26, "plain", holes, "frbl", 0.32, 2.5)
	trim(b, r, holes, 0.4, "frbl", b.mat("rock"), wood)
	# Heavy corner posts and the great tie beams, showing under the eaves.
	for sx: float in [-1.0, 1.0]:
		for sz: float in [-1.0, 1.0]:
			b.d.box(wood, Vector3(sx * 5.0, (y0 + ye) * 0.5, sz * 3.75), Vector3(0.45, ye - y0, 0.45))
	roof_gable(b, b.mat("thatch"), b.mat("thatch"), Vector3(0, ye, 0), 10.0, 7.5, 5.4, false, 0.5, 0.6, 0.6, 0.45, false)
	# Smoke gablets at both ends, high on the half-hip.
	for sx: float in [-1.0, 1.0]:
		b.m.box(wood, Vector3(sx * 3.65, ye + 4.55, 0), Vector3(0.2, 1.0, 1.3))
		b.d.box(vd, Vector3(sx * 3.77, ye + 4.55, 0), Vector3(0.04, 0.55, 0.8))
		slab(b.d, b.mat("thatch"), Vector3(sx * 3.5, ye + 5.0, 0.8), Vector3(sx * 3.5, ye + 5.0, -0.8), Vector3(sx * 3.95, ye + 4.35, -0.8), Vector3(sx * 3.95, ye + 4.35, 0.8), 0.12)
	b.door(b.d, Vector3(0, y0 + 0.3, 4.0), 1.5, 2.0, Basis.IDENTITY, false)
	b.solid(Vector3(0, y0 + 1.3, 3.75), Vector3(1.5, 2.0, 0.4))
	door_surround(b, wood, 0.0, 3.75, 1.5, 2.0, y0 + 0.3, 0.4)
	stoop(b, b.mat("rock"), 0.0, 4.0, y0 + 0.3, 2.0, 0.8)
	b.d.box(wood, Vector3(-3.9, y0 + 0.55, 4.5), Vector3(1.8, 0.1, 0.4))
	b.keep_out(0, 0, 10.2, 7.7)
	b.finish()


# ======================================================================================
# T11 House H8: lodging house, jettied, St Andrew's crosses, tarred timber, dormer
# ======================================================================================

static func _lodging_h8(k) -> void:
	var b: BLD = k.begin("House H8", 132.0, 186.75, 90, 9, 7.5)
	var lime := b.mat("lime")
	var wood := b.mat("wood")
	var vd := b.mat("void")
	var y0 := b.hi + 0.3
	var ya := y0 + 3.6
	var ye := ya + 3.5
	b.plinth(b.m, b.mat("stone"), 0, 0, 9, 7.5, y0)
	var g := Rect2(-4.5, -3.75, 9, 7.5)
	var u := Rect2(-4.5, -3.75, 9, 8.1)
	var hg := {
		"f": [[0.0, 1.3, y0, y0 + 2.5, "flat", vd, "n"], [-2.8, 1.0, y0 + 1.1, y0 + 2.3, "flat", vd, "s"], [2.8, 1.0, y0 + 1.1, y0 + 2.3, "flat", vd, "s"]],
		"r": [[0.0, 0.9, y0 + 1.1, y0 + 2.2, "flat", vd, "S"]],
		"l": [[0.0, 0.9, y0 + 1.1, y0 + 2.2, "flat", vd, "s"]],
		"b": [[-2.0, 0.9, y0 + 1.1, y0 + 2.2, "flat", vd, "s"], [2.0, 0.9, y0 + 1.1, y0 + 2.2, "flat", vd, "S"]],
	}
	var hu := {
		"f": [[-1.6, 1.0, ya + 0.9, ya + 2.3, "flat", vd, "s"], [1.6, 1.0, ya + 0.9, ya + 2.3, "flat", vd, "s"]],
		"r": [[0.0, 0.9, ya + 0.9, ya + 2.3, "flat", vd, "s"]],
		"l": [[0.0, 0.9, ya + 0.9, ya + 2.3, "flat", vd, "S"]],
		"b": [[-2.0, 0.9, ya + 0.9, ya + 2.3, "flat", vd, "s"], [2.0, 0.9, ya + 0.9, ya + 2.3, "flat", vd, "s"]],
	}
	storey(b, lime, wood, g, y0, ya, 0.3, hg, "cross", true, "frbl", 0.2)
	storey(b, lime, wood, u, ya, ye, 0.28, hu, "cross", false, "frbl", 0.2)
	jetty(b, wood, g, "f", ya, 0.6)
	var rise := 5.2
	for sx: float in [-1.0, 1.0]:
		var a := Vector2(4.5, 4.35) if sx > 0 else Vector2(-4.5, -3.75)
		var c := Vector2(4.5, -3.75) if sx > 0 else Vector2(-4.5, 4.35)
		gable_frame(b, lime, wood, a, c, ye, rise, 0.28, 0.19)
	roof_gable(b, b.mat("tile"), b.mat("tile"), Vector3(0, ye, 0.3), 9.0, 8.1, rise, false, 0.45, 0.4, 0.18)
	# Dormer with the one lit window, on the front slope.
	var dz := 2.9
	var dy := ye + rise * (1.0 - (dz - 0.3) / 4.05) - 0.1
	dormer(b, -1.6, dz, dy, 1.6, 1.5, b.mat("tile"), lime, wood, b.mat("glow_dim"), 1.4)
	b.door(b.d, Vector3(0, y0, 3.95), 1.3, 2.5, Basis.IDENTITY, false)
	b.solid(Vector3(0, y0 + 1.25, 3.75), Vector3(1.3, 2.5, 0.3))
	door_surround(b, wood, 0.0, 3.75, 1.3, 2.5, y0, 0.3)
	stoop(b, b.mat("stone"), 0.0, 4.05, y0, 1.8, 0.9)
	chimney(b, 2.4, -0.6, ya + 1.0, ye + rise + 1.0, 1.2, 1.2, b.mat("stone"))
	b.keep_out(0, 0, 9.2, 8.3)
	b.finish()


# ======================================================================================
# T12 House H9: byre-house, dry-stone, turf over thatch, people one end, cattle the other
# ======================================================================================

static func _byre_h9(k) -> void:
	var b: BLD = k.begin("House H9", 100.25, 196.5, 0, 9.5, 6)
	var rock := b.mat("rock")
	var wood := b.mat("wood")
	var vd := b.mat("void")
	var y0 := b.hi + 0.2
	var ye := y0 + 2.4
	b.plinth(b.m, b.mat("dark"), 0, 0, 9.5, 6, y0 + 0.2, 0.12)
	var r := Rect2(-4.75, -3.0, 9.5, 6.0)
	var holes := {
		"f": [[-0.2, 1.1, y0 + 0.2, y0 + 2.25, "flat", null, "n"], [3.2, 1.5, y0 + 0.2, y0 + 2.0, "flat", vd, "n"], [-3.3, 0.6, y0 + 1.2, y0 + 1.9, "flat", b.mat("glow_dim"), "n"]],
		"b": [[-3.0, 0.6, y0 + 1.2, y0 + 1.9, "flat", vd, "n"], [2.0, 0.4, y0 + 1.3, y0 + 1.9, "flat", vd, "n"]],
		"l": [[0.0, 0.5, y0 + 1.3, y0 + 2.0, "flat", vd, "n"]],
		"r": [[0.0, 0.5, y0 + 1.3, y0 + 2.0, "flat", vd, "n"]],
	}
	walls(b, b.m, rock, r, y0 + 0.2, ye, 0.7, holes)
	# Dry-stone texture: proud stones scattered on the walls.
	for key: String in ["f", "b"]:
		var zz := 3.38 if key == "f" else -3.38
		for i in 26:
			var x := b.rng.randf_range(-4.5, 4.5)
			if absf(x + 0.2) < 0.9 or absf(x - 3.2) < 1.1:
				continue
			b.d.box(rock, Vector3(x, y0 + b.rng.randf_range(0.35, 2.1), zz), Vector3(b.rng.randf_range(0.4, 0.8), b.rng.randf_range(0.22, 0.4), 0.16), Basis(Vector3.UP, b.rng.randf_range(-0.06, 0.06)))
	for sx: float in [-1.0, 1.0]:
		for sz: float in [-1.0, 1.0]:
			b.d.lump(rock, Vector3(sx * 4.8, y0 + 0.5, sz * 3.05), Vector3(0.6, 0.6, 0.6), 0.25, b.rng)
	for lx: float in [-4.6, -3.0, -1.4, 0.2, 1.8, 3.4, 4.6]:
		b.d.box(wood, Vector3(lx, ye + 0.05, 3.1), Vector3(0.3, 0.25, 0.3))
	roof_gable(b, b.mat("thatch"), b.mat("moss"), Vector3(0, ye, 0), 9.5, 6.0, 3.7, false, 0.55, 0.6, 0.5, 0.0, false)
	# Turf: a ridge roll and lumps along the eaves and the ridge.
	b.beam(b.m, b.mat("moss"), Vector3(-5.2, ye + 3.7 + 0.08, 0), Vector3(5.2, ye + 3.7 + 0.08, 0), Vector2(0.9, 0.32))
	for i in 12:
		var x := -4.6 + i * 0.84
		b.d.lump(b.mat("moss"), Vector3(x, ye + 3.7 + 0.28, b.rng.randf_range(-0.2, 0.2)), Vector3(0.5, 0.22, 0.45), 0.3, b.rng)
		for sz: float in [-1.0, 1.0]:
			b.d.lump(b.mat("moss"), Vector3(x + 0.2, ye - 0.65, sz * 3.5), Vector3(0.45, 0.18, 0.3), 0.3, b.rng)
	# People's door, byre door (stable door: lower leaf shut, upper open and dark).
	# The people's door stands open, swung in against its jamb, and is tall enough to walk
	# through; the byre door is shut (lower leaf) with collision, the dark upper half is the
	# opening's own pane.
	b.door(b.d, Vector3(-0.69, y0 + 0.2, 2.1), 1.1, 2.0, Basis(Vector3.UP, -PI * 0.5), false)
	door_surround(b, wood, -0.2, 3.0, 1.1, 2.05, y0 + 0.2, 0.7)
	b.d.box(b.mat("plank"), Vector3(3.2, y0 + 0.65, 3.1), Vector3(1.4, 0.9, 0.1))
	b.d.box(b.mat("iron"), Vector3(3.2, y0 + 0.65, 3.17), Vector3(1.3, 0.07, 0.03))
	b.solid(Vector3(3.2, y0 + 1.1, 3.0), Vector3(1.5, 1.8, 0.7))
	door_surround(b, wood, 3.2, 3.0, 1.4, 1.8, y0 + 0.2, 0.7)
	# Dung channel running out of the byre door, and a muddy apron.
	var gy := b.ground(3.2, 4.8)
	b.d.box(b.mat("moss"), Vector3(3.2, gy + 0.03, 4.4), Vector3(1.8, 0.05, 2.6))
	b.d.box(vd, Vector3(3.2, gy + 0.06, 4.6), Vector3(0.3, 0.02, 2.4))
	stoop(b, b.mat("rock"), -0.2, 3.35, y0 + 0.2, 1.6, 0.7)
	b.keep_out(0, 0, 9.7, 6.2)
	b.finish()


# ======================================================================================
# T10 Hunters' Hall: the tallest roof, ashlar, tall paired lancets, chapel bay with
# geometric tracery, porch, bell-cote, iron cage on a gallows bracket. Enterable hall.
# ======================================================================================

## A pointed hood-mould over a lancet or arch on a wall facing +Z (z = outer face).
static func hood(b: BLD, x: float, y_spring: float, z: float, w_: float, rise: float, front := 1.0) -> void:
	var basis := Basis.IDENTITY if front > 0.0 else Basis(Vector3.UP, PI)
	b.arch_ring(b.d, b.mat("ashlar"), Vector3(x, y_spring, z), w_ + 0.1, rise, 0.16, 0.2, 7, basis, "lancet")


static func _hunters_hall(k) -> void:
	var b: BLD = k.begin("Hunters Hall", 116.0, 195.25, 0, 17, 9.5)
	var ash := b.mat("ashlar")
	var stone := b.mat("stone")
	var dark := b.mat("dark")
	var iron := b.mat("iron")
	var wood := b.mat("wood")
	var vd := b.mat("void")
	var dim := b.mat("glow_dim")
	var amber := b.mat("glass_amber")
	var y0 := b.hi + 0.3
	var ys := y0 + 4.4
	var ye := y0 + 9.0
	var R := 7.0
	b.plinth(b.m, dark, 0, 0, 17, 9.5, y0, 0.3)
	var r := Rect2(-8.5, -4.75, 17, 9.5)
	var lan := func(x: float, w_: float, sill: float, spring: float, pane: Material) -> Array:
		return [x, w_, sill, spring, "lancet", pane, "n"]
	var front := [
		[0.0, 2.2, y0, y0 + 2.1, "arch", null, "n"],
		lan.call(-6.2, 0.7, y0 + 1.4, y0 + 2.2, vd), lan.call(-3.4, 0.7, y0 + 1.4, y0 + 2.2, vd), lan.call(3.4, 0.7, y0 + 1.4, y0 + 2.2, vd),
		lan.call(-6.85, 0.8, y0 + 5.7, y0 + 7.0, vd), lan.call(-5.55, 0.8, y0 + 5.7, y0 + 7.0, vd),
		lan.call(-4.05, 0.8, y0 + 5.7, y0 + 7.0, dim), lan.call(-2.75, 0.8, y0 + 5.7, y0 + 7.0, dim),
		[6.0, 3.2, y0 + 2.0, y0 + 5.6, "arch", amber, "n"],
	]
	var back := [
		[-6.0, 1.2, y0, y0 + 1.9, "arch", null, "n"],
		lan.call(-3.0, 0.7, y0 + 1.4, y0 + 2.2, vd), lan.call(0.0, 0.7, y0 + 1.4, y0 + 2.2, vd), lan.call(3.0, 0.7, y0 + 1.4, y0 + 2.2, vd), lan.call(6.0, 0.7, y0 + 1.4, y0 + 2.2, vd),
		lan.call(-6.85, 0.8, y0 + 5.7, y0 + 7.0, vd), lan.call(-5.55, 0.8, y0 + 5.7, y0 + 7.0, vd),
		lan.call(-0.65, 0.8, y0 + 5.7, y0 + 7.0, vd), lan.call(0.65, 0.8, y0 + 5.7, y0 + 7.0, vd),
		lan.call(5.35, 0.8, y0 + 5.7, y0 + 7.0, vd), lan.call(6.65, 0.8, y0 + 5.7, y0 + 7.0, vd),
	]
	var west := [lan.call(-1.8, 0.7, y0 + 1.4, y0 + 2.2, vd), lan.call(1.8, 0.7, y0 + 1.4, y0 + 2.2, vd),
		lan.call(-1.3, 0.9, y0 + 5.5, y0 + 6.5, vd), lan.call(0.0, 0.9, y0 + 5.5, y0 + 6.5, vd), lan.call(1.3, 0.9, y0 + 5.5, y0 + 6.5, vd)]
	var east := [lan.call(-1.4, 0.9, y0 + 2.0, y0 + 3.6, amber), lan.call(0.0, 0.9, y0 + 2.0, y0 + 4.2, amber), lan.call(1.4, 0.9, y0 + 2.0, y0 + 3.6, amber)]
	# Each storey only gets the openings that reach into it (the cutter cannot stack an upper
	# lancet over a lower one or a door in one wall). The chapel window spans both: its lower
	# part is a flat-headed slot up to the string course, its pointed head sits in the upper wall.
	var holes_lo := {}
	var holes_up := {}
	for key: String in ["f", "b", "l", "r"]:
		var lo := []
		var up := []
		for h: Array in ({"f": front, "b": back, "l": west, "r": east}[key] as Array):
			var top: float = h[3] + _head_rise(h)
			if h[2] < ys - 0.05:
				var hl: Array = h.duplicate()
				if top > ys + 0.05:
					hl[3] = ys
					hl[4] = "flat"
				lo.append(hl)
			if top > ys + 0.05:
				var hu: Array = h.duplicate()
				hu[2] = maxf(h[2], ys)
				up.append(hu)
		holes_lo[key] = lo
		holes_up[key] = up
	walls(b, b.m, ash, r, y0, ys, 0.9, holes_lo)
	# Upper storey in darker, rougher stone.
	walls(b, b.m, stone, r, ys, ye, 0.9, holes_up, "frbl", true)
	for sx: float in [-1.0, 1.0]:
		b.gable(b.m, stone, Vector2(sx * 8.5, 4.75), Vector2(sx * 8.5, -4.75), ye, R, 0.9)
	# String course, eaves corbels, hood moulds.
	for sz: float in [-1.0, 1.0]:
		b.beam(b.d, ash, Vector3(-8.7, ys, sz * 5.25), Vector3(8.7, ys, sz * 5.25), Vector2(0.24, 0.26))
		for i in 19:
			b.d.box(ash, Vector3(-8.1 + i * 0.9, ye - 0.22, sz * 5.3), Vector3(0.42, 0.34, 0.34), Basis.IDENTITY, 0.6)
	for lw: Array in front:
		if lw[4] == "lancet":
			hood(b, lw[0], lw[3], 5.22, lw[1], lw[1] * 1.2)
	for lw: Array in back:
		if lw[4] == "lancet":
			hood(b, lw[0], lw[3], -5.22, lw[1], lw[1] * 1.2, -1.0)
	# Chapel window: three lights, two small and one large circle in the head, red glass in the circles.
	var cz := 5.26
	var cx := 6.0
	var sp := y0 + 5.6
	var rise_c := 3.2 * 0.85
	hood(b, cx, sp, 5.22, 3.2, rise_c)
	for dm: float in [-0.53, 0.53]:
		var sfrac := (dm + 1.6) / 3.2
		var top := sp + rise_c * b._head("arch", sfrac)
		b.d.box(ash, Vector3(cx + dm, (y0 + 2.0 + top) * 0.5, cz), Vector3(0.14, top - (y0 + 2.0), 0.16))
	b.d.box(ash, Vector3(cx, y0 + 2.0 + 0.08, cz), Vector3(3.2, 0.16, 0.2))
	b.d.box(ash, Vector3(cx, y0 + 3.6, cz), Vector3(3.2, 0.1, 0.12))
	for cc: Array in [[0.0, sp + 1.35, 0.52], [-0.8, sp + 0.65, 0.28], [0.8, sp + 0.65, 0.28]]:
		var cy: float = cc[1]
		var cr: float = cc[2]
		b.d.tube(ash, Vector3(cx + cc[0], cy, cz - 0.02), Vector3(cx + cc[0], cy, cz + 0.07), cr + 0.1, cr + 0.1, 12)
		b.d.tube(b.mat("glass_red"), Vector3(cx + cc[0], cy, cz + 0.06), Vector3(cx + cc[0], cy, cz + 0.1), cr, cr, 12)
	# Buttresses on both long sides.
	for bx: float in [-8.2, -4.8, 3.0, 8.2]:
		for sz: float in [-1.0, 1.0]:
			var zc := 5.2 * sz
			b.m.box(ash, Vector3(bx, y0 + 2.2, zc + sz * 0.45), Vector3(0.85, 4.4, 0.95))
			b.m.box(ash, Vector3(bx, y0 + 4.4 + 1.9, zc + sz * 0.3), Vector3(0.7, 3.8, 0.65))
			b.m.box(ash, Vector3(bx, y0 + 8.4 + 0.3, zc + sz * 0.25), Vector3(0.7, 0.9, 0.55), Basis.IDENTITY, 0.5)
			b.solid(Vector3(bx, y0 + 2.2, zc + sz * 0.45), Vector3(0.85, 4.4, 0.95))
	# Roof: steep lead-grey slate, crested ridge.
	roof_gable(b, b.mat("slate"), b.mat("lead"), Vector3(0, ye, 0), 17.0, 9.5, R, false, 0.6, 0.5, 0.25)
	for i in 21:
		var rx := -8.0 + i * 0.8
		b.d.box(b.mat("lead"), Vector3(rx, y0 + 16.0 + 0.4, 0), Vector3(0.16, 0.42, 0.16), Basis.IDENTITY, 0.3)
	# Bell-cote on the east gable.
	var bc := Vector3(8.0, y0 + 16.0 - 0.8, 0)
	for sz: float in [-1.0, 1.0]:
		b.m.box(ash, bc + Vector3(0, 1.25, sz * 0.62), Vector3(0.6, 2.5, 0.38))
	b.arch_ring(b.m, ash, bc + Vector3(0, 2.5, 0), 0.86, 0.75, 0.2, 0.6, 6, Basis(Vector3.UP, PI * 0.5), "lancet")
	b.m.box(ash, bc + Vector3(0, 1.0, 0), Vector3(0.6, 2.0, 1.1))
	b.d.tube(iron, bc + Vector3(0, 2.45, 0), bc + Vector3(0, 1.95, 0), 0.12, 0.34, 8)
	b.spire(b.m, b.mat("lead"), bc + Vector3(0, 3.3, 0), 0.95, 1.9, 4, PI * 0.25)
	b.d.box(iron, bc + Vector3(0, 5.35, 0), Vector3(0.07, 0.6, 0.07))
	b.d.box(iron, bc + Vector3(0, 5.45, 0), Vector3(0.35, 0.07, 0.07))
	# West gable: a small circular window above the lancets and a finial cross.
	b.d.tube(ash, Vector3(-8.98, y0 + 8.6, 0), Vector3(-8.88, y0 + 8.6, 0), 0.62, 0.62, 12)
	b.d.tube(vd, Vector3(-9.0, y0 + 8.6, 0), Vector3(-8.89, y0 + 8.6, 0), 0.46, 0.46, 12)
	# --- Porch: stone sides, a pointed arch in the front face, slate gable roof.
	var pw := 1.9
	for sx: float in [-1.0, 1.0]:
		b.wall(b.m, ash, Vector2(sx * pw, 5.2), Vector2(sx * pw, 7.3), y0, y0 + 5.0, 0.6) if sx > 0 else b.wall(b.m, ash, Vector2(sx * pw, 7.3), Vector2(sx * pw, 5.2), y0, y0 + 5.0, 0.6)
	b.wall(b.m, ash, Vector2(-pw - 0.3, 7.3), Vector2(pw + 0.3, 7.3), y0, y0 + 5.0, 0.6, [[pw + 0.3, 2.4, y0, y0 + 2.2, "arch", null]])
	b.gable(b.m, ash, Vector2(-pw - 0.3, 7.3), Vector2(pw + 0.3, 7.3), y0 + 5.0, 2.1, 0.6)
	b.arch_ring(b.d, ash, Vector3(0, y0 + 2.2, 7.6), 2.4, 2.04, 0.3, 0.5, 9)
	roof_gable(b, b.mat("slate"), b.mat("lead"), Vector3(0, y0 + 5.0, 6.2), 4.4, 4.2, 2.1, true, 0.35, 0.35, 0.2)
	b.d.box(ash, Vector3(0, y0 + 7.6, 7.6), Vector3(0.5, 0.5, 0.2))
	b.lantern(b.d, Vector3(1.2, y0 + 2.5, 7.1), true, 1.6, 7.5)
	b.lantern(b.d, Vector3(-1.2, y0 + 2.5, 7.1), true, 0.9, 5.0)   # so the west leaf is not left black
	b.beam(b.d, iron, Vector3(1.2, y0 + 3.0, 7.0), Vector3(1.2, y0 + 3.0, 7.3), Vector2(0.05, 0.05))
	# Hall door inside the porch: two leaves standing open against the porch walls.
	b.door(b.d, Vector3(-1.0, y0, 5.6), 1.1, 2.9, Basis(Vector3.UP, PI * 0.5), true)
	b.door(b.d, Vector3(1.0, y0, 5.6), 1.1, 2.9, Basis(Vector3.UP, PI * 0.5), true)
	# Paved porch floor at the hall's floor level (it used to drop to the ground between the
	# steps and the hall door, leaving the plinth face as a wall), then steps up into it.
	var pfl := b.low(0, 6.3, 4.4, 3.0) - 0.4
	b.m.box(ash, Vector3(0, (pfl + y0) * 0.5, 6.3), Vector3(4.4, y0 - pfl, 3.0))
	b.solid(Vector3(0, (pfl + y0) * 0.5, 6.3), Vector3(4.4, y0 - pfl, 3.0))
	var gz := b.ground(0, 8.6)
	if y0 - gz > 0.08:
		var srun := maxf(1.3, (y0 - gz) * 1.5)
		var gz2 := b.ground(0, 7.8 + srun)
		b.steps(b.d, ash, Vector3(0, gz2, 7.8 + srun), Vector2(0, -1), y0 - gz2, srun, 3.2)
	# Back door: a step down to the ground.
	stoop(b, dark, -6.0, -4.95, y0, 1.6, maxf(0.9, (y0 - b.ground(-6.0, -5.8)) * 1.5), Vector2(0, 1))
	# Stone benches along the front.
	for rng_: Array in [[-8.0, -2.4], [2.4, 8.0]]:
		var bl: float = rng_[1] - rng_[0]
		b.d.box(ash, Vector3((rng_[0] + rng_[1]) * 0.5, y0 + 0.45, 5.75), Vector3(bl, 0.14, 0.5))
		for q in 3:
			b.d.box(ash, Vector3(rng_[0] + 0.4 + q * (bl - 0.8) * 0.5, y0 + 0.2, 5.75), Vector3(0.4, 0.4, 0.42))
	# Iron cage on a gallows bracket west of the porch.
	var gx := -4.0
	b.d.box(wood, Vector3(gx, y0 + 2.1, 6.7), Vector3(0.32, 4.2, 0.32))
	b.beam(b.d, wood, Vector3(gx, y0 + 4.1, 6.7), Vector3(gx + 2.2, y0 + 4.1, 6.7), Vector2(0.24, 0.26))
	b.beam(b.d, wood, Vector3(gx, y0 + 3.0, 6.7), Vector3(gx + 1.2, y0 + 4.05, 6.7), Vector2(0.14, 0.18))
	var cgx := gx + 1.9
	b.d.tube(iron, Vector3(cgx, y0 + 3.9, 6.7), Vector3(cgx, y0 + 3.45, 6.7), 0.03, 0.03, 4)
	for ry: float in [3.4, 2.4]:
		b.d.tube(iron, Vector3(cgx, y0 + ry, 6.7), Vector3(cgx, y0 + ry + 0.06, 6.7), 0.42, 0.42, 10)
	for q in 8:
		var an := TAU * q / 8.0
		b.d.box(iron, Vector3(cgx + cos(an) * 0.4, y0 + 2.9, 6.7 + sin(an) * 0.4), Vector3(0.04, 1.0, 0.04))
	b.d.box(iron, Vector3(cgx, y0 + 3.45, 6.7), Vector3(0.1, 0.1, 0.1))
	# --- Inside the hall: planks, ceiling beams, long tables, hearth in the west, altar in the chapel bay.
	b.d.box(b.mat("plank"), Vector3(0, y0 + 0.03, 0), Vector3(16.0, 0.06, 8.0))
	b.d.box(wood, Vector3(0, ys - 0.25, 0), Vector3(16.0, 0.5, 8.0))
	for q in 9:
		b.d.box(wood, Vector3(-7.2 + q * 1.8, ys - 0.6, 0), Vector3(0.3, 0.3, 8.0))
	for tz: float in [-1.8, 1.8]:
		b.d.box(wood, Vector3(-2.0, y0 + 0.85, tz), Vector3(8.0, 0.1, 1.0))
		b.d.box(wood, Vector3(-2.0, y0 + 0.48, tz + (0.85 if tz > 0 else -0.85)), Vector3(8.0, 0.08, 0.4))
		for tx: float in [-5.5, -2.0, 1.5]:
			b.d.box(wood, Vector3(tx, y0 + 0.42, tz), Vector3(0.14, 0.84, 0.8))
	b.d.box(stone, Vector3(-8.0, y0 + 0.8, 0), Vector3(0.7, 1.6, 2.6))
	b.d.box(vd, Vector3(-7.62, y0 + 0.55, 0), Vector3(0.04, 0.9, 1.5))
	b.d.box(b.mat("fire"), Vector3(-7.6, y0 + 0.25, 0), Vector3(0.06, 0.3, 0.9))
	b.d.box(ash, Vector3(7.7, y0 + 0.55, 0), Vector3(0.9, 1.1, 2.4))
	b.d.box(b.mat("cloth_red"), Vector3(7.24, y0 + 0.62, 0), Vector3(0.05, 0.8, 2.0))
	for cq: float in [-0.9, 0.0, 0.9]:
		b.d.box(b.mat("glow"), Vector3(7.7, y0 + 1.25, cq), Vector3(0.07, 0.22, 0.07))
		b.d.box(iron, Vector3(7.7, y0 + 1.12, cq), Vector3(0.12, 0.05, 0.12))
	b.light(Vector3(6.6, y0 + 2.0, 0.0), 1.7, 8.5)
	b.keep_out(0, 1.0, 17.3, 11.5)
	b.keep_out(2.7, -6.6, 2.4, 2.4)   # no tree against the back wall
	b.keep_out(-6.5, -7.2, 3.0, 3.0, 0.3)   # and none in front of the back door (110, 200)
	b.finish()
