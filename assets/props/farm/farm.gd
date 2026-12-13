extends RefCounted
## Farm and rural, FM01-FM07 (see assets/props/MANIFEST.md). Real-world size, meters, +Y up.
## Origins: centre of the base on y = 0. Weathered grey wood, rusted iron, dull straw.

const HK := preload("res://assets/hideout/Materials/kit.gd")
const K := preload("res://assets/outpost/materials/outpost_kit.gd")
const MK := preload("res://assets/outpost/market/market.gd")


# ---------------------------------------------------------------- materials

static func wood() -> StandardMaterial3D:
	return K.painted("fm_wood", "oak_weathered", 1.6, {"rough": 0.95, "spec": 0.1, "tint": Color(0.74, 0.68, 0.6)})


## Fresh-cut wood of tool handles, worn pale where hands hold it.
static func handle() -> StandardMaterial3D:
	return K.painted("fm_handle", "oak_weathered", 0.6, {"rough": 0.9, "spec": 0.1, "tint": Color(0.95, 0.85, 0.7)})


static func rust() -> StandardMaterial3D:
	return K.painted("fm_rust", "iron", 0.5, {"rough": 0.85, "metal": 0.2, "spec": 0.25, "tint": Color(1.25, 0.88, 0.7)})


## Old hay: round 6 (late summer, dark): grey, flat and dull, no gold left in it.
static func hay() -> StandardMaterial3D:
	return K.painted("fm_hay", "thatch", 0.32, {"rough": 1.0, "spec": 0.05, "tint": Color(0.6, 0.57, 0.46)})


## Standing grain left in the field: round 6, grey-brown and blighted, never golden.
static func wheat() -> StandardMaterial3D:
	return K.painted("fm_wheat", "thatch", 0.4, {"rough": 1.0, "spec": 0.05, "tint": Color(0.64, 0.58, 0.43)})


## Mouldy, rotted straw: dark grey-green-brown. Used on some sheaves and on the damp side of the hay.
static func rot() -> StandardMaterial3D:
	return K.painted("fm_rot", "thatch", 0.4, {"rough": 1.0, "spec": 0.03, "tint": Color(0.42, 0.42, 0.33)})


# ---------------------------------------------------------------- parts

## A spoked wheel with its axis along X, centre at c, radius r.
static func _wheel(b: HK.MB, c: Vector3, r: float, spokes := 8) -> void:
	var w := wood()
	K.ring(b, w, c, Vector3.RIGHT, r, 0.05, 14, 4)
	K.ring(b, rust(), c, Vector3.RIGHT, r + 0.03, 0.012, 14, 3)
	b.cyl(w, c + Vector3(-0.09, 0, 0), c + Vector3(0.09, 0, 0), 0.075, 0.075, 7, 0.04)
	for i in spokes:
		var a := TAU * float(i) / spokes
		b.cyl(w, c + Vector3(0, cos(a) * 0.06, sin(a) * 0.06), c + Vector3(0, cos(a) * r, sin(a) * r), 0.03, 0.024, 5, 0.04, false)


## A bundle of straw or grain stalks: a tapered cylinder with a flared head.
static func _sheaf(b: HK.MB, base: Vector3, top: Vector3, r: float, seed_: int) -> void:
	var m := rot() if seed_ % 3 == 0 else wheat()  # round 6: some of the sheaves have rotted in the damp
	b.cyl(m, base, top, r, r * 0.55, 7, 0.1)
	b.blob(m, top, Vector3(r * 1.25, r * 1.0, r * 1.25), seed_, 0.22, 1.5, 4, 8)
	K.ring(b, K.rope(), base.lerp(top, 0.42), (top - base).normalized(), r * 0.88, 0.011, 8, 3)


# ---------------------------------------------------------------- assets

## FM01: a hay wain: a big farm wagon with a heaped load of old hay, standing with its shafts down.
## Four spoked wheels, ladder rails, 4.6 m long (shafts along +Z), 2.2 m high. Solid.
static func hay_wain() -> Node3D:
	var b := HK.MB.new(5001)
	var w := wood()
	var ir := rust()
	# Bed: two long bearers, cross planks, the sideboards.
	for sx in [-0.78, 0.78]:
		b.box(w, Vector3(sx, 0.88, 0.0), Vector3(0.1, 0.12, 3.3), Basis(), 0.01)
	for i in 12:
		b.box(w, Vector3(0, 0.96, -1.5 + 0.27 * i), Vector3(1.7, 0.05, 0.22), Basis(), 0.008)
	# Axles and wheels: big at the back, small at the front.
	b.cyl(w, Vector3(-0.98, 0.6, -0.9), Vector3(0.98, 0.6, -0.9), 0.06, 0.06, 6, 0.03)
	b.cyl(w, Vector3(-0.98, 0.4, 1.1), Vector3(0.98, 0.4, 1.1), 0.05, 0.05, 6, 0.03)
	for sx in [-1.0, 1.0]:
		_wheel(b, Vector3(sx * 1.03, 0.6, -0.9), 0.6)
		_wheel(b, Vector3(sx * 1.0, 0.4, 1.1), 0.4, 6)
		# Bearer blocks between the axles and the bed.
		b.box(w, Vector3(sx * 0.78, 0.74, -0.9), Vector3(0.12, 0.2, 0.2))
		b.box(w, Vector3(sx * 0.78, 0.7, 1.1), Vector3(0.12, 0.2, 0.2))
	# Shafts: two long poles from under the bed forward, tips resting on the ground.
	for sx in [-0.55, 0.55]:
		b.cyl(w, Vector3(sx, 0.86, 0.9), Vector3(sx, 0.07, 3.1), 0.055, 0.045, 6, 0.05)
	b.cyl(w, Vector3(-0.55, 0.3, 2.45), Vector3(0.55, 0.3, 2.45), 0.03, 0.03, 5)
	# Ladder rails front and back, leaning out over the load.
	for end in [-1.0, 1.0]:
		var z: float = 1.65 * end
		for sx in [-0.78, 0.78]:
			b.cyl(w, Vector3(sx, 0.95, z * 0.94), Vector3(sx * 1.05, 2.0, z * 1.1), 0.035, 0.03, 5, 0.04)
		for h in [1.3, 1.65]:
			var k: float = (h - 0.95) / 1.05
			b.cyl(w, Vector3(-0.78 * (1.0 + 0.05 * k), h, z * (0.94 + 0.16 * k)), Vector3(0.78 * (1.0 + 0.05 * k), h, z * (0.94 + 0.16 * k)), 0.025, 0.025, 5)
	for sx in [-0.88, 0.88]:
		b.cyl(w, Vector3(sx, 1.15, -1.55), Vector3(sx, 1.15, 1.55), 0.03, 0.03, 5, 0.04)
	b.cyl(w, Vector3(0, 2.08, -1.8), Vector3(0, 2.08, 1.8), 0.025, 0.025, 5)
	# The load: a heaped, sagging mound of old hay, bulging over the sides, with loose wisps.
	var hm := hay()
	b.blob(hm, Vector3(0, 1.55, 0.0), Vector3(1.0, 0.72, 1.75), 5002, 0.14, 1.3, 8, 14)
	b.blob(hm, Vector3(0.1, 1.95, -0.2), Vector3(0.7, 0.4, 1.2), 5003, 0.2, 1.4, 6, 10)
	b.blob(hm, Vector3(-0.9, 1.0, 0.3), Vector3(0.28, 0.2, 0.7), 5004, 0.25, 1.4, 4, 8)
	b.blob(hm, Vector3(0.95, 1.1, -0.5), Vector3(0.25, 0.22, 0.6), 5005, 0.25, 1.4, 4, 8)
	b.blob(rot(), Vector3(-0.5, 1.75, 0.55), Vector3(0.45, 0.32, 0.6), 5008, 0.2, 1.4, 5, 9)  # round 6: a rotted, sunken patch on the load
	b.blob(hm, Vector3(0.4, 0.04, 1.9), Vector3(0.5, 0.08, 0.35), 5006, 0.3, 1.5, 3, 8, Basis(), false, 0.0)
	b.blob(hm, Vector3(-1.5, 0.04, -0.6), Vector3(0.4, 0.07, 0.3), 5007, 0.3, 1.5, 3, 8, Basis(), false, 0.0)
	return K.asset("FM01_hay_wain", b, [["box", Vector3(0, 1.1, 0.0), Vector3(2.1, 2.1, 3.7)], ["box", Vector3(0, 0.45, 2.0), Vector3(1.3, 0.8, 2.3)]])


## FM02: a round hay rick: a thatched stack of hay on a ring of old logs, a pole through its heart.
## 2.6 m across, 3.0 m high. Solid.
static func hay_rick() -> Node3D:
	var b := HK.MB.new(5010)
	var w := wood()
	var hm := hay()
	# A ring of stout logs keeps the hay off the damp ground.
	for i in 9:
		var a := TAU * float(i) / 9.0
		b.cyl(w, Vector3(cos(a) * 1.05, 0.1, sin(a) * 1.05) - Vector3(sin(a), 0, -cos(a)) * 0.26, Vector3(cos(a) * 1.05, 0.1, sin(a) * 1.05) + Vector3(sin(a), 0, -cos(a)) * 0.26, 0.1, 0.1, 6, 0.08)
	b.push(Transform3D(Basis(), Vector3(0, 0.12, 0)))
	b.lathe(hm, PackedVector2Array([Vector2(0.0005, 0.0), Vector2(1.2, 0.0), Vector2(1.38, 0.5), Vector2(1.3, 1.0), Vector2(1.0, 1.55), Vector2(0.6, 2.1), Vector2(0.28, 2.55), Vector2(0.0005, 2.85)]), 14, true)
	b.pop()
	# Lumpy, slumped hay over the smooth shape so the outline is ragged.
	for i in 7:
		var a := TAU * float(i) / 7.0 + 0.4
		b.blob(hm, Vector3(cos(a) * 1.05, 0.5 + 0.35 * (i % 3), sin(a) * 1.05), Vector3(0.45, 0.4, 0.45), 5011 + i, 0.3, 1.3, 4, 8)
	for i in 3:  # round 6: black mould where the thatch has let the rain in
		var a := TAU * float(i) / 3.0 + 1.1
		b.blob(rot(), Vector3(cos(a) * 1.0, 0.9 + 0.5 * i, sin(a) * 1.0), Vector3(0.4, 0.32, 0.4), 5020 + i, 0.2, 1.3, 4, 8)
	b.cyl(w, Vector3(0, 2.7, 0), Vector3(0.02, 3.3, 0.02), 0.04, 0.025, 5, 0.03)
	for i in 5:
		var a := TAU * float(i) / 5.0 + 0.2
		b.cyl(K.rope(), Vector3(cos(a) * 0.12, 3.0, sin(a) * 0.12), Vector3(cos(a) * 0.55, 1.7, sin(a) * 0.55), 0.012, 0.012, 3)
	return K.asset("FM02_hay_rick", b, [["cyl", Vector3(0, 1.4, 0), 1.2, 2.7]])


## FM03: a scythe lying on the ground, the long curved snath with two grips and the blade out at the end.
## 2.4 m long.
static func scythe() -> Node3D:
	var b := HK.MB.new(5020)
	var hm := handle()
	var ir := rust()
	# The snath: a gentle S-curve in plan, in short straight pieces.
	var prev := Vector3(-1.1, 0.03, 0.12)
	for i in range(1, 9):
		var t := float(i) / 8.0
		var p := Vector3(-1.1 + 1.8 * t, 0.03, 0.12 * cos(t * PI) - 0.04 * sin(t * TAU))
		b.cyl(hm, prev, p, 0.022, 0.02, 5, 0.03, true)
		prev = p
	# Two cross grips (nibs).
	b.cyl(hm, Vector3(-0.5, 0.03, 0.02), Vector3(-0.5, 0.03, -0.24), 0.017, 0.015, 5)
	b.cyl(hm, Vector3(-0.8, 0.03, 0.1), Vector3(-0.8, 0.12, 0.3), 0.015, 0.013, 5)
	# The blade: a long thin curve getting narrower to the point, flat on the ground.
	b.box(ir, Vector3(0.74, 0.03, -0.1), Vector3(0.05, 0.05, 0.12), Basis(), 0.0)
	var p0 := Vector3(0.78, 0.034, -0.02)
	for i in 7:
		var t := float(i) / 7.0
		var p1 := Vector3(0.78 + 0.62 * (i + 1) / 7.0, 0.034, -0.02 - 0.2 * pow((i + 1) / 7.0, 1.6))
		var wdt := lerpf(0.085, 0.012, t)
		var dir := p1 - p0
		var yaw := atan2(-dir.z, dir.x)
		b.box(ir, (p0 + p1) * 0.5, Vector3(dir.length() + 0.01, 0.008, wdt), Basis(Vector3.UP, yaw), 0.0)
		p0 = p1
	return K.asset("FM03_scythe", b, [])


## FM04: a pitchfork stuck in the ground, leaning back: a three-tine iron head on a long ash shaft. 1.6 m.
static func pitchfork() -> Node3D:
	var b := HK.MB.new(5030)
	var hm := handle()
	var ir := rust()
	b.push(Transform3D(Basis(Vector3.RIGHT, -0.22) * Basis(Vector3.UP, 0.4), Vector3(0, -0.04, 0)))
	for sx in [-0.07, 0.0, 0.07]:
		b.cyl(ir, Vector3(sx, 0.0, 0), Vector3(sx, 0.3, 0), 0.004, 0.011, 4, 0.0)
	b.box(ir, Vector3(0, 0.32, 0), Vector3(0.18, 0.025, 0.03))
	b.cyl(ir, Vector3(0, 0.33, 0), Vector3(0, 0.46, 0), 0.025, 0.02, 5)
	b.cyl(hm, Vector3(0, 0.44, 0), Vector3(0, 1.7, 0), 0.02, 0.022, 6, 0.04)
	b.pop()
	# A little turned-up earth where it went in.
	b.blob(K.earth_floor(), Vector3(0.04, 0.0, -0.02), Vector3(0.14, 0.04, 0.12), 5031, 0.3, 1.5, 3, 7, Basis(), false, 0.0)
	return K.asset("FM04_pitchfork", b, [])


## FM05: a hay rake lying on the ground, teeth up: a wide toothed head, a long handle, two braces. 2.1 m.
static func hay_rake() -> Node3D:
	var b := HK.MB.new(5040)
	var w := wood()
	var hm := handle()
	b.box(w, Vector3(0, 0.05, 0.0), Vector3(0.9, 0.05, 0.05), Basis(), 0.004)
	for i in 11:
		var x := -0.4 + 0.08 * i
		b.cyl(w, Vector3(x, 0.05, 0), Vector3(x, 0.19, 0.0), 0.011, 0.007, 4)
	b.cyl(hm, Vector3(0, 0.05, 0.02), Vector3(0.0, 0.05, -1.7), 0.02, 0.018, 6, 0.04)
	for sx in [-0.14, 0.14]:
		b.cyl(w, Vector3(sx * 1.9, 0.05, 0.0), Vector3(0.0, 0.05, -0.5), 0.012, 0.012, 4)
	return K.asset("FM05_hay_rake", b, [])


## FM06: a wheat stook: eight sheaves stood on their butts and leaned together, capped with two more.
## 1.2 m high, 0.9 m across.
static func wheat_stook() -> Node3D:
	var b := HK.MB.new(5050)
	for i in 8:
		var a := TAU * float(i) / 8.0 + 0.2
		var base := Vector3(cos(a) * 0.26, 0.0, sin(a) * 0.26)
		var top := Vector3(cos(a) * 0.07, 1.05 + 0.04 * (i % 2), sin(a) * 0.07)
		_sheaf(b, base, top, 0.11, 5051 + i)
	# The cap: two sheaves laid across the top, ears hanging down the sides.
	for k in 2:
		var a := 0.5 + k * 1.3
		var p := Vector3(0, 1.1, 0)
		_sheaf(b, p + Vector3(cos(a) * 0.32, -0.12, sin(a) * 0.32), p - Vector3(cos(a) * 0.3, 0.0, sin(a) * 0.3), 0.1, 5070 + k)
	return K.asset("FM06_wheat_stook", b, [])


## FM07: a stack of cut sheaves lying in layers (4, 3, 2, 1), ears all one way, each tied round the middle.
## 1.1 m long, 1.1 m wide, 0.55 m high. No collision.
static func sheaf_stack() -> Node3D:
	var b := HK.MB.new(5060)
	var m := wheat()
	var n := 4
	var y := 0.1
	var s := 100
	while n > 0:
		for i in n:
			var z := (float(i) - (n - 1) * 0.5) * 0.25
			var jig := sin(float(i) * 2.3 + n) * 0.04
			var a := Vector3(-0.5 + jig, y, z)
			var c := Vector3(0.52 + jig, y + 0.015, z + jig * 0.5)
			b.cyl(m, a, c, 0.06, 0.12, 7, 0.1)
			b.blob(m, c + Vector3(0.05, 0, 0), Vector3(0.14, 0.1, 0.13), 5060 + s, 0.2, 1.5, 4, 8)
			K.ring(b, K.rope(), a.lerp(c, 0.45), Vector3.RIGHT, 0.1, 0.01, 8, 3)
			s += 1
		n -= 1
		y += 0.13
	return K.asset("FM07_sheaf_stack", b, [])


## FM08: two burlap grain sacks on the ground, one standing, one slumped. Loose, small: no collision (the hideout
## `sack_grain` / `sack_slumped` are solid, which walled in the mill yard; round 6).
static func loose_sacks() -> Node3D:
	var b := HK.MB.new(5080)
	MK.sack(b, Vector3(0, 0, 0), 0.95, 85)
	MK.sack(b, Vector3(0.5, 0, 0.3), 0.85, 86, true)
	return K.asset("FM08_loose_sacks", b, [])
