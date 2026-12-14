extends RefCounted
## Witch-hunter zone buildings: Hunter's Ridge, Ridge Camp, Marshwatch, Southern Exit, the Hollow.
## Plan: levels/witch_hunter/BUILDINGS_PLAN.md sections 1, 2, 7, 9, 10.
## Every building is one static func; the small helpers below draw the shared pieces
## (log, window, quoins, cloth, stairs, palisade...). Local frame: see witch_hunter_bld.gd.

const BLD := preload("res://levels/witch_hunter/witch_hunter_bld.gd")


static func build(k) -> void:
	_watchtower(k)
	_barmkin(k)
	_bothy(k)
	_longhouse(k)
	_stable(k)
	_watch_platform(k)
	_palisade_camp(k)
	_stilt_hut(k)
	_storehouse(k)
	_landing(k)
	_gatehouse(k)
	_wall_stub(k, "Southern Exit West Wall", 165.0, 4.5, 13.5, true)
	_wall_stub(k, "Southern Exit East Wall", 195.0, 4.5, 12.5, false)
	_hermit(k)
	_mire_steps(k)


# ======================================================================================
# Shared helpers
# ======================================================================================

## Point on a wall face: p = lateral centre on the face (y = 0), n = outward unit normal.
static func _face(p: Vector3, n: Vector3, x: float, y: float, off := 0.0) -> Vector3:
	return p + Vector3.UP.cross(n) * x + Vector3(0, y, 0) + n * off


static func _fbasis(n: Vector3) -> Basis:
	return Basis(Vector3.UP.cross(n), Vector3.UP, n)


## A box set on a face: x lateral, y height of its centre, size = (lateral, up, out).
static func _fbox(mb, mat: Material, p: Vector3, n: Vector3, x: float, y: float, off: float, size: Vector3) -> void:
	mb.box(mat, _face(p, n, x, y, off), size, _fbasis(n))


## A flat rectangle laid on a face (decal).
static func _panel(mb, mat: Material, p: Vector3, n: Vector3, x0: float, x1: float, y0: float, y1: float, off := 0.03) -> void:
	mb.quad(mat, _face(p, n, x0, y0, off), _face(p, n, x1, y0, off), _face(p, n, x1, y1, off), _face(p, n, x0, y1, off), p - n * 4.0 + Vector3(0, 5, 0))


## One pointed ("lancet") or flat window decal: dark pane framed by dressed stone with proud jambs and sill.
static func _window(b: BLD, p: Vector3, n: Vector3, x: float, y: float, w: float, h: float, pane: Material, style := "lancet", trim: Material = null, mullion := false) -> void:
	var tm: Material = trim if trim else b.mat("ashlar")
	var rise := w * 1.2 if style == "lancet" else 0.0
	var spring := y + h - rise
	var steps := 8 if rise > 0.0 else 1
	var st := "lancet" if rise > 0.0 else "flat"
	for pass_i in 2:
		var ww := w if pass_i == 1 else w + 0.34
		var yy := y if pass_i == 1 else y - 0.1
		var rr := rise if pass_i == 1 else (rise * (w + 0.34) / w if rise > 0.0 else 0.0)
		var sp := spring if pass_i == 1 else spring + (0.0 if rise > 0.0 else 0.17)
		var mat: Material = pane if pass_i == 1 else tm
		var off := 0.045 if pass_i == 1 else 0.03
		for i in steps:
			var s0 := float(i) / steps
			var s1 := float(i + 1) / steps
			var x0 := x - ww * 0.5 + ww * s0
			var x1 := x - ww * 0.5 + ww * s1
			var t0 := sp + rr * b._head(st, s0)
			var t1 := sp + rr * b._head(st, s1)
			if rise == 0.0:
				t0 = y + h + (0.0 if pass_i == 1 else 0.17)
				t1 = t0
			b.d.quad(mat, _face(p, n, x0, yy, off), _face(p, n, x1, yy, off), _face(p, n, x1, t1, off), _face(p, n, x0, t0, off), p - n * 4.0 + Vector3(0, 5, 0))
	# Proud jambs and sill.
	for s: float in [-1.0, 1.0]:
		_fbox(b.d, tm, p, n, x + s * (w * 0.5 + 0.08), (y + spring) * 0.5, 0.07, Vector3(0.16, spring - y + 0.1, 0.16))
	_fbox(b.d, tm, p, n, x, y - 0.07, 0.1, Vector3(w + 0.46, 0.14, 0.26))
	if mullion:
		_fbox(b.d, tm, p, n, x, (y + spring) * 0.5, 0.06, Vector3(0.1, spring - y, 0.12))


## Corner stones (long and short, alternating) up all four corners of a rectangle of outer half-size hx, hz.
static func _quoins(mb, mat: Material, hx: float, hz: float, y0: float, y1: float, size := 0.4) -> void:
	var rows := int((y1 - y0) / size)
	for sx: float in [-1.0, 1.0]:
		for sz: float in [-1.0, 1.0]:
			for i in rows:
				var y := y0 + (i + 0.5) * size
				var long_x := (i + (1 if sx * sz > 0.0 else 0)) % 2 == 0
				var lx := 0.9 if long_x else 0.5
				var lz := 0.5 if long_x else 0.9
				mb.box(mat, Vector3(sx * (hx + 0.05 - lx * 0.5), y, sz * (hz + 0.05 - lz * 0.5)), Vector3(lx, size - 0.03, lz))


## A projecting string course round a rectangle (outer half-size hx, hz).
static func _ring(mb, mat: Material, hx: float, hz: float, y: float, h: float, proud: float) -> void:
	for s: float in [-1.0, 1.0]:
		mb.box(mat, Vector3(0, y, s * (hz + proud * 0.5 - 0.01)), Vector3(2.0 * (hx + proud), h, proud))
		mb.box(mat, Vector3(s * (hx + proud * 0.5 - 0.01), y, 0), Vector3(proud, h, 2.0 * (hz + proud)))


## Cloth hung between four points, drawn from both sides.
static func _cloth(mb, mat: Material, a: Vector3, b2: Vector3, c: Vector3, d: Vector3) -> void:
	var n := (b2 - a).cross(d - a).normalized()
	var mid := (a + b2 + c + d) * 0.25
	mb.quad(mat, a, b2, c, d, mid - n * 2.0)
	mb.quad(mat, a, b2, c, d, mid + n * 2.0)


## A banner pole with a hanging banner (dir = way the flag streams, horizontal unit).
static func _banner(b: BLD, base: Vector3, top_y: float, dir: Vector3, mat: Material, size := Vector2(1.5, 2.4)) -> void:
	var top := Vector3(base.x, top_y, base.z)
	b.d.tube(b.mat("wood"), base, top, 0.055, 0.04, 5)
	b.d.tube(b.mat("iron"), top, top + Vector3(0, 0.3, 0), 0.05, 0.001, 5)
	var a := top - Vector3(0, 0.15, 0)
	var e := a + dir * size.x
	_cloth(b.d, mat, a, e, e - Vector3(0, size.y * 0.8, 0), a - Vector3(0, size.y, 0))
	b.beam(b.d, b.mat("wood"), a + Vector3(0, 0.02, 0), e + Vector3(0, 0.02, 0), Vector2(0.05, 0.05))


## A vertical log with a sharpened top, 0.5 m into the ground at its foot.
static func _log(mb, mat: Material, x: float, z: float, y0: float, y1: float, r: float, sides := 6, tip := 0.45) -> void:
	mb.tube(mat, Vector3(x, y0, z), Vector3(x, y1, z), r, r * 0.92, sides)
	if tip > 0.0:
		mb.tube(mat, Vector3(x, y1, z), Vector3(x, y1 + tip, z), r * 0.92, 0.012, sides)


## A timber stair from a (foot, on the ground) to c (top), `width` wide, with stringers, treads,
## an outer handrail and a ramp collider so the player simply walks up it.
static func _stair(b: BLD, mat: Material, a: Vector3, c: Vector3, width: float, rail := 1.0) -> void:
	var dir := c - a
	var flat := Vector3(dir.x, 0, dir.z)
	var run := flat.length()
	var fd := flat / run
	var side := Vector3.UP.cross(fd)
	var n := maxi(3, int(round(dir.y / 0.25)))
	var yaw := atan2(fd.x, fd.z)
	for s: float in [-1.0, 1.0]:
		var off := side * s * width * 0.5
		b.beam(b.d, mat, a + off - Vector3(0, 0.3, 0), c + off - Vector3(0, 0.3, 0), Vector2(0.12, 0.32))
	for i in n:
		var h := a.y + dir.y * (i + 1) / n
		var along := run * (i + 0.5) / n
		var p := a + fd * along
		b.d.box(b.mat("plank"), Vector3(p.x, h - 0.04, p.z), Vector3(width, 0.08, run / n + 0.05), Basis(Vector3.UP, yaw))
	if rail != 0.0:
		var off2 := side * rail * (width * 0.5 + 0.03)
		b.beam(b.d, mat, a + off2 + Vector3(0, 0.95, 0), c + off2 + Vector3(0, 0.95, 0), Vector2(0.1, 0.1))
		var posts := maxi(2, int(run / 1.3) + 1)
		for i in posts:
			var t := float(i) / (posts - 1)
			var q := a.lerp(c, t) + off2
			b.beam(b.d, mat, q - Vector3(0, 0.1, 0), q + Vector3(0, 0.95, 0), Vector2(0.1, 0.1))
	var yax := dir.normalized().cross(side)
	b.solid_basis((a + c) * 0.5, Vector3(width, 0.2, dir.length()), Basis(side, yax, dir.normalized()))


## Merlons on the outer half of a wall top (a -> c, left normal = outward), on top of height y.
static func _breastwork(b: BLD, mat: Material, a: Vector2, c: Vector2, y: float, t: float) -> void:
	var dir := (c - a).normalized()
	var out := Vector2(-dir.y, dir.x) * (t * 0.5 - 0.24)
	b.battlements(b.m, mat, a + out, c + out, y, 0.48, 0.95, 0.65, 1.0)


## Dry-stone / rubble heap: a few jittered lumps.
static func _rubble(b: BLD, centre: Vector3, spread: float, count: int, big := 0.5) -> void:
	for i in count:
		var r := b.rng.randf_range(0.18, big)
		var p := centre + Vector3(b.rng.randf_range(-spread, spread), 0, b.rng.randf_range(-spread, spread))
		p.y = b.ground(p.x, p.z) + r * 0.25
		b.d.lump(b.mat("stone") if i % 3 else b.mat("dark"), p, Vector3(r, r * 0.65, r * 0.9), 0.3, b.rng, b.mat("moss") if i % 4 == 0 else null)


## Antlers: two curved tines on each side from a skull at p, spreading along `t` (lateral unit) and facing n.
static func _antlers(b: BLD, p: Vector3, n: Vector3, scale_ := 1.0) -> void:
	var t := Vector3.UP.cross(n)
	var bone := b.mat("lime")
	b.d.box(bone, p, Vector3(0.22, 0.2, 0.3) * scale_, _fbasis(n))
	b.d.box(b.mat("void"), p + n * 0.15 * scale_ + Vector3(0, -0.03, 0), Vector3(0.14, 0.05, 0.02) * scale_, _fbasis(n))
	for s: float in [-1.0, 1.0]:
		var q := p + Vector3(0, 0.1, 0) * scale_
		var pts := [Vector3(0.0, 0.0, 0.0), Vector3(0.3, 0.35, 0.05), Vector3(0.55, 0.85, 0.12), Vector3(0.62, 1.3, 0.2)]
		for i in 3:
			var a: Vector3 = pts[i]
			var c: Vector3 = pts[i + 1]
			b.d.tube(bone, q + (t * a.x * s + Vector3(0, a.y, 0) + n * a.z) * scale_, q + (t * c.x * s + Vector3(0, c.y, 0) + n * c.z) * scale_, 0.045 * scale_, 0.03 * scale_, 4)
		for tine: Array in [[1, 0.2], [2, 0.25]]:
			var base: Vector3 = pts[tine[0]]
			b.d.tube(bone, q + (t * base.x * s + Vector3(0, base.y, 0) + n * base.z) * scale_, q + (t * (base.x + tine[1] * 0.4) * s + Vector3(0, base.y + 0.38, 0) + n * (base.z + 0.05)) * scale_, 0.03 * scale_, 0.012, 4)


# ======================================================================================
# Section 1: Hunter's Ridge
# ======================================================================================

## R1: the watchtower. Battered plinth, rubble shaft with arrow slits, timber hoarding on
## projecting beams round the top, stair turret with a conical cap, signal brazier on the deck.
static func _watchtower(k) -> void:
	var b: BLD = k.begin("Hunters Ridge Watchtower", 84.5, 331.0, 0, 8, 8)
	var stone := b.mat("stone")
	var dark := b.mat("dark")
	var ash := b.mat("ashlar")
	var wood := b.mat("wood")
	var plank := b.mat("plank")
	var iron := b.mat("iron")
	var void_ := b.mat("void")
	var H := 16.4          # top of the stone shaft
	var P := 3.55          # centre line of the walls (outer face at 4.0)
	# Battered plinth, 1.2 m high, with its foot below the ground on every side.
	b.m.box(dark, Vector3(0, 0.25, 0), Vector3(9.9, 1.9, 9.9), Basis.IDENTITY, 8.4 / 9.9)
	b.solid(Vector3(0, 2.0, 0), Vector3(7.9, 4.0, 7.9))
	b.solid(Vector3(0, 0.25, 0), Vector3(9.0, 1.9, 9.0))
	# The shaft: dark footing course, then rubble, four walls in a loop (outer faces at +-4).
	var sides := [[Vector2(-P, P), Vector2(P, P)], [Vector2(P, P), Vector2(P, -P)], [Vector2(P, -P), Vector2(-P, -P)], [Vector2(-P, -P), Vector2(-P, P)]]
	for i in 4:
		var s: Array = sides[i]
		b.wall(b.m, dark, s[0], s[1], 1.1, 2.6, 0.9, [], false)
		if i == 0:
			# South face: the first-floor door at +4.0 on the east side (reached by the stair).
			b.wall(b.m, stone, s[0], s[1], 2.6, H, 0.9, [[P + 2.1, 1.5, 4.0, 6.0, "arch", null]], true)
		else:
			b.wall(b.m, stone, s[0], s[1], 2.6, H, 0.9, [], false)
			b.solid(Vector3((s[0].x + s[1].x) * 0.5, (4.0 + H) * 0.5, (s[0].y + s[1].y) * 0.5), Vector3(maxf(absf(s[1].x - s[0].x), 0.9), H - 4.0, maxf(absf(s[1].y - s[0].y), 0.9)))
	_quoins(b.d, ash, 4.0, 4.0, 1.2, H - 0.2, 0.5)
	for y: float in [4.0, 8.5, 12.5]:
		_ring(b.d, dark, 4.0, 4.0, y, 0.2, 0.1)
	_ring(b.m, dark, 4.0, 4.0, H - 0.1, 0.3, 0.18)     # coping under the hoarding
	# Plank floor, ceiling and joists of the first floor room behind the door.
	b.m.box(plank, Vector3(0, 3.85, 0), Vector3(6.4, 0.3, 6.4))
	b.solid(Vector3(0, 3.85, 0), Vector3(6.4, 0.3, 6.4))
	b.m.box(wood, Vector3(0, 8.4, 0), Vector3(6.4, 0.4, 6.4))
	for x: float in [-2.2, 0.0, 2.2]:
		b.d.box(wood, Vector3(x, 8.0, 0), Vector3(0.3, 0.4, 6.2))
	# Door: ashlar arch and jambs, a dark leaf standing open into the room.
	var sp := Vector3(0, 0, 4.0)
	b.arch_ring(b.d, ash, Vector3(2.1, 6.0, 4.0), 1.5, 1.275, 0.3, 0.52, 9, Basis.IDENTITY, "arch")
	for s2: float in [-1.0, 1.0]:
		b.d.box(ash, Vector3(2.1 + s2 * 0.9, 5.0, 4.0), Vector3(0.3, 2.0, 0.52))
	# Plank leaf hinged on the east jamb, swung in flat against it (90 degrees), and a dim
	# lantern on the far wall so the room reads as a room instead of a black slab.
	b.door(b.d, Vector3(2.72, 4.0, 2.35), 1.4, 2.9, Basis(Vector3.UP, -PI * 0.5), true)
	b.lantern(b.d, Vector3(-2.6, 6.1, -2.85), true, 0.7, 6.5)
	# Windows and arrow slits on all four faces: [normal, centre point].
	var faces := [[Vector3(0, 0, 1), Vector3(0, 0, 4.0)], [Vector3(1, 0, 0), Vector3(4.0, 0, 0)], [Vector3(0, 0, -1), Vector3(0, 0, -4.0)], [Vector3(-1, 0, 0), Vector3(-4.0, 0, 0)]]
	for fi in 4:
		var n: Vector3 = faces[fi][0]
		var p: Vector3 = faces[fi][1]
		for x: float in [-2.3, 2.3]:
			_window(b, p, n, x, 2.0, 0.22, 1.1, void_, "flat")
		_window(b, p, n, -1.6 if fi == 0 else 0.0, 5.4, 0.22, 1.4, void_, "flat")
		for x: float in [-0.55, 0.55]:
			var pane: Material = b.mat("glow_dim") if (fi == 0 and x > 0.0) else b.mat("glass_dark")
			_window(b, p, n, x, 9.4, 0.62, 2.4, pane, "lancet")
		_fbox(b.d, ash, p, n, 0.0, 10.4, 0.08, Vector3(0.14, 2.2, 0.14))      # shared mullion
		for x: float in [-1.8, 1.8]:
			_window(b, p, n, x, 13.8, 0.22, 1.3, void_, "flat")
	# External timber stair along the south wall (rising west to east) to a landing at the door.
	_stair(b, wood, Vector3(-5.8, 0.0, 5.45), Vector3(1.0, 4.0, 5.45), 1.1)
	b.m.box(plank, Vector3(2.1, 3.9, 4.95), Vector3(2.6, 0.2, 1.9))
	b.solid(Vector3(2.1, 3.85, 4.95), Vector3(2.6, 0.3, 1.9))
	for x: float in [1.0, 3.3]:
		var gy := b.ground(x, 5.8)
		b.beam(b.d, wood, Vector3(x, gy - 0.4, 5.85), Vector3(x, 4.95, 5.85), Vector2(0.22, 0.22))
		b.beam(b.d, wood, Vector3(x, 4.95, 5.85), Vector3(x, 3.85, 4.2), Vector2(0.16, 0.16))
	b.beam(b.d, wood, Vector3(1.0, 4.95, 5.9), Vector3(3.4, 4.95, 5.9), Vector2(0.1, 0.1))
	b.beam(b.d, wood, Vector3(3.4, 4.95, 5.9), Vector3(3.4, 4.95, 4.1), Vector2(0.1, 0.1))
	b.lantern(b.d, Vector3(0.9, 5.4, 4.3), false)
	# --- The timber hoarding round the top ---
	var floor_y := H + 0.1
	for fi in 4:
		var n: Vector3 = faces[fi][0]
		var t := Vector3.UP.cross(n)
		for x: float in [-3.3, -1.65, 0.0, 1.65, 3.3]:
			var base: Vector3 = n * 3.2 + t * x
			b.beam(b.d, wood, base + Vector3(0, H - 0.35, 0), base + n * 2.2 + Vector3(0, H - 0.35, 0), Vector2(0.28, 0.34))
			b.beam(b.d, wood, base + n * 0.9 + Vector3(0, H - 1.7, 0), base + n * 2.05 + Vector3(0, H - 0.5, 0), Vector2(0.2, 0.2))
	# Floor planks (a ring), a lead deck in the middle.
	b.m.box(plank, Vector3(0, H + 0.01, 4.2), Vector3(10.8, 0.18, 2.4))
	b.m.box(plank, Vector3(0, H + 0.01, -4.2), Vector3(10.8, 0.18, 2.4))
	b.m.box(plank, Vector3(4.2, H + 0.01, 0), Vector3(2.4, 0.18, 6.0))
	b.m.box(plank, Vector3(-4.2, H + 0.01, 0), Vector3(2.4, 0.18, 6.0))
	b.m.box(b.mat("lead"), Vector3(0, H - 0.05, 0), Vector3(6.0, 0.3, 6.0))
	# Outer plank wall of the hoarding (3 m high), timber frame outside, slots and drop-holes.
	var hp := 5.3
	var ring := [[Vector2(-hp, hp), Vector2(hp, hp)], [Vector2(hp, hp), Vector2(hp, -hp)], [Vector2(hp, -hp), Vector2(-hp, -hp)], [Vector2(-hp, -hp), Vector2(-hp, hp)]]
	for fi in 4:
		var s: Array = ring[fi]
		b.wall(b.m, plank, s[0], s[1], H + 0.1, H + 3.1, 0.2, [], false)
		b.frame(b.d, wood, s[0], s[1], H + 0.1, H + 3.1, 0.12, 1.0, "square", 0.22)
		var n: Vector3 = faces[fi][0]
		var p: Vector3 = n * (hp + 0.11)
		for x: float in [-3.6, -1.8, 0.0, 1.8, 3.6]:
			_fbox(b.d, void_, p, n, x, H + 1.9, 0.0, Vector3(0.55, 0.3, 0.04))
			b.d.box(void_, n * (hp - 1.0) + Vector3.UP.cross(n) * x + Vector3(0, H + 0.115, 0), Vector3(0.4, 0.02, 0.4))
	# Inner posts, waist rail and the shingled pent roof ring sloping down to the outside.
	var ip := 3.0
	for fi in 4:
		var n: Vector3 = faces[fi][0]
		var t := Vector3.UP.cross(n)
		for x: float in [-3.0, -1.0, 1.0, 3.0]:
			var q: Vector3 = n * ip + t * x
			b.beam(b.d, wood, q + Vector3(0, H + 0.1, 0), q + Vector3(0, H + 4.3, 0), Vector2(0.22, 0.22))
			var o: Vector3 = n * hp + t * x
			b.beam(b.d, wood, q + Vector3(0, H + 4.2, 0), o + Vector3(0, H + 3.15, 0), Vector2(0.18, 0.2))
		b.beam(b.d, wood, n * ip + t * -3.0 + Vector3(0, H + 1.1, 0), n * ip + t * 3.0 + Vector3(0, H + 1.1, 0), Vector2(0.1, 0.1))
	var roof_hi := H + 4.3
	var ro := 5.9
	var ri := 3.0
	var shingle := b.mat("shingle")
	for fi in 4:
		var n: Vector3 = faces[fi][0]
		var t := Vector3.UP.cross(n)
		var o0: Vector3 = n * ro - t * ro + Vector3(0, H + 3.1, 0)
		var o1: Vector3 = n * ro + t * ro + Vector3(0, H + 3.1, 0)
		var i1: Vector3 = n * ri + t * ri + Vector3(0, roof_hi, 0)
		var i0: Vector3 = n * ri - t * ri + Vector3(0, roof_hi, 0)
		b.m.quad(shingle, o0, o1, i1, i0, Vector3(0, H - 3, 0))
		b.m.quad(shingle, o0 - Vector3(0, 0.2, 0), o1 - Vector3(0, 0.2, 0), i1 - Vector3(0, 0.2, 0), i0 - Vector3(0, 0.2, 0), Vector3(0, H + 12, 0))
		b.m.quad(shingle, o0, o1, o1 - Vector3(0, 0.2, 0), o0 - Vector3(0, 0.2, 0), Vector3(0, H + 3, 0))
	# --- Stair turret on the NE corner, ledge and conical slate cap, banner pole ---
	var tc := Vector3(3.2, 0, -3.2)
	# The turret rises a full stage clear of the hoarding roof (it used to stop inside it).
	b.m.box(stone, Vector3(tc.x, 12.4, tc.z), Vector3(3.2, 22.6, 3.2))
	b.d.box(dark, Vector3(tc.x, 23.75, tc.z), Vector3(3.9, 0.3, 3.9), Basis.IDENTITY, 0.9)
	for i in 4:
		var a := TAU * i / 4.0
		for j in 3:
			var off := (j - 1) * 0.95
			var dir := Vector3(cos(a), 0, sin(a))
			var side := Vector3(-dir.z, 0, dir.x)
			b.d.box(dark, Vector3(tc.x, 23.3, tc.z) + dir * 1.7 + side * off, Vector3(0.3, 0.5, 0.3), Basis(Vector3.UP, -a), 0.7)
	b.m.box(dark, Vector3(tc.x, 1.0, tc.z), Vector3(3.6, 2.0, 3.6), Basis.IDENTITY, 3.2 / 3.6)
	b.solid(Vector3(tc.x, 5.0, tc.z), Vector3(3.2, 10.0, 3.2))
	_quoins(b.d, ash, 0.0, 0.0, 0.0, 0.0)
	for sx: float in [-1.0, 1.0]:
		for sz: float in [-1.0, 1.0]:
			for i in 46:
				var long_x := (i + (1 if sx * sz > 0.0 else 0)) % 2 == 0
				var lx := 0.75 if long_x else 0.4
				var lz := 0.4 if long_x else 0.75
				b.d.box(ash, Vector3(tc.x + sx * (1.65 - lx * 0.5), 2.2 + i * 0.46, tc.z + sz * (1.65 - lz * 0.5)), Vector3(lx, 0.43, lz))
	for fz in 2:
		var tn: Vector3 = Vector3(1, 0, 0) if fz == 0 else Vector3(0, 0, -1)
		var tp: Vector3 = tc + tn * 1.6
		tp.y = 0.0
		for y: float in [4.6, 7.4, 10.2, 13.0, 15.8, 21.2]:
			_window(b, tp, tn, 0.0, y, 0.2, 1.0, void_, "flat")
	b.spire(b.m, b.mat("slate"), Vector3(tc.x, 23.9, tc.z), 2.15, 2.7, 8, PI / 8.0)
	b.d.tube(wood, Vector3(tc.x, 26.4, tc.z), Vector3(tc.x, 26.55, tc.z), 0.1, 0.1, 5)
	_banner(b, Vector3(tc.x, 26.5, tc.z), 29.8, Vector3(-0.7, 0, 0.7), b.mat("cloth_dark"), Vector2(2.0, 3.0))
	# --- Signal brazier on the deck: stone hearth, iron cage, flames, one real light ---
	b.d.box(dark, Vector3(0, H + 0.3, 0), Vector3(1.8, 0.45, 1.8), Basis.IDENTITY, 0.8)
	for i in 6:
		var a := TAU * i / 6.0
		var bot := Vector3(cos(a) * 0.62, H + 0.5, sin(a) * 0.62)
		var top := Vector3(cos(a) * 0.38, H + 1.8, sin(a) * 0.38)
		b.d.tube(iron, bot, top, 0.045, 0.035, 4)
	for y: float in [H + 0.75, H + 1.3, H + 1.75]:
		for i in 6:
			var a0 := TAU * i / 6.0
			var a1 := TAU * (i + 1) / 6.0
			var rr := 0.62 - (y - H - 0.5) * 0.19
			b.d.tube(iron, Vector3(cos(a0) * rr, y, sin(a0) * rr), Vector3(cos(a1) * rr, y, sin(a1) * rr), 0.035, 0.035, 4)
	b.d.box(b.mat("fire"), Vector3(0, H + 1.0, 0), Vector3(0.7, 0.8, 0.7), Basis(Vector3.UP, 0.5), 0.5)
	b.spire(b.d, b.mat("fire"), Vector3(0, H + 1.2, 0), 0.38, 0.95, 5)
	b.light(Vector3(0, H + 1.9, 0), 1.9, 11.0)
	b.keep_out(0, 0, 8.0, 8.0, 0.6)
	b.keep_out(-2.0, 5.5, 8.0, 2.0, 0.2)
	b.finish()


## R2: the barmkin, an 18 x 13 m stone yard wall, 3.5 m high, crenellated, gate in the south wall.
static func _barmkin(k) -> void:
	var b: BLD = k.begin("Hunters Ridge Barmkin", 82.5, 329.0, 0, 18, 13)
	var stone := b.mat("stone")
	var dark := b.mat("dark")
	var ash := b.mat("ashlar")
	var wood := b.mat("wood")
	var plank := b.mat("plank")
	var iron := b.mat("iron")
	var gx0 := -2.25
	var gx1 := 1.25
	var runs := [
		[Vector2(-8.5, 6.0), Vector2(gx0, 6.0)], [Vector2(gx1, 6.0), Vector2(8.5, 6.0)],
		[Vector2(8.5, 6.0), Vector2(8.5, -6.0)],
		[Vector2(8.5, -6.0), Vector2(6.0, -6.0)], [Vector2(-2.0, -6.0), Vector2(-8.5, -6.0)],
		[Vector2(-8.5, -6.0), Vector2(-8.5, 6.0)],
	]
	for i in runs.size():
		var r: Array = runs[i]
		var a: Vector2 = r[0]
		var c: Vector2 = r[1]
		b.wall(b.m, stone, a, c, -0.7, 3.5, 1.0, [], true)
		b.wall(b.m, dark, a, c, -0.7, 0.7, 1.12, [], false)         # footing, a little proud
		var dir := (c - a).normalized()
		var out := Vector2(-dir.y, dir.x)
		# Coping stripe and the breastwork (not over the bothy, west wall z 2.5 .. 7: left plain).
		b.wall(b.m, dark, a + dir * 0.0, c, 3.5, 3.62, 1.1, [], false)
		var plain := (i == 5)
		if not plain:
			_breastwork(b, stone, a, c, 3.62, 1.0)
		else:
			_breastwork(b, stone, Vector2(-8.5, -6.0), Vector2(-8.5, -2.0), 3.62, 1.0)
			b.wall(b.m, stone, Vector2(-8.5, -2.0), Vector2(-8.5, 5.0), 3.62, 3.9, 1.0, [], false)
		# Pilasters on the outside every ~4 m.
		var len := a.distance_to(c)
		var count := maxi(1, int(len / 4.2))
		for j in count:
			var u := len * (j + 0.5) / count
			var q := a + dir * u + out * 0.56
			b.d.box(ash, Vector3(q.x, 1.8, q.y), Vector3(0.8 if absf(dir.x) > 0.5 else 0.3, 3.7, 0.3 if absf(dir.x) > 0.5 else 0.8), Basis.IDENTITY, 0.9)
		# Rubble and moss at the foot.
		if i != 3 and i != 4:
			for j in 3:
				var q := a + dir * len * b.rng.randf_range(0.1, 0.9) + out * 0.95
				b.d.lump(b.mat("moss"), Vector3(q.x, b.ground(q.x, q.y) + 0.04, q.y), Vector3(0.5, 0.08, 0.3), 0.3, b.rng)
	# Gate: dressed jambs, big timber lintel, a pair of plank leaves hung open into the yard.
	for gx: float in [gx0, gx1]:
		var s := -1.0 if gx == gx0 else 1.0
		b.d.box(ash, Vector3(gx - s * 0.5, 1.9, 6.0), Vector3(1.1, 3.8, 1.3), Basis.IDENTITY, 0.95)
		b.solid(Vector3(gx - s * 0.5, 1.9, 6.0), Vector3(1.1, 3.8, 1.3))
	b.beam(b.m, wood, Vector3(gx0 - 0.6, 3.15, 6.0), Vector3(gx1 + 0.6, 3.15, 6.0), Vector2(0.55, 0.5))
	for sgn: float in [-1.0, 1.0]:
		var gx := gx0 if sgn < 0.0 else gx1
		b.beam(b.d, wood, Vector3(gx - sgn * 0.0, 2.2, 6.0), Vector3(gx + sgn * 0.0 - sgn * -0.0 + sgn * 0.0 + (0.9 if sgn < 0.0 else -0.9), 2.9, 6.0), Vector2(0.2, 0.2))
		# Leaf swung open to the inside, hinged at the jamb.
		var hx := gx + (0.1 if sgn < 0.0 else -0.1)
		for j in 7:
			var z := 5.55 - j * 0.24
			b.d.box(plank, Vector3(hx, 1.35, z), Vector3(0.1, 2.7 - absf(j - 3) * 0.04, 0.23))
		for y: float in [0.5, 2.2]:
			b.d.box(iron, Vector3(hx + (0.06 if sgn < 0.0 else -0.06), y, 4.85), Vector3(0.04, 0.12, 1.75))
		b.solid(Vector3(hx, 1.35, 4.85), Vector3(0.15, 2.7, 1.75))
	# Lantern on a bracket by the gate (real light, seen from the trail end).
	b.beam(b.d, wood, Vector3(gx1 + 0.55, 2.6, 6.65), Vector3(gx1 + 0.55, 2.6, 7.15), Vector2(0.1, 0.1))
	b.beam(b.d, iron, Vector3(gx1 + 0.55, 2.2, 6.65), Vector3(gx1 + 0.55, 2.55, 7.1), Vector2(0.06, 0.06))
	b.lantern(b.d, Vector3(gx1 + 0.55, 2.35, 7.2), true, 1.5, 7.5)
	b.keep_out(0, 0, 18.0, 13.0, 0.0)
	b.finish()


## R3: the guard bothy, a lean-to with a turf roof against the inside of the west barmkin wall.
static func _bothy(k) -> void:
	var b: BLD = k.begin("Hunters Ridge Bothy", 77.0, 328.5, 270, 6, 4)
	var stone := b.mat("stone")
	var plank := b.mat("plank")
	var wood := b.mat("wood")
	var moss := b.mat("moss")
	var y0 := 0.1
	# Side walls (rubble, 0.5 thick), front wall of planks on a footing, no back wall (the barmkin wall).
	b.wall(b.m, stone, Vector2(-2.85, -2.5), Vector2(-2.85, 2.0), -0.6, 3.1, 0.5, [], true)
	b.wall(b.m, stone, Vector2(2.85, 2.0), Vector2(2.85, -2.5), -0.6, 3.1, 0.5, [], true)
	b.wall(b.m, stone, Vector2(-2.6, 2.0), Vector2(2.6, 2.0), -0.6, 0.6, 0.5, [], false)
	b.wall(b.m, plank, Vector2(-2.6, 2.0), Vector2(2.6, 2.0), 0.6, 2.9, 0.3, [[2.6, 1.1, 0.6, 2.2, "flat", null], [0.7, 0.5, 1.3, 2.0, "flat", b.mat("glow_dim")]], true)
	b.frame(b.d, wood, Vector2(-2.6, 2.0), Vector2(2.6, 2.0), 0.6, 2.9, 0.17, 1.0, "plain", 0.2)
	b.door(b.d, Vector3(0, y0, 2.12), 1.0, 2.1, Basis.IDENTITY, false)
	b.d.box(wood, Vector3(0, 2.3, 2.15), Vector3(1.5, 0.22, 0.22))
	# Turf roof: one slope from 2.6 m (front, east) up to 3.4 m at the wall, thick turf over planks.
	var hi := 3.4
	var lo := 2.6
	var roof := [Vector3(-3.3, lo, 2.6), Vector3(3.3, lo, 2.6), Vector3(3.3, hi, -2.6), Vector3(-3.3, hi, -2.6)]
	b.m.quad(moss, roof[0], roof[1], roof[2], roof[3], Vector3(0, 0, 0))
	var drop := Vector3(0, -0.35, 0)
	b.m.quad(plank, roof[0] + drop, roof[1] + drop, roof[2] + drop, roof[3] + drop, Vector3(0, 8, 0))
	b.m.quad(wood, roof[0], roof[1], roof[1] + drop, roof[0] + drop, Vector3(0, 0, -2))
	b.m.quad(wood, roof[0], roof[3], roof[3] + drop, roof[0] + drop, Vector3(2, 0, 0))
	b.m.quad(wood, roof[1], roof[2], roof[2] + drop, roof[1] + drop, Vector3(-2, 0, 0))
	# Turf: cut sods laid in rows, lumpy, a few grass tufts, stones on cords to hold it down.
	for row in 6:
		for col in 7:
			var q := Vector3(-3.0 + col * 1.0 + (0.5 if row % 2 else 0.0) + b.rng.randf_range(-0.1, 0.1), 0, -2.3 + row * 0.92)
			if absf(q.x) > 3.1:
				continue
			var yy: float = lerpf(hi, lo, (q.z + 2.6) / 5.2) + 0.03
			b.m.lump(moss if (row + col) % 3 else b.mat("thatch"), Vector3(q.x, yy, q.z), Vector3(0.58, 0.13, 0.5), 0.25, b.rng)
	for x: float in [-2.2, 0.0, 2.2]:
		b.beam(b.d, wood, Vector3(x, hi + 0.12, -2.6), Vector3(x, lo + 0.1, 2.6), Vector2(0.04, 0.04))
		b.d.lump(stone, Vector3(x, lo - 0.25, 2.75), Vector3(0.22, 0.2, 0.2), 0.3, b.rng)
	for x: float in [-1.6, 0.0, 1.6]:
		b.beam(b.d, wood, Vector3(x, 2.6, 2.4), Vector3(x, 2.95, 2.4), Vector2(0.16, 0.16))
	b.lantern(b.d, Vector3(1.4, 2.2, 2.35), false)
	b.keep_out(0, 0, 6.0, 4.0, 0.2)
	b.finish()


# ======================================================================================
# Section 2: Ridge Camp
# ======================================================================================

## C1: the hunters' longhouse: cruck frame, wattle and daub on a stone footing, a hipped
## thatch roof with a smoke hole, antlers over the door, dry-stone terrace on the uphill side.
static func _longhouse(k) -> void:
	var b: BLD = k.begin("Ridge Camp Longhouse", 48.5, 285.6, 0, 13, 6.5)
	# The house stood at the lowest ground, so on this slope the uphill eaves ran into the
	# hillside. Lift the whole frame so the floor (y0) is just above the highest ground,
	# on a stone platform, with longer steps down to the door.
	b.at.origin.y += maxf(0.0, b.hi - 0.15)
	var stone := b.mat("stone")
	var dark := b.mat("dark")
	var daub := b.mat("plaster")
	var wood := b.mat("wood")
	var plank := b.mat("plank")
	var y0 := 0.3
	var hx := 6.25
	var hz := 3.0
	var eaves := 3.2
	b.plinth(b.m, dark, 0, 0, hx * 2.0 + 0.5, hz * 2.0 + 0.5, y0, 0.3)
	# Walls: stone footing, wattle-and-daub above, timber frame on the face.
	var sides := [[Vector2(-hx, hz), Vector2(hx, hz)], [Vector2(hx, hz), Vector2(hx, -hz)], [Vector2(hx, -hz), Vector2(-hx, -hz)], [Vector2(-hx, -hz), Vector2(-hx, hz)]]
	for i in 4:
		var s: Array = sides[i]
		var holes := []
		if i == 0:
			holes = [[hx, 1.7, y0, 2.5, "flat", b.mat("glow_dim")], [hx - 4.2, 0.6, 1.5, 2.1, "flat", b.mat("void")], [hx + 4.2, 0.6, 1.5, 2.1, "flat", b.mat("void")]]
		# Front: a real open doorway through the footing and the daub (it was a glowing pane
		# over a knee-high footing wall); the hearth light inside shows through it.
		b.wall(b.m, stone, s[0], s[1], -0.8, 0.9, 0.62, [] if i != 0 else [[hx, 1.7, -0.8, 2.5, "flat", null]], true)
		b.wall(b.m, daub, s[0], s[1], 0.9, eaves, 0.5, holes if i != 0 else [[hx, 1.7, 0.9, 2.5, "flat", null], [hx - 4.2, 0.6, 1.5, 2.1, "flat", b.mat("void")], [hx + 4.2, 0.6, 1.5, 2.1, "flat", b.mat("void")]], true)
		b.frame(b.d, wood, s[0], s[1], 0.9, eaves, 0.27, 1.0, "square", 0.24)
	# Heavy cruck feet: big leaning posts on stone pads along both long walls.
	for sz: float in [-1.0, 1.0]:
		for x: float in [-4.5, -1.5, 1.5, 4.5]:
			var zz := sz * (hz + 0.35)
			b.d.box(dark, Vector3(x, 0.25, zz), Vector3(0.7, 0.55, 0.6))
			b.beam(b.d, wood, Vector3(x, 0.5, zz), Vector3(x, eaves + 0.1, sz * (hz + 0.18)), Vector2(0.3, 0.34))
	# The door: heavy lintel and posts, antlers and skulls above it.
	for s: float in [-1.0, 1.0]:
		b.beam(b.d, wood, Vector3(s * 1.05, 0.3, hz + 0.3), Vector3(s * 1.05, 2.6, hz + 0.3), Vector2(0.3, 0.3))
	b.beam(b.d, wood, Vector3(-1.3, 2.65, hz + 0.3), Vector3(1.3, 2.65, hz + 0.3), Vector2(0.34, 0.34))
	var n := Vector3(0, 0, 1)
	_antlers(b, Vector3(0, 3.05, hz + 0.36), n, 1.15)
	for x: float in [-1.6, -0.9, 0.9, 1.6]:
		b.d.box(b.mat("lime"), Vector3(x, 2.95, hz + 0.34), Vector3(0.2, 0.17, 0.22), Basis(Vector3.UP, x * 0.1))
	for sgn: float in [-1.0, 1.0]:
		_antlers(b, Vector3(sgn * 2.5, 2.3, hz + 0.32), n, 0.75)
	# Hearth glow through the door: the long hearth burns inside.
	b.light(Vector3(0, 1.4, 1.2), 1.7, 8.5)
	b.d.box(b.mat("glow"), Vector3(0, 0.45, 0.2), Vector3(0.1, 0.1, 0.1))
	# Steps to the door (the floor stands 0.3 above the lowest ground).
	var srun := maxf(1.1, (y0 - b.ground(0, hz + 1.2)) * 1.6)
	var gz := b.ground(0, hz + 0.5 + srun)
	if y0 - gz > 0.12:
		b.steps(b.d, stone, Vector3(0, gz, hz + 0.5 + srun), Vector2(0, -1), y0 - gz + 0.02, srun, 2.2)
	# Thatched hipped roof, steep, with a smoke louvre on the ridge and a ridge roll.
	b.roof(b.m, b.mat("thatch"), Vector3(0, eaves, 0), 13.0, 6.5, 4.8, 0.65, 0.6, 0.4, 1.0)
	var ry := eaves + 4.8
	b.d.tube(b.mat("thatch"), Vector3(-3.2, ry + 0.05, 0), Vector3(3.2, ry + 0.05, 0), 0.26, 0.26, 6)
	b.m.box(wood, Vector3(0.0, ry + 0.4, 0), Vector3(1.2, 0.75, 1.1), Basis.IDENTITY, 0.8)
	for s: float in [-1.0, 1.0]:
		b.d.box(b.mat("glow_dim"), Vector3(s * 0.62, ry + 0.45, 0), Vector3(0.04, 0.38, 0.8))
		b.d.box(b.mat("glow_dim"), Vector3(0, ry + 0.45, s * 0.57), Vector3(0.8, 0.38, 0.04))
	b.m.box(b.mat("thatch"), Vector3(0.0, ry + 0.85, 0), Vector3(1.5, 0.2, 1.4), Basis.IDENTITY, 0.6)
	# Dry-stone terrace plinth along the north and west sides (the slope rises behind the house).
	for i in 15:
		var x := -7.0 + i
		var h := b.ground(x, -3.95) + 0.25
		if h > 0.4:
			b.m.box(b.mat("rock") if i % 2 == 0 else stone, Vector3(x + 0.5, (h - 0.8) * 0.5, -3.95), Vector3(1.05 + b.rng.randf_range(0.0, 0.06), h + 0.8, 0.85), Basis(Vector3.UP, b.rng.randf_range(-0.04, 0.04)), 0.93)
			b.solid(Vector3(x + 0.5, (h - 0.8) * 0.5, -3.95), Vector3(1.0, h + 0.8, 0.8))
	for i in 8:
		var zz := -4.0 + i
		var h := b.ground(-7.0, zz + 0.5) + 0.25
		if h > 0.4:
			b.m.box(b.mat("rock") if i % 2 == 0 else stone, Vector3(-7.0, (h - 0.8) * 0.5, zz + 0.5), Vector3(0.85, h + 0.8, 1.05), Basis(Vector3.UP, b.rng.randf_range(-0.04, 0.04)), 0.93)
			b.solid(Vector3(-7.0, (h - 0.8) * 0.5, zz + 0.5), Vector3(0.8, h + 0.8, 1.0))
	for i in 6:
		_rubble(b, Vector3(b.rng.randf_range(-6.5, 6.5), 0, -4.8), 0.4, 1, 0.35)
	b.keep_out(0, 0, 13.0, 6.5, 0.3)
	b.finish()


## C2: lean-to stable, rough poles, three stalls with hay racks, a single-pitch shingle roof sloping north.
static func _stable(k) -> void:
	var b: BLD = k.begin("Ridge Camp Stable", 63.0, 287.0, 0, 8, 4.5)
	var wood := b.mat("wood")
	var plank := b.mat("plank")
	var bark := b.mat("wood")
	var y0 := 0.15
	var front_h := 3.0
	var back_h := 2.2
	var hz := 2.25
	var hx := 4.0
	# Back wall (north, planks), end walls with a sloping top.
	b.wall(b.m, plank, Vector2(hx, -hz), Vector2(-hx, -hz), -0.5, back_h, 0.2, [], true)
	for s: float in [-1.0, 1.0]:
		var xx := s * (hx - 0.1)
		b.m.hexa(plank, [Vector3(xx - 0.08, -0.5, hz), Vector3(xx - 0.08, -0.5, -hz), Vector3(xx + 0.08, -0.5, -hz), Vector3(xx + 0.08, -0.5, hz),
			Vector3(xx - 0.08, front_h - 0.1, hz), Vector3(xx - 0.08, back_h - 0.05, -hz), Vector3(xx + 0.08, back_h - 0.05, -hz), Vector3(xx + 0.08, front_h - 0.1, hz)])
		b.solid(Vector3(xx, 1.2, 0), Vector3(0.25, 2.8, hz * 2.0))
	# Rough pole posts (front and dividers), with rails.
	var xs := [-hx, -hx / 3.0, hx / 3.0, hx]
	for x: float in xs:
		b.d.tube(bark, Vector3(x, -0.5, hz), Vector3(x, front_h + 0.1, hz), 0.13, 0.11, 5)
		b.solid(Vector3(x, 1.4, hz), Vector3(0.28, 2.8, 0.28))
		b.beam(b.d, bark, Vector3(x, 1.2, hz - 0.1), Vector3(x + (0.0 if x == hx else 0.0), 1.2, -hz + 0.1), Vector2(0.1, 0.1))
	for i in 3:
		var x0: float = xs[i]
		var x1: float = xs[i + 1]
		b.beam(b.d, bark, Vector3(x0, 1.0, hz), Vector3(x1, 1.0, hz), Vector2(0.1, 0.12))
		b.beam(b.d, bark, Vector3(x0, 1.6, hz), Vector3(x1, 1.6, hz), Vector2(0.1, 0.12))
		# Hay rack on the back wall and a hay heap in each stall.
		var cx := (x0 + x1) * 0.5
		b.d.box(wood, Vector3(cx, 1.5, -hz + 0.2), Vector3(1.6, 0.8, 0.12))
		for j in 5:
			b.d.box(wood, Vector3(cx - 0.7 + j * 0.35, 1.5, -hz + 0.3), Vector3(0.05, 0.8, 0.05))
		b.d.box(b.mat("thatch"), Vector3(cx + 0.2, 0.3, -hz + 0.9), Vector3(1.1, 0.4, 0.7), Basis(Vector3.UP, 0.15), 0.8)
		b.d.box(wood, Vector3(cx, 0.45, -hz + 0.5), Vector3(1.4, 0.3, 0.3))
	# Roof: single pitch falling north, shingles over poles, with an overhang.
	var rf := [Vector3(-hx - 0.4, front_h - 0.1, hz + 0.6), Vector3(hx + 0.4, front_h - 0.1, hz + 0.6), Vector3(hx + 0.4, back_h - 0.15, -hz - 0.45), Vector3(-hx - 0.4, back_h - 0.15, -hz - 0.45)]
	var th := Vector3(0, 0.17, 0)
	b.m.quad(b.mat("shingle"), rf[0] + th, rf[1] + th, rf[2] + th, rf[3] + th, Vector3(0, -3, 0))
	b.m.quad(plank, rf[0], rf[1], rf[2], rf[3], Vector3(0, 8, 0))
	b.m.quad(wood, rf[0], rf[1], rf[1] + th, rf[0] + th, Vector3(0, 1, -6))
	b.m.quad(wood, rf[3], rf[2], rf[2] + th, rf[3] + th, Vector3(0, 1, 6))
	b.m.quad(wood, rf[0], rf[3], rf[3] + th, rf[0] + th, Vector3(5, 1, 0))
	b.m.quad(wood, rf[1], rf[2], rf[2] + th, rf[1] + th, Vector3(-5, 1, 0))
	for i in 5:
		var x := -hx + 0.3 + i * 2.0
		b.beam(b.d, bark, Vector3(x, front_h - 0.08, hz + 0.4), Vector3(x, back_h - 0.12, -hz - 0.3), Vector2(0.12, 0.12))
	# Shingle courses: overlapping rows proud of the roof, a few slipped, and a ridge board.
	var up_dir: Vector3 = (rf[0] - rf[3]).normalized()
	var across: Vector3 = (rf[1] - rf[0]).normalized()
	var nrm: Vector3 = across.cross(up_dir).normalized()
	if nrm.y < 0.0:
		nrm = -nrm
	var slope_len: float = rf[0].distance_to(rf[3])
	var roof_basis := Basis(across, nrm, -up_dir)
	for r in int(slope_len / 0.55):
		var t := (r + 0.5) * 0.55 / slope_len
		var c: Vector3 = rf[3].lerp(rf[0], t) + th + nrm * 0.04
		c.x = 0.0
		b.d.box(b.mat("shingle"), c, Vector3(hx * 2.0 + 0.8, 0.06, 0.6), roof_basis)
	for i in 3:
		var c2: Vector3 = rf[3].lerp(rf[0], b.rng.randf_range(0.2, 0.8)) + th + nrm * 0.09
		c2.x = b.rng.randf_range(-hx + 0.5, hx - 0.5)
		b.d.box(b.mat("plank"), c2, Vector3(0.28, 0.04, 0.6), roof_basis * Basis(Vector3.UP, b.rng.randf_range(-0.5, 0.5)))
	b.d.box(wood, (rf[0] + rf[1]) * 0.5 + th + Vector3(0, 0.05, 0), Vector3(hx * 2.0 + 0.9, 0.12, 0.25))
	b.keep_out(0, 0, 8.0, 4.5, 0.2)
	# A stable lantern on a hook under the front beam: the only fill in here, so the stalls and
	# the underside of the roof are not a black slab.
	b.d.tube(b.mat("iron"), Vector3(0, front_h - 0.2, hz - 0.4), Vector3(0, front_h - 0.55, hz - 0.4), 0.02, 0.02, 4)
	b.lantern(b.d, Vector3(0, front_h - 0.75, hz - 0.4), true, 1.1, 7.0)
	b.finish()


## C3: the watch platform on four splayed posts, deck at +5.5 m, waist rail, a small plank pent roof, a ladder on the north side.
static func _watch_platform(k) -> void:
	var b: BLD = k.begin("Ridge Camp Watch Platform", 34.5, 271.0, 0, 3.6, 3.6)
	var wood := b.mat("wood")
	var plank := b.mat("plank")
	var deck := 5.5
	var legs := []
	for sx: float in [-1.0, 1.0]:
		for sz: float in [-1.0, 1.0]:
			var bx := sx * 2.1
			var bz := sz * 2.1
			var g := b.ground(bx, bz)
			var top := Vector3(sx * 1.6, deck, sz * 1.6)
			var foot := Vector3(bx, g - 0.5, bz)
			b.beam(b.d, wood, foot, top, Vector2(0.28, 0.28))
			b.solid(Vector3(sx * 1.85, deck * 0.5, sz * 1.85), Vector3(0.45, deck, 0.45))
			b.d.box(b.mat("dark"), Vector3(bx, g + 0.05, bz), Vector3(0.6, 0.2, 0.6))
			legs.append([foot, top, sx, sz])
			# Posts continue to the roof.
			b.beam(b.d, wood, Vector3(sx * 1.6, deck, sz * 1.6), Vector3(sx * 1.6, deck + 2.6 + (0.0 if sz < 0.0 else 0.5), sz * 1.6), Vector2(0.2, 0.2))
	# Cross bracing between the legs at two heights, on all four faces.
	for pair: Array in [[0, 1], [1, 3], [3, 2], [2, 0]]:
		var l0: Array = legs[pair[0]]
		var l1: Array = legs[pair[1]]
		for t: float in [0.35, 0.7]:
			pass
		var a0: Vector3 = l0[0].lerp(l0[1], 0.2)
		var a1: Vector3 = l0[0].lerp(l0[1], 0.75)
		var c0: Vector3 = l1[0].lerp(l1[1], 0.2)
		var c1: Vector3 = l1[0].lerp(l1[1], 0.75)
		b.beam(b.d, wood, a0, c1, Vector2(0.12, 0.12))
		b.beam(b.d, wood, c0, a1, Vector2(0.12, 0.12))
		b.beam(b.d, wood, a1, c1, Vector2(0.14, 0.14))
	# Deck planks on joists, with a rail on three sides and an opening on the north side for the ladder.
	b.m.box(plank, Vector3(0, deck - 0.1, 0), Vector3(3.9, 0.2, 3.9))
	b.d.box(wood, Vector3(0, deck - 0.3, 0), Vector3(3.6, 0.16, 0.2))
	for sgn: float in [-1.0, 1.0]:
		b.beam(b.d, wood, Vector3(sgn * 1.7, deck - 0.3, -1.7), Vector3(sgn * 1.7, deck - 0.3, 1.7), Vector2(0.18, 0.2))
		for h: float in [0.55, 1.05]:
			b.beam(b.d, wood, Vector3(sgn * 1.7, deck + h, -1.7), Vector3(sgn * 1.7, deck + h, 1.7), Vector2(0.09, 0.09))
	for h: float in [0.55, 1.05]:
		b.beam(b.d, wood, Vector3(-1.7, deck + h, 1.7), Vector3(1.7, deck + h, 1.7), Vector2(0.09, 0.09))
		b.beam(b.d, wood, Vector3(-1.7, deck + h, -1.7), Vector3(-0.55, deck + h, -1.7), Vector2(0.09, 0.09))
		b.beam(b.d, wood, Vector3(0.55, deck + h, -1.7), Vector3(1.7, deck + h, -1.7), Vector2(0.09, 0.09))
	# Pent roof of planks sloping south to north (higher on the south).
	var rf := [Vector3(-2.3, deck + 3.2, 2.3), Vector3(2.3, deck + 3.2, 2.3), Vector3(2.3, deck + 2.6, -2.3), Vector3(-2.3, deck + 2.6, -2.3)]
	var th := Vector3(0, 0.14, 0)
	b.m.quad(plank, rf[0] + th, rf[1] + th, rf[2] + th, rf[3] + th, Vector3(0, deck, 0))
	b.m.quad(plank, rf[0], rf[1], rf[2], rf[3], Vector3(0, deck + 9, 0))
	b.m.quad(wood, rf[0], rf[1], rf[1] + th, rf[0] + th, Vector3(0, deck + 3, -8))
	b.m.quad(wood, rf[0], rf[3], rf[3] + th, rf[0] + th, Vector3(8, deck + 3, 0))
	b.m.quad(wood, rf[1], rf[2], rf[2] + th, rf[1] + th, Vector3(-8, deck + 3, 0))
	b.m.quad(wood, rf[3], rf[2], rf[2] + th, rf[3] + th, Vector3(0, deck + 3, 8))
	for sgn: float in [-1.0, 1.0]:
		b.beam(b.d, wood, Vector3(sgn * 1.6, deck + 3.0, 1.6), Vector3(sgn * 1.6, deck + 3.1, -1.6), Vector2(0.14, 0.14))
	# Ladder on the north side (inside the camp), from the ground to the deck opening.
	var gl := b.ground(0, -3.3)
	for sgn: float in [-1.0, 1.0]:
		b.beam(b.d, wood, Vector3(sgn * 0.35, gl - 0.2, -3.2), Vector3(sgn * 0.35, deck + 0.9, -1.75), Vector2(0.09, 0.1))
	for i in 17:
		var t := (i + 0.5) / 17.0
		var y := lerpf(gl, deck + 0.4, t)
		var z := lerpf(-3.2, -1.8, t)
		b.beam(b.d, wood, Vector3(-0.35, y, z), Vector3(0.35, y, z), Vector2(0.06, 0.07))
	b.lantern(b.d, Vector3(-1.4, deck + 2.0, 1.45), false)
	b.keep_out(0, -0.8, 3.6, 5.0, 0.2)
	b.finish()


## C4: the log palisade (3 m, sharpened tops) with its two gates. Posts follow the ground.
static func _palisade_camp(k) -> void:
	var b: BLD = k.begin("Ridge Camp Palisade", 55.0, 279.0, 0, 50, 26)
	var runs := [
		[Vector2(32.5, 287.0), Vector2(42.0, 288.9)],
		[Vector2(55.0, 288.9), Vector2(59.0, 289.25)],
		[Vector2(67.0, 289.25), Vector2(69.5, 287.0)],
		[Vector2(73.5, 282.0), Vector2(78.5, 279.0), Vector2(79.5, 277.6)],
		[Vector2(79.3, 274.4), Vector2(77.0, 271.5), Vector2(76.5, 270.5)],
		[Vector2(51.8, 267.4), Vector2(56.5, 267.8)],
		[Vector2(62.0, 268.4), Vector2(68.0, 269.0)],
	]
	for r: Array in runs:
		_palisade_run(b, r)
	# East gate over trail 14 (between the NE run and the E run), south gate over path 5.
	_gate_posts(b, Vector2(69.5, 287.0), Vector2(73.5, 282.0), Vector2(-1, 0), true)
	_gate_posts(b, Vector2(56.5, 267.8), Vector2(62.0, 268.4), Vector2(0, 1), false)
	b.finish()


static func _palisade_run(b: BLD, pts: Array) -> void:
	var wood := b.mat("wood")
	var plank := b.mat("plank")
	for i in pts.size() - 1:
		var a := b.from_map(pts[i].x, pts[i].y)
		var c := b.from_map(pts[i + 1].x, pts[i + 1].y)
		var len := a.distance_to(c)
		var dir := (c - a) / len
		var yaw := atan2(-dir.z, dir.x)
		var n := maxi(2, int(len / 0.42))
		for j in n + 1:
			var u := len * j / n
			var p := a + dir * u
			var side := Vector3(-dir.z, 0, dir.x) * b.rng.randf_range(-0.05, 0.05)
			var g := b.ground(p.x, p.z)
			_log(b.m, wood if j % 3 else plank, p.x + side.x, p.z + side.z, g - 0.5, g + b.rng.randf_range(2.75, 3.2), 0.17, 5, 0.5)
		# Two rails tied across on the camp side (north / west), following the ground.
		var inward := Vector3(-dir.z, 0, dir.x)
		if inward.z < 0.0 or (absf(inward.z) < 0.2 and inward.x < 0.0):
			inward = -inward
		var seg := maxi(1, int(len / 1.8))
		for j in seg:
			var p0 := a + dir * len * j / seg
			var p1 := a + dir * len * (j + 1) / seg
			for h: float in [0.9, 2.2]:
				b.beam(b.d, wood, Vector3(p0.x, b.ground(p0.x, p0.z) + h, p0.z) + inward * 0.22, Vector3(p1.x, b.ground(p1.x, p1.z) + h, p1.z) + inward * 0.22, Vector2(0.12, 0.14))
			# Collision, one box per stretch (generous in height).
			var g0 := b.ground(p0.x, p0.z)
			var g1 := b.ground(p1.x, p1.z)
			var mid := (p0 + p1) * 0.5
			b.solid(Vector3(mid.x, minf(g0, g1) + (maxf(g0, g1) - minf(g0, g1)) * 0.5 + 1.2, mid.z), Vector3(p0.distance_to(p1) + 0.2, 3.2 + absf(g1 - g0), 0.4), yaw)
		var cx := (a.x + c.x) * 0.5
		var cz := (a.z + c.z) * 0.5
		var parts := maxi(1, int(len / 3.0))
		for j in parts:
			var q := a.lerp(c, (j + 0.5) / parts)
			b.keep_out(q.x, q.z, absf(dir.x) * len / parts + 0.3, absf(dir.z) * len / parts + 0.3, 0.45)


## Gate posts: two tall posts, a lintel, plank leaves standing open toward `inward` (local map direction), optional lantern.
static func _gate_posts(b: BLD, ma: Vector2, mb_: Vector2, inward_map: Vector2, lantern: bool) -> void:
	var wood := b.mat("wood")
	var plank := b.mat("plank")
	var iron := b.mat("iron")
	var a := b.from_map(ma.x, ma.y)
	var c := b.from_map(mb_.x, mb_.y)
	# map direction (x east, y north) to local (x east, z south): z = -y
	var inw := Vector3(inward_map.x, 0, -inward_map.y).normalized()
	var dir := (c - a).normalized()
	var yaw := atan2(-dir.z, dir.x)
	var heights := {}
	for pr: Array in [[a, 1.0], [c, -1.0]]:
		var p: Vector3 = pr[0]
		var g := b.ground(p.x, p.z)
		heights[pr[1]] = g
		b.beam(b.m, wood, Vector3(p.x, g - 0.6, p.z), Vector3(p.x, g + 4.6, p.z), Vector2(0.5, 0.5))
		b.m.tube(wood, Vector3(p.x, g + 4.6, p.z), Vector3(p.x, g + 5.15, p.z), 0.24, 0.01, 6)
		b.solid(Vector3(p.x, g + 2.0, p.z), Vector3(0.6, 4.6, 0.6))
		b.d.box(b.mat("dark"), Vector3(p.x, g + 0.1, p.z), Vector3(0.9, 0.3, 0.9))
	var ga: float = heights[1.0]
	var gc: float = heights[-1.0]
	var top_a := Vector3(a.x, ga + 4.15, a.z)
	var top_c := Vector3(c.x, gc + 4.15, c.z)
	b.beam(b.m, wood, top_a, top_c, Vector2(0.42, 0.4))
	b.beam(b.d, wood, top_a + dir * 0.0 - Vector3(0, 0.6, 0) + dir * 0.0, top_a + dir * 1.2 + Vector3(0, -0.2 - 0.0, 0), Vector2(0.14, 0.14))
	b.beam(b.d, wood, top_c - Vector3(0, 0.6, 0), top_c - dir * 1.2 + Vector3(0, -0.2, 0), Vector2(0.14, 0.14))
	b.beam(b.d, wood, Vector3(a.x, ga + 3.5, a.z), top_a + dir * 1.0, Vector2(0.14, 0.14))
	b.beam(b.d, wood, Vector3(c.x, gc + 3.5, c.z), top_c - dir * 1.0, Vector2(0.14, 0.14))
	# Open leaves: planks standing 70 degrees from the line, hinged at the posts.
	for pr: Array in [[a, 1.0, ga], [c, -1.0, gc]]:
		var p: Vector3 = pr[0]
		var s: float = pr[1]
		var ldir := (dir * s * 0.34 + inw * 0.94).normalized()
		var ly := atan2(-ldir.z, ldir.x)
		var centre := p + ldir * 1.35 + dir * s * 0.3
		b.m.box(plank, Vector3(centre.x, pr[2] + 1.45, centre.z), Vector3(2.7, 2.7, 0.12), Basis(Vector3.UP, ly))
		for y: float in [0.5, 2.1]:
			b.d.box(iron, Vector3(centre.x, pr[2] + y, centre.z), Vector3(2.5, 0.1, 0.16), Basis(Vector3.UP, ly))
		b.solid(Vector3(centre.x, pr[2] + 1.45, centre.z), Vector3(2.7, 2.7, 0.2), ly)
	if lantern:
		var q := Vector3(c.x, gc + 3.4, c.z) + dir * -0.4 + inw * 0.0
		b.beam(b.d, iron, Vector3(c.x, gc + 3.2, c.z), q + dir * -0.1 + inw * 0.55 + Vector3(0, 0.2, 0), Vector2(0.06, 0.06))
		b.lantern(b.d, q + inw * 0.6 - Vector3(0, 0.15, 0) + (-dir * 0.0), true, 1.5, 8.0)
		b.d.box(b.mat("cloth_dark"), q + Vector3(0, 0.8, 0), Vector3(0.05, 0.05, 0.05))
	else:
		b.d.box(b.mat("cloth_dark"), Vector3(a.x, ga + 4.9, a.z), Vector3(0.05, 0.05, 0.05))


# ======================================================================================
# Section 7: Marshwatch Outpost
# ======================================================================================

## M1: stilt watch hut. Floor on 12 braced posts at +3.2 m, wattle walls, steep reed thatch,
## an open look-out gallery on the north and west sides, a steep stair to the east door.
static func _stilt_hut(k) -> void:
	var b: BLD = k.begin("Marshwatch Watch Hut", 29.0, 106.5, 270, 6.5, 5.2)
	var wood := b.mat("wood")
	var plank := b.mat("plank")
	var daub := b.mat("plaster")
	var dark := b.mat("dark")
	var fl := 3.2
	var hx := 3.25
	var hz := 2.6
	for x: float in [-3.0, -1.0, 1.0, 3.0]:
		for z: float in [-2.4, 0.0, 2.4]:
			var g := b.ground(x, z)
			b.d.box(dark, Vector3(x, g + 0.08, z), Vector3(0.7, 0.3, 0.7))
			b.beam(b.m, wood, Vector3(x, g - 0.5, z), Vector3(x, fl, z), Vector2(0.3, 0.3))
			b.solid(Vector3(x, fl * 0.5, z), Vector3(0.35, fl, 0.35))
	for x: float in [-3.0, 3.0]:
		for z: float in [-2.4, 2.4]:
			pass
	# Diagonal braces on the four outer faces.
	for i in 3:
		var x0: float = [-3.0, -1.0, 1.0][i]
		b.beam(b.d, wood, Vector3(x0, 0.9, 2.4), Vector3(x0 + 2.0, 2.9, 2.4), Vector2(0.14, 0.14))
		b.beam(b.d, wood, Vector3(x0 + 2.0, 0.9, -2.4), Vector3(x0, 2.9, -2.4), Vector2(0.14, 0.14))
	for i in 2:
		var z0: float = [-2.4, 0.0][i]
		b.beam(b.d, wood, Vector3(3.0, 0.9, z0), Vector3(3.0, 2.9, z0 + 2.4), Vector2(0.14, 0.14))
		b.beam(b.d, wood, Vector3(-3.0, 0.9, z0 + 2.4), Vector3(-3.0, 2.9, z0), Vector2(0.14, 0.14))
	for y: float in [1.2, 2.6]:
		b.beam(b.d, wood, Vector3(-3.0, y, 2.4), Vector3(3.0, y, 2.4), Vector2(0.12, 0.14))
		b.beam(b.d, wood, Vector3(-3.0, y, -2.4), Vector3(3.0, y, -2.4), Vector2(0.12, 0.14))
	# Floor and gallery (north = +x, west = -z).
	b.m.box(plank, Vector3(0, fl - 0.12, 0), Vector3(6.9, 0.24, 5.6))
	b.m.box(plank, Vector3(4.0, fl - 0.12, -0.65), Vector3(1.4, 0.24, 6.9))
	b.m.box(plank, Vector3(0, fl - 0.12, -3.5), Vector3(6.9, 0.24, 1.4))
	b.solid(Vector3(0.7, fl - 0.12, -0.7), Vector3(8.3, 0.24, 7.0))
	for x: float in [-3.2, 0.0, 3.2, 4.65]:
		b.beam(b.d, wood, Vector3(x, fl - 0.35, -4.2), Vector3(x, fl - 0.35, 2.6 if x < 3.3 else -4.2), Vector2(0.18, 0.22))
	for z: float in [-4.2, -2.0, 0.2, 2.4]:
		b.beam(b.d, wood, Vector3(3.2, fl - 0.35, z), Vector3(4.7, fl - 0.35, z), Vector2(0.18, 0.2))
	# Gallery rail.
	for h: float in [0.55, 1.05]:
		b.beam(b.d, wood, Vector3(4.7, fl + h, 2.6), Vector3(4.7, fl + h, -4.2), Vector2(0.09, 0.09))
		b.beam(b.d, wood, Vector3(4.7, fl + h, -4.2), Vector3(-3.4, fl + h, -4.2), Vector2(0.09, 0.09))
	for p: Vector2 in [Vector2(4.7, 2.6), Vector2(4.7, 0.6), Vector2(4.7, -1.4), Vector2(4.7, -3.2), Vector2(4.7, -4.2), Vector2(2.2, -4.2), Vector2(0.0, -4.2), Vector2(-2.0, -4.2), Vector2(-3.4, -4.2)]:
		b.beam(b.d, wood, Vector3(p.x, fl, p.y), Vector3(p.x, fl + 1.1, p.y), Vector2(0.13, 0.13))
	# Walls: wattle daubed with mud, timber frame outside; door in the east (front) face.
	var s := [[Vector2(-hx, hz), Vector2(hx, hz)], [Vector2(hx, hz), Vector2(hx, -hz)], [Vector2(hx, -hz), Vector2(-hx, -hz)], [Vector2(-hx, -hz), Vector2(-hx, hz)]]
	for i in 4:
		var holes := []
		if i == 0:
			holes = [[hx, 1.2, fl, fl + 2.2, "arch", null], [hx - 2.3, 0.5, fl + 1.2, fl + 2.0, "flat", b.mat("glow_dim")]]
		elif i == 1:
			holes = [[2.6, 0.9, fl + 1.1, fl + 2.1, "flat", b.mat("void")]]
		elif i == 2:
			holes = [[3.0, 0.9, fl + 1.1, fl + 2.1, "flat", b.mat("void")]]
		b.wall(b.m, daub, s[i][0], s[i][1], fl, fl + 3.2, 0.32, holes, true)
		b.frame(b.d, wood, s[i][0], s[i][1], fl, fl + 3.2, 0.18, 1.0, "square", 0.2)
	b.gable(b.m, b.mat("dark"), Vector2(hx, hz), Vector2(hx, -hz), fl + 3.2, 2.6, 0.32)
	b.gable(b.m, b.mat("dark"), Vector2(-hx, -hz), Vector2(-hx, hz), fl + 3.2, 2.6, 0.32)
	b.roof(b.m, b.mat("thatch"), Vector3(0, fl + 3.2, 0), 6.5, 5.2, 2.6, 0.65, 0.6, 0.35)
	b.d.tube(b.mat("thatch"), Vector3(-3.6, fl + 5.85, 0), Vector3(3.6, fl + 5.85, 0), 0.24, 0.24, 6)
	# Steep stair to the door and a small landing.
	# Landing in front of the (now open) east door, where the stair arrives (it sat on the
	# north side, so the stair ran up to the underside of the floor).
	b.m.box(plank, Vector3(0, fl - 0.12, 3.3), Vector3(1.6, 0.24, 1.4))
	b.solid(Vector3(0, fl - 0.12, 3.3), Vector3(1.6, 0.24, 1.4))
	for x: float in [-0.7, 0.7]:
		b.beam(b.m, wood, Vector3(x, b.ground(x, 3.9) - 0.4, 3.9), Vector3(x, fl - 0.2, 3.9), Vector2(0.2, 0.2))
	var gz := b.ground(0, 6.6)
	_stair(b, wood, Vector3(0, gz, 6.8), Vector3(0, fl, 3.95), 1.0, -1.0)
	# Horn on the gallery rail, lantern on the NE gallery post (real light).
	b.d.tube(b.mat("lime"), Vector3(4.7, fl + 0.9, -1.0), Vector3(4.72, fl + 0.5, -0.6), 0.09, 0.03, 5)
	b.d.tube(wood, Vector3(4.7, fl + 1.1, 2.6), Vector3(4.7, fl + 1.5, 2.6), 0.06, 0.06, 4)
	b.lantern(b.d, Vector3(4.8, fl + 1.35, 2.6), true, 1.5, 7.5)
	b.keep_out(0, 0, 7.0, 5.8, 0.3)
	b.finish()


## M2: storehouse, a low log-and-plank shed on a stone sill with a shingled gable roof.
static func _storehouse(k) -> void:
	var b: BLD = k.begin("Marshwatch Storehouse", 27.0, 97.5, 240, 7, 5)
	var stone := b.mat("stone")
	var plank := b.mat("plank")
	var wood := b.mat("wood")
	var hx := 3.4
	var hz := 2.4
	b.wall(b.m, stone, Vector2(-hx, hz), Vector2(hx, hz), -0.6, 0.5, 0.5, [], true)
	b.wall(b.m, stone, Vector2(hx, hz), Vector2(hx, -hz), -0.6, 0.5, 0.5, [], true)
	b.wall(b.m, stone, Vector2(hx, -hz), Vector2(-hx, -hz), -0.6, 0.5, 0.5, [], true)
	b.wall(b.m, stone, Vector2(-hx, -hz), Vector2(-hx, hz), -0.6, 0.5, 0.5, [], true)
	var s := [[Vector2(-hx, hz), Vector2(hx, hz)], [Vector2(hx, hz), Vector2(hx, -hz)], [Vector2(hx, -hz), Vector2(-hx, -hz)], [Vector2(-hx, -hz), Vector2(-hx, hz)]]
	for i in 4:
		var holes := []
		if i == 0:
			holes = [[hx, 1.3, 0.5, 2.5, "flat", b.mat("void")]]
		b.wall(b.m, plank, s[i][0], s[i][1], 0.5, 3.1, 0.3, holes, true)
		b.frame(b.d, wood, s[i][0], s[i][1], 0.5, 3.1, 0.17, 1.0, "plain", 0.26)
		# log ends at the corners
	for sx: float in [-1.0, 1.0]:
		for sz: float in [-1.0, 1.0]:
			b.d.tube(wood, Vector3(sx * hx, 0.4, sz * hz), Vector3(sx * hx, 3.15, sz * hz), 0.2, 0.19, 6)
	b.d.box(wood, Vector3(0, 2.7, hz + 0.1), Vector3(1.8, 0.3, 0.3))
	b.door(b.d, Vector3(-0.9, 0.5, hz + 0.0), 0.6, 1.9, Basis(Vector3.UP, -1.3), false)
	b.gable(b.m, plank, Vector2(hx, hz), Vector2(hx, -hz), 3.1, 2.9, 0.3)
	b.gable(b.m, plank, Vector2(-hx, -hz), Vector2(-hx, hz), 3.1, 2.9, 0.3)
	b.roof(b.m, b.mat("shingle"), Vector3(0, 3.1, 0), 7.0, 5.0, 2.9, 0.5, 0.45, 0.2)
	b.d.box(wood, Vector3(0, 6.05, 0), Vector3(7.9, 0.14, 0.3))
	# Thin dark treads (two fat mossy blocks read as a hay bale in front of the door).
	b.steps(b.d, b.mat("dark"), Vector3(0, b.ground(0, hz + 1.2), hz + 1.5), Vector2(0, -1), 0.5 - b.ground(0, hz + 1.2), 1.0, 1.5)
	# Barrels by the door.
	for p: Vector3 in [Vector3(1.9, 0, hz + 0.8), Vector3(2.7, 0, hz + 0.6), Vector3(2.3, 0.8, hz + 0.7)]:
		var by := b.ground(p.x, p.z) + p.y
		b.d.tube(plank, Vector3(p.x, by, p.z), Vector3(p.x, by + 0.85, p.z), 0.38, 0.38, 8)
		for y: float in [0.2, 0.65]:
			b.d.tube(b.mat("iron"), Vector3(p.x, by + y, p.z), Vector3(p.x, by + y + 0.05, p.z), 0.4, 0.4, 8)
	b.solid(Vector3(2.3, 0.9, hz + 0.7), Vector3(1.8, 1.8, 1.0))
	b.keep_out(0, 0, 7.0, 5.0, 0.3)
	b.finish()


## M3: the mire landing: a plank boardwalk on posts from path 2 out over the water, a mooring post with a lantern and a punt.
static func _landing(k) -> void:
	var b: BLD = k.begin("Marshwatch Landing", 43.5, 153.0, 90, 1.6, 11)
	var wood := b.mat("wood")
	var plank := b.mat("plank")
	var e := b.ground(0, -5.4)
	var deck := maxf(e, 0.7) + 0.35
	var wl := 1.25 - b.at.origin.y
	for i in 38:
		var z := -5.5 + i * 0.29
		b.d.box(plank, Vector3(b.rng.randf_range(-0.03, 0.03), deck - 0.04, z), Vector3(1.6, 0.08, 0.26), Basis(Vector3.UP, b.rng.randf_range(-0.03, 0.03)))
	for sx: float in [-0.7, 0.7]:
		b.beam(b.d, wood, Vector3(sx, deck - 0.25, -5.5), Vector3(sx, deck - 0.25, 5.5), Vector2(0.16, 0.2))
	for i in 6:
		var z := -5.0 + i * 2.1
		for sx: float in [-0.75, 0.75]:
			var g := b.ground(sx, z)
			b.beam(b.m, wood, Vector3(sx, g - 0.5, z), Vector3(sx, deck + 0.05, z), Vector2(0.2, 0.2))
	b.solid(Vector3(0, deck - 0.1, 0), Vector3(1.7, 0.2, 11.0))
	if deck - e > 0.3:
		b.steps(b.d, b.mat("stone"), Vector3(0, e, -6.4), Vector2(0, 1), deck - e, 0.9, 1.6)
	# Mooring post with a lantern (real light), rope coil, and a punt alongside.
	b.d.tube(wood, Vector3(0.6, deck, 4.9), Vector3(0.6, deck + 1.7, 4.9), 0.13, 0.11, 6)
	b.d.tube(b.mat("iron"), Vector3(0.6, deck + 1.55, 4.9), Vector3(0.6, deck + 1.6, 4.9), 0.2, 0.2, 6)
	b.beam(b.d, b.mat("iron"), Vector3(0.6, deck + 1.65, 4.9), Vector3(0.6, deck + 1.65, 4.5), Vector2(0.05, 0.05))
	b.lantern(b.d, Vector3(0.6, deck + 1.5, 4.45), true, 1.4, 7.0)
	var wy := wl + 0.02
	var px := 1.6
	b.d.box(plank, Vector3(px, wy + 0.08, 2.4), Vector3(0.95, 0.06, 3.4))
	for sx: float in [-1.0, 1.0]:
		b.d.box(plank, Vector3(px + sx * 0.5, wy + 0.3, 2.4), Vector3(0.06, 0.45, 3.4), Basis(Vector3(0, 0, 1), -sx * 0.25))
	for sz: float in [-1.0, 1.0]:
		b.d.box(plank, Vector3(px, wy + 0.3, 2.4 + sz * 1.75), Vector3(0.9, 0.45, 0.06), Basis(Vector3(1, 0, 0), sz * 0.45))
	b.beam(b.d, wood, Vector3(px - 0.2, wy + 0.1, 3.3), Vector3(px + 0.3, wy + 2.6, 0.9), Vector2(0.06, 0.06))
	b.beam(b.d, b.mat("cloth_dark"), Vector3(0.6, deck + 0.9, 4.9), Vector3(px, wy + 0.5, 3.8), Vector2(0.03, 0.03))
	b.keep_out(0, 0, 1.6, 11.0, 0.3)
	b.finish()


# ======================================================================================
# Section 9: Southern Exit
# ======================================================================================

## One tower outline point list (local x,z) with a half-round front: centre cx, centre-line radius 1.9.
static func _tower_outline(cx: float) -> Array:
	var pts := []
	for i in 7:
		var t := PI * i / 6.0
		pts.append(Vector2(cx - 1.9 * cos(t), 1.5 + 1.9 * sin(t)))
	pts.append(Vector2(cx + 1.9, -3.4))
	pts.append(Vector2(cx - 1.9, -3.4))
	return pts


## S1: gatehouse: two half-round-fronted towers with conical caps, a gate block with a pointed
## outer arch, half-raised portcullis, machicolation slot, vaulted passage and a timber hoard.
static func _gatehouse(k) -> void:
	var b: BLD = k.begin("Southern Exit Gatehouse", 180.25, 5.0, 0, 17, 8)
	var stone := b.mat("stone")
	var dark := b.mat("dark")
	var ash := b.mat("ashlar")
	var wood := b.mat("wood")
	var iron := b.mat("iron")
	var slate := b.mat("slate")
	var void_ := b.mat("void")
	var g := b.ground(0, 0)
	for ti in 2:
		var cx := -6.0 if ti == 0 else 6.0
		var pts := _tower_outline(cx)
		var n := pts.size()
		for i in n:
			var a: Vector2 = pts[i]
			var c: Vector2 = pts[(i + 1) % n]
			# edge 7 -> index n-2 is the east (right) side going back, edge n-1 the west side.
			var passage_edge := (i == n - 2) if ti == 0 else (i == n - 1)
			if passage_edge:
				b.wall(b.m, stone, a, c, g - 0.8, g + 13.2, 1.2, [[2.2, 1.7, g, g + 2.4, "arch", void_]], true)
				b.arch_ring(b.d, ash, Vector3((a.x + c.x) * 0.5 + (0.62 if ti == 0 else -0.62), g + 2.4, a.lerp(c, 2.2 / a.distance_to(c)).y), 1.7, 1.45, 0.3, 0.5, 9, Basis(Vector3.UP, -PI * 0.5 if ti == 0 else PI * 0.5), "arch")
			else:
				b.wall(b.m, dark, a, c, g - 0.8, g + 1.2, 1.3, [], true)
				b.wall(b.m, stone, a, c, g + 1.2, g + 12.7, 1.2, [], true)
			b.wall(b.m, dark, a, c, g + 12.7, g + 13.4, 1.8, [], false)       # corbelled parapet course
			_breastwork(b, stone, a, c, g + 13.4, 1.8)
		b.m.box(wood, Vector3(cx, g + 4.7, -1.0), Vector3(3.6, 0.3, 5.4))   # first floor ceiling
		b.m.box(b.mat("lead"), Vector3(cx, g + 13.0, -1.0), Vector3(3.6, 0.3, 5.4))
		b.m.box(b.mat("lead"), Vector3(cx, g + 13.0, 1.8), Vector3(2.0, 0.3, 2.2))
		b.drum(b.m, b.mat("lead"), Vector3(cx, g + 12.85, 1.5), 1.95, 0.25, 12)
		# Conical cap on a stone drum inside the parapet.
		b.drum(b.m, stone, Vector3(cx, g + 13.1, -0.5), 1.75, 2.4, 12)
		b.spire(b.m, slate, Vector3(cx, g + 15.5, -0.5), 2.25, 4.8, 12)
		b.d.tube(wood, Vector3(cx, g + 20.2, -0.5), Vector3(cx, g + 20.5, -0.5), 0.1, 0.1, 5)
		_banner(b, Vector3(cx, g + 20.4, -0.5), g + 23.6, Vector3(-0.8, 0, 0.6) if ti == 0 else Vector3(0.8, 0, 0.6), b.mat("cloth_dark") if ti == 0 else b.mat("cloth_red"), Vector2(2.0, 3.2))
		# Arrow loops on the front, back and outer faces.
		var ox := cx + (-2.5 if ti == 0 else 2.5)
		for y: float in [3.2, 6.8, 10.2]:
			_window(b, Vector3(cx, 0, 4.0), Vector3(0, 0, 1), 0.0, g + y, 0.24, 1.2, void_, "flat")
			_window(b, Vector3(cx, 0, -4.0), Vector3(0, 0, -1), 0.0, g + y, 0.24, 1.2, void_, "flat")
			_window(b, Vector3(ox, 0, -0.5), Vector3(-1 if ti == 0 else 1, 0, 0), 0.0, g + y + 0.4, 0.24, 1.2, void_, "flat")
		b.m.box(dark, Vector3(cx, g - 0.2, 1.5), Vector3(0.1, 0.1, 0.1))
	# Gate block: front and back walls with a pointed arch spanning the 7 m passage.
	var sp := g + 3.3
	for zi in 2:
		var zc := 3.3 if zi == 0 else -3.3
		var a := Vector2(-3.5, zc) if zi == 0 else Vector2(3.5, zc)
		var c := Vector2(3.5, zc) if zi == 0 else Vector2(-3.5, zc)
		b.wall(b.m, stone, a, c, g - 0.6, g + 11.0, 1.4, [[3.5, 7.0, g - 0.6, sp, "arch", null]], true)
		var zf := 4.0 if zi == 0 else -4.0
		var nrm := Vector3(0, 0, 1) if zi == 0 else Vector3(0, 0, -1)
		b.arch_ring(b.d, ash, Vector3(0, sp, zf + (0.05 if zi == 0 else -0.05)), 7.0, 5.95, 0.38, 0.4, 15, Basis(Vector3.UP, 0.0 if zi == 0 else PI), "arch")
		_breastwork(b, stone, a, c, g + 11.1, 1.4)
		b.wall(b.m, dark, a, c, g + 10.8, g + 11.1, 1.6, [], false)
	b.m.box(b.mat("lead"), Vector3(0, g + 11.0, 0), Vector3(7.0, 0.3, 6.0))
	# Rib vault in the passage and its ribs.
	var prof := []
	for i in 15:
		var s := float(i) / 14.0
		prof.append(Vector3(-3.5 + 7.0 * s, sp + 5.95 * b._head("arch", s), 0))
	for i in 14:
		var p0: Vector3 = prof[i]
		var p1: Vector3 = prof[i + 1]
		b.m.quad(dark, p0 + Vector3(0, 0, 2.6), p1 + Vector3(0, 0, 2.6), p1 - Vector3(0, 0, 2.6), p0 - Vector3(0, 0, 2.6), Vector3(0, sp + 9, 0))
		for z: float in [-1.9, 0.0, 1.9]:
			b.beam(b.d, ash, p0 - Vector3(0, 0.1, z), p1 - Vector3(0, 0.1, z), Vector2(0.28, 0.24))
	# Half-raised portcullis hung just inside the outer arch (bottom at +4.3 m, spikes below).
	for x in 17:
		var xx := -3.2 + x * 0.4
		var s := (xx + 3.5) / 7.0
		var top := sp + 5.95 * b._head("arch", s) - 0.2
		b.beam(b.d, iron, Vector3(xx, g + 4.3, 3.0), Vector3(xx, top, 3.0), Vector2(0.09, 0.09))
		b.d.tube(iron, Vector3(xx, g + 4.3, 3.0), Vector3(xx, g + 3.65, 3.0), 0.05, 0.004, 4)
	for hy in [[4.6, 3.25], [5.7, 3.25], [6.8, 3.05], [7.9, 2.3], [8.8, 1.2]]:
		b.beam(b.d, iron, Vector3(-hy[1], g + hy[0], 3.05), Vector3(hy[1], g + hy[0], 3.05), Vector2(0.07, 0.1))
	# Machicolation slot over the outer arch with corbels, statue niche above the arch.
	# (the slot is the shadowed gap under a corbelled-out parapet, not a black box)
	b.d.box(void_, Vector3(0, g + 9.95, 3.98), Vector3(2.6, 0.22, 0.04))
	b.m.box(stone, Vector3(0, g + 10.45, 4.3), Vector3(3.6, 0.8, 0.55))
	b.d.box(ash, Vector3(0, g + 10.9, 4.3), Vector3(3.8, 0.12, 0.65))
	for x: float in [-1.5, -0.5, 0.5, 1.5]:
		b.d.box(ash, Vector3(x, g + 9.6, 4.15), Vector3(0.28, 0.55, 0.5), Basis.IDENTITY, 0.7)
	b.d.box(ash, Vector3(0, g + 9.75, 4.1), Vector3(3.4, 0.14, 0.3))
	# Timber hoard balcony over the inner (north) arch.
	var hy := g + 9.5
	b.m.box(b.mat("plank"), Vector3(0, hy, -5.0), Vector3(7.2, 0.2, 2.0))
	for x: float in [-3.0, -1.5, 0.0, 1.5, 3.0]:
		b.beam(b.d, wood, Vector3(x, hy - 0.15, -4.0), Vector3(x, hy - 0.15, -5.9), Vector2(0.22, 0.3))
		b.beam(b.d, wood, Vector3(x, hy - 1.6, -4.0), Vector3(x, hy - 0.2, -5.7), Vector2(0.18, 0.18))
	b.wall(b.m, b.mat("plank"), Vector2(3.5, -5.9), Vector2(-3.5, -5.9), hy + 0.1, hy + 1.3, 0.16, [], false)
	b.wall(b.m, b.mat("plank"), Vector2(-3.5, -5.9), Vector2(-3.5, -4.1), hy + 0.1, hy + 1.3, 0.16, [], false)
	b.wall(b.m, b.mat("plank"), Vector2(3.5, -4.1), Vector2(3.5, -5.9), hy + 0.1, hy + 1.3, 0.16, [], false)
	b.frame(b.d, wood, Vector2(3.5, -5.9), Vector2(-3.5, -5.9), hy + 0.1, hy + 1.3, 0.1, 1.0, "plain", 0.18)
	for x: float in [-2.4, -0.8, 0.8, 2.4]:
		b.d.box(void_, Vector3(x, hy + 0.7, -6.0), Vector3(0.5, 0.18, 0.04))
	# Lantern hung in the passage vault (real light).
	b.d.tube(iron, Vector3(0, sp + 5.9, 0), Vector3(0, sp + 4.9, 0), 0.02, 0.02, 4)
	b.lantern(b.d, Vector3(0, sp + 4.6, 0), true, 1.7, 10.0)
	b.keep_out(0, 0, 17.0, 8.0, 0.2)
	b.finish()


## S2 / S3: curtain wall stubs, 7 m high with a wall-walk and merlons, one end broken down to rubble.
static func _wall_stub(k, name_: String, x: float, y: float, w: float, west: bool) -> void:
	var b: BLD = k.begin(name_, x, y, 0, w, 2)
	var stone := b.mat("stone")
	var dark := b.mat("dark")
	var cols := int(round(w))
	for i in cols:
		var u := -w * 0.5 + (i + 0.5) * w / cols
		var d := (u + w * 0.5) if west else (w * 0.5 - u)        # distance from the broken end
		var h := 7.0
		if d < 6.0:
			h = maxf(0.9, 7.0 - (6.0 - d) * 1.05 + b.rng.randf_range(-0.7, 0.4))
		var g := b.ground(u, 0)
		var base := g - 0.7
		var mat: Material = stone
		b.m.box(mat, Vector3(u, (base + h) * 0.5, 0), Vector3(w / cols + 0.02, h - base, 2.0), Basis.IDENTITY, 0.97)
		b.solid(Vector3(u, (base + h) * 0.5, 0), Vector3(w / cols, h - base, 2.0))
		if h > 6.5:
			if i % 2 == 0:
				b.m.box(stone, Vector3(u, h + 0.5, 0.75), Vector3(0.95, 1.0, 0.5))
			b.d.box(dark, Vector3(u, h + 0.12, -0.85), Vector3(1.0, 0.25, 0.3))
		else:
			b.d.lump(b.mat("moss"), Vector3(u, h + 0.05, 0), Vector3(0.5, 0.1, 0.7), 0.3, b.rng)
		if i % 4 == 2 and h > 5.0:
			b.d.box(stone, Vector3(u, (base + h - 0.4) * 0.5, 1.2), Vector3(0.9, h - 0.4 - base, 0.5), Basis.IDENTITY, 0.85)
			b.d.box(b.mat("ashlar"), Vector3(u, h - 0.35, 1.25), Vector3(1.0, 0.16, 0.6))
	for i in 8:
		var ex := (-w * 0.5 + b.rng.randf_range(0.0, 5.0)) if west else (w * 0.5 - b.rng.randf_range(0.0, 5.0))
		var z := b.rng.randf_range(1.2, 2.2) * (1 if i % 2 else -1)
		var rr := b.rng.randf_range(0.3, 0.7)
		b.d.lump(stone, Vector3(ex + (-1.0 if west else 1.0) * 0.8, b.ground(ex, z) + rr * 0.3, z), Vector3(rr, rr * 0.7, rr), 0.3, b.rng, b.mat("moss"))
	b.keep_out(0, 0, w, 2.0, 0.2)
	b.finish()


# ======================================================================================
# Section 10: The Hollow
# ======================================================================================

## W1: the hermit's stilt hut on the north shelf, with a jetty over the water, a candle, a
## coracle, herbs and small skulls, and a faint witch-green jar glow.
static func _hermit(k) -> void:
	var b: BLD = k.begin("Hollow Hermit Hut", 195.5, 111.0, 0, 6, 5)
	var wood := b.mat("wood")
	var plank := b.mat("plank")
	var fl := 1.2
	var hx := 3.0
	var hz := 2.5
	for x: float in [-2.7, 0.0, 2.7]:
		for z: float in [-2.2, 2.2]:
			var g := b.ground(x, z)
			b.beam(b.m, wood, Vector3(x, g - 0.6, z), Vector3(x + b.rng.randf_range(-0.06, 0.06), fl + 0.1, z), Vector2(0.28, 0.28))
	b.m.box(plank, Vector3(0, fl - 0.1, 0), Vector3(6.3, 0.2, 5.3))
	b.solid(Vector3(0, fl - 0.1, 0), Vector3(6.3, 0.2, 5.3))
	var s := [[Vector2(-hx, hz), Vector2(hx, hz)], [Vector2(hx, hz), Vector2(hx, -hz)], [Vector2(hx, -hz), Vector2(-hx, -hz)], [Vector2(-hx, -hz), Vector2(-hx, hz)]]
	for i in 4:
		var holes := []
		if i == 0:
			holes = [[hx, 1.0, fl, fl + 2.1, "flat", b.mat("void")], [hx - 2.3, 0.55, fl + 1.1, fl + 1.8, "flat", b.mat("glow_dim")]]
		if i == 3:
			holes = [[2.5, 0.6, fl + 1.1, fl + 1.8, "flat", b.mat("void")]]
		b.wall(b.m, plank, s[i][0], s[i][1], fl, fl + 2.8, 0.26, holes, true)
		b.frame(b.d, wood, s[i][0], s[i][1], fl, fl + 2.8, 0.15, 1.0, "cross", 0.18)
	b.gable(b.m, plank, Vector2(hx, hz), Vector2(hx, -hz), fl + 2.8, 2.0, 0.26)
	b.gable(b.m, plank, Vector2(-hx, -hz), Vector2(-hx, hz), fl + 2.8, 2.0, 0.26)
	b.roof(b.m, b.mat("thatch"), Vector3(0, fl + 2.8, 0), 6.0, 5.0, 2.0, 0.8, 0.7, 0.45, 0.0, Basis(Vector3(0, 0, 1), 0.04) * Basis(Vector3.UP, 0.04))
	b.d.tube(b.mat("thatch"), Vector3(-3.7, fl + 4.85, 0.1), Vector3(0.0, fl + 4.95, -0.1), 0.25, 0.25, 6)
	b.d.tube(b.mat("thatch"), Vector3(0.0, fl + 4.95, -0.1), Vector3(3.7, fl + 4.8, 0.15), 0.25, 0.25, 6)
	# Jetty from the door over the water.
	for i in 16:
		var z := hz + 0.1 + i * 0.29
		b.d.box(plank, Vector3(0, fl - 0.04, z), Vector3(1.5, 0.08, 0.26), Basis(Vector3.UP, b.rng.randf_range(-0.04, 0.04)))
	for i in 4:
		var z := hz + 0.8 + i * 1.3
		for sx: float in [-0.7, 0.7]:
			var g := b.ground(sx, z)
			b.beam(b.d, wood, Vector3(sx, g - 0.5, z), Vector3(sx, fl, z), Vector2(0.18, 0.18))
	b.solid(Vector3(0, fl - 0.1, hz + 2.4), Vector3(1.5, 0.2, 4.7))
	b.d.lump(plank, Vector3(0.35, fl + 0.25, hz + 3.2), Vector3(0.7, 0.32, 0.55), 0.08, b.rng)        # coracle, upturned
	b.d.tube(b.mat("cloth_dark"), Vector3(0.7, fl + 0.1, hz + 3.0), Vector3(0.75, fl + 0.1, hz + 4.4), 0.025, 0.025, 4)
	# Herbs hung under the eaves, small skulls on the gable, a jar on the sill.
	for i in 7:
		var x := -2.4 + i * 0.8
		b.d.tube(b.mat("moss"), Vector3(x, fl + 2.2, hz + 0.4), Vector3(x + 0.03, fl + 1.65, hz + 0.4), 0.02, 0.1, 5)
		b.d.tube(wood, Vector3(x, fl + 2.65, hz + 0.4), Vector3(x, fl + 2.2, hz + 0.4), 0.012, 0.012, 3)
	b.beam(b.d, wood, Vector3(-3.1, fl + 2.65, hz + 0.4), Vector3(3.1, fl + 2.65, hz + 0.4), Vector2(0.08, 0.08))
	for x: float in [-1.3, 0.2, 1.5]:
		b.d.box(b.mat("lime"), Vector3(x, fl + 3.1, hz + 0.45), Vector3(0.14, 0.12, 0.16))
	b.d.box(wood, Vector3(-2.3, fl + 1.05, hz + 0.25), Vector3(0.9, 0.08, 0.3))
	b.d.tube(b.mat("witch"), Vector3(-2.5, fl + 1.1, hz + 0.25), Vector3(-2.5, fl + 1.42, hz + 0.25), 0.1, 0.09, 6)
	b.light(Vector3(-2.3, fl + 1.8, hz + 0.9), 0.9, 5.0, Color(0.49, 1.0, 0.69))
	b.light(Vector3(-1.9, fl + 1.5, hz - 0.5), 0.8, 5.5)
	b.keep_out(0, 2.0, 6.0, 9.0, 0.3)
	b.finish()


## Drowned Mire: an open timber stair from the landward (east) end of the boardwalk up the
## steep bank, so the boardwalk can be reached on foot. It starts on the boardwalk (deck at
## 1.35, water + 0.1) and climbs east-south-east at about 23 degrees onto the top of the bank.
## Local +x runs up the stair.
static func _mire_steps(k) -> void:
	var b: BLD = k.begin("Drowned Mire Boardwalk Steps", 60.47, 202.74, 37.2, 15.0, 1.8)
	var plank := b.mat("plank")
	var wood := b.mat("wood")
	var half := 7.5
	var deck := 1.35 - b.at.origin.y          # boardwalk deck height in the local frame
	var g0 := deck
	var g1 := b.ground(half, 0) + 0.05
	var rise := g1 - g0
	var run := half * 2.0
	var n := maxi(2, int(rise / 0.19))
	var width := 1.6
	# treads (open riser), each on the two stringers
	for t in n:
		var x := -half + run * (t + 0.5) / n
		var y := g0 + rise * (t + 1) / n
		b.d.box(plank, Vector3(x, y - 0.04, 0), Vector3(run / n + 0.08, 0.08, width))
	for sz: float in [-width * 0.5, width * 0.5]:
		b.beam(b.m, wood, Vector3(-half, g0 - 0.12, sz), Vector3(half, g1 - 0.12, sz), Vector2(0.12, 0.3))
	# posts from the stringers down into the bank, a rail on both sides
	for t in 6:
		var f := t / 5.0
		var x := lerpf(-half + 0.3, half - 0.3, f)
		var top := lerpf(g0, g1, (x + half) / run)
		for sz: float in [-width * 0.5 - 0.08, width * 0.5 + 0.08]:
			var gx := minf(b.ground(x, sz), top) - 0.5
			b.d.box(wood, Vector3(x, (gx + top + 1.0) * 0.5, sz), Vector3(0.14, top + 1.0 - gx, 0.14))
	for sz: float in [-width * 0.5 - 0.08, width * 0.5 + 0.08]:
		b.beam(b.d, wood, Vector3(-half + 0.3, g0 + 1.0, sz), Vector3(half - 0.3, g1 + 1.0, sz), Vector2(0.08, 0.08))
	# one smooth ramp to walk on, and low rails so nobody slides off the side
	var slope := atan2(rise, run)
	var length := sqrt(rise * rise + run * run)
	var ramp := Basis(Vector3.UP, PI * 0.5) * Basis(Vector3.RIGHT, -slope)
	b.solid_basis(Vector3(0, (g0 + g1) * 0.5 - 0.12, 0), Vector3(width, 0.24, length), ramp)
	for sz: float in [-width * 0.5 - 0.08, width * 0.5 + 0.08]:
		b.solid_basis(Vector3(0, (g0 + g1) * 0.5 + 0.5, sz), Vector3(0.12, 1.0, length), ramp)
	b.keep_out(0, 0, run + 0.6, 2.0, 0.2)
	b.finish()
