extends RefCounted
## Tableware and daily life, TB01-TB04 (see assets/props/MANIFEST.md). Real-world size, meters, +Y up.
## Origins: centre of the base on y = 0. Dull glazed clay, scarred wood, dirty linen.
## (Loose bowls, tankards, jugs and bread baskets exist in the outpost kit, MK09/MK15/MK16/IN10;
##  these are the set-up scenes: a laid table, a hearth-side meal, a smashed pot, a loaf on a board.)

const HK := preload("res://assets/hideout/Materials/kit.gd")
const K := preload("res://assets/outpost/materials/outpost_kit.gd")
const FM := preload("res://assets/props/farm/farm.gd")


static func clay() -> StandardMaterial3D:
	return K.painted("tb_clay", "clay", 0.5, {"rough": 0.85, "spec": 0.2, "tint": Color(0.56, 0.46, 0.38)})


static func clay_dark() -> StandardMaterial3D:
	return K.painted("tb_clay_dark", "clay", 0.5, {"rough": 0.8, "spec": 0.3, "tint": Color(0.38, 0.31, 0.26)})


static func bowl_wood() -> StandardMaterial3D:
	return K.painted("tb_bowl", "oak_weathered", 0.35, {"rough": 0.9, "spec": 0.1, "tint": Color(0.8, 0.66, 0.5)})


static func table_wood() -> StandardMaterial3D:
	return K.painted("tb_table", "oak_weathered", 1.2, {"rough": 0.95, "spec": 0.1, "tint": Color(0.7, 0.62, 0.54)})


static func cloth() -> StandardMaterial3D:
	return K.cloth("tb_cloth", Color(0.62, 0.55, 0.44))


static func crust() -> StandardMaterial3D:
	return K.goods("bread_crust", Color(0.46, 0.3, 0.14), 0.9)


# ---------------------------------------------------------------- parts

## A bowl standing at pos on y = base: wooden or clay, r wide at the lip.
static func bowl(b: HK.MB, pos: Vector3, r: float, m: Material = null, food: Material = null) -> void:
	if m == null:
		m = bowl_wood()
	b.push(Transform3D(Basis(), pos))
	b.lathe(m, PackedVector2Array([Vector2(0.0005, 0.0), Vector2(r * 0.45, 0.0), Vector2(r * 0.85, r * 0.3), Vector2(r, r * 0.55), Vector2(r * 0.92, r * 0.56), Vector2(r * 0.76, r * 0.34), Vector2(r * 0.38, r * 0.1), Vector2(0.0005, r * 0.1)]), 10, true)
	b.pop()
	if food != null:
		b.disc(food, pos.y + r * 0.34, r * 0.74, 10, true, pos.x, pos.z)


## A tankard (wooden stave mug with an iron band and a handle) standing at pos.
static func tankard(b: HK.MB, pos: Vector3, tip := 0.0) -> void:
	b.push(Transform3D(Basis(Vector3.BACK, tip), pos))
	var m := bowl_wood()
	b.lathe(m, PackedVector2Array([Vector2(0.0005, 0.0), Vector2(0.045, 0.0), Vector2(0.052, 0.11), Vector2(0.056, 0.125), Vector2(0.046, 0.125), Vector2(0.04, 0.11), Vector2(0.0005, 0.02)]), 8, false)
	K.ring(b, FM.rust(), Vector3(0, 0.05, 0), Vector3.UP, 0.05, 0.006, 8, 3)
	b.cyl(m, Vector3(0.05, 0.1, 0), Vector3(0.09, 0.07, 0), 0.01, 0.01, 4)
	b.cyl(m, Vector3(0.09, 0.07, 0), Vector3(0.05, 0.03, 0), 0.01, 0.01, 4)
	b.pop()


## A big clay jug (belly, narrow neck, loop handle) at pos, height 0.3 m.
static func jug(b: HK.MB, pos: Vector3, yaw := 0.0, m: Material = null) -> void:
	if m == null:
		m = clay()
	b.push(Transform3D(Basis(Vector3.UP, yaw), pos))
	b.lathe(m, PackedVector2Array([Vector2(0.0005, 0.0), Vector2(0.07, 0.0), Vector2(0.115, 0.07), Vector2(0.125, 0.15), Vector2(0.09, 0.23), Vector2(0.05, 0.27), Vector2(0.055, 0.31), Vector2(0.075, 0.325), Vector2(0.05, 0.33)]), 10, true)
	b.cyl(m, Vector3(0.05, 0.3, 0), Vector3(0.12, 0.24, 0), 0.015, 0.015, 5)
	b.cyl(m, Vector3(0.12, 0.24, 0), Vector3(0.12, 0.15, 0), 0.015, 0.015, 5)
	b.cyl(m, Vector3(0.12, 0.15, 0), Vector3(0.115, 0.12, 0), 0.015, 0.015, 5)
	b.pop()


## A round loaf at pos: a lump with a darker crust and slashes.
static func loaf(b: HK.MB, pos: Vector3, seed_: int, r := 0.1) -> void:
	b.blob(crust(), pos, Vector3(r, r * 0.6, r), seed_, 0.1, 1.5, 5, 9, Basis(), false, 0.0)
	for i in 3:
		b.box(K.goods("bread_cut", Color(0.74, 0.58, 0.32), 0.9), pos + Vector3((i - 1) * r * 0.45, r * 0.55, 0.0), Vector3(0.012, 0.01, r * 0.9), Basis(Vector3.UP, 0.4), 0.0)


## A shard of broken pot at pos.
static func shard(b: HK.MB, pos: Vector3, yaw: float, s: float, m: Material) -> void:
	b.push(Transform3D(Basis(Vector3.UP, yaw) * Basis(Vector3.RIGHT, 0.12), pos))
	b.box(m, Vector3(0, 0.008 * s, 0), Vector3(0.07 * s, 0.014 * s, 0.05 * s), Basis(Vector3.UP, 0.4), 0.006 * s)
	b.pop()


# ---------------------------------------------------------------- assets

## TB01: a trestle table with a grubby cloth and what was left on it: two bowls, a jug, two tankards, a
## loaf and a knife. 1.8 m x 0.7 m, top at 0.78 m. Solid.
static func trestle_table() -> Node3D:
	var b := HK.MB.new(7001)
	var w := table_wood()
	for sx in [-0.7, 0.7]:
		for sz in [-1.0, 1.0]:
			b.cyl(w, Vector3(sx, 0.0, sz * 0.3), Vector3(sx, 0.72, -sz * 0.04), 0.04, 0.035, 5, 0.04)
		b.box(w, Vector3(sx, 0.72, 0.0), Vector3(0.08, 0.06, 0.22), Basis(), 0.004)
	b.cyl(w, Vector3(-0.7, 0.3, 0.0), Vector3(0.7, 0.3, 0.0), 0.025, 0.025, 5)
	for i in 3:
		b.box(w, Vector3(0, 0.76, (i - 1) * 0.235), Vector3(1.8, 0.045, 0.23), Basis(), 0.006)
	# The cloth: laid down the middle, hanging over one side and torn at the end.
	b.box(cloth(), Vector3(0.1, 0.789, 0.0), Vector3(1.3, 0.008, 0.52), Basis(Vector3.UP, 0.04), 0.004)
	b.box(cloth(), Vector3(0.1, 0.67, 0.27), Vector3(1.3, 0.24, 0.012), Basis(Vector3.RIGHT, -0.06), 0.01)
	b.box(cloth(), Vector3(-0.56, 0.5, 0.02), Vector3(0.012, 0.5, 0.3), Basis(Vector3.BACK, 0.05), 0.012)
	bowl(b, Vector3(-0.45, 0.793, -0.1), 0.1, null, K.goods("pottage", Color(0.34, 0.24, 0.12), 0.5))
	bowl(b, Vector3(-0.2, 0.793, 0.14), 0.09)
	jug(b, Vector3(0.28, 0.793, -0.12), 0.8)
	tankard(b, Vector3(0.5, 0.793, 0.1))
	tankard(b, Vector3(0.12, 0.793, 0.08), 0.0)
	loaf(b, Vector3(-0.05, 0.793, -0.14), 7002)
	b.box(FM.rust(), Vector3(0.62, 0.797, -0.14), Vector3(0.16, 0.006, 0.02), Basis(Vector3.UP, 0.5))
	return K.asset("TB01_trestle_table_set", b, [["box", Vector3(0, 0.4, 0), Vector3(1.85, 0.8, 0.75)]])


## TB02: a hearth-side meal on the ground: a folded cloth with two wooden bowls, a tankard and a clay jug
## beside it, a spoon. 0.9 m across.
static func ground_tableware() -> Node3D:
	var b := HK.MB.new(7010)
	b.box(cloth(), Vector3(0, 0.006, 0), Vector3(0.7, 0.01, 0.5), Basis(Vector3.UP, 0.25), 0.006)
	bowl(b, Vector3(-0.16, 0.01, -0.06), 0.1, null, K.goods("pottage", Color(0.34, 0.24, 0.12), 0.5))
	bowl(b, Vector3(0.12, 0.01, 0.1), 0.09)
	tankard(b, Vector3(0.18, 0.01, -0.12))
	jug(b, Vector3(-0.38, 0.0, 0.2), 2.0)
	b.cyl(bowl_wood(), Vector3(-0.02, 0.025, 0.2), Vector3(0.1, 0.02, 0.28), 0.008, 0.012, 4)
	loaf(b, Vector3(-0.1, 0.01, -0.3), 7011, 0.08)
	return K.asset("TB02_ground_tableware", b, [])


## TB03: a smashed household pot: the jug on its side, its neck broken, shards, an overturned bowl, a split
## wooden bowl. 1.0 m across.
static func broken_pottery() -> Node3D:
	var b := HK.MB.new(7020)
	var cd := clay_dark()
	b.push(Transform3D(Basis(Vector3.BACK, PI * 0.5) * Basis(Vector3.UP, 0.3), Vector3(0, 0.12, 0)))
	b.lathe(clay(), PackedVector2Array([Vector2(0.0005, 0.0), Vector2(0.07, 0.0), Vector2(0.115, 0.07), Vector2(0.125, 0.15), Vector2(0.09, 0.22), Vector2(0.06, 0.25)]), 10, true)
	b.pop()
	for i in 14:
		var a := 0.9 * i
		var r := 0.12 + 0.05 * (i % 5)
		shard(b, Vector3(cos(a) * r + 0.1, 0.0, sin(a) * r), a * 2.0, 0.8 + 0.1 * (i % 4), cd if i % 3 == 0 else clay())
	b.push(Transform3D(Basis(Vector3.RIGHT, PI), Vector3(0.45, 0.055, 0.15)))
	b.lathe(bowl_wood(), PackedVector2Array([Vector2(0.0005, 0.0), Vector2(0.04, 0.0), Vector2(0.08, 0.03), Vector2(0.095, 0.055)]), 10, true)
	b.pop()
	b.box(bowl_wood(), Vector3(-0.3, 0.012, 0.35), Vector3(0.1, 0.02, 0.07), Basis(Vector3.UP, 0.6))
	b.box(bowl_wood(), Vector3(-0.38, 0.012, 0.28), Vector3(0.08, 0.02, 0.06), Basis(Vector3.UP, 1.4))
	return K.asset("TB03_broken_pottery", b, [])


## TB04: a loaf and a heel of bread on a wooden board, with a knife and a scrap of cloth. 0.5 m.
static func bread_board() -> Node3D:
	var b := HK.MB.new(7030)
	b.box(table_wood(), Vector3(0, 0.015, 0), Vector3(0.42, 0.03, 0.26), Basis(Vector3.UP, 0.2), 0.004)
	b.box(cloth(), Vector3(-0.2, 0.034, 0.05), Vector3(0.2, 0.008, 0.16), Basis(Vector3.UP, 0.4), 0.006)
	loaf(b, Vector3(-0.04, 0.03, 0.0), 7031, 0.1)
	loaf(b, Vector3(0.14, 0.03, -0.02), 7032, 0.07)
	b.box(FM.rust(), Vector3(0.0, 0.036, 0.1), Vector3(0.18, 0.006, 0.025), Basis(Vector3.UP, 0.1))
	b.box(FM.handle(), Vector3(0.12, 0.04, 0.09), Vector3(0.08, 0.02, 0.025), Basis(Vector3.UP, 0.1))
	return K.asset("TB04_bread_board", b, [])
