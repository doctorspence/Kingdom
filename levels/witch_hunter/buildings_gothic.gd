extends RefCounted
## Witch-hunter zone, gothic and stone sites (BUILDINGS_PLAN.md sections 4, 6 and 8):
##   Cemetery Hill: chapel with west tower and broach spire (K1), north porch (K2), lychgate (K3).
##   Old Keep Ruins: broken round keep (O1), collapsed gatehouse (O2), ruined curtain wall (O3).
##   Forgotten Monastery: bell tower (N1), refectory gable (N2), chapter house (N3), cloister (N4).

const BLD := preload("res://levels/witch_hunter/witch_hunter_bld.gd")


static func build(k) -> void:
	_chapel(k)
	_lychgate(k)
	_keep(k)
	_gatehouse(k)
	_curtain(k)
	_bell_tower(k)
	_refectory(k)
	_chapter_house(k)
	_cloister(k)


# =====================================================================================
# Shared helpers
# =====================================================================================

static func _rise(style: String, w: float) -> float:
	match style:
		"arch":
			return w * 0.85
		"lancet":
			return w * 1.2
		"round":
			return w * 0.5
	return 0.0


## A wall with dressed-stone surrounds (hood moulds, jambs, sills) round its openings.
static func _wall_d(b: BLD, mat: Material, a: Vector2, c: Vector2, y0: float, y1: float, t: float, holes := [], dress := true, collide := true) -> void:
	b.wall(b.m, mat, a, c, y0, y1, t, holes, collide)
	if dress:
		for h: Array in holes:
			_dress(b, a, c, t, h)


static func _dress(b: BLD, a: Vector2, c: Vector2, t: float, h: Array, band := 0.2) -> void:
	var style: String = h[4] if h.size() > 4 else "flat"
	var width: float = h[1]
	var sill: float = h[2]
	var spring: float = h[3]
	var length := a.distance_to(c)
	var dir := (c - a) / length
	var nrm := Vector2(-dir.y, dir.x)
	var ash := b.mat("ashlar")
	var basis := Basis(Vector3(dir.x, 0, dir.y), Vector3.UP, Vector3(nrm.x, 0, nrm.y))
	for s: float in [-1.0, 1.0]:
		var p: Vector2 = a + dir * h[0] + nrm * (t * 0.5 + 0.02) * s
		var at := Vector3(p.x, 0, p.y)
		if style == "arch" or style == "lancet":
			b.arch_ring(b.d, ash, at + Vector3(0, spring, 0), width, _rise(style, width), band, 0.22, 7, basis, style)
		else:
			b.d.box(ash, at + basis * Vector3(0, spring + band * 0.5, 0), Vector3(width + band * 2.0, band, 0.22), basis)
		for side: float in [-1.0, 1.0]:
			b.d.box(ash, at + basis * Vector3(side * (width + band) * 0.5, (sill + spring) * 0.5, 0), Vector3(band, spring - sill, 0.22), basis)
		b.d.box(ash, at + basis * Vector3(0, sill - 0.05, 0.05 * s), Vector3(width + band * 2.0 + 0.1, 0.1, 0.3), basis)


## Dressed quoins up a corner. corner = outer corner (x,z); ix, iz = +-1 pointing into the building.
static func _quoins(b: BLD, corner: Vector2, ix: float, iz: float, y0: float, y1: float, size := 0.42) -> void:
	var ash := b.mat("ashlar")
	for i in int((y1 - y0) / size):
		var even := i % 2 == 0
		var lx := 0.95 if even else 0.55
		var lz := 0.55 if even else 0.95
		b.d.box(ash, Vector3(corner.x + ix * (lx * 0.5 - 0.06), y0 + size * (i + 0.5), corner.y + iz * (lz * 0.5 - 0.06)), Vector3(lx, size - 0.03, lz))


## Three-stage buttress standing on the ground at foot (x, z), leaning on a wall in direction -out.
static func _buttress(b: BLD, mat: Material, x: float, z: float, out: Vector2, width: float, proj: float, top_y: float) -> void:
	var o := out.normalized()
	var basis := Basis(Vector3.UP, atan2(o.x, o.y))
	var g := b.ground(x, z) - 0.4
	for i in 3:
		var depth := proj * (1.0 - 0.27 * i)
		var top: float = g + (top_y - g) * [0.42, 0.78, 1.0][i]
		var cx := x + o.x * (depth * 0.5 - 0.15)
		var cz := z + o.y * (depth * 0.5 - 0.15)
		b.m.box(mat, Vector3(cx, (g + top) * 0.5, cz), Vector3(width * (1.0 - 0.1 * i), top - g, depth), basis, 0.55 if i == 2 else 1.0)


static func _moss(b: BLD, p: Vector3, rx: float, rz: float) -> void:
	b.d.lump(b.mat("moss"), p, Vector3(rx, 0.1, rz), 0.3, b.rng, null, Basis(Vector3.UP, b.rng.randf() * TAU))


## Fallen blocks and rubble on the ground inside a disc (local x, z). Big ones also collide when `solid_` is set.
static func _rubble(b: BLD, cx: float, cz: float, radius: float, count: int, size := 0.5, solid_ := false) -> void:
	for i in count:
		var ang := b.rng.randf() * TAU
		var r := radius * sqrt(b.rng.randf())
		var x := cx + cos(ang) * r
		var z := cz + sin(ang) * r
		var s := size * b.rng.randf_range(0.45, 1.35)
		var rad := Vector3(s, s * b.rng.randf_range(0.45, 0.75), s * b.rng.randf_range(0.7, 1.1))
		var g := b.ground(x, z)
		var mat := b.mat("stone") if b.rng.randf() < 0.6 else b.mat("dark")
		var cap: Material = b.mat("moss") if b.rng.randf() < 0.5 else null
		var yaw := b.rng.randf() * TAU
		(b.m if s > 0.55 else b.d).lump(mat, Vector3(x, g + rad.y * 0.35, z), rad, 0.28, b.rng, cap, Basis(Vector3.UP, yaw))
		if solid_ and s > 0.75:
			b.solid(Vector3(x, g + rad.y * 0.5, z), Vector3(rad.x * 1.5, rad.y * 1.4, rad.z * 1.5), yaw)


## A flat disc of one material (rose window pane, bell mouth), facing `normal`.
static func _disc(mb, mat: Material, centre: Vector3, radius: float, normal: Vector3, sides := 12) -> void:
	var up := Vector3.UP if absf(normal.y) < 0.9 else Vector3.RIGHT
	var ax := normal.cross(up).normalized()
	var ay := normal.cross(ax).normalized()
	for i in sides:
		var a0 := TAU * i / sides
		var a1 := TAU * (i + 1) / sides
		mb.tri(mat, centre, centre + (ax * cos(a0) + ay * sin(a0)) * radius, centre + (ax * cos(a1) + ay * sin(a1)) * radius, centre - normal)


## Row of corbels under a parapet / belfry top around a rectangle (outer half sizes hx, hz).
static func _corbels(b: BLD, cx: float, cz: float, hx: float, hz: float, y: float, step := 0.9) -> void:
	var ash := b.mat("ashlar")
	b.d.box(ash, Vector3(cx, y + 0.1, cz - hz), Vector3(hx * 2.0 + 0.3, 0.18, 0.3))
	b.d.box(ash, Vector3(cx, y + 0.1, cz + hz), Vector3(hx * 2.0 + 0.3, 0.18, 0.3))
	b.d.box(ash, Vector3(cx - hx, y + 0.1, cz), Vector3(0.3, 0.18, hz * 2.0 + 0.3))
	b.d.box(ash, Vector3(cx + hx, y + 0.1, cz), Vector3(0.3, 0.18, hz * 2.0 + 0.3))
	var n := int(hx * 2.0 / step)
	for i in n + 1:
		var x := cx - hx + hx * 2.0 * i / maxf(n, 1)
		for s: float in [-1.0, 1.0]:
			b.d.box(ash, Vector3(x, y - 0.12, cz + s * (hz + 0.08)), Vector3(0.22, 0.22, 0.22))
	n = int(hz * 2.0 / step)
	for i in n + 1:
		var z := cz - hz + hz * 2.0 * i / maxf(n, 1)
		for s: float in [-1.0, 1.0]:
			b.d.box(ash, Vector3(cx + s * (hx + 0.08), y - 0.12, z), Vector3(0.22, 0.22, 0.22))


## Octagonal broach spire on a square tower (outer half width `half`), base at `base`.
static func _broach_spire(b: BLD, mat: Material, base: Vector3, half: float, height: float) -> void:
	var R := half / cos(PI / 8.0)
	b.spire(b.m, mat, base, R, height, 8, PI / 8.0)
	var inside := base + Vector3(0, 0.6, 0)
	var hb := height * 0.3
	for sx: float in [-1.0, 1.0]:
		for sz: float in [-1.0, 1.0]:
			var corner := base + Vector3(sx * half, 0, sz * half)
			var va := base + Vector3(sx * half, 0, sz * half * tan(PI / 8.0))
			var vb := base + Vector3(sx * half * tan(PI / 8.0), 0, sz * half)
			var dir := Vector3(sx, 0, sz).normalized()
			var apex := base + dir * half * (1.0 - hb / height) + Vector3(0, hb, 0)
			b.m.tri(mat, va, corner, apex, inside)
			b.m.tri(mat, vb, corner, apex, inside)
			b.m.tri(mat, corner, va, vb, base + Vector3(0, 1, 0))
	# collars (stone bands) and the vane
	for f: float in [0.18, 0.46, 0.72]:
		b.drum(b.d, b.mat("ashlar"), base + Vector3(0, height * f, 0), R * (1.0 - f) + 0.1, 0.2, 8, R * (1.0 - f) + 0.05, PI / 8.0)
	var tip := base + Vector3(0, height, 0)
	b.d.tube(b.mat("iron"), tip - Vector3(0, 0.1, 0), tip + Vector3(0, 1.6, 0), 0.05, 0.03, 5)
	b.d.box(b.mat("iron"), tip + Vector3(0, 1.1, 0), Vector3(0.9, 0.06, 0.06))
	b.d.box(b.mat("iron"), tip + Vector3(0, 1.1, 0), Vector3(0.06, 0.06, 0.6))
	b.d.box(b.mat("iron"), tip + Vector3(0, 1.75, 0), Vector3(0.3, 0.2, 0.04))
	# lucarnes (little gabled spire lights) on the four faces
	for i in 4:
		var yaw := i * PI * 0.5
		var basis := Basis(Vector3.UP, yaw)
		var f := 0.38
		var radius := half * (1.0 - f)
		var c := base + Vector3(0, height * f, 0) + basis * Vector3(radius, 0, 0)
		b.d.box(b.mat("ashlar"), c + basis * Vector3(0.12, 0.0, 0), Vector3(0.42, 0.7, 0.5), basis)
		b.d.box(b.mat("void"), c + basis * Vector3(0.38, 0.0, 0), Vector3(0.02, 0.4, 0.22), basis)
		b.d.box(b.mat("ashlar"), c + basis * Vector3(0.12, 0.5, 0), Vector3(0.5, 0.16, 0.6), basis, 0.2)


# =====================================================================================
# Cemetery Hill (section 4)
# =====================================================================================

## K1 chapel + K2 porch. Local frame: +Z = north (door side), +X = west, east window at x = -6.5.
static func _chapel(k) -> void:
	var b: BLD = k.begin("Cemetery Chapel", 170.5, 219.0, 180, 13, 7)
	var stone := b.mat("stone")
	var ash := b.mat("ashlar")
	var dark := b.mat("dark")
	var slate := b.mat("slate")
	var y0 := b.hi + 0.2
	var yw := y0 + 6.5  # nave wall top
	b.plinth(b.m, dark, 0, 0, 13, 7, y0, 0.25)
	var glass := b.mat("glass_dark")

	# --- nave walls ---
	# south wall, seen from outside: three lancets
	var sa := Vector2(2.0, -3.15)
	var sc := Vector2(-5.8, -3.15)
	_wall_d(b, stone, sa, sc, y0, yw, 0.7, [
		[1.8, 0.8, y0 + 2.0, y0 + 3.4, "lancet", glass],
		[4.3, 0.8, y0 + 2.0, y0 + 3.4, "lancet", b.mat("glow_dim")],
		[6.8, 0.8, y0 + 2.0, y0 + 3.4, "lancet", glass]])
	# north wall (door side): two lancets; the porch door lives in the porch
	var na := Vector2(-5.8, 3.15)
	var nc := Vector2(2.0, 3.15)
	_wall_d(b, stone, na, nc, y0, yw, 0.7, [
		[0.7, 0.8, y0 + 2.0, y0 + 3.4, "lancet", glass],
		[2.3, 0.8, y0 + 2.0, y0 + 3.4, "lancet", glass],
		[5.9, 1.6, y0, y0 + 2.5, "arch", b.mat("void")]])
	# east gable wall: stepped three-lancet stained glass window
	var ea := Vector2(-6.15, -3.5)
	var ec := Vector2(-6.15, 3.5)
	_wall_d(b, stone, ea, ec, y0, yw, 0.7, [
		[1.8, 0.8, y0 + 2.3, y0 + 3.1, "lancet", b.mat("glass_violet")],
		[3.5, 1.1, y0 + 2.3, y0 + 3.7, "lancet", b.mat("glass_red")],
		[5.2, 0.8, y0 + 2.3, y0 + 3.1, "lancet", b.mat("glass_amber")]])
	b.gable(b.m, stone, Vector2(-6.15, -3.15), Vector2(-6.15, 3.15), yw, 4.5, 0.7)
	# rose / quatrefoil in the gable
	var rc := Vector3(-6.53, yw + 1.6, 0)
	_disc(b.d, b.mat("glass_violet"), rc, 0.5, Vector3(-1, 0, 0))
	_disc(b.d, b.mat("glass_amber"), rc + Vector3(-0.02, 0, 0), 0.22, Vector3(-1, 0, 0), 8)
	for i in 8:
		var a := TAU * i / 8.0
		b.d.box(ash, rc + Vector3(-0.04, sin(a) * 0.58, cos(a) * 0.58), Vector3(0.16, 0.26, 0.26), Basis(Vector3.RIGHT, a))
	# west end of the nave against the tower (gable below the tower)
	b.wall(b.m, stone, Vector2(2.35, -3.5), Vector2(2.35, 3.5), y0, yw, 0.7)
	b.gable(b.m, stone, Vector2(2.35, -3.15), Vector2(2.35, 3.15), yw, 4.5, 0.7)

	# string course, buttresses, quoins
	for z: float in [-3.5, 3.5]:
		b.d.box(ash, Vector3(-2.0, y0 + 2.0, z + signf(z) * 0.03), Vector3(8.6, 0.14, 0.14))
	b.d.box(ash, Vector3(-6.53, y0 + 2.0, 0), Vector3(0.14, 0.14, 7.0))
	for x: float in [-3.55, -1.15]:
		_buttress(b, stone, x, -3.5, Vector2(0, -1), 0.7, 0.75, yw - 0.8)
	_buttress(b, stone, -4.35, 3.5, Vector2(0, 1), 0.7, 0.75, yw - 0.8)
	# clasping corner buttresses at the east end
	for s: float in [-1.0, 1.0]:
		_buttress(b, stone, -6.5, s * 3.5, Vector2(0, s), 0.8, 0.7, yw - 0.5)
		_buttress(b, stone, -6.5, s * 3.5, Vector2(-1, 0), 0.8, 0.7, yw - 0.5)
	for cz: float in [-3.5, 3.5]:
		_quoins(b, Vector2(-6.5, cz), 1.0, -signf(cz), y0, yw)

	# roof, ridge, bell-cote, cross
	b.roof(b.m, slate, Vector3(-2.2, yw, 0), 8.4, 6.3, 4.5, 0.55, 0.3, 0.2)
	b.beam(b.d, ash, Vector3(-6.4, yw + 4.55, 0), Vector3(2.2, yw + 4.55, 0), Vector2(0.3, 0.26))
	for x: float in [-5.0, -1.0, 1.4]:
		_moss(b, Vector3(x, yw + 4.7, 0), 0.5, 0.35)
	_moss(b, Vector3(-3.0, yw - 0.1, 3.45), 0.8, 0.25)
	var by := yw + 4.45
	b.d.box(ash, Vector3(-6.15, by + 0.3, 0), Vector3(0.7, 0.6, 1.6))
	for s: float in [-1.0, 1.0]:
		b.d.box(ash, Vector3(-6.15, by + 1.2, s * 0.6), Vector3(0.6, 1.2, 0.34))
	b.d.box(b.mat("void"), Vector3(-6.15, by + 1.3, 0), Vector3(0.3, 0.95, 0.9))
	b.d.tube(b.mat("iron"), Vector3(-6.15, by + 1.78, 0), Vector3(-6.15, by + 0.95, 0), 0.1, 0.27, 8)
	b.d.box(ash, Vector3(-6.15, by + 1.95, 0), Vector3(0.7, 0.2, 1.6))
	b.gable(b.d, ash, Vector2(-6.15, -0.8), Vector2(-6.15, 0.8), by + 2.05, 0.8, 0.6)
	b.d.box(ash, Vector3(-6.15, by + 3.15, 0), Vector3(0.14, 0.75, 0.14))
	b.d.box(ash, Vector3(-6.15, by + 3.3, 0), Vector3(0.14, 0.14, 0.5))

	# --- west tower + broach spire ---
	var ty := y0 + 12.0
	var tx := 4.25
	for hole_set: Array in [
			[Vector2(2.7, 1.9), Vector2(5.8, 1.9)],
			[Vector2(5.8, -1.9), Vector2(2.7, -1.9)],
			[Vector2(6.15, -2.25), Vector2(6.15, 2.25)]]:
		var a: Vector2 = hole_set[0]
		var c: Vector2 = hole_set[1]
		var mid := a.distance_to(c) * 0.5
		var holes := [
			[mid, 0.32, y0 + 3.0, y0 + 3.7, "lancet", b.mat("void")],
			[mid, 0.32, y0 + 6.0, y0 + 6.7, "lancet", b.mat("void")],
			[mid - 0.55, 0.62, y0 + 8.6, y0 + 9.9, "lancet", b.mat("void")],
			[mid + 0.55, 0.62, y0 + 8.6, y0 + 9.9, "lancet", b.mat("void")]]
		# Three lifts, one per stacked opening (the cutter cannot put two slits in one column).
		_wall_d(b, stone, a, c, y0, y0 + 5.0, 0.7, [holes[0]], true)
		_wall_d(b, stone, a, c, y0 + 5.0, y0 + 8.0, 0.7, [holes[1]], true)
		_wall_d(b, stone, a, c, y0 + 8.0, ty, 0.7, [holes[2], holes[3]], true)
	b.wall(b.m, stone, Vector2(2.35, -2.25), Vector2(2.35, 2.25), yw, ty, 0.7)
	b.d.box(ash, Vector3(tx, y0 + 7.7, 0), Vector3(4.7, 0.14, 4.7))
	_corbels(b, tx, 0, 2.25, 2.25, ty - 0.45)
	for sx: float in [-1.0, 1.0]:
		for sz: float in [-1.0, 1.0]:
			_quoins(b, Vector2(tx + sx * 2.25, sz * 2.25), -sx, -sz, yw, ty)
	for sz: float in [-1.0, 1.0]:
		_buttress(b, stone, 6.5, sz * 1.5, Vector2(1, 0), 0.7, 0.7, y0 + 7.5)
	_broach_spire(b, stone, Vector3(tx, ty, 0), 2.25, 9.0)
	b.solid(Vector3(tx, y0 + 6.0, 0), Vector3(4.4, 12.0, 4.4))

	# --- north porch (K2) ---
	var pz := 4.75
	b.plinth(b.m, dark, -0.5, pz, 3.5, 2.5, y0, 0.12)
	var ph := y0 + 3.4
	b.wall(b.m, stone, Vector2(-2.0, 3.5), Vector2(-2.0, 5.9), y0, ph, 0.5)
	b.wall(b.m, stone, Vector2(1.0, 3.5), Vector2(1.0, 5.9), y0, ph, 0.5)
	var front_a := Vector2(1.25, 5.65)
	var front_c := Vector2(-2.25, 5.65)
	b.wall(b.m, stone, front_a, front_c, y0, ph, 0.5, [[1.75, 1.9, y0, y0 + 2.35, "arch", null]], true)
	# Limewashed inside, and a small candle lantern on the west wall (emissive only), so the
	# porch reads as a lit shelter instead of a black hole.
	for xx: float in [-1.73, 0.73]:
		b.d.box(b.mat("lime"), Vector3(xx, (y0 + ph) * 0.5, 4.55), Vector3(0.04, ph - y0 - 0.2, 2.0))
	b.d.box(b.mat("lime"), Vector3(-0.5, ph - 0.05, 4.6), Vector3(2.5, 0.06, 2.2))
	b.d.box(b.mat("iron"), Vector3(-1.55, y0 + 2.45, 4.4), Vector3(0.3, 0.05, 0.05))
	b.lantern(b.d, Vector3(-1.4, y0 + 2.2, 4.4), false)
	b.arch_ring(b.m, ash, Vector3(-0.5, y0 + 2.35, 5.92), 1.9, 1.9 * 0.85, 0.3, 0.3, 9, Basis.IDENTITY, "arch")
	b.arch_ring(b.d, dark, Vector3(-0.5, y0 + 2.35, 5.92), 2.5, 2.5 * 0.85, 0.12, 0.2, 11, Basis.IDENTITY, "arch")
	for s: float in [-1.0, 1.0]:
		b.d.box(ash, Vector3(-0.5 + s * 1.05, y0 + 1.2, 5.92), Vector3(0.28, 2.35, 0.3))
	b.gable(b.m, stone, Vector2(1.0, 5.65), Vector2(-2.0, 5.65), ph, 1.1, 0.5)
	b.roof(b.m, b.mat("dark"), Vector3(-0.5, ph, pz), 2.5, 3.0, 1.1, 0.28, 0.4, 0.22, 0.0, Basis(Vector3.UP, PI * 0.5))
	b.d.box(b.mat("iron"), Vector3(-0.5, y0 + 4.8, 5.9), Vector3(0.08, 0.5, 0.08))
	b.d.box(b.mat("iron"), Vector3(-0.5, y0 + 4.95, 5.9), Vector3(0.3, 0.07, 0.07))
	for s: float in [-1.0, 1.0]:
		b.d.box(ash, Vector3(-0.5 + s * 1.15, y0 + 0.28, pz - 0.2), Vector3(0.4, 0.5, 1.9))
	b.door(b.d, Vector3(-0.5, y0, 3.38), 1.6, 2.5, Basis.IDENTITY, true)
	var rise := y0 - (b.ground(-0.5, 6.4) - 0.0)
	if rise > 0.12:
		b.steps(b.d, ash, Vector3(-0.5, b.ground(-0.5, 6.35), 6.35), Vector2(0, -1), rise, 0.5 + rise, 2.4)
	# flagstone walk from the porch to the fence gap, round the three ledger stones (kept)
	var z := 6.55
	var rng := RandomNumberGenerator.new()
	rng.seed = 41
	while z < 14.2:
		var skip := false
		for lz: float in [6.8, 9.6, 12.5]:
			if absf(z - lz) < 0.75:
				skip = true
		if not skip:
			for sx: float in [-0.55, 0.55]:
				var fx := -0.5 + sx + rng.randf_range(-0.08, 0.08)
				var g := b.ground(fx, z)
				b.d.box(b.mat("ashlar"), Vector3(fx, g, z), Vector3(0.95, 0.12, 0.62), Basis(Vector3.UP, rng.randf_range(-0.08, 0.08)))
		z += 0.72

	# warm candlelight inside lights the red / violet / amber glass
	b.light(Vector3(-5.0, y0 + 2.6, 0.0), 2.2, 9.5, Color(1.0, 0.52, 0.26))
	b.light(Vector3(-7.4, y0 + 3.2, 0.0), 0.7, 5.0, Color(0.85, 0.25, 0.45))
	b.keep_out(0, 0, 13, 7, 0.3)
	b.keep_out(-0.5, pz, 3.5, 2.5, 0.3)
	b.finish()


## K3 timber lychgate over the existing iron gate (pillars at x = +-3.4 stay).
static func _lychgate(k) -> void:
	var b: BLD = k.begin("Cemetery Lychgate", 171.0, 235.2, 180, 8.8, 2.2)
	var wood := b.mat("wood")
	var ash := b.mat("ashlar")
	var plank := b.mat("plank")
	var yp := b.hi + 2.9
	var ridge := yp + 2.3
	for sx: float in [-4.4, 4.4]:
		for sz: float in [-1.1, 1.1]:
			var g := b.ground(sx, sz)
			b.d.box(ash, Vector3(sx, g + 0.02, sz), Vector3(0.62, 0.9, 0.62))
			b.m.box(wood, Vector3(sx, (g + 0.47 + yp) * 0.5, sz), Vector3(0.34, yp - g - 0.47, 0.34))
			b.solid(Vector3(sx, (g + yp) * 0.5, sz), Vector3(0.4, yp - g, 0.4))
			# curved braces (as straight diagonals) both ways
			b.beam(b.d, wood, Vector3(sx, yp - 1.1, sz), Vector3(sx - signf(sx) * 1.05, yp, sz), Vector2(0.16, 0.2))
			b.beam(b.d, wood, Vector3(sx, yp - 0.95, sz), Vector3(sx, yp, sz - signf(sz) * 0.85), Vector2(0.16, 0.2))
	for sz: float in [-1.1, 1.1]:
		b.beam(b.m, wood, Vector3(-4.75, yp, sz), Vector3(4.75, yp, sz), Vector2(0.3, 0.28))
		b.beam(b.d, wood, Vector3(-4.7, yp - 0.55, sz), Vector3(4.7, yp - 0.55, sz), Vector2(0.14, 0.16))
	# trusses: tie beam, king post, struts, collar
	for xx: float in [-4.4, -2.2, 0.0, 2.2, 4.4]:
		b.beam(b.m, wood, Vector3(xx, yp - 0.05, -1.15), Vector3(xx, yp - 0.05, 1.15), Vector2(0.26, 0.26))
		b.beam(b.d, wood, Vector3(xx, yp, 0), Vector3(xx, ridge - 0.1, 0), Vector2(0.2, 0.2))
		for sz: float in [-1.0, 1.0]:
			b.beam(b.d, wood, Vector3(xx, yp - 0.3, sz * 1.15), Vector3(xx, ridge - 0.45, sz * 0.05), Vector2(0.14, 0.16))
			b.beam(b.d, wood, Vector3(xx, yp + 0.1, sz * 0.15), Vector3(xx, yp + 1.1, sz * 0.72), Vector2(0.12, 0.14))
	for sx: float in [-4.4, 4.4]:
		b.gable(b.d, plank, Vector2(sx, -1.1), Vector2(sx, 1.1), yp, 2.3, 0.07)
	b.roof(b.m, b.mat("shingle"), Vector3(0, yp, 0), 8.8, 2.2, 2.3, 0.4, 0.4, 0.2)
	b.beam(b.d, wood, Vector3(-5.1, ridge + 0.1, 0), Vector3(5.1, ridge + 0.1, 0), Vector2(0.22, 0.22))
	for sx: float in [-5.1, 5.1]:
		b.d.box(wood, Vector3(sx, ridge + 0.4, 0), Vector3(0.14, 0.7, 0.14))
	for x: float in [-3.0, 0.5, 2.8]:
		_moss(b, Vector3(x, ridge + 0.15, 0.0), 0.55, 0.4)
	# coffin bench
	var bg := b.ground(2.1, 0.9)
	b.d.box(wood, Vector3(2.1, bg + 0.5, 0.9), Vector3(1.9, 0.09, 0.5))
	for sx: float in [1.25, 2.95]:
		b.d.box(wood, Vector3(sx, bg + 0.25, 0.9), Vector3(0.09, 0.5, 0.45))
	# hanging lantern (the one light)
	b.d.tube(b.mat("iron"), Vector3(0, yp - 0.05, 0.0), Vector3(0, yp - 0.62, 0.0), 0.025, 0.025, 4)
	b.lantern(b.d, Vector3(0, yp - 0.8, 0.0), true, 1.5, 8.0)
	# Keep trees off the roof ends. The iron gate, its two stone pillars (local x +-3.4) and the
	# lantern post by the east end (local -5.8, 1.4) are dressing and must stay, so the boxes
	# stop short of them.
	b.keep_out(5.0, 0.0, 2.2, 3.4, 0.0)        # west end, under the roof
	b.keep_out(4.25, 1.95, 3.5, 2.7, 0.0)      # west end, in front (the dead tree that crossed the roof)
	b.keep_out(-5.0, -0.35, 2.2, 2.7, 0.0)     # east end
	b.finish()


# =====================================================================================
# Ruin helpers
# =====================================================================================

## A broken wall following the ground from a to c (local x, z). height(u) = wall height above the
## highest ground of that stretch at distance u (below 0.4 = a gap). Holes: [along, width, sill_rel,
## spring_rel, style, pane] with sill / spring measured from the ground at the hole.
## hole_base: when set (> -1000), hole sills/springs are measured from this height instead of
## the ground under each piece (for a wall standing on a raised floor).
static func _ruin_wall(b: BLD, mat: Material, a: Vector2, c: Vector2, t: float, height: Callable, holes := [], sd := 0, keep := false, hole_base := -10000.0) -> void:
	var length := a.distance_to(c)
	if length < 0.3:
		return
	var dir := (c - a) / length
	var nrm := Vector2(-dir.y, dir.x)
	var yaw := -atan2(dir.y, dir.x)
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(a) ^ hash(c) ^ sd
	var cuts: Array = [0.0]
	var u := 0.0
	while u < length - 0.5:
		u += rng.randf_range(0.8, 1.6)
		cuts.append(minf(u, length))
	cuts.append(length)
	var spans := []
	for h: Array in holes:
		spans.append([maxf(0.0, h[0] - h[1] * 0.5), minf(length, h[0] + h[1] * 0.5), h])
	for sp: Array in spans:
		var kept: Array = []
		for cu: float in cuts:
			if cu <= sp[0] + 0.01 or cu >= sp[1] - 0.01:
				kept.append(cu)
		kept.append(sp[0])
		kept.append(sp[1])
		cuts = kept
	cuts.sort()
	var clean: Array = [cuts[0]]
	for cu: float in cuts:
		if cu - clean[clean.size() - 1] > 0.08:
			clean.append(cu)
	clean[clean.size() - 1] = length
	var prev_top := -1.0
	for i in clean.size() - 1:
		var u0: float = clean[i]
		var u1: float = clean[i + 1]
		var pa := a + dir * u0
		var pc := a + dir * u1
		var pm := (pa + pc) * 0.5
		var g0 := b.ground(pa.x, pa.y)
		var g1 := b.ground(pc.x, pc.y)
		var gm := b.ground(pm.x, pm.y)
		var gmin := minf(minf(g0, g1), gm)
		var gmax := maxf(maxf(g0, g1), gm)
		var base: float = height.call((u0 + u1) * 0.5)
		if base < 0.4:
			prev_top = -1.0
			continue
		var top := gmax + base + rng.randf_range(-0.4, 0.5)
		var y0 := gmin - 0.7
		var hole: Array = []
		for sp: Array in spans:
			if absf(sp[0] - u0) < 0.1 and absf(sp[1] - u1) < 0.1:
				hole = sp[2]
		var done := false
		if not hole.is_empty():
			var style: String = hole[4] if hole.size() > 4 else "flat"
			var hb: float = hole_base if hole_base > -1000.0 else gm
			var sill: float = hb + hole[2]
			var spring: float = hb + hole[3]
			var head := spring + _rise(style, hole[1])
			if top >= head + 0.25:
				var h2: Array = [hole[0] - u0, hole[1], sill, spring, style]
				if hole.size() > 5:
					h2.append(hole[5])
				b.wall(b.m, mat, pa, pc, y0, top, t, [h2], true)
				_dress(b, pa, pc, t, h2)
				done = true
			elif top >= sill + 0.4:
				top = sill
		if not done:
			var ta := top
			if prev_top > 0.0 and rng.randf() < 0.45:
				ta = prev_top
			var dn := nrm * t * 0.5
			var P := func(p: Vector2, s: float, y: float) -> Vector3:
				var q: Vector2 = p + dn * s
				return Vector3(q.x, y, q.y)
			var jit := rng.randf_range(0.0, 0.25)
			b.m.hexa(mat, [P.call(pa, -1.0, y0), P.call(pc, -1.0, y0), P.call(pc, 1.0, y0), P.call(pa, 1.0, y0),
				P.call(pa, -1.0, ta), P.call(pc, -1.0, top), P.call(pc, 1.0, top - jit), P.call(pa, 1.0, ta - jit)])
			var ylow := minf(ta, top) - 0.3
			b.solid(Vector3(pm.x, (y0 + ylow) * 0.5, pm.y), Vector3(u1 - u0, ylow - y0, maxf(t, 0.3)), yaw)
			if rng.randf() < 0.6:
				_moss(b, Vector3(pm.x, top + 0.02, pm.y), (u1 - u0) * 0.4, t * 0.35)
		prev_top = top
		if keep:
			b.keep_out(pm.x, pm.y, t + 0.6, t + 0.6, 0.0)
		if rng.randf() < 0.6:
			var off := nrm * (1.0 if rng.randf() < 0.5 else -1.0) * (t * 0.5 + rng.randf_range(0.2, 0.7))
			var q := pm + off
			var rad := Vector3(rng.randf_range(0.3, 0.6), rng.randf_range(0.2, 0.4), rng.randf_range(0.3, 0.55))
			var cap: Material = b.mat("moss") if rng.randf() < 0.5 else null
			b.d.lump(b.mat("stone") if rng.randf() < 0.6 else b.mat("dark"), Vector3(q.x, b.ground(q.x, q.y) + rad.y * 0.3, q.y), rad, 0.3, rng, cap, Basis(Vector3.UP, rng.randf() * TAU))


## Height profile through evenly spaced control values.
static func _prof(vals: Array, length: float) -> Callable:
	return func(u: float) -> float:
		var f := clampf(u / length, 0.0, 1.0) * (vals.size() - 1)
		var i := mini(int(f), vals.size() - 2)
		return lerpf(vals[i], vals[i + 1], f - i)


## Point on a local polar plan: angle a from +Z toward +X, radius r.
static func _pol(r: float, a: float, y: float) -> Vector3:
	return Vector3(sin(a) * r, y, cos(a) * r)


## A wedge of a round tower between radii and angles, with a battered (sloping) option.
static func _wedge(mb, mat: Material, rb0: float, rb1: float, rt0: float, rt1: float, a0: float, a1: float, yb: float, yt: float) -> void:
	mb.hexa(mat, [_pol(rb0, a0, yb), _pol(rb1, a0, yb), _pol(rb1, a1, yb), _pol(rb0, a1, yb),
		_pol(rt0, a0, yt), _pol(rt1, a0, yt), _pol(rt1, a1, yt), _pol(rt0, a1, yt)])


# =====================================================================================
# Old Keep Ruins (section 6)
# =====================================================================================

## O1 broken round keep. Local +Z = south-west (the breach), the tall side is local -Z (north-east).
static func _keep(k) -> void:
	var b: BLD = k.begin("Old Keep", 319.0, 325.0, 61, 14, 14)
	var stone := b.mat("stone")
	var dark := b.mat("dark")
	var ash := b.mat("ashlar")
	var rng := b.rng
	var n := 32
	var da := TAU / n
	var tops: Array = []
	var outs: Array = []
	for i in n:
		var am := (i + 0.5) * da
		var f := pow((1.0 - cos(am)) * 0.5, 1.15)
		var h := 6.5 + 15.5 * f + rng.randf_range(-1.2, 1.0)
		if rng.randf() < 0.18:
			h -= 2.0
		h = clampf(snappedf(h, 0.5), 6.0, 22.0)
		tops.append(h)
		var ad := minf(am, TAU - am)
		outs.append(maxf(2.6, h - (rng.randf_range(0.0, 3.8) if ad < 1.9 else rng.randf_range(0.0, 0.9))))
	var gap := [30, 31, 0, 1]
	var solid_next := [29, 2]
	for i in n:
		if i in gap:
			continue
		var a0 := i * da
		var a1 := (i + 1) * da
		var am := a0 + da * 0.5
		_wedge(b.m, dark, 4.0, 7.6, 4.0, 7.0, a0, a1, -0.8, 2.0)
		if i in solid_next:
			_wedge(b.m, stone, 4.0, 7.0, 4.0, 7.0, a0, a1, 2.0, minf(tops[i], outs[i]))
		else:
			_wedge(b.m, stone, 4.0, 5.0, 4.0, 5.0, a0, a1, 2.0, tops[i])
			_wedge(b.m, stone, 6.1, 7.0, 6.1, 7.0, a0, a1, 2.0, outs[i])
		# collision: one tangent box per segment up to the lower of the two shells
		var hh: float = minf(tops[i], outs[i])
		b.solid(_pol(5.5, am, hh * 0.5 - 0.3), Vector3(1.45, hh + 0.6, 3.2), am)
		# corbelled parapet stub on the tall side
		if tops[i] > 19.5:
			_wedge(b.d, ash, 6.9, 7.35, 6.9, 7.2, a0, a1, tops[i] - 1.0, tops[i] - 0.3)
		# floor ledge and joist sockets on the inner face
		if tops[i] > 8.0:
			_wedge(b.d, ash, 3.75, 4.0, 3.75, 4.0, a0, a1, 6.8, 7.1)
			if i % 2 == 0:
				b.d.box(b.mat("void"), _pol(4.02, am, 7.6), Vector3(0.3, 0.36, 0.16), Basis(Vector3.UP, am))
		if tops[i] > 15.0 and i % 2 == 1:
			_wedge(b.d, ash, 3.75, 4.0, 3.75, 4.0, a0, a1, 13.6, 13.85)
			b.d.box(b.mat("void"), _pol(4.02, am, 14.3), Vector3(0.3, 0.36, 0.16), Basis(Vector3.UP, am))
		# arrow loops (ashlar surround + black slit)
		if i % 3 == 1:
			for ly: float in [4.0, 9.5, 15.5]:
				if outs[i] > ly + 1.6:
					b.d.box(ash, _pol(7.0, am, ly), Vector3(0.5, 1.6, 0.14), Basis(Vector3.UP, am))
					b.d.box(b.mat("void"), _pol(7.04, am, ly), Vector3(0.16, 1.2, 0.12), Basis(Vector3.UP, am))
		# moss on the broken tops, and a bit of rubble caught on the ledge
		if rng.randf() < 0.55:
			b.d.lump(b.mat("moss"), _pol(6.55, am, outs[i] + 0.02), Vector3(0.5, 0.1, 0.4), 0.3, rng, null, Basis(Vector3.UP, am))
		if rng.randf() < 0.45:
			b.d.lump(b.mat("moss"), _pol(4.5, am, tops[i] + 0.02), Vector3(0.45, 0.1, 0.35), 0.3, rng, null, Basis(Vector3.UP, am))
	# the spiral stair in the wall thickness (12 degrees a step, 0.24 m rise): visible from the broken side
	var step := deg_to_rad(12.0)
	var y := 2.0
	var ang := deg_to_rad(36.0)
	for s in 95:
		y += 0.24
		var i0 := int(fposmod(ang, TAU) / da) % n
		var i1 := int(fposmod(ang + step, TAU) / da) % n
		if i0 in gap or i1 in gap or i0 in solid_next or i1 in solid_next:
			ang += step
			continue
		if y < minf(tops[i0], tops[i1]) - 0.2:
			_wedge(b.m, ash, 5.0, 6.1, 5.0, 6.1, ang, ang + step, y - 0.9, y)
		ang += step
	# breach cheeks: a parallel-sided doorway 2.6 m wide at ground level, jagged above
	for sx: float in [-1.0, 1.0]:
		var hgt := 5.4 if sx > 0.0 else 3.8
		b.m.box(stone, Vector3(sx * 2.0, hgt * 0.5, 5.35), Vector3(1.4, hgt, 3.0))
		b.m.box(stone, Vector3(sx * 2.15, (hgt + 1.8) * 0.5 + 0.4, 5.35), Vector3(1.0, 1.6, 2.0))
		b.d.box(dark, Vector3(sx * 2.0, 0.2, 7.0), Vector3(1.6, 0.4, 1.0))
		b.solid(Vector3(sx * 2.0, hgt * 0.5, 5.35), Vector3(1.4, hgt, 3.0))
		_moss(b, Vector3(sx * 2.0, hgt + 0.02, 5.35), 0.5, 0.5)
	# candle lantern on a bracket inside the breach
	b.beam(b.d, b.mat("iron"), Vector3(1.28, 2.3, 4.6), Vector3(0.95, 2.3, 4.6), Vector2(0.05, 0.05))
	b.lantern(b.d, Vector3(0.9, 2.1, 4.6), true, 1.3, 7.0)
	# fallen masonry at the foot of the broken side, and inside
	for deg: float in [-110.0, -75.0, -48.0, 45.0, 72.0, 105.0]:
		var rad := deg_to_rad(deg)
		_rubble(b, sin(rad) * 9.4, cos(rad) * 9.4, 2.0, 6, 0.8, true)
	for deg: float in [-150.0, -100.0, 100.0, 150.0, 180.0]:
		var rad := deg_to_rad(deg)
		_rubble(b, sin(rad) * 9.0, cos(rad) * 9.0, 2.0, 4, 1.0, true)
	for j in 9:
		var rad := deg_to_rad(rng.randf_range(35.0, 330.0))
		if rad > deg_to_rad(120.0) and rad < deg_to_rad(240.0) and rng.randf() < 0.5:
			continue
		var r := rng.randf_range(8.2, 10.5)
		var px := sin(rad) * r
		var pz := cos(rad) * r
		var g := b.ground(px, pz)
		var sz := Vector3(rng.randf_range(1.0, 1.8), rng.randf_range(0.6, 1.0), rng.randf_range(0.7, 1.1))
		var yaw := rng.randf() * TAU
		var tilt := Basis(Vector3.UP, yaw) * Basis(Vector3.RIGHT, rng.randf_range(-0.2, 0.2))
		b.m.box(ash, Vector3(px, g + sz.y * 0.3, pz), sz, tilt, 0.92)
		b.solid(Vector3(px, g + sz.y * 0.4, pz), sz * 0.95, yaw)
		_moss(b, Vector3(px, g + sz.y * 0.7, pz), sz.x * 0.4, sz.z * 0.4)
	_rubble(b, 0.0, -1.2, 2.4, 9, 0.55)
	for q in 4:
		var a := rng.randf() * TAU
		var p := Vector3(sin(a) * 2.2, 0.35, cos(a) * 2.2 - 1.0)
		b.beam(b.d, b.mat("wood"), p, p + Vector3(rng.randf_range(-1.6, 1.6), 0.1, rng.randf_range(-1.6, 1.6)), Vector2(0.22, 0.26))
	b.keep_out(0, 0, 14, 5, 0.0)
	b.keep_out(0, 0, 5, 14, 0.0)
	b.keep_out(0, 0, 10.6, 10.6, 0.0)
	b.finish()


## O2 collapsed gatehouse. Local +Z = south-west, passage runs along z between x = -2.5 and 2.5.
static func _gatehouse(k) -> void:
	var b: BLD = k.begin("Old Gatehouse", 303.3, 314.9, 54, 11, 7)
	var stone := b.mat("stone")
	var dark := b.mat("dark")
	var ash := b.mat("ashlar")
	b.plinth(b.m, dark, -4.0, 0.0, 3.2, 7.2, b.hi + 0.1, 0.3)
	b.plinth(b.m, dark, 4.0, 0.0, 3.2, 7.2, b.hi - 0.3, 0.3)
	var t := 0.9
	# west half-tower stands to 11 m
	_ruin_wall(b, stone, Vector2(-5.5, -3.5), Vector2(-5.5, 3.5), t, _prof([10.5, 9.0, 7.5, 6.0], 7.0), [[3.0, 0.5, 4.2, 4.8, "lancet", b.mat("void")]], 3, false)
	_ruin_wall(b, stone, Vector2(-5.5, -3.05), Vector2(-2.5, -3.05), t, _prof([11.0, 9.5, 8.0], 3.0), [], 4, false)
	_ruin_wall(b, stone, Vector2(-5.5, 3.05), Vector2(-2.5, 3.05), t, _prof([7.0, 5.0, 3.5], 3.0), [], 5, false)
	_ruin_wall(b, stone, Vector2(-2.95, -3.5), Vector2(-2.95, 3.5), t, _prof([9.5, 8.0, 6.0, 3.8], 7.0), [], 6, false)
	# floor joists left sticking out of the inner faces, and a stub of the arch springer on the passage side
	for z: float in [-2.2, -0.6, 1.0]:
		b.beam(b.d, b.mat("wood"), Vector3(-2.95, 5.6, z), Vector3(-4.8, 5.6, z), Vector2(0.24, 0.3))
	for q in 5:
		b.d.box(ash, Vector3(-2.4 + q * 0.18, 8.0 + q * 0.5, -2.3 + q * 0.2), Vector3(0.5, 0.5, 0.7), Basis(Vector3.BACK, -0.15 * q))
	# east half fallen to a stump with a mound of rubble beside the passage
	_ruin_wall(b, stone, Vector2(5.5, -3.5), Vector2(5.5, 3.5), t, _prof([3.0, 2.2, 1.4, 0.8], 7.0), [], 7, false)
	_ruin_wall(b, stone, Vector2(2.5, -3.05), Vector2(5.5, -3.05), t, _prof([2.2, 3.0, 2.4], 3.0), [], 8, false)
	_ruin_wall(b, stone, Vector2(2.5, 3.05), Vector2(5.5, 3.05), t, _prof([1.2, 0.8, 0.5], 3.0), [], 9, false)
	_ruin_wall(b, stone, Vector2(2.95, -3.5), Vector2(2.95, 3.5), t, _prof([2.4, 1.0, 0.3, 0.2], 7.0), [], 10, false)
	for q in 7:
		var x := 3.4 + b.rng.randf() * 3.2
		var z := b.rng.randf_range(-3.2, 3.2)
		var s := b.rng.randf_range(0.7, 1.5)
		b.m.lump(stone if q % 2 == 0 else dark, Vector3(x, b.ground(x, z) + s * 0.3, z), Vector3(s, s * 0.6, s), 0.3, b.rng, b.mat("moss"))
	_rubble(b, 3.7, 3.9, 1.6, 6, 0.7, true)
	_rubble(b, -3.9, 4.6, 1.2, 5, 0.7, true)
	b.keep_out(-4.0, 0, 3.2, 7.2, 0.2)
	b.keep_out(4.0, 0, 3.2, 7.2, 0.2)
	b.finish()


## O3 ruined curtain wall runs joining the existing stubs.
static func _curtain(k) -> void:
	var b: BLD = k.begin("Old Keep Curtain", 311.0, 321.0, 0, 50, 50)
	var stone := b.mat("stone")
	# runs as map point lists; `stub` ends stop 1.3 m short of an existing wall_ruin piece
	var runs := [
		[[299.3, 318.7], [296.5, 323.5], 0, [5.5, 4.5, 3.2]],
		[[296.5, 323.5], [296.0, 326.0], 1, [3.5, 3.0]],
		[[296.0, 326.0], [298.5, 330.0], 2, [3.0, 3.8, 2.5]],
		[[298.5, 330.0], [303.5, 332.0], 1, [2.5, 4.0, 3.5]],
		[[303.5, 332.0], [311.0, 335.0], 2, [4.0, 5.5, 3.0, 0.2, 2.5]],
		[[311.0, 335.0], [320.0, 333.0], 1, [2.5, 4.5, 6.0, 3.0, 1.5]],
		[[326.5, 321.5], [326.0, 314.0], 2, [4.0, 3.0, 5.5, 3.5]],
		[[326.0, 314.0], [321.0, 309.0], 0, [3.5, 2.0, 0.2, 4.5]],
		[[321.0, 309.0], [314.0, 306.5], 0, [4.0, 5.5, 3.0]],
		[[314.0, 306.5], [307.4, 311.0], 0, [3.2, 5.0, 4.0, 2.5]],
	]
	var stubs := [Vector2(296.0, 326.0), Vector2(303.5, 332.0), Vector2(320.0, 333.0), Vector2(326.5, 321.5)]
	var idx := 0
	for r: Array in runs:
		var pa := Vector2(r[0][0], r[0][1])
		var pc := Vector2(r[1][0], r[1][1])
		var dir := (pc - pa).normalized()
		for s: Vector2 in stubs:
			if pa.distance_to(s) < 0.6:
				pa += dir * 1.3
			if pc.distance_to(s) < 0.6:
				pc -= dir * 1.3
		var la := b.from_map(pa.x, pa.y)
		var lc := b.from_map(pc.x, pc.y)
		var a2 := Vector2(la.x, la.z)
		var c2 := Vector2(lc.x, lc.z)
		_ruin_wall(b, stone, a2, c2, 2.2, _prof(r[3], a2.distance_to(c2)), [], idx * 7 + 1, true)
		idx += 1
	b.finish()


# =====================================================================================
# Forgotten Monastery (section 8)
# =====================================================================================

## N1 slender bell tower with the bell still hanging in its timber frame at the broken top.
static func _bell_tower(k) -> void:
	var b: BLD = k.begin("Monastery Bell Tower", 288.0, 100.0, 0, 5.5, 5.5)
	var stone := b.mat("stone")
	var ash := b.mat("ashlar")
	var wood := b.mat("wood")
	var void_ := b.mat("void")
	var t := 0.9
	b.plinth(b.m, b.mat("dark"), 0, 0, 5.5, 5.5, b.hi + 0.2, 0.3)
	var belfry := func(mid: float, sill: float) -> Array:
		return [[mid - 0.75, 0.9, sill, sill + 1.9, "lancet", void_], [mid + 0.75, 0.9, sill, sill + 1.9, "lancet", void_]]
	# south (road side, door, broken lowest so the bell shows)
	var south := [[2.75, 1.5, 0.0, 2.1, "arch", void_], [0.8, 0.3, 4.2, 4.9, "lancet", void_]]
	south.append_array(belfry.call(4.4, 14.6))
	_ruin_wall(b, stone, Vector2(-2.75, 2.3), Vector2(2.75, 2.3), t, _prof([15.0, 16.8, 15.4], 5.5), south, 1, false)
	var north := [[4.5, 0.3, 7.5, 8.2, "lancet", void_]]
	north.append_array(belfry.call(2.75, 14.6))
	_ruin_wall(b, stone, Vector2(2.75, -2.3), Vector2(-2.75, -2.3), t, _prof([20.0, 20.3, 19.3], 5.5), north, 2, false)
	var east := [[1.0, 0.3, 5.5, 6.2, "lancet", void_], [3.6, 0.3, 9.5, 10.2, "lancet", void_]]
	east.append_array(belfry.call(2.3, 14.6))
	_ruin_wall(b, stone, Vector2(2.3, 2.3), Vector2(2.3, -2.3), t, _prof([18.4, 19.2, 19.6], 4.6), east, 3, false)
	var west := [[3.6, 0.3, 3.0, 3.7, "lancet", void_], [1.0, 0.3, 11.0, 11.7, "lancet", void_]]
	west.append_array(belfry.call(2.3, 14.6))
	_ruin_wall(b, stone, Vector2(-2.3, -2.3), Vector2(-2.3, 2.3), t, _prof([19.5, 18.2, 17.4], 4.6), west, 4, false)
	for sx: float in [-1.0, 1.0]:
		for sz: float in [-1.0, 1.0]:
			_quoins(b, Vector2(sx * 2.75, sz * 2.75), -sx, -sz, 0.0, 14.0)
			_buttress(b, stone, sx * 2.75, sz * 1.9, Vector2(sx, 0), 0.8, 0.7, 11.0)
			_buttress(b, stone, sx * 1.9, sz * 2.75, Vector2(0, sz), 0.8, 0.7, 11.0)
	for y: float in [5.0, 10.0]:
		for s: float in [-1.0, 1.0]:
			b.d.box(ash, Vector3(0, y, s * 2.78), Vector3(5.6, 0.14, 0.14))
			b.d.box(ash, Vector3(s * 2.78, y, 0), Vector3(0.14, 0.14, 5.6))
	# door
	b.door(b.d, Vector3(0, b.ground(0, 2.4), 2.36), 1.5, 3.37, Basis.IDENTITY, true)
	# timber floors left in the shaft, and the bell frame at the top
	for fy: float in [7.0, 12.8]:
		for x: float in [-1.5, -0.5, 0.5, 1.5]:
			b.beam(b.d, wood, Vector3(x, fy, -2.4), Vector3(x, fy, 2.4), Vector2(0.24, 0.3))
	for sz: float in [-1.5, 1.5]:
		b.beam(b.m, wood, Vector3(-2.35, 16.4, sz), Vector3(2.35, 16.4, sz), Vector2(0.3, 0.3))
	for sx: float in [-1.2, 1.2]:
		for sz: float in [-1.5, 1.5]:
			b.beam(b.m, wood, Vector3(sx, 16.4, sz), Vector3(sx, 20.1, 0.0), Vector2(0.26, 0.26))
		b.beam(b.d, wood, Vector3(sx, 18.2, -0.8), Vector3(sx, 18.2, 0.8), Vector2(0.2, 0.2))
	b.beam(b.m, wood, Vector3(-1.7, 19.5, 0), Vector3(1.7, 19.5, 0), Vector2(0.34, 0.34))
	var bell := b.mat("lead")
	b.m.tube(bell, Vector3(0, 19.3, 0), Vector3(0, 17.7, 0), 0.2, 0.68, 10)
	b.d.tube(b.mat("iron"), Vector3(0, 17.8, 0), Vector3(0, 17.4, 0), 0.05, 0.05, 4)
	b.d.box(b.mat("iron"), Vector3(0, 19.7, 0), Vector3(1.4, 0.12, 0.12))
	for q in 7:
		var a := q * 0.9
		_moss(b, Vector3(sin(a) * 2.5, 15.2 + (q % 3) * 1.8, cos(a) * 2.5), 0.4, 0.3)
	_rubble(b, 0.0, 4.6, 1.8, 5, 0.6)
	_rubble(b, -3.9, -0.5, 1.6, 4, 0.6)
	b.keep_out(0, 0, 5.5, 5.5, 0.3)
	b.finish()


## N2 refectory: the tall west gable stands, the rest is knee to shoulder high.
static func _refectory(k) -> void:
	var b: BLD = k.begin("Monastery Refectory", 306.0, 89.0, 90, 7, 14)
	var stone := b.mat("stone")
	var ash := b.mat("ashlar")
	var yb := -0.6
	var eave := 8.5
	var gz := 6.6
	# Two lifts, so the door and the middle lancet (same position along the wall) do not
	# share one column of the hole cutter, which filled half the doorway.
	_wall_d(b, stone, Vector2(3.5, gz), Vector2(-3.5, gz), yb, 4.9, 0.8, [
		[3.5, 1.8, 0.0, 2.6, "arch", null]])
	_wall_d(b, stone, Vector2(3.5, gz), Vector2(-3.5, gz), 4.9, eave, 0.8, [
		[2.1, 0.8, 5.2, 6.0, "lancet", b.mat("void")],
		[3.5, 1.1, 5.2, 6.4, "lancet", b.mat("void")],
		[4.9, 0.8, 5.2, 6.0, "lancet", b.mat("void")]])
	b.arch_ring(b.d, ash, Vector3(0, 5.0, gz + 0.43), 4.4, 3.4, 0.25, 0.2, 11, Basis.IDENTITY, "arch")
	b.arch_ring(b.d, ash, Vector3(0, 2.6, gz + 0.43), 1.8, 1.5, 0.22, 0.2, 7, Basis.IDENTITY, "arch")
	b.d.box(ash, Vector3(0, 4.9, gz + 0.44), Vector3(7.0, 0.14, 0.14))
	# the standing gable: slices following the pitch, a few chipped
	var rng := b.rng
	var half := 3.5
	var rise := 4.5
	var slices := 10
	for i in slices:
		var x0 := -half + 2.0 * half * i / slices
		var x1 := -half + 2.0 * half * (i + 1) / slices
		var f0 := eave + rise * (1.0 - absf(x0) / half)
		var f1 := eave + rise * (1.0 - absf(x1) / half)
		if i == 4:
			f1 = eave + rise
		if i == 5:
			f0 = eave + rise
		var chip := 0.0
		if i in [1, 8]:
			chip = rng.randf_range(0.6, 1.1)
		if i in [4, 5]:
			chip = rng.randf_range(0.0, 0.3)
		f0 -= chip
		f1 -= chip
		var P := func(x: float, s: float, y: float) -> Vector3:
			return Vector3(x, y, gz + 0.4 * s)
		b.m.hexa(stone, [P.call(x0, -1.0, eave - 0.05), P.call(x1, -1.0, eave - 0.05), P.call(x1, 1.0, eave - 0.05), P.call(x0, 1.0, eave - 0.05),
			P.call(x0, -1.0, f0), P.call(x1, -1.0, f1), P.call(x1, 1.0, f1 - 0.1), P.call(x0, 1.0, f0 - 0.1)])
	for i in 7:
		var x := -3.0 + i * 1.0
		_moss(b, Vector3(x, eave + rise * (1.0 - absf(x) / half) + 0.0, gz), 0.35, 0.4)
	# broken bell-cote at the apex: one pier standing, the other snapped
	var ay := eave + rise
	b.d.box(ash, Vector3(0, ay + 0.25, gz), Vector3(1.5, 0.5, 0.7))
	b.d.box(ash, Vector3(-0.5, ay + 1.1, gz), Vector3(0.36, 1.2, 0.5))
	b.d.box(ash, Vector3(0.5, ay + 0.7, gz), Vector3(0.36, 0.4, 0.5), Basis(Vector3.BACK, 0.2))
	b.d.box(ash, Vector3(-0.2, ay + 1.8, gz), Vector3(0.9, 0.22, 0.5), Basis(Vector3.BACK, -0.14))
	b.m.box(stone, Vector3(0, eave + 1.6, gz - 0.55), Vector3(1.2, 3.2, 0.3), Basis.IDENTITY, 0.5)
	# side walls with broken lancets, east end almost gone
	var win := []
	for al: float in [2.0, 5.0, 8.0, 11.0]:
		win.append([al, 0.9, 2.4, 3.5, "lancet", b.mat("void")])
	_ruin_wall(b, stone, Vector2(3.1, 6.2), Vector2(3.1, -7.0), 0.8, _prof([5.2, 4.4, 3.0, 2.4, 4.6, 1.6], 13.2), win, 21, false)
	_ruin_wall(b, stone, Vector2(-3.1, -7.0), Vector2(-3.1, 6.2), 0.8, _prof([1.8, 3.8, 2.2, 4.8, 3.6, 5.0], 13.2), win, 22, false)
	_ruin_wall(b, stone, Vector2(-3.5, -6.6), Vector2(3.5, -6.6), 0.8, _prof([1.4, 0.2, 2.2], 7.0), [], 23, false)
	for q in 3:
		b.d.box(ash, Vector3(-2.5 + q * 2.5, 0.12, 0.0), Vector3(1.0, 0.1, 2.0))
	_rubble(b, 0.0, 0.5, 2.6, 10, 0.6, true)
	_rubble(b, 0.0, 8.2, 1.8, 5, 0.6)
	b.keep_out(0, 0, 7, 14, 0.2)
	b.finish()


## N3 chapter house: triple-arched entrance, benches round the wall, a piece of rib vault with candles.
static func _chapter_house(k) -> void:
	var b: BLD = k.begin("Monastery Chapter House", 312.5, 99.0, 90, 10, 7)
	var stone := b.mat("stone")
	var ash := b.mat("ashlar")
	var dark_glass := b.mat("glass_dark")
	var t := 0.8
	# Floor a little above the highest ground (it was 0.2 m below it, so the terrain broke
	# through the paving in a hard seam), arches measured from the floor, steps out west.
	var fl := b.hi + 0.06
	b.plinth(b.m, b.mat("dark"), 0, 0, 10, 7, fl, 0.25)
	# entrance wall (+Z = west): three pointed arches
	_ruin_wall(b, stone, Vector2(5.0, 3.1), Vector2(-5.0, 3.1), t, _prof([5.5, 7.0, 7.0, 6.0, 4.0], 10.0),
		[[5.0, 1.9, 0.0, 2.6, "arch", null], [2.9, 1.3, 0.0, 2.2, "arch", null], [7.1, 1.3, 0.0, 2.2, "arch", null]], 31, false, fl)
	var gw := b.ground(0.0, 4.6)
	if fl - gw > 0.1:
		b.steps(b.d, b.mat("ashlar"), Vector3(0, gw, 3.55 + maxf(0.8, (fl - gw) * 1.6)), Vector2(0, -1), fl - gw, maxf(0.8, (fl - gw) * 1.6), 5.6)
	# east wall: three lancets (dark glass)
	_ruin_wall(b, stone, Vector2(-5.0, -3.1), Vector2(5.0, -3.1), t, _prof([7.0, 7.0, 7.0, 6.0, 4.5], 10.0),
		[[2.0, 0.9, 2.3, 3.5, "lancet", dark_glass], [5.0, 1.0, 2.3, 3.7, "lancet", dark_glass], [8.0, 0.9, 2.3, 3.5, "lancet", dark_glass]], 32, false)
	_ruin_wall(b, stone, Vector2(4.6, -2.7), Vector2(4.6, 2.7), t, _prof([7.0, 6.2, 4.5], 5.4), [], 33, false)
	_ruin_wall(b, stone, Vector2(-4.6, 2.7), Vector2(-4.6, -2.7), t, _prof([5.0, 7.0, 7.0], 5.4), [], 34, false)
	for sx: float in [-1.0, 1.0]:
		for sz: float in [-1.0, 1.0]:
			_quoins(b, Vector2(sx * 5.0, sz * 3.5), -sx, -sz, 0.0, 5.0)
	# --- the part of the rib vault still standing over the east bay ---
	var spring := fl + 4.4
	var boss_h := fl + 5.9
	var zf := -2.7
	var zb := -0.4
	b.d.tube(ash, Vector3(0, fl - 0.3, zb), Vector3(0, spring, zb), 0.32, 0.3, 8)
	b.d.box(ash, Vector3(0, spring + 0.1, zb), Vector3(0.85, 0.22, 0.85))
	b.d.box(ash, Vector3(0, spring - 0.15, zf + 0.25), Vector3(0.55, 0.5, 0.5))
	for sx: float in [-1.0, 1.0]:
		b.d.box(ash, Vector3(sx * 4.0, (fl + spring) * 0.5, zb), Vector3(0.45, spring - fl, 0.5))
		b.d.box(ash, Vector3(sx * 4.0, spring + 0.1, zb), Vector3(0.7, 0.22, 0.75))
		b.d.box(ash, Vector3(sx * 4.0, (fl + spring) * 0.5, zf + 0.25), Vector3(0.45, spring - fl, 0.5))
	var bays := [[-4.0, 0.0], [0.0, 4.0]]
	var webs := [[0, 1, 3], [0]]
	for bi in 2:
		var xl: float = bays[bi][0]
		var xr: float = bays[bi][1]
		var cs := [Vector2(xl, zf), Vector2(xr, zf), Vector2(xr, zb), Vector2(xl, zb)]
		var centre := Vector2((xl + xr) * 0.5, (zf + zb) * 0.5)
		var boss := Vector3(centre.x, boss_h, centre.y)
		for c: Vector2 in cs:
			var prev := Vector3(c.x, spring, c.y)
			for q in 1 << 3:
				var tt := (q + 1) / 8.0
				var pxz := c.lerp(centre, tt)
				var cur := Vector3(pxz.x, spring + (boss_h - spring) * sin(tt * PI * 0.5), pxz.y)
				b.beam(b.d, ash, prev, cur, Vector2(0.24, 0.26))
				prev = cur
		b.d.box(ash, boss + Vector3(0, -0.08, 0), Vector3(0.4, 0.3, 0.4))
		for e in 4:
			var e0: Vector2 = cs[e]
			var e1: Vector2 = cs[(e + 1) % 4]
			var prev := Vector3(e0.x, spring, e0.y)
			var pts := [prev]
			for q in 8:
				var tt := (q + 1) / 8.0
				var pxz := e0.lerp(e1, tt)
				var cur := Vector3(pxz.x, spring + 1.0 * sin(tt * PI), pxz.y)
				pts.append(cur)
				b.beam(b.d, ash, prev, cur, Vector2(0.2, 0.22))
				prev = cur
			if e in webs[bi]:
				for q in 8:
					b.m.tri(b.mat("lime"), boss, pts[q], pts[q + 1], boss + Vector3(0, 3.0, 0))
					b.m.tri(b.mat("lime"), boss, pts[q], pts[q + 1], boss - Vector3(0, 3.0, 0))
	# benches round the walls, grave slabs in the floor, candles under the vault
	for seg: Array in [[-3.6, -0.4], [0.4, 3.6]]:
		var len: float = seg[1] - seg[0]
		b.d.box(ash, Vector3((seg[0] + seg[1]) * 0.5, fl + 0.25, zf + 0.3), Vector3(len, 0.5, 0.5))
	for sx: float in [-1.0, 1.0]:
		b.d.box(ash, Vector3(sx * 4.0, fl + 0.25, 1.0), Vector3(0.5, 0.5, 3.0))
	for q in 5:
		var gx := -3.0 + q * 1.5
		b.d.box(ash, Vector3(gx, fl + 0.03, 0.8 + (q % 2) * 0.6), Vector3(0.9, 0.08, 1.9), Basis(Vector3.UP, (q - 2) * 0.03))
	for q in 5:
		var cx := -2.5 + q * 0.16
		var ch := 0.25 + (q % 3) * 0.08
		b.d.tube(b.mat("lime"), Vector3(cx, fl + 0.5, zf + 0.3), Vector3(cx, fl + 0.5 + ch, zf + 0.3), 0.035, 0.035, 5)
		b.d.box(b.mat("fire"), Vector3(cx, fl + 0.55 + ch, zf + 0.3), Vector3(0.05, 0.09, 0.05))
	b.light(Vector3(-2.2, fl + 1.6, zf + 0.5), 1.8, 8.0)
	b.d.box(b.mat("glow_dim"), Vector3(1.8, fl + 0.62, zf + 0.3), Vector3(0.1, 0.1, 0.1))
	b.keep_out(0, 0, 10, 7, 0.2)
	b.finish()


## N4 cloister outline: low outer walls, arcade stubs round the garth, south entrance gap.
static func _cloister(k) -> void:
	var b: BLD = k.begin("Monastery Cloister", 300.75, 105.0, 0, 16.5, 12)
	var stone := b.mat("stone")
	var ash := b.mat("ashlar")
	var rng := b.rng
	# outer walls: south (with the entrance gap near x = -4.25), west, east (north part only)
	_ruin_wall(b, stone, Vector2(-8.25, 5.65), Vector2(-5.45, 5.65), 0.7, _prof([2.4, 3.2], 2.8), [], 41, false)
	# (ends well short of the chapter house: this wall runs along the line of its middle arch,
	# and its end used to stand 1.5 m in front of the arch, blocking the walk in)
	_ruin_wall(b, stone, Vector2(-3.05, 5.65), Vector2(4.5, 5.65), 0.7, _prof([1.8, 2.8, 1.2, 0.3, 2.2], 7.55), [], 42, false)
	_ruin_wall(b, stone, Vector2(-7.9, 5.3), Vector2(-7.9, -5.5), 0.7, _prof([3.0, 1.2, 2.6, 0.5, 2.0], 10.8), [[3.0, 0.9, 1.6, 2.6, "lancet", b.mat("void")]], 43, false)
	_ruin_wall(b, stone, Vector2(7.9, 0.8), Vector2(7.9, -5.0), 0.7, _prof([3.4, 2.0, 3.8, 1.0], 5.8), [], 44, false)
	# arcade: piers every 2 m of broken height, low sill wall between, capitals where they still stand
	var lines := [[Vector2(-5.5, -3.0), Vector2(5.5, -3.0)], [Vector2(5.5, 3.0), Vector2(-5.5, 3.0)],
		[Vector2(-5.5, 3.0), Vector2(-5.5, -3.0)], [Vector2(5.5, -3.0), Vector2(5.5, 3.0)]]
	for ln: Array in lines:
		var a: Vector2 = ln[0]
		var c: Vector2 = ln[1]
		var len := a.distance_to(c)
		var count := int(round(len / 2.2))
		var dir := (c - a) / len
		var yaw := -atan2(dir.y, dir.x)
		for i in count + 1:
			var p := a + dir * (len * i / count)
			var g := b.ground(p.x, p.y)
			var h := rng.randf_range(1.2, 4.3)
			if i == 0 or i == count:
				h = rng.randf_range(2.6, 4.3)
			b.m.box(ash, Vector3(p.x, g + h * 0.5 - 0.3, p.y), Vector3(0.55, h + 0.6, 0.55))
			b.solid(Vector3(p.x, g + h * 0.5, p.y), Vector3(0.6, h, 0.6))
			if h > 3.0:
				b.d.box(ash, Vector3(p.x, g + h + 0.08, p.y), Vector3(0.75, 0.2, 0.75))
				b.d.box(ash, Vector3(p.x + dir.x * 0.5, g + h - 0.3, p.y + dir.y * 0.5), Vector3(0.5, 0.45, 0.3), Basis(Vector3.UP, yaw))
			else:
				_moss(b, Vector3(p.x, g + h + 0.02, p.y), 0.35, 0.35)
			if i < count and rng.randf() < 0.75:
				var q := a + dir * (len * (i + 0.5) / count)
				var gq := b.ground(q.x, q.y)
				b.m.box(stone, Vector3(q.x, gq + 0.3, q.y), Vector3(len / count - 0.5, 1.0, 0.45), Basis(Vector3.UP, yaw))
				b.solid(Vector3(q.x, gq + 0.4, q.y), Vector3(len / count - 0.5, 0.9, 0.45), yaw)
	_rubble(b, -4.0, -1.0, 1.4, 4, 0.5)
	_rubble(b, 3.0, 1.0, 1.4, 4, 0.5)
	b.keep_out(0, 0.9, 17.0, 10.2, 0.0)
	b.finish()
