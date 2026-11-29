extends RefCounted
## Lighting and fire, LT01-LT07 (see assets/props/MANIFEST.md). Real-world size, meters, +Y up.
## Origins: centre of the base on y = 0; the hanging fire basket hangs from its origin.
## Fires and lights come from the hideout kit (HK.fire_fx) and the outpost kit (flicker_light).

const HK := preload("res://assets/hideout/Materials/kit.gd")
const K := preload("res://assets/outpost/materials/outpost_kit.gd")
const CPA := preload("res://assets/outpost/castle_approach/castle_approach.gd")


## A chain of small links hanging from a down to c (links alternate their plane).
## Grey, dirty limestone for plinths and footings.
static func stone() -> StandardMaterial3D:
	return K.painted("limestone_dark", "limestone", 1.0, {"rough": 0.95, "spec": 0.15, "tint": Color(0.5, 0.47, 0.44)})


static func chain(b: HK.MB, m: Material, a: Vector3, c: Vector3, link := 0.06) -> void:
	var n := maxi(int(a.distance_to(c) / link), 1)
	for i in n:
		var p := a.lerp(c, (float(i) + 0.5) / n)
		var ax := Vector3.RIGHT if i % 2 == 0 else Vector3.BACK
		K.ring(b, m, p, ax, link * 0.42, 0.005, 6, 3)


## The iron cage of a fire basket: bowed vertical bars between two rings, a floor of coals.
## bottom/top: the y of the ring centres; r0, r1, r2: radius at the bottom, belly and rim.
static func _cage(b: HK.MB, ir: Material, y0: float, y1: float, r0: float, r1: float, r2: float, bars := 10) -> void:
	var ym := lerpf(y0, y1, 0.45)
	for i in bars:
		var a := TAU * float(i) / bars
		var d := Vector3(cos(a), 0, sin(a))
		b.cyl(ir, d * r0 + Vector3(0, y0, 0), d * r1 + Vector3(0, ym, 0), 0.011, 0.011, 4)
		b.cyl(ir, d * r1 + Vector3(0, ym, 0), d * r2 + Vector3(0, y1, 0), 0.011, 0.011, 4)
	K.ring(b, ir, Vector3(0, y0, 0), Vector3.UP, r0, 0.013, 12, 4)
	K.ring(b, ir, Vector3(0, ym, 0), Vector3.UP, r1, 0.01, 12, 4)
	K.ring(b, ir, Vector3(0, y1, 0), Vector3.UP, r2, 0.014, 12, 4)
	b.disc(ir, y0 + 0.01, r0, 10)
	b.blob(HK.ember(), Vector3(0, y0 + 0.05, 0), Vector3(r0 * 0.9, 0.05, r0 * 0.9), 31, 0.3, 2.0, 3, 8)
	for i in 5:
		var a := float(i) * 1.3
		b.cyl(K.oak("weathered"), Vector3(cos(a) * r0 * 0.5, y0 + 0.04, sin(a) * r0 * 0.5), Vector3(cos(a + 2.4) * r0 * 0.4, y0 + 0.15, sin(a + 2.4) * r0 * 0.4), 0.025, 0.02, 5, 0.1)


## LT01: fire basket: a slatted iron cage on three legs, logs burning inside. 0.95 m.
static func fire_basket() -> Node3D:
	var b := HK.MB.new(3001)
	var ir := K.iron()
	for i in 3:
		var a := TAU * float(i) / 3.0 + 0.4
		var d := Vector3(cos(a), 0, sin(a))
		b.cyl(ir, d * 0.26, d * 0.12 + Vector3(0, 0.5, 0), 0.022, 0.016, 5, 0.04)
	K.ring(b, ir, Vector3(0, 0.22, 0), Vector3.UP, 0.19, 0.01, 12, 4)
	_cage(b, ir, 0.5, 0.95, 0.12, 0.2, 0.24)
	var root := K.asset("LT01_fire_basket", b, [["cyl", Vector3(0, 0.5, 0), 0.26, 1.0]])
	HK.fire_fx(root, Vector3(0, 0.66, 0), 0.7, 2.6, false)
	return root


## LT02: hanging fire basket: a smaller cage on a chain, hung from its origin. 1.0 m below.
static func hanging_fire_basket() -> Node3D:
	var b := HK.MB.new(3002)
	var ir := K.iron()
	chain(b, ir, Vector3.ZERO, Vector3(0, -0.5, 0))
	for i in 3:
		var a := TAU * float(i) / 3.0
		var d := Vector3(cos(a), 0, sin(a))
		b.cyl(ir, Vector3(0, -0.5, 0), d * 0.17 + Vector3(0, -0.7, 0), 0.009, 0.009, 4)
	_cage(b, ir, -1.0, -0.7, 0.1, 0.15, 0.17, 8)
	K.ring(b, ir, Vector3(0, -0.5, 0), Vector3.RIGHT, 0.03, 0.007, 6, 3)
	var root := K.asset("LT02_hanging_fire_basket", b, [])
	HK.fire_fx(root, Vector3(0, -0.88, 0), 0.5, 2.0, false)
	return root


## LT03: bowl brazier on a stacked-stone plinth: a wide iron bowl, fire heaped in it. 1.15 m.
static func plinth_brazier() -> Node3D:
	var b := HK.MB.new(3003)
	var st := stone()
	var ir := K.iron()
	b.cyl(st, Vector3(0, 0, 0), Vector3(0, 0.3, 0), 0.46, 0.43, 8, 0.05)
	b.cyl(st, Vector3(0, 0.3, 0), Vector3(0, 0.58, 0), 0.36, 0.33, 8, 0.06)
	for i in 8:
		var a := TAU * float(i) / 8.0 + 0.2
		b.blob(st, Vector3(cos(a) * 0.47, 0.05, sin(a) * 0.47), Vector3(0.11, 0.09, 0.1), 3003 + i, 0.25, 1.5, 4, 7, Basis(Vector3.UP, a), false, 0.4)
	b.push(Transform3D(Basis(), Vector3(0, 0.58, 0)))
	b.lathe(ir, PackedVector2Array([Vector2(0.0005, 0.0), Vector2(0.1, 0.01), Vector2(0.25, 0.1), Vector2(0.36, 0.22), Vector2(0.38, 0.24)]), 14, true)
	b.lathe(ir, PackedVector2Array([Vector2(0.37, 0.24), Vector2(0.35, 0.22), Vector2(0.24, 0.09), Vector2(0.09, 0.005)]), 14, true)
	b.pop()
	K.ring(b, ir, Vector3(0, 0.82, 0), Vector3.UP, 0.38, 0.012, 14, 4)
	b.blob(HK.ember(), Vector3(0, 0.74, 0), Vector3(0.24, 0.07, 0.24), 3033, 0.3, 2.0, 3, 8)
	for i in 6:
		var a := float(i) * 1.1
		b.cyl(K.oak("weathered"), Vector3(cos(a) * 0.15, 0.74, sin(a) * 0.15), Vector3(cos(a + 2.8) * 0.1, 0.9, sin(a + 2.8) * 0.1), 0.03, 0.025, 5, 0.1)
	var root := K.asset("LT03_plinth_brazier", b, [["cyl", Vector3(0, 0.45, 0), 0.46, 0.9]])
	HK.fire_fx(root, Vector3(0, 0.88, 0), 1.0, 3.2, true)
	return root


## LT04: lantern post: a timber upright with a braced arm, a chain and an iron lantern. 2.7 m.
## The arm reaches toward +X.
static func lantern_post() -> Node3D:
	var b := HK.MB.new(3004)
	var oak := K.oak("weathered")
	var ir := K.iron()
	b.blob(stone(), Vector3(0, 0.0, 0), Vector3(0.32, 0.18, 0.32), 3004, 0.25, 1.5, 4, 8, Basis(), false, 0.4)
	b.box(oak, Vector3(0, 1.35, 0), Vector3(0.15, 2.7, 0.15), Basis(), 0.008)
	b.box(oak, Vector3(0.45, 2.55, 0), Vector3(0.95, 0.1, 0.1), Basis(), 0.006)
	b.cyl(oak, Vector3(0.05, 2.0, 0), Vector3(0.62, 2.52, 0), 0.04, 0.04, 5, 0.1)
	for y in [2.62, 2.48]:
		b.box(ir, Vector3(0, y, 0), Vector3(0.18, 0.03, 0.18))
	chain(b, ir, Vector3(0.85, 2.5, 0), Vector3(0.85, 2.2, 0))
	var root := K.asset("LT04_lantern_post", b, [["cyl", Vector3(0, 1.35, 0), 0.1, 2.7]])
	var lamp := CPA.iron_lantern()
	lamp.name = "Lantern"
	lamp.position = Vector3(0.85, 2.17, 0)
	root.add_child(lamp)
	return root


## LT05: candle lantern: a small six-post lantern with horn panes, a ring handle. 0.3 m.
## Stands on a table or the ground, or hangs by its ring.
static func candle_lantern() -> Node3D:
	var b := HK.MB.new(3005)
	var ir := K.iron()
	b.cyl(ir, Vector3(0, 0, 0), Vector3(0, 0.025, 0), 0.075, 0.07, 8)
	for i in 6:
		var a := TAU * float(i) / 6.0
		var p := Vector3(cos(a), 0, sin(a)) * 0.065
		b.cyl(ir, p + Vector3(0, 0.025, 0), p + Vector3(0, 0.21, 0), 0.006, 0.006, 4)
		var a2 := a + TAU / 6.0
		var q := Vector3(cos(a2), 0, sin(a2)) * 0.065
		K.face(b, K.lantern_glow(), p + Vector3(0, 0.21, 0), q + Vector3(0, 0.21, 0), q + Vector3(0, 0.03, 0), p + Vector3(0, 0.03, 0), (p + q).normalized())
	b.lathe(ir, PackedVector2Array([Vector2(0.08, 0.21), Vector2(0.07, 0.235), Vector2(0.015, 0.275)]), 6)
	K.ring(b, ir, Vector3(0, 0.295, 0), Vector3.RIGHT, 0.03, 0.006, 8, 3)
	b.cyl(HK.plain(Color(0.85, 0.8, 0.68), 0.7), Vector3(0, 0.025, 0), Vector3(0, 0.1, 0), 0.014, 0.012, 6)
	var root := K.asset("LT05_candle_lantern", b, [])
	K.flicker_light(root, Vector3(0, 0.14, 0), 0.9, 5.0)
	return root


## LT06: tall cage lantern: a taller square cage on short feet with a peaked top. 0.5 m.
static func tall_lantern() -> Node3D:
	var b := HK.MB.new(3006)
	var ir := K.iron()
	for sx in [-1.0, 1.0]:
		for sz in [-1.0, 1.0]:
			b.cyl(ir, Vector3(sx * 0.07, 0, sz * 0.07), Vector3(sx * 0.075, 0.03, sz * 0.075), 0.012, 0.01, 4)
			b.cyl(ir, Vector3(sx * 0.075, 0.03, sz * 0.075), Vector3(sx * 0.07, 0.38, sz * 0.07), 0.008, 0.008, 4)
	b.box(ir, Vector3(0, 0.03, 0), Vector3(0.16, 0.012, 0.16))
	for i in 4:
		var bas := Basis(Vector3.UP, i * PI * 0.5)
		K.face(b, K.lantern_glow(), bas * Vector3(-0.07, 0.38, 0.07), bas * Vector3(0.07, 0.38, 0.07), bas * Vector3(0.07, 0.04, 0.07), bas * Vector3(-0.07, 0.04, 0.07), bas * Vector3(0, 0, 1))
		b.box(ir, bas * Vector3(0, 0.21, 0.074), Vector3(0.008, 0.34, 0.006), bas)
		b.box(ir, bas * Vector3(0, 0.21, 0.074), Vector3(0.14, 0.008, 0.006), bas)
	b.push(Transform3D(Basis(Vector3.UP, PI * 0.25), Vector3(0, 0.38, 0)))
	b.lathe(ir, PackedVector2Array([Vector2(0.115, 0.0), Vector2(0.11, 0.02), Vector2(0.0005, 0.13)]), 4)
	b.pop()
	K.knob(b, ir, Vector3(0, 0.515, 0), 0.016, 6)
	K.ring(b, ir, Vector3(0, 0.55, 0), Vector3.RIGHT, 0.035, 0.007, 8, 3)
	b.cyl(HK.plain(Color(0.85, 0.8, 0.68), 0.7), Vector3(0, 0.04, 0), Vector3(0, 0.2, 0), 0.024, 0.02, 6)
	var root := K.asset("LT06_tall_lantern", b, [])
	K.flicker_light(root, Vector3(0, 0.22, 0), 1.1, 6.0)
	return root


## LT07: shrine candles: a stone step with a crowd of candles of every height, wax run over the
## stone, a few burnt to stubs. 0.6 m wide, 0.35 m high.
static func shrine_candles() -> Node3D:
	var b := HK.MB.new(3007)
	var st := stone()
	var wax := K.goods("tallow", Color(0.86, 0.8, 0.66), 0.6)
	var hot := K.lantern_glow()
	b.box(st, Vector3(0, 0.05, 0), Vector3(0.62, 0.1, 0.34), Basis(), 0.006)
	b.box(st, Vector3(0, 0.13, -0.04), Vector3(0.5, 0.07, 0.24), Basis(), 0.005)
	var rng := RandomNumberGenerator.new()
	rng.seed = 3007
	for i in 11:
		var tier := i % 2 == 0
		var p := Vector3(rng.randf_range(-0.23, 0.23), 0.165 if tier else 0.1, rng.randf_range(-0.1, 0.06) if tier else rng.randf_range(0.08, 0.14))
		var h := rng.randf_range(0.03, 0.16)
		var r := rng.randf_range(0.012, 0.022)
		b.blob(wax, p + Vector3(0, 0.004, 0), Vector3(r * 2.2, 0.01, r * 2.2), i, 0.3, 1.5, 3, 7, Basis(), false, 0.0)
		b.cyl(wax, p, p + Vector3(0, h, 0), r, r * 0.9, 6, 0.08)
		if i % 4 != 3:
			b.blob(hot, p + Vector3(0, h + 0.018, 0), Vector3(0.008, 0.02, 0.008), 1, 0.0, 1.0, 3, 5)
	var root := K.asset("LT07_shrine_candles", b, [["box", Vector3(0, 0.09, 0), Vector3(0.62, 0.18, 0.34)]])
	K.flicker_light(root, Vector3(0, 0.35, 0.02), 1.0, 5.0)
	return root
