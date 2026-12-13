extends RefCounted
## Nature details, NT01-NT03 (see assets/props/MANIFEST.md). Real-world size, meters, +Y up.
## Origins: centre of the base on y = 0. Not built, because the project already has them:
## mossy rocks (assets/nature/rock_moss_set_*), tree stumps (outpost ENV19), fallen logs
## (levels/tithelands/props/log_fallen.tscn), dry branches (assets/nature/dry_branches_medium_01).

const HK := preload("res://assets/hideout/Materials/kit.gd")
const K := preload("res://assets/outpost/materials/outpost_kit.gd")


static func bark() -> StandardMaterial3D:
	return K.painted("nt_bark", "oak_weathered", 0.6, {"rough": 1.0, "spec": 0.05, "tint": Color(0.55, 0.5, 0.45)})


static func dead_wood() -> StandardMaterial3D:
	return K.painted("nt_dead", "oak_weathered", 0.5, {"rough": 1.0, "spec": 0.05, "tint": Color(0.66, 0.62, 0.58)})


static func rotten() -> StandardMaterial3D:
	return K.painted("nt_rotten", "oak_weathered", 0.5, {"rough": 1.0, "spec": 0.03, "tint": Color(0.36, 0.3, 0.25)})


static func moss() -> StandardMaterial3D:
	return K.goods("nt_moss", Color(0.2, 0.27, 0.11), 1.0)


static func void_dark() -> StandardMaterial3D:
	return K.goods("nt_void", Color(0.04, 0.035, 0.03), 1.0)


## A small mushroom: a pale stem and a rounded cap, at pos, scale k.
static func _mushroom(b: HK.MB, pos: Vector3, k: float, cap: Material, tilt := 0.0) -> void:
	b.push(Transform3D(Basis(Vector3.BACK, tilt) * Basis.from_scale(Vector3(k, k, k)), pos))
	b.cyl(K.goods("nt_stem", Color(0.78, 0.72, 0.6), 0.9), Vector3(0, 0.0, 0), Vector3(0, 0.08, 0), 0.016, 0.012, 5)
	b.lathe(cap, PackedVector2Array([Vector2(0.0005, 0.065), Vector2(0.035, 0.075), Vector2(0.055, 0.09), Vector2(0.06, 0.1), Vector2(0.04, 0.125), Vector2(0.0005, 0.135)]), 8, true)
	b.pop()


## NT01: a hollow log: a fallen trunk, 2.6 m long, 0.7 m through, open at one end (the hollow goes in a
## metre), the other end sawn off and grey, moss along the top, a snapped branch stub. Lies along X, the
## opening faces -X. No collision.
static func hollow_log() -> Node3D:
	var b := HK.MB.new(8001)
	var h := 1.3
	b.push(Transform3D(Basis(Vector3.BACK, PI * 0.5) * Basis(Vector3.UP, 0.7), Vector3(0, 0.34, 0)))
	# Outer trunk with its bark, the rim round the opening, the closed far end.
	b.lathe(bark(), PackedVector2Array([Vector2(0.0005, -h), Vector2(0.33, -h), Vector2(0.355, -h * 0.6), Vector2(0.36, 0.0), Vector2(0.35, h * 0.6), Vector2(0.335, h), Vector2(0.2, h)]), 12, true)
	# The hollow: a dark tunnel going in, wide at the mouth and closing to a point.
	b.lathe(void_dark(), PackedVector2Array([Vector2(0.2, h), Vector2(0.19, h - 0.3), Vector2(0.16, h - 0.7), Vector2(0.09, h - 1.0), Vector2(0.0005, h - 1.15)]), 12, true)
	b.lathe(rotten(), PackedVector2Array([Vector2(0.2, h), Vector2(0.24, h - 0.05), Vector2(0.34, h - 0.03)]), 12)
	# Raised bark ridges, a snapped branch stub, a root flare at the sawn end.
	for i in 7:
		var a := TAU * float(i) / 7.0 + 0.2
		b.cyl(bark(), Vector3(cos(a) * 0.35, -h * 0.9, sin(a) * 0.35), Vector3(cos(a) * 0.365, h * 0.8, sin(a) * 0.365), 0.025, 0.02, 4, 0.2, false)
	b.cyl(bark(), Vector3(0.0, -0.2, 0.34), Vector3(0.0, -0.32, 0.62), 0.07, 0.05, 6, 0.08)
	b.pop()
	# Moss on the top and in the dip against the ground, a few dead leaves in the hollow's mouth.
	for i in 5:
		var x := -0.8 + 0.45 * i
		b.blob(moss(), Vector3(x, 0.62, 0.0), Vector3(0.26, 0.1, 0.2), 8002 + i, 0.5, 1.5, 4, 8, Basis(Vector3.UP, float(i)), false, 0.3)
	b.blob(moss(), Vector3(1.0, 0.0, 0.34), Vector3(0.34, 0.07, 0.22), 8010, 0.5, 1.5, 4, 8, Basis(), false, 0.0)
	b.blob(rotten(), Vector3(-1.35, 0.03, 0.05), Vector3(0.3, 0.035, 0.25), 8011, 0.3, 1.5, 3, 8, Basis(), false, 0.0)
	return K.asset("NT01_hollow_log", b, [])


## NT02: a mushroom-covered stump: a rotten old stump, root flares, a hollowed top, moss down one side,
## shelf fungi stepping up it and a cluster of small caps at its foot. 0.7 m high, 0.9 m across.
static func mushroom_stump() -> Node3D:
	var b := HK.MB.new(8020)
	var rw := rotten()
	b.cyl(bark(), Vector3(0, 0.0, 0), Vector3(0.01, 0.6, 0.0), 0.34, 0.26, 10, 0.18, true, 3)
	for i in 5:
		var a := TAU * float(i) / 5.0 + 0.4
		b.blob(bark(), Vector3(cos(a) * 0.3, 0.06, sin(a) * 0.3), Vector3(0.22, 0.14, 0.1), 8021 + i, 0.25, 1.5, 4, 8, Basis(Vector3.UP, -a), false, 0.4)
	# Broken, hollowed top: a rim of splintered wood round a dark rotten bowl.
	b.blob(rw, Vector3(0, 0.6, 0), Vector3(0.24, 0.06, 0.24), 8030, 0.25, 1.5, 3, 10)
	b.blob(void_dark(), Vector3(0.02, 0.62, 0.0), Vector3(0.14, 0.04, 0.14), 8031, 0.2, 1.5, 3, 8)
	for i in 4:
		var a := TAU * float(i) / 4.0 + 0.6
		b.cyl(rw, Vector3(cos(a) * 0.23, 0.55, sin(a) * 0.23), Vector3(cos(a) * 0.2, 0.8 - 0.05 * i, sin(a) * 0.2), 0.045, 0.012, 4, 0.1)
	# Moss down the damp side.
	b.blob(moss(), Vector3(-0.16, 0.34, -0.22), Vector3(0.14, 0.24, 0.07), 8032, 0.3, 1.5, 4, 8, Basis(Vector3.UP, 0.9), false, 0.5)
	b.blob(moss(), Vector3(0.0, 0.62, 0.0), Vector3(0.2, 0.025, 0.2), 8033, 0.3, 1.5, 3, 8, Basis(), false, 0.3)
	# Shelf fungi stepping up the side.
	var shelf := K.goods("nt_shelf", Color(0.6, 0.47, 0.32), 0.85)
	for i in 4:
		var a := 1.1 + 0.5 * i
		var y := 0.18 + 0.1 * i
		var rr := 0.33 - 0.015 * i
		b.blob(shelf, Vector3(cos(a) * rr, y, sin(a) * rr), Vector3(0.12, 0.025, 0.09), 8040 + i, 0.18, 1.5, 3, 8, Basis(Vector3.UP, -a), false, 0.3)
	var cap_a := K.goods("nt_cap_tan", Color(0.55, 0.4, 0.26), 0.8)
	var cap_b := K.goods("nt_cap_pale", Color(0.72, 0.66, 0.5), 0.8)
	var spots := [[0.4, 0.15, 1.0, cap_a, 0.1], [0.46, -0.05, 0.8, cap_b, -0.15], [0.35, -0.3, 0.9, cap_a, 0.0],
			[0.52, 0.22, 0.6, cap_b, 0.2], [0.3, 0.32, 0.7, cap_a, -0.1], [0.5, -0.22, 1.1, cap_a, 0.12], [-0.4, 0.4, 0.8, cap_b, 0.05]]
	for s in spots:
		_mushroom(b, Vector3(s[0], 0.0, s[1]), s[2], s[3], s[4])
	_mushroom(b, Vector3(0.1, 0.62, 0.12), 0.6, cap_b)
	return K.asset("NT02_mushroom_stump", b, [])


## NT03: a bundle of dead branches: eleven grey forked branches tied up with rope at two places, lying ready
## to be carried, two loose ones beside it. 1.8 m long, 0.4 m across. No collision.
static func branch_bundle() -> Node3D:
	var b := HK.MB.new(8050)
	var dm := dead_wood()
	var rng := RandomNumberGenerator.new()
	rng.seed = 8050
	# Cross-section: 4 on the bottom, 4 above, 3 on top.
	var cells := [[-0.12, 0.04], [-0.04, 0.04], [0.04, 0.04], [0.12, 0.04], [-0.1, 0.1], [-0.03, 0.11], [0.04, 0.11], [0.11, 0.1], [-0.05, 0.17], [0.03, 0.17], [0.09, 0.15]]
	for c in cells:
		var len := rng.randf_range(1.3, 1.85)
		var x0 := -0.9 + rng.randf_range(0.0, 0.5)
		var a := Vector3(x0, c[1], c[0])
		var m := Vector3(x0 + len * 0.5, c[1] + 0.01, c[0] + rng.randf_range(-0.03, 0.03))
		var e := Vector3(x0 + len, c[1] + rng.randf_range(0.0, 0.03), c[0] + rng.randf_range(-0.05, 0.05))
		b.cyl(dm, a, m, 0.03, 0.022, 5, 0.1)
		b.cyl(dm, m, e, 0.022, 0.01, 5, 0.1)
		# A side twig or two.
		for k in 2:
			var t := rng.randf_range(0.3, 0.8)
			var p := a.lerp(e, t)
			var side := -1.0 if (k + int(c[0] * 100.0)) % 2 == 0 else 1.0
			b.cyl(dm, p, p + Vector3(rng.randf_range(0.1, 0.25), rng.randf_range(0.0, 0.08), side * rng.randf_range(0.1, 0.22)), 0.012, 0.005, 4, 0.1)
	for x in [-0.25, 0.3]:
		K.ring(b, K.rope(), Vector3(x, 0.1, 0.0), Vector3.RIGHT, 0.17, 0.011, 9, 3)
	# Loose ones.
	b.cyl(dm, Vector3(-0.7, 0.025, 0.4), Vector3(0.6, 0.03, 0.62), 0.022, 0.01, 5, 0.12)
	b.cyl(dm, Vector3(0.0, 0.025, 0.51), Vector3(0.3, 0.03, 0.78), 0.012, 0.005, 4, 0.1)
	b.cyl(dm, Vector3(-0.5, 0.025, -0.45), Vector3(0.7, 0.03, -0.35), 0.02, 0.008, 5, 0.12)
	return K.asset("NT03_branch_bundle", b, [])
