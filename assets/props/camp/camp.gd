extends RefCounted
## Camp and travel, CM01-CM05 (see assets/props/MANIFEST.md). Real-world size, meters, +Y up.
## Origins: centre of the base on y = 0. The tent's open front faces +Z.

const HK := preload("res://assets/hideout/Materials/kit.gd")
const K := preload("res://assets/outpost/materials/outpost_kit.gd")
const LT := preload("res://assets/props/lighting/lighting.gd")


static func canvas() -> StandardMaterial3D:
	return K.cloth("canvas_dark", Color(0.46, 0.41, 0.32))


static func dark_leather() -> StandardMaterial3D:
	return K.painted("leather_dark", "oak_stained", 0.33, {"rough": 0.85, "spec": 0.2, "tint": Color(0.62, 0.5, 0.42)})


static func canvas_patch() -> StandardMaterial3D:
	return K.cloth("canvas_patch", Color(0.42, 0.3, 0.2))


## CM01: ragged canvas lean-to: a ridge pole on two posts, the canvas sagging down to the back
## and pegged out with ropes, a torn hem. 3.2 m wide, 2.4 m deep, 2.0 m high at the front.
static func leanto_tent() -> Node3D:
	var b := HK.MB.new(4001)
	var oak := K.oak("weathered")
	var cv := canvas()
	var hi := Vector3(0, 2.0, 0.9)    # front edge, the ridge
	var lo := Vector3(0, 0.12, -1.5)  # back edge, almost on the ground
	for sx in [-1.0, 1.0]:
		b.cyl(oak, Vector3(sx * 1.55, 0, 1.0), Vector3(sx * 1.55, 2.08, 0.95), 0.05, 0.04, 6, 0.06)
		b.cyl(oak, Vector3(sx * 1.5, 0, -1.4), Vector3(sx * 1.5, 0.5, -1.4), 0.035, 0.03, 5, 0.06)
	b.cyl(oak, Vector3(-1.75, 2.06, 0.95), Vector3(1.75, 2.06, 0.95), 0.04, 0.035, 6, 0.04)
	var nu := 15
	var nv := 11
	var pts := PackedVector3Array()
	var uvs := PackedVector2Array()
	var rng := RandomNumberGenerator.new()
	rng.seed = 4001
	for j in nv:
		for i in nu:
			var xn := float(i) / (nu - 1)
			var t := float(j) / (nv - 1)
			var x := lerpf(-1.75, 1.75, xn)
			var p := hi.lerp(lo, t)
			p.x = x
			p.y -= 0.22 * sin(PI * xn) * sin(PI * minf(t * 1.3, 1.0)) + 0.1 * (1.0 - absf(2.0 * xn - 1.0)) * t * (1.0 - t) * 3.0
			p.y += 0.07 * sin(xn * 11.0 + t * 3.0)
			# Ragged back hem: the last row hangs unevenly.
			if j == nv - 1:
				p.y += rng.randf_range(0.0, 0.14) * (1.0 if i % 3 == 0 else 0.3)
			pts.append(p)
			uvs.append(Vector2(x, t * 2.4))
	K.sheet2(b, cv, pts, uvs, nu, nv, Vector3.UP)
	# A patch, ropes to pegs, and a heap of straw bedding under the shelter.
	b.box(canvas_patch(), Vector3(0.5, 1.28, -0.19), Vector3(0.5, 0.01, 0.4), Basis(Vector3.RIGHT, 0.555), 0.0)
	for sx in [-1.0, 1.0]:
		b.cyl(K.rope(), Vector3(sx * 1.75, 1.95, 0.95), Vector3(sx * 2.1, 0.04, 1.6), 0.008, 0.008, 4)
		b.cyl(oak, Vector3(sx * 2.1, 0.0, 1.6), Vector3(sx * 2.12, 0.25, 1.62), 0.025, 0.02, 5)
	b.blob(K.straw(), Vector3(0.1, 0.0, 0.0), Vector3(0.9, 0.1, 0.6), 4002, 0.3, 1.5, 4, 9, Basis(), false, 0.2)
	var root := K.asset("CM01_leanto_tent", b, [["cyl", Vector3(-1.55, 1.0, 1.0), 0.07, 2.0], ["cyl", Vector3(1.55, 1.0, 1.0), 0.07, 2.0]])
	return root


## CM02: cooking cauldron on a tripod: three poles over a ring of stones, a black pot on a chain,
## logs burning below. 1.8 m high, 1.6 m across.
static func cauldron_tripod() -> Node3D:
	var b := HK.MB.new(4002)
	var oak := K.oak("weathered")
	var ir := K.iron()
	var apex := Vector3(0, 1.75, 0)
	for i in 3:
		var a := TAU * float(i) / 3.0 + 0.3
		b.cyl(oak, Vector3(cos(a) * 0.85, 0, sin(a) * 0.85), apex + Vector3(cos(a) * 0.04, 0.0, sin(a) * 0.04), 0.045, 0.035, 6, 0.06)
	K.ring(b, K.rope(), Vector3(0, 1.72, 0), Vector3.UP, 0.07, 0.012, 8, 4)
	LT.chain(b, ir, apex + Vector3(0, -0.02, 0), Vector3(0, 1.0, 0))
	# The pot: a fat round belly with a lip, an iron bail.
	b.push(Transform3D(Basis(), Vector3(0, 0.55, 0)))
	b.lathe(ir, PackedVector2Array([Vector2(0.0005, 0.0), Vector2(0.14, 0.015), Vector2(0.27, 0.1), Vector2(0.31, 0.25), Vector2(0.27, 0.4), Vector2(0.29, 0.43)]), 12, true)
	b.lathe(ir, PackedVector2Array([Vector2(0.28, 0.43), Vector2(0.25, 0.4), Vector2(0.15, 0.4)]), 12)
	b.pop()
	b.disc(K.goods("stew", Color(0.28, 0.17, 0.09), 0.5), 0.9, 0.24, 12)
	K.ring(b, ir, Vector3(0, 0.99, 0), Vector3.RIGHT, 0.27, 0.008, 10, 3)
	for i in 8:
		var a := TAU * float(i) / 8.0
		b.blob(LT.stone(), Vector3(cos(a) * 0.45, 0.0, sin(a) * 0.45), Vector3(0.12, 0.09, 0.1), 4010 + i, 0.25, 1.5, 4, 7, Basis(Vector3.UP, a), false, 0.4)
	for i in 4:
		var a := TAU * float(i) / 4.0 + 0.8
		b.cyl(oak, Vector3(cos(a) * 0.3, 0.05, sin(a) * 0.3), Vector3(cos(a) * 0.04, 0.2, sin(a) * 0.04), 0.045, 0.04, 6, 0.1)
	b.blob(HK.ember(), Vector3(0, 0.05, 0), Vector3(0.2, 0.04, 0.2), 4020, 0.3, 2.0, 3, 8)
	var root := K.asset("CM02_cauldron_tripod", b, [["cyl", Vector3(0, 0.1, 0), 0.5, 0.2]])
	HK.fire_fx(root, Vector3(0, 0.22, 0), 0.8, 2.6, false)
	return root


## One pack at pos: a canvas rucksack with a flap, leather straps, a bedroll tied on top.
static func _pack(b: HK.MB, pos: Vector3, yaw: float, k: float, seed_: int, tint := 0) -> void:
	var cv := canvas() if tint == 0 else K.cloth("pack_green", Color(0.38, 0.4, 0.28))
	var lt := dark_leather()
	# Lying on its back, straps down and flap up (pos is where its back rests on the ground): the body is
	# about 0.3 m thick front to back, so it sits 0.15 m up when tipped over.
	var lay := Basis(Vector3.UP, yaw) * Basis(Vector3.RIGHT, PI * 0.5) * Basis.from_scale(Vector3(k, k, k))
	b.push(Transform3D(lay, pos + Vector3(0.0, 0.16 * k, 0.0)))
	b.blob(cv, Vector3(0, 0.24, 0), Vector3(0.22, 0.26, 0.14), seed_, 0.12, 1.5, 6, 10, Basis(), false, 0.0)
	b.blob(cv, Vector3(0, 0.36, 0.06), Vector3(0.2, 0.1, 0.13), seed_ + 1, 0.12, 1.5, 4, 9)
	b.blob(lt, Vector3(0.2, 0.12, 0.05), Vector3(0.04, 0.07, 0.07), seed_ + 2, 0.1, 1.5, 4, 8)
	for sx in [-0.09, 0.09]:
		b.box(lt, Vector3(sx, 0.32, 0.135), Vector3(0.03, 0.3, 0.012), Basis(Vector3.RIGHT, -0.12))
	b.cyl(K.cloth("bedroll", Color(0.5, 0.42, 0.34)), Vector3(-0.2, 0.52, -0.02), Vector3(0.2, 0.52, -0.02), 0.07, 0.07, 8, 0.04)
	for x in [-0.12, 0.12]:
		K.ring(b, K.rope(), Vector3(x, 0.52, -0.02), Vector3.RIGHT, 0.073, 0.008, 8, 3)
	b.pop()


## CM03: a travel pack: canvas rucksack, bedroll on top, straps. 0.6 m high.
static func travel_pack() -> Node3D:
	var b := HK.MB.new(4003)
	_pack(b, Vector3.ZERO, 0.3, 1.0, 4030)
	return K.asset("CM03_travel_pack", b, [["box", Vector3(0, 0.15, 0), Vector3(0.45, 0.3, 0.6)]])


## CM04: a pile of travel gear on the ground: three packs lying on their backs, a roped bundle, a coil
## of rope, a sack. Nothing is stacked or in the air. 0.35 m high.
static func pack_pile() -> Node3D:
	var b := HK.MB.new(4004)
	_pack(b, Vector3(-0.45, 0.0, -0.1), 0.5, 1.0, 4040)
	_pack(b, Vector3(0.4, 0.0, -0.05), -0.4, 0.9, 4050, 1)
	_pack(b, Vector3(-0.05, 0.0, -0.75), 0.1, 0.8, 4060)
	b.blob(K.cloth("bundle", Color(0.55, 0.45, 0.33)), Vector3(0.05, 0.14, 0.55), Vector3(0.32, 0.14, 0.2), 4070, 0.18, 1.5, 5, 10, Basis(Vector3.UP, 0.3), false, 0.0)
	for x in [-0.12, 0.0, 0.12]:
		b.box(K.rope(), Vector3(0.05 + x, 0.275, 0.55), Vector3(0.02, 0.012, 0.36), Basis(Vector3.UP, 0.3))
	for i in 4:
		K.ring(b, K.rope(), Vector3(-0.75, 0.03 + 0.03 * i, 0.6), Vector3.UP, 0.1 - 0.005 * i, 0.014, 10, 4)
	b.blob(K.cloth("sack", Color(0.5, 0.42, 0.3)), Vector3(0.7, 0.14, 0.55), Vector3(0.17, 0.16, 0.15), 4071, 0.2, 1.5, 5, 9, Basis(), false, 0.0)
	return K.asset("CM04_pack_pile", b, [["box", Vector3(0, 0.15, -0.05), Vector3(1.5, 0.3, 1.9)]])


## CM05: a water skin lying on the ground, strap and wooden stopper. 0.35 m.
static func water_skin() -> Node3D:
	var b := HK.MB.new(4005)
	var lt := dark_leather()
	b.blob(lt, Vector3(0, 0.07, 0), Vector3(0.1, 0.07, 0.17), 4050, 0.12, 1.5, 6, 10, Basis(), false, 0.15)
	b.cyl(lt, Vector3(0, 0.08, -0.14), Vector3(0, 0.09, -0.22), 0.03, 0.022, 6)
	b.cyl(K.oak("weathered"), Vector3(0, 0.09, -0.22), Vector3(0, 0.095, -0.26), 0.018, 0.018, 6)
	K.ring(b, K.rope(), Vector3(0, 0.09, -0.19), Vector3(0, 0.0, 1.0), 0.03, 0.008, 8, 3)
	var pts := PackedVector3Array()
	for i in 9:
		var t := float(i) / 8.0
		pts.append(Vector3(0.0, 0.07 + 0.08 * sin(t * PI), -0.1 + 0.4 * t) + Vector3(0.08 * sin(t * PI), 0.0, 0.0))
	for i in 8:
		b.cyl(lt, pts[i], pts[i + 1], 0.009, 0.009, 4)
	return K.asset("CM05_water_skin", b, [])
