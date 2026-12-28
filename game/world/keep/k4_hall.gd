extends "res://game/world/keep/keep_room.gd"
## K4, the Throne Hall: the hall itself (the throne end and the south hearth are k4_throne_end.gd). Split up: k4_make.gd (how shapes are made),
## k4_vault.gd (the star vault), k4_walls.gd (shafts, arcade, gallery, window openings), k4_crown.gd (the crown of lights), k4_floor.gd (the inlay).
##
## JOINTS for the neighbours. Metres; heights over the floor (57); the room's middle is (0, -84.5).
## - Bay lines: shafts at -8, -4, 0, 4, 8 from the middle: east and west walls z -92.5, -88.5, -84.5, -80.5, -76.5; north and south walls x -8, -4, 4, 8.
##   Great ribs land at +-4 (capital 7.9 to 8.84), slender ones at 0 and +-8 (9.3 to 10.09).
## - The second skin: face 0.75 off the old wall on east and west (bench to 1.05, shafts to 1.19), 0.45 on north and south below 5.7.
## - North wall: the great arch over the throne: clear opening 6.04 m wide (x -3.02..3.02), jambs from 7.0 up, round about y 10.9, crown 13.92,
##   0.8 m deep; its corbels at x +-4 begin at 6.6 and are 1.1 m wide. Below 6.6, x -7.4..7.4 is plain old wall: free for the throne end, up to the vault inside the arch.
##   The painted blind windows at x +-6 (from 5.7 up) are mine; say so if the ranks of knights need the place.
## - South wall: the same arch and corbels. Free for the hearth: x -3.4..3.4 below 6.6 to the full depth, and all of the wall inside the arch above.
## - The windows: opening at the glass 1.8 m, sill 6.3, straight to 12.8, round head to 13.7; the glass (Light) hangs 5 cm off the old wall.

const V := preload("res://game/world/keep/k4_vault.gd")
const W := preload("res://game/world/keep/k4_walls.gd")
const CROWN := preload("res://game/world/keep/k4_crown.gd")
const FLOOR := preload("res://game/world/keep/k4_floor.gd")
const K4 := "res://assets/castle/keep/k4/"
const MID := -84.5

static var _mats := {}


static func stone() -> ShaderMaterial:
	return _mat("k4_stone", {"tint": Color(1.36, 1.40, 1.44)})


static func web() -> ShaderMaterial:
	return _mat("k4_web", {})


static func _mat(name: String, looks: Dictionary) -> ShaderMaterial:
	if not _mats.has(name):
		var m := ShaderMaterial.new()
		m.shader = load(K4 + name + ".gdshader")
		m.resource_name = name
		m.set_shader_parameter(&"stone", load("res://assets/castle/stone/castle_dressed.png"))
		m.set_shader_parameter(&"stone_n", load("res://assets/castle/stone/castle_dressed_n.png"))
		m.set_shader_parameter(&"macro", load("res://assets/castle/stone/castle_macro.png"))
		for k: String in looks:
			m.set_shader_parameter(k, looks[k])
		_mats[name] = m
	return _mats[name]


func build() -> void:
	_vault()
	_walls()
	if ResourceLoader.exists(K4 + "crown_wall.obj"):
		CROWN.hang(self)
	if ResourceLoader.exists(K4 + "floor_marble.png"):
		FLOOR.new().lay(self)
	_lights()


## Standing against a wall: side "e", "w", "n", "s", t metres along it from the room's middle (x or z).
func on_wall(side: String, t: float, y := 0.0) -> Transform3D:
	match side:
		"e": return facing(Vector3(11.2, fy + y, MID + t), Vector2(-1, 0))
		"w": return facing(Vector3(-11.2, fy + y, MID + t), Vector2(1, 0))
		"n": return facing(Vector3(t, fy + y, MID - 11.2), Vector2(0, 1))
	return facing(Vector3(t, fy + y, MID + 11.2), Vector2(0, -1))


func turned(deg: float) -> Transform3D:
	return Transform3D(Basis(Vector3.UP, deg_to_rad(deg)), Vector3(0, fy, MID))


func _vault() -> void:
	var eight := range(8).map(func(k: int) -> Transform3D: return turned(45.0 * k))
	many(V.star_rib(), eight, stone(), 0.0, false)
	many(V.star_web(), eight, web(), 0.0, false)
	var a := V.arm_windows()
	many(a[0], [turned(0), turned(180)], stone(), 0.0, false)
	many(a[1], [turned(0), turned(180)], web(), 0.0, false)
	a = V.arm_great()
	many(a[0], [turned(90), turned(-90)], stone(), 0.0, false)
	many(a[1], [turned(90), turned(-90)], web(), 0.0, false)
	a = V.corner()
	var four := range(4).map(func(k: int) -> Transform3D: return turned(90.0 * k))
	many(a[0], four, stone(), 0.0, false)
	many(a[1], four, web(), 0.0, false)


func _walls() -> void:
	var win := []
	var low := []
	for s: String in ["e", "w"]:
		for t: float in [-6.0, -2.0, 2.0, 6.0]:
			win.append(on_wall(s, t))
			low.append(on_wall(s, t))
	many(W.window(), win, stone(), 0.0, false)
	many(W.low(-1.55, 1.55, 4), low, stone())
	# the ends of the long walls, 1.95 m between the last shaft and the corner
	var ends := [on_wall("e", -9.62), on_wall("e", 9.62), on_wall("w", -9.62)]
	many(W.low(-1.13, 1.13, 3), ends, stone())
	many(W.plain(-1.2, 1.2, W.SILL, 11.6, W.F), ends, stone(), 0.0, false)
	# north and south: thinner below
	var blind := [on_wall("n", -6), on_wall("n", 6), on_wall("s", -6), on_wall("s", 6)]
	many(W.window(0.45), blind, stone(), 0.0, false)
	put(W.low(-1.55, 1.55, 4, -0.30, false), on_wall("s", -6), stone())
	put(W.low(-1.55, 1.55, 4, -0.30, false), on_wall("s", 6), stone())
	var corners := [on_wall("n", -9.5), on_wall("n", 9.5), on_wall("s", 9.5)]
	many(W.low(-1.0, 1.0, 3, -0.30, false), corners, stone())
	many(W.plain(-1.05, 1.05, W.SILL, 11.6, 0.45), corners, stone(), 0.0, false)
	_paintings()
	var carve := [[], [], [], []]
	for q: Array in [[low, -1.55, 1.55, 4, 0.0], [ends, -1.13, 1.13, 3, 0.0], [[on_wall("s", -6), on_wall("s", 6)], -1.55, 1.55, 4, -0.30], [corners, -1.0, 1.0, 3, -0.30]]:
		var here := W.places(q[1], q[2], q[3], q[4])
		for x: Transform3D in q[0]:
			for k in 4:
				for p: Transform3D in here[k]:
					carve[k].append(x * p)
	var small := {"paint_a": Color(0.55, 0.15, 0.14), "gilt": Color(1.0, 0.76, 0.40), "dirt": 0.45, "tint": Color(1.7, 1.68, 1.6)}
	carved_many(K4 + "cap_small", carve[0], small, 45.0)
	small = small.duplicate()
	small.paint_a = Color(0.20, 0.31, 0.52)
	carved_many(K4 + "cap_small", carve[1], small, 45.0)
	carved_many(K4 + "frieze", carve[2], small, 45.0)
	many(CROWN.candle(), carve[3], stone(), 30.0, false)
	for c: Transform3D in carve[3]:
		d._k_flame(c.origin + Vector3(0, 0.29, 0), 0.20, 0.09)
	# the shafts
	var great := []
	for t: float in [-4.0, 4.0]:
		great.append(on_wall("e", t))
		great.append(on_wall("w", t))
	many(W.cluster(0.0, 7.95, true), great, stone())
	many(W.cluster(7.3, 7.95, true), [on_wall("n", -4), on_wall("n", 4), on_wall("s", -4), on_wall("s", 4)], stone())
	many(W.cluster(0.0, 9.35, false), [on_wall("e", 0), on_wall("w", 0), on_wall("e", -8), on_wall("e", 8), on_wall("w", -8)], stone())
	many(W.cluster(6.1, 9.35, false), [on_wall("w", 8), on_wall("n", -8), on_wall("n", 8), on_wall("s", -8), on_wall("s", 8)], stone())
	_capitals(great)
	# the west wall's lining stops where the stair comes up: a pier closes its open end
	var pier := MASON._new(7741, 0.6)
	for y in 10:
		pier.block(MASON.mat(&"stone"), Vector3(0, 0.3 + y * 0.6, 0.39), Vector3(0.60 if y % 2 else 0.56, 0.592, 0.80), Basis.IDENTITY, 0.02)
	pier.block(MASON.mat(&"stone"), Vector3(0, 0.27, 0.53), Vector3(0.62, 0.54, 1.06), Basis.IDENTITY, 0.03)
	put(pier.to_mesh(), on_wall("w", 7.82), null)
	pier = MASON._new(7742, 0.6)   # and the south wall's, beside the same stair
	for y in 10:
		pier.block(MASON.mat(&"stone"), Vector3(0, 0.3 + y * 0.6, 0.24), Vector3(0.24 if y % 2 else 0.21, 0.592, 0.50), Basis.IDENTITY, 0.02)
	put(pier.to_mesh(), on_wall("s", -7.64), null)
	# solid: the skin, the bench and the great shafts
	for s: String in ["e", "w"]:
		for t: Array in ([[-10.95, 11.2]] if s == "e" else [[-10.95, 8.1]]):
			var l: float = t[1] - t[0]
			var x := on_wall(s, (t[0] + t[1]) * 0.5)
			solid(x.translated_local(Vector3(0, 3.0, 0.38)), Vector3(l, 6.0, 0.76))
			solid(x.translated_local(Vector3(0, 0.27, 0.52)), Vector3(l, 0.54, 1.04))
		for t: float in [-8.0, -4.0, 0.0, 4.0, 8.0]:
			if s == "e" or t < 8.0:
				solid(on_wall(s, t).translated_local(Vector3(0, 3.0, 0.59)), Vector3(1.1 if absf(t) == 4.0 else 0.82, 6.0, 1.18))
	for q: Array in [["n", -9.5, 2.0], ["n", 9.5, 2.0], ["s", 9.5, 2.0], ["s", -6.0, 3.04], ["s", 6.0, 3.04]]:
		solid(on_wall(q[0], q[1]).translated_local(Vector3(0, 3.0, 0.23)), Vector3(q[2], 6.0, 0.46))


func _paintings() -> void:
	if not ResourceLoader.exists(K4 + "giants.tres"):
		return
	var pic := _plaster("niches")
	var a := []
	var b := []
	for t: float in [-6.0, -2.0, 2.0, 6.0]:
		(a if t == -6.0 or t == 2.0 else b).append(on_wall("e", t))
		(b if t == -6.0 or t == 2.0 else a).append(on_wall("w", t))
	many(W.panels(-1.55, 1.55, [0, 1, 2, 3]), a, pic, 0.0, false)
	many(W.panels(-1.55, 1.55, [4, 7, 5, 6]), b, pic, 0.0, false)
	put(W.panels(-1.55, 1.55, [6, 3, 2, 0], -0.30), on_wall("s", -6), pic, 0.0, false)
	put(W.panels(-1.55, 1.55, [7, 5, 1, 4], -0.30), on_wall("s", 6), pic, 0.0, false)
	many(W.panels(-1.13, 1.13, [1, 5, 4]), [on_wall("e", -9.62), on_wall("e", 9.62), on_wall("w", -9.62)], pic, 0.0, false)
	many(W.panels(-1.0, 1.0, [0, 2, 7], -0.30), [on_wall("n", -9.5), on_wall("n", 9.5), on_wall("s", 9.5)], pic, 0.0, false)
	var big := _plaster("giants")
	many(W.giant(0), [on_wall("n", -6), on_wall("s", -6)], big, 0.0, false)
	many(W.giant(1), [on_wall("n", 6), on_wall("s", 6)], big, 0.0, false)


func _plaster(name: String) -> StandardMaterial3D:
	var m := (load(K4 + name + ".tres") as StandardMaterial3D).duplicate() as StandardMaterial3D
	m.uv1_scale = Vector3.ONE
	m.resource_name = "k4_" + name
	return m


func _capitals(great: Array) -> void:
	if not ResourceLoader.exists(K4 + "cap_great.obj"):
		return
	var g := great.duplicate()
	for q: Array in [["n", -4], ["n", 4], ["s", -4], ["s", 4]]:
		g.append(on_wall(q[0], q[1]))
	var up := func(l: Array, y: float, z: float) -> Array: return l.map(func(x: Transform3D) -> Transform3D: return x.translated_local(Vector3(0, y, z)))
	var looks := {"paint_a": Color(0.50, 0.12, 0.11), "paint_b": Color(0.20, 0.31, 0.52), "gilt": Color(1.0, 0.76, 0.40), "dirt": 0.32, "paint_left": 0.8, "tint": Color(1.75, 1.68, 1.55)}
	carved_many(K4 + "cap_great", up.call(g, 7.89, 0.75), looks)
	var slim := []
	for t: float in [-8.0, 0.0, 8.0]:
		slim.append(on_wall("e", t))
		slim.append(on_wall("w", t))
	for t: float in [-8.0, 8.0]:
		slim.append(on_wall("n", t))
		slim.append(on_wall("s", t))
	carved_many(K4 + "cap_slim", up.call(slim, 9.30, 0.75), looks)
	var heads := [on_wall("w", 8), on_wall("n", -8), on_wall("n", 8), on_wall("s", -8), on_wall("s", 8)]
	carved_many(K4 + "corbel_knight", up.call(heads, 5.35, 0.45), looks)
	carved_many(K4 + "corbel_beast", up.call([on_wall("n", -4), on_wall("n", 4), on_wall("s", -4), on_wall("s", 4)], 6.55, 0.0), looks)
	# the bosses, face down
	var down := Basis(Vector3.RIGHT, PI)
	var oct := []
	var pts := []
	for k in 8:
		var a := TAU * k / 8.0
		var r := V.A * sqrt(2.0)
		oct.append(Transform3D(Basis(Vector3.UP, -a) * down, Vector3(cos(a) * r, fy + V.h(r) - 0.34, MID + sin(a) * r)))
		a += PI / 8.0
		r = V.A / cos(PI / 8.0)
		pts.append(Transform3D(Basis(Vector3.UP, -a) * down, Vector3(cos(a) * r, fy + V.h(r) - 0.36, MID + sin(a) * r)))
	carved_many(K4 + "boss_leaf", pts, looks)
	carved_many(K4 + "boss_lion", oct, looks)
	carved(K4 + "boss_sun", Transform3D(down, Vector3(0, fy + 17.42, MID)), looks)


func _lights() -> void:
	# the crown's light: one low in the ring, one over it for the vault
	d._k_lamp(Vector3(0, fy + 8.6, MID), d.K_CANDLE, 5.0, 15.0, true, 0.06, 1.1)
	d._k_lamp(Vector3(0, fy + 12.3, MID), Color(1.0, 0.82, 0.62), 3.6, 16.0, false, 0.05, 0.95)
	# The crown's candles from straight above: whoever stands or fights on the inlaid floor is lit, whichever way he turns.
	var down := SpotLight3D.new()
	down.position = Vector3(0, fy + 8.2, MID)
	down.rotation.x = -PI * 0.5
	down.light_color = Color(1.0, 0.74, 0.48)
	down.light_energy = 7.0
	down.spot_range = 13.0
	down.spot_angle = 62.0
	down.spot_attenuation = 0.7
	down.spot_angle_attenuation = 0.8
	down.light_volumetric_fog_energy = 0.15
	root.add_child(down)
	for s: String in ["e", "w"]:
		for t: float in [-4.0, 4.0]:
			var x := on_wall(s, t)
			d._k_torch(x * Vector3(0, 2.75, 1.17), Vector2(x.basis.z.x, x.basis.z.z), true, false, 2.1, 9.0)
