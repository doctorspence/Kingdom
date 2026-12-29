extends RefCounted
## The Sallow Mire's land, zone 3 (CASTLE_SWAMP_PLAN.md). Meters, zone-local, x = east,
## z = south. A drowned basin under Highcrown's north wall: black pools between hummocks,
## dead and dying trees, an old raised causeway, the slow river Sallow, a drowned hamlet,
## a witch's hut, peat cuttings and a sunken chapel. You come down the castle's back slope
## from the south edge. Standing water is a sheet at WATER (built by the scene), so any
## ground below it is a pool (kept shallow enough to wade).
##
## Also holds every position the scene builder (tools/make_zone_scenes.gd) uses.

const WATER := 1.6
## Where you arrive from the castle: the south edge, at the end of the back slope.
const ARRIVE_Z := 124.0

## The way up to Blackthorn Vale's gate: it climbs from the swamp to the gate's own height, EAST_TOP.
const EAST_TRACK: PackedVector2Array = [Vector2(112, 14), Vector2(116, -2), Vector2(118, -18), Vector2(120, -32), Vector2(125, -39.5),
	Vector2(132, -41), Vector2(152, -41), Vector2(176, -41), Vector2(199, -41)]
const EAST_TOP := 9.0

var holes := [{"x0":45.0,"x1":51.0,"z0":68.0,"z1":84.0}]
var noise: FastNoiseLite

## The causeway and the side paths (raised a little above the pools).
static var ROADS := [
	{  # The Old Causeway: from the stair foot north through the mire to the sunken chapel.
		"points": PackedVector2Array([Vector2(-2, 199), Vector2(-2, 176), Vector2(-2, 144), Vector2(0, 122), Vector2(3, 104), Vector2(-8, 90), Vector2(-36, 56),
			Vector2(-58, 22), Vector2(-52, -22), Vector2(-34, -70), Vector2(-24, -100)]),
		"width": 4.0, "shoulder": 2.5, "ditch": 0.0, "smooth": 5,
	},
	{  # The cutters' track: east to the peat cuttings and on to the witch's hut.
		"points": PackedVector2Array([Vector2(-6, 92), Vector2(34, 84), Vector2(78, 80), Vector2(104, 60), Vector2(112, 14),
			Vector2(104, -30)]),
		"width": 3.2, "shoulder": 2.0, "ditch": 0.0, "smooth": 5,
	},
	{  # The east track: off the cutters' track and up the bank to Blackthorn Vale's gatehouse
		# (zone 4 joins the Mire at x 132; its road comes out at z -41).
		"points": EAST_TRACK,
		"width": 3.2, "shoulder": 2.0, "ditch": 0.0, "smooth": 5,
	},
	{  # To the drowned hamlet.
		"points": PackedVector2Array([Vector2(-40, 52), Vector2(-74, 56), Vector2(-100, 60)]),
		"width": 3.2, "shoulder": 2.0, "ditch": 0.0, "smooth": 5,
	},
]

static var TRACKS := [
	{"points": PackedVector2Array([Vector2(-52, -22), Vector2(-10, -40), Vector2(30, -50), Vector2(70, -40), Vector2(104, -30)])},
	{"points": PackedVector2Array([Vector2(-100, 60), Vector2(-120, 20), Vector2(-130, -30), Vector2(-100, -80), Vector2(-34, -100)])},
]

## Level spots: (x, z, radius, blend).
static var FLATS := PackedVector4Array([
	Vector4(0, 124, 8, 4),        # the arrival, where the castle's back slope ends
	Vector4(-100, 60, 16, 5),     # the drowned hamlet's green
	Vector4(104, -40, 9, 4),      # the witch's hut
	Vector4(-24, -112, 14, 5),    # the sunken chapel
	Vector4(96, 96, 16, 4),       # the peat cuttings
])

static var CLEARINGS := PackedVector3Array([
	Vector3(0, 124, 8), Vector3(-100, 60, 14), Vector3(104, -40, 8), Vector3(-24, -112, 12), Vector3(96, 96, 14),
])

static var KEEP_CLEAR := PackedVector3Array([
	Vector3(0, 124, 10), Vector3(-100, 60, 16), Vector3(104, -40, 10), Vector3(-24, -112, 18), Vector3(96, 96, 16),
	Vector3(8, 96, 4),
	Vector3(118.4, 3.4, 3), Vector3(118, -18, 5), Vector3(120, -30, 6), Vector3(130, -41, 9),  # the lanterns and stones on the way to Blackthorn Vale
	# The Postern Stair's ramp, kept clear of trees all the way up.
	Vector3(0, 122, 6), Vector3(0, 140, 6), Vector3(0, 158, 6), Vector3(0, 176, 6), Vector3(0, 194, 6), Vector3(-80, 44, 4), Vector3(-6, -94, 4), Vector3(90, -20, 4),
])

## The drowned hamlet's houses, sunk into the mire: [scene key, x, z, yaw, sink].
static var HOUSES := [
	["burned", -88.0, 72.0, 160.0, 0.6], ["burned", -114.0, 74.0, 200.0, 0.8], ["cottage", -120.0, 50.0, 90.0, 0.7],
	["burned", -96.0, 40.0, 20.0, 0.9], ["burned", -76.0, 34.0, -20.0, 0.5], ["cottage", 104.0, -46.0, 180.0, 0.2],
	["burned", 84.0, 104.0, 90.0, 0.4],
]

## Big pieces: [scene, x, z, yaw, sink]. The ruined chapel and an old barrow, from the Tithelands' set.
static var PIECES := [
	["res://levels/tithelands/props/chapel.tscn", -24.0, -116.0, 10.0, 0.9],
	["res://levels/tithelands/props/barrow.tscn", 60.0, -130.0, 40.0, 0.3],
]

## The slow river across the middle (west to east).
var river := {
	"points": PackedVector2Array([Vector2(-210, -40), Vector2(-150, -52), Vector2(-90, -44), Vector2(-30, -58),
		Vector2(30, -64), Vector2(84, -62), Vector2(132, -90), Vector2(210, -91)]),  # into the Vale's stream
	"half_widths": PackedFloat32Array([5.0, 6.0, 6.5, 6.0, 7.0, 6.0, 6.0, 5.0]),
	"depths": PackedFloat32Array([0.9, 0.9, 1.0, 1.0, 1.1, 1.0, 1.0, 0.9]),
	"levels": PackedFloat32Array([1.62, 1.61, 1.6, 1.6, 1.59, 1.58, 1.57, 1.56]),
	"banks": PackedFloat32Array([4.0, 4.0, 4.0, 4.0, 4.0, 4.0, 4.0, 4.0]),
}

var roads: Array = ROADS
var tracks: Array = TRACKS
var cuts: Array = []
var fields: Array = []
var walls: Array = []
var flats: PackedVector4Array = FLATS
var clearings: PackedVector3Array = CLEARINGS
var keep_clear := PackedVector3Array()
## Overlooks (TERRAIN_IMPROVEMENT_PLAN.md P1, game/world/overlook_views.gd): [x, z, yaw, half angle, length, eye].
var view_wedges := [
	[0.0, 137.0, 0.0, 30.0, 90.0, 1.8],  # the head of the Postern Stair: down over the Mire
]
var _road_cells := {}


func setup(n: FastNoiseLite) -> void:
	noise = n


func _road_dist(x: float, z: float) -> float:
	var cx := floori(x / 16.0)
	var cz := floori(z / 16.0)
	var best := 99.0
	for dx in range(-1, 2):
		for dz in range(-1, 2):
			var pts: PackedVector2Array = _road_cells.get(Vector2i(cx + dx, cz + dz), PackedVector2Array())
			for p in pts:
				best = minf(best, Vector2(x, z).distance_to(p))
	return best


func natural(x: float, z: float) -> float:
	# Hummocks and hollows round the water line: about a third of the ground is pool.
	var n1 := noise.get_noise_2d(x * 2.2, z * 2.2)
	var n2 := noise.get_noise_2d(x * 6.0 + 300.0, z * 6.0)
	var h := WATER + 0.25 + n1 * 1.7 + n2 * 0.45
	# Pools never deeper than about 0.8 m (you can always wade).
	h = maxf(h, WATER - 0.8 + 0.2 * n2)
	# The causeway and paths stand clear of the water.
	var rd := _road_dist(x, z)
	h = lerpf(maxf(h, WATER + 0.55), h, smoothstep(2.5, 7.0, rd))
	# The basin's rim: wooded banks on the west, east and north sides.
	var rim := maxf(maxf(absf(x) - 170.0, -z - 170.0), 0.0)
	h += 10.0 * smoothstep(0.0, 26.0, rim) + noise.get_noise_2d(x * 0.8, z * 0.8) * 4.0 * smoothstep(0.0, 20.0, rim)
	# The east track climbs a bank of its own to the valley's gate.
	if x > 100.0 and z > -56.0 and z < 26.0:
		var climb := _east_climb(Vector2(x, z))
		h = lerpf(lerpf(WATER + 0.6, EAST_TOP, smoothstep(0.1, 0.95, climb.x)), h, smoothstep(3.0, 11.0, climb.y))
	h = lerpf(2.67,h,smoothstep(4.0,9.0,Vector2(x,z).distance_to(Vector2(48,84))))
	# The south edge is open: the causeway starts right behind the castle's back wall and the
	# edge's ground is blended to it (Highcrown's NORTH_EDGE_Y), so the mire starts at once.
	return h


## How far up the east track a point lies (0 at the cutters' track, 1 at the border and beyond), and how far off it.
func _east_climb(p: Vector2) -> Vector2:
	var whole := 0.0
	for i in 5:
		whole += EAST_TRACK[i].distance_to(EAST_TRACK[i + 1])
	var best := Vector2(1.0, INF)
	var gone := 0.0
	for i in 6:
		var q := Geometry2D.get_closest_point_to_segment(p, EAST_TRACK[i], EAST_TRACK[i + 1])
		if q.distance_to(p) < best.y:
			best = Vector2(minf((gone + EAST_TRACK[i].distance_to(q)) / whole, 1.0), q.distance_to(p))
		gone += EAST_TRACK[i].distance_to(EAST_TRACK[i + 1])
	return best


## Trees almost everywhere: a drowned forest, thinner on the open water.
func forest(x: float, z: float) -> float:
	var wet := noise.get_noise_2d(x * 2.2, z * 2.2)
	return clampf(0.45 + 0.35 * wet, 0.15, 0.85)


func woodland(x: float, z: float) -> float:
	return forest(x, z)


## Dead oaks and birch in the water, ash and alder-like ash on the hummocks.
func tree_kind(x: float, z: float, roll: float) -> String:
	var wet := noise.get_noise_2d(x * 2.2, z * 2.2)
	if wet < -0.1:
		return "oak_dead" if roll < 0.8 else "birch"
	if roll < 0.45:
		return "oak_dead"
	if roll < 0.6:
		return "birch"
	if roll < 0.88:
		return "ash"
	return "yew"


func rocks(_x: float, _z: float) -> float:
	return 0.02


func clutter(x: float, z: float) -> float:
	return 0.25 + 0.3 * forest(x, z)


func undergrowth(x: float, z: float) -> float:
	return 0.25 + 0.3 * forest(x, z)


func ferns(x: float, z: float) -> float:
	return 0.55 * forest(x, z)


func weeds(_x: float, _z: float) -> float:
	return 0.35


func fungi(x: float, z: float) -> float:
	return 0.25 * forest(x, z)


func deadwood(x: float, z: float) -> float:
	return 0.2 + 0.4 * forest(x, z)


func ground_extra(x: float, z: float) -> Vector3:
	return Vector3(clampf(0.6 * forest(x, z), 0.0, 1.0), 0.0, 0.0)


## (deep woods, quarry, omen): the whole mire is under a canopy and ominous near the chapel.
func mood(x: float, z: float) -> Vector3:
	var chapel := 1.0 - smoothstep(20.0, 50.0, Vector2(x, z).distance_to(Vector2(-24, -116)))
	return Vector3(0.7, 0.0, maxf(0.35, chapel))


## Low mist over the water: [x, z, radius, height, density].
var mist_spots := []


func _init() -> void:
	for r: Dictionary in ROADS:
		var pts: PackedVector2Array = r.points
		for i in pts.size() - 1:
			var n := maxi(1, ceili(pts[i].distance_to(pts[i + 1]) / 3.0))
			for k in n + 1:
				var p := pts[i].lerp(pts[i + 1], float(k) / n)
				var key := Vector2i(floori(p.x / 16.0), floori(p.y / 16.0))
				var bucket: PackedVector2Array = _road_cells.get(key, PackedVector2Array())
				bucket.append(p)
				_road_cells[key] = bucket
	keep_clear.append_array(preload("res://levels/sallow_mire/wickweir/layout.gd").clearings())
	keep_clear.append(Vector3(48,80,19))
	clearings.append(Vector3(48,80,18))
	for c: Vector3 in KEEP_CLEAR:
		keep_clear.append(c)
	# Mist banks lying on the water all over the basin.
	var rng := RandomNumberGenerator.new()
	rng.seed = 77
	for i in 26:
		mist_spots.append([rng.randf_range(-150, 150), rng.randf_range(-150, 150), rng.randf_range(18, 30), rng.randf_range(2.5, 4.5), rng.randf_range(0.05, 0.08)])
