extends RefCounted
## Everything the chests' craftsman made besides the chests (owner, 2026-12-25: "as if same craftsman did them"):
## doors, gate frames, tables, benches, chairs, beds, racks, shelves, barrels and crates. It uses the chests' own oak
## and iron (chest_models.gd class Oak), and the same hand shows in every piece:
##   - thick oak boards held between heavier uprights, pegged, never bare slabs
##   - straps that end in a pair of curled ram's horns, held by square nails
##   - iron angles on the corners, drop rings for handles, a lock plate with a keyhole
##   - six-petal roses cut into the oak
## Every function returns one merged mesh, front at +Z. The floor is at y = 0 unless it says otherwise.

const CH := preload("res://game/world/chest_models.gd")
## What the ironwork is added to: the Gullet's own batches or class Oak, which grows out of them.
const Batch := preload("res://game/world/gullet_timbers.gd").Batch
const IRON := CH.IRON
const HI := CH.IRON_HI
## Iron left out in the rain for years: chest_iron.gdshader turns it brown with rust all over (red above blue).
const RUSTED := Color(0.26, 0.16, 0.09)
const OAK := CH.OAK
const DARK := CH.OAK_DARK

static var _cache := {}


## A mesh built once per key and shared: made("table", table, [size, h]).
static func made(what: String, builder: Callable, args: Array) -> ArrayMesh:
	var key := what + str(args)
	if not _cache.has(key):
		_cache[key] = builder.callv(args)
	return _cache[key]


## A finished piece as a node, not drawn beyond `far` meters (0 = always drawn).
static func node(mesh: Mesh, xf: Transform3D, far := 60.0) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.name = "Craft"
	mi.mesh = mesh
	mi.transform = xf
	mi.visibility_range_end = far
	mi.visibility_range_end_margin = far * 0.08
	return mi


static func _new(seed_: int, floor_y := 0.0) -> CH.Oak:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_
	return CH.Oak.new(rng, floor_y)


static func _tone(b: CH.Oak, dark := false) -> Color:
	return (DARK if dark else OAK) * b.rng.randf_range(0.86, 1.0)


static func wood(b: CH.Oak, c: Vector3, size: Vector3, rot := Basis.IDENTITY, dark := false) -> void:
	b.box(&"wood", c, size, _tone(b, dark), rot, 0.1)


static func iron(b: Batch, c: Vector3, size: Vector3, rot := Basis.IDENTITY, col := IRON) -> void:
	b.box(&"iron", c, size, col, rot, 0.0)


# ---- the ironwork ------------------------------------------------------------------------------

## A big square nail head, turned on its corner, on a face with outward normal n.
static func nail(b: Batch, p: Vector3, n: Vector3, s := 0.03) -> void:
	var v := Vector3.UP if absf(n.y) < 0.9 else Vector3.FORWARD
	var x := v.cross(n).normalized()
	var rot := Basis(x, n.cross(x), n) * Basis(Vector3.BACK, PI * 0.25)
	iron(b, p + n * s * 0.12, Vector3(s, s, s * 0.3), rot, HI)
	iron(b, p + n * s * 0.36, Vector3(s, s, s * 0.3) * Vector3(0.62, 0.62, 1.0), rot, HI * 1.3)


static func _bar(b: Batch, p: Vector3, q: Vector3, n: Vector3, w: float, d: float) -> void:
	var len := p.distance_to(q)
	if len < 0.0005:
		return
	var x := (q - p) / len
	iron(b, (p + q) * 0.5, Vector3(len + w * 0.35, w, d), Basis(x, n.cross(x), n))


## A curl of iron from angle a0 round c, shrinking to 35 percent and thinning toward its tip.
static func _curl(b: Batch, c: Vector3, u: Vector3, v: Vector3, r: float, a0: float, sweep: float, w: float, d: float, n: Vector3) -> void:
	var segs := 10
	var prev := c + (u * cos(a0) + v * sin(a0)) * r
	for i in range(1, segs + 1):
		var f := float(i) / segs
		var a := a0 + sweep * f
		var p := c + (u * cos(a) + v * sin(a)) * r * (1.0 - 0.65 * f)
		_bar(b, prev, p, n, w * (1.0 - 0.45 * f), d)
		prev = p


## The pair of ram's horns at a strap's end; `w` is the way the strap runs.
static func horns(b: Batch, end: Vector3, w: Vector3, n: Vector3, r: float, d := 0.01) -> void:
	var u := w.cross(n).normalized()
	_curl(b, end + u * r, u, w, r, PI, -PI * 1.6, r * 0.42, d, n)
	_curl(b, end - u * r, u, w, r, 0.0, PI * 1.6, r * 0.42, d, n)


## A nailed strap on a face with normal n, from p along `dir`, ending in ram's horns.
static func strap(b: Batch, p: Vector3, dir: Vector3, n: Vector3, length: float, w: float, horn := 1.0) -> void:
	var d := clampf(w * 0.16, 0.007, 0.016)
	var o := n * d * 0.5
	iron(b, p + dir * length * 0.5 + o, Vector3(length, w, d), Basis(dir, n.cross(dir), n))
	var count := maxi(2, int(length / (w * 3.2)))
	for k in count:
		nail(b, p + dir * length * (k + 0.5) / count + n * d, n, w * 0.52)
	if horn > 0.0:
		horns(b, p + dir * length + o, dir, n, w * 0.9 * horn, d)


## The great crescent of a church-door hinge: two arms curling away above and below the strap, close to the hinge.
static func crescent(b: Batch, p: Vector3, dir: Vector3, n: Vector3, r: float, w: float) -> void:
	var d := clampf(w * 0.16, 0.007, 0.016)
	for s: float in [-1.0, 1.0]:
		var v: Vector3 = n.cross(dir) * s
		var c := p + v * r + n * d * 0.5
		var prev := c - v * r
		for k in range(1, 8):
			var a := -PI * 0.5 + PI * 0.72 * k / 7.0
			var q := c + (dir * cos(a) + v * sin(a)) * r
			_bar(b, prev, q, n, w * (0.85 - 0.04 * k), d)
			if k == 3 or k == 6:
				nail(b, q + n * d * 0.5, n, w * 0.46)
			prev = q
		var ae := -PI * 0.5 + PI * 0.72
		var tip := c + (dir * cos(ae) + v * sin(ae)) * r
		var along := (-dir * sin(ae) + v * cos(ae)).normalized()
		horns(b, tip, along, n, w * 0.6, d)


## An iron angle nailed over a corner at p, its two arms running along a and c on a face with normal n.
static func angle(b: Batch, p: Vector3, a: Vector3, c: Vector3, n: Vector3, arm: float, w: float) -> void:
	for dir: Vector3 in [a, c]:
		var other: Vector3 = c if dir == a else a
		var o := p + other * w * 0.5
		iron(b, o + dir * arm * 0.5 + n * 0.004, Vector3(arm, w, 0.008), Basis(dir, n.cross(dir), n))
		nail(b, o + dir * arm * 0.82 + n * 0.008, n, w * 0.36)
	nail(b, p + (a + c) * w * 0.5 + n * 0.008, n, w * 0.42)


## A drop ring hanging from a round nailed plate.
static func ring(b: Batch, p: Vector3, n: Vector3, r: float) -> void:
	var u := Vector3.UP.cross(n).normalized()
	for k in 2:
		iron(b, p + n * 0.006, Vector3(r * 1.1, r * 1.1, 0.012), Basis(u, Vector3.UP, n) * Basis(Vector3.BACK, PI * 0.25 * k))
	iron(b, p + n * 0.03, Vector3(r * 0.3, r * 0.42, 0.05), Basis(u, Vector3.UP, n), HI)
	var c := p + n * 0.045 - Vector3.UP * r
	var prev := c + u * r
	for i in range(1, 13):
		var a := TAU * i / 12.0
		var q := c + (u * cos(a) + Vector3.UP * sin(a)) * r
		_bar(b, prev, q, n, r * 0.2, r * 0.2)
		prev = q


static func lock_plate(b: CH.Oak, c: Vector3, n: Vector3, s: float) -> void:
	var rot := Basis(Vector3.UP.cross(n).normalized(), Vector3.UP, n)
	var black := Color(0.03, 0.03, 0.03)
	iron(b, c + n * 0.006, Vector3(s, s * 1.2, 0.012), rot)
	iron(b, c + n * 0.013, Vector3(s * 0.13, s * 0.36, 0.004), rot, black)
	iron(b, c + n * 0.013 + Vector3.UP * s * 0.14, Vector3(s * 0.22, s * 0.22, 0.004), rot, black)
	for sx: float in [-1.0, 1.0]:
		for sy: float in [-1.0, 1.0]:
			nail(b, c + rot * Vector3(sx * s * 0.38, sy * s * 0.48, 0.012), n, s * 0.13)


static func peg(b: CH.Oak, p: Vector3, n: Vector3, s := 0.03) -> void:
	var v := Vector3.UP if absf(n.y) < 0.9 else Vector3.FORWARD
	var x := v.cross(n).normalized()
	b.box(&"wood", p, Vector3(s, s, s * 0.7), DARK * 0.8, Basis(x, n.cross(x), n) * Basis(Vector3.BACK, b.rng.randf_range(-0.4, 0.4)), 0.0)


static func rose(b: CH.Oak, p: Vector3, n: Vector3, r: float) -> void:
	CH._rose(b, p + n * 0.001, n, r)


# ---- doors and gates ------------------------------------------------------------------------------

## The leaves of a door or gate, round its own middle (floor at -h / 2). Wide ones have two leaves. Front (+Z): upright
## boards under long horned straps with crescents, drop rings and a lock. Back (-Z): ledges, braces and, on a door
## opened by hand, the oak draw-bar in its iron brackets.
static func door(w: float, h: float, bar := true) -> ArrayMesh:
	var fy := -h * 0.5
	var b := _new(700 + int(w * 100.0) + int(h * 10.0), fy)
	var two := w > 2.4
	var lw := w * 0.5 if two else w
	var straps := maxi(2, roundi(h / 1.5))
	var sw := clampf(h * 0.03, 0.07, 0.14)
	var zf := 0.06
	var ys: Array[float] = []
	for k in straps:
		ys.append(fy + h * lerpf(0.16, 0.85, float(k) / (straps - 1)))
	for leaf in (2 if two else 1):
		var out := -1.0 if leaf == 0 else 1.0        # the hinge side
		var hx := out * w * 0.5
		var dir := Vector3(-out, 0, 0)
		var n_boards := maxi(3, roundi(lw / 0.27))
		wood(b, Vector3(hx + dir.x * lw * 0.5, 0, 0), Vector3(lw - 0.01, h - 0.03, 0.03), Basis.IDENTITY, true)   # no daylight between the boards
		var bw := lw / n_boards
		for k in n_boards:
			wood(b, Vector3(hx + dir.x * bw * (k + 0.5), 0, b.rng.randf_range(-0.004, 0.004)), Vector3(bw - 0.007, h - 0.02, zf * 2.0))
		for y in ys:
			strap(b, Vector3(hx + dir.x * 0.03, y, zf + 0.004), dir, Vector3.BACK, lw * 0.78, sw, 1.25)
		for k in [0, straps - 1]:
			crescent(b, Vector3(hx + dir.x * 0.16, ys[k], zf + 0.004), dir, Vector3.BACK, minf(lw * 0.24, h * 0.085), sw)
		# An iron shoe along the foot, and the ring by the meeting edge.
		iron(b, Vector3(hx + dir.x * lw * 0.5, fy + 0.07, zf + 0.008), Vector3(lw - 0.03, 0.1, 0.008))
		for k in n_boards:
			nail(b, Vector3(hx + dir.x * bw * (k + 0.5), fy + 0.07, zf + 0.012), Vector3.BACK, 0.035)
		var rx := hx + dir.x * (lw - (0.2 if two else 0.3))
		ring(b, Vector3(rx, fy + 1.3, zf + 0.004), Vector3.BACK, 0.1)
		if leaf == 0:
			lock_plate(b, Vector3(rx, fy + 0.95, zf + 0.004), Vector3.BACK, 0.17)
	_door_back(b, w, h, lw, two, bar)
	return b.to_mesh()


## The back (-Z) every door shares: ledges clenched with nails, braces from the hinge foot up, a ring, and on a door
## opened by hand the oak draw-bar in its iron brackets.
static func _door_back(b: CH.Oak, w: float, h: float, lw: float, two: bool, bar: bool, hinge := 0) -> void:
	var fy := -h * 0.5
	var zf := 0.06
	var sw := clampf(h * 0.03, 0.05, 0.14)
	var n := maxi(2, roundi(h / 1.5))
	var gap := minf(1.3, h * 0.45)
	for leaf in (2 if two else 1):
		var out := float(hinge) if hinge != 0 else (-1.0 if leaf == 0 else 1.0)
		var hx := out * w * 0.5
		var dir := Vector3(-out, 0, 0)
		for k in n:
			var y := fy + h * lerpf(0.16, 0.85, float(k) / (n - 1))
			wood(b, Vector3(hx + dir.x * lw * 0.5, y, -zf - 0.035), Vector3(lw - 0.1, sw * 2.3, 0.07), Basis.IDENTITY, true)
			var nails := maxi(3, roundi(lw / 0.27))
			for i in nails:
				nail(b, Vector3(hx + dir.x * lw * (i + 0.5) / nails, y + sw * 0.6 * (1.0 if i % 2 else -1.0), -zf - 0.07), Vector3.FORWARD, 0.035)
			if k < n - 1:
				var p := Vector3(hx + dir.x * 0.14, y + sw * 1.2, -zf - 0.03)
				var q := Vector3(hx + dir.x * (lw - 0.14), fy + h * lerpf(0.16, 0.85, float(k + 1) / (n - 1)) - sw * 1.2, -zf - 0.03)
				var x := (q - p).normalized()
				wood(b, (p + q) * 0.5, Vector3(p.distance_to(q), 0.15, 0.055), Basis(x, Vector3.BACK.cross(x), Vector3.BACK), true)
		ring(b, Vector3(hx + dir.x * (lw - (0.2 if two else 0.3)), fy + gap, -zf - 0.004), Vector3.FORWARD, 0.1)
	if two:   # a cover strip down the back, so no light shows where the leaves meet
		wood(b, Vector3(0, 0, -zf - 0.012), Vector3(0.09, h - 0.02, 0.03), Basis.IDENTITY, true)
	if bar:
		var by := fy + 1.62
		wood(b, Vector3(0, by, -zf - 0.17), Vector3(w * 0.94, 0.17, 0.13))
		for x: float in ([-0.36, -0.12, 0.12, 0.36] if two else [-0.3, 0.3]):
			var c := Vector3(x * w, by, 0)
			iron(b, c + Vector3(0, 0, -zf - 0.25), Vector3(0.08, 0.27, 0.015))
			for s: float in [-1.0, 1.0]:
				iron(b, c + Vector3(0, s * 0.11, -zf - 0.13), Vector3(0.08, 0.016, 0.25))
			nail(b, c + Vector3(0, 0, -zf - 0.257), Vector3.FORWARD, 0.035)


## The posts and head beam round a door (floor at 0): pegged, iron angles over the joints, roses cut in the beam.
static func door_frame(w: float, h: float) -> ArrayMesh:
	var b := _new(900 + int(w * 100.0))
	var top := h + 0.19
	for s: float in [-1.0, 1.0]:
		var px := s * (w * 0.5 + 0.1)
		wood(b, Vector3(px, (h + 0.1) * 0.5, 0), Vector3(0.4, h + 0.1, 0.55), Basis.IDENTITY, true)
		for z: float in [-1.0, 1.0]:
			var n := Vector3(0, 0, z)
			strap(b, Vector3(px, h + 0.05, z * 0.276), Vector3.DOWN, n, minf(h * 0.28, 0.9), 0.09, 1.1)
			strap(b, Vector3(px, top, z * 0.301), Vector3(-s, 0, 0), n, minf(w * 0.2, 0.7), 0.09, 1.0)
			iron(b, Vector3(px, 0.14, z * 0.279), Vector3(0.41, 0.12, 0.01))
			for k in 3:
				nail(b, Vector3(px + (k - 1) * 0.13, 0.14, z * 0.284), n, 0.04)
			for k in 2:
				peg(b, Vector3(px + (k - 0.5) * 0.2, h - 0.08, z * 0.277), n, 0.045)
	wood(b, Vector3(0, top, 0), Vector3(w + 0.9, 0.4, 0.6), Basis.IDENTITY, true)
	for z: float in [-1.0, 1.0]:
		rose(b, Vector3(0, top, z * 0.3), Vector3(0, 0, z), 0.14)
		if w > 2.4:
			for s: float in [-1.0, 1.0]:
				rose(b, Vector3(s * 0.42, top, z * 0.3), Vector3(0, 0, z), 0.1)
	return b.to_mesh()


# ---- the drawbridge -------------------------------------------------------------------------------

## One forged link, long side along X, lying in the XY plane: `pitch` is its inside length, `r` its bar's radius.
static func _link_arrays(pitch: float, r: float) -> Array:
	var big := r * 2.6                       # the bends, to the middle of the bar
	var half := pitch * 0.5 + r - big        # half the straight part
	var path: Array[Vector3] = []
	var side: Array[Vector3] = []
	for e: float in [1.0, -1.0]:
		for k in 7:
			var a := (-PI * 0.5 + PI * k / 6.0) + (0.0 if e > 0.0 else PI)
			side.append(Vector3(cos(a), sin(a), 0))
			path.append(Vector3(e * half, 0, 0) + side[-1] * big)
	var v := PackedVector3Array()
	var n := PackedVector3Array()
	var ix := PackedInt32Array()
	for k in path.size():
		for j in 7:
			var a := TAU * j / 7.0
			n.append(side[k] * cos(a) + Vector3.BACK * sin(a))
			v.append(path[k] + n[-1] * r)
	for k in path.size():
		for j in 7:
			var a := k * 7 + j
			var b := k * 7 + (j + 1) % 7
			var c := ((k + 1) % path.size()) * 7 + j
			var d := ((k + 1) % path.size()) * 7 + (j + 1) % 7
			ix.append_array([a, b, d, a, d, c] if (v[b] - v[a]).cross(v[d] - v[a]).dot(n[a]) < 0.0 else [a, d, b, a, c, d])
	var out := []
	out.resize(Mesh.ARRAY_MAX)
	out[Mesh.ARRAY_VERTEX] = v
	out[Mesh.ARRAY_NORMAL] = n
	out[Mesh.ARRAY_INDEX] = ix
	return out


## A great chain from the origin to (l, 0, 0), sagging `sag` toward -Y in the middle. Links as long as a forearm.
static func chain(l: float, sag: float) -> ArrayMesh:
	var b := _new(2600 + int(l * 100.0), -2.0)
	var r := 0.034
	var count := roundi(l / 0.7)
	var link := _link_arrays(l / count, r)
	for k in count:
		var f := (k + 0.5) / count
		var p := Vector3(l * f, -4.0 * sag * f * (1.0 - f), 0)
		var x := Vector3(l, -4.0 * sag * (1.0 - 2.0 * f), 0).normalized()
		var rot := Basis(x, Vector3.BACK.cross(x), Vector3.BACK) * Basis(Vector3.RIGHT, PI * (0.25 + 0.5 * (k % 2)) + b.rng.randf_range(-0.12, 0.12))
		b._push(&"iron", link, Transform3D(rot, p), Vector3.ONE, RUSTED * b.rng.randf_range(0.85, 1.2), 0.0)
	return b.to_mesh()


## Where a great chain runs into a wall to its winch: a black slot in a nailed iron frame, front at +Z, round its middle.
static func chain_port() -> ArrayMesh:
	var b := _new(2700, -2.0)
	var w := 0.62
	var h := 1.0
	iron(b, Vector3(0, 0, 0.012), Vector3(w, h, 0.02), Basis.IDENTITY, Color(0.02, 0.02, 0.02))
	for s: float in [-1.0, 1.0]:
		iron(b, Vector3(s * (w * 0.5 + 0.07), 0, 0.04), Vector3(0.16, h + 0.3, 0.08))
		iron(b, Vector3(0, s * (h * 0.5 + 0.07), 0.045), Vector3(w + 0.3, 0.16, 0.09))
		for y: float in [-0.5, -0.17, 0.17, 0.5]:
			nail(b, Vector3(s * (w * 0.5 + 0.07), y * (h + 0.14), 0.09), Vector3.BACK, 0.07)
		strap(b, Vector3(s * (w * 0.5 + 0.15), 0.0, 0.0), Vector3(s, 0, 0), Vector3.BACK, 0.34, 0.12, 1.1)
	# The roller the chain turns on.
	b.pole(&"iron", Vector3(-w * 0.5, -h * 0.5 + 0.14, 0.05), Vector3(w * 0.5, -h * 0.5 + 0.14, 0.05), 0.09, 0.09, HI, 10, 0.0)
	return b.to_mesh()


## A drawbridge's deck, its top at y = 0, running along Z round its middle: heavy planks laid across on long bearers, kerbs
## bound to them with iron, the pivot beam at z = `pivot`, and at both ends boards sloping down (`drop` over `run`).
## The chains' rings stand on the kerbs at (+-(w / 2 - 0.25), 0.3, ring_z).
static func drawbridge(w: float, l: float, pivot: float, ring_z: float, drop: float, run: float) -> ArrayMesh:
	var b := _new(2800, -1.2)
	var t := 0.14
	var bearers: Array[float] = [-w * 0.5 + 0.2, -w * 0.17, w * 0.17, w * 0.5 - 0.2]
	wood(b, Vector3(0, -t - 0.03, 0), Vector3(w - 0.1, 0.04, l - 0.04), Basis.IDENTITY, true)   # no gap shows the ground
	for x in bearers:
		wood(b, Vector3(x, -t - 0.27, 0), Vector3(0.36, 0.46, l), Basis.IDENTITY, true)
	for k in 3:   # cross-beams let in between the bearers, strapped to them: what you see from the ditch
		var z := lerpf(pivot + 1.4, ring_z - 0.9, k / 2.0)
		wood(b, Vector3(0, -t - 0.3, z), Vector3(w - 0.5, 0.3, 0.3), Basis.IDENTITY, true)
		for x in bearers:
			iron(b, Vector3(x, -t - 0.507, z), Vector3(0.38, 0.014, 0.12), Basis.IDENTITY, HI)
			for s: float in [-0.11, 0.11]:
				nail(b, Vector3(x + s, -t - 0.514, z), Vector3.DOWN, 0.05)
	var n := roundi(l / 0.42)
	var pw := l / n
	for k in n:
		var z := -l * 0.5 + pw * (k + 0.5)
		var y := b.rng.randf_range(-0.014, 0.0)
		var out := b.rng.randf_range(-0.05, 0.03)
		wood(b, Vector3(out * 0.5, y - t * 0.5, z), Vector3(w + out, t, pw - b.rng.randf_range(0.012, 0.03)),
				Basis(Vector3.UP, b.rng.randf_range(-0.0012, 0.0012)), k % 5 == 3)
		for x in bearers:
			for s: float in [-0.25, 0.25]:
				nail(b, Vector3(x * 0.96 + b.rng.randf_range(-0.03, 0.03), y, z + s * pw), Vector3.UP, 0.045)
	for e: float in [-1.0, 1.0]:
		var slope := Basis(Vector3.RIGHT, e * atan2(drop, run))
		var sl := sqrt(drop * drop + run * run)
		for k in 4:
			wood(b, Vector3(0, 0, e * l * 0.5) + slope * Vector3(0, -t * 0.5 - 0.004, e * sl * (k + 0.5) / 4.0), Vector3(w, t, sl / 4.0 - 0.02), slope, k % 2 == 1)
			for x in bearers:
				nail(b, Vector3(x * 0.96, 0, e * l * 0.5) + slope * Vector3(0, -0.004, e * sl * (k + 0.5) / 4.0), slope.y, 0.05)
	# The kerbs, with iron bands over them, and the iron eyes that hold the chains.
	for s: float in [-1.0, 1.0]:
		var x := s * (w * 0.5 - 0.16)
		var pieces := 3
		for k in pieces:
			wood(b, Vector3(x, 0.085, -l * 0.5 + l * (k + 0.5) / pieces), Vector3(0.36, 0.17, l / pieces - 0.012), Basis.IDENTITY, true)
		var z := -l * 0.5 + 0.35
		while z < l * 0.5 - 0.2:
			iron(b, Vector3(x, 0.176, z), Vector3(0.39, 0.014, 0.13), Basis.IDENTITY, HI * 1.2)
			iron(b, Vector3(x - s * 0.186, 0.085, z), Vector3(0.014, 0.19, 0.13), Basis.IDENTITY, HI * 1.2)
			iron(b, Vector3(x + s * 0.187, -0.12, z), Vector3(0.014, 0.6, 0.13), Basis.IDENTITY, HI * 1.2)
			for q: float in [-0.08, 0.08]:
				nail(b, Vector3(x + q, 0.183, z), Vector3.UP, 0.055)
			nail(b, Vector3(x + s * 0.194, -0.32, z), Vector3(s, 0, 0), 0.06)
			nail(b, Vector3(x + s * 0.194, -0.07, z), Vector3(s, 0, 0), 0.06)
			z += (l - 0.7) / 6.0
		var ex := s * (w * 0.5 - 0.25)
		iron(b, Vector3(x, 0.185, ring_z), Vector3(0.36, 0.03, 0.75))
		for q: float in [-0.28, 0.28]:
			for u: float in [-0.1, 0.1]:
				nail(b, Vector3(x + u, 0.2, ring_z + q), Vector3.UP, 0.075)
		var prev := Vector3(ex, 0.2, ring_z - 0.17)
		for k in range(1, 9):   # the eye: a bow of thick bar standing in the plate
			var a := PI * k / 8.0
			var q := Vector3(ex, 0.2 + sin(a) * 0.27, ring_z - cos(a) * 0.17)
			b.pole(&"iron", prev, q, 0.055, 0.055, HI, 8, 0.0)
			prev = q
	# The pivot beam at the wall, and long horned straps holding the planks at it and at the far end.
	wood(b, Vector3(0, -0.06, pivot), Vector3(w - 0.64, 0.17, 0.42), Basis.IDENTITY, true)
	for x: float in [-w * 0.3, 0.0, w * 0.3]:
		strap(b, Vector3(x, 0.026, pivot - 0.1), Vector3.BACK, Vector3.UP, 2.1, 0.15, 1.2)
		strap(b, Vector3(x, 0.002, l * 0.5 - 0.03), Vector3.FORWARD, Vector3.UP, 1.5, 0.15, 1.2)
	return b.to_mesh()


# ---- furniture ------------------------------------------------------------------------------------

## Which way a piece runs: every builder draws the long side along X; these say how to place it for a z-long one.
static func turn(long_z: bool) -> Basis:
	return Basis(Vector3.UP, PI * 0.5) if long_z else Basis.IDENTITY


## A table: a clamped board top on two shaped slab ends with sled feet and a wedged stretcher.
static func table(l: float, d: float, h: float) -> ArrayMesh:
	var b := _new(1100 + int(l * 100.0) + int(d * 10.0))
	var t := 0.07
	var n := maxi(2, roundi(d / 0.3))
	for k in n:
		wood(b, Vector3(0, h - t * 0.5, -d * 0.5 + d * (k + 0.5) / n), Vector3(l - 0.24, t, d / n - 0.004))
	for s: float in [-1.0, 1.0]:
		wood(b, Vector3(s * (l * 0.5 - 0.06), h - t * 0.5 + 0.004, 0), Vector3(0.12, t + 0.008, d + 0.01), Basis.IDENTITY, true)
		for z: float in [-1.0, 1.0]:
			peg(b, Vector3(s * (l * 0.5 - 0.06), h + 0.008, z * (d * 0.5 - 0.1)), Vector3.UP)
			strap(b, Vector3(s * (l * 0.5 + 0.001), h + 0.004, z * d * 0.27), Vector3(-s, 0, 0), Vector3.UP, 0.24, 0.045)
		var x := s * (l * 0.5 - minf(0.34, l * 0.22))
		wood(b, Vector3(x, (h - t) * 0.5, 0), Vector3(0.09, h - t - 0.02, d * 0.52))
		wood(b, Vector3(x, 0.05, 0), Vector3(0.17, 0.1, d * 0.86), Basis.IDENTITY, true)
		wood(b, Vector3(x, h - t - 0.045, 0), Vector3(0.13, 0.09, d * 0.8), Basis.IDENTITY, true)
		if d > 0.5 and h > 0.6:
			rose(b, Vector3(x + s * 0.045, h * 0.55, 0), Vector3(s, 0, 0), minf(d * 0.17, 0.13))
		peg(b, Vector3(x + s * 0.09, h * 0.3, 0), Vector3(s, 0, 0), 0.05)
	wood(b, Vector3(0, h * 0.3, 0), Vector3(l - 2.0 * minf(0.34, l * 0.22) + 0.22, 0.12, 0.06), Basis.IDENTITY, true)
	return b.to_mesh()


static func bench(l: float) -> ArrayMesh:
	var b := _new(1300 + int(l * 100.0))
	wood(b, Vector3(0, 0.47, 0), Vector3(l, 0.065, 0.36))
	for s: float in [-1.0, 1.0]:
		var x := s * (l * 0.5 - 0.22)
		wood(b, Vector3(x, 0.22, 0), Vector3(0.07, 0.44, 0.3), Basis(Vector3.BACK, s * 0.07), true)
		strap(b, Vector3(s * l * 0.5, 0.503, 0), Vector3(-s, 0, 0), Vector3.UP, 0.2, 0.05)
		for z: float in [-0.1, 0.1]:
			peg(b, Vector3(x, 0.503, z), Vector3.UP)
	for z: float in [-1.0, 1.0]:
		wood(b, Vector3(0, 0.4, z * 0.15), Vector3(l - 0.3, 0.09, 0.03), Basis.IDENTITY, true)
	return b.to_mesh()


## A boxed chair with a panelled back and a carved rose; faces +Z.
static func chair() -> ArrayMesh:
	var b := _new(1400)
	for sx: float in [-1.0, 1.0]:
		wood(b, Vector3(sx * 0.225, 0.72, -0.225), Vector3(0.07, 1.44, 0.07), Basis.IDENTITY, true)
		wood(b, Vector3(sx * 0.225, 0.24, 0.215), Vector3(0.07, 0.48, 0.07), Basis.IDENTITY, true)
		wood(b, Vector3(sx * 0.225, 0.3, 0), Vector3(0.035, 0.26, 0.38))
		wood(b, Vector3(sx * 0.225, 1.46, -0.225), Vector3(0.09, 0.05, 0.09), Basis.IDENTITY, true)
	wood(b, Vector3(0, 0.48, 0.01), Vector3(0.52, 0.05, 0.5))
	wood(b, Vector3(0, 0.3, 0.215), Vector3(0.38, 0.26, 0.035))
	for k in 2:
		wood(b, Vector3(0, 0.76 + 0.3 * k, -0.225), Vector3(0.4, 0.296, 0.035))
	wood(b, Vector3(0, 1.3, -0.225), Vector3(0.4, 0.13, 0.05), Basis.IDENTITY, true)
	rose(b, Vector3(0, 0.93, -0.207), Vector3.BACK, 0.13)
	rose(b, Vector3(0, 0.3, 0.233), Vector3.BACK, 0.08)
	for sx: float in [-1.0, 1.0]:
		for y: float in [0.68, 1.3]:
			peg(b, Vector3(sx * 0.225, y, -0.189), Vector3.BACK, 0.022)
		angle(b, Vector3(sx * 0.258, 0.506, 0.258), Vector3(-sx, 0, 0), Vector3.FORWARD, Vector3.UP, 0.11, 0.03)
	return b.to_mesh()


## A barrel: tapered staves with a belly, four riveted hoops, a boarded head.
## kind 0: iron hoops. 1: split hazel hoops in bunches of three, the cheap everyday barrel.
static func barrel(r: float, h: float, kind := 0) -> ArrayMesh:
	var b := _new(1500 + int(r * 100.0) + kind * 37)
	var n := 16
	var re := r * 0.84
	var tilt := atan2(r - re, h * 0.5)
	for k in n:
		var a := TAU * k / n
		var turn_ := Basis(Vector3.UP, a)
		var col := _tone(b)
		for s: float in [-1.0, 1.0]:
			var c := turn_ * Vector3(0, 0, (r + re) * 0.5 - 0.02) + Vector3(0, h * (0.5 + 0.25 * s), 0)
			b.box(&"wood", c, Vector3(TAU * r / n * 0.985, h * 0.5 / cos(tilt) + 0.004, 0.04), col, turn_ * Basis(Vector3.RIGHT, -s * tilt), 0.1)
	for f: float in ([0.045, 0.27, 0.73, 0.955] if kind == 0 else [0.03, 0.075, 0.12, 0.3, 0.7, 0.88, 0.925, 0.97]):
		var rr := lerpf(re, r, 1.0 - absf(f - 0.5) * 2.0) + (0.006 if kind == 0 else 0.012)
		for k in n:
			var a := TAU * k / n
			if kind == 1:
				b.box(&"wood", Basis(Vector3.UP, a) * Vector3(0, 0, rr) + Vector3(0, h * f, 0), Vector3(TAU * rr / n + 0.012, h * 0.034, 0.022),
						OAK * b.rng.randf_range(1.05, 1.3), Basis(Vector3.UP, a) * Basis(Vector3.BACK, 0.02), 0.0)
				continue
			iron(b, Basis(Vector3.UP, a) * Vector3(0, 0, rr) + Vector3(0, h * f, 0), Vector3(TAU * rr / n + 0.008, h * 0.055, 0.009), Basis(Vector3.UP, a))
		for dx: float in ([-0.02, 0.02] if kind == 0 else []):
			nail(b, Vector3(dx * 1.2, h * f, rr + 0.004), Vector3.BACK, 0.02)
	for y: float in [0.04, h - 0.045]:
		var boards := 5
		for k in boards:
			var x := (k - 2) * re * 0.37
			var half := sqrt(maxf(0.001, pow(re - 0.035, 2.0) - pow(absf(x) + re * 0.17, 2.0)))
			wood(b, Vector3(x, y, 0), Vector3(re * 0.365, 0.025, half * 2.0))
	return b.to_mesh()


## A crate built like a small plain chest: corner uprights with boards between them.
static func crate(s: float) -> ArrayMesh:
	return crate_of(Vector3.ONE * s, 0)


## kind 0: iron angles, two horned straps over the lid and drop rings. 1 (11th century): cleft boards, pegs and round
## nails, a zigzag cut along the top, no iron bands. 2 (12th century): an arcade along the front, scrolled straps, a lock.
static func crate_of(sz: Vector3, kind: int) -> ArrayMesh:
	var b := _new(1600 + int(sz.x * 100.0) + kind * 31)
	var s := minf(sz.x, minf(sz.y, sz.z))
	var p := s * (0.15 if kind == 1 else 0.11)
	for sx: float in [-1.0, 1.0]:
		for z: float in [-1.0, 1.0]:
			wood(b, Vector3(sx * (sz.x - p) * 0.5, sz.y * 0.47, z * (sz.z - p) * 0.5), Vector3(p, sz.y * 0.94, p), Basis.IDENTITY, true)
	var rows := 2 if kind == 1 else 3
	for f in 4:
		var rot := Basis(Vector3.UP, PI * 0.5 * f)
		var w := sz.x if f % 2 == 0 else sz.z
		var d := (sz.z if f % 2 == 0 else sz.x) * 0.5
		var face := d - p * 0.42 + 0.016
		var n := rot * Vector3.BACK
		for k in rows:
			wood(b, rot * Vector3(0, sz.y * (0.05 + 0.855 * (k + 0.5) / rows), d - p * 0.42), Vector3(w - p * 1.9, sz.y * 0.855 / rows - 0.006, 0.03), rot)
			if kind == 1:
				for sx: float in [-1.0, 1.0]:
					round_nail(b, rot * Vector3(sx * (w * 0.5 - p * 1.25), sz.y * (0.05 + 0.855 * (k + 0.5) / rows), face), n, s * 0.06)
		for sx: float in [-1.0, 1.0]:
			if kind != 1:
				angle(b, rot * Vector3(sx * w * 0.5, sz.y * 0.93, d), rot * Vector3(-sx, 0, 0), Vector3.DOWN, n, s * 0.24, s * 0.06)
			peg(b, rot * Vector3(sx * (w - p) * 0.5, sz.y * 0.3, d), n, 0.03 if kind == 1 else 0.025)
		if kind == 1 and f % 2 == 0:
			chevron(b, rot * Vector3(0, sz.y * 0.8, face), rot * Vector3.RIGHT, n, w - p * 2.4, s * 0.13, maxi(4, int(w * 12.0)))
		if kind == 2 and f % 2 == 0:
			arcade(b, rot * Vector3(0, sz.y * 0.335, face), rot * Vector3.RIGHT, n, w - p * 2.3, sz.y * 0.5, maxi(3, int(w * 7.0)))
		if kind == 2 and f == 0:
			fancy_lock(b, Vector3(0, sz.y * 0.77, face), n, s * 0.2, false)
		if f % 2 == 1:
			ring(b, rot * Vector3(0, sz.y * 0.68, face), n, s * 0.09)
	for k in 3:
		wood(b, Vector3(0, sz.y * 0.965, (k - 1) * sz.z * 0.337), Vector3(sz.x + 0.02, s * 0.06, sz.z * 0.332))
	var top := sz.y * 0.965 + s * 0.031
	for x: float in [-0.27, 0.27]:
		if kind == 0:
			strap(b, Vector3(x * sz.x, top, -sz.z * 0.5), Vector3.BACK, Vector3.UP, sz.z * 0.72, s * 0.06)
		elif kind == 1:
			wood(b, Vector3(x * sz.x * 1.25, top + s * 0.02, 0), Vector3(s * 0.12, s * 0.05, sz.z + 0.01), Basis.IDENTITY, true)
		else:
			branched_strap(b, Vector3(x * sz.x, top, -sz.z * 0.5), Vector3.BACK, Vector3.UP, sz.z * 0.74, s * 0.055, 2)
	wood(b, Vector3(0, sz.y * 0.06, 0), Vector3(sz.x - p, 0.03, sz.z - p))
	return b.to_mesh()


## A bed's woodwork, head at -Z: corner posts, pegged rails, a boarded head with roses. `post` is the posts' height
## (tall for a canopy bed), `rail` the top of the side rails.
## kind 1 has a plaited cord along the head and zigzag rails in place of the roses (11th century).
static func bed(w: float, l: float, rail: float, head: float, post: float, kind := 0) -> ArrayMesh:
	var b := _new(1700 + int(w * 100.0) + int(post * 10.0) + kind * 41)
	var p := 0.1 if post < 1.5 else 0.13
	for sx: float in [-1.0, 1.0]:
		for sz: float in [-1.0, 1.0]:
			var ph := post if post > 1.5 else (head + 0.06 if sz < 0.0 else rail + 0.1)
			var c := Vector3(sx * (w - p) * 0.5, ph * 0.5, sz * (l - p) * 0.5)
			wood(b, c, Vector3(p, ph, p), Basis.IDENTITY, true)
			wood(b, Vector3(c.x, ph + 0.02, c.z), Vector3(p + 0.03, 0.04, p + 0.03), Basis.IDENTITY, true)
			for y: float in [rail - 0.08, rail - 0.24]:
				peg(b, Vector3(sx * w * 0.5, y, c.z), Vector3(sx, 0, 0), 0.03)
			strap(b, Vector3(sx * (w * 0.5 - 0.004), rail - 0.16, c.z), Vector3(0, 0, -sz), Vector3(sx, 0, 0), minf(l * 0.17, 0.34), 0.05)
		wood(b, Vector3(sx * (w * 0.5 - 0.04), rail - 0.16, 0), Vector3(0.06, 0.32, l - p * 1.6))
	wood(b, Vector3(0, rail - 0.16, l * 0.5 - 0.04), Vector3(w - p * 1.6, 0.32, 0.06))
	var n := maxi(2, roundi((head - 0.1) / 0.3))
	for k in n:
		wood(b, Vector3(0, 0.1 + (head - 0.1) * (k + 0.5) / n, -l * 0.5 + 0.05), Vector3(w - p * 1.6, (head - 0.1) / n - 0.004, 0.05))
	for z: float in [-l * 0.5 + 0.076, -l * 0.5 + 0.024]:
		var nz := Vector3.BACK if z > -l * 0.5 + 0.05 else Vector3.FORWARD
		var rr := minf(0.15, (head - rail) * 0.36)
		if rr > 0.04 and kind == 1:
			knotwork(b, Vector3(0, rail + (head - rail) * 0.6, z), Vector3(nz.z, 0, 0), nz, w * 0.72, rr * 1.5, int(w * 6.0))
		elif rr > 0.04:
			for x: float in ([-0.55, 0.0, 0.55] if w > 1.5 else [0.0]):
				rose(b, Vector3(x, rail + (head - rail) * 0.55, z), nz, rr)
	if kind == 1:
		chevron(b, Vector3(0, rail - 0.16, l * 0.5 - 0.01), Vector3.RIGHT, Vector3.BACK, w * 0.7, 0.16, int(w * 8.0))
	else:
		rose(b, Vector3(0, rail - 0.16, l * 0.5 - 0.01), Vector3.BACK, 0.09)
	return b.to_mesh()


## A weapon rack's woodwork, long side along X: a boarded back between two footed posts, two notched rails.
static func rack(l: float) -> ArrayMesh:
	var b := _new(1800 + int(l * 100.0))
	for k in 5:
		wood(b, Vector3(0, 0.2 + 0.32 * (k + 0.5), 0), Vector3(l - 0.14, 0.314, 0.05))
	for s: float in [-1.0, 1.0]:
		var x := s * (l * 0.5 - 0.05)
		wood(b, Vector3(x, 0.93, 0), Vector3(0.12, 1.86, 0.13), Basis.IDENTITY, true)
		wood(b, Vector3(x, 0.05, 0), Vector3(0.14, 0.1, 0.5), Basis.IDENTITY, true)
		for z: float in [-1.0, 1.0]:
			for y: float in [0.5, 1.3]:
				strap(b, Vector3(x + s * 0.06, y, z * 0.128), Vector3(-s, 0, 0), Vector3(0, 0, z), 0.3, 0.05)
	for y: float in [0.5, 1.3]:
		wood(b, Vector3(0, y, 0), Vector3(l - 0.02, 0.1, 0.25))
	for z: float in [-1.0, 1.0]:
		for x: float in [-0.5, 0.5]:
			rose(b, Vector3(x * l * 0.55, 1.62, z * 0.026), Vector3(0, 0, z), 0.12)
	return b.to_mesh()


## A wall shelf's plank (back edge at z = 0, top at y = 0) on two scrolled iron brackets.
static func shelf(w: float, d := 0.34) -> ArrayMesh:
	var b := _new(1900 + int(w * 100.0), -2.0)
	wood(b, Vector3(0, -0.03, d * 0.5), Vector3(w, 0.06, d))
	for s: float in [-1.0, 1.0]:
		var x := s * (w * 0.5 - 0.14)
		iron(b, Vector3(x, -0.17, 0.008), Vector3(0.045, 0.24, 0.014))
		iron(b, Vector3(x, -0.066, d * 0.45), Vector3(0.045, 0.012, d * 0.85))
		_curl(b, Vector3(x, -0.155, 0.095), Vector3.BACK, Vector3.UP, 0.08, PI, -PI * 1.6, 0.03, 0.03, Vector3.RIGHT)
		nail(b, Vector3(x, -0.25, 0.015), Vector3.BACK, 0.025)
	return b.to_mesh()


# ---- carts and mine timbers -------------------------------------------------------------------------

## A cart wheel standing in the XY plane round its own middle: elm nave, oak spokes, felloes, an iron tyre in nailed strakes.
static func wheel(r: float) -> ArrayMesh:
	var b := _new(2000 + int(r * 100.0), -r)
	_wheel(b, Transform3D.IDENTITY, r)
	return b.to_mesh()


## The wheel added to a bigger piece; `at` stands it up (its axle along at's Z).
static func _wheel(b: CH.Oak, at: Transform3D, r: float) -> void:
	var n := 18
	for k in n:
		var rot := at.basis * Basis(Vector3.BACK, TAU * (k + 0.5) / n)
		wood(b, at.origin + rot * Vector3(0, r * 0.88, 0), Vector3(TAU * r * 0.93 / n, r * 0.15, 0.075), rot)
		iron(b, at.origin + rot * Vector3(0, r * 0.968, 0), Vector3(TAU * r / n * 0.99, 0.014, 0.08), rot)
		for z: float in [-1.0, 1.0]:
			nail(b, at.origin + rot * Vector3(0, r * 0.88, z * 0.0375), at.basis * Vector3(0, 0, z), 0.026)
	for k in 8:
		var rot := at.basis * Basis(Vector3.BACK, TAU * k / 8.0)
		wood(b, at.origin + rot * Vector3(0, r * 0.48, 0), Vector3(r * 0.09, r * 0.72, 0.045), rot, true)
	for k in 4:
		var rot := at.basis * Basis(Vector3.BACK, PI * 0.25 * k)
		wood(b, at.origin, Vector3(r * 0.3, r * 0.125, 0.24), rot, true)
		wood(b, at.origin, Vector3(r * 0.125, r * 0.3, 0.24), rot, true)
	for z: float in [-0.09, 0.09]:
		for k in 8:
			var rot := at.basis * Basis(Vector3.BACK, TAU * (k + 0.5) / 8.0)
			iron(b, at.origin + rot * Vector3(0, r * 0.163, z), Vector3(r * 0.137, 0.01, 0.035), rot)


## The box of a cart or wagon standing on its floor at y = bed: floor boards, corner posts, two rails a side with
## slats between them, iron angles, and a carved tailboard.
static func _cart_box(b: CH.Oak, w: float, l: float, bed_y: float, side: float, early: bool) -> void:
	var n := maxi(4, roundi(w / 0.22))
	for k in n:
		wood(b, Vector3(-w * 0.5 + w * (k + 0.5) / n, bed_y, 0), Vector3(w / n - 0.006, 0.05, l))
	for sx: float in [-1.0, 1.0]:
		wood(b, Vector3(sx * w * 0.34, bed_y - 0.075, 0), Vector3(0.09, 0.1, l), Basis.IDENTITY, true)
		var x := sx * w * 0.5
		for z: float in [-1.0, 1.0]:
			wood(b, Vector3(x, bed_y + side * 0.5, z * (l * 0.5 - 0.035)), Vector3(0.075, side + 0.1, 0.075), Basis.IDENTITY, true)
			angle(b, Vector3(x + sx * 0.026, bed_y + side, z * l * 0.5), Vector3(0, 0, -z), Vector3.DOWN, Vector3(sx, 0, 0), minf(side * 0.7, 0.24), 0.045)
		wood(b, Vector3(x, bed_y + side - 0.03, 0), Vector3(0.05, 0.075, l))
		wood(b, Vector3(x, bed_y + 0.06, 0), Vector3(0.05, 0.09, l), Basis.IDENTITY, true)
		var slats := maxi(5, roundi(l / 0.19))
		for k in slats:
			wood(b, Vector3(x, bed_y + side * 0.5, -l * 0.5 + l * (k + 0.5) / slats), Vector3(0.028, side - 0.06, l / slats * 0.62))
	for z: float in [-1.0, 1.0]:
		var nz := Vector3(0, 0, z)
		for k in 2:
			wood(b, Vector3(0, bed_y + 0.03 + side * (0.25 + 0.5 * k), z * (l * 0.5 - 0.03)), Vector3(w - 0.07, side * 0.485, 0.035))
		if early:
			chevron(b, Vector3(0, bed_y + side * 0.55, z * (l * 0.5 - 0.012)), Vector3(z, 0, 0), nz, w * 0.8, side * 0.4, int(w * 7.0))
		else:
			for sx: float in [-0.27, 0.0, 0.27]:
				rose(b, Vector3(sx * w, bed_y + side * 0.55, z * (l * 0.5 - 0.012)), nz, minf(side * 0.24, 0.1))


## A two-wheeled cart, shafts toward +Z, resting level. early: zigzag tailboard; else carved roses.
static func cart(w: float, l: float, r: float, side := 0.34, early := false) -> ArrayMesh:
	var b := _new(2200 + int(w * 100.0) + int(early))
	var bed_y := r + 0.13
	_cart_box(b, w, l, bed_y, side, early)
	wood(b, Vector3(0, r, 0), Vector3(w + 0.34, 0.1, 0.1), Basis.IDENTITY, true)
	for s: float in [-1.0, 1.0]:
		_wheel(b, Transform3D(Basis(Vector3.UP, PI * 0.5), Vector3(s * (w * 0.5 + 0.13), r, 0)), r)
		var p := Vector3(s * w * 0.34, bed_y - 0.07, l * 0.3)
		var q := Vector3(s * w * 0.3, 0.06, l * 0.5 + 1.6)
		var d := (q - p).normalized()
		wood(b, (p + q) * 0.5, Vector3(0.075, 0.075, p.distance_to(q)), Basis(Vector3.UP.cross(d).normalized(), d.cross(Vector3.UP.cross(d).normalized()), d), true)
		iron(b, q - d * 0.1, Vector3(0.085, 0.085, 0.05), Basis(Vector3.UP.cross(d).normalized(), d.cross(Vector3.UP.cross(d).normalized()), d))
	return b.to_mesh()


## A four-wheeled army wagon, long side along Z.
static func wagon(l: float, w: float, side: float, early := false) -> ArrayMesh:
	var box := _new(2300 + int(l * 10.0) + int(early))
	_cart_box(box, w, l, 0.82, side, early)
	for z: float in [-1.0, 1.0]:
		wood(box, Vector3(0, 0.5, z * l * 0.31), Vector3(w + 0.3, 0.12, 0.12), Basis.IDENTITY, true)
		wood(box, Vector3(0, 0.66, z * l * 0.31), Vector3(w * 0.8, 0.2, 0.16), Basis.IDENTITY, true)
		for s: float in [-1.0, 1.0]:
			_wheel(box, Transform3D(Basis(Vector3.UP, PI * 0.5), Vector3(s * (w * 0.5 + 0.13), 0.5, z * l * 0.31)), 0.5)
	return box.to_mesh()


## A mine or gatehouse timber frame across a passage: footed posts, a pegged head beam, knee braces, horned irons.
static func timber_frame(w: float, h: float) -> ArrayMesh:
	var b := _new(2100 + int(w * 100.0))
	var t := 0.26
	wood(b, Vector3(0, h - t * 0.5, 0), Vector3(w + 0.5, t, t), Basis.IDENTITY, true)
	for s: float in [-1.0, 1.0]:
		var x := s * (w * 0.5 - t * 0.5)
		wood(b, Vector3(x, (h - t) * 0.5, 0), Vector3(t, h - t, t), Basis.IDENTITY, true)
		wood(b, Vector3(x, 0.06, 0), Vector3(t + 0.2, 0.12, t + 0.16), Basis.IDENTITY, true)
		var p := Vector3(x - s * t * 0.4, h - t - 0.75, 0)
		var q := Vector3(x - s * 0.75, h - t + 0.03, 0)
		var d := (q - p).normalized()
		wood(b, (p + q) * 0.5, Vector3(p.distance_to(q), 0.17, 0.17), Basis(d, Vector3.BACK.cross(d), Vector3.BACK))
		for z: float in [-1.0, 1.0]:
			var n := Vector3(0, 0, z)
			strap(b, Vector3(x, h - 0.02, z * (t * 0.5 + 0.002)), Vector3.DOWN, n, 0.7, 0.08, 1.1)
			strap(b, Vector3(x + s * 0.2, h - t * 0.5, z * (t * 0.5 + 0.006)), Vector3(-s, 0, 0), n, 0.62, 0.08, 1.0)
			peg(b, p.lerp(q, 0.16) + n * 0.088, n, 0.04)
			peg(b, p.lerp(q, 0.84) + n * 0.088, n, 0.04)
	return b.to_mesh()


## The kit's own samples, for the reference sheet (tests/visual_craft_kit.gd): one motif on an oak panel 0.9 x 0.68 m,
## round its middle.
static func sample(kind: String) -> ArrayMesh:
	var b := _new(3000 + kind.hash() % 900, -4.0)
	var z := 0.03
	var up := kind in ["hinge", "strap", "ring", "lock"]
	if kind == "corner":
		for k in 2:
			wood(b, Vector3(0.12, -0.02 - 0.2 * k, 0), Vector3(0.74, 0.196, 0.05))
		wood(b, Vector3(-0.33, -0.06, 0.005), Vector3(0.2, 0.62, 0.06), Basis.IDENTITY, true)
		wood(b, Vector3(0.05, 0.17, 0.012), Vector3(0.98, 0.17, 0.06), Basis.IDENTITY, true)
	elif kind == "joint":
		wood(b, Vector3(0, 0.12, 0), Vector3(0.95, 0.24, 0.16), Basis.IDENTITY, true)
		wood(b, Vector3(-0.12, -0.2, 0), Vector3(0.24, 0.42, 0.14), Basis.IDENTITY, true)
	else:
		for k in 4:
			if up:
				wood(b, Vector3((k - 1.5) * 0.24, 0, 0), Vector3(0.235, 0.7, 0.06))
			else:
				wood(b, Vector3(0, (k - 1.5) * 0.18, 0), Vector3(0.95, 0.176, 0.06), Basis.IDENTITY, k == 3)
	match kind:
		"strap":
			strap(b, Vector3(-0.44, 0, z), Vector3.RIGHT, Vector3.BACK, 0.68, 0.085, 1.4)
		"hinge":
			strap(b, Vector3(-0.44, 0, z), Vector3.RIGHT, Vector3.BACK, 0.68, 0.085, 1.2)
			crescent(b, Vector3(-0.34, 0, z), Vector3.RIGHT, Vector3.BACK, 0.17, 0.08)
		"ring":
			ring(b, Vector3(0, 0.12, z), Vector3.BACK, 0.12)
		"lock":
			lock_plate(b, Vector3(0, 0, z), Vector3.BACK, 0.26)
		"rose":
			rose(b, Vector3(0, 0, z), Vector3.BACK, 0.17)
			for sx: float in [-1.0, 1.0]:
				rose(b, Vector3(sx * 0.35, 0, z), Vector3.BACK, 0.09)
		"corner":
			angle(b, Vector3(-0.43, 0.255, 0.045), Vector3.RIGHT, Vector3.DOWN, Vector3.BACK, 0.42, 0.08)
			for y: float in [-0.12, -0.27]:
				peg(b, Vector3(-0.3, y, 0.037), Vector3.BACK, 0.035)
		"joint":
			strap(b, Vector3(-0.12, 0.23, 0.082), Vector3.DOWN, Vector3.BACK, 0.42, 0.07, 1.2)
			for x: float in [-0.21, -0.03]:
				peg(b, Vector3(x, 0.05, 0.083), Vector3.BACK, 0.04)
		"nails":
			for x in 5:
				for y in 3:
					nail(b, Vector3((x - 2) * 0.17, (y - 1) * 0.18 + 0.09, z), Vector3.BACK, 0.055)
	return b.to_mesh()


# ---- the two ages of the craft ------------------------------------------------------------------------
# EARLY, the 11th century: heavy and plain. Wide cleft boards, round-headed nails, straps that split in two tongues,
# great C-hinges ending in serpents' heads, knotwork and zigzag cut in the oak, pegs where later work has iron.
# LATE, the 12th century: the smith shows off. Several pairs of scrolls on one strap, leaf tips, shaped lock plates,
# round-arched arcades and roses. The pieces above sit between the two.

## A round clenched nail head on its rove (11th century).
static func round_nail(b: Batch, p: Vector3, n: Vector3, s := 0.04) -> void:
	b.pole(&"iron", p - n * 0.001, p + n * s * 0.16, s * 0.5, s * 0.46, HI, 10, 0.0)
	b.pole(&"iron", p + n * s * 0.16, p + n * s * 0.4, s * 0.34, s * 0.16, HI * 1.25, 8, 0.0)


## A strap that splits into two tongues curving a little apart (11th century).
static func forked_strap(b: Batch, p: Vector3, dir: Vector3, n: Vector3, length: float, w: float) -> void:
	var d := clampf(w * 0.16, 0.007, 0.016)
	var o := n * d * 0.5
	var side := n.cross(dir)
	iron(b, p + dir * length * 0.38 + o, Vector3(length * 0.76, w, d), Basis(dir, side, n))
	for k in 3:
		round_nail(b, p + dir * length * (0.1 + 0.27 * k) + n * d, n, w * 0.6)
	for s: float in [-1.0, 1.0]:
		var prev := p + dir * length * 0.74 + side * s * w * 0.24 + o
		for k in range(1, 7):
			var f := k / 6.0
			var q := p + dir * length * (0.74 + 0.26 * f) + side * s * w * (0.24 + 1.15 * f * f) + o
			_bar(b, prev, q, n, w * (0.5 - 0.22 * f), d)
			prev = q


## A serpent's head at a hinge's tip: a wedge of iron with a jaw, a snout and an eye; `dir` is the way it looks.
static func serpent(b: Batch, p: Vector3, dir: Vector3, n: Vector3, w: float) -> void:
	var side := n.cross(dir)
	var rot := Basis(dir, side, n)
	iron(b, p + dir * w * 0.55 + n * 0.006, Vector3(w * 1.2, w * 1.05, 0.014), rot)
	iron(b, p + dir * w * 1.4 + side * w * 0.26 + n * 0.006, Vector3(w * 0.9, w * 0.34, 0.013), rot * Basis(Vector3.BACK, 0.2))
	iron(b, p + dir * w * 1.3 - side * w * 0.3 + n * 0.006, Vector3(w * 0.7, w * 0.28, 0.013), rot * Basis(Vector3.BACK, -0.25))
	iron(b, p + dir * w * 0.1 + side * w * 0.6 + n * 0.006, Vector3(w * 0.7, w * 0.26, 0.012), rot * Basis(Vector3.BACK, -0.5))
	round_nail(b, p + dir * w * 0.65 + side * w * 0.12 + n * 0.012, n, w * 0.42)


## The great C-hinge: one broad half-ring round the strap's root, a serpent's head at each tip (11th century).
static func c_hinge(b: Batch, p: Vector3, dir: Vector3, n: Vector3, r: float, w: float) -> void:
	var d := clampf(w * 0.16, 0.007, 0.016)
	var side := n.cross(dir)
	for s: float in [-1.0, 1.0]:
		var c := p + dir * r + n * d * 0.5
		var prev := c - dir * r
		var tip_dir := dir
		for k in range(1, 10):
			var a := PI * 0.6 * k / 9.0
			var q := c + (-dir * cos(a) + side * s * sin(a)) * r
			_bar(b, prev, q, n, w * (1.0 - 0.035 * k), d)
			if k % 3 == 0 and k < 9:
				round_nail(b, q + n * d * 0.5, n, w * 0.5)
			tip_dir = (q - prev).normalized()
			prev = q
		serpent(b, prev, tip_dir, n, w * 0.75)


## Two cords plaited over and under along a band, cut in the wood (11th century). Runs along u for `length`.
static func knotwork(b: CH.Oak, c: Vector3, u: Vector3, n: Vector3, length: float, h: float, loops: int) -> void:
	var v := n.cross(u)
	var steps := loops * 10
	for cord in 2:
		for edge: float in [-1.0, 1.0]:
			var prev := Vector3.INF
			for k in steps + 1:
				var f := float(k) / steps
				var ph := PI * loops * f + PI * cord
				var y := sin(ph) * h * 0.36
				var slope := cos(ph)
				var q := c + u * (length * (f - 0.5)) + v * (y + edge * h * 0.085 * sqrt(1.0 + slope * slope * 0.8))
				# Each cord dips under the other at every second crossing.
				var cross_i := roundi(ph / PI)
				var under := absf(ph / PI - cross_i) < 0.2 and posmod(cross_i - cord, 2) == cord
				if prev != Vector3.INF and not under:
					b.cut(prev, q, n, h * 0.055)
				prev = q
	for s: float in [-1.0, 1.0]:
		b.cut(c - u * length * 0.5 + v * s * h * 0.55, c + u * length * 0.5 + v * s * h * 0.55, n, h * 0.05)


## A zigzag band, doubled (the Norman chevron).
static func chevron(b: CH.Oak, c: Vector3, u: Vector3, n: Vector3, length: float, h: float, teeth: int) -> void:
	var v := n.cross(u)
	for row: float in [-0.22, 0.22]:
		for k in teeth * 2:
			var x0 := length * (float(k) / (teeth * 2) - 0.5)
			var x1 := length * (float(k + 1) / (teeth * 2) - 0.5)
			var up := 0.28 if k % 2 == 0 else -0.28
			b.cut(c + u * x0 + v * h * (row - up), c + u * x1 + v * h * (row + up), n, h * 0.07)


## A row of round arches on little columns, as on a church wall (12th century).
static func arcade(b: CH.Oak, c: Vector3, u: Vector3, n: Vector3, length: float, h: float, count: int) -> void:
	var v := n.cross(u)
	var step := length / count
	var r := step * 0.4
	var spring := c + v * (h * 0.5 - r - 0.01)
	for k in count:
		var m := spring + u * step * (k + 0.5 - count * 0.5)
		CH._arc(b, m, u, v, r, 0.0, PI, h * 0.03, CH.CARVE, 10, n)
		CH._arc(b, m, u, v, r * 0.74, 0.0, PI, h * 0.018, CH.CARVE, 10, n)
		for s: float in [-1.0, 1.0]:
			var foot := c - v * h * 0.44
			var x := u * (step * (k + 0.5 - count * 0.5) + s * r)
			b.cut(m + u * s * r, foot + x, n, h * 0.045)
			b.cut(m + u * s * r * 0.74, foot + u * (step * (k + 0.5 - count * 0.5) + s * r * 0.74), n, h * 0.025)
			b.cut(m + u * s * r * 1.15 - v * h * 0.03, m + u * s * r * 0.6 - v * h * 0.03, n, h * 0.03)
	b.cut(c - u * length * 0.5 - v * h * 0.46, c + u * length * 0.5 - v * h * 0.46, n, h * 0.045)


## A leaf of three lobes at a strap's tip (12th century).
static func leaf(b: CH.Oak, p: Vector3, dir: Vector3, n: Vector3, w: float) -> void:
	var side := n.cross(dir)
	for s: float in [-1.0, 0.0, 1.0]:
		var d2 := (dir + side * s * 0.95).normalized()
		var rot := Basis(d2, n.cross(d2), n)
		var len := w * (1.5 if s == 0.0 else 1.1)
		iron(b, p + d2 * len * 0.4 + n * 0.005, Vector3(len, w * 0.42, 0.01), rot)
		iron(b, p + d2 * len * 0.72 + n * 0.007, Vector3(w * 0.52, w * 0.52, 0.012), rot * Basis(Vector3.BACK, PI * 0.25))


## A strap with a pair of scrolls sprouting at every step and a leaf at its tip (12th century, the smith's best).
static func branched_strap(b: CH.Oak, p: Vector3, dir: Vector3, n: Vector3, length: float, w: float, pairs := 3) -> void:
	strap(b, p, dir, n, length, w, 0.0)
	var d := clampf(w * 0.16, 0.007, 0.016)
	var side := n.cross(dir)
	for k in pairs:
		var at := p + dir * length * (k + 0.75) / (pairs + 0.35) + n * d * 0.5
		var r := w * (1.15 - 0.12 * k)
		for s: float in [-1.0, 1.0]:
			var c := at + side * s * (r + w * 0.42)
			_curl(b, c, dir, side * s, r, -PI * 0.5, PI * 1.75, r * 0.34, d, n)
	leaf(b, p + dir * length, dir, n, w)


## A lock plate with waisted sides and leaf corners (12th century); round and plain with `early`.
static func fancy_lock(b: CH.Oak, c: Vector3, n: Vector3, s: float, early: bool) -> void:
	var rot := Basis(Vector3.UP.cross(n).normalized(), Vector3.UP, n)
	var black := Color(0.03, 0.03, 0.03)
	if early:
		for k in 4:
			iron(b, c + n * 0.006, Vector3(s, s * 0.42, 0.012), rot * Basis(Vector3.BACK, PI * 0.25 * k))
		for k in 6:
			round_nail(b, c + rot * (Vector3(cos(TAU * k / 6.0), sin(TAU * k / 6.0), 0) * s * 0.4) + n * 0.012, n, s * 0.15)
	else:
		iron(b, c + n * 0.006, Vector3(s * 0.62, s * 1.2, 0.012), rot)
		iron(b, c + n * 0.006, Vector3(s * 0.95, s * 0.3, 0.012), rot * Basis(Vector3.BACK, 0.0))
		for sx: float in [-1.0, 1.0]:
			for sy: float in [-1.0, 1.0]:
				var out := (rot * Vector3(sx, sy, 0)).normalized()
				leaf(b, c + rot * Vector3(sx * s * 0.26, sy * s * 0.52, 0.004), out, n, s * 0.17)
				nail(b, c + rot * Vector3(sx * s * 0.2, sy * s * 0.46, 0.012), n, s * 0.12)
	iron(b, c + n * 0.014, Vector3(s * 0.12, s * 0.34, 0.004), rot, black)
	iron(b, c + n * 0.014 + Vector3.UP * s * 0.13, Vector3(s * 0.2, s * 0.2, 0.004), rot, black)


## A door in one of the two ages, round its own middle (floor at -h / 2), with one leaf or, when wide, two.
## hinge -1 or 1: one leaf however wide, hung on its -X or +X side.
static func door_of(w: float, h: float, early: bool, bar := false, hinge := 0) -> ArrayMesh:
	var fy := -h * 0.5
	var b := _new((4000 if early else 4500) + int(w * 100.0), fy)
	var two := w > 2.4 and hinge == 0
	var lw := w * 0.5 if two else w
	var z := 0.064
	var f := Vector3.BACK
	for i in (2 if two else 1):
		var out := float(hinge) if hinge != 0 else (-1.0 if i == 0 else 1.0)
		var hx := out * w * 0.5
		var dir := Vector3(-out, 0, 0)
		wood(b, Vector3(hx + dir.x * lw * 0.5, 0, 0), Vector3(lw - 0.01, h - 0.03, 0.03), Basis.IDENTITY, true)
		var n := maxi(2, roundi(lw / (0.42 if early else 0.25)))
		var x := hx
		for k in n:   # early boards are cleft from the log: wide and uneven
			var bw := lw / n * ((1.12 if k % 2 == 0 else 0.88) if early and n % 2 == 0 else 1.0)
			wood(b, Vector3(x + dir.x * bw * 0.5, 0, b.rng.randf_range(-0.006, 0.006)), Vector3(bw - 0.008, h - 0.02, 0.12))
			x += dir.x * bw
		var sw := clampf(h * 0.036, 0.08, 0.14)
		if early:
			for y: float in [fy + h * 0.24, fy + h * 0.76]:
				c_hinge(b, Vector3(hx + dir.x * 0.09, y, z), dir, f, minf(lw * 0.3, h * 0.13), sw)
				forked_strap(b, Vector3(hx + dir.x * 0.03, y, z), dir, f, lw * 0.86, sw)
			for k in 6:
				round_nail(b, Vector3(hx + dir.x * lw * (0.12 + 0.152 * k), 0.0, z), f, 0.06)
		else:
			for k in 3:
				branched_strap(b, Vector3(hx + dir.x * 0.03, fy + h * (0.16 + 0.34 * k), z), dir, f, lw * 0.8, sw, 3)
			for y: float in [fy + h * 0.33, fy + h * 0.67]:
				for k in 7:
					nail(b, Vector3(hx + dir.x * lw * (0.08 + 0.14 * k), y, z), f, 0.05)
		if i == 0:
			var rx := hx + dir.x * (lw - 0.3)
			var gap := h * (0.44 if early else 0.4)
			ring(b, Vector3(rx, fy + gap, z), f, 0.1)
			fancy_lock(b, Vector3(rx, fy + gap - 0.33, z), f, 0.2, early)
	_door_back(b, w, h, lw, two, bar, hinge)
	return b.to_mesh()


## The frame for door_of: early, a round-edged lintel with knotwork; late, an arcade and zigzag.
static func frame_of(w: float, h: float, early: bool) -> ArrayMesh:
	var b := _new((4100 if early else 4600) + int(w * 100.0))
	for s: float in [-1.0, 1.0]:
		var px := s * (w * 0.5 + 0.12)
		wood(b, Vector3(px, h * 0.5, 0), Vector3(0.44, h, 0.55), Basis.IDENTITY, true)
		for z: float in [-1.0, 1.0]:
			var n := Vector3(0, 0, z)
			if early:
				for k in 2:
					peg(b, Vector3(px + (k - 0.5) * 0.22, h - 0.12, z * 0.277), n, 0.055)
				knotwork(b, Vector3(px, h * 0.5, z * 0.276), Vector3.UP, n, h * 0.62, 0.3, 7)
			else:
				chevron(b, Vector3(px, h * 0.5, z * 0.276), Vector3.UP, n, h * 0.8, 0.26, 9)
				iron(b, Vector3(px, 0.14, z * 0.279), Vector3(0.45, 0.12, 0.01))
	wood(b, Vector3(0, h + 0.23, 0), Vector3(w + 1.0, 0.46, 0.62), Basis.IDENTITY, true)
	for z: float in [-1.0, 1.0]:
		var n := Vector3(0, 0, z)
		var u := Vector3(z, 0, 0)
		if early:
			knotwork(b, Vector3(0, h + 0.23, z * 0.311), u, n, w * 0.95, 0.34, int(w * 4.0))
		else:
			arcade(b, Vector3(0, h + 0.23, z * 0.311), u, n, w + 0.7, 0.38, int(w * 3.0) + 1)
	return b.to_mesh()


## An 11th-century trestle table and a three-legged stool: thick cleft planks on splayed legs, wedged and pegged, no iron.
static func early_table(l: float, d: float, h: float) -> ArrayMesh:
	var b := _new(4200 + int(l * 100.0))
	for k in 2:
		wood(b, Vector3(0, h - 0.05, (k - 0.5) * d * 0.5), Vector3(l + (0.05 if k else 0.0), 0.1, d * 0.5 - 0.006))
	for s: float in [-1.0, 1.0]:
		wood(b, Vector3(s * l * 0.32, h - 0.13, 0), Vector3(0.13, 0.08, d * 0.88), Basis.IDENTITY, true)
		for sz: float in [-1.0, 1.0]:
			wood(b, Vector3(s * l * 0.345, (h - 0.12) * 0.5, sz * d * 0.38), Vector3(0.09, h - 0.1, 0.09), Basis(Vector3.BACK, s * 0.1) * Basis(Vector3.RIGHT, -sz * 0.13), true)
			peg(b, Vector3(s * l * 0.32, h + 0.004, sz * d * 0.3), Vector3.UP, 0.06)
	for sz: float in [-1.0, 1.0]:
		chevron(b, Vector3(0, h - 0.05, sz * (d * 0.5 - 0.002)), Vector3(sz, 0, 0), Vector3(0, 0, sz), l * 0.9, 0.09, int(l * 9.0))
	return b.to_mesh()


static func early_stool() -> ArrayMesh:
	var b := _new(4300)
	for k in 4:
		wood(b, Vector3(0, 0.43, 0), Vector3(0.42, 0.075, 0.176), Basis(Vector3.UP, PI * 0.25 * k))
	for k in 3:
		var turn_ := Basis(Vector3.UP, TAU * k / 3.0 + 0.4)
		wood(b, turn_ * Vector3(0, 0.2, 0.15), Vector3(0.06, 0.43, 0.06), turn_ * Basis(Vector3.RIGHT, -0.22), true)
		peg(b, turn_ * Vector3(0, 0.47, 0.11), Vector3.UP, 0.045)
	return b.to_mesh()


## A 12th-century lord's chair: panelled box seat with an arcade, a tall back with a rose, knobbed posts; faces +Z.
static func late_chair() -> ArrayMesh:
	var b := _new(4700)
	for sx: float in [-1.0, 1.0]:
		for sz: float in [-1.0, 1.0]:
			var ph := 1.7 if sz < 0.0 else 0.92
			var c := Vector3(sx * 0.31, 0, sz * 0.25)
			wood(b, c + Vector3(0, ph * 0.5, 0), Vector3(0.09, ph, 0.09), Basis.IDENTITY, true)
			wood(b, c + Vector3(0, ph + 0.02, 0), Vector3(0.12, 0.04, 0.12), Basis.IDENTITY, true)
			for k in 2:
				wood(b, c + Vector3(0, ph + 0.085, 0), Vector3(0.085, 0.09, 0.085), Basis(Vector3.UP, PI * 0.25 * k), true)
		wood(b, Vector3(sx * 0.31, 0.9, 0), Vector3(0.08, 0.05, 0.5), Basis.IDENTITY, true)
		wood(b, Vector3(sx * 0.31, 0.3, 0), Vector3(0.035, 0.34, 0.42))
	wood(b, Vector3(0, 0.49, 0.01), Vector3(0.6, 0.05, 0.54))
	wood(b, Vector3(0, 0.29, 0.25), Vector3(0.54, 0.35, 0.04))
	arcade(b, Vector3(0, 0.29, 0.271), Vector3.RIGHT, Vector3.BACK, 0.5, 0.31, 4)
	for k in 4:
		wood(b, Vector3(0, 0.65 + 0.284 * k, -0.25), Vector3(0.54, 0.28, 0.04))
	rose(b, Vector3(0, 1.27, -0.229), Vector3.BACK, 0.17)
	chevron(b, Vector3(0, 1.57, -0.229), Vector3.RIGHT, Vector3.BACK, 0.5, 0.1, 8)
	chevron(b, Vector3(0, 0.98, -0.229), Vector3.RIGHT, Vector3.BACK, 0.5, 0.1, 8)
	return b.to_mesh()


## The high seat of the Great Hall, 1.9 m wide and 5 m to the top of its gable: a chest under the seat with an arcade
## round it, a tall panelled back carved with a rose between two bands, posts with turned heads.
static func high_seat() -> ArrayMesh:
	var b := _new(5200)
	wood(b, Vector3(0, 0.29, 0.02), Vector3(1.56, 0.58, 1.2))
	wood(b, Vector3(0, 0.05, 0.02), Vector3(1.72, 0.1, 1.36), Basis.IDENTITY, true)
	wood(b, Vector3(0, 0.6, 0.02), Vector3(1.66, 0.05, 1.32), Basis.IDENTITY, true)
	arcade(b, Vector3(0, 0.33, 0.621), Vector3.RIGHT, Vector3.BACK, 1.44, 0.42, 7)
	for s: float in [-1.0, 1.0]:
		arcade(b, Vector3(s * 0.781, 0.33, 0.02), Vector3(0, 0, -s), Vector3(s, 0, 0), 1.1, 0.42, 5)
		wood(b, Vector3(s * 0.87, 2.2, -0.55), Vector3(0.17, 4.4, 0.2), Basis.IDENTITY, true)
		wood(b, Vector3(s * 0.87, 4.43, -0.55), Vector3(0.25, 0.07, 0.28), Basis.IDENTITY, true)
		for k in 2:
			wood(b, Vector3(s * 0.87, 4.59, -0.55), Vector3(0.17, 0.25, 0.17), Basis(Vector3.UP, PI * 0.25 * k), true)
			wood(b, Vector3(s * 0.85, 1.33, 0.56), Vector3(0.13, 0.17, 0.13), Basis(Vector3.UP, PI * 0.25 * k), true)
		wood(b, Vector3(s * 0.85, 0.9, 0.56), Vector3(0.13, 0.62, 0.13), Basis.IDENTITY, true)
		wood(b, Vector3(s * 0.85, 1.2, 0.02), Vector3(0.17, 0.08, 1.24), Basis.IDENTITY, true)
		wood(b, Vector3(s * 0.85, 0.89, 0.03), Vector3(0.06, 0.56, 1.0))
		chevron(b, Vector3(s * 0.881, 0.9, 0.03), Vector3(0, 0, -s), Vector3(s, 0, 0), 0.9, 0.3, 6)
		wood(b, Vector3(s * 0.45, 4.62, -0.55), Vector3(1.12, 0.14, 0.2), Basis(Vector3.BACK, -s * 0.52), true)   # the gable
	for k in 5:
		wood(b, Vector3(-0.624 + 0.312 * k, 2.5, -0.58), Vector3(0.306, 3.8 + 0.18 * (2 - absi(k - 2)), 0.07))
	for y: float in [1.62, 3.42, 4.28]:
		wood(b, Vector3(0, y, -0.53), Vector3(1.57, 0.13, 0.12), Basis.IDENTITY, true)
	knotwork(b, Vector3(0, 3.85, -0.544), Vector3.RIGHT, Vector3.BACK, 1.36, 0.42, 6)
	chevron(b, Vector3(0, 1.98, -0.544), Vector3.RIGHT, Vector3.BACK, 1.36, 0.32, 9)
	for s: float in [-1.0, 1.0]:
		strap(b, Vector3(s * 0.785, 1.62, -0.468), Vector3(-s, 0, 0), Vector3.BACK, 0.5, 0.07)
		strap(b, Vector3(s * 0.785, 3.42, -0.468), Vector3(-s, 0, 0), Vector3.BACK, 0.5, 0.07)
	return b.to_mesh()


# ---- the Noble Wing's woodwork ------------------------------------------------------------------

## A post that carries a floor, `h` to its underside: a square foot cut with roses, an eight-sided shaft, a cap and a
## cross-piece braced from both sides (along X).
static func post(h: float) -> ArrayMesh:
	var b := _new(6100 + int(h * 10.0))
	wood(b, Vector3(0, 0.07, 0), Vector3(0.56, 0.14, 0.56), Basis.IDENTITY, true)
	wood(b, Vector3(0, 0.55, 0), Vector3(0.4, 0.85, 0.4))
	wood(b, Vector3(0, 1.0, 0), Vector3(0.46, 0.07, 0.46), Basis.IDENTITY, true)
	for k in 4:
		var n := Basis(Vector3.UP, PI * 0.5 * k) * Vector3.BACK
		rose(b, Vector3(0, 0.57, 0) + n * 0.2, n, 0.13)
	for k in 2:
		wood(b, Vector3(0, (h + 0.55) * 0.5, 0), Vector3(0.31, h - 1.45, 0.31), Basis(Vector3.UP, PI * 0.25 * k))
	wood(b, Vector3(0, h - 0.44, 0), Vector3(0.44, 0.1, 0.44), Basis.IDENTITY, true)
	wood(b, Vector3(0, h - 0.31, 0), Vector3(0.36, 0.18, 0.36))
	wood(b, Vector3(0, h - 0.11, 0), Vector3(1.9, 0.22, 0.3), Basis.IDENTITY, true)
	for s: float in [-1.0, 1.0]:
		wood(b, Vector3(s * 0.47, h - 0.62, 0), Vector3(0.95, 0.17, 0.17), Basis(Vector3.BACK, s * 0.83))
		for z: float in [-1.0, 1.0]:
			peg(b, Vector3(s * 0.7, h - 0.11, z * 0.15), Vector3(0, 0, z), 0.04)
	return b.to_mesh()


## A great beam along X, its middle at 0, zigzags cut down both its sides.
static func beam(l: float, h: float, d: float) -> ArrayMesh:
	var b := _new(6200 + int(l * 10.0))
	wood(b, Vector3.ZERO, Vector3(l, h, d))
	for z: float in [-1.0, 1.0]:
		chevron(b, Vector3(0, 0, z * d * 0.5), Vector3(z, 0, 0), Vector3(0, 0, z), l * 0.98, h * 0.6, int(l * 2.4))
	return b.to_mesh()


## The parapet of an upper floor along X: posts with turned caps, boards cut with a row of round arches between two rails.
static func parapet(l: float, h: float) -> ArrayMesh:
	var b := _new(6300 + int(l * 10.0))
	var n := maxi(1, roundi(l / 2.0))
	var bay := l / n
	for k in n + 1:
		var x := clampf(bay * k - l * 0.5, -l * 0.5 + 0.075, l * 0.5 - 0.075)
		wood(b, Vector3(x, h * 0.5 + 0.03, 0), Vector3(0.15, h + 0.06, 0.15), Basis.IDENTITY, true)
		wood(b, Vector3(x, h + 0.08, 0), Vector3(0.2, 0.045, 0.2), Basis.IDENTITY, true)
		for j in 2:
			wood(b, Vector3(x, h + 0.16, 0), Vector3(0.13, 0.13, 0.13), Basis(Vector3.UP, PI * 0.25 * j), true)
	wood(b, Vector3(0, h - 0.03, 0), Vector3(l - 0.1, 0.09, 0.17), Basis.IDENTITY, true)
	wood(b, Vector3(0, 0.07, 0), Vector3(l - 0.1, 0.14, 0.12), Basis.IDENTITY, true)
	for k in n:
		var x := bay * (k + 0.5) - l * 0.5
		for j in 3:
			wood(b, Vector3(x, 0.14 + (h - 0.215) * (j + 0.5) / 3.0, 0), Vector3(bay - 0.14, (h - 0.215) / 3.0 - 0.004, 0.05))
		for z: float in [-1.0, 1.0]:
			arcade(b, Vector3(x, 0.14 + (h - 0.215) * 0.5, z * 0.025), Vector3(z, 0, 0), Vector3(0, 0, z), bay - 0.24, h - 0.36, 7)
	return b.to_mesh()


## A straight oak stair: it climbs `rise` along +Z over `run`, `w` wide, with a boarded balustrade on its `side` (+1 or
## -1 along X) and posts under it.
static func stair(w: float, run: float, rise: float, side: float) -> ArrayMesh:
	var b := _new(6400 + int(run * 10.0))
	var steps := maxi(2, int(rise / 0.28))
	var tread := run / steps
	var up := rise / steps
	for k in steps:
		wood(b, Vector3(0, up * (k + 1) - 0.03, tread * (k + 0.5) - 0.02), Vector3(w - 0.06, 0.06, tread + 0.05))
	var ang := atan2(rise, run)
	var tilt := Basis(Vector3.RIGHT, -ang)
	var on := func(z: float, lift: float, x: float) -> Vector3:   # `lift` straight up from the steps' noses
		return Vector3(x, z * rise / run + up + lift, z)
	var hyp := run / cos(ang)
	for s: float in [-1.0, 1.0]:
		for k in 3:
			var c: Vector3 = on.call((run - 0.55) * (k + 0.5) / 3.0 - 0.02, -0.22, s * (w * 0.5 - 0.035))   # they end under the upper floor's edge
			wood(b, c, Vector3(0.09, 0.42, hyp * (1.0 - 0.55 / run) / 3.0 + (0.02 if k == 1 else 0.0)), tilt)
			chevron(b, c + Vector3(s * 0.045, 0, 0), tilt * Vector3(0, 0, -s), Vector3(s, 0, 0), hyp / 3.0 - 0.3, 0.26, 9)
		var z := 2.0
		while z < run:
			var top: float = (on.call(z, -0.36, 0.0) as Vector3).y
			var x := s * (w * 0.5 - 0.1)
			wood(b, Vector3(x, top * 0.5, z), Vector3(0.18, top, 0.18), Basis.IDENTITY, true)
			wood(b, Vector3(x, 0.06, z), Vector3(0.28, 0.12, 0.28), Basis.IDENTITY, true)
			if top > 2.0:
				wood(b, Vector3(x, top - 0.55, z + 0.36), Vector3(0.11, 0.95, 0.11), Basis(Vector3.RIGHT, 0.72))
			z += 2.6
	# Beams across, from post to post.
	for z: float in [4.6, 7.2, 9.8]:
		if z < run:
			var top: float = (on.call(z, -0.5, 0.0) as Vector3).y
			wood(b, Vector3(0, top, z), Vector3(w - 0.2, 0.18, 0.14), Basis.IDENTITY, true)
	var rx := side * (w * 0.5 + 0.15)
	var z0 := -0.52
	var z1 := run + 0.02
	var len := (z1 - z0) / cos(ang)
	var mid := (z0 + z1) * 0.5
	for k in 3:
		var zc := lerpf(z0, z1, (k + 0.5) / 3.0)
		wood(b, on.call(zc, 1.1, rx), Vector3(0.17, 0.1, len / 3.0 + 0.004 * k), tilt, true)
		wood(b, on.call(zc, -0.12, rx), Vector3(0.12, 0.16, len / 3.0 + 0.004 * k), tilt, true)
		for j in 3:
			wood(b, on.call(zc, 0.13 + 0.345 * j, rx), Vector3(0.05, 0.337 * cos(ang), len / 3.0 - 0.004), tilt)
	for s: float in [-1.0, 1.0]:
		for k in 4:
			chevron(b, on.call(lerpf(z0, z1, (k + 0.5) / 4.0), 0.49, rx + s * 0.025), tilt * Vector3(0, 0, -s), Vector3(s, 0, 0), len * 0.25 - 0.2, 0.6, 7)
	for k in 5:
		var at: Vector3 = on.call(lerpf(z0, z1, k / 4.0), 0.0, rx)
		var foot := -0.28 if k else -at.y
		var h := 1.22 - foot
		wood(b, at + Vector3(0, foot + h * 0.5, 0), Vector3(0.16, h, 0.16), Basis.IDENTITY, true)
		wood(b, at + Vector3(0, 1.24, 0), Vector3(0.22, 0.05, 0.22), Basis.IDENTITY, true)
		for j in 2:
			wood(b, at + Vector3(0, 1.33, 0), Vector3(0.14, 0.14, 0.14), Basis(Vector3.UP, PI * 0.25 * j), true)
	return b.to_mesh()


## A pew `l` long: a plank seat between carved ends with round heads, a boarded back cut with arches behind. Faces +Z.
static func pew(l: float) -> ArrayMesh:
	var b := _new(6500 + int(l * 100.0))
	wood(b, Vector3(0, 0.475, 0.0), Vector3(l - 0.1, 0.07, 0.46))
	wood(b, Vector3(0, 0.36, 0.19), Vector3(l - 0.1, 0.16, 0.035), Basis.IDENTITY, true)
	for k in 2:
		wood(b, Vector3(0, 0.63 + 0.225 * k, -0.235), Vector3(l - 0.1, 0.222, 0.04))
	wood(b, Vector3(0, 0.29, -0.235), Vector3(l - 0.1, 0.42, 0.04), Basis.IDENTITY, true)
	wood(b, Vector3(0, 1.0, -0.235), Vector3(l - 0.06, 0.075, 0.1), Basis.IDENTITY, true)
	arcade(b, Vector3(0, 0.74, -0.256), Vector3.LEFT, Vector3.FORWARD, l - 0.4, 0.4, roundi(l / 0.36))
	for s: float in [-1.0, 1.0]:
		var x := s * (l * 0.5 - 0.045)
		wood(b, Vector3(x, 0.06, 0), Vector3(0.12, 0.12, 0.64), Basis.IDENTITY, true)
		wood(b, Vector3(x, 0.4, 0), Vector3(0.09, 0.62, 0.54))
		wood(b, Vector3(x, 0.92, -0.16), Vector3(0.09, 0.44, 0.22))
		for k in 3:   # the curved shoulder between the arm and the tall back
			wood(b, Vector3(x, 0.735 + 0.05 * k, 0.12 - 0.075 * k), Vector3(0.088, 0.1, 0.26 - 0.05 * k))
		for k in 4:   # the round head
			wood(b, Vector3(x, 1.18, -0.16), Vector3(0.1, 0.26, 0.108), Basis(Vector3.RIGHT, PI * 0.25 * k), true)
		for n: float in [-1.0, 1.0]:
			rose(b, Vector3(x + n * 0.05, 1.18, -0.16), Vector3(n, 0, 0), 0.09)
		rose(b, Vector3(x + s * 0.045, 0.42, 0.02), Vector3(s, 0, 0), 0.17)
		for y: float in [0.475, 0.9]:
			peg(b, Vector3(x + s * 0.045, y, -0.2), Vector3(s, 0, 0), 0.035)
	return b.to_mesh()


## A press, `w` wide, 3.2 m high and 0.6 m deep: a cupboard with two strapped doors below, open shelves above (their
## boards' tops at 1.24, 1.81 and 2.37) under a zigzag frieze. Its foot's middle is at 0, its front at +Z.
static func press(w: float) -> ArrayMesh:
	var b := _new(6500 + int(w * 100.0))
	for s: float in [-1.0, 1.0]:
		wood(b, Vector3(s * (w * 0.5 - 0.035), 1.6, 0), Vector3(0.07, 3.1, 0.56))
		wood(b, Vector3(s * (w * 0.5 - 0.04), 1.6, 0.27), Vector3(0.1, 3.1, 0.06), Basis.IDENTITY, true)
	var n := maxi(3, roundi(w / 0.32))
	for k in n:
		wood(b, Vector3((k + 0.5) * (w - 0.1) / n - (w - 0.1) * 0.5, 1.6, -0.27), Vector3((w - 0.1) / n - 0.004, 3.1, 0.04))
	wood(b, Vector3(0, 2.1, -0.18), Vector3(w - 0.12, 1.74, 0.03), Basis.IDENTITY, true)   # the shelves' back: near enough to the front that the solid box shows
	wood(b, Vector3(0, 0.07, 0.01), Vector3(w + 0.03, 0.14, 0.62), Basis.IDENTITY, true)
	wood(b, Vector3(0, 1.21, 0.02), Vector3(w + 0.03, 0.06, 0.64), Basis.IDENTITY, true)
	for y: float in [1.79, 2.35]:
		wood(b, Vector3(0, y, 0), Vector3(w - 0.12, 0.04, 0.5))
	wood(b, Vector3(0, 2.98, 0.25), Vector3(w - 0.12, 0.24, 0.05))
	wood(b, Vector3(0, 3.0, 0), Vector3(w - 0.12, 0.04, 0.5))
	chevron(b, Vector3(0, 2.98, 0.275), Vector3.RIGHT, Vector3.BACK, w - 0.2, 0.2, int(w * 6.0))
	wood(b, Vector3(0, 3.15, 0.01), Vector3(w + 0.08, 0.1, 0.66), Basis.IDENTITY, true)
	var dw := (w - 0.14) * 0.5
	for s: float in [-1.0, 1.0]:
		for k in 2:
			wood(b, Vector3(s * dw * (0.25 + 0.5 * k), 0.66, 0.24), Vector3(dw * 0.5 - 0.004, 1.0, 0.045))
		wood(b, Vector3(0, 0.66, 0.2), Vector3(w - 0.12, 1.02, 0.02), Basis.IDENTITY, true)
		for y: float in [0.36, 0.96]:
			strap(b, Vector3(s * (dw - 0.01), y, 0.2625), Vector3(-s, 0, 0), Vector3.BACK, dw * 0.72, 0.055)
		rose(b, Vector3(s * dw * 0.5, 0.66, 0.2625), Vector3.BACK, 0.12)
	lock_plate(b, Vector3(0.0, 0.7, 0.2625), Vector3.BACK, 0.13)
	ring(b, Vector3(-0.12, 0.7, 0.2625), Vector3.BACK, 0.05)
	return b.to_mesh()


## Sample panels of the two ages for the reference sheets (0.95 x 0.7 m, round their middle).
static func sample_of(kind: String) -> ArrayMesh:
	var b := _new(5000 + kind.hash() % 900, -4.0)
	var z := 0.03
	var f := Vector3.BACK
	var early := kind.begins_with("e_")
	var n := 2 if early else 4
	var carved := kind in ["e_knot", "e_chevron", "l_arcade", "l_grid_rose"]
	for k in n:
		var step := (0.7 if carved else 0.95) / n
		var off := (k - (n - 1) * 0.5) * step
		if carved:
			wood(b, Vector3(0, off, 0), Vector3(0.95, step - 0.005, 0.06), Basis.IDENTITY, early)
		else:
			wood(b, Vector3(off, 0, 0), Vector3(step - 0.005, 0.7, 0.06), Basis.IDENTITY, early)
	match kind:
		"e_strap":
			forked_strap(b, Vector3(-0.44, 0, z), Vector3.RIGHT, f, 0.84, 0.1)
		"e_hinge":
			c_hinge(b, Vector3(-0.38, 0, z), Vector3.RIGHT, f, 0.22, 0.085)
			forked_strap(b, Vector3(-0.44, 0, z), Vector3.RIGHT, f, 0.84, 0.08)
		"e_lock":
			fancy_lock(b, Vector3(0.16, 0, z), f, 0.3, true)
			for y: float in [-0.24, 0.0, 0.24]:
				round_nail(b, Vector3(-0.28, y, z), f, 0.09)
		"e_knot":
			knotwork(b, Vector3(0, 0.175, z), Vector3.RIGHT, f, 0.88, 0.26, 5)
			knotwork(b, Vector3(0, -0.175, z), Vector3.RIGHT, f, 0.88, 0.26, 5)
		"e_chevron":
			chevron(b, Vector3(0, 0.175, z), Vector3.RIGHT, f, 0.88, 0.26, 6)
			chevron(b, Vector3(0, -0.175, z), Vector3.RIGHT, f, 0.88, 0.26, 10)
		"l_strap":
			branched_strap(b, Vector3(-0.44, 0, z), Vector3.RIGHT, f, 0.74, 0.075, 3)
		"l_hinge":
			crescent(b, Vector3(-0.34, 0, z), Vector3.RIGHT, f, 0.17, 0.08)
			strap(b, Vector3(-0.44, 0, z), Vector3.RIGHT, f, 0.6, 0.08, 1.3)
			leaf(b, Vector3(0.18, 0, z), Vector3.RIGHT, f, 0.09)
		"l_lock":
			fancy_lock(b, Vector3(0, 0, z), f, 0.32, false)
		"l_arcade":
			arcade(b, Vector3(0, 0, z), Vector3.RIGHT, f, 0.9, 0.56, 5)
		"l_grid_rose":
			for x: float in [-0.31, 0.0, 0.31]:
				rose(b, Vector3(x, 0.02, z), f, 0.12)
			chevron(b, Vector3(0, 0.26, z), Vector3.RIGHT, f, 0.9, 0.11, 12)
			chevron(b, Vector3(0, -0.24, z), Vector3.RIGHT, f, 0.9, 0.11, 12)
	return b.to_mesh()
