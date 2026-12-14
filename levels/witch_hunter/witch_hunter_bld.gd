extends RefCounted
## One building of the witch-hunter zone while it is being made (witch_hunter_buildings.gd
## hands these out with `begin()`). Everything is drawn in the building's own frame:
##   origin = footprint centre, at the LOWEST ground under the footprint (y = 0 there),
##   +Z = the front (the side that faces the yaw direction), +X = the building's right
##   when you look at its front from outside... (precisely: local +X is map east at yaw 0).
## Two mesh builders: `m` (main masses, drawn far away, casts shadows) and `d` (small
## detail, drawn only near). Call `finish()` once at the end.
## Godot draws the clockwise side: MB.tri() turns every triangle to face away from the
## `inside` point you give, so always pass a point inside the solid.

const KIT := preload("res://levels/witch_hunter/witch_hunter_kit.gd")

var name: String
var kit: RefCounted          # the Buildings object (materials, nature, lights)
var at: Transform3D          # local -> world
var m := KIT.MB.new()        # main masses (far)
var d := KIT.MB.new()        # detail (near only)
var hi := 0.0                # highest ground under the footprint, above the lowest
var w := 0.0
var depth := 0.0
var far := 420.0             # draw distance of `m`
var near := 120.0            # draw distance of `d`
var rng := RandomNumberGenerator.new()
var _shapes := []            # [Transform3D local, Vector3 size]


# --- Where things are -----------------------------------------------------------

## Ground height (relative to this building's y = 0) under a local point.
func ground(lx: float, lz: float) -> float:
	var p := at * Vector3(lx, 0, lz)
	return kit.zone().height_at(p.x, p.z) - at.origin.y


## Lowest / highest ground under a local rectangle (centre cx, cz; size sx, sz).
func low(cx: float, cz: float, sx: float, sz: float) -> float:
	var best := INF
	for i in 5:
		for j in 5:
			best = minf(best, ground(cx + sx * (i / 4.0 - 0.5), cz + sz * (j / 4.0 - 0.5)))
	return best


func high(cx: float, cz: float, sx: float, sz: float) -> float:
	var best := -INF
	for i in 5:
		for j in 5:
			best = maxf(best, ground(cx + sx * (i / 4.0 - 0.5), cz + sz * (j / 4.0 - 0.5)))
	return best


## Local point -> map metres (x east, y north), e.g. to compare with road points.
func to_map(local: Vector3) -> Vector2:
	var p := at * local
	return Vector2(p.x + 180.0, 180.0 - p.z)


## Map metres -> local point at this building's y = 0.
func from_map(x: float, y: float) -> Vector3:
	var p := at.affine_inverse() * Vector3(x - 180.0, at.origin.y, 180.0 - y)
	return Vector3(p.x, 0.0, p.z)


# --- Materials --------------------------------------------------------------------
## Names: stone, dark (dark stone), ashlar (pale dressed stone), rock, iron, wood (near-black
## timber), plank, plaster (ochre daub), lime (pale limewash), thatch, shingle, slate, tile,
## lead, moss, void (black, unlit: doorways, holes), glow (warm window), glow_dim,
## glass_red, glass_violet, glass_amber, glass_blue (stained glass), witch (green glow, rare),
## door (weathered boards for door leaves),
## fire (bright flame), cloth_red, cloth_dark, canvas.
func mat(id: String) -> Material:
	return kit.material(id)


# --- Collision, footprint, lights ---------------------------------------------------

## A solid box (local centre and size, turned `yaw` radians about local up).
func solid(centre: Vector3, size: Vector3, yaw := 0.0) -> void:
	_shapes.append([Transform3D(Basis(Vector3.UP, yaw), centre), size])


## A solid box turned by any basis (ramps for stairs: tilt it).
func solid_basis(centre: Vector3, size: Vector3, basis: Basis) -> void:
	_shapes.append([Transform3D(basis.orthonormalized(), centre), size])


## Keep dressing props, trees and plants out of this local rectangle (+ margin).
func keep_out(cx: float, cz: float, sx: float, sz: float, margin := 0.6) -> void:
	kit.add_keep_out(at * Transform3D(Basis.IDENTITY, Vector3(cx, 0, cz)), sx * 0.5 + margin, sz * 0.5 + margin)


## A real warm light (budgeted: only the nearest few are switched on).
func light(local: Vector3, energy := 1.6, range_ := 7.0, color := Color(1.0, 0.60, 0.24)) -> OmniLight3D:
	return kit.add_light(at * local, energy, range_, color)


# --- Shapes -----------------------------------------------------------------------

## A box between two points (a beam, post, brace, rafter). `size` = (width, height) across it.
func beam(mb: KIT.MB, mat_: Material, a: Vector3, b: Vector3, size := Vector2(0.22, 0.22)) -> void:
	var dir := b - a
	var length := dir.length()
	if length < 0.001:
		return
	var z := dir / length
	var up := Vector3.UP if absf(z.y) < 0.95 else Vector3.RIGHT
	var x := up.cross(z).normalized()
	var y := z.cross(x)
	mb.box(mat_, (a + b) * 0.5, Vector3(size.x, size.y, length), Basis(x, y, z))


## Straight wall from a to b (local x,z), y0..y1, thickness t, centred on the line, with
## openings. holes: [[along, width, sill, spring, style, pane]] where `along` is the
## opening centre measured from a, `sill` its bottom, `spring` where the head starts,
## style "flat" | "arch" (pointed, rises 0.85 x width) | "lancet" (pointed, 1.2 x width) |
## "round"; pane: a material drawn in the middle of the opening (glow, void, glass...) or null.
## collide: add collision boxes for the solid parts.
func wall(mb: KIT.MB, mat_: Material, a: Vector2, b: Vector2, y0: float, y1: float, t: float, holes := [], collide := true) -> void:
	var length := a.distance_to(b)
	if length < 0.01:
		return
	var dir := (b - a) / length
	var n := Vector2(-dir.y, dir.x) * t * 0.5
	var pt := func(u: float, y: float, s: float) -> Vector3:
		var p := a + dir * u + n * s
		return Vector3(p.x, y, p.y)
	var piece := func(u0: float, u1: float, yb0: float, yb1: float, yt: float) -> void:
		if u1 - u0 < 0.005 or yt - minf(yb0, yb1) < 0.005:
			return
		mb.hexa(mat_, [pt.call(u0, yb0, -1.0), pt.call(u1, yb1, -1.0), pt.call(u1, yb1, 1.0), pt.call(u0, yb0, 1.0),
			pt.call(u0, yt, -1.0), pt.call(u1, yt, -1.0), pt.call(u1, yt, 1.0), pt.call(u0, yt, 1.0)])
	var sorted := holes.duplicate()
	sorted.sort_custom(func(p: Array, q: Array) -> bool: return p[0] < q[0])
	var cursor := 0.0
	var yaw := -atan2(dir.y, dir.x)
	var prev_end := -INF
	for h: Array in sorted:
		var hw0: float = h[1]
		if h[0] - hw0 * 0.5 < prev_end - 0.01:
			kit.hole_overlaps.append("%s: holes at %.2f overlap along the wall" % [name, h[0]])
		prev_end = maxf(prev_end, h[0] + hw0 * 0.5)
		var pane0: Variant = h[5] if h.size() > 5 else null
		if collide and pane0 == null and hw0 >= 0.75 and float(h[3]) - float(h[2]) >= 1.8:
			var c2: Vector2 = a + dir * float(h[0])
			var nrm := Vector3(-dir.y, 0, dir.x)
			kit.doorways.append([name, at * Vector3(c2.x, float(h[2]), c2.y), (at.basis * nrm).normalized(), hw0])
	for h: Array in sorted:
		var hw: float = h[1]
		var u0: float = clampf(h[0] - hw * 0.5, 0.0, length)
		var u1: float = clampf(h[0] + hw * 0.5, 0.0, length)
		var sill: float = h[2]
		var spring: float = h[3]
		var style: String = h[4] if h.size() > 4 else "flat"
		var pane: Material = h[5] if h.size() > 5 else null
		piece.call(cursor, u0, y0, y0, y1)
		if collide and u0 - cursor > 0.05:
			_wall_box(a, dir, cursor, u0, y0, y1, t, yaw)
		if sill > y0:
			piece.call(u0, u1, y0, y0, sill)
			if collide:
				_wall_box(a, dir, u0, u1, y0, sill, t, yaw)
		var steps := 1 if style == "flat" else 8
		var rise := 0.0
		match style:
			"arch": rise = hw * 0.85
			"lancet": rise = hw * 1.2
			"round": rise = hw * 0.5
		for k in steps:
			var s0 := float(k) / steps
			var s1 := float(k + 1) / steps
			var c0 := spring + rise * _head(style, s0)
			var c1 := spring + rise * _head(style, s1)
			piece.call(lerpf(u0, u1, s0), lerpf(u0, u1, s1), c0, c1, y1)
		if collide and spring < y1:
			_wall_box(a, dir, u0, u1, spring, y1, t, yaw)
		if pane:
			for k in steps:
				var s0 := float(k) / steps
				var s1 := float(k + 1) / steps
				var q0: Vector3 = pt.call(lerpf(u0, u1, s0), sill, 0.0)
				var q1: Vector3 = pt.call(lerpf(u0, u1, s1), sill, 0.0)
				var r0: Vector3 = pt.call(lerpf(u0, u1, s0), spring + rise * _head(style, s0), 0.0)
				var r1: Vector3 = pt.call(lerpf(u0, u1, s1), spring + rise * _head(style, s1), 0.0)
				# Both faces, so it reads from inside and out.
				for s: float in [-1.0, 1.0]:
					var off := Vector3(n.x, 0, n.y) * 0.02 * s
					var c := (q0 + r1) * 0.5 + off - Vector3(n.x, 0, n.y) * 5.0 * s
					mb.quad(pane, q0 + off, q1 + off, r1 + off, r0 + off, c)
		cursor = u1
	piece.call(cursor, length, y0, y0, y1)
	if collide and length - cursor > 0.05:
		_wall_box(a, dir, cursor, length, y0, y1, t, yaw)


func _head(style: String, s: float) -> float:
	match style:
		"flat":
			return 0.0
		"round":
			return sqrt(maxf(0.0, 1.0 - pow(s * 2.0 - 1.0, 2.0)))
		_:
			# Two-centred (equilateral) pointed arch, normalised to 1 at the apex.
			var x := s if s <= 0.5 else 1.0 - s
			return sqrt(maxf(0.0, 1.0 - pow(1.0 - x, 2.0))) / 0.8660254


func _wall_box(a: Vector2, dir: Vector2, u0: float, u1: float, y0: float, y1: float, t: float, yaw: float) -> void:
	var mid := a + dir * (u0 + u1) * 0.5
	solid(Vector3(mid.x, (y0 + y1) * 0.5, mid.y), Vector3(u1 - u0, y1 - y0, maxf(t, 0.3)), yaw)


## A closed loop of walls through local points (x,z), e.g. a rectangle.
func walls_loop(mb: KIT.MB, mat_: Material, points: Array, y0: float, y1: float, t: float) -> void:
	for i in points.size():
		wall(mb, mat_, points[i], points[(i + 1) % points.size()], y0, y1, t)


## A pointed or round arch ring of voussoirs (wedge stones) in the plane x/y at depth z.
## centre: middle of the springing line; width: opening; rise: apex height above it.
func arch_ring(mb: KIT.MB, mat_: Material, centre: Vector3, width: float, rise: float, band := 0.35, deep := 0.5, stones := 9, basis := Basis.IDENTITY, style := "arch") -> void:
	for k in stones:
		var s0 := float(k) / stones
		var s1 := float(k + 1) / stones
		var p0 := Vector3(-width * 0.5 + width * s0, rise * _head(style, s0), 0)
		var p1 := Vector3(-width * 0.5 + width * s1, rise * _head(style, s1), 0)
		var t := (p1 - p0).normalized()
		var out := Vector3(-t.y, t.x, 0)
		if out.y < 0.0 and absf(out.x) < 0.01:
			out = -out
		# outward = away from the opening's middle
		var mid := (p0 + p1) * 0.5
		if out.dot(mid - Vector3(0, -rise, 0)) < 0.0:
			out = -out
		var o0 := p0 + out * band
		var o1 := p1 + out * band
		var z := Vector3(0, 0, deep * 0.5)
		var pts := [p0 - z, p1 - z, o1 - z, o0 - z, p0 + z, p1 + z, o1 + z, o0 + z]
		var placed := []
		for p: Vector3 in pts:
			placed.append(centre + basis * p)
		# hexa wants bottom ring then top ring: use the two faces (front/back) as the rings.
		mb.hexa(mat_, placed)


## Gable roof over a rectangle: ridge along local x. centre = middle at eave height.
## w: length along the ridge, dd: width across (wall to wall), rise: ridge above eaves,
## over: eave overhang, end_over: overhang past the gables, thick: slab thickness.
## hip: 0 = gables, 1 = full hip (fraction of the half-width the ends are pulled in).
func roof(mb: KIT.MB, mat_: Material, centre: Vector3, w_: float, dd: float, rise: float, over := 0.45, end_over := 0.35, thick := 0.18, hip := 0.0, basis := Basis.IDENTITY) -> void:
	var hx := w_ * 0.5 + end_over
	var hz := dd * 0.5 + over
	var slope := rise / (dd * 0.5)
	var drop := over * slope
	var e := -drop  # eave line height (relative to centre) after the overhang
	var top := rise
	var ridge_x := maxf(0.0, hx - hz * hip)
	var c := centre
	var P := func(x: float, y: float, z: float) -> Vector3: return c + basis * Vector3(x, y, z)
	var inner := c + basis * Vector3(0, rise * 0.3, 0)
	for k: float in [0.0, 1.0]:
		var dy := -thick * k
		var inside := inner if k == 0.0 else c + basis * Vector3(0, rise * 2.0, 0)
		var r0: Vector3 = P.call(-ridge_x, top + dy, 0)
		var r1: Vector3 = P.call(ridge_x, top + dy, 0)
		for s: float in [-1.0, 1.0]:
			mb.quad(mat_, P.call(-hx, e + dy, s * hz), P.call(hx, e + dy, s * hz), r1, r0, inside)
		if hip > 0.0:
			for s: float in [-1.0, 1.0]:
				var r: Vector3 = r1 if s > 0.0 else r0
				mb.tri(mat_, P.call(s * hx, e + dy, -hz), P.call(s * hx, e + dy, hz), r, inside)
	# Edges of the slab so it has thickness from below/side.
	for s: float in [-1.0, 1.0]:
		mb.quad(mat_, P.call(-hx, e, s * hz), P.call(hx, e, s * hz), P.call(hx, e - thick, s * hz), P.call(-hx, e - thick, s * hz), c + basis * Vector3(0, e, 0))
	if hip == 0.0:
		for s: float in [-1.0, 1.0]:
			for side: float in [-1.0, 1.0]:
				mb.quad(mat_, P.call(s * hx, e, side * hz), P.call(s * hx, top, 0), P.call(s * hx, top - thick, 0), P.call(s * hx, e - thick, side * hz), c + basis * Vector3(0, rise * 0.4, 0))


## A triangular gable wall on top of a wall line a->b (local x,z) at height y, apex rise.
func gable(mb: KIT.MB, mat_: Material, a: Vector2, b: Vector2, y: float, rise: float, t: float) -> void:
	var dir := (b - a).normalized()
	var n := Vector2(-dir.y, dir.x) * t * 0.5
	var mid := (a + b) * 0.5
	var p := []
	for s: float in [-1.0, 1.0]:
		var o := n * s
		p.append([Vector3(a.x + o.x, y, a.y + o.y), Vector3(b.x + o.x, y, b.y + o.y), Vector3(mid.x + o.x, y + rise, mid.y + o.y)])
	var inside := Vector3(mid.x, y + rise * 0.3, mid.y)
	for s in 2:
		mb.tri(mat_, p[s][0], p[s][1], p[s][2], inside + Vector3(n.x, 0, n.y) * (-1.0 if s else 1.0) * 3.0)
	for i in 3:
		var j := (i + 1) % 3
		mb.quad(mat_, p[0][i], p[0][j], p[1][j], p[1][i], inside)


## A cone or pyramid (spire, turret cap). sides 4 = pyramid; turn in radians.
func spire(mb: KIT.MB, mat_: Material, base: Vector3, radius: float, height: float, sides := 8, turn := 0.0) -> void:
	var tip := base + Vector3(0, height, 0)
	var inside := base + Vector3(0, height * 0.25, 0)
	for i in sides:
		var a0 := turn + TAU * i / sides
		var a1 := turn + TAU * (i + 1) / sides
		var p0 := base + Vector3(cos(a0), 0, sin(a0)) * radius
		var p1 := base + Vector3(cos(a1), 0, sin(a1)) * radius
		mb.tri(mat_, p0, p1, tip, inside)
		mb.tri(mat_, p0, p1, base, inside + Vector3(0, 1, 0))


## A prism with an n-sided (round-ish) plan: tower shafts, turrets, stair drums.
func drum(mb: KIT.MB, mat_: Material, base: Vector3, radius: float, height: float, sides := 12, top_radius := -1.0, turn := 0.0) -> void:
	var rt := radius if top_radius < 0.0 else top_radius
	var inside := base + Vector3(0, height * 0.5, 0)
	for i in sides:
		var a0 := turn + TAU * i / sides
		var a1 := turn + TAU * (i + 1) / sides
		var c0 := Vector3(cos(a0), 0, sin(a0))
		var c1 := Vector3(cos(a1), 0, sin(a1))
		mb.quad(mat_, base + c0 * radius, base + c1 * radius, base + c1 * rt + Vector3(0, height, 0), base + c0 * rt + Vector3(0, height, 0), inside)
		mb.tri(mat_, base + Vector3(0, height, 0), base + c0 * rt + Vector3(0, height, 0), base + c1 * rt + Vector3(0, height, 0), inside)
		mb.tri(mat_, base, base + c0 * radius, base + c1 * radius, inside)


## Merlons along a wall top from a to b (local x,z) standing on height y.
func battlements(mb: KIT.MB, mat_: Material, a: Vector2, b: Vector2, y: float, t: float, merlon := 0.9, gap := 0.6, h := 0.95) -> void:
	var length := a.distance_to(b)
	var dir := (b - a) / maxf(length, 0.001)
	var yaw := -atan2(dir.y, dir.x)
	var count := maxi(1, int((length + gap) / (merlon + gap)))
	var used := count * merlon + (count - 1) * gap
	var start := (length - used) * 0.5
	for i in count:
		var u := start + i * (merlon + gap) + merlon * 0.5
		var p := a + dir * u
		mb.box(mat_, Vector3(p.x, y + h * 0.5, p.y), Vector3(merlon, h, t), Basis(Vector3.UP, yaw))


## A straight flight of steps (local), from `foot` (bottom front middle) going along
## local direction `toward` (x,z unit), `rise` total up, `run` total along, `width` wide.
## Adds a smooth ramp collider so the player walks up it.
func steps(mb: KIT.MB, mat_: Material, foot: Vector3, toward: Vector2, rise: float, run: float, width: float, count := -1) -> void:
	var n := count if count > 0 else maxi(2, int(rise / 0.22))
	var dir := Vector3(toward.x, 0, toward.y).normalized()
	var yaw := atan2(dir.x, dir.z)
	var basis := Basis(Vector3.UP, yaw)
	for i in n:
		var h := rise * (i + 1) / n
		var along := run * (i + 0.5) / n
		var p := foot + dir * along
		mb.box(mat_, Vector3(p.x, foot.y + h * 0.5 - 0.15, p.z), Vector3(width, h + 0.3, run / n + 0.02), basis)
	# The ramp collider is never steeper than 38 deg (the player climbs up to 45): on short
	# steep flights it starts further out and its foot sinks into the ground.
	var crun := maxf(run, rise / tan(deg_to_rad(38.0)))
	var slope := atan2(rise, crun)
	var length := sqrt(rise * rise + crun * crun)
	var mid := foot + dir * (run - crun * 0.5) + Vector3(0, rise * 0.5 - 0.12, 0)
	solid_basis(mid, Vector3(width, 0.24, length), basis * Basis(Vector3.RIGHT, -slope))


## A stone plinth / skirt under a rectangle, from `top` down to below the lowest ground,
## so the building never floats on a slope. batter: how much wider the foot is.
func plinth(mb: KIT.MB, mat_: Material, cx: float, cz: float, sx: float, sz: float, top: float, batter := 0.25, collide := true) -> void:
	var bottom := low(cx, cz, sx, sz) - 0.6
	var h := top - bottom
	if h <= 0.01:
		return
	var k := sx / (sx + batter * 2.0)
	mb.box(mat_, Vector3(cx, bottom + h * 0.5, cz), Vector3(sx + batter * 2.0, h, sz + batter * 2.0), Basis.IDENTITY, maxf(k, (sz) / (sz + batter * 2.0)))
	if collide:
		solid(Vector3(cx, bottom + h * 0.5, cz), Vector3(sx + batter, h, sz + batter))


## Timber framing laid on a wall face from a to b (local x,z) between y0 and y1,
## `out` metres in front of the wall line on the side `side` (+1 = left normal of a->b).
## style: "square" (posts + rail + curved-ish braces), "close" (close studding),
## "cross" (St Andrew's crosses), "plain" (posts and rails only).
func frame(mb: KIT.MB, mat_: Material, a: Vector2, b: Vector2, y0: float, y1: float, out: float, side := 1.0, style := "square", post := 0.2) -> void:
	var length := a.distance_to(b)
	var dir := (b - a) / maxf(length, 0.001)
	var nrm := Vector2(-dir.y, dir.x) * side * out
	var P := func(u: float, y: float) -> Vector3:
		var p := a + dir * u + nrm
		return Vector3(p.x, y, p.y)
	var sz := Vector2(post, 0.12)
	# Sole plate, wall plate, mid rail.
	for y: float in [y0 + post * 0.5, y1 - post * 0.5]:
		beam(mb, mat_, P.call(0.0, y), P.call(length, y), Vector2(0.12, post))
	var mid := (y0 + y1) * 0.5
	if style != "close":
		beam(mb, mat_, P.call(0.0, mid), P.call(length, mid), Vector2(0.12, post * 0.8))
	var spacing := 0.55 if style == "close" else 1.6
	var bays := maxi(1, int(round(length / spacing)))
	for i in bays + 1:
		var u := length * i / bays
		beam(mb, mat_, P.call(u, y0), P.call(u, y1), sz if (i == 0 or i == bays or style != "close") else Vector2(post * 0.7, 0.1))
	if style == "square" or style == "cross":
		for i in bays:
			var u0 := length * i / bays
			var u1 := length * (i + 1) / bays
			if style == "cross":
				beam(mb, mat_, P.call(u0, y0), P.call(u1, mid), Vector2(0.15, 0.1))
				beam(mb, mat_, P.call(u1, y0), P.call(u0, mid), Vector2(0.15, 0.1))
				beam(mb, mat_, P.call(u0, mid), P.call(u1, y1), Vector2(0.15, 0.1))
				beam(mb, mat_, P.call(u1, mid), P.call(u0, y1), Vector2(0.15, 0.1))
			elif i % 2 == 0:
				beam(mb, mat_, P.call(u0, mid - (mid - y0) * 0.85), P.call(lerpf(u0, u1, 0.6), mid), Vector2(0.15, 0.1))
			else:
				beam(mb, mat_, P.call(u1, mid - (mid - y0) * 0.85), P.call(lerpf(u1, u0, 0.6), mid), Vector2(0.15, 0.1))


## A plank door with iron straps and a ring, standing in the plane at local z = `z`
## (facing +Z unless `basis` turns it). centre = bottom middle.
func door(mb: KIT.MB, centre: Vector3, width: float, height: float, basis := Basis.IDENTITY, arched := true) -> void:
	var wood: Material = mat("door")
	var iron: Material = mat("iron")
	var boards := maxi(3, int(width / 0.22))
	for i in boards:
		var x := -width * 0.5 + width * (i + 0.5) / boards
		var top := height
		if arched:
			var s := float(i + 0.5) / boards
			top = height - width * 0.85 + width * 0.85 * _head("arch", s)
		mb.box(wood, centre + basis * Vector3(x, top * 0.5, 0), Vector3(width / boards - 0.015, top, 0.09), basis)
	for y: float in [0.35, height * 0.5, height - width * 0.6]:
		mb.box(iron, centre + basis * Vector3(0, y, 0.06), Vector3(width * 0.92, 0.07, 0.03), basis)
	mb.tube(iron, centre + basis * Vector3(width * 0.25, height * 0.45, 0.09), centre + basis * Vector3(width * 0.25, height * 0.45 - 0.01, 0.12), 0.09, 0.09, 6)


## A small lit lantern (iron cage + glowing core). Adds a real light when `real` is true.
func lantern(mb: KIT.MB, p: Vector3, real := false, energy := 1.4, range_ := 6.0) -> void:
	var iron: Material = mat("iron")
	mb.box(mat("glow"), p, Vector3(0.2, 0.28, 0.2))
	mb.box(iron, p + Vector3(0, 0.19, 0), Vector3(0.3, 0.06, 0.3), Basis.IDENTITY, 0.5)
	mb.box(iron, p - Vector3(0, 0.17, 0), Vector3(0.26, 0.05, 0.26))
	for cx: float in [-0.12, 0.12]:
		for cz: float in [-0.12, 0.12]:
			mb.box(iron, p + Vector3(cx, 0, cz), Vector3(0.025, 0.34, 0.025))
	if real:
		light(p, energy, range_)


# --- Done ---------------------------------------------------------------------------

func finish() -> void:
	kit.finish(self)


func shapes() -> Array:
	return _shapes
