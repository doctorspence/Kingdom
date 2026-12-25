extends YardKit
## What fills Highcrown's yards, area by area (docs/highcrown/yards/YARDS_PLAN.md: positions, and the table of each
## area's one job, signature and feel). Zone metres, x east, z south. Rects are [x0, z0, x1, z1] as in the plan.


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


# ---- Drill Court: make soldiers. Ranks of hacked posts, the tilt target, racks; open pale sand ----

func _drill_court() -> void:
	for k in 5:
		_pell(-18.2 + k * 2.1, 10.4, k)
	for k in 4:
		_straw_man(10.5 + k * 2.3, 9.4, k * 14.0 - 20.0)
	_quintain(-39.0, 18.0)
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
	_frustum(_ym("rubble", Color(0.85, 0.82, 0.76)), at + b * Vector3(0, 0.86, -0.08), 0.46, 0.46, 0.16, 16, b * Basis(Vector3.RIGHT, PI * 0.5), true)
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
