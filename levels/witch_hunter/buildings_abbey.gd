extends RefCounted
## Blackthorn Abbey (BUILDINGS_PLAN.md section 3): a great church of the early 13th century, ruined.
## Four buildings, all drawn in a yaw-0 frame (local x = map east, local z = map south), so every
## helper takes MAP metres (x east, y north) and heights ABOVE THE CHURCH FLOOR (world 28.2 m).
##   Gatehouse (A1) | Nave + west front + south aisle + flying buttresses (A2, A3) |
##   Crossing, bell tower, transepts, presbytery, sacristy (A4-A8) | Cloister + east range (A9, A10)

const BLD := preload("res://levels/witch_hunter/witch_hunter_bld.gd")
const KIT := preload("res://levels/witch_hunter/witch_hunter_kit.gd")
const FLOOR_Y := 28.2
const NAVE_TOP := 17.0


static func build(k) -> void:
	_gatehouse(k)
	_nave(k)
	_east(k)
	_cloister(k)


# =====================================================================================
# Helpers (map metres, heights above the church floor)
# =====================================================================================

static func _o(b: BLD) -> float:
	return FLOOR_Y - b.at.origin.y


static func _v(b: BLD, mx: float, my: float, h: float) -> Vector3:
	return Vector3(mx - 180.0 - b.at.origin.x, _o(b) + h, (180.0 - my) - b.at.origin.z)


static func _p(b: BLD, mx: float, my: float) -> Vector2:
	return Vector2(mx - 180.0 - b.at.origin.x, (180.0 - my) - b.at.origin.z)


## Axis-aligned box between map corners and two heights.
static func _bx(b: BLD, mb: KIT.MB, mat: Material, x0: float, y0: float, x1: float, y1: float, h0: float, h1: float, top := 1.0) -> void:
	mb.box(mat, _v(b, (x0 + x1) * 0.5, (y0 + y1) * 0.5, (h0 + h1) * 0.5), Vector3(absf(x1 - x0), absf(h1 - h0), absf(y1 - y0)), Basis.IDENTITY, top)


static func _sol(b: BLD, x0: float, y0: float, x1: float, y1: float, h0: float, h1: float) -> void:
	b.solid(_v(b, (x0 + x1) * 0.5, (y0 + y1) * 0.5, (h0 + h1) * 0.5), Vector3(absf(x1 - x0), absf(h1 - h0), absf(y1 - y0)))


static func _keep(b: BLD, x0: float, y0: float, x1: float, y1: float, margin := 0.3) -> void:
	var c := _p(b, (x0 + x1) * 0.5, (y0 + y1) * 0.5)
	b.keep_out(c.x, c.y, absf(x1 - x0), absf(y1 - y0), margin)


## Pointed-arch profile, 0 at the springing, 1 at the apex (same as the framework's).
static func _ph(s: float) -> float:
	var x := s if s <= 0.5 else 1.0 - s
	return sqrt(maxf(0.0, 1.0 - pow(1.0 - x, 2.0))) / 0.8660254


static func _rise(style: String, w: float) -> float:
	match style:
		"arch":
			return w * 0.85
		"lancet":
			return w * 1.2
		"round":
			return w * 0.5
	return 0.0


## A wall between two map points; holes: [along, width, sill, spring, style, pane] (heights above the floor).
static func _wall(b: BLD, mb: KIT.MB, mat: Material, ax: float, ay: float, bx: float, by: float, h0: float, h1: float, t: float, holes := []) -> void:
	var hs := []
	for h: Array in holes:
		var hh := h.duplicate()
		hh[2] = _o(b) + float(h[2])
		hh[3] = _o(b) + float(h[3])
		hs.append(hh)
	b.wall(mb, mat, _p(b, ax, ay), _p(b, bx, by), _o(b) + h0, _o(b) + h1, t, hs)


## A ruined wall: split into chunks with stepped, jagged tops. `top` is a Callable(u) -> height at
## `u` metres along the wall. Pieces around holes keep their arch heads. Moss sits on some tops.
static func _ruin(b: BLD, mb: KIT.MB, mat: Material, ax: float, ay: float, bx: float, by: float, h0: float, top: Callable, t: float, holes := [], jitter := 1.0, moss := 0.35) -> void:
	var a := Vector2(ax, ay)
	var len := a.distance_to(Vector2(bx, by))
	var dir := (Vector2(bx, by) - a) / len
	var rng := b.rng
	var sorted := holes.duplicate()
	sorted.sort_custom(func(p: Array, q: Array) -> bool: return p[0] < q[0])
	# cluster overlapping / close holes into one piece
	var clusters := []
	for h: Array in sorted:
		var u0: float = maxf(float(h[0]) - float(h[1]) * 0.5, 0.0)
		var u1: float = minf(float(h[0]) + float(h[1]) * 0.5, len)
		if not clusters.is_empty() and u0 - (clusters[-1][1] as float) < 0.55:
			clusters[-1][1] = maxf(clusters[-1][1], u1)
			clusters[-1][2].append(h)
		else:
			clusters.append([u0, u1, [h]])
	var pieces := []
	var cur := 0.0
	for c: Array in clusters:
		while c[0] - cur > 0.05:
			var w := minf(rng.randf_range(1.3, 2.6), c[0] - cur)
			if c[0] - cur - w < 1.0:
				w = c[0] - cur
			pieces.append([cur, cur + w, []])
			cur += w
		pieces.append(c)
		cur = c[1]
	while len - cur > 0.05:
		var w2 := minf(rng.randf_range(1.3, 2.6), len - cur)
		if len - cur - w2 < 1.0:
			w2 = len - cur
		pieces.append([cur, cur + w2, []])
		cur += w2
	for pc: Array in pieces:
		var u0: float = pc[0]
		var u1: float = pc[1]
		var th: float = float(top.call((u0 + u1) * 0.5)) - rng.randf() * jitter
		var local_holes := []
		for h: Array in pc[2]:
			var hh := h.duplicate()
			hh[0] = float(h[0]) - u0
			local_holes.append(hh)
			var head: float = float(h[3]) + _rise(String(h[4]), float(h[1])) + 0.4
			th = maxf(th, head)
		th = maxf(th, h0 + 0.8)
		var p0 := a + dir * u0
		var p1 := a + dir * u1
		_wall(b, mb, mat, p0.x, p0.y, p1.x, p1.y, h0, th, t, local_holes)
		if rng.randf() < moss and th < float(top.call((u0 + u1) * 0.5)) - 0.05 and pc[2].is_empty():
			var m := (p0 + p1) * 0.5
			mb.lump(b.mat("moss"), _v(b, m.x, m.y, th + 0.02), Vector3((u1 - u0) * 0.4, 0.13, t * 0.4), 0.25, rng)


## Dressed-stone surround of an opening: pointed hood ring, jambs, sill.
## along_x: wall runs west-east. u: opening centre along the wall (map x if along_x else map y).
## face: map coordinate of the wall face (y if along_x else x).
static func _dress(b: BLD, mb: KIT.MB, mat: Material, along_x: bool, u: float, w: float, face: float, sill: float, spring: float, rise: float, band := 0.22, deep := 0.3, jambs := true, sill_box := true) -> void:
	var basis := Basis.IDENTITY if along_x else Basis(Vector3.UP, PI * 0.5)
	var c := _v(b, u, face, spring) if along_x else _v(b, face, u, spring)
	b.arch_ring(mb, mat, c, w, rise, band, deep, 8, basis)
	if jambs:
		for s: float in [-1.0, 1.0]:
			var ju := u + s * (w * 0.5 + band * 0.5)
			var mid := (sill + spring) * 0.5
			var cc := _v(b, ju, face, mid) if along_x else _v(b, face, ju, mid)
			var sz := Vector3(band, spring - sill, deep) if along_x else Vector3(deep, spring - sill, band)
			mb.box(mat, cc, sz)
	if sill_box:
		var sc := _v(b, u, face, sill - 0.05) if along_x else _v(b, face, u, sill - 0.05)
		var ssz := Vector3(w + band * 2.0, 0.12, deep + 0.1) if along_x else Vector3(deep + 0.1, 0.12, w + band * 2.0)
		mb.box(mat, sc, ssz)


## A row of cubes (corbels, dog-tooth, merlon-like blocks) along a map line at height h.
static func _row(b: BLD, mb: KIT.MB, mat: Material, ax: float, ay: float, bx: float, by: float, h: float, spacing: float, size: Vector3, off := Vector2.ZERO) -> void:
	var a := Vector2(ax, ay)
	var len := a.distance_to(Vector2(bx, by))
	var dir := (Vector2(bx, by) - a) / len
	var n := int(len / spacing)
	for i in n + 1:
		var q := a + dir * (len * i / maxf(n, 1)) + off
		mb.box(mat, _v(b, q.x, q.y, h), size)


## A thin horizontal band (string course) on a wall: map line, thickness t of the wall.
static func _band(b: BLD, mb: KIT.MB, mat: Material, ax: float, ay: float, bx: float, by: float, h0: float, h1: float, t: float, grow := 0.14) -> void:
	_bx(b, mb, mat, minf(ax, bx) - (grow if ax == bx else 0.0), minf(ay, by) - (grow if ay == by else 0.0), maxf(ax, bx) + (grow if ax == bx else 0.0), maxf(ay, by) + (grow if ay == by else 0.0), h0, h1)
	# (grow applies across the wall, the wall's own thickness is added below)
	if ax == bx:
		_bx(b, mb, mat, ax - t * 0.5 - grow, minf(ay, by), ax + t * 0.5 + grow, maxf(ay, by), h0, h1)
	else:
		_bx(b, mb, mat, minf(ax, bx), ay - t * 0.5 - grow, maxf(ax, bx), ay + t * 0.5 + grow, h0, h1)


static func _rubble(b: BLD, mb: KIT.MB, cx: float, cy: float, n: int, spread: float, h0: float, big := 0.8) -> void:
	var rng := b.rng
	for i in n:
		var a := rng.randf() * TAU
		var r := sqrt(rng.randf()) * spread
		var x := cx + cos(a) * r
		var y := cy + sin(a) * r
		# Kept smaller and half sunk into the floor: big flat-faceted lumps sitting on top read
		# as low-poly boulders (and one smeared slab) rather than fallen masonry.
		var s := rng.randf_range(0.28, big) * 0.75
		var roll := rng.randf()
		var m: Material = b.mat("stone") if roll < 0.55 else (b.mat("ashlar") if roll < 0.8 else b.mat("dark"))
		if rng.randf() < 0.5:
			var bs := Basis(Vector3.UP, rng.randf() * TAU) * Basis(Vector3.RIGHT, rng.randf_range(-0.3, 0.3))
			mb.box(m, _v(b, x, y, h0 + s * 0.15), Vector3(s * 1.5, s * 0.66, s), bs)
		else:
			mb.lump(m, _v(b, x, y, h0 + s * 0.08), Vector3(s, s * 0.6, s * 0.9), 0.3, rng, b.mat("moss"))


static func _moss_patch(b: BLD, mb: KIT.MB, x: float, y: float, h: float, rx: float, ry: float) -> void:
	mb.lump(b.mat("moss"), _v(b, x, y, h), Vector3(rx, 0.07, ry), 0.3, b.rng)


## A sloped slab (roof slate / lead): four top corners p0..p3, thickness downward.
static func _slab(mb: KIT.MB, mat: Material, p0: Vector3, p1: Vector3, p2: Vector3, p3: Vector3, thick := 0.22) -> void:
	var d := Vector3(0, -thick, 0)
	mb.hexa(mat, [p0 + d, p1 + d, p2 + d, p3 + d, p0, p1, p2, p3])


## A square pinnacle: shaft + pyramid cap. (x, y) map; h0..h1 shaft; cap height.
static func _pinnacle(b: BLD, mb: KIT.MB, mat: Material, x: float, y: float, h0: float, h1: float, w: float, cap: float) -> void:
	_bx(b, mb, mat, x - w * 0.5, y - w * 0.5, x + w * 0.5, y + w * 0.5, h0, h1)
	_bx(b, mb, mat, x - w * 0.62, y - w * 0.62, x + w * 0.62, y + w * 0.62, h1 - 0.35, h1 + 0.05)
	b.spire(mb, mat, _v(b, x, y, h1 + 0.05), w * 0.5 * 1.42 * 1.1, cap, 4, PI * 0.25)
	# crockets: little blocks up the corners
	for i in 4:
		var a := PI * 0.25 + i * PI * 0.5
		mb.box(mat, _v(b, x + cos(a) * w * 0.6, y + sin(a) * w * 0.6, h1 + cap * 0.3), Vector3(0.16, 0.2, 0.16))


## A stepped buttress against a wall. (fx, fy): foot on the wall face; dir: outward unit (axis-aligned);
## w: width; d: projection; h: height; pinnacle on top when pin > 0.
static func _buttress(b: BLD, mb: KIT.MB, mat: Material, cap_mat: Material, fx: float, fy: float, dir: Vector2, w: float, d: float, h: float, pin := 0.0, base := -0.9) -> void:
	var stages := [[1.0, base, h * 0.46], [0.72, h * 0.46, h * 0.78], [0.5, h * 0.78, h]]
	for i in stages.size():
		var st: Array = stages[i]
		var dd: float = d * float(st[0])
		var x0 := fx - w * 0.5
		var x1 := fx + w * 0.5
		var y0 := fy
		var y1 := fy
		if dir.y != 0.0:
			y1 = fy + dir.y * dd
		else:
			x0 = fx
			x1 = fx + dir.x * dd
			y0 = fy - w * 0.5
			y1 = fy + w * 0.5
		var lo_x := minf(x0, x1)
		var hi_x := maxf(x0, x1)
		var lo_y := minf(y0, y1)
		var hi_y := maxf(y0, y1)
		_bx(b, mb, mat if i < 2 else mat, lo_x, lo_y, hi_x, hi_y, st[1], st[2])
		if i < 2:
			# sloped weathering on the set-off
			var nd: float = d * float((stages[i + 1] as Array)[0])
			var wx0 := lo_x
			var wx1 := hi_x
			var wy0 := lo_y
			var wy1 := hi_y
			_bx(b, mb, cap_mat, wx0 - 0.05, wy0 - 0.05, wx1 + 0.05, wy1 + 0.05, st[2], st[2] + 0.32, 0.8)
			if nd < 0.0:
				pass
	if pin > 0.0:
		var px := fx
		var py := fy
		if dir.y != 0.0:
			py = fy + dir.y * d * 0.3
		else:
			px = fx + dir.x * d * 0.3
		_pinnacle(b, mb, cap_mat, px, py, h + 0.3, h + pin, minf(w * 0.7, 0.8), pin * 0.7)


## A flying buttress arc from (x, ya, ha) to (x, yb, hb) along map y; `broken` leaves only the stumps.
static func _flyer(b: BLD, mb: KIT.MB, mat: Material, x: float, ya: float, ha: float, yb: float, hb: float, broken := false) -> void:
	var n := 8
	var prev := Vector3.ZERO
	for i in n + 1:
		var t := float(i) / n
		var y := lerpf(ya, yb, t)
		var h := ha + (hb - ha) * pow(t, 1.7)
		var cur := _v(b, x, y, h)
		if i > 0:
			var keep := true
			if broken:
				keep = i <= 2 or i >= n - 0
			if keep:
				b.beam(mb, mat, prev, cur, Vector2(0.78, 0.8))
		prev = cur
	# the arch under it: a lower, flatter curve of thin voussoir blocks
	for i in n:
		if broken and i > 2 and i < n - 1:
			continue
		var t0 := float(i) / n
		var t1 := float(i + 1) / n
		var a0 := _v(b, x, lerpf(ya, yb, t0), ha + (hb - ha) * pow(t0, 1.7) - 0.75 + 0.55 * sin(t0 * PI))
		var a1 := _v(b, x, lerpf(ya, yb, t1), ha + (hb - ha) * pow(t1, 1.7) - 0.75 + 0.55 * sin(t1 * PI))
		b.beam(mb, mat, a0, a1, Vector2(0.62, 0.34))


## Circle / quatrefoil tracery drawn on a wall face: ring of small blocks. normal: +1 / -1 along the face axis.
static func _ring(b: BLD, mb: KIT.MB, mat: Material, along_x: bool, u: float, face: float, h: float, r: float, n := 10, thick := 0.14) -> void:
	for i in n:
		var a := TAU * i / n
		var du := cos(a) * r
		var dh := sin(a) * r
		var c := _v(b, u + du, face, h + dh) if along_x else _v(b, face, u + du, h + dh)
		var sz := Vector3(TAU * r / n * 1.05, thick * 1.3, 0.2) if along_x else Vector3(0.2, thick * 1.3, TAU * r / n * 1.05)
		var rot := Basis(Vector3.BACK if along_x else Vector3.RIGHT, 0.0)
		var axis := Vector3.BACK if along_x else Vector3.RIGHT
		var bs := Basis(axis, a + PI * 0.5) if along_x else Basis(Vector3.RIGHT, -(a + PI * 0.5))
		mb.box(mat, c, Vector3(TAU * r / n * 1.1, thick, 0.2), bs) if along_x else mb.box(mat, c, Vector3(0.2, thick, TAU * r / n * 1.1), bs)


## A disc of glass (or dark) on a wall face, a flat octagon facing out of the wall on both sides.
static func _disc(b: BLD, mb: KIT.MB, pane: Material, along_x: bool, u: float, face: float, h: float, r: float) -> void:
	var n := 10
	for side: float in [-1.0, 1.0]:
		var f := face + side * 0.03
		var inside := _v(b, u, face - side * 3.0, h) if along_x else _v(b, face - side * 3.0, u, h)
		for i in n:
			var a0 := TAU * i / n
			var a1 := TAU * (i + 1) / n
			var c := _v(b, u, f, h) if along_x else _v(b, f, u, h)
			var p0 := _v(b, u + cos(a0) * r, f, h + sin(a0) * r) if along_x else _v(b, f, u + cos(a0) * r, h + sin(a0) * r)
			var p1 := _v(b, u + cos(a1) * r, f, h + sin(a1) * r) if along_x else _v(b, f, u + cos(a1) * r, h + sin(a1) * r)
			mb.tri(pane, c, p0, p1, inside)


## A tall engaged wall shaft (colonnette) with base and capital.
static func _shaft(b: BLD, mb: KIT.MB, mat: Material, x: float, y: float, h0: float, h1: float, r := 0.17) -> void:
	mb.tube(mat, _v(b, x, y, h0), _v(b, x, y, h1), r, r, 6)
	mb.box(mat, _v(b, x, y, h0 + 0.12), Vector3(r * 2.7, 0.24, r * 2.7))
	mb.box(mat, _v(b, x, y, h1 - 0.1), Vector3(r * 3.1, 0.22, r * 3.1))


static func _dark_pane(b: BLD, warm := 0.0) -> Material:
	if warm > 0.0 and b.rng.randf() < warm:
		return b.mat("glow_dim")
	return b.mat("glass_dark") if b.rng.randf() < 0.65 else b.mat("void")


# =====================================================================================
# A1  Precinct gatehouse
# =====================================================================================

static func _gatehouse(k) -> void:
	var b: BLD = k.begin("Abbey Gatehouse", 225.5, 255.0, 0, 14, 8)
	var stone := b.mat("stone")
	var ashlar := b.mat("ashlar")
	var dark := b.mat("dark")
	var lead := b.mat("lead")
	var iron := b.mat("iron")
	var wood := b.mat("wood")
	var top := 10.2
	var base := -2.6
	var arch_w := 7.0
	var spring := 2.6
	var rise := arch_w * 0.85
	# stepped plinth under the two side blocks (the road climbs through the middle)
	for x: Array in [[218.6, 222.0], [229.0, 232.4]]:
		_bx(b, b.m, dark, x[0], 251.6, x[1], 258.4, base, -0.6)
		_bx(b, b.m, stone, x[0] + 0.1, 251.7, x[1] - 0.1, 258.3, -0.6, 0.0, 0.92)
	# front (south) and back (north) walls, passage arch in each
	for y: Array in [[252.5, -1.0], [257.5, 1.0]]:
		var wy: float = y[0]
		var holes := [
			[arch_w * 0.5 + 3.5, arch_w, base, spring, "arch", null],
			# (the arrow slits that stood under these lancets in the same column are gone: the
			# cutter cannot stack two openings, so one of each pair was half filled)
			[1.5, 0.9, 5.2, 6.8, "lancet", b.mat("glow_dim") if y[1] > 0.0 else b.mat("void")],
			[11.5, 0.9, 5.2, 6.8, "lancet", b.mat("glow") if y[1] > 0.0 else b.mat("void")],
		]
		holes[0][0] = 6.5
		_wall(b, b.m, stone, 219.0, wy, 232.0, wy, base, top, 1.2, holes)
		var face: float = wy + y[1] * 0.6
		_dress(b, b.d, ashlar, true, 225.5, arch_w, face, base, spring, rise, 0.32, 0.34, false, false)
		for xx: float in [220.5, 230.5]:
			_dress(b, b.d, ashlar, true, xx, 0.9, face, 5.2, 6.8, 1.08, 0.18, 0.2)
		# string course and corbel table
		_bx(b, b.d, ashlar, 219.0, wy - 0.7, 232.0, wy + 0.7, 4.3, 4.5)
		_row(b, b.d, stone, 219.3, wy + y[1] * 0.62, 231.7, wy + y[1] * 0.62, 9.45, 0.8, Vector3(0.3, 0.3, 0.34))
		_bx(b, b.d, ashlar, 219.0, wy - 0.72, 232.0, wy + 0.72, 9.75, 10.05)
	# side walls
	for x: float in [219.6, 231.4]:
		_wall(b, b.m, stone, x, 252.5, x, 257.5, base, top, 1.2, [[2.5, 0.9, 5.2, 6.8, "lancet", b.mat("void")]])
	# passage walls
	for x: float in [221.5, 229.5]:
		_wall(b, b.m, dark, x, 252.5, x, 257.5, base, spring, 1.0)
	# rib vault over the passage
	_vault(b, b.m, dark, 225.5, 252.0, 258.0, arch_w, spring, rise)
	for y: float in [253.2, 255.0, 256.8]:
		b.arch_ring(b.d, ashlar, _v(b, 225.5, y, spring - 0.12), arch_w - 0.45, rise - 0.3, 0.34, 0.36, 12)
	# roof deck, battlements, turrets, chimney
	_bx(b, b.m, lead, 219.0, 252.0, 232.0, 258.0, 9.5, 10.15)
	for y: float in [252.5, 257.5]:
		b.battlements(b.m, stone, _p(b, 219.4, y), _p(b, 231.6, y), _o(b) + top, 1.0, 1.0, 0.7, 0.95)
	for x: float in [219.6, 231.4]:
		b.battlements(b.m, stone, _p(b, x, 253.3), _p(b, x, 256.7), _o(b) + top, 1.0, 1.0, 0.8, 0.95)
	for cx: float in [219.5, 231.5]:
		var c := _v(b, cx, 252.4, base)
		b.drum(b.m, stone, c, 2.0, -base + 11.2, 12)
		b.drum(b.m, ashlar, _v(b, cx, 252.4, 11.2), 2.0, 1.0, 12, 2.55)
		b.drum(b.m, lead, _v(b, cx, 252.4, 12.2), 2.3, 0.25, 12)
		b.drum(b.m, dark, _v(b, cx, 252.4, base), 2.2, 1.6 - base - 0.6, 12, 2.0)
		for i in 9:
			var a := TAU * i / 9.0 + 0.2
			b.m.box(stone, _v(b, cx + cos(a) * 2.2, 252.4 + sin(a) * 2.2, 12.7), Vector3(0.95, 0.95, 0.7), Basis(Vector3.UP, -a + PI * 0.5))
		# arrow slits and a string course around the turret
		for i in 4:
			var a2 := PI * 0.5 + i * 0.9 - 1.35
			var ox := cos(a2 + PI * 0.5) * 2.03
			var oy := sin(a2 + PI * 0.5) * 2.03
			if sin(a2 + PI * 0.5) < 0.0:
				b.d.box(b.mat("void"), _v(b, cx + ox, 252.4 + oy, 5.0 + (i % 2) * 2.5), Vector3(0.25, 1.1, 0.25), Basis(Vector3.UP, -a2))
		b.solid(_v(b, cx, 252.4, 5.0), Vector3(3.4, 17.0, 3.4))
	_bx(b, b.m, stone, 230.3, 256.2, 231.5, 257.4, 10.1, 13.4)
	_bx(b, b.d, ashlar, 230.1, 256.0, 231.7, 257.6, 13.2, 13.5, 0.8)
	_bx(b, b.d, ashlar, 230.1, 256.0, 231.7, 257.6, 11.8, 11.95)
	# statue niche over the outer arch
	_bx(b, b.d, ashlar, 224.85, 251.55, 226.15, 252.0, 8.9, 9.15, 0.9)
	_bx(b, b.d, ashlar, 224.9, 251.62, 226.1, 252.0, 9.15, 10.45)
	_bx(b, b.d, b.mat("void"), 225.15, 251.52, 225.85, 251.62, 9.3, 10.2)
	b.m.box(stone, _v(b, 225.5, 251.6, 9.72), Vector3(0.38, 0.8, 0.22))
	b.m.lump(stone, _v(b, 225.5, 251.6, 10.2), Vector3(0.17, 0.2, 0.17), 0.1, b.rng)
	b.spire(b.d, ashlar, _v(b, 225.5, 251.8, 10.45), 0.85, 0.9, 4, PI * 0.25)
	# portcullis: raised, its lower bars still hanging in the arch
	for i in 11:
		var px := 223.4 + i * 0.42
		var ah := spring + rise * _ph((px - 222.0) / arch_w)
		b.d.box(iron, _v(b, px, 252.0, ah - 0.9), Vector3(0.09, 1.8, 0.09))
	for hh: float in [5.0, 6.4]:
		_bx(b, b.d, iron, 223.3, 251.95, 227.8, 252.07, hh, hh + 0.1)
	# lantern in the passage (real light) and a brazier outside the west corner
	b.d.box(iron, _v(b, 228.75, 255.0, 2.3), Vector3(0.5, 0.06, 0.06))
	b.lantern(b.d, _v(b, 228.45, 255.0, 2.15), true, 1.7, 9.0)
	# (the brazier itself is the dressing's lit scene, moved to 217.3, 257 in dressing_layout.gd)
	b.d.lump(b.mat("moss"), _v(b, 221.0, 258.2, 10.25), Vector3(0.7, 0.1, 0.4), 0.2, b.rng)
	_keep(b, 217.5, 251.8, 232.4, 258.4, 0.1)
	# no road lantern standing in the mouth of the passage
	_keep(b, 222.0, 245.5, 229.0, 251.8, 0.0)
	b.finish()


## Pointed barrel vault soffit.
static func _vault(b: BLD, mb: KIT.MB, mat: Material, cx: float, y0: float, y1: float, width: float, spring: float, rise: float, steps := 12) -> void:
	var inside := _v(b, cx, (y0 + y1) * 0.5, spring + rise + 4.0)
	for i in steps:
		var s0 := float(i) / steps
		var s1 := float(i + 1) / steps
		var x0 := cx - width * 0.5 + width * s0
		var x1 := cx - width * 0.5 + width * s1
		var h0 := spring + rise * _ph(s0)
		var h1 := spring + rise * _ph(s1)
		mb.quad(mat, _v(b, x0, y0, h0), _v(b, x1, y0, h1), _v(b, x1, y1, h1), _v(b, x0, y1, h0), inside)


# =====================================================================================
# A2 / A3  Nave, west front, south aisle, flying buttresses
# =====================================================================================

static func _nave(k) -> void:
	var b: BLD = k.begin("Abbey Nave", 203.0, 271.0, 0, 34, 20)
	var stone := b.mat("stone")
	var ashlar := b.mat("ashlar")
	var dark := b.mat("dark")
	var wood := b.mat("wood")
	var slate := b.mat("slate")
	var lead := b.mat("lead")
	var rng := b.rng
	var H := NAVE_TOP
	var FR := 199.0   # roof ends here (west of it the roof has fallen)
	# floors (the church floor is a little above the pad so every door is a 0.2 m step)
	_bx(b, b.m, dark, 187.0, 267.6, 219.0, 278.4, -1.5, 0.0)
	_sol(b, 187.0, 267.6, 219.0, 278.4, -1.5, 0.0)
	_bx(b, b.m, dark, 191.0, 263.6, 219.0, 267.7, -1.5, 0.0)
	_sol(b, 191.0, 263.6, 219.0, 267.7, -1.5, 0.0)
	_bx(b, b.d, b.mat("ashlar"), 188.0, 271.6, 219.0, 274.4, 0.0, 0.03)
	# ---------------- west front --------------------------------------------------
	_west_front(b)
	# ---------------- north wall (the cloister side) -------------------------------
	var nh := []
	for cx: float in [191.0, 195.0, 199.0, 203.0, 207.0, 211.0]:
		nh.append([cx - 186.0 - 1.0, 0.85, 8.2, 11.7, "lancet", _dark_pane(b, 0.0)])
		nh.append([cx - 186.0, 1.0, 8.2, 12.2, "lancet", _dark_pane(b, 0.0)])
		nh.append([cx - 186.0 + 1.0, 0.85, 8.2, 11.7, "lancet", _dark_pane(b, 0.0)])
	nh.append([214.0 - 186.0, 2.4, -1.5, 2.6, "arch", null])
	var top_n := func(u: float) -> float:
		var x := 186.0 + u
		if x >= FR:
			return H
		return lerpf(11.5, 16.0, clampf((x - 187.5) / (FR - 187.5), 0.0, 1.0))
	_ruin(b, b.m, stone, 186.0, 277.6, 219.0, 277.6, -0.9, top_n, 1.2, nh, 1.8)
	# ---------------- south wall: west bay, arcade, clerestory --------------------
	var arcade := []
	for cx: float in [195.0, 199.0, 203.0, 207.0, 211.0, 215.0]:
		arcade.append([cx - 191.0, 2.8, -1.5, 5.2, "arch", null])
	_wall(b, b.m, stone, 191.0, 268.4, 219.0, 268.4, -0.9, 9.0, 1.2, arcade)
	_wall(b, b.m, stone, 186.0, 268.4, 191.0, 268.4, -0.9, 9.0, 1.2)
	var sh := []
	for cx: float in [191.0, 195.0, 199.0, 203.0, 207.0, 211.0, 215.0]:
		sh.append([cx - 186.0 - 1.0, 0.8, 10.2, 12.3, "lancet", _dark_pane(b, 0.0)])
		sh.append([cx - 186.0, 0.95, 10.2, 12.9, "lancet", _dark_pane(b, 0.0)])
		sh.append([cx - 186.0 + 1.0, 0.8, 10.2, 12.3, "lancet", _dark_pane(b, 0.0)])
	var top_s := func(u: float) -> float:
		var x := 186.0 + u
		if x >= FR:
			return H
		return lerpf(10.5, 15.5, clampf((x - 187.5) / (FR - 187.5), 0.0, 1.0))
	_ruin(b, b.m, stone, 186.0, 268.4, 219.0, 268.4, 9.0, top_s, 1.2, sh, 1.6)
	# ---------------- window dressings on the nave walls (both faces of the clerestory) ---
	for cx: float in [191.0, 195.0, 199.0, 203.0, 207.0, 211.0, 215.0]:
		var ok_s := cx >= 191.0
		if ok_s:
			_dress(b, b.d, ashlar, true, cx, 3.4, 267.75, 12.0, 12.0, 2.4, 0.22, 0.26, false, false)
			_dress(b, b.d, ashlar, true, cx, 3.4, 269.05, 12.0, 12.0, 2.4, 0.22, 0.26, false, false)
			for o: float in [-1.0, 0.0, 1.0]:
				var w := 0.95 if o == 0.0 else 0.8
				var sp := 12.9 if o == 0.0 else 12.3
				_dress(b, b.d, ashlar, true, cx + o, w, 267.75, 10.2, sp, w * 1.2, 0.12, 0.2)
				_dress(b, b.d, ashlar, true, cx + o, w, 269.05, 10.2, sp, w * 1.2, 0.12, 0.2, true, false)
		if cx < 213.0:
			_dress(b, b.d, ashlar, true, cx, 3.4, 278.2, 12.0, 12.0, 2.4, 0.22, 0.26, false, false)
			_dress(b, b.d, ashlar, true, cx, 3.4, 277.0, 12.0, 12.0, 2.4, 0.22, 0.26, false, false)
			for o2: float in [-1.0, 0.0, 1.0]:
				var w2 := 0.95 if o2 == 0.0 else 0.8
				var sp2 := 12.2 if o2 == 0.0 else 11.7
				_dress(b, b.d, ashlar, true, cx + o2, w2, 278.2, 8.2, sp2 + 0.0, w2 * 1.2, 0.12, 0.2)
				_dress(b, b.d, ashlar, true, cx + o2, w2, 277.0, 8.2, sp2, w2 * 1.2, 0.12, 0.2, true, false)
	# north door: dressed arch with hood
	_dress(b, b.d, ashlar, true, 214.0, 2.4, 278.25, 0.0, 2.6, 2.04, 0.3, 0.36)
	_dress(b, b.d, ashlar, true, 214.0, 2.4, 276.95, 0.0, 2.6, 2.04, 0.3, 0.36)
	b.d.box(ashlar, _v(b, 214.0, 278.8, 0.1), Vector3(2.8, 0.2, 1.0))
	# string courses and corbel tables (north face; the south face is behind the aisle)
	_band(b, b.d, ashlar, 199.0, 277.6, 219.0, 277.6, 16.55, 16.75, 1.2)
	_row(b, b.d, stone, 199.0, 277.6, 218.8, 277.6, 16.35, 0.85, Vector3(0.3, 0.38, 0.3), Vector2(0.0, 0.7))
	_band(b, b.d, ashlar, 186.0, 277.6, 219.0, 277.6, 7.3, 7.45, 1.2)
	_band(b, b.d, ashlar, 199.0, 268.4, 219.0, 268.4, 16.55, 16.75, 1.2)
	_row(b, b.d, stone, 199.0, 268.4, 218.8, 268.4, 16.35, 0.85, Vector3(0.3, 0.38, 0.3), Vector2(0.0, -0.7))
	# ---------------- inside: wall shafts, rubble, fallen timber ------------------
	for x: float in [189.0, 193.0, 197.0, 201.0, 205.0, 209.0, 213.0, 217.0]:
		_shaft(b, b.d, ashlar, x, 276.85, 0.0, 15.0, 0.17)
		if x >= 193.0:
			_shaft(b, b.d, ashlar, x, 269.15, 8.5, 15.0, 0.17)
	for x: float in [193.0, 197.0, 201.0, 205.0, 209.0, 213.0, 217.0]:
		_bx(b, b.d, ashlar, x - 0.55, 268.0, x + 0.55, 268.8, -0.0, 5.2)  # arcade pier faces (clustered)
		for o: Array in [[-0.5, 0.0], [0.5, 0.0], [0.0, -0.78], [0.0, 0.78]]:
			_shaft(b, b.d, ashlar, x + o[0], 268.4 + o[1] * 0.5 + (0.0), 0.0, 5.3, 0.15)
	_rubble(b, b.d, 192.5, 272.5, 18, 3.6, 0.0, 1.0)
	_rubble(b, b.d, 196.5, 275.0, 12, 2.4, 0.0, 0.9)
	_rubble(b, b.d, 190.5, 270.0, 8, 1.8, 0.0, 0.8)
	_moss_patch(b, b.d, 194.0, 272.0, 0.04, 2.0, 1.3)
	_moss_patch(b, b.d, 190.0, 274.5, 0.04, 1.4, 1.0)
	_moss_patch(b, b.d, 197.5, 270.5, 0.04, 1.2, 1.0)
	for i in 6:
		var p0 := _v(b, rng.randf_range(188.5, 198.0), rng.randf_range(269.5, 276.5), rng.randf_range(0.2, 0.7))
		var ang := rng.randf() * TAU
		var d3 := Vector3(cos(ang), 0.0, sin(ang)) * rng.randf_range(2.0, 3.2)
		b.d.box(b.mat("door"), p0, Vector3(0.28, 0.26, 3.5), Basis(Vector3.UP, ang) * Basis(Vector3.RIGHT, 0.12))
	# ---------------- roof -----------------------------------------------------------
	_nave_roof(b, FR)
	# ---------------- south aisle + flying buttresses ---------------------------------
	_aisle(b)
	# keep-out
	_keep(b, 185.6, 267.0, 219.0, 279.6, 0.3)
	_keep(b, 190.6, 262.1, 219.0, 268.0, 0.2)
	_keep(b, 184.4, 266.2, 187.7, 269.5, 0.1)
	_keep(b, 184.4, 277.2, 187.7, 281.0, 0.1)
	b.finish()


static func _west_front(b: BLD) -> void:
	var stone := b.mat("stone")
	var ashlar := b.mat("ashlar")
	var dark := b.mat("dark")
	var cy := 273.0
	# a many-ordered portal: three layers of wall, each with a narrower pointed opening
	var orders := [[5.4, 186.27, 3.4], [4.3, 186.8, 3.3], [3.2, 187.33, 3.2]]
	for o: Array in orders:
		_wall(b, b.m, stone, float(o[1]), 267.8, float(o[1]), 278.2, -0.9, 9.0, 0.54, [[cy - 267.8, float(o[0]), -0.9, float(o[2]), "arch", null]])
	_wall(b, b.m, stone, 186.8, 267.8, 186.8, 278.2, 9.0, NAVE_TOP, 1.6, [
		[cy - 267.8 - 1.45, 1.24, 10.6, 12.6, "lancet", b.mat("glass_dark")],
		[cy - 267.8, 1.64, 10.6, 13.3, "lancet", b.mat("void")],
		[cy - 267.8 + 1.45, 1.24, 10.6, 12.6, "lancet", b.mat("glass_dark")]])
	var rises := [4.6, 3.65, 2.7]
	for i in 3:
		var o: Array = orders[i]
		var fx: float = float(o[1]) - 0.27
		_dress(b, b.m, ashlar, false, cy, float(o[0]), fx, -0.9, float(o[2]), float(rises[i]), 0.22, 0.3, false, false)
		if i >= 1:
			for s: float in [-1.0, 1.0]:
				_shaft(b, b.d, ashlar, fx, cy + s * (float(o[0]) * 0.5 + 0.26), 0.0, float(o[2]) - 0.1, 0.13)
	# dog-tooth on the outer order
	for i in 15:
		var s := float(i + 1) / 16.0
		var yy := cy - 2.7 + 5.4 * s
		var hh := 3.4 + 4.6 * _ph(s) + 0.3
		b.d.box(ashlar, _v(b, 186.0, yy, hh), Vector3(0.12, 0.16, 0.16), Basis(Vector3.RIGHT, PI * 0.25))
	for s: float in [-1.0, 1.0]:
		_bx(b, b.d, ashlar, 185.65, cy + s * 3.0 - 0.2, 186.15, cy + s * 3.0 + 0.2, -0.9, 3.4)
	# threshold + a door leaf hanging open against the inner jamb
	_bx(b, b.d, ashlar, 184.7, 271.2, 186.2, 274.8, -0.6, 0.12)
	b.door(b.d, _v(b, 188.35, 274.72, 0.0), 1.55, 2.8, Basis.IDENTITY, true)
	# great west window: relieving arch, tracery
	_dress(b, b.m, ashlar, false, cy, 5.7, 185.98, 12.0, 12.0, 3.9, 0.28, 0.32, false, false)
	_dress(b, b.d, ashlar, false, cy, 1.3, 185.98, 10.6, 12.6, 1.56, 0.12, 0.22)
	_dress(b, b.d, ashlar, false, cy - 1.45, 1.3, 185.98, 10.6, 12.6, 1.56, 0.12, 0.22)
	_dress(b, b.d, ashlar, false, cy + 1.45, 1.3, 185.98, 10.6, 12.6, 1.56, 0.12, 0.22)
	_dress(b, b.d, ashlar, false, cy, 1.7, 185.98, 10.6, 13.3, 2.04, 0.12, 0.22)
	_disc(b, b.d, b.mat("glass_dark"), false, cy, 185.98, 16.0, 0.5)
	_ring(b, b.d, ashlar, false, cy, 185.92, 16.0, 0.6, 10, 0.16)
	# gable with quatrefoil, coping, finial
	b.gable(b.m, stone, _p(b, 186.8, 267.8), _p(b, 186.8, 278.2), _o(b) + NAVE_TOP, 7.0, 1.6)
	for s: float in [-1.0, 1.0]:
		b.beam(b.d, ashlar, _v(b, 185.95, cy + s * 5.2, NAVE_TOP + 0.1), _v(b, 185.95, cy, NAVE_TOP + 7.15), Vector2(0.5, 0.36))
	for q: Array in [[0.0, 0.55], [0.0, -0.55], [0.55, 0.0], [-0.55, 0.0]]:
		_disc(b, b.d, b.mat("void"), false, cy + float(q[0]), 185.97, 20.2 + float(q[1]), 0.46)
	_bx(b, b.d, ashlar, 185.85, cy - 0.15, 186.05, cy + 0.15, 19.3, 21.1)
	_bx(b, b.d, ashlar, 185.85, cy - 1.0, 186.05, cy + 1.0, 20.05, 20.35)
	_pinnacle(b, b.d, ashlar, 186.8, cy, 23.9, 24.9, 0.5, 1.5)
	# blind arcade (a row of tiny pointed panels) low on the face, left and right of the portal
	for s: float in [-1.0, 1.0]:
		for j in 2:
			var yy: float = cy + s * (3.45 + j * 0.0) + (0.0)
	# clasping corner buttresses with pinnacles up to ~27 m
	for s: float in [-1.0, 1.0]:
		var cyy: float = 267.8 if s < 0.0 else 278.2
		var y0: float = cyy - 1.2
		var y1: float = cyy + 1.2
		_bx(b, b.m, dark, 184.7, y0 - 0.1, 187.7, y1 + 0.1, -2.0, 0.9)
		_bx(b, b.m, stone, 184.85, y0, 187.6, y1, 0.9, 8.5)
		_bx(b, b.d, ashlar, 184.75, y0 - 0.1, 187.7, y1 + 0.1, 8.5, 8.85, 0.85)
		_bx(b, b.m, stone, 185.0, y0 + 0.15, 187.5, y1 - 0.15, 8.85, 15.5)
		_bx(b, b.d, ashlar, 184.9, y0 + 0.05, 187.6, y1 - 0.05, 15.5, 15.85, 0.85)
		_bx(b, b.m, stone, 185.2, y0 + 0.3, 187.4, y1 - 0.3, 15.85, 21.0)
		_pinnacle(b, b.m, ashlar, 186.3, cyy, 21.0, 24.2, 1.35, 3.2)
		b.solid(_v(b, 186.2, cyy, 5.0), Vector3(3.0, 18.0, 2.5))
		for hh: float in [4.0, 12.0]:
			_bx(b, b.d, ashlar, 184.75, y0 - 0.06, 187.7, y1 + 0.06, hh, hh + 0.2)
		# blind lancet on the front of the buttress
		_bx(b, b.d, b.mat("void"), 184.78, cyy - 0.3, 184.9, cyy + 0.3, 1.5, 3.6)
		b.d.lump(b.mat("moss"), _v(b, 185.9, cyy, 8.9), Vector3(0.9, 0.1, 0.9), 0.25, b.rng)
	# moss on the portal steps
	_moss_patch(b, b.d, 185.2, 271.6, 0.1, 0.6, 0.4)


static func _nave_roof(b: BLD, fr: float) -> void:
	var slate := b.mat("slate")
	var wood := b.mat("wood")
	var lead := b.mat("lead")
	var old := b.mat("door")   # weathered grey timber: brown went black in the moonlight
	var rng := b.rng
	var yS := 267.4
	var yN := 278.6
	var yR := 273.0
	var hE := 16.6
	var hR := 23.3
	var miss_s := [0, 1, 4, 5, 6]
	var miss_n := [0, 3]
	var xs := fr
	var i := 0
	while xs < 219.0 - 0.01:
		var x1 := minf(xs + 2.0, 219.0)
		if not (i in miss_s):
			_slab(b.m, slate, _v(b, xs, yS, hE), _v(b, x1, yS, hE), _v(b, x1, yR, hR), _v(b, xs, yR, hR))
		if not (i in miss_n):
			_slab(b.m, slate, _v(b, xs, yN, hE), _v(b, x1, yN, hE), _v(b, x1, yR, hR), _v(b, xs, yR, hR))
		xs = x1
		i += 1
	# the last slates at the broken west edge
	_slab(b.m, slate, _v(b, 196.4, yN, hE), _v(b, fr, yN, hE), _v(b, fr, yN - 1.8, hE + 2.15), _v(b, 196.4, yN - 1.8, hE + 2.15))
	# ridge
	_bx(b, b.m, lead, fr, yR - 0.36, 219.0, yR + 0.36, hR - 0.05, hR + 0.2)
	b.beam(b.m, wood, _v(b, fr - 0.6, yR, hR - 0.12), _v(b, 219.0, yR, hR - 0.12), Vector2(0.34, 0.3))
	# trusses (rafter pairs, tie beams, collars); broken in the fallen bays
	var x := 187.5
	while x < 219.0:
		var roofed := x >= fr
		for s: float in [-1.0, 1.0]:
			var ye := yS if s < 0.0 else yN
			var a := _v(b, x, ye, hE - 0.1)
			var c := _v(b, x, yR, hR - 0.12)
			if roofed:
				b.beam(b.m, wood, a, c, Vector2(0.3, 0.24))
			else:
				# Fallen bays: the walls are broken down, so the rafters that are left have
				# slipped: their feet still caught on the broken wall top, their heads down
				# in the rubble of the nave floor.
				var k := clampf((x - 187.5) / (fr - 187.5), 0.0, 1.0)
				var wall_top := lerpf(11.5, 16.0, k) if s > 0.0 else lerpf(10.5, 15.5, k)
				# (They used to reach right down to the far side of the nave, so the pairs
				# crossed in a black X at eye height.) Now: a short broken stub still pegged
				# to the wall top, and the snapped-off length lying in the rubble on its own
				# side of the nave, in weathered (lighter, textured) timber.
				var r := rng.randf()
				if r < 0.55:
					var foot := _v(b, x, ye - s * 0.3, wall_top - 0.35)
					var up := (c - a).normalized()
					b.beam(b.m, old, foot, foot + up * rng.randf_range(0.9, 1.8), Vector2(0.3, 0.24))
					var lie := _v(b, x + rng.randf_range(-0.6, 0.6), ye - s * rng.randf_range(1.6, 2.8), 0.0)
					var ang := rng.randf_range(-0.5, 0.5)
					var along := Vector3(cos(ang), 0.0, sin(ang)) * rng.randf_range(1.4, 2.2)
					var lift := Vector3(0, rng.randf_range(0.15, 0.55), 0)
					b.beam(b.d, old, lie - along + Vector3(0, 0.12, 0), lie + along + lift, Vector2(0.3, 0.24))
		var tie := roofed
		if tie:
			b.beam(b.m, wood, _v(b, x, 268.3, 17.2), _v(b, x, 277.7, 17.2), Vector2(0.3, 0.34))
			b.beam(b.m, wood, _v(b, x, 273.0, 17.3), _v(b, x, 273.0, 20.5), Vector2(0.2, 0.2))
		if roofed:
			b.beam(b.m, wood, _v(b, x, 269.75, 20.5), _v(b, x, 276.25, 20.5), Vector2(0.24, 0.22))
		x += 2.0


static func _aisle(b: BLD) -> void:
	var stone := b.mat("stone")
	var ashlar := b.mat("ashlar")
	var dark := b.mat("dark")
	var wood := b.mat("wood")
	var slate := b.mat("slate")
	var rng := b.rng
	var FR := 199.0
	var top_a := func(u: float) -> float:
		var x := 191.0 + u
		if x >= FR:
			return 7.5
		return lerpf(4.2, 7.2, clampf((x - 191.0) / (FR - 191.0), 0.0, 1.0))
	var ah := []
	for cx: float in [195.0, 199.0, 211.0, 215.0, 207.0]:
		ah.append([cx - 191.0 - 0.55, 0.75, 2.4, 4.9, "lancet", _dark_pane(b, 0.0)])
		ah.append([cx - 191.0 + 0.55, 0.75, 2.4, 4.9, "lancet", _dark_pane(b, 0.0)])
	ah.append([203.0 - 191.0, 2.0, -1.5, 2.4, "arch", null])
	_ruin(b, b.m, stone, 191.0, 263.9, 219.0, 263.9, -0.9, top_a, 0.9, ah, 1.2)
	_wall(b, b.m, stone, 191.0, 263.9, 191.0, 267.9, -0.9, 7.2, 0.9)
	for cx: float in [195.0, 199.0, 207.0, 211.0, 215.0]:
		_dress(b, b.d, ashlar, true, cx, 2.6, 263.4, 4.8, 4.8, 2.1, 0.2, 0.24, false, false)
		for o: float in [-0.55, 0.55]:
			_dress(b, b.d, ashlar, true, cx + o, 0.75, 263.4, 2.4, 4.9, 0.9, 0.12, 0.2)
	# small south door (shifted to x 203 to clear the buttress at 205)
	_dress(b, b.d, ashlar, true, 203.0, 2.0, 263.4, 0.0, 2.4, 1.7, 0.26, 0.32)
	_bx(b, b.d, ashlar, 201.7, 261.4, 204.3, 263.5, -0.6, 0.1)
	b.door(b.d, _v(b, 203.0, 263.9, 0.0), 1.9, 3.0, Basis(Vector3.UP, PI), true)
	_band(b, b.d, ashlar, 191.0, 263.9, 219.0, 263.9, 3.5, 3.65, 0.9, 0.12)
	_band(b, b.d, ashlar, 199.0, 263.9, 219.0, 263.9, 7.35, 7.5, 0.9, 0.16)
	# buttresses + flying buttresses
	var fallen := [201.0, 213.0]
	for k in 7:
		var x := 193.0 + 4.0 * k
		_buttress(b, b.m, stone, ashlar, x, 263.45, Vector2(0, -1), 1.1, 1.25, 10.2, 3.0, -0.9)
		b.solid(_v(b, x, 262.9, 5.0), Vector3(1.1, 11.0, 1.2))
		_bx(b, b.m, stone, x - 0.45, 263.0, x + 0.45, 263.9, 9.5, 10.7)
		var broken: bool = x in fallen
		_flyer(b, b.m, stone, x, 263.3, 10.2, 267.8, 14.9, broken)
		_bx(b, b.m, stone, x - 0.5, 267.3, x + 0.5, 267.85, 13.6, 15.5)
		if broken:
			# pieces of the fallen flyer lie in the aisle
			b.m.box(stone, _v(b, x - 0.3, 265.4, 0.55), Vector3(0.78, 0.8, 2.6), Basis(Vector3.UP, 0.4) * Basis(Vector3.RIGHT, 0.18))
			b.m.box(ashlar, _v(b, x + 0.6, 266.5, 0.35), Vector3(0.7, 0.62, 1.7), Basis(Vector3.UP, -0.7) * Basis(Vector3.FORWARD, 0.2))
			_rubble(b, b.d, x, 265.8, 9, 1.4, 0.0, 0.9)
			_moss_patch(b, b.d, x + 0.2, 265.6, 0.35, 0.9, 0.8)
	# aisle lean-to roof: rafters mostly gone, a few slates in the east bays
	var xr := 191.4
	while xr < 219.0:
		var present := rng.randf() < (0.35 if xr < 199.0 else 0.8)
		if present:
			b.beam(b.m, wood, _v(b, xr, 263.1, 7.5), _v(b, xr, 267.9, 9.9), Vector2(0.24, 0.2))
		xr += 1.6
	b.beam(b.m, wood, _v(b, 199.0, 264.1, 7.45), _v(b, 219.0, 264.1, 7.45), Vector2(0.3, 0.26))
	for xs: float in [209.0, 211.0, 213.0, 215.0, 217.0]:
		_slab(b.m, slate, _v(b, xs, 263.1, 7.6), _v(b, xs + 2.0, 263.1, 7.6), _v(b, xs + 2.0, 267.9, 10.0), _v(b, xs, 267.9, 10.0), 0.2)
	_rubble(b, b.d, 195.0, 265.8, 8, 1.6, 0.0, 0.8)
	_rubble(b, b.d, 207.0, 266.0, 6, 1.4, 0.0, 0.7)
	_moss_patch(b, b.d, 197.0, 265.8, 0.04, 1.4, 0.9)


# =====================================================================================
# A4-A8  Crossing + tower, transepts, presbytery, sacristy
# =====================================================================================

static func _east(k) -> void:
	var b: BLD = k.begin("Abbey East End", 227.0, 273.0, 0, 17, 22)
	var stone := b.mat("stone")
	var ashlar := b.mat("ashlar")
	var dark := b.mat("dark")
	var wood := b.mat("wood")
	var slate := b.mat("slate")
	var lead := b.mat("lead")
	var rng := b.rng
	# floors
	_bx(b, b.m, dark, 219.0, 262.3, 228.0, 283.8, -1.5, 0.0)
	_sol(b, 219.0, 262.3, 228.0, 283.8, -1.5, 0.0)
	_bx(b, b.m, dark, 228.0, 268.0, 234.0, 278.0, -1.5, 0.0)
	_sol(b, 228.0, 268.0, 234.0, 278.0, -1.5, 0.0)
	_bx(b, b.m, dark, 228.0, 278.0, 234.0, 282.4, -1.5, 0.0)
	_sol(b, 228.0, 278.0, 234.0, 282.4, -1.5, 0.0)
	_bx(b, b.m, ashlar, 231.0, 270.3, 233.6, 275.7, 0.0, 0.3)
	_sol(b, 231.0, 270.3, 233.6, 275.7, 0.0, 0.3)
	# ---------------- crossing tower ----------------------------------------------
	var tw := 20.0
	_wall(b, b.m, stone, 219.6, 268.0, 219.6, 278.0, -0.9, tw, 1.2, [[5.0, 6.2, -1.5, 8.0, "arch", null]])
	_wall(b, b.m, stone, 227.4, 268.0, 227.4, 278.0, -0.9, tw, 1.2, [[5.0, 5.2, -1.5, 8.0, "arch", null]])
	_wall(b, b.m, stone, 219.0, 268.7, 228.0, 268.7, -0.9, tw, 1.4, [[4.5, 5.6, -1.5, 8.0, "arch", null]])
	_wall(b, b.m, stone, 219.0, 277.3, 228.0, 277.3, -0.9, tw, 1.4, [[4.5, 5.6, -1.5, 8.0, "arch", null]])
	# belfry stage: paired louvred lancets on each face
	for f: Array in [[219.6, true], [227.4, true], [268.7, false], [277.3, false]]:
		var fv: float = f[0]
		if f[1]:
			_wall(b, b.m, stone, fv, 268.0, fv, 278.0, tw, 27.0, 1.2, [[3.6, 1.0, 21.8, 24.0, "lancet", b.mat("void")], [6.4, 1.0, 21.8, 24.0, "lancet", b.mat("void")]])
		else:
			_wall(b, b.m, stone, 219.0, fv, 228.0, fv, tw, 27.0, 1.4, [[3.1, 1.0, 21.8, 24.0, "lancet", b.mat("void")], [5.9, 1.0, 21.8, 24.0, "lancet", b.mat("void")]])
	for fx: float in [219.0, 228.0]:
		for yy: float in [271.4, 274.6]:
			_belfry_window(b, false, yy, fx)
	for fy: float in [268.0, 278.0]:
		for xx: float in [222.1, 224.9]:
			_belfry_window(b, true, xx, fy)
	# string courses, corbel table, coping
	for f: Array in [[219.0, 268.0, 219.0, 278.0], [228.0, 268.0, 228.0, 278.0], [219.0, 268.0, 228.0, 268.0], [219.0, 278.0, 228.0, 278.0]]:
		_bx(b, b.d, ashlar, float(f[0]) - (0.1 if f[0] == f[2] else 0.0), float(f[1]) - (0.1 if f[1] == f[3] else 0.0), float(f[2]) + (0.1 if f[0] == f[2] else 0.0), float(f[3]) + (0.1 if f[1] == f[3] else 0.0), 12.0, 12.25)
		_bx(b, b.d, ashlar, float(f[0]) - (0.1 if f[0] == f[2] else 0.0), float(f[1]) - (0.1 if f[1] == f[3] else 0.0), float(f[2]) + (0.1 if f[0] == f[2] else 0.0), float(f[3]) + (0.1 if f[1] == f[3] else 0.0), 20.0, 20.3)
		_bx(b, b.d, ashlar, float(f[0]) - (0.18 if f[0] == f[2] else 0.0), float(f[1]) - (0.18 if f[1] == f[3] else 0.0), float(f[2]) + (0.18 if f[0] == f[2] else 0.0), float(f[3]) + (0.18 if f[1] == f[3] else 0.0), 26.55, 27.0)
	_row(b, b.d, stone, 219.2, 267.85, 227.8, 267.85, 26.2, 0.8, Vector3(0.3, 0.36, 0.3))
	_row(b, b.d, stone, 219.2, 278.15, 227.8, 278.15, 26.2, 0.8, Vector3(0.3, 0.36, 0.3))
	_row(b, b.d, stone, 218.85, 268.3, 218.85, 277.7, 26.2, 0.8, Vector3(0.3, 0.36, 0.3))
	_row(b, b.d, stone, 228.15, 268.3, 228.15, 277.7, 26.2, 0.8, Vector3(0.3, 0.36, 0.3))
	_bx(b, b.m, lead, 219.0, 268.0, 228.0, 278.0, 26.7, 27.05)
	# crossing arches, hood rings (inside faces)
	for r: Array in [[true, 223.5, 5.6, 268.0], [true, 223.5, 5.6, 269.4], [true, 223.5, 5.6, 276.6], [true, 223.5, 5.6, 278.0], [false, 273.0, 5.2, 226.8], [false, 273.0, 5.2, 228.0], [false, 273.0, 6.2, 220.2], [false, 273.0, 6.2, 219.0]]:
		_dress(b, b.d, ashlar, r[0], r[1], r[2], r[3], -0.9, 8.0, float(r[2]) * 0.85, 0.35, 0.4, false, false)
	# crossing piers get clustered shafts
	for px: float in [220.4, 226.6]:
		for py: float in [269.6, 276.4]:
			for o: Array in [[-0.3, 0.0], [0.3, 0.0], [0.0, -0.3], [0.0, 0.3]]:
				_shaft(b, b.d, ashlar, px + float(o[0]), py + float(o[1]), 0.0, 8.0, 0.16)
	# belfry floor, bell
	for i in 7:
		var bx := 220.6 + i * 1.05
		b.m.box(wood, _v(b, bx, 273.0, 19.8), Vector3(0.34, 0.4, 7.6))
	for i in 5:
		if rng.randf() < 0.7:
			b.d.box(wood, _v(b, rng.randf_range(221.0, 226.5), rng.randf_range(269.6, 276.4), 20.1), Vector3(rng.randf_range(0.5, 1.3), 0.1, rng.randf_range(2.0, 3.0)), Basis(Vector3.UP, rng.randf_range(-0.15, 0.15)))
	b.m.box(wood, _v(b, 223.5, 273.0, 25.0), Vector3(7.0, 0.4, 0.4))
	b.m.tube(b.mat("lead"), _v(b, 223.5, 273.0, 22.2), _v(b, 223.5, 273.0, 24.6), 0.95, 0.38, 8)
	b.m.tube(wood, _v(b, 223.5, 273.0, 24.6), _v(b, 223.5, 273.0, 25.0), 0.1, 0.1, 4)
	# broken stone spire (the zone's tallest silhouette, to about 38 m)
	_broken_spire(b, 223.5, 273.0, 27.05)
	for cx: float in [219.9, 227.1]:
		for cy: float in [268.9, 277.1]:
			_pinnacle(b, b.m, ashlar, cx, cy, 26.6, 29.2, 1.15, 2.6)
	# ---------------- south transept (A5) --------------------------------------------
	var top_sw := func(u: float) -> float:
		return lerpf(14.0, 10.5, clampf(u / 6.4, 0.0, 1.0))
	# Two lifts: the door below, the triple lancet above (the cutter cannot stack them in one wall).
	_wall(b, b.m, stone, 219.0, 262.5, 228.0, 262.5, -0.9, 7.0, 1.0, [[4.5, 2.2, -1.5, 2.4, "arch", null]])
	_wall(b, b.m, stone, 219.0, 262.5, 228.0, 262.5, 7.0, 14.0, 1.0, [
		[3.15, 0.9, 7.5, 10.2, "lancet", b.mat("glass_dark")],
		[4.5, 1.1, 7.5, 10.8, "lancet", b.mat("void")],
		[5.85, 0.9, 7.5, 10.2, "lancet", b.mat("glass_dark")]])
	b.gable(b.m, stone, _p(b, 219.0, 262.5), _p(b, 228.0, 262.5), _o(b) + 14.0, 5.0, 1.0)
	for s: float in [-1.0, 1.0]:
		b.beam(b.d, ashlar, _v(b, 223.5 + s * 4.6, 261.95, 14.05), _v(b, 223.5, 261.95, 19.1), Vector2(0.42, 0.34))
	_dress(b, b.d, ashlar, true, 223.5, 2.2, 262.0, 0.0, 2.4, 1.87, 0.28, 0.34)
	b.d.box(ashlar, _v(b, 223.5, 261.5, 0.05), Vector3(2.6, 0.2, 1.0))
	_dress(b, b.d, ashlar, true, 223.5, 3.4, 262.0, 10.4, 10.4, 2.0, 0.2, 0.26, false, false)
	for o: float in [-1.35, 0.0, 1.35]:
		_dress(b, b.d, ashlar, true, 223.5 + o, 1.1 if o == 0.0 else 0.9, 262.0, 7.5, 10.8 if o == 0.0 else 10.2, 1.3 if o == 0.0 else 1.08, 0.12, 0.2)
	_disc(b, b.d, b.mat("void"), true, 223.5, 262.0, 15.9, 0.6)
	_ring(b, b.d, ashlar, true, 223.5, 261.95, 15.9, 0.72, 10, 0.17)
	_ruin(b, b.m, stone, 219.5, 262.0, 219.5, 268.4, -0.9, top_sw, 1.0, [], 1.2)
	_wall(b, b.m, stone, 227.5, 262.0, 227.5, 268.4, -0.9, 14.0, 1.0, [[3.2, 1.0, 5.5, 8.4, "lancet", b.mat("glass_dark")]])
	# roof: east slope kept, west slope bare rafters
	for j in 3:
		var y0 := 261.9 + j * 2.2
		_slab(b.m, slate, _v(b, 227.7, y0, 13.7), _v(b, 227.7, y0 + 2.2, 13.7), _v(b, 223.5, y0 + 2.2, 19.0), _v(b, 223.5, y0, 19.0))
	_slab(b.m, slate, _v(b, 219.3, 261.9, 13.7), _v(b, 219.3, 263.0, 13.7), _v(b, 223.5, 263.0, 19.0), _v(b, 223.5, 261.9, 19.0))
	b.beam(b.m, wood, _v(b, 223.5, 261.9, 18.9), _v(b, 223.5, 268.4, 18.9), Vector2(0.3, 0.3))
	for j in 5:
		var yy := 262.4 + j * 1.5
		b.beam(b.m, wood, _v(b, 227.7, yy, 13.6), _v(b, 223.5, yy, 18.9), Vector2(0.26, 0.22))
		if j != 2 and j != 4:
			b.beam(b.m, wood, _v(b, 219.3, yy, 13.6), _v(b, 223.5, yy, 18.9) if j % 2 == 0 else _v(b, 221.0, yy, 16.0), Vector2(0.26, 0.22))
	_rubble(b, b.d, 222.5, 265.2, 14, 2.4, 0.0, 0.9)
	_moss_patch(b, b.d, 221.5, 264.5, 0.04, 1.3, 1.0)
	# ---------------- north transept (A6) ----------------------------------------------
	_wall(b, b.m, stone, 219.5, 278.0, 219.5, 284.0, -0.9, 14.0, 1.0, [[3.0, 1.0, 5.5, 8.4, "lancet", b.mat("glass_dark")]])
	_wall(b, b.m, stone, 227.5, 278.0, 227.5, 284.0, -0.9, 14.0, 1.0, [[3.0, 1.0, 5.5, 8.4, "lancet", b.mat("glass_dark")]])
	_wall(b, b.m, stone, 219.0, 283.5, 228.0, 283.5, -0.9, 14.0, 1.0, [
		[7.7, 1.3, 4.2, 6.1, "arch", b.mat("void")],
		[3.0, 1.0, 7.5, 10.4, "lancet", b.mat("glass_dark")],
		[4.5, 1.3, 7.5, 11.0, "lancet", b.mat("void")]])
	b.gable(b.m, stone, _p(b, 219.0, 283.5), _p(b, 228.0, 283.5), _o(b) + 14.0, 5.0, 1.0)
	b.steps(b.d, stone, _v(b, 226.9, 278.4, 0.0) , Vector2(0, -1), 4.2, 4.6, 1.3)
	_bx(b, b.d, stone, 226.25, 278.2, 227.0, 283.0, -0.5, 0.0)
	for j in 3:
		var y0 := 277.9 + j * 2.15
		for s: float in [219.3, 227.7]:
			_slab(b.m, slate, _v(b, s, y0, 13.7), _v(b, s, y0 + 2.15, 13.7), _v(b, 223.5, y0 + 2.15, 19.0), _v(b, 223.5, y0, 19.0))
	b.beam(b.m, wood, _v(b, 223.5, 277.9, 18.9), _v(b, 223.5, 284.3, 18.9), Vector2(0.3, 0.3))
	for s: float in [-1.0, 1.0]:
		b.beam(b.d, ashlar, _v(b, 223.5 + s * 4.6, 284.05, 14.05), _v(b, 223.5, 284.05, 19.1), Vector2(0.42, 0.34))
	_dress(b, b.d, ashlar, true, 223.5, 3.4, 284.05, 10.4, 10.4, 2.0, 0.2, 0.26, false, false)
	_dress(b, b.d, ashlar, true, 226.7, 1.3, 283.0, 4.2, 6.1, 1.1, 0.2, 0.26)
	_rubble(b, b.d, 222.0, 281.0, 6, 1.6, 0.0, 0.6)
	# ---------------- presbytery (A7) ---------------------------------------------------
	var gx := 234.3
	var springs := [7.6, 8.6, 9.2, 8.6, 7.6]
	var panes := [b.mat("glow_dim"), b.mat("glass_dark"), b.mat("glow_dim"), b.mat("glass_dark"), b.mat("glow_dim")]
	var eh := []
	for i in 5:
		eh.append([5.0 + (i - 2) * 1.15, 1.0, 4.3, springs[i], "lancet", panes[i]])
	_wall(b, b.m, stone, gx, 268.0, gx, 278.0, -0.9, 15.0, 1.4, eh)
	b.gable(b.m, stone, _p(b, gx, 268.0), _p(b, gx, 278.0), _o(b) + 15.0, 6.0, 1.4)
	for f: float in [233.55, 235.05]:
		_dress(b, b.m, ashlar, false, 273.0, 6.4, f, 7.0, 7.0, 7.2, 0.3, 0.3, false, false)
		for i in 5:
			_dress(b, b.d, ashlar, false, 273.0 + (i - 2) * 1.15, 1.0, f, 4.3, springs[i], 1.2, 0.08, 0.22, i == 0 or i == 4, false)
	for s: float in [-1.0, 1.0]:
		_bx(b, b.d, ashlar, 235.0 - 0.12, 273.0 + s * 3.2 - 0.14, 235.05, 273.0 + s * 3.2 + 0.14, 4.3, 7.0)
	for i in 4:
		_bx(b, b.d, ashlar, 235.0, 273.0 + (i - 1.5) * 1.15 - 0.06, 235.12, 273.0 + (i - 1.5) * 1.15 + 0.06, 4.3, 9.2)
	for f: float in [235.1]:
		_disc(b, b.d, b.mat("glow_dim"), false, 273.0, f, 12.4, 0.95)
		_disc(b, b.d, b.mat("glass_dark"), false, 271.1, f, 11.6, 0.6)
		_disc(b, b.d, b.mat("glass_dark"), false, 274.9, f, 11.6, 0.6)
		_ring(b, b.d, ashlar, false, 273.0, 235.2, 12.4, 1.05, 14, 0.18)
		_ring(b, b.d, ashlar, false, 271.1, 235.2, 11.6, 0.68, 10, 0.14)
		_ring(b, b.d, ashlar, false, 274.9, 235.2, 11.6, 0.68, 10, 0.14)
	for s: float in [-1.0, 1.0]:
		b.beam(b.d, ashlar, _v(b, 235.0, 273.0 + s * 5.2, 15.05), _v(b, 235.0, 273.0, 21.1), Vector2(0.5, 0.36))
	_pinnacle(b, b.d, ashlar, 234.3, 273.0, 20.9, 21.8, 0.5, 1.4)
	for s: float in [-1.0, 1.0]:
		var cy2 := 268.0 if s < 0.0 else 278.0
		_bx(b, b.m, stone, 233.4, cy2 - 0.75, 235.0, cy2 + 0.75, -0.9, 9.0)
		_bx(b, b.d, ashlar, 233.35, cy2 - 0.8, 235.05, cy2 + 0.8, 9.0, 9.3, 0.8)
		_bx(b, b.m, stone, 233.6, cy2 - 0.55, 234.9, cy2 + 0.55, 9.3, 15.0)
		_pinnacle(b, b.m, ashlar, 234.25, cy2, 15.0, 17.2, 0.95, 2.4)
		b.solid(_v(b, 234.2, cy2, 5.0), Vector3(1.6, 12.0, 1.5))
	# long walls
	var sw := []
	var nw := []
	for u: float in [2.0, 5.0]:
		sw.append([u - 0.65, 0.9, 4.0, 9.4, "lancet", b.mat("glass_dark")])
		sw.append([u + 0.65, 0.9, 4.0, 9.4, "lancet", b.mat("void")])
		nw.append([u - 0.65, 0.9, 7.6, 10.2, "lancet", b.mat("glass_dark")])
		nw.append([u + 0.65, 0.9, 7.6, 10.2, "lancet", b.mat("void")])
	_wall(b, b.m, stone, 228.0, 268.6, 235.0, 268.6, -0.9, 15.0, 1.2, sw)
	_wall(b, b.m, stone, 228.0, 277.4, 235.0, 277.4, -0.9, 15.0, 1.2, nw)
	for u: float in [230.0, 233.0]:
		for o: float in [-0.65, 0.65]:
			_dress(b, b.d, ashlar, true, u + o, 0.9, 268.0, 4.0, 9.4, 1.08, 0.12, 0.22)
			_dress(b, b.d, ashlar, true, u + o, 0.9, 269.2, 4.0, 9.4, 1.08, 0.12, 0.22, true, false)
			_dress(b, b.d, ashlar, true, u + o, 0.9, 278.0, 7.6, 10.2, 1.08, 0.12, 0.22)
			_dress(b, b.d, ashlar, true, u + o, 0.9, 276.8, 7.6, 10.2, 1.08, 0.12, 0.22, true, false)
		_dress(b, b.d, ashlar, true, u, 2.5, 268.0, 9.4, 9.4, 1.9, 0.2, 0.26, false, false)
		_disc(b, b.d, b.mat("glass_dark"), true, u, 268.0, 12.3, 0.55)
		_ring(b, b.d, ashlar, true, u, 267.95, 12.3, 0.65, 10, 0.14)
	_buttress(b, b.m, stone, ashlar, 231.5, 268.0, Vector2(0, -1), 1.0, 1.2, 13.0, 2.6, -0.9)
	b.solid(_v(b, 231.5, 267.4, 5.0), Vector3(1.0, 11.0, 1.2))
	_band(b, b.d, ashlar, 228.0, 268.6, 235.0, 268.6, 14.55, 14.75, 1.2)
	_band(b, b.d, ashlar, 228.0, 277.4, 235.0, 277.4, 14.55, 14.75, 1.2)
	_band(b, b.d, ashlar, 228.0, 268.6, 235.0, 268.6, 3.3, 3.45, 1.2)
	_row(b, b.d, stone, 228.2, 268.6, 234.8, 268.6, 14.3, 0.8, Vector3(0.28, 0.34, 0.28), Vector2(0, -0.68))
	_row(b, b.d, stone, 228.2, 277.4, 234.8, 277.4, 14.3, 0.8, Vector3(0.28, 0.34, 0.28), Vector2(0, 0.68))
	# roof, ridge sagging toward the east
	var hrs := [21.1, 20.8, 20.4]
	var xsg := [228.0, 231.6, 235.2]
	for j in 2:
		for ye: float in [267.4, 278.6]:
			if j == 1 and ye < 270.0:
				continue
			_slab(b.m, slate, _v(b, xsg[j], ye, 14.5), _v(b, xsg[j + 1], ye, 14.5), _v(b, xsg[j + 1], 273.0, hrs[j + 1]), _v(b, xsg[j], 273.0, hrs[j]))
	for xx: float in [228.8, 231.0, 233.2]:
		for ye: float in [267.5, 278.5]:
			b.beam(b.m, wood, _v(b, xx, ye, 14.4), _v(b, xx, 273.0, 20.9 - (xx - 228.0) * 0.1), Vector2(0.28, 0.22))
		b.beam(b.m, wood, _v(b, xx, 268.8, 15.1), _v(b, xx, 277.2, 15.1), Vector2(0.28, 0.3))
	b.beam(b.m, wood, _v(b, 228.0, 273.0, 21.0), _v(b, 235.0, 273.0, 20.3), Vector2(0.3, 0.3))
	# high altar, candles, reredos wall
	_bx(b, b.m, ashlar, 232.05, 271.7, 233.25, 274.3, 0.3, 1.45)
	_bx(b, b.d, ashlar, 231.95, 271.6, 233.35, 274.4, 1.45, 1.6)
	b.m.box(b.mat("cloth_red"), _v(b, 231.93, 273.0, 1.15), Vector3(0.08, 0.9, 2.2))
	for cy3: float in [271.8, 272.6, 273.4, 274.2]:
		var ch := 1.6 + (0.25 if int(cy3 * 10) % 2 == 0 else 0.0)
		b.d.tube(b.mat("lime"), _v(b, 232.7, cy3, 1.6), _v(b, 232.7, cy3, ch + 0.3), 0.05, 0.05, 5)
		b.d.box(b.mat("fire"), _v(b, 232.7, cy3, ch + 0.38), Vector3(0.07, 0.12, 0.07))
	for cy3: float in [270.9, 275.1]:
		b.d.tube(b.mat("iron"), _v(b, 232.4, cy3, 0.3), _v(b, 232.4, cy3, 2.0), 0.04, 0.04, 5)
		b.d.tube(b.mat("lime"), _v(b, 232.4, cy3, 2.0), _v(b, 232.4, cy3, 2.35), 0.06, 0.06, 5)
		b.d.box(b.mat("fire"), _v(b, 232.4, cy3, 2.42), Vector3(0.08, 0.14, 0.08))
	b.light(_v(b, 232.6, 273.0, 2.6), 2.2, 10.0)
	_rubble(b, b.d, 229.5, 270.0, 6, 1.0, 0.0, 0.5)
	# ---------------- sacristy (A8) -------------------------------------------------------
	var s_top := func(y: float) -> float:
		return 6.4 - (y - 278.0) * 0.27 - 0.25
	for x: float in [228.4, 233.6]:
		for j in 4:
			var ya := 278.0 + 1.1 * j + (0.0 if j > 0 else 0.0)
			var yb := minf(278.0 + 1.1 * (j + 1), 282.5)
			var hl := []
			if x > 230.0 and j == 2:
				hl = [[0.55, 0.7, 2.4, 3.8, "lancet", b.mat("glow_dim")]]
			_wall(b, b.m, stone, x, ya, x, yb, -0.9, s_top.call((ya + yb) * 0.5), 0.8, hl)
	_wall(b, b.m, stone, 228.0, 282.1, 234.0, 282.1, -0.9, 5.2, 0.8, [[3.0, 1.5, -1.5, 2.2, "arch", null]])
	_dress(b, b.d, ashlar, true, 231.0, 1.5, 282.55, 0.0, 2.2, 1.28, 0.22, 0.26)
	b.door(b.d, _v(b, 231.0, 282.14, 0.0), 1.5, 2.9, Basis(Vector3.UP, PI), true)
	_bx(b, b.d, ashlar, 230.0, 282.5, 232.0, 283.5, -0.6, 0.1)
	_slab(b.m, stone, _v(b, 227.7, 277.9, 6.6), _v(b, 234.3, 277.9, 6.6), _v(b, 234.3, 282.9, 5.25), _v(b, 227.7, 282.9, 5.25), 0.32)
	_rubble(b, b.d, 233.0, 281.0, 3, 0.8, 0.0, 0.4)
	_keep(b, 218.8, 261.7, 228.2, 284.3, 0.3)
	_keep(b, 227.8, 266.8, 235.2, 282.9, 0.2)
	b.finish()


static func _belfry_window(b: BLD, along_x: bool, u: float, face: float) -> void:
	var ashlar := b.mat("ashlar")
	_dress(b, b.d, ashlar, along_x, u, 1.0, face, 21.8, 24.0, 1.2, 0.16, 0.24)
	# louvre slats inside the opening
	for i in 8:
		var h := 22.0 + i * 0.3
		if along_x:
			b.d.box(b.mat("wood"), _v(b, u, face + (0.0 if face < 273.0 else 0.0), h), Vector3(0.9, 0.07, 0.12), Basis.IDENTITY.rotated(Vector3.RIGHT, 0.5))
		else:
			b.d.box(b.mat("wood"), _v(b, face, u, h), Vector3(0.12, 0.07, 0.9), Basis.IDENTITY.rotated(Vector3.FORWARD, 0.5))


## The octagonal spire, snapped off a little below its point: jagged top, hollow shell, ribs, lucarnes.
static func _broken_spire(b: BLD, cx: float, cy: float, h0: float) -> void:
	var ashlar := b.mat("ashlar")
	var stone := b.mat("stone")
	var R0 := 3.75
	var full := 12.6
	var hs := [11.0, 7.6, 9.8, 6.4, 9.2, 10.6, 7.2, 9.6]
	var n := 8
	var mid := _v(b, cx, cy, h0 + 4.0)
	var out := []
	var inn := []
	for i in n:
		var a := PI / 8.0 + TAU * i / n
		var r: float = R0 * (1.0 - float(hs[i]) / full)
		out.append([a, r, float(hs[i])])
	for i in n:
		var j := (i + 1) % n
		var a0: float = out[i][0]
		var a1: float = out[j][0]
		var r0: float = out[i][1]
		var r1: float = out[j][1]
		var t0: float = out[i][2]
		var t1: float = out[j][2]
		var p0 := _v(b, cx + cos(a0) * R0, cy + sin(a0) * R0, h0)
		var p1 := _v(b, cx + cos(a1) * R0, cy + sin(a1) * R0, h0)
		var q0 := _v(b, cx + cos(a0) * r0, cy + sin(a0) * r0, h0 + t0)
		var q1 := _v(b, cx + cos(a1) * r1, cy + sin(a1) * r1, h0 + t1)
		b.m.quad(ashlar, p0, p1, q1, q0, mid)
		# inner skin and the broken rim
		var k := 0.5
		var ri0 := maxf(r0 - 0.42, 0.05)
		var ri1 := maxf(r1 - 0.42, 0.05)
		var s0 := (R0 - k)
		var pi0 := _v(b, cx + cos(a0) * s0, cy + sin(a0) * s0, h0)
		var pi1 := _v(b, cx + cos(a1) * s0, cy + sin(a1) * s0, h0)
		var qi0 := _v(b, cx + cos(a0) * ri0, cy + sin(a0) * ri0, h0 + t0)
		var qi1 := _v(b, cx + cos(a1) * ri1, cy + sin(a1) * ri1, h0 + t1)
		var far := mid + (p0 + p1 - mid * 2.0) * 3.0
		b.m.quad(stone, pi0, pi1, qi1, qi0, far)
		b.m.quad(ashlar, q0, q1, qi1, qi0, _v(b, cx, cy, h0 + 1.0))
		# crocket on the arris
		for c in 6:
			var tt := 0.12 + c * 0.14
			if tt * t0 < t0 - 0.4:
				var rr: float = R0 * (1.0 - tt * t0 / full) + 0.05
				b.d.box(ashlar, _v(b, cx + cos(a0) * rr, cy + sin(a0) * rr, h0 + tt * t0), Vector3(0.2, 0.28, 0.2), Basis(Vector3.UP, a0))
	# lucarnes (little gabled openings) on the four cardinal faces
	for i in 4:
		var a := i * PI * 0.5
		var rr := R0 * (1.0 - 4.2 / full) * 0.93
		var lx := cx + cos(a) * rr
		var ly := cy + sin(a) * rr
		b.d.box(ashlar, _v(b, lx, ly, h0 + 4.2), Vector3(0.9, 1.4, 0.9), Basis(Vector3.UP, -a))
		b.d.box(b.mat("void"), _v(b, lx + cos(a) * 0.42, ly + sin(a) * 0.42, h0 + 4.2), Vector3(0.16, 0.8, 0.4), Basis(Vector3.UP, -a))
		b.spire(b.d, ashlar, _v(b, lx, ly, h0 + 4.9), 0.78, 0.9, 4, PI * 0.25 - a)


# =====================================================================================
# A9 / A10  Cloister outline + east range
# =====================================================================================

static func _cloister(k) -> void:
	var b: BLD = k.begin("Abbey Cloister", 211.5, 287.0, 0, 35, 18)
	var stone := b.mat("stone")
	var ashlar := b.mat("ashlar")
	var dark := b.mat("dark")
	var wood := b.mat("wood")
	var rng := b.rng
	# ---------------- paved walks (the church floor level, a 0.2 m step down to the garth) -------
	for r: Array in [[195.9, 278.2, 219.0, 282.7], [195.9, 282.7, 199.5, 293.0], [214.5, 282.7, 219.0, 293.0]]:
		_bx(b, b.m, dark, r[0], r[1], r[2], r[3], -1.5, 0.0)
		_sol(b, r[0], r[1], r[2], r[3], -1.5, 0.0)
	# roof scars on the nave's north wall: the lean-to roof of the south walk is gone
	_bx(b, b.d, ashlar, 195.9, 278.2, 219.0, 278.5, 5.3, 5.5, 0.6)
	for x: float in [196.5, 198.1, 199.7, 201.3, 202.9, 204.5, 206.1, 207.7, 209.3, 210.9]:
		b.d.box(stone, _v(b, x, 278.45, 4.9), Vector3(0.3, 0.4, 0.4))
		if rng.randf() < 0.45:
			b.beam(b.m, wood, _v(b, x, 278.3, 5.3), _v(b, x, 280.4 + rng.randf() * 0.5, 4.2 - rng.randf() * 0.4), Vector2(0.22, 0.2))
	# ---------------- arcade stubs on the garth sides ------------------------------------------
	var south := [195.9, 199.5, 202.5, 205.5, 208.5, 211.5, 214.5]
	var sh := [5.0, 5.0, 1.8, 3.6, 5.0, 5.0, 2.4]
	_arcade(b, true, 282.7, south, sh, [0, 1, 4], [0, 1, 4])
	var west := [282.7, 285.7, 288.7]
	_arcade(b, false, 199.5, west, [5.0, 5.0, 2.0], [0], [0])
	var east := [282.7, 285.7, 288.7, 291.7]
	_arcade(b, false, 214.5, east, [5.0, 5.0, 5.0, 2.2], [1], [0, 1])
	# west cloister wall with a doorway out
	var top_w := func(u: float) -> float:
		return lerpf(4.8, 3.2, clampf(u / 10.0, 0.0, 1.0))
	_ruin(b, b.m, stone, 195.3, 283.0, 195.3, 293.0, -0.9, top_w, 0.8, [
		[1.8, 1.4, 1.0, 2.8, "arch", null],
		[5.0, 2.2, -1.5, 2.2, "arch", null],
		[8.4, 1.4, 1.0, 2.8, "arch", null]], 1.4)
	_dress(b, b.d, ashlar, false, 288.0, 2.2, 195.75, 0.0, 2.2, 1.87, 0.22, 0.28)
	_rubble(b, b.d, 197.5, 283.8, 8, 1.4, 0.0, 0.6)
	_rubble(b, b.d, 210.0, 280.5, 6, 2.0, 0.0, 0.6)
	_rubble(b, b.d, 216.8, 286.0, 8, 1.5, 0.0, 0.7)
	_rubble(b, b.d, 202.0, 286.0, 5, 1.8, 0.0, 0.5)
	_moss_patch(b, b.d, 207.0, 288.0, 0.04, 3.0, 2.2)
	_moss_patch(b, b.d, 203.0, 291.0, 0.04, 2.0, 1.5)
	_moss_patch(b, b.d, 211.0, 285.5, 0.04, 2.2, 1.4)
	# a well in the garth
	_bx(b, b.m, stone, 208.9, 288.9, 210.9, 290.9, 0.0, 0.95)
	_bx(b, b.d, ashlar, 208.8, 288.8, 211.0, 291.0, 0.95, 1.12)
	_bx(b, b.d, b.mat("void"), 209.25, 289.25, 210.55, 290.55, 1.1, 1.14)
	_sol(b, 208.8, 288.8, 211.0, 291.0, 0.0, 1.1)
	# ---------------- east range (A10): chapter house below, dormitory ruin above ------------------
	_bx(b, b.m, dark, 220.0, 284.0, 227.0, 292.0, -1.5, 0.0)
	_sol(b, 220.0, 284.0, 227.0, 292.0, -1.5, 0.0)
	var top_r := func(u: float) -> float:
		return 9.0
	# Ground storey (door + lancets) and the ruined dormitory storey as two lifts: the upper
	# lancets stand right over the lower openings, which one wall cannot cut.
	var lw := [[1.6, 1.2, 0.9, 2.5, "lancet", null], [6.4, 1.2, 0.9, 2.5, "lancet", null], [4.0, 2.2, -1.5, 2.4, "arch", null]]
	var lw_up := []
	for u: float in [1.6, 4.0, 6.4]:
		lw_up.append([u, 0.9, 5.9, 7.2, "lancet", null])
	_wall(b, b.m, stone, 219.5, 284.0, 219.5, 292.5, -0.9, 4.6, 1.0, lw)
	_ruin(b, b.m, stone, 219.5, 284.0, 219.5, 292.5, 4.6, top_r, 1.0, lw_up, 1.8)
	var ew := [[2.0, 1.2, 0.9, 2.5, "lancet", null], [6.0, 1.2, 0.9, 2.5, "lancet", null]]
	var ew_up := []
	for u: float in [1.6, 4.0, 6.4]:
		ew_up.append([u, 0.9, 5.9, 7.2, "lancet", null])
	_wall(b, b.m, stone, 227.5, 284.0, 227.5, 292.5, -0.9, 4.6, 1.0, ew)
	_ruin(b, b.m, stone, 227.5, 284.0, 227.5, 292.5, 4.6, top_r, 1.0, ew_up, 2.2)
	var top_n := func(u: float) -> float:
		return lerpf(8.5, 4.0, clampf(u / 8.5, 0.0, 1.0))
	_ruin(b, b.m, stone, 219.0, 292.0, 228.0, 292.0, -0.9, top_n, 1.0, [[3.0, 1.0, 0.9, 2.5, "lancet", null], [6.0, 1.0, 5.9, 7.2, "lancet", null]], 2.2)
	for xx: float in [220.0]:
		_dress(b, b.d, ashlar, false, 288.0, 2.2, 219.0, 0.0, 2.4, 1.87, 0.26, 0.32)
		for u: float in [285.6, 290.4]:
			_dress(b, b.d, ashlar, false, u, 1.2, 219.0, 0.9, 2.5, 1.44, 0.14, 0.24)
		for u: float in [285.6, 288.0, 290.4]:
			_dress(b, b.d, ashlar, false, u, 0.9, 219.0, 5.9, 7.2, 1.08, 0.14, 0.24)
	_band(b, b.d, ashlar, 219.5, 284.0, 219.5, 292.5, 4.1, 4.3, 1.0)
	_band(b, b.d, ashlar, 227.5, 284.0, 227.5, 292.5, 4.1, 4.3, 1.0)
	# dormitory floor: joists mostly gone
	for j in 6:
		var yy := 284.8 + j * 1.3
		if rng.randf() < 0.55:
			b.beam(b.m, wood, _v(b, 219.9, yy, 4.0), _v(b, 227.1, yy, 4.0) if j % 3 == 0 else _v(b, 219.9 + rng.randf_range(1.5, 3.5), yy, 3.7), Vector2(0.3, 0.34))
	_bx(b, b.m, wood, 225.4, 283.6, 227.4, 286.6, 3.95, 4.2)
	_sol(b, 225.4, 283.6, 227.4, 286.6, 3.95, 4.2)
	# chapter-house column
	b.m.tube(stone, _v(b, 223.5, 288.0, 0.0), _v(b, 223.5, 288.0, 4.0), 0.42, 0.42, 8)
	b.d.box(ashlar, _v(b, 223.5, 288.0, 0.15), Vector3(1.0, 0.3, 1.0))
	b.d.box(ashlar, _v(b, 223.5, 288.0, 3.9), Vector3(1.15, 0.3, 1.15))
	b.solid(_v(b, 223.5, 288.0, 2.0), Vector3(0.9, 4.0, 0.9))
	_rubble(b, b.d, 224.0, 289.5, 12, 2.4, 0.0, 0.8)
	_moss_patch(b, b.d, 222.0, 286.5, 0.04, 1.2, 1.0)
	_keep(b, 218.8, 283.8, 228.2, 292.9, 0.3)
	_keep(b, 197.0, 290.5, 200.0, 294.0, 0.0)   # no tree against the north walk
	_keep(b, 194.8, 282.4, 196.0, 293.2, 0.1)
	_keep(b, 195.4, 278.2, 219.0, 283.2, 0.0)
	b.finish()


## Arcade stubs along a garth side. along_x: the arcade runs west-east at map y = line; else north-south at x = line.
## stations: piers; heights: their heights; arches / walls: bay indices that keep an arch / a dwarf wall.
static func _arcade(b: BLD, along_x: bool, line: float, stations: Array, heights: Array, arches: Array, walls: Array) -> void:
	var stone := b.mat("stone")
	var ashlar := b.mat("ashlar")
	for i in stations.size():
		var u: float = stations[i]
		var h: float = heights[i]
		var x := u if along_x else line
		var y := line if along_x else u
		_bx(b, b.m, stone, x - 0.3, y - 0.3, x + 0.3, y + 0.3, -0.9, h)
		_bx(b, b.d, ashlar, x - 0.4, y - 0.4, x + 0.4, y + 0.4, -0.2, 0.35, 0.85)
		_bx(b, b.d, ashlar, x - 0.4, y - 0.4, x + 0.4, y + 0.4, h - 0.3, h, 1.0)
		for o: Array in [[-0.22, -0.22], [0.22, -0.22], [-0.22, 0.22], [0.22, 0.22]]:
			b.d.tube(ashlar, _v(b, x + float(o[0]), y + float(o[1]), 0.3), _v(b, x + float(o[0]), y + float(o[1]), h - 0.3), 0.07, 0.07, 5)
		_sol(b, x - 0.35, y - 0.35, x + 0.35, y + 0.35, 0.0, h)
		if h < 4.0:
			_moss_patch(b, b.d, x, y, h + 0.02, 0.25, 0.25)
			_rubble(b, b.d, x, y, 3, 0.9, 0.0, 0.4)
	for i in stations.size() - 1:
		var u0: float = stations[i]
		var u1: float = stations[i + 1]
		var mid := (u0 + u1) * 0.5
		var span := u1 - u0
		var ax := u0 if along_x else line
		var ay := line if along_x else u0
		var bx := u1 if along_x else line
		var by := line if along_x else u1
		if i in walls:
			b.wall(b.m, stone, _p(b, ax, ay), _p(b, bx, by), _o(b) - 0.9, _o(b) + 1.0, 0.5)
			_bx(b, b.d, ashlar, minf(ax, bx) - (0.0 if along_x else 0.34), minf(ay, by) - (0.34 if along_x else 0.0), maxf(ax, bx) + (0.0 if along_x else 0.34), maxf(ay, by) + (0.34 if along_x else 0.0), 1.0, 1.12)
		if i in arches:
			var cx2 := mid if along_x else line
			var cy2 := line if along_x else mid
			_dress(b, b.m, ashlar, along_x, mid, span - 0.7, line, 3.0, 3.0, 1.7, 0.3, 0.5, false, false)
			_bx(b, b.d, ashlar, minf(ax, bx), minf(ay, by) - (0.0 if not along_x else 0.28), maxf(ax, bx), maxf(ay, by) + (0.0 if not along_x else 0.28), 4.75, 5.0) if along_x else _bx(b, b.d, ashlar, line - 0.28, minf(ay, by), line + 0.28, maxf(ay, by), 4.75, 5.0)
