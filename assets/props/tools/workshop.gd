extends RefCounted
## Tools and workshop, TL01-TL05 (see assets/props/MANIFEST.md). Real-world size, meters, +Y up.
## Origins: centre of the base on y = 0. Rusted iron, worn handles, grey wood.
## (Saws, hammers, tongs, the bucket and the plain sawhorse already exist in the outpost kit:
##  CR03/CR04, BS06/BS07, BS15. These are what the kit lacked.)

const HK := preload("res://assets/hideout/Materials/kit.gd")
const K := preload("res://assets/outpost/materials/outpost_kit.gd")
const FM := preload("res://assets/props/farm/farm.gd")
const LT := preload("res://assets/props/lighting/lighting.gd")


static func wood() -> StandardMaterial3D:
	return FM.wood()


static func stump_wood() -> StandardMaterial3D:
	return K.painted("tl_block", "oak_weathered", 0.7, {"rough": 1.0, "spec": 0.05, "tint": Color(0.62, 0.54, 0.46)})


static func fresh_wood() -> StandardMaterial3D:
	return K.painted("tl_fresh", "oak_weathered", 0.5, {"rough": 0.95, "spec": 0.08, "tint": Color(1.1, 0.95, 0.78)})


static func steel() -> StandardMaterial3D:
	return K.painted("tl_steel", "iron", 0.4, {"rough": 0.6, "metal": 0.35, "spec": 0.4, "tint": Color(1.25, 1.05, 0.9)})


## FM-style grey rusted iron of the field tools.
static func rust() -> StandardMaterial3D:
	return FM.rust()


# ---------------------------------------------------------------- assets

## TL01: a grindstone on a frame: a round sandstone wheel on an axle between two splayed trestle ends, a
## hand crank, a foot trough of grey water under it. 1.05 m high, 0.95 m long.
static func grindstone_frame() -> Node3D:
	var b := HK.MB.new(6001)
	var w := wood()
	var ir := rust()
	var st := K.painted("tl_sandstone", "limestone", 0.5, {"rough": 1.0, "spec": 0.1, "tint": Color(0.7, 0.64, 0.56)})
	for sx in [-0.34, 0.34]:
		for sz in [-1.0, 1.0]:
			b.cyl(w, Vector3(sx * 1.15, 0.0, sz * 0.3), Vector3(sx, 0.9, sz * 0.05), 0.04, 0.035, 5, 0.04)
		b.box(w, Vector3(sx, 0.9, 0.0), Vector3(0.07, 0.07, 0.2), Basis(), 0.005)
		b.cyl(w, Vector3(sx * 1.08, 0.3, -0.2), Vector3(sx * 1.08, 0.3, 0.2), 0.025, 0.025, 5)
	b.cyl(w, Vector3(-0.34, 0.9, 0.0), Vector3(0.34, 0.9, 0.0), 0.03, 0.03, 6, 0.02)
	# The wheel: a chunky stone disc on the axle, rim chipped.
	b.cyl(st, Vector3(-0.1, 0.9, 0.0), Vector3(0.1, 0.9, 0.0), 0.36, 0.36, 16, 0.025)
	b.cyl(ir, Vector3(-0.42, 0.9, 0.0), Vector3(0.42, 0.9, 0.0), 0.02, 0.02, 5)
	# The crank: a bent iron arm with a wooden handle.
	b.cyl(ir, Vector3(0.42, 0.9, 0.0), Vector3(0.42, 0.9, 0.2), 0.016, 0.016, 5)
	b.cyl(w, Vector3(0.42, 0.9, 0.2), Vector3(0.58, 0.9, 0.2), 0.022, 0.022, 6)
	# The trough under the wheel, with its dirty water.
	b.box(w, Vector3(0, 0.34, 0.0), Vector3(0.38, 0.04, 0.5), Basis(), 0.004)
	for sx in [-0.2, 0.2]:
		b.box(w, Vector3(sx, 0.42, 0.0), Vector3(0.03, 0.2, 0.5), Basis(), 0.004)
	for sz in [-0.26, 0.26]:
		b.box(w, Vector3(0, 0.42, sz), Vector3(0.4, 0.2, 0.03), Basis(), 0.004)
	b.disc(K.goods("grind_water", Color(0.26, 0.24, 0.2), 0.4), 0.46, 0.17, 8, true, 0.0, 0.0)
	# A leather strap, a whetted blade leaning on the frame.
	b.box(K.leather(), Vector3(-0.3, 0.7, 0.14), Vector3(0.03, 0.34, 0.012), Basis(Vector3.RIGHT, 0.1))
	return K.asset("TL01_grindstone_frame", b, [["box", Vector3(0, 0.5, 0), Vector3(1.0, 1.0, 0.85)]])


## TL02: an axe left in a chopping block: a big stump block, chips and a split log round it, the axe
## stuck in the top with its handle leaning back. 0.55 m block, axe 1.0 m high.
static func axe_chopping_block() -> Node3D:
	var b := HK.MB.new(6010)
	var sw := stump_wood()
	# The block: a sawn-off round of trunk, hacked on top.
	b.cyl(sw, Vector3(0, 0.0, 0), Vector3(0, 0.52, 0), 0.27, 0.24, 10, 0.1, true, 3)
	b.blob(sw, Vector3(0.0, 0.52, 0.0), Vector3(0.25, 0.03, 0.25), 6011, 0.2, 1.5, 3, 10)
	for i in 5:
		var a := TAU * float(i) / 5.0
		b.blob(sw, Vector3(cos(a) * 0.26, 0.05, sin(a) * 0.26), Vector3(0.08, 0.08, 0.1), 6012 + i, 0.3, 1.5, 3, 6, Basis(Vector3.UP, a), false, 0.3)
	# The axe, bit down in the top, helve leaning away.
	b.push(Transform3D(Basis(Vector3.BACK, 0.45) * Basis(Vector3.UP, 0.3), Vector3(-0.04, 0.5, 0.02)))
	b.box(steel(), Vector3(0, 0.08, 0), Vector3(0.025, 0.15, 0.16), Basis(), 0.002)
	b.box(rust(), Vector3(0, 0.19, 0), Vector3(0.05, 0.08, 0.07))
	b.box(rust(), Vector3(-0.045, 0.2, 0), Vector3(0.05, 0.06, 0.05))
	b.cyl(FM.handle(), Vector3(0, 0.15, 0), Vector3(0, 0.95, 0), 0.026, 0.021, 6, 0.03)
	b.pop()
	# Chips and split logs on the ground.
	for i in 9:
		var a := 0.7 * i + 0.3
		var r := 0.36 + 0.07 * (i % 4)
		b.box(fresh_wood(), Vector3(cos(a) * r, 0.015, sin(a) * r), Vector3(0.09, 0.025, 0.04), Basis(Vector3.UP, a * 2.0), 0.004)
	b.cyl(sw, Vector3(0.55, 0.06, 0.15), Vector3(0.9, 0.07, 0.3), 0.07, 0.07, 6, 0.1)
	b.cyl(fresh_wood(), Vector3(0.6, 0.065, -0.2), Vector3(1.0, 0.065, -0.3), 0.06, 0.06, 6, 0.1)
	b.cyl(sw, Vector3(0.7, 0.16, 0.03), Vector3(1.05, 0.15, 0.0), 0.06, 0.06, 6, 0.1)
	return K.asset("TL02_axe_chopping_block", b, [])


## TL03: a sawhorse with a half-cut log: a round log lying across the ridge of a plain X-ended sawhorse, a
## saw left stuck in the kerf, sawdust under it and the sawn-off end on the ground. 1.3 m long, 0.9 m high.
static func sawhorse_half_log() -> Node3D:
	var b := HK.MB.new(6020)
	var w := wood()
	var sw := stump_wood()
	for x in [-0.4, 0.4]:
		for sz in [-1.0, 1.0]:
			b.cyl(w, Vector3(x, 0.0, sz * 0.32), Vector3(x, 0.68, -sz * 0.03), 0.04, 0.035, 5, 0.04)
		b.box(w, Vector3(x, 0.42, 0.0), Vector3(0.03, 0.03, 0.5), Basis(), 0.003)
	b.box(w, Vector3(0, 0.7, 0.0), Vector3(1.0, 0.06, 0.08), Basis(), 0.004)
	# The log, and the kerf: a dark slot cut halfway down.
	b.cyl(sw, Vector3(-0.62, 0.84, 0.0), Vector3(0.62, 0.84, 0.0), 0.1, 0.095, 8, 0.1, true, 3)
	b.box(K.goods("kerf", Color(0.07, 0.055, 0.04), 1.0), Vector3(0.22, 0.88, 0.0), Vector3(0.012, 0.1, 0.2))
	b.cyl(fresh_wood(), Vector3(0.625, 0.84, 0.0), Vector3(0.63, 0.84, 0.0), 0.09, 0.09, 8)
	# The saw: a flat blade down in the kerf, a pistol grip at the near end.
	b.box(steel(), Vector3(0.22, 0.93, 0.0), Vector3(0.006, 0.11, 0.55), Basis(Vector3.RIGHT, 0.02))
	b.box(w, Vector3(0.22, 0.99, 0.31), Vector3(0.04, 0.05, 0.1))
	b.box(w, Vector3(0.22, 1.0, 0.36), Vector3(0.04, 0.12, 0.03))
	# Sawdust heap, the sawn-off end on the ground.
	b.blob(fresh_wood(), Vector3(0.22, 0.0, 0.0), Vector3(0.16, 0.025, 0.12), 6021, 0.3, 1.5, 3, 8, Basis(), false, 0.0)
	b.cyl(sw, Vector3(0.9, 0.09, 0.42), Vector3(1.1, 0.09, 0.2), 0.09, 0.09, 8, 0.1)
	b.cyl(fresh_wood(), Vector3(1.093, 0.09, 0.207), Vector3(1.1, 0.09, 0.2), 0.08, 0.08, 8)
	return K.asset("TL03_sawhorse_half_log", b, [])


## TL04: digging tools lying crossed on the ground: a spade (flat blade, D-grip) and a hoe. 1.4 m.
static func digging_tools() -> Node3D:
	var b := HK.MB.new(6030)
	var hm := FM.handle()
	var ir := rust()
	# The spade.
	b.push(Transform3D(Basis(Vector3.UP, 0.5), Vector3(-0.1, 0.0, 0.0)))
	b.cyl(hm, Vector3(-0.2, 0.025, 0.0), Vector3(0.95, 0.025, 0.0), 0.02, 0.019, 6, 0.04)
	b.box(ir, Vector3(1.05, 0.012, 0.0), Vector3(0.28, 0.012, 0.19), Basis(Vector3.BACK, -0.04), 0.002)
	b.box(ir, Vector3(0.93, 0.03, 0.0), Vector3(0.07, 0.03, 0.05))
	b.box(hm, Vector3(-0.22, 0.03, 0.0), Vector3(0.025, 0.025, 0.2))
	b.pop()
	# The hoe, lying across it.
	b.push(Transform3D(Basis(Vector3.UP, -0.9), Vector3(0.1, 0.05, 0.12)))
	b.cyl(hm, Vector3(-0.7, 0.0, 0.0), Vector3(0.6, 0.0, 0.0), 0.02, 0.018, 6, 0.04)
	b.box(ir, Vector3(0.66, -0.01, 0.0), Vector3(0.05, 0.015, 0.2), Basis(Vector3.BACK, 0.2))
	b.pop()
	return K.asset("TL04_digging_tools", b, [])


## TL05: a hand barrow: two long poles with a slatted bed and two short legs at the back, handles resting
## on the ground at the front, three sacks of grain on it. 2.0 m long, 0.8 m wide.
static func hand_barrow() -> Node3D:
	var b := HK.MB.new(6040)
	var w := wood()
	var sk := K.cloth("barrow_sack", Color(0.5, 0.42, 0.3))
	var tilt := 0.13
	for sx in [-0.32, 0.32]:
		b.cyl(w, Vector3(sx, 0.34, -0.95), Vector3(sx, 0.06, 1.05), 0.04, 0.035, 6, 0.04)
		b.cyl(w, Vector3(sx, 0.0, -0.8), Vector3(sx, 0.32, -0.8), 0.035, 0.03, 5, 0.04)
	b.cyl(w, Vector3(-0.32, 0.25, -0.8), Vector3(0.32, 0.25, -0.8), 0.02, 0.02, 5)
	for i in 6:
		var z := -0.75 + 0.22 * i
		var y := 0.34 - (z + 0.95) / 2.0 * 0.28 + 0.055
		b.box(w, Vector3(0, y, z), Vector3(0.78, 0.03, 0.17), Basis(Vector3.RIGHT, tilt), 0.004)
	b.blob(sk, Vector3(-0.1, 0.34, -0.55), Vector3(0.25, 0.14, 0.2), 6041, 0.2, 1.5, 5, 9, Basis(Vector3.UP, 0.3), false, 0.0)
	b.blob(sk, Vector3(0.15, 0.28, -0.1), Vector3(0.22, 0.13, 0.2), 6042, 0.2, 1.5, 5, 9, Basis(Vector3.UP, -0.2), false, 0.0)
	b.blob(sk, Vector3(-0.08, 0.4, -0.32), Vector3(0.2, 0.11, 0.18), 6043, 0.2, 1.5, 5, 9, Basis(Vector3.UP, 0.6), false, 0.0)
	return K.asset("TL05_hand_barrow", b, [])
