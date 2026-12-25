extends YardKit
## What fills Highcrown's yards, area by area (docs/highcrown/yards/YARDS_PLAN.md: positions, and the table of each
## area's one job, signature and feel). Zone metres, x east, z south. Rects are [x0, z0, x1, z1] as in the plan.


const Sounds := preload("res://levels/highcrown/yard_sounds.gd")


func _ready() -> void:
	super()
	if DisplayServer.get_name() != "headless":   # not baked, and headless runs have no sound
		var s := Sounds.new()
		s.name = "YardSounds"
		add_child(s)


func _r(x0: float, z0: float, x1: float, z1: float) -> Rect2:
	return Rect2(x0, z0, x1 - x0, z1 - z0)


func _areas() -> void:
	# Stage 2: the lower yard, west half.
	_drill_court()
	_archery()
	_bread_and_ale()
	_garrison_garden()
	_barracks_yard()
	_carpenters()
	_siege_yard()
	# Stage 3: the lower yard, east half.
	_gate_yard()
	_carters()
	_smiths()
	_horses()
	_beasts()
	_armoury_front()
	_justice()
	_masons()
	# Stage 4: the upper yard.
	_forecourt()
	_great_kitchen()
	_wash_yard()
	_gardens()
	_noble_side()
	_chapel_close()
	_infirmary()
	_graveyard()
	_guards_yard()
	_life()


## Stage 5: steam off the wash tubs and the muck, flies where they would be.
func _life() -> void:
	for q: Array in [[48.6, -78.2, 0.7, 0.3], [48.6, -82.4, 0.7, 0.3], [116.2, 58.7, 1.3, 0.4], [26.75, -39.75, 10.4, 0.9]]:
		_smoke_at(_at(q[0], q[1], q[2]), q[3])
	for q: Array in [[116.2, 58.7, 1.7, 2.0, 60], [86.2, 75.0, 1.6, 1.2, 40], [-112.5, 78.0, 1.2, 2.0, 30], [-95.0, -67.5, 1.2, 1.4, 25], [-97.0, -88.8, 0.9, 1.0, 40], [86.7, 69.0, 0.9, 1.4, 25]]:
		_flies(_at(q[0], q[1], q[2]), q[3], q[4])


# ---- Drill Court: make soldiers. Ranks of hacked posts, the tilt target, racks; open pale sand ----

func _drill_court() -> void:
	for k in 5:
		_pell(-18.2 + k * 2.1, 10.4, k)
	for k in 4:
		_straw_man(10.5 + k * 2.3, 9.4, k * 14.0 - 20.0)
	_quintain(-39.0, 18.0)
	# The west side: a second rank of straw men, and along the low wall what the squads take up and put down.
	for k in 4:
		_straw_man(-33.0 + k * 2.6, 12.6, 160.0 + k * 13.0)
	_put("castle_approach/CP13", -29.4, 7.2); _put("castle_approach/CP10", -25.6, 7.1); _put("props/DT19", -23.2, 7.1, 0.0, 0.0, 1.0, false)
	var butt := _at(-22.0, 7.2)
	_barrel_at(butt, 0.4, 0.8)
	_collision_cylinder(butt, 0.4, 0.8)
	for k in 7:   # wooden practice swords standing in a barrel
		var a := k * 0.9
		var foot := butt + Vector3(cos(a) * 0.2, 0.45, sin(a) * 0.2)
		var tip := butt + Vector3(cos(a) * 0.36, 1.45 + 0.05 * (k % 3), sin(a) * 0.36)
		_beam(_ym("goods_sawn"), foot, tip, 0.045)
		_box(_ym("oak_weathered"), Transform3D(Basis(Vector3.UP, a), foot.lerp(tip, 0.78)), Vector3(0.06, 0.05, 0.26), false)
	for z: float in [7.0, 29.5]:   # the ends of the tilt lane
		for x: float in [-41.6, -36.6]:
			_box(_ym("oak_weathered"), Transform3D(Basis(), _at(x, z, 0.8)), Vector3(0.2, 1.8, 0.2), true)
			_box(RED, Transform3D(Basis(), _at(x + 0.02, z, 1.45)), Vector3(0.24, 0.3, 0.24), false)
	_put("castle_approach/CP11", -40.6, 31.4, 0.0)
	# The muster platform: planks, a ramp up its west end, the order bell, two standards.
	var g := _h(14.5, -1.1)
	_box(PLANK, Transform3D(Basis(), Vector3(15.6, g + 0.55, -1.1)), Vector3(4.6, 1.1, 3.9), true)
	for k in 6:
		_box(_ym("oak_weathered"), Transform3D(Basis(), Vector3(13.4 + k * 0.88, g + 0.55, 0.88)), Vector3(0.18, 1.2, 0.12), false)
	var a := atan2(1.1, 2.4)
	_box(PLANK, Transform3D(Basis(Vector3.BACK, a), Vector3(12.05, g + 0.47, -1.1)), Vector3(2.8, 0.14, 2.4), true)
	for z: float in [-2.7, 0.5]:
		_put3("white_knights/WK04", Transform3D(Basis(), Vector3(17.4, g + 1.1, z)))
	var oak := _ym("oak_stained")
	for z: float in [-1.9, -0.3]:
		_box(oak, Transform3D(Basis(), Vector3(15.6, g + 2.3, z)), Vector3(0.2, 2.4, 0.2), true)
	_box(oak, Transform3D(Basis(), Vector3(15.6, g + 3.5, -1.1)), Vector3(0.26, 0.26, 2.2), false)
	_frustum(_ym("goods_rusted", Color(0.8, 0.75, 0.6)), Vector3(15.6, g + 2.6, -1.1), 0.4, 0.2, 0.62, 10)
	_tube(_ym("rope"), Vector3(15.6, g + 2.6, -1.1), Vector3(15.6, g + 1.7, -1.1), 0.025, 5)


## A practice post, hacked half through at sword height, bound with rope.
func _pell(x: float, z: float, k: int) -> void:
	var at := _at(x, z)
	var oak := _ym("oak_weathered")
	_cylinder(oak, at - Vector3.UP * 0.2, 0.17, 2.2 + 0.08 * (k % 3), 9, false)
	_collision_cylinder(at - Vector3.UP * 0.2, 0.2, 2.2)
	for r: float in [0.62, 1.62]:
		_cylinder(_ym("rope"), at + Vector3.UP * r, 0.2, 0.22, 9, false)
	for c in 7:   # the bites of the blades: pale wood
		var a := c * 2.1 + k
		_box(_ym("goods_sawn"), Transform3D(Basis(Vector3.UP, a) * Basis(Vector3.BACK, 0.5 - 0.17 * c), at + Vector3(cos(a) * 0.13, 0.95 + 0.09 * c, -sin(a) * 0.13)), Vector3(0.13, 0.05, 0.2), false)
	if k % 2 == 0:
		_box(oak, Transform3D(Basis(Vector3.UP, 0.2 * k), at + Vector3.UP * 1.45), Vector3(1.15, 0.11, 0.11), false)
		_put3("white_knights/WK05", Transform3D(Basis(Vector3.UP, 0.2 * k).scaled(Vector3.ONE * 0.85), at + Vector3(-0.42, 1.28, 0.1)), false)
	_put("carpenter/CR10", x + 0.25, z + 0.3, k * 70.0, 0.02, 0.6, false)


## A straw man on a pole, belted with rope, an old pot helm on some.
func _straw_man(x: float, z: float, yaw: float) -> void:
	var at := _at(x, z)
	var b := Basis(Vector3.UP, deg_to_rad(yaw))
	var straw := _ym("straw", Color(0.62, 0.56, 0.45))
	_b(_ym("oak_weathered"), at, yaw, Vector3(0, 1.0, 0), Vector3(0.12, 2.1, 0.12))
	_b(_ym("oak_weathered"), at, yaw, Vector3(0, 1.42, 0), Vector3(1.5, 0.09, 0.09))
	_frustum(straw, at + Vector3.UP * 0.72, 0.24, 0.33, 0.8, 8, b)
	_frustum(straw, at + Vector3.UP * 0.35, 0.36, 0.2, 0.4, 8, b)
	for s: float in [-1.0, 1.0]:
		_tube(straw, at + b * Vector3(s * 0.25, 1.42, 0), at + b * Vector3(s * 0.7, 1.4, 0), 0.11, 7)
	_ellipsoid(_ym("cloth_burlap", Color(0.75, 0.72, 0.66)), at + Vector3.UP * 1.76, Vector3(0.19, 0.23, 0.19), 8, 5)
	for y: float in [0.76, 1.12]:
		_cylinder(_ym("rope"), at + Vector3.UP * y, 0.32, 0.07, 8, false)
	if int(absf(x)) % 2 == 0:
		_frustum(IRON, at + Vector3.UP * 1.76, 0.23, 0.13, 0.28, 8)
	else:
		_beam(IRON, at + b * Vector3(0.1, 1.2, 0.1), at + b * Vector3(0.45, 1.7, 0.75), 0.04)   # a blade left in it
	_collision_cylinder(at, 0.34, 1.9)


## The swinging target: a post with a turning arm, a shield on one end and a sandbag on the other.
func _quintain(x: float, z: float) -> void:
	var at := _at(x, z)
	var oak := _ym("oak_stained")
	_box(oak, Transform3D(Basis(), at + Vector3.UP * 1.3), Vector3(0.32, 3.0, 0.32), true)
	for k in 4:
		var a := k * PI * 0.5 + PI * 0.25
		_beam(oak, at + Vector3(cos(a) * 0.95, 0.05, sin(a) * 0.95), at + Vector3.UP * 1.1, 0.16)
	_cylinder(IRON, at + Vector3.UP * 2.8, 0.2, 0.16, 8, false)
	var b := Basis(Vector3.UP, 0.35)
	_box(oak, Transform3D(b, at + Vector3.UP * 3.02), Vector3(3.6, 0.18, 0.18), false)
	_box(IRON, Transform3D(b, at + b * Vector3(-1.7, 2.75, 0)), Vector3(0.06, 0.5, 0.06), false)
	_put3("white_knights/WK05", Transform3D((b * Basis(Vector3.UP, PI)).scaled(Vector3.ONE * 1.5), at + b * Vector3(-1.7, 2.1, 0)), false)
	_put3("white_knights/WK05", Transform3D(b.scaled(Vector3.ONE * 1.5), at + b * Vector3(-1.7, 2.1, 0)), false)
	_tube(_ym("rope"), at + b * Vector3(1.7, 3.0, 0), at + b * Vector3(1.7, 2.2, 0), 0.03, 5)
	_ellipsoid(_ym("cloth_burlap", Color(0.7, 0.66, 0.58)), at + b * Vector3(1.7, 1.75, 0), Vector3(0.27, 0.48, 0.27), 8, 6)


# ---- Archery lanes: straw targets bristling with arrows against the wall, a long empty line of fire ----

func _archery() -> void:
	var straw := _ym("straw", Color(0.66, 0.6, 0.48))
	var white := _ym("linen", Color(0.75, 0.72, 0.66))
	for k in 4:
		var x := 23.7 + k * 2.15
		var at := _at(x, 3.7)
		var b := Basis(Vector3.RIGHT, PI * 0.5 - 0.17)   # the disc's axis toward the archers, leaning back
		var c := at + Vector3.UP * 1.25
		_frustum(straw, c - b.y * 0.2, 0.86, 0.86, 0.4, 16, b, true)
		_frustum(white, c + b.y * 0.2, 0.62, 0.62, 0.015, 16, b)
		_frustum(_ym("cloth_red", Color(0.8, 0.75, 0.75)), c + b.y * 0.215, 0.38, 0.38, 0.012, 14, b)
		_frustum(_ym("goods_dark"), c + b.y * 0.227, 0.13, 0.13, 0.012, 10, b)
		for s: float in [-0.6, 0.6]:
			_beam(_ym("oak_weathered"), at + Vector3(s, -0.05, 0.35), at + Vector3(s * 0.5, 2.15, -0.12), 0.11)
		_beam(_ym("oak_weathered"), at + Vector3(0, -0.05, -0.8), at + Vector3(0, 2.0, -0.2), 0.11)
		_collision_box(Transform3D(Basis(), c), Vector3(1.6, 1.7, 0.5))
		for n in [7, 4, 9, 5][k]:   # arrows
			var o := Vector2.from_angle(_rng.randf() * TAU) * sqrt(_rng.randf()) * 0.75
			_arrow(c + b * Vector3(o.x, 0.2, o.y), (b.y + Vector3(_rng.randf_range(-0.1, 0.1), _rng.randf_range(-0.02, 0.14), 0)).normalized())
		for n in 3:   # and the ones that missed
			_arrow(_at(x + _rng.randf_range(-1.0, 1.0), 4.6 + _rng.randf() * 2.6), Vector3(_rng.randf_range(-0.2, 0.2), 0.9, 1.0).normalized())
	for k in 5:   # short lane stakes with a rag, every lane the same length
		for z: float in [12.0, 30.4]:
			_box(_ym("oak_weathered"), Transform3D(Basis(), _at(22.65 + k * 2.15, z, 0.3)), Vector3(0.09, 0.7, 0.09), false)
	# The stand behind the line: bows, sheaves of arrows.
	var oak := _ym("oak_weathered")
	var g := _h(26.0, 32.0)
	for x: float in [23.4, 25.6]:
		_box(oak, Transform3D(Basis(), Vector3(x, g + 0.8, 31.95)), Vector3(0.14, 1.7, 0.14), true)
	for y: float in [0.45, 1.5]:
		_box(oak, Transform3D(Basis(), Vector3(24.5, g + y, 31.95)), Vector3(2.4, 0.1, 0.1), false)
	for k in 5:
		_bow(Vector3(23.75 + k * 0.38, g + 0.95, 31.84), 1.7)
	for x: float in [27.0, 28.1, 29.3]:
		var foot := _at(x, 32.0)
		_cylinder(_ym("wicker", Color(0.7, 0.65, 0.55)), foot, 0.24, 0.6, 9, false)
		_collision_cylinder(foot, 0.26, 0.9)
		for n in 9:
			_arrow(foot + Vector3(_rng.randf_range(-0.14, 0.14), 0.25, _rng.randf_range(-0.14, 0.14)), Vector3(_rng.randf_range(-0.12, 0.12), 1, _rng.randf_range(-0.12, 0.12)).normalized())
	# The low stack by the lanes: spare straw targets (its solid shape is castle_works' cover).
	var y0 := _h(34.0, 8.0)
	for k in 3:
		_frustum(straw, Vector3(34.0, y0 + k * 0.4, 8.0), 1.28, 1.28, 0.38, 16)
	for q: Array in [[34.4, 8.0, 0.62, 2.2], [33.35, 8.4, 0.55, 2.1]]:
		_frustum(straw, Vector3(q[0], y0 + 1.2, q[1]), q[2], q[2], q[3] - 1.2, 12)
	for z: float in [7.5, 8.6]:
		_frustum(_ym("wicker", Color(0.7, 0.65, 0.55)), Vector3(35.85, y0, z), 0.4, 0.46, 1.1, 9)


func _arrow(tip: Vector3, dir: Vector3) -> void:
	var was := _small
	_small = true
	var end := tip + dir * 0.62
	_tube(_ym("goods_sawn"), tip, end, 0.014, 4)
	var x := dir.cross(Vector3.UP).normalized()
	if x.length() < 0.5:
		x = Vector3.RIGHT
	_box(_ym("linen", Color(0.8, 0.78, 0.74)), Transform3D(Basis(x, dir, x.cross(dir)), end - dir * 0.09), Vector3(0.075, 0.17, 0.01), false)
	_box(_ym("linen", Color(0.8, 0.78, 0.74)), Transform3D(Basis(x, dir, x.cross(dir)), end - dir * 0.09), Vector3(0.01, 0.17, 0.075), false)
	_small = was


func _bow(mid: Vector3, h: float) -> void:
	var last := Vector3.ZERO
	for k in 7:
		var t := k / 6.0 * 2.0 - 1.0
		var p := mid + Vector3(0, t * h * 0.5, 0.16 * (1.0 - t * t) - 0.08)
		if k > 0:
			_beam(_ym("oak_stained"), last, p, 0.035)
		last = p
	_beam(_ym("rope"), mid + Vector3(0, -h * 0.5, -0.08), mid + Vector3(0, h * 0.5, -0.08), 0.012)


# ---- Bread and ale: two glowing ovens, tall chimneys, stacked sacks; the only comfort down here ----

func _bread_and_ale() -> void:
	# The bakehouse: stone, with its two domed ovens built out of the front wall.
	var g := _house(_r(-104, 4, -93, 9.7), "s", 3.5, {"stone": true, "win": [-1.8, 1.8]})
	for s: float in [-1.0, 1.0]:
		_oven(-98.5 + s * 4.0, 10.1, g)
	_put("market/MK04", -99.9, 11.3); _put("market/MK09", -100.2, 11.3, 0.0, 0.82, 1.0, false); _put("market/MK09", -99.5, 11.2, 30.0, 0.82, 0.9, false)
	for k in 3:   # loaves cooling on the board
		_ellipsoid(_ym("goods_bread", Color(0.75, 0.7, 0.62)), _at(-99.2 + k * 0.17, 11.45, 0.9), Vector3(0.13, 0.08, 0.17), 7, 4)
	_put("market/MK08", -97.0, 10.6, 15.0); _put("market/MK08", -96.6, 11.5, -40.0)
	_fire_light(Vector3(-98.5, g + 2.0, 12.4), 1.6, 9.0)
	# The brewhouse: timber and thatch, two great vats under a lean-to.
	g = _house(_r(-88, 4, -77, 9.2), "s", 3.7, {"door": 0.0, "win": [-1.9], "chim": [0.75]})
	var oak := _ym("oak_weathered")
	for x: float in [-87.7, -84.0]:
		_box(oak, Transform3D(Basis(), Vector3(x, g + 1.25, 11.8)), Vector3(0.2, 2.7, 0.2), true)
	_box(oak, Transform3D(Basis(), Vector3(-85.85, g + 2.6, 11.8)), Vector3(4.1, 0.2, 0.2), false)
	_box(_ym("thatch", Color(0.62, 0.58, 0.5)), Transform3D(Basis(Vector3.RIGHT, 0.27), Vector3(-85.85, g + 3.05, 10.6)), Vector3(4.6, 0.24, 3.4), true)
	for x: float in [-86.9, -84.9]:
		_vat(x, 10.4, 0.88, 1.75)
	_put("castle_approach/CP17", -83.9, 11.65, 0.0, 2.3, 1.2, false)
	_fire_light(Vector3(-84.2, g + 1.9, 11.5), 1.1, 6.0)
	_put("inn/IN08", -79.8, 10.4, 0.0); _put("inn/IN08", -79.6, 11.5, 8.0)
	_put("blacksmith/BS15", -83.6, 10.3, 0.0, 0.0, 1.0, false)
	# Split firewood between the two, high as a man.
	for k in 4:
		for l in 2:
			_put("blacksmith/BS13", -90.75, 5.7 + k * 1.55, 90.0, l * 0.86)
	_put("props/DT12", -91.4, 11.6, 25.0)
	_box(_ym("oak_weathered"), Transform3D(Basis(), _at(-89.8, 11.4, 0.25)), Vector3(0.55, 0.6, 0.55), true)   # chopping block
	_beam(oak, _at(-89.8, 11.4, 0.55), _at(-89.35, 11.7, 1.15), 0.05)
	# The bailey well with its trough.
	_well(-84.0, 22.0)
	_put("stable/ST08", -81.4, 22.0, 90.0)
	_put("blacksmith/BS15", -82.2, 23.4, 0.0, 0.0, 1.0, false)
	# The garrison kitchen, built onto the mess hall, with its yard clutter.
	g = _house(_r(-85.5, 58.2, -78.6, 65.4), "e", 3.2, {"stone": true, "roof": _ym("shingles", Color(0.7, 0.7, 0.7)), "chim": [0.3], "win": [2.1], "door": -0.6, "pitch": 0.4})
	_put("market/MK07", -78.0, 63.9, 0.0, 0.0, 1.0, false)
	_put("inn/IN13", -78.0, 59.4, 0.0, 0.0, 1.0, false)
	# Tables outside the mess hall.
	for k in 3:
		_put("inn/IN04", -76.8, 48.6 + k * 3.0, 90.0 + k * 4.0)
		_put("inn/IN09", -76.8 + 0.2 * k, 48.5 + k * 3.0, k * 50.0, 0.86, 1.0, false)
		_put("props/DT05", -76.5, 48.9 + k * 3.0, 0.0, 0.86, 1.0, false)
	_put("market/MK16", -77.1, 51.8, 0.0, 0.86, 1.0, false)
	# Flour and grain sacks on pallets (the cover at -108, 22).
	_sack_stack(-108.0, 22.0)


## A domed bread oven against a wall: a stone table, a clay dome, a glowing mouth, a chimney of its own.
func _oven(x: float, z: float, g: float) -> void:
	_box(_ym("rubble", Color(0.8, 0.78, 0.74)), Transform3D(Basis(), Vector3(x, g + 0.4, z + 0.45)), Vector3(2.6, 1.0, 2.3), true)
	_ellipsoid(_ym("clay", Color(0.62, 0.5, 0.42)), Vector3(x, g + 0.9, z + 0.3), Vector3(1.2, 1.15, 1.15), 12, 8)
	_collision_box(Transform3D(Basis(), Vector3(x, g + 1.3, z + 0.3)), Vector3(1.9, 1.0, 1.9))
	var f := z + 1.4
	_box(DARK_STONE, Transform3D(Basis(), Vector3(x, g + 1.28, f - 0.12)), Vector3(1.05, 0.8, 0.4), false)
	_box(_ym("goods_coal"), Transform3D(Basis(), Vector3(x, g + 1.24, f + 0.02)), Vector3(0.74, 0.54, 0.16), false)
	_box(_glow_mat(Color(1.0, 0.36, 0.1), 2.6), Transform3D(Basis(), Vector3(x, g + 1.1, f + 0.05)), Vector3(0.62, 0.22, 0.14), false)
	_box(DARK_STONE, Transform3D(Basis(), Vector3(x, g + 0.94, f + 0.08)), Vector3(1.2, 0.1, 0.5), false)
	_fire_light(Vector3(x, g + 1.4, f + 0.8), 2.2, 6.0)
	_stack(Vector3(x, g + 1.7, z - 0.25), 5.2, 0.46, 0.9)
	_beam(_ym("oak_weathered"), Vector3(x + 1.5, g, f + 0.1), Vector3(x + 1.3, g + 2.3, f - 0.5), 0.05)   # the peel
	_box(_ym("oak_weathered"), Transform3D(Basis(Vector3.RIGHT, -0.25), Vector3(x + 1.28, g + 2.45, f - 0.56)), Vector3(0.36, 0.5, 0.04), false)


func _vat(x: float, z: float, r: float, h: float) -> void:
	var at := _at(x, z)
	_frustum(_ym("oak_stained"), at, r, r * 0.88, h, 14)
	for y: float in [0.18, 0.5, 0.82]:
		_cylinder(IRON, at + Vector3.UP * h * y, r * (1.02 - 0.12 * y), 0.08, 14, false)
	_cylinder(_ym("goods_dark"), at + Vector3.UP * (h - 0.02), r * 0.78, 0.04, 14, false)
	_collision_cylinder(at, r, h)
	_beam(_ym("oak_weathered"), at + Vector3(0.1, h - 0.2, 0), at + Vector3(0.5, h + 0.75, 0.2), 0.05)


## Sacks piled on a pallet, in the shape of the crate stack that stood here.
func _sack_stack(x: float, z: float) -> void:
	var at := _at(x, z)
	_box(_ym("oak_weathered"), Transform3D(Basis(), at + Vector3.UP * 0.08), Vector3(2.5, 0.16, 2.5), false)
	var sack := _ym("cloth_burlap", Color(0.72, 0.68, 0.6))
	for l in 3:
		for i in 3:
			for j in 4:
				_ellipsoid(sack, at + Vector3((i - 1) * 0.8, 0.34 + l * 0.36, (j - 1.5) * 0.6), Vector3(0.45, 0.24, 0.36), 7, 4, Basis(Vector3.UP, (l + i * j) * 0.4))
	for q: Array in [[0.4, 0.0], [-0.6, 0.4]]:
		for l in 3:
			for s: float in [-0.25, 0.25]:
				_ellipsoid(sack, at + Vector3(q[0] + s, 1.36 + l * 0.33, q[1]), Vector3(0.36, 0.22, 0.52), 7, 4, Basis(Vector3.UP, l * 0.7))
	for q: Vector2 in [Vector2(1.8, 0.6), Vector2(1.9, -0.5)]:
		_ellipsoid(sack, at + Vector3(q.x, 0.55, q.y), Vector3(0.46, 0.6, 0.46), 9, 6)


func _garrison_garden() -> void:
	var r := _r(-74, 8, -56, 28)
	_pen(r, [["s", -68.5, -61.5], ["n", -68.0, -62.0], ["w", 15.5, 20.5], ["e", 15.5, 20.5]])
	var plants := ["goods_cabbage", "goods_leek", "goods_bean", "goods_turnip"]
	for k in 5:
		var z := 10.2 + k * 1.75 if k < 3 else 21.8 + (k - 3) * 1.9
		var pl: String = plants[k % 4]
		_plant_row(-73.0, -66.4, z, pl, 0.27, 0.62)
		_plant_row(-63.6, -57.0, z, plants[(k + 2) % 4], 0.27, 0.62)
	_plant_row(-73.0, -66.4, 25.6, "goods_cabbage", 0.27, 0.62, 0.9)
	_plant_row(-63.6, -57.0, 25.6, "goods_bean", 0.3, 0.7, 0.8)
	# The scarecrow: an old surcoat on a pole.
	var at := _at(-65.0, 18.0)
	_box(_ym("oak_weathered"), Transform3D(Basis(Vector3.BACK, 0.06), at + Vector3.UP * 1.1), Vector3(0.1, 2.3, 0.1), true)
	_box(_ym("oak_weathered"), Transform3D(Basis(Vector3.BACK, 0.06), at + Vector3.UP * 1.6), Vector3(1.7, 0.08, 0.08), false)
	_put3("props/DT18", Transform3D(Basis().scaled(Vector3(1.5, 1.0, 1.0)), at + Vector3(0, 0.55, 0.07)), false)
	_ellipsoid(_ym("cloth_burlap", Color(0.7, 0.66, 0.6)), at + Vector3(-0.1, 2.15, 0), Vector3(0.19, 0.24, 0.19), 8, 5)
	_put("cottages/CO15", -56.8, 13.4, 90.0, 0.0, 1.0, false)
	_put("stable/ST23", -69.6, 18.4, 60.0)
	_put("market/MK07", -61.0, 18.8, 0.0, 0.0, 1.0, false)


# ---- Barracks yard: where soldiers live. Tents, washing, a cook fire, the latrine over the ditch ----

func _barracks_yard() -> void:
	# The latrine row: a long mean shed with four doors, on the wall.
	var g := _house(_r(-118, 78.6, -107, 82.4), "n", 2.7, {"door": NAN, "roof": _ym("shingles", Color(0.68, 0.68, 0.68)), "pitch": 0.34, "over": 0.35, "thick": 0.16})
	for k in 4:
		var x := -116.4 + k * 2.6
		_box(_ym("oak_weathered"), Transform3D(Basis(Vector3.UP, 0.0 if k != 2 else -0.5), Vector3(x, g + 1.0, 78.52 - (0.2 if k == 2 else 0.0))), Vector3(0.9, 1.95, 0.08), false)
		_box(_ym("oak_stained"), Transform3D(Basis(), Vector3(x, g + 2.05, 78.52)), Vector3(1.2, 0.16, 0.2), false)
		_box(_ym("goods_dark"), Transform3D(Basis(Vector3.BACK, PI * 0.25), Vector3(x, g + 1.6, 78.47)), Vector3(0.14, 0.14, 0.04), false)
	_put("blacksmith/BS15", -109.6, 78.0, 0.0, 0.0, 1.0, false)
	# The wash place.
	_put("stable/ST08", -120.8, 66.0, 90.0)
	_put("stable/ST08", -120.8, 68.2, 90.0)
	_put("cottages/CO09", -116.4, 65.4)
	_put("cottages/CO09", -116.0, 67.6, 6.0)
	_put("cottages/CO08", -116.4, 69.8)
	_put("cottages/CO10", -119.0, 67.2, 0.0, 0.0, 1.0, false)
	_put("cottages/CO10", -118.8, 70.4, 0.0, 0.0, 1.0, false)
	# Cleaning arms: benches, a grindstone, shields set out to dry, sand barrels for scouring mail.
	for z: float in [32.4, 39.4]:
		_put("castle_approach/CP10", -102.4, z, 90.0)
	_grindstone(-102.5, 36.0, 90.0)
	_put("castle_approach/CP13", -102.6, 34.3, 90.0, 0.0, 0.85)
	_put("blacksmith/BS19", -102.6, 37.8, 90.0)
	_put("props/DT19", -102.3, 40.6, 40.0, 0.0, 1.0, false)
	# The overflow tents round their fire.
	for t: Array in [[-91.0, 72.6, 8.0], [-85.4, 73.8, -6.0], [-73.6, 73.6, 5.0], [-66.4, 72.8, -9.0]]:
		_scene("res://levels/tithelands/props/tent.tscn", t[0], t[1], t[2])
	_scene("res://assets/outpost/vfx/FX09_campfire.scn", -79.4, 72.0)
	_put("inn/IN11", -79.4, 72.0)
	for s: Array in [[-81.4, 71.2, 65.0], [-77.4, 71.4, -70.0], [-79.6, 74.2, 4.0]]:
		_put("castle_approach/CP10", s[0], s[1], s[2])
	_put("blacksmith/BS13", -81.8, 76.2, 0.0)
	_put("castle_approach/CP12", -88.2, 76.0, 20.0)
	_put("inn/IN17", -70.2, 76.2, 80.0)
	_put("castle_approach/CP11", -70.0, 70.0, 20.0)
	_put("props/DT19", -88.4, 71.0, 100.0, 0.0, 1.0, false)
	_put("cottages/CO08", -69.9, 78.4, 0.0)
	_put("props/DT03", -76.4, 74.8, 0.0, 0.0, 1.0, false)


## A treadle grindstone in its wooden frame.
func _grindstone(x: float, z: float, yaw: float) -> void:
	var at := _at(x, z)
	var b := Basis(Vector3.UP, deg_to_rad(yaw))
	for s: float in [-1.0, 1.0]:
		for t: float in [-1.0, 1.0]:
			_beam(_ym("oak_stained"), at + b * Vector3(t * 0.62, 0, s * 0.22), at + b * Vector3(t * 0.4, 0.88, s * 0.18), 0.1)
		_b(_ym("oak_stained"), at, yaw, Vector3(0, 0.84, s * 0.2), Vector3(1.4, 0.1, 0.1))
	_frustum(_ym("limestone_wet"), at + b * Vector3(0, 0.86, -0.08), 0.46, 0.46, 0.16, 16, b * Basis(Vector3.RIGHT, PI * 0.5), true)
	_tube(IRON, at + b * Vector3(0, 0.86, -0.34), at + b * Vector3(0, 0.86, 0.4), 0.03, 6)
	_beam(IRON, at + b * Vector3(0, 0.86, 0.4), at + b * Vector3(0, 0.6, 0.4), 0.04)
	_collision_box(Transform3D(b, at + Vector3.UP * 0.65), Vector3(1.2, 1.3, 0.45))


# ---- Carpenters: raw timber, sawdust, a wheel half made ----

func _carpenters() -> void:
	_shed(_r(-70, 48, -60, 57), 3.3, _ym("shingles", Color(0.72, 0.72, 0.72)), "n", 1)
	_put("carpenter/CR02", -67.6, 49.6); _put("carpenter/CR02", -63.4, 49.6)
	_put("carpenter/CR06", -67.4, 49.6, 0.0, 0.92, 1.0, false); _put("carpenter/CR05", -63.0, 49.6, 0.0, 0.92, 1.0, false)
	_put("carpenter/CR04", -63.9, 49.6, 20.0, 0.92, 1.0, false)
	_wheel(_at(-65.2, 52.6, 0.72), Basis(Vector3.RIGHT, 0.0), 0.72)   # a wheel on the bench block, being spoked
	_box(_ym("oak_weathered"), Transform3D(Basis(), _at(-65.2, 52.6, 0.3)), Vector3(0.8, 0.72, 0.8), true)
	_lamp(-65.0, 51.6, 2.9)
	_put("carpenter/CR12", -61.2, 55.4, 90.0); _put("carpenter/CR12", -61.2, 53.6, 90.0)
	_put("carpenter/CR13", -66.4, 55.6); _put("carpenter/CR03", -68.4, 54.0, 90.0)
	_put("carpenter/CR10", -65.4, 50.9, 0.0, 0.02, 1.0, false); _put("carpenter/CR10", -62.6, 51.6, 60.0, 0.02, 1.0, false)
	# The saw trestle: a trunk up on it, half sawn, the long saw standing in the cut.
	var at := _at(-52.0, 62.0)
	var oak := _ym("oak_weathered")
	for x: float in [-2.6, 1.6]:
		for s: float in [-1.0, 1.0]:
			_beam(oak, at + Vector3(x, 0, s * 1.05), at + Vector3(x, 1.75, s * 0.1), 0.2)
		_box(oak, Transform3D(Basis(), at + Vector3(x, 1.62, 0)), Vector3(0.24, 0.2, 1.3), false)
	_tube(_ym("goods_trodden"), at + Vector3(-3.4, 2.02, 0), at + Vector3(0.6, 2.02, 0), 0.34, 10)
	for s: float in [-0.19, 0.19]:   # the sawn end, two slabs apart
		_box(_ym("goods_sawn"), Transform3D(Basis(Vector3.UP, s * 0.12), at + Vector3(1.8, 2.02, s)), Vector3(2.6, 0.56, 0.24), false)
	_box(IRON, Transform3D(Basis(), at + Vector3(0.75, 1.75, 0)), Vector3(0.16, 1.9, 0.02), false)
	for y: float in [0.75, 2.75]:
		_box(oak, Transform3D(Basis(), at + Vector3(0.75, y, 0)), Vector3(0.07, 0.07, 0.6), false)
	_collision_box(Transform3D(Basis(), at + Vector3(-0.4, 1.2, 0)), Vector3(6.0, 2.4, 0.7))
	_box(_ym("goods_shaving", Color(0.8, 0.74, 0.66)), Transform3D(Basis(), at + Vector3(0.7, 0.04, 0)), Vector3(1.6, 0.12, 1.1), false)
	_put("carpenter/CR08", -54.6, 64.6); _put("carpenter/CR08", -50.4, 65.0, 6.0)
	_put("carpenter/CR10", -49.2, 61.0, 20.0, 0.02, 1.0, false)
	# Timber stacked to season, on bearers, open to the air.
	for k in 2:
		var z := 49.9 + k * 1.35
		for l in 4 - k:
			for n in 4:
				_box(_ym("goods_sawn", Color(0.62, 0.6, 0.56)) if (n + l) % 3 else _ym("oak_weathered"), Transform3D(Basis(Vector3.UP, 0.01 * (n - l)), _at(-40.5, z, 0.32 + l * 0.34) + Vector3(0.1 * n, 0, (n - 1.5) * 0.28)), Vector3(6.0, 0.22, 0.25), false)
			for x: float in [-2.4, 0.0, 2.4]:
				_box(_ym("oak_weathered"), Transform3D(Basis(), _at(-40.5 + x, z, 0.16 + l * 0.34)), Vector3(0.14, 0.12, 1.15), false)
		_collision_box(Transform3D(Basis(), _at(-40.5, z, 0.2 + (4 - k) * 0.17)), Vector3(6.1, (4 - k) * 0.34 + 0.3, 1.15))
	# The two wagons in the yard's middle carry the timber in (the cover at -50, 24).
	_timber_wagons()


func _timber_wagons() -> void:
	var oak := _ym("oak_weathered")
	var y := minf(_h(-50, 24), minf(_h(-50, 18), _h(-50, 30)))
	var basis := Basis(Vector3.UP, PI * 0.5)
	for k in 3:   # the same three wagons, in the same places, as castle_works' "wagons" cover
		var c := Vector3(-50, y, 24) + basis.x * lerpf(-4.0, 4.0, (k + 0.5) / 3.0)
		var wb := basis.rotated(Vector3.UP, sin(k * 1.9) * 0.12)
		_box(oak, Transform3D(wb, c + Vector3.UP * 0.82), Vector3(3.4, 0.2, 1.7), false)
		for s: float in [-1.0, 1.0]:
			_box(oak, Transform3D(wb, c + Vector3.UP * 1.05 + wb.z * s * 0.82), Vector3(3.4, 0.5, 0.1), false)
			for sx: float in [-1.0, 1.0]:
				_wheel(c + wb.x * sx * 1.05 + wb.z * s * 0.95 + Vector3.UP * 0.5, wb * Basis(Vector3.RIGHT, PI * 0.5), 0.5)
				_box(oak, Transform3D(wb, c + wb.x * sx * 1.5 + wb.z * s * 0.82 + Vector3.UP * 1.6), Vector3(0.1, 1.2, 0.1), false)
		for l in 3:
			for n in 4 - l:
				var o := wb.z * (n - (3 - l) * 0.5) * 0.4 + Vector3.UP * (1.1 + l * 0.36 + 0.02)
				_tube(_ym("goods_trodden") if (n + l + k) % 2 else _ym("oak_weathered", Color(0.8, 0.74, 0.68)), c + o - wb.x * 1.75, c + o + wb.x * 1.7, 0.2, 8)


## A cart wheel; `b.y` is its axle.
func _wheel(c: Vector3, b: Basis, r: float) -> void:
	var oak := _ym("oak_stained")
	for k in 12:
		var a := TAU * k / 12.0
		_box(oak, Transform3D(b * Basis(Vector3.UP, -a), c + b * Vector3(cos(a) * r * 0.92, 0, sin(a) * r * 0.92)), Vector3(r * 0.16, 0.09, r * 0.54), false)
	for k in 4:
		_box(_ym("oak_weathered"), Transform3D(b * Basis(Vector3.UP, k * PI * 0.25), c), Vector3(r * 1.7, 0.06, 0.07), false)
	_frustum(oak, c - b.y * 0.11, 0.11, 0.11, 0.22, 8, b, true)


# ---- Siege yard: a great engine half built, stone shot, the hoist at the wall ----

func _siege_yard() -> void:
	_great_engine(-34.0, 59.6)
	_ballista_on_trestle(-41.6, 58.6)
	_shot(-27.0, 56.2, 5); _shot(-27.0, 58.6, 4)
	_put("carpenter/CR16", -27.2, 64.6, 12.0); _put("carpenter/CR16", -27.2, 64.6, 4.0, 0.34)
	_put("castle_approach/CP16", -37.4, 55.4); _put("castle_approach/CP16", -29.6, 66.0, 60.0)
	_put("carpenter/CR03", -39.4, 64.6, 15.0); _put("carpenter/CR11", -42.4, 66.0, 80.0)
	_put("carpenter/CR10", -35.6, 65.0, 0.0, 0.02, 1.0, false)
	# The wall's stores: great bolts, shot, and the hoist that sends them up to the ballista.
	_bolts(-41.6, 74.4); _bolts(-41.6, 75.8, 180.0)
	_shot(-37.6, 75.2, 4)
	_crane(-33.6, 75.6, -20.0, 6.4, 2.6, 1.1)
	_box(_ym("wicker", Color(0.7, 0.65, 0.55)), Transform3D(Basis(Vector3.UP, 0.4), _at(-31.15, 74.7, 0.95)), Vector3(0.7, 0.5, 0.7), false)
	_put("castle_approach/CP15", -29.4, 75.6, 0.0)


## A trebuchet under construction: the tall frame up, braces half on, its long arm lying ready, sheerlegs above.
func _great_engine(x: float, z: float) -> void:
	var at := _at(x, z)
	var oak := _ym("oak_stained")
	var raw := _ym("goods_sawn", Color(0.66, 0.6, 0.52))
	for s: float in [-1.0, 1.0]:
		_box(oak, Transform3D(Basis(), at + Vector3(0, 0.25, s * 1.6)), Vector3(7.4, 0.42, 0.42), true)
		_beam(oak, at + Vector3(-2.6, 0.4, s * 1.6), at + Vector3(0, 5.9, s * 1.15), 0.34, true)
		_beam(oak if s < 0.0 else raw, at + Vector3(2.6, 0.4, s * 1.6), at + Vector3(0, 5.9, s * 1.15), 0.34, true)
		_beam(raw, at + Vector3(0, 0.4, s * 1.6), at + Vector3(0, 5.8, s * 1.15), 0.3, true)
		_beam(raw, at + Vector3(-1.75, 2.2, s * 1.48), at + Vector3(1.75, 2.2, s * 1.48), 0.22)
		_box(IRON, Transform3D(Basis(), at + Vector3(0, 5.95, s * 1.15)), Vector3(0.6, 0.5, 0.4), false)
	for q: float in [-3.4, 0.0, 3.4]:
		_box(oak, Transform3D(Basis(), at + Vector3(q, 0.25, 0)), Vector3(0.36, 0.36, 3.3), false)
	_beam(raw, at + Vector3(-1.3, 3.2, -1.38), at + Vector3(-1.3, 3.2, 1.38), 0.2)
	_tube(oak, at + Vector3(0, 6.1, -1.5), at + Vector3(0, 6.1, 1.5), 0.17, 8)
	# A ladder against it, a rope down from the axle.
	for s: float in [-0.24, 0.24]:
		_beam(_ym("oak_weathered"), at + Vector3(3.5 , 0, s), at + Vector3(0.45, 5.7, s), 0.08)
	for k in 11:
		_box(_ym("oak_weathered"), Transform3D(Basis(), (at + Vector3(3.5, 0, 0)).lerp(at + Vector3(0.45, 5.7, 0), (k + 1) / 12.0)), Vector3(0.06, 0.06, 0.5), false)
	_tube(_ym("rope"), at + Vector3(-0.15, 6.2, 0.2), at + Vector3(-0.5, 0.6, 0.3), 0.03, 5)
	# The throwing arm on blocks alongside, tapering, with its iron straps.
	var arm := _at(x + 0.6, z + 4.0)
	for q: float in [-3.0, 2.6]:
		_box(_ym("oak_weathered"), Transform3D(Basis(), arm + Vector3(q, 0.25, 0)), Vector3(0.4, 0.55, 0.9), false)
	_frustum(raw, arm + Vector3(-4.4, 0.8, 0), 0.3, 0.15, 8.6, 8, Basis(Vector3.BACK, -PI * 0.5), true)
	for q: float in [-3.9, -2.9, -1.9]:
		_frustum(IRON, arm + Vector3(q, 0.8, 0), 0.32, 0.31, 0.14, 8, Basis(Vector3.BACK, -PI * 0.5), true)
	_collision_box(Transform3D(Basis(), arm + Vector3(-0.1, 0.5, 0)), Vector3(8.6, 1.0, 0.7))


func _ballista_on_trestle(x: float, z: float) -> void:
	var at := _at(x, z)
	var oak := _ym("oak_stained")
	for q: float in [-1.4, 1.2]:
		for s: float in [-1.0, 1.0]:
			_beam(_ym("oak_weathered"), at + Vector3(s * 0.6, 0, q), at + Vector3(s * 0.14, 0.95, q), 0.12)
		_box(_ym("oak_weathered"), Transform3D(Basis(), at + Vector3(0, 0.93, q)), Vector3(0.7, 0.12, 0.14), false)
	_box(oak, Transform3D(Basis(), at + Vector3(0, 1.15, 0)), Vector3(0.34, 0.3, 4.2), false)
	_box(_ym("goods_sawn"), Transform3D(Basis(), at + Vector3(0, 1.31, 0.3)), Vector3(0.1, 0.05, 3.2), false)
	for y: float in [0.95, 1.75]:
		_box(oak, Transform3D(Basis(), at + Vector3(0, y, -1.7)), Vector3(1.5, 0.16, 0.34), false)
	for s: float in [-1.0, 1.0]:
		_box(oak, Transform3D(Basis(), at + Vector3(s * 0.66, 1.35, -1.7)), Vector3(0.16, 0.9, 0.34), false)
		_cylinder(_ym("rope"), at + Vector3(s * 0.4, 1.0, -1.7), 0.12, 0.74, 8, false)
	_beam(oak, at + Vector3(-0.4, 1.35, -1.7), at + Vector3(-1.75, 1.45, -1.05), 0.12)   # one arm fitted
	_beam(oak, at + Vector3(1.3, 0.08, 0.2), at + Vector3(1.7, 0.08, 1.8), 0.12)   # the other on the ground
	_collision_box(Transform3D(Basis(), at + Vector3(0, 0.85, -0.1)), Vector3(1.0, 1.7, 4.3))


## Wagons in the places (and the solid shape) of a "wagons" cover: "timber", "supply" or "arms".
func _wagons(x: float, z: float, yaw: float, length: float, load_: String) -> void:
	var oak := _ym("oak_weathered")
	var basis := Basis(Vector3.UP, deg_to_rad(yaw))
	var ex := basis.x * length * 0.5
	var y := minf(_h(x, z), minf(_h(x + ex.x, z + ex.z), _h(x - ex.x, z - ex.z)))
	var n := maxi(1, int(length / 4.0))
	for k in n:
		var c := Vector3(x, y, z) + basis.x * lerpf(-length * 0.5 + 2.0, length * 0.5 - 2.0, (k + 0.5) / n if n > 1 else 0.5)
		var wb := basis.rotated(Vector3.UP, sin(k * 1.9) * 0.12)
		_box(oak, Transform3D(wb, c + Vector3.UP * 0.82), Vector3(3.4, 0.2, 1.7), false)
		for s: float in [-1.0, 1.0]:
			_box(oak, Transform3D(wb, c + Vector3.UP * 1.1 + wb.z * s * 0.82), Vector3(3.4, 0.6, 0.1), false)
			_box(oak, Transform3D(wb, c + Vector3.UP * 1.1 + wb.x * s * 1.68), Vector3(0.1, 0.6, 1.6), false)
			for sx: float in [-1.0, 1.0]:
				_wheel(c + wb.x * sx * 1.05 + wb.z * s * 0.95 + Vector3.UP * 0.5, wb * Basis(Vector3.RIGHT, PI * 0.5), 0.5)
		if load_ == "supply" and k % 2 == 0:
			for i in 4:
				for s: float in [-0.4, 0.4]:
					_barrel_at(c + wb * Vector3((i - 1.5) * 0.8, 0.92, s), 0.36, 0.95)
			for i in 3:
				_ellipsoid(_ym("cloth_burlap", Color(0.72, 0.68, 0.6)), c + wb * Vector3((i - 1.0) * 1.0, 2.02, 0.1), Vector3(0.5, 0.22, 0.34), 7, 4, wb)
		elif load_ == "supply":
			for l in 3:
				for i in 4:
					for s: float in [-0.4, 0.4]:
						_ellipsoid(_ym("cloth_burlap", Color(0.72, 0.68, 0.6)), c + wb * Vector3((i - 1.5) * 0.78, 1.15 + l * 0.36, s), Vector3(0.46, 0.24, 0.42), 7, 4, wb * Basis(Vector3.UP, 0.25 * (i + l)))
		else:
			for s: float in [-1.0, 1.0]:
				_box(_ym("oak_stained"), Transform3D(wb, c + wb * Vector3(s * 0.85, 1.4, 0.0)), Vector3(1.5, 0.95, 1.4), false)
				_box(IRON, Transform3D(wb, c + wb * Vector3(s * 0.85, 1.4, 0.0)), Vector3(0.1, 0.99, 1.44), false)
			for i in 7:   # pikes laid along the top
				var o := wb * Vector3(0, 1.94 + (i % 2) * 0.08, (i - 3.0) * 0.16)
				_tube(oak, c + o - wb.x * 1.65, c + o + wb.x * 1.6, 0.03, 5)
				_frustum(IRON, c + o + wb.x * 1.6, 0.05, 0.0, 0.28, 5, wb * Basis(Vector3.BACK, -PI * 0.5))


func _barrel_at(foot: Vector3, r: float, h: float) -> void:
	_frustum(_ym("oak_stained"), foot, r * 0.86, r, h * 0.5, 10)
	_frustum(_ym("oak_stained"), foot + Vector3.UP * h * 0.5, r, r * 0.86, h * 0.5, 10, Basis(), true)
	for t: float in [0.16, 0.8]:
		_cylinder(IRON, foot + Vector3.UP * h * t, r * 0.96, 0.06, 10, false)


# ==== Stage 3: the lower yard, east half ==============================================

func _gate_yard() -> void:
	# The toll: a table with coin box and scales, a chest, the list of dues on its board.
	_put("castle_approach/CP09", 15.0, 64.6, 90.0)
	_put("market/MK22", 15.0, 63.7, 90.0, 0.0, 1.0, false)
	_put("castle_approach/CP12", 15.7, 66.8, 90.0)
	_put("inn/IN20", 15.9, 62.4, -60.0)
	_put("castle_approach/CP15", 15.8, 68.4, 80.0)
	# The guards' corner.
	_put("castle_approach/CP10", 15.6, 71.4, 90.0)
	_put("castle_approach/CP11", 16.0, 73.4, 90.0)
	_put("inn/IN09", 15.6, 71.0, 0.0, 0.46, 1.0, false)


# ---- Carters' yard: everything the castle eats and burns arrives here. The great hoist, the loaded wagons ----

func _carters() -> void:
	_shed(_r(27, 50, 33, 56), 2.9, _ym("shingles", Color(0.72, 0.72, 0.72)), "e")
	_put("castle_approach/CP09", 30.0, 52.6, 0.0)
	_put("market/MK08", 31.6, 54.8); _put("market/MK13", 28.4, 54.9, 90.0)
	_lamp(30.0, 53.4, 2.55)
	_wagons(50.0, 44.0, 90.0, 12.0, "supply")
	_crane(41.0, 56.0, 25.0, 6.8, 3.4, 2.6)
	_b(_ym("oak_weathered"), _at(41.0, 56.0), 25.0, Vector3(3.4, 2.1, 0), Vector3(1.1, 0.9, 1.1))
	_b(IRON, _at(41.0, 56.0), 25.0, Vector3(3.4, 2.1, 0), Vector3(1.14, 0.1, 1.14))
	_put("carpenter/CR11", 37.2, 53.0, 100.0); _put("carpenter/CR11", 45.0, 59.0, 65.0)
	_put("castle_approach/CP14", 38.4, 59.2); _put("castle_approach/CP15", 41.6, 60.2, 12.0)
	_put("market/MK08", 36.2, 57.6); _put("market/MK08", 36.8, 58.6, 70.0); _put("market/MK14", 44.4, 52.2, 20.0)
	_put("carpenter/CR12", 46.6, 52.4, 80.0)
	# The east wall's stores: bolts and shot, the twin of the west side's.
	_bolts(30.6, 74.4); _bolts(30.6, 75.8, 180.0)
	_shot(35.0, 75.2, 4)
	_crane(39.0, 75.6, 200.0, 6.4, 2.6, 1.1)
	_box(_ym("wicker", Color(0.7, 0.65, 0.55)), Transform3D(Basis(Vector3.UP, 0.4), _at(36.55, 74.7, 0.95)), Vector3(0.7, 0.5, 0.7), false)
	_put("castle_approach/CP15", 42.4, 75.6)


## A lantern hung at a height, with its small light.
func _lamp(x: float, z: float, up: float, energy := 1.1, reach := 6.5, color := FIRE_COLOR) -> void:
	_put("castle_approach/CP17", x, z, 0.0, up - 0.35, 1.0, false)
	_light(_at(x, z, up - 0.4), color, energy, reach)


# ---- Smiths: fire, soot, hammered iron. The only orange light on this side ----

func _smiths() -> void:
	var g := _h(55.8, 70.2)
	var c := Vector3(55.6, g, 73.6)   # its back to the south, so the fire faces the street
	_box(_ym("rubble", Color(0.62, 0.6, 0.58)), Transform3D(Basis(), c + Vector3.UP * 0.4), Vector3(3.0, 1.0, 1.9), true)
	_coals(c + Vector3(0, 0.94, -0.15), 1.9, 1.1)
	for s: float in [-1.0, 1.0]:
		_box(DARK_STONE, Transform3D(Basis(), c + Vector3(s * 1.25, 1.55, 0.3)), Vector3(0.4, 1.5, 1.2), true)
	_box(STONE, Transform3D(Basis(), c + Vector3(0, 1.55, 0.8)), Vector3(2.9, 1.5, 0.3), true)
	_box(DARK_STONE, Transform3D(Basis(), c + Vector3(0, 2.45, 0.25)), Vector3(3.1, 0.4, 1.5), false)
	_frustum(STONE, c + Vector3(0, 2.6, 0.3), 1.35, 0.7, 1.3, 4, Basis(Vector3.UP, PI * 0.25))
	_stack(c + Vector3(0, 3.6, 0.3), 5.6, 0.5, 1.2)
	_fire_light(c + Vector3(0, 1.9, -1.2), 3.4, 11.0)
	_put("blacksmith/BS05", 53.2, 72.6)
	for a: Array in [[53.2, 68.4, 0.0], [58.9, 68.4, 40.0]]:
		_put("blacksmith/BS03", a[0], a[1], a[2])
	_b(_glow_mat(Color(1.0, 0.3, 0.07), 1.8), _at(53.2, 68.4), 20.0, Vector3(0.1, 0.93, 0), Vector3(0.7, 0.04, 0.07))   # the bar being worked
	_put("blacksmith/BS14", 57.8, 72.0); _put("blacksmith/BS09", 51.3, 69.4, 90.0); _put("blacksmith/BS08", 60.2, 72.4, 90.0)
	_put("blacksmith/BS19", 51.4, 66.8, 90.0); _put("blacksmith/BS16", 60.2, 72.4, 0.0, 0.92, 1.0, false)
	_put("props/DT19", 60.5, 70.4, 30.0, 0.0, 1.0, false)
	_grindstone(60.0, 66.6, 90.0)
	# Charcoal, black and dry under its own roof.
	_shed(_r(43.5, 65.5, 48.5, 71.5), 2.7, _ym("shingles", Color(0.6, 0.6, 0.6)), "wn", 0)
	_heap(45.6, 68.0, 1.7, 1.1, "goods_coal"); _heap(46.4, 69.8, 1.2, 0.8, "goods_coal")
	_put("blacksmith/BS11", 48.0, 72.3); _put("stable/ST23", 49.4, 68.6, 80.0)
	# The farrier: shoes, a rail to tie to, his own anvil.
	_shed(_r(66.5, 65.5, 74, 71.5), 3.0, _ym("shingles", Color(0.68, 0.68, 0.68)), "n")
	_put("stable/ST12", 70.2, 70.4); _put("blacksmith/BS03", 68.4, 68.2, 20.0); _put("blacksmith/BS08", 71.6, 66.6)
	_put("blacksmith/BS16", 71.6, 66.6, 0.0, 0.92, 1.0, false); _put("blacksmith/BS14", 73.0, 68.4)
	for k in 9:   # shoes nailed along the beam
		_put("blacksmith/BS16", 67.4 + k * 0.72, 65.95, 0.0, 0.7 + 0.25 * (k % 2), 0.8, false)
	_lamp(70.2, 68.0, 2.6)


## A loose heap (charcoal, muck, hay): a lumpy mound with a solid core.
func _heap(x: float, z: float, r: float, h: float, mat: String, tint := Color.WHITE) -> void:
	var at := _at(x, z)
	var m := _ym(mat, tint)
	_ellipsoid(m, at, Vector3(r, h, r * 0.85), 12, 8)
	for k in 22:
		var a := k * 2.4 + x
		var q := sqrt((k + 0.5) / 22.0)
		var s := r * _rng.randf_range(0.2, 0.36)
		_ellipsoid(m, at + Vector3(cos(a) * q * r * 0.92, h * (1.0 - q * q) * 0.86, sin(a) * q * r * 0.78), Vector3(s, s * 0.6, s * 0.8), 7, 4, Basis(Vector3(_rng.randf() - 0.5, 1, _rng.randf() - 0.5).normalized(), a))
	_tufts(at, Vector3(r, h, r * 0.85), int(r * 45.0), mat)
	_collision_box(Transform3D(Basis(), at + Vector3.UP * h * 0.36), Vector3(r * 1.3, h * 0.72, r * 1.1))


## Loose straws standing out of a mound, so it reads as hay or muck and not as stone. Coal gets none.
func _tufts(c: Vector3, r: Vector3, n: int, mat: String) -> void:
	if mat == "goods_coal":
		return
	var was := _small
	_small = true
	var straw := _ym("straw", Color(1.0, 0.95, 0.7) if mat == "straw" else Color(0.5, 0.42, 0.28))
	for k in n:
		var d := Vector3(_rng.randf_range(-1, 1), _rng.randf_range(0.0, 1), _rng.randf_range(-1, 1)).normalized()
		var p := c + d * r * _rng.randf_range(0.9, 1.04)
		var lie := (d.cross(Vector3(_rng.randf() - 0.5, _rng.randf() - 0.5, _rng.randf() - 0.5)).normalized() + d * 0.35).normalized()
		_beam(straw, p - lie * 0.25, p + lie * _rng.randf_range(0.25, 0.55), 0.04)
	_small = was


# ---- Horses: the long stable, the barn stuffed with hay, the empty paddock ----

func _horses() -> void:
	for k in 5:
		var z := 28.5 + k * 5.0
		_put("stable/ST06", 95.2, z, 90.0)
		if k in [1, 2]:   # the dogs lie here
			continue
		_put("stable/ST07", 85.4, z, 90.0)
		_put("stable/ST05", 93.4, z + 1.2, k * 40.0, 0.0, 1.0, false)
		if k == 3:
			_put("stable/ST08", 85.2, z + 1.7, 90.0)
	_put("stable/ST15", 84.6, 48.4, 90.0); _put("stable/ST17", 84.5, 45.9, 90.0); _put("stable/ST18", 84.5, 38.6, 90.0, 0.0, 1.0, false)
	_lamp(90.0, 33.0, 3.0); _lamp(90.0, 46.5, 3.0)
	# The hay barn: tall, open to the lane, filled to the rafters.
	var g := _shed(_r(58, 21, 70, 29), 4.3, _ym("thatch", Color(0.62, 0.58, 0.5)), "nw", 2)
	var hay := _ym("straw", Color(0.85, 0.82, 0.62))
	_box(hay, Transform3D(Basis(), Vector3(62.4, g + 1.7, 23.6)), Vector3(8.0, 3.4, 4.2), true)
	for k in 9:
		_ellipsoid(hay, Vector3(58.9 + k * 0.95, g + 3.2 + 0.3 * (k % 3), 23.4 + 0.4 * (k % 2)), Vector3(1.0, 0.8, 1.9), 12, 7)
	for k in 8:   # the face of the stack bulges and slumps
		var c := Vector3(58.9 + k * 1.0, g + 0.3 + 0.5 * (k % 2), 25.55)
		var r := Vector3(0.95, 2.4 - 0.5 * (k % 3), 0.75)
		_ellipsoid(hay, c, r, 12, 8)
		_tufts(c, r, 150, "straw")
	for s: float in [-0.24, 0.24]:   # the ladder up the hay
		_beam(_ym("oak_weathered"), Vector3(65.3 + s, g, 27.3), Vector3(65.3 + s, g + 4.0, 25.8), 0.07)
	for k in 9:
		_box(_ym("oak_weathered"), Transform3D(Basis(), Vector3(65.3, g, 27.3).lerp(Vector3(65.3, g + 4.0, 25.8), (k + 1) / 10.0)), Vector3(0.5, 0.05, 0.05), false)
	_lamp(61.6, 28.4, 3.6, 1.6, 11.0, Color(1.0, 0.72, 0.42)); _lamp(67.6, 28.4, 3.6, 1.2, 8.0, Color(1.0, 0.72, 0.42))
	_put("stable/ST04", 68.2, 27.2, 12.0); _put("stable/ST05", 62.0, 28.4, 0.0, 0.0, 1.0, false); _put("stable/ST23", 60.0, 30.6, 30.0)
	_put("stable/ST22", 58.3, 28.2, 0.0, 0.0, 1.0, false)
	_well(75.5, 26.0)
	_put("stable/ST08", 75.5, 28.7); _put("stable/ST12", 73.0, 31.0)
	# The paddock: rails, a rack of hay, trodden mud, and a training post worn smooth.
	var r := _r(104, 30, 121, 55)
	_pen(r, [["w", 40.0, 45.0], ["n", 110.0, 114.0], ["s", 110.0, 114.0]], 1.35, true)
	_put("stable/ST06", 119.4, 42.0, 90.0); _put("stable/ST08", 105.4, 50.0, 90.0)
	_put("stable/ST05", 113.0, 36.0, 0.0, 0.0, 1.0, false); _put("stable/ST05", 118.0, 40.4, 70.0, 0.0, 1.0, false)
	_cylinder(_ym("oak_stained"), _at(113.0, 46.0, -0.2), 0.16, 2.4, 9, true)
	_tube(_ym("rope"), _at(113.0, 46.0, 1.7), _at(114.6, 47.6, 0.05), 0.03, 5)
	for k in 3:
		_box(STONE, Transform3D(Basis(), _at(103.0 - k * 0.42, 38.2, 0.15 + (2 - k) * 0.22)), Vector3(0.42, 0.3 + (2 - k) * 0.44, 0.9), true)   # mounting block
	# The muck heap, kerbed with old boards, steaming.
	_heap(116.2, 58.7, 2.7, 1.5, "goods_manure", Color(0.62, 0.58, 0.54)); _heap(113.6, 58.4, 1.5, 0.8, "goods_manure", Color(0.7, 0.62, 0.5))
	for k in 2:
		_box(_ym("oak_weathered"), Transform3D(Basis(), _at(116.0, 60.5, 0.2 + k * 0.32)), Vector3(8.0, 0.3, 0.1), k == 0)
	_put("stable/ST23", 111.4, 57.2, 60.0); _put("stable/ST22", 119.6, 57.4, 60.0, 0.0, 1.0, false)


# ---- Beasts: the dog run, the sties, the slaughter shed with its smokehouse. Wet, dark and foul ----

func _beasts() -> void:
	# The run: split pales taller than a man's chest, bones, a gnawed post.
	_pales(Vector2(109.4, 66), Vector2(114.0, 66)); _pales(Vector2(117.0, 66), Vector2(121, 66))
	_pales(Vector2(121, 66), Vector2(121, 75)); _pales(Vector2(109.4, 75), Vector2(121, 75))
	_put("stable/ST07", 119.8, 70.4, 90.0)
	_cylinder(_ym("oak_weathered"), _at(115.2, 71.6, -0.2), 0.14, 1.5, 7, true)
	_tube(IRON, _at(115.2, 71.6, 0.9), _at(116.7, 72.4, 0.04), 0.03, 5)
	for k in 9:
		var p := Vector2(110.8 + _rng.randf() * 8.5, 67.4 + _rng.randf() * 6.4)
		var a := _rng.randf() * TAU
		_tube(_ym("wax", Color(0.7, 0.66, 0.58)), _at(p.x, p.y, 0.05), _at(p.x + cos(a) * 0.4, p.y + sin(a) * 0.4, 0.05), 0.035, 5)
	# Two pens with a low sty between them.
	_pen(_r(79, 63.5, 94, 71), [["s", 81.0, 84.0], ["s", 89.0, 92.0], ["n", 85.0, 88.0]], 1.05)
	var g := _shed(_r(85, 67.6, 88.4, 70.6), 1.5, _ym("thatch", Color(0.55, 0.52, 0.46)), "ew", 0)
	_box(_ym("straw", Color(0.6, 0.55, 0.45)), Transform3D(Basis(), Vector3(86.7, g + 0.06, 69.1)), Vector3(2.9, 0.12, 2.6), false)
	_put("stable/ST07", 81.0, 64.6); _put("stable/ST08", 91.6, 64.8); _put("stable/ST05", 91.5, 68.6, 0.0, 0.0, 1.0, false)
	_put("blacksmith/BS15", 84.0, 72.0, 0.0, 0.0, 1.0, false)
	_wagon_feed(78.0, 60.0)
	# Slaughter shed and smokehouse: carcasses under the eave, the drain, the smoke.
	g = _house(_r(82, 76.6, 92, 81.5), "n", 3.0, {"stone": true, "roof": _ym("shingles", Color(0.62, 0.62, 0.62)), "chim": [0.8], "dark": [3.2], "door": -2.6})
	var oak := _ym("oak_weathered")
	for x: float in [84.2, 88.2]:
		_box(oak, Transform3D(Basis(), Vector3(x, g + 1.3, 75.0)), Vector3(0.18, 2.6, 0.18), true)
	_box(oak, Transform3D(Basis(), Vector3(86.2, g + 2.5, 75.0)), Vector3(4.6, 0.16, 0.16), false)
	for k in 3:
		var x := 85.0 + k * 1.15
		_tube(IRON, Vector3(x, g + 2.45, 75.0), Vector3(x, g + 2.15, 75.0), 0.02, 4)
		_ellipsoid(_ym("goods_meat", Color(0.75, 0.68, 0.66)), Vector3(x, g + 1.5, 75.0), Vector3(0.27, 0.68, 0.2), 8, 6)
		_ellipsoid(_ym("goods_fat", Color(0.7, 0.66, 0.6)), Vector3(x, g + 1.55, 74.9), Vector3(0.16, 0.5, 0.14), 7, 5)
	_box(_ym("goods_meat", Color(0.32, 0.26, 0.26)), Transform3D(Basis(), Vector3(86.2, g + 0.03, 74.9)), Vector3(3.2, 0.03, 0.8), false)
	_lamp(84.4, 74.6, 2.4, 1.5, 7.0)
	_put("inn/IN13", 86.2, 74.2, 0.0, 0.0, 1.0, false); _put("market/MK11", 90.4, 75.4); _put("inn/IN08", 82.6, 75.2, 90.0)


## Feed bins and hay in the shape of the crate stack that stood here.
func _wagon_feed(x: float, z: float) -> void:
	var at := _at(x, z)
	var oak := _ym("oak_weathered")
	_box(oak, Transform3D(Basis(), at + Vector3.UP * 0.55), Vector3(2.36, 1.1, 2.36), false)
	for s: float in [-0.6, 0.6]:
		_box(_ym("oak_stained"), Transform3D(Basis(), at + Vector3(s, 1.14, 0)), Vector3(1.12, 0.09, 2.44), false)
	for s: float in [-1.1, 0.0, 1.1]:
		_box(_ym("oak_stained"), Transform3D(Basis(), at + Vector3(s, 0.55, 0)), Vector3(0.12, 1.12, 2.42), false)
	_ellipsoid(_ym("straw", Color(0.66, 0.6, 0.48)), at + Vector3(0.4, 1.6, 0), Vector3(0.78, 0.72, 0.78), 9, 6)
	for l in 2:
		_ellipsoid(_ym("cloth_burlap", Color(0.72, 0.68, 0.6)), at + Vector3(-0.6, 1.4 + l * 0.42, 0.4), Vector3(0.56, 0.28, 0.5), 8, 5, Basis(Vector3.UP, l))
	for q: Vector2 in [Vector2(1.8, 0.6), Vector2(1.9, -0.5)]:
		_barrel_at(at + Vector3(q.x, 0, q.y), 0.45, 1.1)


## A close fence of split pales, 1.7 m.
func _pales(a: Vector2, b: Vector2) -> void:
	var oak := _ym("oak_weathered")
	var n := roundi(a.distance_to(b) / 0.3)
	var yaw := -(b - a).angle()
	for k in n:
		var p := a.lerp(b, (k + 0.5) / n)
		_box(oak, Transform3D(Basis(Vector3.UP, yaw) * Basis(Vector3.BACK, _rng.randf_range(-0.04, 0.04)), _at(p.x, p.y, 0.8 + _rng.randf_range(-0.08, 0.06))), Vector3(0.23, 1.75, 0.07), false)
	var m := a.lerp(b, 0.5)
	for y: float in [0.5, 1.35]:
		_box(_ym("oak_stained"), Transform3D(Basis(Vector3.UP, yaw), _at(m.x, m.y, y)), Vector3(a.distance_to(b), 0.12, 0.16), false)
	_collision_box(Transform3D(Basis(Vector3.UP, yaw), _at(m.x, m.y, 0.85)), Vector3(a.distance_to(b), 1.7, 0.16))


# ---- Armoury front: bows being made, harness set out in ranks ----

func _armoury_front() -> void:
	_shed(_r(71.5, -3.2, 80, 2), 2.9, _ym("shingles", Color(0.72, 0.72, 0.72)), "n", 1)
	_put("carpenter/CR02", 75.4, -1.2); _put("blacksmith/BS19", 72.8, -2.3); _put("carpenter/CR10", 76.0, 0.2, 0.0, 0.02, 1.0, false)
	for k in 14:   # staves leaning to season
		var x := 77.2 + k * 0.17
		_beam(_ym("goods_sawn") if k % 3 else _ym("oak_weathered"), _at(x, -2.1 + 0.05 * (k % 2), 0.0), _at(x + 0.05, -2.8, 2.05), 0.05)
	for k in 3:
		_bow(_at(74.6 + k * 0.7, -2.85, 1.7), 1.6)
	_lamp(75.8, -0.6, 2.5)
	for k in 5:
		_harness(84.0 + k * 1.9, 14.3, 180.0 if k % 2 else 172.0)
	_put("castle_approach/CP14", 94.6, 15.4)
	_wagons(74.0, 14.0, 90.0, 10.0, "arms")


## A suit of harness on its stand: steel over a surcoat of the Order.
func _harness(x: float, z: float, yaw: float) -> void:
	var at := _at(x, z)
	var b := Basis(Vector3.UP, deg_to_rad(yaw))
	_b(_ym("oak_stained"), at, yaw, Vector3(0, 0.05, 0), Vector3(0.7, 0.1, 0.5))
	_b(_ym("oak_stained"), at, yaw, Vector3(0, 0.75, 0), Vector3(0.1, 1.5, 0.1))
	_frustum(_ym("linen", Color(0.72, 0.7, 0.66)), at + Vector3.UP * 0.5, 0.34, 0.23, 0.5, 10, b)
	_frustum(IRON, at + Vector3.UP * 0.95, 0.22, 0.3, 0.42, 10, b)
	_ellipsoid(IRON, at + Vector3.UP * 1.37, Vector3(0.31, 0.12, 0.24), 10, 5, b)
	for s: float in [-1.0, 1.0]:
		_ellipsoid(IRON, at + b * Vector3(s * 0.34, 1.36, 0), Vector3(0.15, 0.13, 0.15), 8, 5)
	_frustum(IRON, at + Vector3.UP * 1.5, 0.15, 0.17, 0.2, 10, b)
	_frustum(IRON, at + Vector3.UP * 1.7, 0.17, 0.04, 0.17, 10, b)
	_b(_ym("goods_dark"), at, yaw, Vector3(0, 1.63, 0.15), Vector3(0.24, 0.03, 0.05))
	_b(_ym("cloth_red"), at, yaw, Vector3(0, 1.12, 0.29), Vector3(0.07, 0.34, 0.02))
	_b(_ym("cloth_red"), at, yaw, Vector3(0, 1.16, 0.29), Vector3(0.28, 0.07, 0.02))
	_collision_cylinder(at, 0.34, 1.8)


# ---- The justice ground: bare, swept, and nothing near it ----

func _justice() -> void:
	var g := _h(49, 9)
	var oak := _ym("oak_stained")
	_box(PLANK, Transform3D(Basis(), Vector3(49.4, g + 0.5, 9)), Vector3(5.4, 1.0, 4.2), true)
	for k in 4:
		for s: float in [-1.0, 1.0]:
			_box(_ym("oak_weathered"), Transform3D(Basis(), Vector3(46.8 + k * 1.75, g + 0.5, 9 + s * 2.12)), Vector3(0.22, 1.1, 0.12), false)
	var a := atan2(1.0, 2.2)
	_box(PLANK, Transform3D(Basis(Vector3.RIGHT, a), Vector3(50.6, g + 0.44, 12.15)), Vector3(1.5, 0.12, 2.5), true)
	# The pillory.
	var p := Vector3(48.6, g + 1.0, 9.2)
	_box(oak, Transform3D(Basis(), p + Vector3.UP * 1.0), Vector3(0.26, 2.0, 0.26), true)
	for k in 2:
		_box(oak, Transform3D(Basis(), p + Vector3(0, 1.36 + k * 0.27, 0.0)), Vector3(1.9, 0.25, 0.14), false)
	for q: Array in [[0.0, 0.13], [-0.55, 0.07], [0.55, 0.07]]:
		_frustum(_ym("goods_dark"), p + Vector3(q[0], 1.5, -0.08), q[1], q[1], 0.16, 10, Basis(Vector3.RIGHT, PI * 0.5), true)
	_pitched(_ym("shingles", Color(0.7, 0.7, 0.7)), Rect2(47.6, 8.8, 2.0, 0.8), g + 3.0, 0.45, 0.12, 0.07, true, false)
	# The whipping post, its ring and chain.
	var w := Vector3(51.2, g + 1.0, 8.6)
	_cylinder(oak, w, 0.17, 2.2, 9, true)
	for s: float in [-0.17, 0.17]:
		_tube(IRON, w + Vector3(s, 1.9, 0.1), w + Vector3(s * 1.5, 1.2, 0.22), 0.022, 5)
	_cylinder(IRON, w + Vector3.UP * 1.86, 0.19, 0.08, 9, false)
	_put("inn/IN20", 46.0, 12.6, 0.0)
	# The iron cage on its gallows arm, empty.
	var c := Vector3(45.6, g, 7.2)
	_box(oak, Transform3D(Basis(), c + Vector3.UP * 2.6), Vector3(0.32, 5.4, 0.32), true)
	_box(oak, Transform3D(Basis(), c + Vector3(-0.7, 5.1, 0)), Vector3(2.4, 0.24, 0.24), false)
	_beam(oak, c + Vector3(0, 3.9, 0), c + Vector3(-1.1, 5.0, 0), 0.16)
	var h := c + Vector3(-1.6, 0, 0)
	_tube(IRON, h + Vector3.UP * 5.0, h + Vector3.UP * 4.45, 0.03, 5)
	for k in 10:
		var t := TAU * k / 10.0
		var d := Vector3(cos(t), 0, sin(t))
		_beam(IRON, h + d * 0.42 + Vector3.UP * 2.5, h + d * 0.42 + Vector3.UP * 4.0, 0.04)
		_beam(IRON, h + d * 0.42 + Vector3.UP * 4.0, h + Vector3.UP * 4.5, 0.04)
	for y: float in [2.5, 3.25, 4.0]:
		_cylinder(IRON, h + Vector3.UP * y, 0.45, 0.05, 12, false)


# ---- The masons at the breach: white stone, chippings, a scaffold climbing the broken wall ----

func _masons() -> void:
	_shed(_r(108, -2.8, 119, 4), 3.1, _ym("thatch", Color(0.62, 0.58, 0.5)), "n", 1)
	var lime := _ym("limestone", Color(0.86, 0.85, 0.82))
	for k in 3:   # the bankers: blocks being cut, each a step further on
		var x := 110.2 + k * 3.2
		_box(_ym("oak_weathered"), Transform3D(Basis(), _at(x, 0.8, 0.3)), Vector3(1.1, 0.7, 1.0), true)
		if k < 2:
			_box(lime, Transform3D(Basis(Vector3.UP, 0.1 * k), _at(x, 0.8, 0.98)), Vector3(0.95, 0.66, 0.7), false)
		if k == 1:
			_box(lime, Transform3D(Basis(Vector3.UP, 0.1), _at(x, 0.8, 1.45)), Vector3(0.6, 0.3, 0.5), false)
		if k == 2:   # a finished wall-cross
			_box(lime, Transform3D(Basis(Vector3.RIGHT, -0.12), _at(x, 0.8, 1.35)), Vector3(0.26, 1.4, 0.2), false)
			_box(lime, Transform3D(Basis(Vector3.RIGHT, -0.12), _at(x, 0.8, 1.6)), Vector3(0.95, 0.26, 0.2), false)
	_put("carpenter/CR02", 117.0, -1.4, 90.0); _put("carpenter/CR05", 117.0, -1.4, 90.0, 0.92, 1.0, false)
	for k in 14:
		_box(lime, Transform3D(Basis(Vector3(_rng.randf(), 1, _rng.randf()).normalized(), _rng.randf() * TAU), _at(109.0 + _rng.randf() * 9.0, 1.6 + _rng.randf() * 3.6, 0.05)), Vector3(0.22, 0.13, 0.17) * _rng.randf_range(0.6, 1.5), false)
	_lamp(113.5, -0.4, 2.7)
	# Dressed blocks in courses, with rope still on one.
	for row in 2:
		var n := 3 - row
		for l in 3 - row:
			for k in n - (l if l == 2 else 0):
				_box(lime, Transform3D(Basis(Vector3.UP, _rng.randf_range(-0.03, 0.03)), _at(118.2, 15.0 + row * 1.7, 0.35 + l * 0.7) + Vector3((k - (n - 1) * 0.5) * 1.55, 0, 0)), Vector3(1.48, 0.68, 0.95), l < 2)
	_put("castle_approach/CP16", 115.4, 17.4); _put("stable/ST23", 121.0, 17.3, 50.0)
	_stone_blocks(110.0, 20.0)
	# The scaffold against the broken wall, and its hoist.
	var g := _h(131.2, 3.6)
	var oak := _ym("oak_weathered")
	for x: float in [129.9, 132.5]:
		for z: float in [2.1, 5.1]:
			_box(oak, Transform3D(Basis(), Vector3(x, g + 4.6, z)), Vector3(0.2, 9.6, 0.2), true)
	for h: float in [2.6, 5.4, 8.2]:
		_box(PLANK, Transform3D(Basis(), Vector3(131.2, g + h, 3.6)), Vector3(2.9, 0.12, 3.3), true)
		for z: float in [2.1, 5.1]:
			_box(oak, Transform3D(Basis(), Vector3(131.2, g + h + 1.0, z)), Vector3(2.9, 0.1, 0.1), false)
			_beam(oak, Vector3(129.9, g + h - 2.4, z), Vector3(132.5, g + h - 0.1, z), 0.1)
		_box(oak, Transform3D(Basis(), Vector3(129.9, g + h + 1.0, 3.6)), Vector3(0.1, 0.1, 3.1), false)
	for s: float in [-0.24, 0.24]:
		_beam(oak, Vector3(129.2, g, 3.3 + s), Vector3(129.75, g + 3.6, 3.3 + s), 0.07)
	for k in 8:
		_box(oak, Transform3D(Basis(), Vector3(129.2, g, 3.3).lerp(Vector3(129.75, g + 3.6, 3.3), (k + 1) / 9.0)), Vector3(0.05, 0.05, 0.5), false)
	_box(oak, Transform3D(Basis(), Vector3(130.4, g + 9.4, 5.6)), Vector3(0.22, 0.22, 3.4), false)
	_tube(_ym("rope"), Vector3(130.4, g + 9.3, 6.9), Vector3(130.4, g + 2.1, 6.9), 0.035, 5)
	_box(lime, Transform3D(Basis(Vector3.UP, 0.3), Vector3(130.4, g + 1.75, 6.9)), Vector3(1.0, 0.65, 0.7), false)
	_box(lime, Transform3D(Basis(), Vector3(131.4, g + 2.95, 3.2)), Vector3(1.0, 0.6, 0.7), false)


func _stone_blocks(x: float, z: float) -> void:
	var at := _at(x, z)
	var lime := _ym("limestone", Color(0.86, 0.85, 0.82))
	for l in 2:
		for i in 2:
			for j in 2:
				_box(lime, Transform3D(Basis(Vector3.UP, 0.02 * (i - j)), at + Vector3((i - 0.5) * 1.2, 0.3 + l * 0.6, (j - 0.5) * 1.2)), Vector3(1.16, 0.58, 1.16), false)
	_box(lime, Transform3D(Basis(Vector3.UP, 0.3), at + Vector3(0.4, 1.7, 0)), Vector3(1.2, 1.0, 1.2), false)
	_box(lime, Transform3D(Basis(Vector3.UP, -0.2), at + Vector3(-0.6, 1.65, 0.4)), Vector3(1.0, 0.9, 1.0), false)
	for q: Vector2 in [Vector2(1.8, 0.6), Vector2(1.9, -0.5)]:   # column drums
		_frustum(lime, at + Vector3(q.x, 0, q.y), 0.45, 0.45, 1.1, 14)


# ==== Stage 4: the upper yard =========================================================

## A tree from the shared generated kinds ("oak", "dead", "pine"), brought to height `h`.
func _tree(x: float, z: float, h: float, kind: String, idx: int) -> void:
	var parts := GeneratedTree._variant(kind, idx % GeneratedTree.VARIANTS)
	var top := 1.0
	for m: Mesh in parts:
		if m:
			top = maxf(top, m.get_aabb().end.y)
	var at := _at(x, z, -0.05)
	for i in parts.size():
		if parts[i] == null:
			continue
		var mi := MeshInstance3D.new()
		mi.name = "YardTree"
		mi.mesh = parts[i]
		mi.transform = Transform3D(Basis(Vector3.UP, x * 1.7 + z).scaled(Vector3.ONE * h / top), at)
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if i == 0 else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.visibility_range_end = 150.0
		add_child(mi)
	_collision_cylinder(at, 0.2, 2.0)


## Garden walls round a rect: coursed stone, a dark coping, piers at the corners and gateways.
func _garden_wall(r: Rect2, gaps: Array, h: float) -> void:
	for side: String in ["n", "s", "w", "e"]:
		var horiz := side in ["n", "s"]
		var lo := r.position.x if horiz else r.position.y
		var hi := r.end.x if horiz else r.end.y
		var fixed: float = {"n": r.position.y, "s": r.end.y, "w": r.position.x, "e": r.end.x}[side]
		var cuts := [lo]
		for g: Array in gaps:
			if g[0] == side:
				cuts.append(g[1])
				cuts.append(g[2])
		cuts.append(hi)
		for k in range(0, cuts.size(), 2):
			var ln: float = cuts[k + 1] - cuts[k]
			var m: float = (cuts[k] + cuts[k + 1]) * 0.5
			var at := _at(m, fixed) if horiz else _at(fixed, m)
			_box(STONE, Transform3D(Basis(), at + Vector3.UP * (h * 0.5 - 0.2)), Vector3(ln, h + 0.4, 0.5) if horiz else Vector3(0.5, h + 0.4, ln), true)
			_box(DARK_STONE, Transform3D(Basis(), at + Vector3.UP * (h + 0.06)), Vector3(ln + 0.1, 0.14, 0.66) if horiz else Vector3(0.66, 0.14, ln + 0.1), false)
			for e: float in [cuts[k], cuts[k + 1]]:
				var p := _at(e, fixed) if horiz else _at(fixed, e)
				_box(STONE, Transform3D(Basis(), p + Vector3.UP * (h * 0.5)), Vector3(0.74, h + 0.6, 0.74), true)
				_box(DARK_STONE, Transform3D(Basis(), p + Vector3.UP * (h + 0.38)), Vector3(0.92, 0.18, 0.92), false)


# ---- The forecourt: where visitors wait. Rails, a bench, a mounting block; swept and bare ----

func _forecourt() -> void:
	for k in 3:
		_put("stable/ST12", -30.0 + k * 3.8, -12.4)
	for k in 3:
		_box(STONE, Transform3D(Basis(), _at(-19.4 + k * 0.42, -12.0, 0.15 + k * 0.22)), Vector3(0.42, 0.3 + k * 0.44, 0.9), true)
	_put("stable/ST08", -26.0, -14.6)
	for k in 3:   # stone benches against the hall
		var at := _at(-17.8 + k * 2.8, -16.9)
		_box(STONE, Transform3D(Basis(), at + Vector3.UP * 0.46), Vector3(2.0, 0.16, 0.5), true)
		for s: float in [-0.75, 0.75]:
			_box(DARK_STONE, Transform3D(Basis(), at + Vector3(s, 0.19, 0)), Vector3(0.24, 0.4, 0.4), false)
	# Messengers at the Commandery: a rail, the board of orders.
	_put("stable/ST12", 46.8, -12.4); _put("stable/ST12", 50.4, -12.4)
	_put("inn/IN20", 53.2, -12.2)


# ---- The Great Kitchen: two great chimneys, light in every window, the covered way to the hall ----

func _great_kitchen() -> void:
	var r := _r(22.5, -44.5, 31, -35)
	var g := _house(r, "w", 5.0, {"stone": true, "roof": _ym("shingles", Color(0.7, 0.7, 0.72)), "door": -0.75, "pitch": 0.5, "over": 0.5, "thick": 0.24})
	for x: float in [31.35]:   # the chimney breasts, built out of the east wall
		for z: float in [-42.0, -37.5]:
			_box(STONE, Transform3D(Basis(), Vector3(x, g + 2.2, z)), Vector3(1.1, 5.2, 2.2), true)
			_frustum(STONE, Vector3(x, g + 4.8, z), 1.15, 0.8, 1.0, 4, Basis(Vector3.UP, PI * 0.25))
			_stack(Vector3(x, g + 5.6, z), 5.4, 0.55, 1.5)
	var south := Vector3(26.75, g, -35)
	for o: float in [-2.4, 0.0, 2.4]:
		_window(south, 0.0, o, true, 2.3)
	var north := Vector3(26.75, g, -44.5)
	for o: float in [-2.2, 2.2]:
		_window(north, 180.0, o, true, 2.3)
	_fire_light(Vector3(26.75, g + 2.2, -33.4), 1.8, 8.0)
	# The louvre on the ridge that lets the smoke and steam out.
	var top := g + 5.0 + 4.25 * 1.0
	_box(_ym("oak_weathered"), Transform3D(Basis(), Vector3(26.75, top + 0.35, -39.75)), Vector3(1.3, 1.3, 2.2), false)
	for k in 4:
		for s: float in [-1.0, 1.0]:
			_box(_ym("goods_dark"), Transform3D(Basis(Vector3.BACK, s * 0.5), Vector3(26.75 + s * 0.68, top + 0.1 + k * 0.24, -39.75)), Vector3(0.05, 0.16, 2.0), false)
	_pitched(_ym("shingles", Color(0.7, 0.7, 0.72)), Rect2(25.95, -40.95, 1.6, 2.4), top + 1.0, 0.6, 0.15, 0.1, false, false)
	_shed(_r(13.7, -42, 22.3, -39), 3.0, _ym("shingles", Color(0.7, 0.7, 0.72)), "", 2)
	_lamp(18.0, -40.5, 2.6)
	# Clutter of a kitchen that never stops: fuel, tubs, jars, crates, a basket of roots.
	for k in 3:
		for l in 2:
			_put("blacksmith/BS13", 24.6 + k * 1.7, -49.9, 0.0, l * 0.86)
	_barrel_at(_at(24.2, -48.0), 0.42, 0.95); _barrel_at(_at(25.2, -47.9), 0.42, 0.95)
	_collision_box(Transform3D(Basis(), _at(24.7, -47.95, 0.45)), Vector3(1.8, 0.9, 0.8))
	_put("inn/IN13", 26.8, -48.2, 0.0, 0.0, 1.0, false)
	_put("market/MK07", 24.0, -34.0, 0.0, 0.0, 1.0, false); _put("market/MK08", 29.6, -34.0)
	_put("market/MK13", 28.2, -45.8, 0.0)
	_firewood_cover(26.0, -84.0)


## Split logs in the shape of the crate stack that stood by the postern lane.
func _firewood_cover(x: float, z: float) -> void:
	for l in 2:
		for j in 4:
			_put("blacksmith/BS13", x, z - 0.93 + j * 0.62, 0.0, l * 0.6, 0.72, false)
			_put("blacksmith/BS13", x + 0.62, z - 0.93 + j * 0.62, 0.0, l * 0.6, 0.72, false)
			_put("blacksmith/BS13", x - 0.62, z - 0.93 + j * 0.62, 0.0, l * 0.6, 0.72, false)
	_box(_ym("oak_weathered"), Transform3D(Basis(), _at(x, z, 0.6)), Vector3(2.3, 1.16, 2.3), false)
	_box(_ym("goods_trodden"), Transform3D(Basis(Vector3.UP, 0.3), _at(x + 0.4, z, 1.7)), Vector3(1.16, 0.98, 1.16), false)
	_box(_ym("goods_trodden"), Transform3D(Basis(Vector3.UP, -0.2), _at(x - 0.6, z + 0.4, 1.65)), Vector3(0.98, 0.88, 0.98), false)
	for q: Vector2 in [Vector2(1.8, 0.6), Vector2(1.9, -0.5)]:
		_frustum(_ym("oak_weathered"), _at(x + q.x, z + q.y), 0.45, 0.43, 1.1, 10, Basis(), true)


# ---- The wash yard: white sheets in the wet, the wash-house steaming ----

func _wash_yard() -> void:
	_well(50.0, -67.2)
	_put("stable/ST08", 47.4, -66.6, 90.0)
	var g := _house(_r(50, -84, 60, -76), "w", 3.2, {"win": [-2.4, 2.4], "chim": [0.7]})
	_fire_light(Vector3(48.6, g + 2.0, -80.0), 1.2, 7.0)
	for z: float in [-78.2, -82.4]:
		_frustum(_ym("oak_stained"), _at(48.6, z), 0.62, 0.72, 0.7, 12)
		_cylinder(IRON, _at(48.6, z, 0.4), 0.7, 0.06, 12, false)
		_cylinder(_ym("linen", Color(0.6, 0.62, 0.62)), _at(48.6, z, 0.62), 0.62, 0.04, 12, false)
		_collision_cylinder(_at(48.6, z), 0.7, 0.7)
	_put("cottages/CO10", 48.4, -84.6, 20.0, 0.0, 1.0, false)
	# Two long lines of sheets; you must walk round them.
	var sheet := _ym("linen", Color(0.72, 0.72, 0.7))
	for row in 2:
		var z := -87.3 - row * 2.0
		for k in 4:
			_box(_ym("oak_weathered"), Transform3D(Basis(), _at(47.6 + k * 4.0, z, 1.15)), Vector3(0.12, 2.5, 0.12), true)
		_tube(_ym("rope"), _at(47.6, z, 2.25), _at(59.6, z, 2.25), 0.015, 4)
		for k in 5:
			if (k + row) % 4 == 3:
				continue
			var x := 49.0 + k * 2.35
			var w := 1.9 if k % 2 else 1.6
			for s in 4:   # hanging in soft folds
				_box(sheet, Transform3D(Basis(Vector3.UP, 0.22 * (1.0 if s % 2 else -1.0)), _at(x + (s - 1.5) * w * 0.25, z, 1.45 + 0.03 * s)), Vector3(w * 0.27, 1.6, 0.025), false)
	# The hen yard and its coop.
	_pen(_r(55, -72.5, 65, -64), [["w", -70.0, -66.5]], 0.95)
	_put("cottages/CO13", 61.6, -69.4, 180.0)
	_put("stable/ST07", 58.2, -65.2); _put("stable/ST05", 63.0, -66.4, 0.0, 0.0, 0.7, false)


# ---- The gardens: rows of roots, the walled orchard, the fishpond, the dovecote ----

func _gardens() -> void:
	_pen(_r(67, -77, 83, -66), [["s", 73.5, 77.0], ["w", -73.0, -70.0]])
	var plants := ["goods_leek", "goods_cabbage", "goods_herb_green", "goods_turnip", "goods_bean"]
	for k in 5:
		_plant_row(68.2, 73.4, -75.8 + k * 2.1, plants[k], 0.27, 0.6)
		_plant_row(77.0, 82.0, -75.8 + k * 2.1, plants[(k + 3) % 5], 0.27, 0.6)
	_put("stable/ST23", 75.2, -70.4, 80.0); _put("cottages/CO15", 82.4, -67.0, 90.0, 0.0, 1.0, false)
	# The orchard: old bent trees inside a wall, windfalls rotting in the grass, a ladder left up.
	_garden_wall(_r(65, -99, 91, -81), [["s", 74.0, 79.0]], 1.5)
	for i in 5:
		for j in 3:
			var x := 68.4 + i * 4.9 + _rng.randf_range(-0.5, 0.5)
			var z := -96.2 + j * 5.6 + _rng.randf_range(-0.4, 0.4)
			_tree(x, z, _rng.randf_range(3.6, 4.7), "dead" if (i * 3 + j) % 5 == 0 else "oak", i * 3 + j)
			for k in 5:
				var a := _rng.randf() * TAU
				var q := _rng.randf_range(0.5, 1.8)
				_small = true
				_ellipsoid(_ym("goods_apple" if k % 2 else "goods_rusted", Color(0.55, 0.5, 0.45)), _at(x + cos(a) * q, z + sin(a) * q, 0.05), Vector3.ONE * 0.065, 6, 4)
				_small = false
	var lx := 73.3
	for s: float in [-0.24, 0.24]:
		_beam(_ym("oak_weathered"), _at(lx + 1.3, -90.6 + s, 0.0), _at(lx + 0.2, -90.6 + s, 2.9), 0.06)
	for k in 7:
		_box(_ym("oak_weathered"), Transform3D(Basis(), _at(lx + 1.3, -90.6).lerp(_at(lx + 0.2, -90.6, 2.9), (k + 1) / 8.0)), Vector3(0.05, 0.05, 0.48), false)
	_put("market/MK07", 75.6, -88.0, 0.0, 0.0, 1.0, false); _put("stable/ST23", 78.8, -83.4, 40.0)
	# The fishpond: a stone kerb, black water, a landing board and nets.
	var g := _h(90.7, -72)
	for r: Rect2 in [Rect2(86.5, -77, 8.5, 0.7), Rect2(86.5, -67.7, 8.5, 0.7), Rect2(86.5, -77, 0.7, 10), Rect2(94.3, -77, 0.7, 10)]:
		_box(STONE, Transform3D(Basis(), Vector3(r.get_center().x, g + 0.3, r.get_center().y)), Vector3(r.size.x, 1.0, r.size.y), true)
		_box(DARK_STONE, Transform3D(Basis(), Vector3(r.get_center().x, g + 0.84, r.get_center().y)), Vector3(r.size.x + 0.12, 0.12, r.size.y + 0.12), false)
	_box(_water(), Transform3D(Basis(), Vector3(90.75, g + 0.55, -72)), Vector3(7.2, 0.06, 8.8), true)
	_box(_ym("oak_weathered"), Transform3D(Basis(), Vector3(87.6, g + 0.94, -70.4)), Vector3(2.6, 0.1, 1.1), true)
	for k in 7:   # reeds in the corner
		_beam(_ym("goods_leek", Color(0.4, 0.42, 0.32)), Vector3(93.2 + _rng.randf(), g + 0.5, -76.0 + _rng.randf()), Vector3(93.2 + _rng.randf(), g + 1.6 + _rng.randf() * 0.5, -76.0 + _rng.randf()), 0.04)
	# The dovecote: a round tower with rows of dark holes and a lantern on its cap.
	g = _h(50.5, -95)
	var c := Vector3(50.5, g, -95)
	_frustum(STONE, c - Vector3.UP * 0.3, 2.75, 2.5, 5.9, 18)
	_collision_cylinder(c - Vector3.UP * 0.3, 2.65, 5.9)
	_frustum(DARK_STONE, c + Vector3.UP * 3.3, 2.75, 2.75, 0.18, 18, Basis(), true)
	for row in 2:
		for k in 14:
			var a := TAU * (k + row * 0.5) / 14.0
			_box(_ym("goods_dark"), Transform3D(Basis(Vector3.UP, -a), c + Vector3(cos(a) * 2.52, 4.0 + row * 0.75, sin(a) * 2.52)), Vector3(0.22, 0.3, 0.26), false)
			_box(DARK_STONE, Transform3D(Basis(Vector3.UP, -a), c + Vector3(cos(a) * 2.6, 3.82 + row * 0.75, sin(a) * 2.6)), Vector3(0.36, 0.07, 0.4), false)
	_frustum(_ym("shingles", Color(0.7, 0.7, 0.72)), c + Vector3.UP * 5.5, 3.1, 0.62, 2.6, 18)
	_cylinder(_ym("oak_weathered"), c + Vector3.UP * 8.0, 0.6, 0.75, 8, false)
	_frustum(_ym("shingles", Color(0.7, 0.7, 0.72)), c + Vector3.UP * 8.75, 0.85, 0.05, 0.8, 8)
	_put3("cottages/CO03", Transform3D(Basis(), c + Vector3(0, 0, 2.5)))


func _water() -> StandardMaterial3D:
	if not _ymats.has("water"):
		var m := StandardMaterial3D.new()
		m.resource_name = "yard_water"
		m.albedo_color = Color(0.035, 0.05, 0.045)
		m.roughness = 0.12
		m.metallic_specular = 0.6
		_ymats["water"] = m
	return _ymats["water"]


# ---- The noble side: a walled garden for one family, and the wood store over the hidden stair ----

func _noble_side() -> void:
	_garden_wall(_r(74, -48, 92, -30), [["w", -41.5, -36.5]], 1.7)
	var hedge := _ym("goods_herb_green", Color(0.26, 0.28, 0.2))
	for sx: float in [-1.0, 1.0]:   # four clipped beds round a dry basin
		for sz: float in [-1.0, 1.0]:
			var c := Vector2(83 + sx * 4.1, -39 + sz * 4.1)
			for q: Array in [[0.0, -1.9, 4.2, 0.5], [0.0, 1.9, 4.2, 0.5], [-1.9, 0.0, 0.5, 4.2], [1.9, 0.0, 0.5, 4.2]]:
				_box(hedge, Transform3D(Basis(), _at(c.x + q[0], c.y + q[1], 0.32)), Vector3(q[2], 0.75, q[3]), true)
			for k in 7:
				var s := _rng.randf_range(0.16, 0.26)
				_ellipsoid(_ym("goods_herb_purple", Color(0.5, 0.45, 0.45)), _at(c.x + _rng.randf_range(-1.2, 1.2), c.y + _rng.randf_range(-1.2, 1.2), 0.2), Vector3(s, s * 1.6, s), 6, 4)
	var g := _h(83, -39)
	for k in 10:
		var a := TAU * k / 10.0
		_box(STONE, Transform3D(Basis(Vector3.UP, -a), Vector3(83 + cos(a) * 1.05, g + 0.25, -39 + sin(a) * 1.05)), Vector3(0.3, 0.6, 0.72), false)
	_collision_cylinder(Vector3(83, g, -39), 1.2, 0.55)
	_cylinder(_ym("goods_mud"), Vector3(83, g, -39), 0.95, 0.2, 10, false)
	_cylinder(STONE, Vector3(83, g, -39), 0.22, 1.5, 8, false)
	_frustum(DARK_STONE, Vector3(83, g + 1.5, -39), 0.3, 0.62, 0.25, 10, Basis(), true)
	for z: float in [-46.9, -31.1]:
		_box(STONE, Transform3D(Basis(), _at(83, z, 0.46)), Vector3(2.4, 0.16, 0.55), true)
		for s: float in [-0.9, 0.9]:
			_box(DARK_STONE, Transform3D(Basis(), _at(83 + s, z, 0.19)), Vector3(0.26, 0.4, 0.44), false)
	for q: Vector2 in [Vector2(76, -46), Vector2(90, -46), Vector2(76, -32), Vector2(90, -32)]:
		_tree(q.x, q.y, 4.4, "pine", int(q.x))
	_wood_store()
	# Stores under canvas for the engines on the wall.
	for x: float in [76.0, 85.0]:
		var at := _at(x, -19)
		_box(_ym("oak_weathered"), Transform3D(Basis(), at + Vector3.UP * 0.12), Vector3(5.8, 0.26, 5.6), false)
		_box(CANVAS, Transform3D(Basis(), at + Vector3.UP * 0.95), Vector3(5.2, 1.6, 5.0), true)
		_pitched(CANVAS, Rect2(x - 2.6, -21.5, 5.2, 5.0), at.y + 1.72, 0.75, 0.12, 0.06, true)
		for k in 3:
			for s: float in [-1.0, 1.0]:
				_tube(_ym("rope"), at + Vector3((k - 1) * 1.9, 0.25, s * 2.6), at + Vector3((k - 1) * 1.9, 2.5, 0.0), 0.025, 4)
	_bolts(80.5, -16.8, 90.0); _shot(80.5, -21.4, 3)


## The wood store built over the open top of the hidden stair (HiddenPassage, x 63.5..66.1, open to the sky from z -30.6 to
## -24.2). Four walls and a roof with nothing inside, so the stair, its headroom and both secret doors are untouched.
func _wood_store() -> void:
	var r := _r(62.0, -29.6, 67.6, -22.8)
	var g := _h(68.4, -26)
	var board := _ym("oak_weathered", Color(0.8, 0.78, 0.75))
	var h := 4.0
	var c := r.get_center()
	for s: float in [-1.0, 1.0]:
		_box(board, Transform3D(Basis(), Vector3(c.x + s * 2.7, g + h * 0.5 - 0.1, c.y)), Vector3(0.16, h + 0.2, 6.8), true)
		_tri(_st(board, _at(c.x, c.y)), Vector3(r.position.x, g + h, c.y + s * 3.4), Vector3(r.end.x, g + h, c.y + s * 3.4), Vector3(c.x, g + h + 1.9, c.y + s * 3.4))
		_tri(_st(board, _at(c.x, c.y)), Vector3(r.end.x, g + h, c.y + s * 3.4), Vector3(r.position.x, g + h, c.y + s * 3.4), Vector3(c.x, g + h + 1.9, c.y + s * 3.4))
		for z: float in [-29.4, -26.2, -23.0]:
			_box(_ym("oak_stained"), Transform3D(Basis(), Vector3(c.x + s * 2.76, g + h * 0.5, z)), Vector3(0.24, h, 0.24), false)
	_box(board, Transform3D(Basis(), Vector3(c.x, g + h * 0.5 - 0.1, r.end.y - 0.1)), Vector3(5.5, h + 0.2, 0.16), true)
	_pitched(_ym("shingles", Color(0.68, 0.68, 0.68)), r, g + h, 1.9, 0.35, 0.18, false)
	# A barred door that is only for show, and cordwood stacked against the outside.
	_put3("cottages/CO03", Transform3D(Basis(), Vector3(c.x, g, r.end.y + 0.06)))
	_b(_ym("oak_stained"), Vector3(c.x, g, r.end.y + 0.2), 0.0, Vector3(0, 1.1, 0.05), Vector3(1.6, 0.16, 0.1))
	for k in 3:
		for l in 3:
			_put("blacksmith/BS13", 68.15, -28.3 + k * 1.7, 90.0, l * 0.86)


# ---- The chapel close and the infirmary: herbs, a cross, mats airing. Quiet; people whisper here ----

func _chapel_close() -> void:
	for k in 5:
		var z := -55.9 + k * 2.6
		_box(DARK_STONE, Transform3D(Basis(), _at(-47.9, z, 0.05)), Vector3(4.6, 0.36, 1.5), false)
		_box(_ym("goods_mud"), Transform3D(Basis(), _at(-47.9, z, 0.1)), Vector3(4.2, 0.34, 1.14), false)
		for row in 2:
			for i in 9:
				var s := _rng.randf_range(0.17, 0.27)
				_ellipsoid(_ym(["goods_herb_green", "goods_herb_purple", "goods_herb_dry"][k % 3], Color(0.6, 0.6, 0.5)), _at(-49.7 + i * 0.46, z - 0.28 + row * 0.56, 0.24 + s * 0.6), Vector3(s, s * 1.3, s), 7, 5)
	var at := _at(-34.0, -40.0)   # the standing cross
	for k in 3:
		_box(STONE, Transform3D(Basis(), at + Vector3.UP * (0.12 + k * 0.3)), Vector3(2.6 - k * 0.7, 0.3, 2.6 - k * 0.7), true)
	_box(STONE, Transform3D(Basis(), at + Vector3.UP * 2.7), Vector3(0.36, 3.7, 0.32), true)
	_box(STONE, Transform3D(Basis(), at + Vector3.UP * 3.75), Vector3(1.5, 0.34, 0.3), false)
	for k in 12:   # its ring
		var a := TAU * k / 12.0
		_box(DARK_STONE, Transform3D(Basis(Vector3.BACK, a), at + Vector3(cos(a) * 0.55, 3.75 + sin(a) * 0.55, 0)), Vector3(0.13, 0.32, 0.2), false)
	for k in 6:   # candle ends on the step
		_cylinder(_ym("linen"), at + Vector3(-0.8 + k * 0.3, 0.42, 1.05 - 0.06 * (k % 2)), 0.04, 0.1 + 0.05 * (k % 3), 6, false)
	_box(_glow_mat(Color(1.0, 0.6, 0.25), 2.4), Transform3D(Basis(), at + Vector3(-0.2, 0.62, 0.99)), Vector3(0.025, 0.07, 0.025), false)
	_fire_light(at + Vector3(-0.2, 0.9, 1.3), 0.7, 3.5)


func _infirmary() -> void:
	var g := _house(_r(-92, -74, -79, -65), "e", 3.9, {"stone": true, "roof": _ym("shingles", Color(0.7, 0.7, 0.72)), "chim": [0.25], "win": [-2.6, 2.6], "pitch": 0.42})
	_fire_light(Vector3(-77.4, g + 2.2, -69.5), 1.2, 7.0)
	_box(_ym("linen", Color(0.75, 0.73, 0.7)), Transform3D(Basis(), Vector3(-78.86, g + 3.05, -69.5)), Vector3(0.05, 0.9, 0.9), false)   # its sign: a red cross on linen
	_box(_ym("cloth_red"), Transform3D(Basis(), Vector3(-78.82, g + 3.05, -69.5)), Vector3(0.05, 0.7, 0.18), false)
	_box(_ym("cloth_red"), Transform3D(Basis(), Vector3(-78.82, g + 3.05, -69.5)), Vector3(0.05, 0.18, 0.7), false)
	_put("inn/IN16", -77.5, -66.2, 90.0); _put("inn/IN16", -77.5, -73.0, 90.0)
	_put("cottages/CO10", -76.4, -67.6, 0.0, 0.0, 1.0, false); _put("inn/IN13", -77.9, -71.0, 0.0, 0.0, 1.0, false)
	_put("cottages/CO09", -84.0, -62.2)
	_well(-72.0, -70.0)
	# The stores by its door (the shape of the crate stack that stood here): chests, blankets, jars.
	var at := _at(-80.0, -60.0)
	for s: float in [-0.6, 0.6]:
		_box(_ym("oak_stained"), Transform3D(Basis(), at + Vector3(s, 0.59, 0)), Vector3(1.16, 1.18, 2.36), false)
		for z: float in [-0.7, 0.7]:
			_box(IRON, Transform3D(Basis(), at + Vector3(s, 0.59, z)), Vector3(1.2, 1.2, 0.1), false)
	for l in 5:
		_box(_ym(["linen", "cloth_burlap", "linen_stripes"][l % 3], Color(0.75, 0.73, 0.7)), Transform3D(Basis(Vector3.UP, 0.3 + 0.05 * l), at + Vector3(0.4, 1.3 + l * 0.2, 0)), Vector3(1.18, 0.19, 1.14), false)
	_box(_ym("oak_weathered"), Transform3D(Basis(Vector3.UP, -0.2), at + Vector3(-0.6, 1.62, 0.4)), Vector3(0.98, 0.88, 0.98), false)
	for q: Vector2 in [Vector2(1.8, 0.6), Vector2(1.9, -0.5)]:
		_frustum(_ym("clay", Color(0.6, 0.52, 0.46)), at + Vector3(q.x, 0, q.y), 0.32, 0.45, 0.65, 10)
		_frustum(_ym("clay", Color(0.6, 0.52, 0.46)), at + Vector3(q.x, 0.65, q.y), 0.45, 0.24, 0.45, 10, Basis(), true)
	# The latrine and the refuse chute, tucked against the west wall.
	g = _house(_r(-99, -72, -95.6, -63), "e", 2.8, {"door": NAN, "roof": _ym("shingles", Color(0.66, 0.66, 0.66)), "pitch": 0.36, "over": 0.3, "thick": 0.16})
	for k in 3:
		_box(_ym("oak_weathered"), Transform3D(Basis(), Vector3(-95.52, g + 1.0, -70.4 + k * 2.9)), Vector3(0.08, 1.95, 0.9), false)
	var c := _at(-97.9, -88.8)
	for s: float in [-1.0, 1.0]:
		_box(STONE, Transform3D(Basis(), c + Vector3(0, 0.7, s * 1.35)), Vector3(2.1, 1.7, 0.45), true)
	_box(STONE, Transform3D(Basis(), c + Vector3(-0.8, 0.7, 0)), Vector3(0.5, 1.7, 2.4), true)
	_box(_ym("goods_dark"), Transform3D(Basis(Vector3.BACK, 0.35), c + Vector3(0.0, 0.42, 0)), Vector3(1.7, 0.1, 2.3), true)
	for k in 9:
		_box(_ym(["goods_rusted", "goods_bread", "goods_mud"][k % 3], Color(0.45, 0.42, 0.38)), Transform3D(Basis(Vector3.UP, k * 0.8), c + Vector3(0.7 + _rng.randf() * 0.9, 0.12, _rng.randf_range(-1.0, 1.0))), Vector3(0.25, 0.15, 0.2), false)
	_put("props/DT02", -96.2, -86.6, 30.0, 0.0, 1.0, false)


# ---- The graveyard: leaning stones in long grass under two black trees ----

func _graveyard() -> void:
	var n := 0
	for z: float in [-43.4, -36.0, -28.8, -21.6]:
		for x: float in [-82.8, -79.2]:
			n += 1
			var lean := Basis(Vector3(_rng.randf() - 0.5, 0, _rng.randf() - 0.5).normalized(), _rng.randf_range(0.04, 0.16)) * Basis(Vector3.UP, _rng.randf_range(-0.15, 0.15))
			var at := _at(x, z)
			if n % 3 == 0:   # wooden crosses for the poor
				_box(_ym("oak_weathered"), Transform3D(lean, at + Vector3.UP * 0.5), Vector3(0.12, 1.2, 0.08), true)
				_box(_ym("oak_weathered"), Transform3D(lean, at + Vector3.UP * 0.8), Vector3(0.62, 0.12, 0.08), false)
			else:
				_box(STONE, Transform3D(lean, at + Vector3.UP * 0.42), Vector3(0.74, 1.05, 0.18), true)
				_frustum(STONE, at + lean * Vector3(0, 0.94, -0.09), 0.37, 0.37, 0.18, 12, lean * Basis(Vector3.RIGHT, PI * 0.5), true)
			_ellipsoid(_ym("goods_mud", Color(0.7, 0.68, 0.6)), _at(x, z + 1.25), Vector3(0.48, 0.2, 1.0), 9, 5)
	# One freshly dug, the spade still in the heap.
	_box(_ym("goods_dark"), Transform3D(Basis(), _at(-85.6, -43.0, 0.02)), Vector3(0.95, 0.06, 2.1), false)
	_heap(-87.2, -43.0, 0.9, 0.55, "goods_mud", Color(0.7, 0.66, 0.6))
	_beam(_ym("oak_weathered"), _at(-87.0, -42.7, 0.3), _at(-86.7, -42.4, 1.55), 0.05)
	_box(_ym("oak_weathered"), Transform3D(Basis(), _at(-86.7, -42.4, 1.55)), Vector3(0.3, 0.05, 0.05), false)
	_tree(-93.0, -18.6, 6.4, "dead", 1)
	_tree(-77.4, -44.4, 6.8, "dead", 3)
	_tree(-93.4, -44.6, 7.0, "pine", 2)


# ---- The guards' yard behind the Archive: a ring to fight in, and the winter's wood ----

func _guards_yard() -> void:
	var at := _at(-80, -92)
	var oak := _ym("oak_weathered")
	var last := Vector3.ZERO
	for k in 21:
		var a := TAU * k / 20.0 + 0.16
		var p := Vector3(-80 + cos(a) * 5.4, _h(-80 + cos(a) * 5.4, -92 + sin(a) * 4.4), -92 + sin(a) * 4.4)
		if k < 20:
			_box(oak, Transform3D(Basis(Vector3.UP, -a), p + Vector3.UP * 0.55), Vector3(0.16, 1.3, 0.16), true)
		if k > 0 and not k in [1, 10, 11]:   # ways in east and west
			for y: float in [0.5, 1.0]:
				_beam(oak, last + Vector3.UP * y, p + Vector3.UP * y, 0.09)
			_collision_box(Transform3D(Basis(Vector3.UP, -atan2(p.z - last.z, p.x - last.x)), (p + last) * 0.5 + Vector3.UP * 0.55), Vector3(p.distance_to(last), 1.1, 0.12))
		last = p
	_cylinder(_ym("goods_trodden"), at - Vector3.UP * 0.04, 0.6, 0.06, 12, false)
	_put("castle_approach/CP11", -74.0, -86.4, 30.0)
	_put("castle_approach/CP10", -87.0, -86.8, 0.0); _put("props/DT19", -85.0, -86.2, 0.0, 0.0, 1.0, false)
	# Cordwood for the winter: three long ricks under board lids.
	for row in 3:
		var z := -95.2 + row * 2.4
		for k in 8:
			for l in 2:
				_put("blacksmith/BS13", -41.6 + k * 2.0, z, 0.0, l * 0.86, 1.18 if l == 0 else 1.15)
		var g := _h(-34.6, z)
		_box(oak, Transform3D(Basis(Vector3.RIGHT, 0.1), Vector3(-34.6, g + 2.02, z)), Vector3(16.4, 0.09, 1.3), false)
