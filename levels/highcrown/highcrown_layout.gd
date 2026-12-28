extends RefCounted
## Every position in Highcrown, the White Knights' fortress (HIGHCROWN_FORTRESS_PLAN.md).
## Meters, zone-local, x = east, z = south (north is -z). Heights are absolute (y).
## Used by the land (highcrown_land.gd), CastleWorks (walls, stairs, halls, tunnels...)
## and the scene builder (tools/make_zone_scenes.gd: shrines, arrivals, exits, bosses,
## doors, chests and every enemy pack come from the lists at the end of this file).
##
## Layout v3 (2026-11-28): the whole fortress is 10% smaller than v2 (every x and z times
## 0.9 around the origin; heights, wall thickness, gate, door, stair and corridor widths
## kept), the bailey and inner ward are filled with buildings, yards and cover, and the
## enemies are composed packs (see "Encounter design" in the plan).
##
##   z 203..97  the Siege Lines (ground 6)       z 98..87  the ditch (1)
##   z 86..-6   the Outer Bailey (12), with the sunken Gate Yard (6) behind the Great Gate
##   z -5.4     the Rule Wall                    z -7..-103 the Inner Castle (24)
##   y -6       the Forbidden Depths, under the inner castle
##   x > 137    the gorge of the Crown Water (river at about 0), the Cliff Path on its face

const S := 0.9   # v3 = v2 x 0.9 (kept for reference; the numbers below are already scaled)

const SIEGE_Y := 6.0
const DITCH_Y := 1.0
const BAILEY_Y := 12.0
const YARD_Y := 6.0
const INNER_Y := 24.0
const DEPTHS_Y := -6.0
const RIVER_X := 163.8

## Kept for older callers: the bailey's outline and the keep.
const HALF_X := 135.0
const SOUTH_Z := 84.6
const NORTH_Z := -102.6
const RULE_Z := -5.4
const KEEP := Vector2(0, -84.5)   # its corner turrets clear the north wall walk
const POSTERN_X := 36.0
## Ground height where the Mire begins (z -118, the trimmed north edge): level with the inner castle.
const NORTH_EDGE_Y := 24.0

## Level ground, applied in order (later wins): [x0, z0, x1, z1, height, blend m].
static var TERRACES := [
	[-153.0, 97.2, 151.2, 202.5, SIEGE_Y, 6.0],     # the Siege Lines
	[-148.5, 87.3, 144.0, 98.1, DITCH_Y, 2.5],      # the dry ditch
	[-136.8, -6.3, 136.8, 86.4, BAILEY_Y, 2.5],     # the Outer Bailey
	[-17.1, 54.9, 17.1, 83.7, YARD_Y, 1.0],         # the Gate Yard, sunk behind the gate
	[-102.6, -104.4, 102.6, -6.3, INNER_Y, 2.0],    # the Inner Castle
]

## Ramps: [x0, z0, x1, z1, height at z0, height at z1].
static var RAMPS := [
	[-4.0, 42.3, 4.0, 54.9, BAILEY_Y, YARD_Y],      # out of the Gate Yard up to the bailey
	[-4.5, -23.4, 4.5, 9.0, INNER_Y, BAILEY_Y],     # up through the Rule Gate
	[-3.5, 80.1, 3.5, 89.0, SIEGE_Y, SIEGE_Y],      # the gate passage: at road level up to the drawbridge, which has the ditch under it
]

## Stone walls that hold the ground back beside the Rule Gate ramp (yard plan, piece 44):
## [x centre, thickness, z0, z1, top y at z0, top y at z1]. The upper pair stands level, a parapet to the ward;
## the lower pair steps down with the ramp to the bailey.
static var RAMP_WALLS := [
	[-5.6, 1.7, -18.6, -7.6, INNER_Y + 1.0, INNER_Y + 1.0], [5.6, 1.7, -18.6, -7.6, INNER_Y + 1.0, INNER_Y + 1.0],
	[-5.5, 1.5, -3.2, 8.4, 17.6, 12.9], [5.5, 1.5, -3.2, 8.4, 17.6, 12.9],
]

## Ground the land keeps smooth (no noise): [x0, z0, x1, z1]. Halls are added by the land.
static var QUIET := [
	[-7.0, 78.0, 7.0, 108.0],       # the drawbridge and the gate passage
	[-6.0, 40.0, 6.0, 57.0],        # the yard ramp
	[-6.0, -26.0, 6.0, 11.0],       # the Rule Gate ramp
	[-150.0, -8.0, -137.5, 101.0],  # Westfoot (X5)
	[-150.0, -112.0, -106.0, -8.0], # the Midden (X6)
	[-250.0, -128.0, -96.0, -104.6],# the North Ravine (X8)
]

## Stage 1, the west (MASTER_PLAN section 1.1, X5, X6, X8). Level strips cut into the land with a
## steep bank around them: [x0, z0, x1, z1, y at z0 (north end), y at z1 (south end), bank width].
## The Midden (x -150..-106) is the pit west of the inner castle; Westfoot is the path outside the
## west curtain, from the Siege Lines up to the Midden. The hill's west bank (and the inner
## castle's own east face) is steeper than the player can climb.
static var BANKS := [
	[-150.0, -112.0, -106.0, -8.0, 8.0, 8.0, 3.5],   # X6 Midden floor
	[-150.0, -8.0, -137.5, 101.0, 8.0, 6.0, 3.5],    # X5 Westfoot, 8 at the Midden, 6 at the Siege Lines (runs on to z 101 so it fills the dry ditch's west end)
]
## The North Ravine: [x0, z0, x1, z1, floor y, bank width west, east, north, south]. A trench
## across the way round (the west hill to the north slope). It runs to the map's west edge (and
## past it) so there is no ledge to walk round its end; its floor is the Midden's, so the only
## way into it is the Midden. Its east face is the cliff under the inner castle's NW tower.
## Since 2026-12-28 the zone ends at z -118: the land's steep bank (z -110 to -118) is its north side there.
static var RAVINE := [-250.0, -128.0, -96.0, -104.6, 8.0, 5.0, 5.0, 5.0, 2.5]

## Streets (painted, they follow the ground): the King's Way and the yards' paths.
static var ROADS := [
	# The road from the Tithelands village's north gate (docs/approach/approach_plan.png): straight
	# up from the zone's south edge, through the camp's trench lines, to the barbican.
	{"points": PackedVector2Array([Vector2(0, 229), Vector2(0, 200), Vector2(0, 158.4), Vector2(0, 126), Vector2(0, 112)]),
		"width": 6.0, "shoulder": 3.0, "ditch": 0.0, "smooth": 3},
	{"points": PackedVector2Array([Vector2(0, 54), Vector2(0, 36), Vector2(0, 9), Vector2(0, -7.2), Vector2(0, -25.2)]),
		"width": 6.0, "shoulder": 2.0, "ditch": 0.0, "smooth": 3},
	# Out of the North Postern into the Sallow Mire (the open world joins it on at the north edge,
	# x 36 here is the Mire's x -2).
	{"points": PackedVector2Array([Vector2(36, -110), Vector2(36, -140), Vector2(36, -180), Vector2(36, -229)]),
		"width": 4.0, "shoulder": 2.0, "ditch": 0.0, "smooth": 5},
]
static var TRACKS := [
	{"points": PackedVector2Array([Vector2(0, 158.4), Vector2(27, 167.4), Vector2(72, 176.4), Vector2(109.8, 185.4)])},   # to the Siege Lines Shrine and the Gorge Path
	{"points": PackedVector2Array([Vector2(0, 158.4), Vector2(54, 135), Vector2(108, 117), Vector2(145, 101)])},   # to the cliff path
	{"points": PackedVector2Array([Vector2(117, 162), Vector2(144, 135), Vector2(152, 115), Vector2(152, 89), Vector2(155, 72), Vector2(158.5, 58)])},  # down the Gorge Path to the Sluice
]
static var FLATS := PackedVector4Array()
static var CLEARINGS := PackedVector3Array([
	Vector3(0, 27, 20), Vector3(0, 70.2, 12.6), Vector3(0, 135, 16.2), Vector3(-54, 144, 12.6), Vector3(54, 144, 12.6),
	Vector3(0, -36, 12.6), Vector3(0, -72, 10.8), Vector3(111.6, 183.6, 7.2),
])
static var KEEP_CLEAR := PackedVector3Array([
	Vector3(0, 27, 27), Vector3(0, 70.2, 18), Vector3(0, 144, 27), Vector3(0, -54, 63), Vector3(111.6, 183.6, 9),
	Vector3(-54, 144, 14.4), Vector3(54, 144, 14.4), Vector3(-85.5, 27, 27), Vector3(90, 27, 27),
])

## Wall runs: [from, to, top y, thickness]. The tops are flat walks you can walk along.
static var WALLS := [
	[Vector2(-135, 84.6), Vector2(135, 84.6), 34.0, 4.0],        # the south curtain (over the ditch)
	[Vector2(135, 84.6), Vector2(135, -5.4), 34.0, 4.0],         # east curtain (over the gorge)
	[Vector2(-135, 84.6), Vector2(-135, -5.4), 34.0, 4.0],       # west curtain
	[Vector2(-135, -5.4), Vector2(135, -5.4), 44.0, 4.0],        # the Rule Wall
	[Vector2(100.8, -5.4), Vector2(100.8, -102.6), 46.0, 3.6],   # inner castle, east
	[Vector2(-100.8, -5.4), Vector2(-100.8, -102.6), 46.0, 3.6], # inner castle, west
	[Vector2(-100.8, -102.6), Vector2(100.8, -102.6), 46.0, 3.6],# inner castle, north
	[Vector2(-18, 83.7), Vector2(-18, 54), 20.0, 2.4],           # the Gate Yard's walls
	[Vector2(18, 83.7), Vector2(18, 54), 20.0, 2.4],
	[Vector2(-18, 54), Vector2(18, 54), 20.0, 2.4],
	# The barbican (docs/approach/approach_plan.png): a walled forecourt before the drawbridge,
	# 9 m walls round the road, its gate (GATES "BarbicanGate") facing the camp.
	[Vector2(-13, 112), Vector2(13, 112), 15.0, 3.2],
	[Vector2(-13, 112), Vector2(-13, 100.6), 15.0, 3.2],
	[Vector2(13, 112), Vector2(13, 100.6), 15.0, 3.2],
]

## Gaps in the walls that are not gates: [x, z, width] (rubble is piled at their foot).
static var BREACHES := [
	[135.0, 9.0, 6.0],   # the breach at the top of the Cliff Path
]

## Gates: [name, x, z, yaw degrees, width, kind]. "great": the twin-tower gatehouse;
## "gate": a gateway (its door is a ShortcutGate placed by the scene); "door": a small arch.
static var GATES := [
	["GreatGate", 0.0, 84.6, 0.0, 7.0, "great"],
	["BarbicanGate", 0.0, 112.0, 0.0, 6.0, "gate"],
	["YardGate", 0.0, 54.0, 0.0, 6.0, "gate"],
	["RuleGate", 0.0, -5.4, 0.0, 6.0, "gate"],
	["SecretDoor", 64.8, -5.4, 0.0, 2.6, "door"],
	["NorthPostern", POSTERN_X, -102.6, 0.0, 4.0, "gate"],
]

## Towers: [x, z, radius, platform y, turret top y (0 = none), "round" / "square"].
## The platform is level with the wall walk, so the walk runs over every tower (a low
## parapet rings the top, open where a walk or a stair of the same height comes in).
static var TOWERS := [
	[-135.0, 84.6, 8.0, 34.0, 62.0, "round"], [135.0, 84.6, 8.0, 34.0, 62.0, "round"],
	[-67.5, 84.6, 5.5, 34.0, 46.0, "square"], [67.5, 84.6, 5.5, 34.0, 46.0, "square"],
	[-135.0, 66.0, 5.5, 34.0, 48.0, "square"], [135.0, 26.0, 5.5, 34.0, 48.0, "square"],
	[-135.0, -5.4, 7.0, 44.0, 66.0, "round"], [135.0, -5.4, 7.0, 44.0, 66.0, "round"],
	[-100.8, -102.6, 8.0, 46.0, 76.0, "round"], [100.8, -102.6, 8.0, 46.0, 76.0, "round"],
	[-100.8, -54.0, 5.5, 46.0, 58.0, "square"], [100.8, -54.0, 5.5, 46.0, 58.0, "square"],
	# Where the Rule Wall (44) meets the inner walls (46): level with the Rule Wall, a short stair up.
	[-100.8, -5.4, 5.5, 44.0, 0.0, "square"], [100.8, -5.4, 5.5, 44.0, 0.0, "square"],
	[-36.0, -102.6, 5.5, 46.0, 60.0, "square"], [-100.8, -79.2, 5.5, 46.0, 0.0, "square"],
	# Index 16, the Noble Tower (stage 4, L3-10): east of the noble wing, hollow (see HOLLOW_TOWERS); the Sky Bridge
	# leaves its top for the east mid tower.
	[74.6, -57.0, 5.0, 46.0, 0.0, "square"],
	# The barbican's small towers: where its walls end at the ditch (their parapets close the walks)
	# and at its two front corners.
	[-13.0, 100.6, 2.4, 15.0, 0.0, "square"], [13.0, 100.6, 2.4, 15.0, 0.0, "square"],
	[-13.0, 112.0, 2.4, 15.0, 0.0, "square"], [13.0, 112.0, 2.4, 15.0, 0.0, "square"],
]

## Straight stairs: [bottom, top, width, options]. Options: "exit" (where you step off at
## the top, if not onto the wall walk beside it or straight on), "wood" (a timber stair on
## posts instead of solid stone). CastleWorks puts a landing at both ends and rails on
## every open side.
static var STAIRS := [
	[Vector3(131.5, BAILEY_Y, 73.5), Vector3(131.5, 34.0, 39.5), 3.0, {}],       # bailey -> east walk
	[Vector3(-23.5, BAILEY_Y, 81.1), Vector3(-57.5, 34.0, 81.1), 3.0, {}],       # bailey -> south walk (west of the gate)
	[Vector3(23.5, BAILEY_Y, 81.1), Vector3(57.5, 34.0, 81.1), 3.0, {}],         # bailey -> south walk (east)
	[Vector3(-45.0, BAILEY_Y, -1.9), Vector3(-93.0, 44.0, -1.9), 3.0, {}],       # bailey -> the Rule Wall walk (guarded)
	[Vector3(-56.0, INNER_Y, -8.9), Vector3(-88.0, 44.0, -8.9), 3.0, {}],        # down the far side into the inner castle
	[Vector3(-15.6, YARD_Y, 58.5), Vector3(-15.6, 20.0, 77.5), 2.4, {}],         # the Gate Yard: up its west wall
	[Vector3(-97.5, INNER_Y, -14.5), Vector3(-97.5, 46.0, -46.5), 3.0, {}],      # inner west walk
	# The rooftop route: up the barracks' side, over its roof, a scaffold up to the west walk...
	[Vector3(-118.3, BAILEY_Y, 30.0), Vector3(-118.3, 20.43, 44.0), 2.4, {"wood": true, "exit": Vector3(-122.0, 20.4, 43.2)}],
	[Vector3(-131.8, 20.4, 31.0), Vector3(-131.8, 34.0, 53.0), 2.4, {"wood": true}],
	# ... and along the west walk, up the wall top to the north-west tower and the Rule Wall walk.
	[Vector3(-135.0, 34.0, 21.5), Vector3(-135.0, 44.0, 1.6), 2.2, {}],
	# From the Rule Wall towers up onto the inner walls.
	[Vector3(-100.8, 44.0, -7.4), Vector3(-100.8, 46.0, -10.9), 2.4, {}],
	[Vector3(100.8, 44.0, -7.4), Vector3(100.8, 46.0, -10.9), 2.4, {}],
	# Inside the keep (stage 3, K5; option "keep": open under, rails both sides, no end rail; the keep
	# floor above is cut over the top of each one). C30 K1 -> K2, C31 K2 -> K3, C32 K3 -> K4.
	[Vector3(-8.6, INNER_Y, -77.0), Vector3(-8.6, 35.0, -92.5), 2.4, {"keep": true}],
	[Vector3(8.6, 35.0, -92.5), Vector3(8.6, 46.0, -77.0), 2.4, {"keep": true}],
	[Vector3(-8.6, 46.0, -77.0), Vector3(-8.6, 57.0, -92.5), 2.4, {"keep": true}],
	# C38 (stage 4): the Commandery's timber stair, up its east side to the roof (31.4); you step off west onto the roof.
	# The plan has it from (40.8, 24, -15) to (40.8, 31.43, -26): its top landing would be right under the C41 bridge
	# (0.5 m of head room), so the stair is 4.6 m further south (the same run, 12 m, width and side; its foot is 3 m off the Rule Wall so you can step on). "flight_rails": [1.0] puts a rail on the west side of the flight too (the hall wall only covers its north half); the landing stays open to the roof.
	[Vector3(40.8, INNER_Y, -10.4), Vector3(40.8, 31.43, -22.4), 2.4, {"wood": true, "exit": Vector3(38.0, 31.4, -21.9), "flight_rails": [1.0]}],
]

## Plank bridges between roofs: [from, to, width] (rails both sides).
static var BRIDGES := [
	[Vector3(-126.3, 20.4, 22.4), Vector3(-126.3, 20.4, 15.6), 2.4],    # barracks roof -> granary roof
	# The Forebuilding Bridge (C26/C27): over the keep forecourt from the Great Hall's north gallery
	# (a door in the hall's north wall at 35) to the Knights' Quarters (a door in the keep's south face at 35).
	[Vector3(0.0, 35.0, -67.4), Vector3(0.0, 35.0, -72.0), 3.0],
	# The Keep North Bridge (C34): from the Command Chambers' north door to the north wall walk (46).
	[Vector3(0.0, 46.0, -97.2), Vector3(0.0, 46.0, -100.6), 2.4],
	# C41 (stage 4): the sloping plank bridge from the Commandery roof (31.4) up to the Noble Wing roof (36.4). Its far end
	# is at the roof's west edge (52.8; the plan has it 1.3 m inside the roof, at x 54, where the plank is 0.4 m under
	# the roof's top at the edge and you cannot step up), a little further north (z -31.5) than the corner.
	[Vector3(38.4, 31.4, -25.4), Vector3(52.8, 36.4, -31.5), 2.4],
	# C44 (stage 4): the Sky Bridge, from the Noble Tower's top to the east mid tower (46).
	[Vector3(79.6, 46.0, -55.0), Vector3(95.3, 46.0, -54.0), 2.4],
]

## Interiors: [name, x, z, yaw, w, d, wall h, doors, extras]. The floor is the ground under the
## center (the land keeps it flat). Doors: [side "n"/"s"/"e"/"w", offset along that side, width].
## Extras: "pillars", "tables", "upper" (a second floor over the back half, with a stair),
## "altar", "stalls", "bunks", "open" (a shed: posts and a roof, no walls), "flatroof" (a
## walkable roof with a parapet), "stores" (crates and sacks inside).
static var HALLS := [
	["GreatHall", 0.0, -46.8, 0.0, 27.0, 41.4, 20.0, [["s", 0.0, 6.0], ["n", 10.0, 4.0]], ["pillars", "tables", "throne", "carpet", "chandeliers", "banners"], {
		# K6: a door in the north wall at 35 (C26, to the Forebuilding Bridge); galleries at 35 along the
		# west, north and east walls (each a rect [x0, z0, x1, z1] with rails as lines [x0, z0, x1, z1]);
		# the grand stair (C25) up the west wall to the west gallery, with a 1.8 m landing on top.
		"upper_doors": [["n", 0.0, 3.0, 35.0]],
		"galleries": [
			{"rect": Rect2(-13.0, -67.0, 3.0, 23.8), "y": 35.0, "rails": [[-10.15, -64.0, -10.15, -43.1]]},
			{"rect": Rect2(-13.0, -67.0, 26.0, 3.0), "y": 35.0, "rails": [[-10.0, -64.15, 10.0, -64.15]]},
			{"rect": Rect2(10.0, -67.0, 3.0, 37.0), "y": 35.0, "rails": [[10.15, -64.0, 10.15, -30.15], [10.0, -30.15, 13.0, -30.15]]},
		],
		"stairs": [[Vector3(-11.5, INNER_Y, -29.0), Vector3(-11.5, 35.0, -45.0), 2.4, {"landing": 1.8, "rails": [-1.0]}]],
	}],
	["Chapel", -59.4, -43.2, 0.0, 14.4, 28.8, 13.0, [["e", 9.0, 3.6]], ["altar", "pews", "candles"]],
	# Stage 4: a walkable flat roof at 36.4 (L3-9); a door in the east wall at z -57 into the Herald's Strongroom (C45, the
	# secret wall SECRET_WALLS[1] closes it); the Noble Tower's door (C42) opens onto the roof at z -57, east edge.
	["NobleWing", 61.2, -45.0, 0.0, 16.2, 30.6, 12.0, [["w", 5.4, 3.0], ["s", 3.6, 2.6], ["e", -12.0, 2.6]], ["upper", "banners", "flatroof"], {
		"roof_ways": [[69.0, -57.0, 70.2, -57.0, 1.7]],
	}],
	["GuardQuarters", -57.6, -84.6, 0.0, 19.8, 12.6, 7.0, [["s", -4.0, 3.0], ["e", 0.0, 3.0]], ["bunks"]],
	# Stage 4: a flat roof at 31.4 (L3-8) with a hatch (C39: 1.6 x 1.6 at (35.5, -18.5), a 7.4 m drop, a 0.6 m timber coaming
	# round it); the south door is walled up; the west door (C40) is a locked door that opens from inside.
	["Commandery", 33.0, -21.0, 0.0, 12.0, 10.0, 7.0, [["w", 0.0, 3.0]], ["tables", "banners", "flatroof"], {
		"hatch": [Rect2(34.7, -19.3, 1.6, 1.6)],
	}],
	# Stage 8 (L2-7, L3-7): walls 12 m high, an upper floor at 30 over the north half with the hall's own stair up the west
	# wall (C47), and a timber partition across it at z -72 with the Censor's Cabinet behind it (C48, the secret wall
	# SECRET_WALLS[3] fills the partition's gap). The generic upper stair starts 10 m south of the hall's centre, which is 2 m
	# outside this 16 m hall, so it rises through a third door in the south wall (x -37, the stair's own line). The partition
	# stands on the upper floor up to the ceiling (30 + 6 = 36); its gap (x -34.2..-31.8) has a timber lintel over 3.8 m.
	["Archive", -33.0, -68.0, 0.0, 12.0, 16.0, 12.0, [["e", 3.0, 3.0], ["s", 0.0, 3.0], ["s", -4.0, 3.0]], ["stores", "upper"], {
		"upper_y": 30.0,
		"partitions": [{"from": Vector2(-38.5, -72.0), "to": Vector2(-27.5, -72.0), "y": 30.0, "h": 6.0, "gaps": [[4.3, 6.7, 3.8]]}],
	}],
	["Barracks", -126.3, 40.0, 0.0, 12.6, 36.0, 8.0, [["e", 12.0, 3.0], ["s", 0.0, 3.0]], ["bunks", "flatroof"]],
	["Granary", -126.3, 9.5, 0.0, 12.6, 13.0, 8.0, [["e", 0.0, 3.0]], ["stores", "flatroof"]],
	["MessHall", -88.0, 52.0, 0.0, 16.0, 12.0, 7.0, [["s", 0.0, 3.0], ["n", 0.0, 3.0]], ["tables"]],
	["Armoury", 88.2, 5.4, 0.0, 12.6, 14.4, 8.0, [["w", 0.0, 3.0]], ["tables"]],
	["Stables", 90.0, 39.6, 0.0, 12.6, 27.0, 7.0, [], ["open", "stalls"]],
	["Smithy", 55.8, 70.2, 0.0, 10.8, 9.0, 6.0, [], ["open"]],
	["Kennels", 104.0, 70.0, 0.0, 10.0, 8.0, 4.0, [], ["open", "stalls"]],
	["GuardpostW", -11.0, 37.0, 0.0, 6.0, 6.0, 4.0, [], ["open"]],
	["GuardpostE", 11.0, 37.0, 0.0, 6.0, 6.0, 4.0, [], ["open"]],
]

## The keep (stage 3, K5): a hollow tower with four floors, a roof terrace (the Spire Walk) and a
## spire. KEEP_SIZE.y is the height of the roof terrace over the ground (24 + 54 = 78).
const KEEP_SIZE := Vector3(25.2, 54, 25.2)
## The keep's walls are this thick; the rooms inside are 22.4 x 22.4 m.
const KEEP_WALL := 1.4
## Keep floors: [floor top y, doors [side "n"/"s"/"e"/"w", offset along that side (x for n/s, z from
## the keep's centre for e/w), width]]. K1 is the Guardroom (Keep Gate south, East Postern east), K2 the
## Knights' Quarters (the Forebuilding Bridge's door south), K3 the Command Chambers (the Keep North
## Bridge's door north), K4 the Throne Hall (18 m high; its ceiling is the roof slab at the top - 3).
## The floors above the first are 1 m slabs; the stairs below cut them (see the "keep" stairs).
static var KEEP_FLOORS := [
	[24.0, [["s", 0.0, 3.0], ["e", 0.0, 3.0]]],
	[35.0, [["s", 0.0, 3.0]]],
	[46.0, [["n", 0.0, 3.0]]],
	[57.0, []],
]
## The Spire Stair (C33): a spiral in the keep's south-west turret, from the Throne Hall floor up to
## the roof terrace. The turret's centre is the keep's SW corner. See CastleWorks._spiral for the keys.
## The stair climbs clockwise seen from above (the angle grows from x toward z); its foot is at 0
## degrees (east of the centre), its top arrives at 300 degrees (north-east, toward the keep),
## which is where both doors face (315 degrees). Doors: [angle deg, width, floor y, height].
static var KEEP_TURRET := {
	"post": 1.0, "bore": 3.2, "ring": 0.8, "from": 57.0, "to": 78.0, "turns": 5.8333, "phi0": 0.0, "turn": 1,
	"wall_top": 86.0, "head": 2.0, "slab": 0.6, "floor": true,
	"doors": [[315.0, 3.0, 57.0, 4.2], [315.0, 3.0, 78.0, 4.2]],
}

## Hollow towers (stage 2, K3/K4): [index in TOWERS]: the tower is a shell with a floor, doors and a
## spiral stair inside. wall: shell thickness; floor: the floor y of the tower's ground room; doors:
## [side, offset, width, floor y] (a gap in the shell, and in the spiral's outer wall); spiral: see
## CastleWorks._spiral. The Gorge Tower (C19, C20, C21): the cliff-path door on the east at 12, the
## bailey door on the west at 12 (a shortcut gate, opens from inside), the stair up to the east walk (34).
## The stair climbs clockwise from above; its foot is at 205 degrees (just past the west door), its
## top arrives at about 216 degrees; the opening in the platform is the west quarter, so the walk
## over the tower top on the east side (and from the north and south walks to it) stays open.
static var HOLLOW_TOWERS := [
	{"name": "GorgeTower", "tower": 5, "wall": 1.0, "floor": 12.0,
		"doors": [["e", 0.0, 2.6, 12.0], ["w", 0.0, 2.6, 12.0]],
		"spiral": {"from": 12.0, "to": 34.0, "turns": 2.03, "phi0": 205.0, "turn": 1, "post": 2.5, "bore": 4.3,
			"ring": 0.5, "head": 2.0, "slab": 0.6, "collar": 1.1}},
	# The Noble Tower (stage 4, L3-10, towers[16]): a secret strongroom at 24 (C45: the west door at 24, closed by the
	# secret wall), solid stone from 29 to 36.4, then the upper room at 36.4 (C42: the west door onto the Noble roof)
	# with a spiral up to the top at 46 (C43; the Sky Bridge leaves the top to the east). "fills" is solid stone
	# inside the shell, "blocks" a solid box in world metres.
	{"name": "NobleTower", "tower": 16, "wall": 1.0, "floor": 24.0,
		"doors": [["w", 0.0, 2.6, 24.0], ["w", 0.0, 2.6, 36.4]],
		"fills": [[29.0, 36.4]],
		"spiral": {"from": 36.4, "to": 46.0, "turns": 1.2, "phi0": 205.0, "turn": 1, "post": 1.6, "bore": 3.4,
			"ring": 0.5, "head": 2.0, "slab": 0.6, "collar": 1.1}},
	# The Armoury Tower (stage 5, L1-13, towers[13], the Rule Wall's south-east corner): hollow below 24 (the south
	# door at 12, C22, onto the armoury yard; a spiral 12 to 24; the ward door at 24 in the west face, C23, a shortcut
	# gate) and solid above 28.8 up to the Rule Wall walk (44). The stair from the Rule Wall tower up to the inner
	# east wall (STAIRS, (100.8, 44, -7.4) to (100.8, 46, -10.9)) has a stone column under it: "blocks" keeps that
	# column solid in the upper room. The ward door is at z -8.6 (the plan has -9.1: its north half would meet the
	# shell's corner wall). The land cuts the ground out of the tower (PITS): it is 12 at the south and 24 at the north.
	{"name": "ArmouryTower", "tower": 13, "wall": 1.0, "floor": 12.0,
		"doors": [["s", 0.0, 2.6, 12.0], ["w", -3.2, 2.6, 24.0]],
		"fills": [[28.8, 44.0]],
		"blocks": [[99.55, -10.9, 102.05, -7.4, 24.0, 28.8]],
		"spiral": {"from": 12.0, "to": 24.0, "turns": 1.2, "phi0": 120.0, "turn": 1, "post": 2.0, "bore": 3.8,
			"ring": 0.5, "head": 2.0, "slab": 0.6, "collar": 1.1}},
	# The Scarp Tower (stage 7, L3-14, towers[15], on the inner west wall): the Gorge Tower's twin. The west door at 24
	# (C53, onto the Scarp Ledges' end), the ward door on the east at 24 (C55, a shortcut gate, opens from the ward), a
	# spiral 24 to 46 (C54) up to the wall walk, which runs on north and south over the platform. The ground is 24 inside
	# (the inner castle) and falls away to the Midden (8) on the west: the plinth is solid from below the lowest ground
	# to 24. The same stair as the Gorge Tower (22 m of rise, 2.03 turns), its foot just past the west door.
	{"name": "ScarpTower", "tower": 15, "wall": 1.0, "floor": 24.0,
		"doors": [["w", 0.0, 2.6, 24.0], ["e", 0.0, 2.6, 24.0]],
		"spiral": {"from": 24.0, "to": 46.0, "turns": 2.03, "phi0": 205.0, "turn": 1, "post": 2.5, "bore": 4.2,
			"ring": 0.5, "head": 2.0, "slab": 0.6, "collar": 1.1}},
]
## Ground cut out under a building that is hollow below the land's level: [x0, z0, x1, z1] (the land drops the
## surface triangles whose centre is inside). The Armoury Tower's room, 0.35 m inside its outer faces.
## (The terrain bake is cached in user:// by the land script's text: after changing only these numbers, delete
## terrain_cache_highcrown_Terrain.bin in the game's user folder.)
static var PITS := [
	[95.65, -10.55, 105.95, -0.3],
	[-12.25, -96.75, 12.25, -72.25],   # the keep: its K1 floor is level with the ground, so the ground is cut under it
	[69.95, -61.65, 79.25, -52.35],   # the Noble Tower's strongroom (floor 24, level with the ground)
]

## Tunnels (walls, floor and ceiling; open to the sky where they come out of the ground):
## [name, points (floor centerline), width, height]. Floors ramp (steps drawn) between points.
static var TUNNELS := [
	# The Culverts: from the Sluice in the gorge, under the east wall, into a flooded chamber, on to under the stables.
	["CulvertsA", [Vector3(154.8, 0.6, 46.8), Vector3(135.0, -1.0, 46.8), Vector3(114.48, -1.0, 46.8)], 3.6, 3.6],
	["CulvertsB", [Vector3(101.52, -1.0, 41.4), Vector3(96.03, -1.0, 41.4)], 3.4, 3.6],
	# The crypt stair in the chapel: down north, a landing, back south to the depths.
	["CryptStair", [Vector3(-59.4, INNER_Y, -48.6), Vector3(-59.4, 9.0, -74.0), Vector3(-68.4, 9.0, -74.0),
		Vector3(-68.4, DEPTHS_Y, -48.6), Vector3(-68.4, DEPTHS_Y, -40.68)], 3.2, 3.8],
	# The depths: corridors between the rooms.
	["DepthsWest", [Vector3(-61.02, DEPTHS_Y, -27.0), Vector3(-25.38, DEPTHS_Y, -27.0)], 3.4, 3.8, {"gaps": [[-43.0, -29.3, 2.6]]}],   # the gap is the Ossuary Cut (C67)
	["DepthsMid", [Vector3(-10.62, DEPTHS_Y, -27.0), Vector3(12.42, DEPTHS_Y, -27.0)], 3.4, 3.8],
	["DepthsSouth", [Vector3(23.4, DEPTHS_Y, -47.88), Vector3(23.4, DEPTHS_Y, -54.0), Vector3(0.0, DEPTHS_Y, -54.0), Vector3(0.0, DEPTHS_Y, -59.58)], 3.4, 3.8, {"gaps": [[18.8, -56.3, 3.0]]}],   # the gap is the Ritual Chamber archway (C68)
	# The Reliquary's back stair, up into the keep yard east of the keep (the shortcut after the last boss).
	["ReliquaryStair", [Vector3(0.0, DEPTHS_Y, -86.58), Vector3(0.0, DEPTHS_Y, -89.1), Vector3(0.0, 9.0, -114.0),
		Vector3(18.0, 9.0, -114.0), Vector3(18.0, INNER_Y, -89.1), Vector3(18.0, INNER_Y, -84.5)], 3.2, 3.8],
	# The hidden passage: from the noble wing down to a door in the Rule Wall.
	["HiddenPassage", [Vector3(64.8, INNER_Y, -32.4), Vector3(64.8, INNER_Y, -30.6), Vector3(64.8, BAILEY_Y, -8.1), Vector3(64.8, BAILEY_Y, -1.8)], 2.6, 3.4],
	# Stage 6: the sewer route. Culverts C (B1-5, C61), the Undercroft Stair (B1-7, C62: down under the Rule Wall), the Gaol
	# Passage (B1-10, C65), the Ossuary Cut (C67 stub) and the Midden Drain (B1-17, C56). Each end is 0.18 m outside its room.
	["CulvertsC", [Vector3(104.0, -1.0, 39.42), Vector3(104.0, -1.0, 22.0), Vector3(88.18, -1.0, 22.0)], 3.4, 3.6],
	["Undercroft", [Vector3(80.0, -1.0, 14.82), Vector3(80.0, -1.0, 10.0), Vector3(80.0, DEPTHS_Y, -4.0), Vector3(80.0, DEPTHS_Y, -12.0), Vector3(61.18, DEPTHS_Y, -12.0)], 3.4, 3.8],
	["GaolPassage", [Vector3(42.82, DEPTHS_Y, -12.0), Vector3(30.0, DEPTHS_Y, -12.0), Vector3(30.0, DEPTHS_Y, -20.52)], 3.4, 3.8],
	["OssuaryCut", [Vector3(-43.0, DEPTHS_Y, -28.7), Vector3(-43.0, DEPTHS_Y, -31.82)], 2.6, 3.4],
	["MiddenDrain", [Vector3(-118.0, 8.0, -27.0), Vector3(-86.0, DEPTHS_Y, -27.0), Vector3(-75.78, DEPTHS_Y, -27.0)], 3.2, 3.6],
]

## Underground rooms: [name, x, z, floor y, w, d, h, doors as for halls].
static var ROOMS := [
	["CulvertChamber", 108.0, 45.0, -1.0, 12.6, 10.8, 5.0, [["e", 1.8, 3.6], ["w", -3.6, 3.6], ["n", -4.0, 3.6]]],
	["StablesShaft", 93.6, 41.4, -1.0, 4.5, 4.5, 13.4, [["e", 0.0, 3.4]]],
	# The Crypt Hall runs 4 m further south than the first plan (centre z -25, depth 31) to hold the Vigil Knight's arena at its south
	# end; the east and west doors stay at z -27 (offset -2 from the new centre). Its south wall stops 2.4 m short of the Rule Wall's footing (z -7.4).
	["CryptHall", -68.4, -25.0, DEPTHS_Y, 14.4, 31.0, 6.0, [["n", 0.0, 3.2], ["e", -2.0, 3.4], ["w", -2.0, 3.2]]],
	["Vault", -18.0, -27.0, DEPTHS_Y, 14.4, 14.4, 5.0, [["w", 0.0, 3.4], ["e", 0.0, 3.4]]],
	["ExperimentHall", 23.4, -34.2, DEPTHS_Y, 21.6, 27.0, 7.0, [["w", 7.2, 3.4], ["n", 0.0, 3.4], ["s", 6.6, 3.4]]],
	["Reliquary", 0.0, -72.9, DEPTHS_Y, 28.8, 27.0, 10.0, [["s", 0.0, 4.0], ["n", 0.0, 3.2]]],
	# Stage 6 (B1 expansion). The Cistern (B1-6; its pillars stand off the walk from the east door to the north door), the
	# Gaol (B1-8: west door = the Cell-Block Gate C65, east door = the Undercroft, north door = the Gaoler's Room), the Gaoler's
	# Room (B1-9, joined to the Gaol by a 2 m doorway through the two merged walls), the Ossuary (B1-15, behind the secret wall
	# C67) and the Ritual Chamber (B1-20: moved 0.9 m north of the plan so its south wall is the Processional's north wall, and east to x 16.8..24.8: the plan's x 6..16 overlaps the Reliquary (to x 14.4, walls to 15.6)).
	["Cistern", 80.0, 22.0, -1.0, 16.0, 14.0, 5.0, [["e", 0.0, 3.4], ["n", 0.0, 3.4]], {"pillars": [Vector2(-4.5, -4.0), Vector2(4.5, -4.0), Vector2(-4.5, 4.0), Vector2(4.5, 4.0)]}],
	["Gaol", 52.0, -12.0, DEPTHS_Y, 18.0, 12.0, 4.6, [["w", 0.0, 3.4], ["e", 0.0, 3.4], ["n", 0.0, 2.6]]],
	["GaolersRoom", 52.0, -23.0, DEPTHS_Y, 8.0, 6.0, 4.2, [["s", 0.0, 2.6]]],
	["Ossuary", -43.0, -36.0, DEPTHS_Y, 10.0, 8.0, 4.2, [["s", 0.0, 2.6]]],
	["RitualChamber", 20.8, -60.9, DEPTHS_Y, 8.0, 8.0, 5.0, [["s", -2.0, 3.0]]],
]

## The Cliff Path: ledges along the gorge face outside the east wall, up to the breach.
static var LEDGES := [
	[Vector3(145.0, SIEGE_Y, 99.0), Vector3(145.5, 6.9, 84.6), Vector3(142.0, 7.7, 72.0), Vector3(141.8, 9.1, 50.0),
		Vector3(142.5, 10.3, 32.0), Vector3(142.1, 11.3, 29.0), Vector3(141.7, BAILEY_Y, 26.0), Vector3(141.7, BAILEY_Y, 20.0), Vector3(141.0, BAILEY_Y, 12.0), Vector3(136.5, BAILEY_Y, 9.0)],
	# Stage 7, X7 the Scarp Ledges (C52): from the Midden floor (8) up the Midden's east face on posts against the rock,
	# 16 m to the Scarp Tower's west door at 24 (C53). The drop is on the west.
	[Vector3(-110.0, 8.0, -12.0), Vector3(-108.0, 11.0, -28.0), Vector3(-108.0, 15.0, -44.0), Vector3(-108.0, 19.0, -62.0),
		Vector3(-108.0, 22.5, -72.0), Vector3(-107.4, 24.0, -79.2)],
]
## Per-ledge options (same order as LEDGES): "drop" = the side the cliff falls away on, "east" (default), "west", "north" or "south"; the rope and posts go on that side.
static var LEDGE_OPTS := [
	{"drop": "east", "rail_gaps": [[Vector2(140.5, 26.0), 1.8]]},   # the Gorge Tower's east door opens on the ledge
	# "rail_gaps": [xz centre, radius, optional side: -1 (the default) leaves out the rail pieces west of the centre, +1 those east of it].
	# "cap_end": a rail across the last point (a ledge that ends at a tower's door), "end_pad": a flat plank of that length past it first.
	{"drop": "west", "rail_gaps": [[Vector2(-107.0, -79.2), 1.8, 1.0]], "cap_end": true, "end_pad": 1.2},   # the Scarp Tower's west door opens on the ledge (its east side)
]

## The drawbridge over the ditch: from the road to the gatehouse.
const DRAWBRIDGE := [Vector3(0, SIEGE_Y + 0.1, 99.0), Vector3(0, SIEGE_Y + 0.1, 86.9), 7.0]

## The look of the Siege Lines (palisades, stakes, engines, tents) is levels/highcrown/highcrown_siege.gd; castle_works
## builds only their solid shapes when this is true.
const SIEGE_LOOKS := true

## Siege Lines: palisade runs [from, to], stake rows [from, to], engines [kind, x, z, yaw]
## (yaw 180 shoots south, away from the castle: the Order defends its own walls). The tents are in highcrown_siege.gd.
static var PALISADES := [
	[Vector2(-135, 135), Vector2(-12.6, 135)], [Vector2(12.6, 135), Vector2(135, 135)],
	[Vector2(-108, 160.2), Vector2(-10.8, 160.2)], [Vector2(10.8, 160.2), Vector2(99, 160.2)],
	# The trench line's checkpoint: a funnel of palisade either side of the road.
	[Vector2(-10.8, 160.2), Vector2(-5.5, 152)], [Vector2(10.8, 160.2), Vector2(5.5, 152)],
]
static var STAKES := [
	[Vector2(-126, 108), Vector2(-15, 108)], [Vector2(15, 108), Vector2(126, 108)],
	[Vector2(-117, 145.8), Vector2(-18, 148.5)], [Vector2(18, 148.5), Vector2(117, 145.8)],
	# Hedges of stakes in the bailey's Drill Court: they split it into lanes.
	[Vector2(-22, 26), Vector2(-8, 26)], [Vector2(8, 16), Vector2(22, 16)],
]
static var ENGINES := [
	["ballista", -30.6, 126.0, 180.0], ["ballista", 30.6, 126.0, 180.0], ["ballista", -81.0, 118.8, 160.0],
	["ballista", 81.0, 118.8, 200.0], ["trebuchet", -63.0, 176.4, 180.0], ["trebuchet", 63.0, 180.0, 180.0],
	["ballista", -36.0, 84.6, 180.0], ["ballista", 36.0, 84.6, 180.0],
]
static var TENTS := []

## Small props: [key, x, z, yaw]. Keys: see CastleWorks.PROP_SCENES.
static var PROPS := [
	["barricade", -7.2, 135.0, 90.0], ["barricade", 7.2, 135.0, 90.0], ["barricade", -4.5, 152.0, 90.0], ["barricade", 4.5, 152.0, 90.0],
	["brazier", -5.4, 104.4, 0.0], ["brazier", 5.4, 104.4, 0.0], ["brazier", -5.4, 131.4, 0.0], ["brazier", 5.4, 131.4, 0.0],
	["brazier", -7.0, 166.6, 0.0], ["brazier", 7.0, 166.6, 0.0], ["brazier", -7.6, 151.4, 0.0], ["brazier", 7.6, 141.2, 0.0],
	["brazier", -26.6, 131.6, 0.0], ["brazier", 26.6, 131.6, 0.0], ["brazier", -95.0, 131.0, 0.0], ["brazier", 95.0, 131.0, 0.0],
	["brazier", -61.4, 144.6, 0.0], ["brazier", 66.0, 169.0, 0.0],
	["brazier", -12.6, 59.4, 0.0], ["brazier", 12.6, 59.4, 0.0], ["brazier", -12.6, 76.0, 0.0], ["brazier", 12.6, 76.0, 0.0],
	["brazier", -7.2, 3.6, 0.0], ["brazier", 7.2, 3.6, 0.0], ["brazier", -5.4, -21.6, 0.0], ["brazier", 5.4, -21.6, 0.0],
	["brazier", -5.4, -70.6, 0.0], ["brazier", 5.4, -70.6, 0.0], ["brazier", -11.0, 33.0, 0.0], ["brazier", 11.0, 33.0, 0.0],
	["brazier", -110.0, 47.0, 0.0], ["brazier", 78.0, 40.0, 0.0], ["brazier", 40.0, -16.0, 0.0], ["brazier", -40.0, -60.0, 0.0],
	["barrels", -45.0, 167.4, 0.0], ["crates", -50.4, 167.4, 0.0], ["barrels", 45.0, 167.4, 0.0], ["crates", 50.4, 167.4, 0.0],
	["spears", -27.0, 18.0, 0.0], ["spears", -21.6, 18.0, 0.0], ["spears", 20.6, 24.0, 0.0], ["spears", 32.6, 24.0, 0.0],
	["barrels", 79.2, 18.0, 0.0], ["crates", 81.6, 20.6, 0.0], ["cart", 50.5, 27.0, 40.0], ["cart", -53.0, 54.5, 120.0],
	["banner", -9.0, 90.0, 0.0], ["banner", 9.0, 90.0, 0.0], ["banner", -7.2, -1.8, 0.0], ["banner", 7.2, -1.8, 0.0],
	["lantern", 151.2, 54.0, 0.0], ["cart", -18.0, 176.4, 10.0],
	["barrels", -100.0, 60.0, 0.0], ["crates", -104.0, 60.0, 0.0], ["barrels", 63.5, 63.6, 0.0], ["spears", 62.0, 76.0, 90.0],
	["barrels", 24.0, -14.0, 0.0], ["crates", -24.0, -76.0, 0.0], ["banner", -48.0, -30.0, 0.0], ["banner", 48.0, -30.0, 0.0],
]

## Cover the fights are built around: [kind, x, z, yaw degrees, length]. "crates": a stack of
## crates and barrels about 2.2 m high (blocks sight); "wagons": a row of wagons; "lowwall":
## a stone wall 1.1 m high (you can't walk over it, bolts fly over it); "screen": a stone
## wall 2.6 m high (blocks sight). A sixth entry says what it has become in the yards: castle_works then builds only the
## solid shape and highcrown_yards.gd draws it.
static var COVER := [
	# The Siege Lines: supply rows that hide the camp's middle from the road.
	["wagons", -30.0, 186.0, 0.0, 14.0, "supply"], ["wagons", 30.0, 140.0, 0.0, 12.0, "arms"], ["crates", -66.0, 126.0, 0.0, 0.0],
	["crates", 64.0, 162.0, 0.0, 0.0], ["crates", -96.0, 150.0, 30.0, 0.0], ["crates", 100.0, 152.0, -20.0, 0.0],
	# The Gate Yard: two screens to break the crossbowmen's sight lines.
	["screen", -8.0, 64.0, 0.0, 5.0], ["screen", 8.0, 70.0, 0.0, 5.0],
	# The Drill Court: low walls and weapon stacks, lanes between them.
	["lowwall", -26.0, 6.0, 0.0, 10.0], ["lowwall", 26.0, 34.0, 0.0, 10.0], ["crates", -32.0, 36.0, 0.0, 0.0],
	["crates", 34.0, 8.0, 0.0, 0.0, "straw targets"], ["wagons", -50.0, 24.0, 90.0, 12.0, "timber"], ["wagons", 50.0, 44.0, 90.0, 12.0, "supply"],
	# The barracks yard and the stables lane.
	["crates", -108.0, 22.0, 0.0, 0.0, "sacks"], ["crates", -100.0, 70.0, 0.0, 0.0], ["lowwall", -104.0, 36.0, 90.0, 12.0],
	["crates", 78.0, 60.0, 0.0, 0.0, "feed"], ["crates", 110.0, 20.0, 0.0, 0.0, "stone"], ["wagons", 74.0, 14.0, 90.0, 10.0, "arms"],
	# The inner ward: the chapel close and the keep yard.
	["lowwall", -44.0, -49.0, 90.0, 10.0],["screen", -22.0, -40.0, 90.0, 8.0], ["screen", 22.0, -56.0, 90.0, 8.0],
	["lowwall", 40.0, -78.0, 0.0, 12.0], ["crates", 26.0, -84.0, 0.0, 0.0, "firewood"], ["crates", -80.0, -60.0, 0.0, 0.0, "infirmary"],
	# Stage 9 (D-005): the Great Hall's grand stair is shut by GreatHallStairGate (-11.5, 24, -28.6, 3.0 wide, x -13..-10) until
	# Aldous dies. The hall is open floor, so stone wings close the foot: a west wing to the hall wall, an east wing, and a jamb
	# wall along the stair's east side for its first 4.4 m (the stair is only 3 m up by then; its west side has the rail).
	["screen", -13.8, -28.6, 0.0, 1.6], ["screen", -9.4, -28.6, 0.0, 1.2], ["screen", -9.3, -30.8, 90.0, 4.4],
]

## Smoke columns: [x, z, y].
static var SMOKE := [
	Vector3(-46, 140.4, SIEGE_Y + 1.0), Vector3(42, 141.2, SIEGE_Y + 1.0), Vector3(-85.4, 168.4, SIEGE_Y + 1.0), Vector3(55.8, 70.2, BAILEY_Y), Vector3(-88, 60, BAILEY_Y),
	Vector3(0, -86.4, 84.0), Vector3(-59.4, -57.6, 40.0),
]

## Graves on the inner ward's west side (the Knights' honoured dead): [x, z].
static var GRAVES := [
	Vector2(-86.4, -36), Vector2(-90, -36), Vector2(-93.6, -36), Vector2(-86.4, -28.8), Vector2(-90, -28.8), Vector2(-93.6, -28.8),
	Vector2(-86.4, -21.6), Vector2(-90, -21.6), Vector2(-93.6, -21.6),
]
static var HOUSES := []
static var BIG := []


# ---- what the scene builder places (tools/make_zone_scenes.gd) -------------------------

## Arrivals and spawn: [x, z] (on the ground), yaw degrees.
## From the Tithelands: on the road at the south edge, just past the village's north gate, facing the castle.
static var ARRIVE_TITHELANDS := [Vector2(0, 176), Vector2(-3, 178), Vector2(3, 178), Vector2(0, 180)]
const ARRIVE_TITHELANDS_YAW := 0.0
static var ARRIVE_MIRE := [Vector2(36, -106.5), Vector2(33.4, -107.5), Vector2(38.6, -107.5), Vector2(36, -108.5)]
## Exits: [name, to zone, arrival, place name, x, z, size].
static var EXITS := [
	["ToTithelands", "tithelands", "from_highcrown", "the Tithelands (the village gate)", 0.0, 185.5, Vector3(16, 5, 4)],  # in front of the south edge wall (z 189)
	["ToSallowMire", "sallow_mire", "from_highcrown", "the Sallow Mire", 36.0, -111.5, Vector3(8, 5, 3)],
]
## Shrines: [node, title, id, x, z, yaw, y (NAN = on the ground)].
static var SHRINES := [
	["SiegeShrine", "Siege Lines Shrine", &"hc_siege", 97.2, 178.2, 230.0, NAN],
	["GateYardShrine", "Gate Yard Shrine", &"hc_gateyard", 10.8, 59.4, 180.0, NAN],
	["StablesShrine", "Stables Shrine", &"hc_stables", 77.4, 50.4, 90.0, NAN],
	["ChapelShrine", "Chapel Shrine", &"hc_chapel", -45.0, -23.4, 90.0, NAN],
	["DepthsShrine", "Vault Shrine", &"hc_vault", -18.0, -21.6, 180.0, DEPTHS_Y],
	# Stage 9: the Keep Shrine (keep K3, clear of both stairwells x -9.8..-7.4 and 7.4..9.8) and the Midden Shrine.
	["KeepShrine", "Keep Shrine", &"hc_keep", 3.0, -86.0, 180.0, 46.0],
	["MiddenShrine", "Midden Shrine", &"hc_midden", -126.0, -14.0, 90.0, NAN],
]
## Boss rooms: [name, center, size, door (outside, where you come back)].
static var BOSS_ROOMS := [
	["GateYardArena", Vector3(0, YARD_Y, 69.3), Vector3(34.2, 16, 28.8), Vector3(0, SIEGE_Y, 93.6)],
	# Stage 9 (D-005): the box spans y 23..40, so a death on the grand stair or a gallery (35) still puts the pile at the door.
	["GreatHallArena", Vector3(0, 31.5, -46.8), Vector3(25.2, 17, 39.6), Vector3(0, INNER_Y, -21.6)],
	["ReliquaryArena", Vector3(0, DEPTHS_Y, -72.9), Vector3(27, 10, 25.2), Vector3(0, DEPTHS_Y, -54.9)],
	# The Hollow Templar: the Crypt Hall south of its fog gate (z -23.5 to -9.5). A death inside leaves the pile north of the gate.
	["CryptArena", Vector3(-68.4, DEPTHS_Y, -16.5), Vector3(14.4, 7, 14.0), Vector3(-68.4, DEPTHS_Y, -26.0)],
]
## Fog gates: [name, boss id, position, width, height, yaw degrees]. Yaw 0: the gate spans x and its -Z side is the arena (turn it to face another way).
static var FOG_GATES := [
	["GateYardFog", &"enemy_hc_odo_vane", Vector3(0, SIEGE_Y, 80.55), 7.0, 6.5, 0.0],
	["GreatHallFog", &"enemy_hc_aldous_grey", Vector3(0, INNER_Y, -26.7), 6.0, 4.2, 0.0],
	["ReliquaryFog", &"enemy_hc_aubrecht", Vector3(0, DEPTHS_Y, -59.6), 4.0, 4.0, 0.0],
	# The Hollow Templar (enemy_hc_vigil_knight) has no fog gate: the crypt's south end is too small to wall off (owner, 2026-12-04).
]
## The Throne Hall's fog (C32; wired in stage 9, with Aldous's move to the throne, as a fog gate on the boss id
## enemy_hc_aldous_grey / the new flag): [name, position, width, height, yaw]. The plan puts it at z -93.6, 1.1 m past the
## top of the C32 stair (z -92.5): the stairwell's rails end at z -92.65, so you could walk round it, and the fog's
## 3 m teleport would drop you inside the keep's north wall (inner face z -95.7). At z -92.3, on the stair's last tread,
## it fills the whole opening (3.0 wide, from the rails' outer faces), the arena is to its north, and the teleport lands
## 0.4 m clear of the wall (north) or on the stair (south). Its base is 0.7 m under the tread.
## D-005 (owner): Aldous stays in the Great Hall, so this fog is NOT built (make_zone_scenes.gd does not read it). It is kept for a
## Throne Hall boss (STAGE_REVIEW option T3): add it to FOG_GATES with that boss's id and a BOSS_ROOMS arena.
static var THRONE_FOG := ["ThroneFog", Vector3(-8.6, 56.3, -92.3), 3.0, 4.2, 0.0]
## Shortcut gates (open by hand from their -Z side, or when the flag turns on): [name, position, width, height, id, flag, yaw degrees]. Yaw turns the gate, so "their -Z side" turns with it.
static var GATE_DOORS := [
	["YardGateDoor", Vector3(0, YARD_Y, 54.0), 6.0, 5.2, &"hc_yard", &"hc_odo_killed", 0.0],
	# C28 (D-005): the Great Hall back door opens when Aldous dies, from nobody's hand (flag only). Stage 9 reverted it.
	["GreatHallBackDoor", Vector3(10.0, INNER_Y, -67.7), 4.0, 4.2, &"hc_hall_back", &"hc_aldous_killed", 0.0],
	# Stage 9 (D-005, option B): the grand stair's foot (C25) and the north door at 35 (C26) stay shut until Aldous dies, so the galleries are not a safe spot in his fight and he cannot be skipped.
	["GreatHallStairGate", Vector3(-11.5, INNER_Y, -28.6), 3.0, 4.2, &"hc_hall_stair", &"hc_aldous_killed", 0.0],
	["GreatHallUpperDoor", Vector3(0.0, 35.0, -67.5), 3.0, 4.2, &"hc_hall_upper", &"hc_aldous_killed", 0.0],
	# C29 the Keep Gate, in the keep's south face (opens from inside, the north side); C35 the Keep East
	# Postern (opens from inside, the west side: yaw 90 turns the -Z side west); C20 the Gorge Tower's
	# bailey door (opens from inside the tower, the east side: yaw -90).
	["KeepGateDoor", Vector3(0.0, INNER_Y, -71.9), 3.0, 4.2, &"hc_keep_gate", &"", 0.0],
	["KeepEastPosternDoor", Vector3(12.6, INNER_Y, -84.5), 3.0, 4.2, &"hc_keep_postern", &"", 90.0],
	["GorgeTowerDoor", Vector3(129.5, BAILEY_Y, 26.0), 2.6, 4.2, &"hc_gorge_door", &"", -90.0],
	["ReliquaryBackDoor", Vector3(0, DEPTHS_Y, -87.66), 3.2, 3.6, &"hc_reliquary", &"hc_aubrecht_killed", 0.0],
	["NorthPosternDoor", Vector3(POSTERN_X, INNER_Y, -102.6), 4.0, 4.4, &"hc_postern", &"hc_aubrecht_killed", 0.0],
	["RuleGateDoor", Vector3(0, 17.33, -5.4), 6.0, 5.2, &"hc_rule_gate", &"", 0.0],
	["SecretDoorExit", Vector3(64.8, BAILEY_Y, -5.4), 2.6, 3.3, &"hc_secret_exit", &"", 0.0],
	# The stables grate (C59, S3): in the shaft's culvert doorway, opened from the WEST, the shaft side (yaw 90
	# turns its -Z side west): you climb down the stables ladder, open it, and the culverts, the Cistern and the Gaol
	# are open from the Stables Shrine. From the culverts it is a shut grate with a ladder behind it. (It used to
	# open from the culvert side, as the older HIGHCROWN_FORTRESS_PLAN.md says; MASTER_PLAN C59 and S3 say west.)
	["StablesGrate", Vector3(95.85, -1.0, 41.4), 3.4, 3.4, &"hc_stables_grate", &"", 90.0],
	# Stage 6. C57 the Midden Grate, in the Crypt Hall's west door (opens from the east, the crypt side); C65 the Cell-Block Gate,
	# in the Gaol's west door (opens from the west, the experiment side; the Gaoler's lever, LEVERS, sets the same flag from the sewer
	# side, so the gate is shut with no flag of its own).
	["MiddenGrate", Vector3(-76.2, DEPTHS_Y, -27.0), 3.2, 4.2, &"hc_midden_grate", &"", -90.0],
	["CellBlockGate", Vector3(42.4, DEPTHS_Y, -12.0), 3.4, 4.2, &"hc_cell_block", &"", 90.0],
	# Stage 4. C16 the East Walk Gate and C17 the North Walk Gate split the inner wall walks into ring South and ring
	# North; C16 opens from the north (ring North), C17 from the east (the keep side: yaw -90 turns -Z east).
	["EastWalkGate", Vector3(100.8, 46.0, -12.0), 2.6, 4.2, &"hc_east_walk_gate", &"", 0.0],
	["NorthWalkGate", Vector3(-20.0, 46.0, -102.6), 2.6, 4.2, &"hc_north_walk_gate", &"", -90.0],
	# C40 the Commandery's west door opens from inside (east); the roof hatch (C39) is the way in.
	["CommanderyDoor", Vector3(27.0, INNER_Y, -21.0), 3.0, 4.2, &"hc_commandery_door", &"", -90.0],
	# C23 the Armoury Tower's ward door, in the west face (the shell's wall centre is x 95.8), opens from the west (the
	# inner ward: yaw 90): the armoury shortcut. C22, the tower's south door, is open.
	["ArmouryTowerDoor", Vector3(95.8, INNER_Y, -8.6), 2.6, 4.2, &"hc_armoury_tower", &"", 90.0],
	# Stage 7, C55: the Scarp Tower's ward door, in the east face (the shell's wall centre is x -95.8), opens from the east
	# (the inner ward: yaw -90 turns -Z east): the west route's shortcut. C53, the west door, is open.
	["ScarpTowerDoor", Vector3(-95.8, INNER_Y, -79.2), 2.6, 4.2, &"hc_scarp_tower", &"", -90.0],
]
## Secret walls (push to open, saved as a world flag): [node name, wall id, position, width, height, yaw degrees].
## Yaw 0 puts the slab across z (a doorway in a north-south run); 90 spans x (a doorway in an
## east-west wall, like the noble wing's south door). Item 0 is the noble wing wall (C46).
static var SECRET_WALLS := [
	["NobleSecretWall", &"hc_noble_secret", Vector3(64.8, INNER_Y, -29.88), 2.6, 3.8, 90.0],
	# Stage 4, C45: the Herald's Strongroom door in the noble wing's east wall (a north-south run: yaw 0); the Noble
	# Tower's strongroom (L2-9) is behind it.
	["HeraldSecretWall", &"hc_herald_secret", Vector3(69.3, INNER_Y, -57.0), 2.6, 4.2, 0.0],
	# Stage 6, C67: the Ossuary Cut's wall, in the gap of Depths West's north wall (yaw 90 spans x).
	["OssuarySecretWall", &"hc_ossuary_secret", Vector3(-43.0, DEPTHS_Y, -29.3), 2.6, 3.4, 90.0],
	# Stage 8, C48: the Censor's Cabinet's wall, in the Upper Archive's timber partition (z -72, spans x; the gap is x -34.2..-31.8).
	["CensorSecretWall", &"hc_censor_secret", Vector3(-33.0, 30.0, -72.0), 2.4, 3.8, 90.0],
]

## Ladders: [name, foot position, height (NAN = up to the ground above it, plus 0.2), top exit (relative to the foot)].
static var LADDERS := [
	["ShaftLadder", Vector3(93.6, -1.0, 39.5), NAN, Vector3(0, NAN, -2.1)],
]

## Still water: [name, centre (the surface), size x z].
## The sewer stands ankle deep (its floors are at -1): one level everywhere the floor is flat, so the
## water only ends where it laps a rising step, or pours away down the Undercroft stair.
const SEWER_WATER_Y := -0.78
static var WATERS := [
	["CulvertWater", Vector3(108.0, SEWER_WATER_Y, 45.0), Vector2(12.6, 10.8)],
	["CulvertAWater", Vector3(125.75, SEWER_WATER_Y, 46.8), Vector2(22.9, 3.6)],      # up to the first step of the mouth stair
	["CulvertBWater", Vector3(98.775, SEWER_WATER_Y, 41.4), Vector2(5.85, 3.4)],
	["StablesShaftWater", Vector3(93.6, SEWER_WATER_Y, 41.4), Vector2(4.5, 4.5)],
	["CulvertCWater", Vector3(104.0, SEWER_WATER_Y, 31.65), Vector2(3.4, 15.9)],
	["CulvertCBendWater", Vector3(96.85, SEWER_WATER_Y, 22.0), Vector2(17.7, 3.4)],
	["CisternWater", Vector3(80.0, SEWER_WATER_Y, 22.0), Vector2(16.0, 14.0)],
	["UndercroftWater", Vector3(80.0, SEWER_WATER_Y, 11.65), Vector2(3.4, 6.7)],      # to the lip of the stair down
]

## Wall walk parapet openings the builder can't find from stairs and bridges: [wall index, t from, t to, side (+1 or -1)].
static var WALK_OPENINGS := []
## Chests: [node, position, loot ("elite" / "named"), title, yaw degrees].
static var CHESTS := [
	["ChestSWTower", Vector3(-130.5, 34.05, 81.0), "elite", "Tower Chest", 0.0],
	["ChestSETower", Vector3(130.5, 34.05, 81.0), "elite", "Tower Chest", 0.0],
	["ChestCliff", Vector3(130.0, BAILEY_Y + 0.05, 12.5), "elite", "Smuggler's Chest", 90.0],
	["ChestCulvert", Vector3(111.6, -0.95, 42.0), "elite", "Sunken Chest", 0.0],
	["ChestRuleWalk", Vector3(-113.4, 44.05, -4.4), "elite", "Watch Chest", 0.0],
	["ChestNobleGallery", Vector3(61.2, 30.05, -55.8), "named", "Noble's Coffer", 0.0],
	["ChestHidden", Vector3(68.6, BAILEY_Y + 0.05, -2.2), "named", "Hidden Coffer", 0.0],
	["ChestVault", Vector3(-18.0, DEPTHS_Y + 0.05, -32.4), "named", "Reliquary Vault", 0.0],
	["ChestGateYard", Vector3(-12.6, YARD_Y + 0.05, 81.0), "elite", "Warden's Strongbox", 0.0],
	["ChestGranaryRoof", Vector3(-126.3, 20.45, 6.0), "elite", "Quartermaster's Box", 0.0],
	# Stage 9 (MASTER_PLAN section 7). Sealed Records moved off the Archive's ground floor north half (the upper floor at 30 now covers
	# z -76..-68, and the old spot (-33, 24, -74) is under it, behind the stair): it stands on the east side of the ground floor.
	["ChestArchive", Vector3(-28.4, INNER_Y + 0.05, -72.6), "named", "Sealed Records", 90.0],
	["ChestCrown", Vector3(2.6, 78.05, -76.0), "named", "Crown Chest", 0.0],
	["ChestGallery", Vector3(11.5, 35.05, -31.5), "elite", "Gallery Chest", 180.0],
	["ChestCommandery", Vector3(33.0, INNER_Y + 0.05, -24.0), "elite", "Commandery Strongbox", 0.0],
	["ChestHerald", Vector3(74.6, INNER_Y + 0.05, -55.0), "named", "Herald's Coffer", 0.0],
	# The Censor's Cabinet: the chest holds the Papers (item_censors_papers, a note item whose flavor text is the letter).
	["ChestCensor", Vector3(-33.0, 30.05, -74.3), "censor", "Censor's Papers", 0.0],
	# The Gaol's end cell: holds the Gaoler's note. The Ossuary: the first knight's casket and plate.
	["ChestGaol", Vector3(57.0, DEPTHS_Y + 0.05, -16.0), "gaol", "Gaol Chest", 0.0],
	["ChestOssuary", Vector3(-40.6, DEPTHS_Y + 0.05, -37.0), "ossuary", "Ossuary Reliquary", 0.0],
	["ChestMidden", Vector3(-127.0, 8.05, -95.0), "elite", "Midden Chest", 0.0],
	["ChestGorgeTower", Vector3(135.0, 34.05, 29.0), "elite", "Gorge Tower Chest", 0.0],
]


## The enemy packs (HIGHCROWN_FORTRESS_PLAN.md, "Encounter design"): [name, x, z, options,
## members [kind, count, dx, dz, member options]]. Each member is its own spawn point (so the
## make-up is fixed). Options: "y" (fixed height: walls, roofs, the depths), "perch" (never
## moves: bows on walls and roofs), "post": "watch" + "yaw" (keeps watch that way: yaw 0 looks
## north, 180 south, 90 west, -90 east), "patrol" (points relative to the pack, walked in a
## loop), "named" + "named_chance" (a tier-2 rare that sometimes replaces the first member),
## "min_players" (only with that many players).
static var PACKS := [
	# 1. The approach: the Siege Lines.
	["RoadPicket", 62.0, 172.0, {"post": "watch", "yaw": -60.0}, [["zealot", 1, 0, 0], ["wk_recruit", 1, 2.5, 1.0]]],
	["Kennels", 86.0, 156.0, {}, [["war_dog", 3, 0, 0]]],
	["CampFire", -54.0, 152.0, {}, [["wk_recruit", 3, 0, 0]]],
	["EngineCrew", -63.0, 170.0, {}, [["wk_recruit", 2, 0, 0], ["zealot", 1, 3.0, 2.0]]],
	["Checkpoint", 0.0, 154.0, {"post": "watch", "yaw": 180.0, "named": "wk_sergeant", "named_chance": 0.15}, [["zealot", 2, 0, -1.0], ["wk_crossbowman", 1, 4.0, 6.0]]],
	["TrenchPatrol", 0.0, 128.0, {"patrol": [Vector2(-48, 0), Vector2(48, 0)]}, [["zealot", 2, 0, 0], ["wk_crossbowman", 1, 0, 2.0]]],
	["BallistaW", -30.6, 126.0, {"y": 7.85, "perch": true, "yaw": 180.0}, [["wk_crossbowman", 1, 0, 0]]],
	["BallistaE", 30.6, 126.0, {"y": 7.85, "perch": true, "yaw": 180.0}, [["wk_crossbowman", 1, 0, 0]]],
	["Bridgehead", 0.0, 104.0, {"post": "watch", "yaw": 180.0, "named": "wk_templar", "named_chance": 0.12}, [["zealot", 3, 0, 0]]],
	# Bandits on the Gorge Path, getting ready to slip into the castle by the sewer: a crouched
	# huddle, a lookout watching back up the path (south), and a scout creeping toward the mouth.
	["GorgeSneaks", 152.2, 74.0, {"post": "sneak"}, [["bandit_sword", 2, 0, 0], ["bandit_pick", 1, -1.2, 2.2]]],
	["GorgeLookout", 152.8, 82.0, {"post": "sneak_watch", "yaw": 180.0}, [["bandit_lookout", 1, 0, 0]]],
	["GorgeScout", 151.4, 63.0, {"post": "sneak", "patrol": [Vector2(0, -6), Vector2(0.8, 5)]}, [["bandit_sword", 1, 0, 0]]],
	# 2. The outer walls and the Gate Yard.
	["WallBowW", -45.0, 84.6, {"y": 34.0, "perch": true, "yaw": 180.0}, [["wk_crossbowman", 1, 0, 0]]],
	["WallBowE", 45.0, 84.6, {"y": 34.0, "perch": true, "yaw": 180.0}, [["wk_crossbowman", 1, 0, 0]]],
	["GateBows", 0.0, 84.6, {"y": 38.0, "perch": true, "yaw": 180.0}, [["wk_crossbowman", 1, -6.9, 0], ["wk_crossbowman", 1, 6.9, 0]]],
	["Warden", 0.0, 65.0, {"y": YARD_Y}, [["hc_odo_vane", 1, 0, 0]]],
	["YardBows", 0.0, 70.0, {"y": 20.0, "perch": true}, [["wk_crossbowman", 1, -18.0, 0, {"yaw": -90.0}], ["wk_crossbowman", 1, 18.0, 0, {"yaw": 90.0}]]],
	# 3a. The Cliff Path, and 3b. the Culverts (the two ways round the Great Gate).
	["CliffBows", 135.0, 60.0, {"y": 34.0, "perch": true, "yaw": -90.0}, [["wk_crossbowman", 1, 0, 0], ["wk_crossbowman", 1, 0, -26.0]]],
	["BreachGuard", 127.0, 11.0, {"post": "watch", "yaw": -90.0, "named": "wk_templar", "named_chance": 0.15}, [["zealot", 2, 0, 0]]],
	["CulvertLurkers", 126.0, 46.8, {"y": -1.0, "radius": 0.9}, [["bleacher", 2, 0, 0]]],
	["CulvertChamber", 108.0, 45.0, {"y": -1.0}, [["drowned", 2, 0, 0]]],
	# 4. The Outer Bailey: the ramp checkpoint, the Drill Court, the barracks quarter, the stables.
	["RampCheckpoint", 0.0, 36.0, {"post": "watch", "yaw": 180.0, "named": "wk_sergeant", "named_chance": 0.15}, [["zealot", 2, 0, 0], ["wk_crossbowman", 1, 0, -6.0]]],
	["DrillSquadW", -14.0, 16.0, {}, [["wk_recruit", 3, 0, 0], ["zealot", 1, 0, -3.0]]],
	["DrillSquadE", 15.0, 26.0, {}, [["zealot", 2, 0, 0], ["wk_cleanser", 1, 2.0, -2.0]]],
	["CourtRinger", 0.0, 6.0, {}, [["wk_bellringer", 1, 0, 0]]],
	["CourtExtra", -30.0, 28.0, {"min_players": 4}, [["zealot", 2, 0, 0]]],
	["RuleGateGuard", 0.0, 1.0, {"post": "watch", "yaw": 180.0}, [["zealot", 2, 0, 0]]],
	["RuleStairGuard", -41.0, 3.0, {"post": "watch", "yaw": -90.0}, [["zealot", 2, 0, 0], ["wk_crossbowman", 1, -4.0, -0.5]]],
	["RuleWalkBows", 0.0, -5.4, {"y": 44.0, "perch": true, "yaw": 180.0}, [["wk_crossbowman", 1, -22.0, 0], ["wk_crossbowman", 1, 22.0, 0], ["wk_crossbowman", 1, -98.0, 0]]],
	["BarracksSleepers", -126.3, 38.0, {}, [["wk_recruit", 3, 0, 0], ["wk_crossbowman", 1, 2.0, 8.0]]],
	["BarracksPatrol", -108.0, 45.0, {"patrol": [Vector2(0, 20), Vector2(0, -20)]}, [["zealot", 2, 0, 0], ["wk_crossbowman", 1, 0, 2.0]]],
	["RoofWatch", -126.0, 48.0, {"y": 20.4, "perch": true, "yaw": -90.0}, [["wk_crossbowman", 1, 0, 0]]],
	["GranaryRoof", -126.3, 11.0, {"y": 20.4, "perch": true, "yaw": 180.0}, [["wk_crossbowman", 1, 0, 0]]],
	["MessHall", -88.0, 52.0, {"radius": 0.7}, [["wk_recruit", 2, 0, 0], ["wk_acolyte", 1, -5.0, 0]]],  # the acolyte off the table
	["WestWalk", -135.0, 32.0, {"y": 34.0}, [["zealot", 1, 0, 0], ["wk_crossbowman", 1, 0, -6.0, {"perch": true, "yaw": 180.0}]]],
	["Stables", 86.5, 34.0, {}, [["war_dog", 2, 0, 0], ["wk_recruit", 1, 2.0, 2.0]]],
	["KennelYard", 101.0, 70.0, {"radius": 1.5}, [["war_dog", 3, 0, 0]]],
	["Smithy", 55.8, 70.2, {}, [["wk_recruit", 2, 0, 0], ["wk_cleanser", 1, 2.0, 0]]],
	# In the open strip by the west door, not between the two long tables (he used to stand in the
	# 1.9 m gap between them, where you could hit him across a table he couldn't get over).
	["Armoury", 83.9, 5.4, {"post": "watch", "yaw": 90.0}, [["wk_executioner", 1, 0, 0], ["zealot", 2, 0, 3.6]]],
	["EastWalkBow", 135.0, 50.0, {"y": 34.0, "perch": true, "yaw": 90.0}, [["wk_crossbowman", 1, 0, 0]]],
	["SouthWalkGuard", -60.0, 84.6, {"y": 34.0, "min_players": 3, "post": "watch", "yaw": 180.0}, [["zealot", 2, 0, 0]]],
	# 5. The Inner Castle.
	["StairFoot", -51.0, -12.0, {"post": "watch", "yaw": 90.0}, [["zealot", 2, 0, 0]]],
	["InnerGate", 0.0, -15.0, {"post": "watch", "yaw": 180.0}, [["zealot", 2, 0, 0], ["wk_crossbowman", 1, 0, -5.0]]],
	["HallPatrol", 0.0, -46.8, {"patrol": [Vector2(-19, 21), Vector2(-19, -26), Vector2(19, -26), Vector2(19, 21)]}, [["zealot", 2, -19.0, 21.0], ["wk_crossbowman", 1, -19.0, 23.0]]],
	["Graves", -90.0, -28.8, {"named": "sir_gaspard", "named_chance": 0.1}, [["zealot", 2, 0, 0], ["wk_cleanser", 1, 2.0, 2.0]]],
	["ChapelClose", -40.0, -42.0, {"named": "wk_inquisitor", "named_chance": 0.12}, [["wk_acolyte", 2, 0, 0], ["zealot", 1, 2.0, 2.0]]],
	["ChapelNave", -59.4, -36.0, {}, [["wk_acolyte", 2, 0, 0], ["wk_cleanser", 1, 0, -2.0]]],
	["Commandery", 29.8, -21.0, {}, [["zealot", 2, 0, 0], ["wk_crossbowman", 1, 0, -3.0]]],  # by the door, not between the tables
	["Aldous", 0.0, -54.0, {"y": INNER_Y}, [["hc_aldous_grey", 1, 0, 0]]],
	["NobleHall", 61.2, -38.0, {}, [["wk_acolyte", 2, 0, 0], ["zealot", 1, 0, 3.0]]],
	# The east ward (between the Great Hall and the noble wing, up to the postern): an L-shaped
	# patrol, and a squad resting by the keep's east side, so this side is not a free run.
	["EastWardPatrol", 40.0, -30.0, {"patrol": [Vector2(0, 0), Vector2(0, -26), Vector2(-12, -26)]}, [["zealot", 1, 0, 0], ["wk_cleanser", 1, 0, 2.0]]],
	["WellCourt", 44.0, -72.0, {"named": "wk_executioner", "named_chance": 0.12}, [["wk_recruit", 2, 0, 0], ["wk_crossbowman", 1, 3.0, -2.0]]],
	["NobleGallery", 61.2, -52.0, {"y": 30.0, "perch": true, "yaw": 180.0}, [["wk_crossbowman", 1, 0, 0]]],
	["GuardQuarters", -57.6, -84.6, {}, [["wk_recruit", 3, 0, 0], ["wk_crossbowman", 1, 4.0, 2.0]]],
	["Archive", -33.0, -66.0, {"named": "wk_inquisitor", "named_chance": 0.2}, [["wk_acolyte", 2, 0, 0], ["wk_cleanser", 1, 0, 3.0]]],
	["Postern", 36.0, -94.0, {"post": "watch", "yaw": 0.0, "named": "wk_templar", "named_chance": 0.12}, [["zealot", 2, 0, 0], ["wk_crossbowman", 1, 0, 4.0]]],
	["InnerBows", 0.0, -36.0, {"y": 46.0, "perch": true}, [["wk_crossbowman", 1, -100.8, 0, {"yaw": -90.0}], ["wk_crossbowman", 1, 100.8, 0, {"yaw": 90.0}]]],
	# 6. The crypts and the Forbidden Depths.
	["CryptLanding", -64.0, -74.0, {"y": 9.0}, [["wk_acolyte", 1, 0, 0], ["zealot", 1, -3.0, 0]]],
	["Crypt", -68.4, -30.0, {"y": DEPTHS_Y}, [["drowned", 2, 0, 0], ["wk_cleanser", 1, 0, 4.0]]],
	["VaultWarden", -45.0, -27.0, {"y": DEPTHS_Y, "post": "watch", "yaw": 90.0}, [["wk_executioner", 1, 0, 0], ["zealot", 1, -4.0, 0]]],
	["Experiments", 23.4, -32.0, {"y": DEPTHS_Y, "named": "wk_executioner", "named_chance": 0.12}, [["drowned", 3, 0, 0], ["wk_cleanser", 1, 3.0, -3.0]]],
	["ExperimentsBack", 28.0, -43.0, {"y": DEPTHS_Y, "radius": 0.7}, [["wk_acolyte", 2, 0, 0]]],
	["ReliquaryGuard", 12.0, -54.0, {"y": DEPTHS_Y, "post": "watch", "yaw": -90.0, "named": "wk_inquisitor", "named_chance": 0.2}, [["zealot", 2, 0, 0]]],
	["Aubrecht", 0.0, -78.0, {"y": DEPTHS_Y}, [["hc_aubrecht", 1, 0, 0]]],
	["VigilKnight", -68.4, -15.5, {"y": DEPTHS_Y}, [["hc_vigil_knight", 1, 0, 0]]],
	# 7. Stage 9 (MASTER_PLAN section 6, with STAGE_REVIEW 3.5's corrected spots; D-005: no GreatHallMuster, no GalleryBows,
	# Aldous stays in the Great Hall). No navmesh: each pack stands on its own floor and its sight needs a clear line,
	# so a floor or wall between you and a pack keeps it idle. Perched bows never move.
	["KeepGuardroom", 0.0, -84.0, {"y": INNER_Y, "post": "watch", "yaw": 180.0}, [["zealot", 2, 0, 0], ["wk_crossbowman", 1, 0, -3.5]]],
	["KnightsQuarters", 0.0, -84.0, {"y": 35.0, "post": "watch", "yaw": 180.0, "named": "wk_sergeant", "named_chance": 0.15}, [["wk_templar", 1, 0, 0], ["zealot", 2, 0, 3.0]]],
	# The Throne Hall (K4), T1 (STAGE_REVIEW 3.5): the Throne Guard, no fog and no boss bar. THRONE_FOG is kept in this file, unused, for a boss.
	["ThroneGuard", 0.0, -86.0, {"y": 57.0, "post": "watch", "yaw": 180.0}, [["wk_templar", 1, 0, 0], ["wk_inquisitor", 1, -4.0, -2.0], ["wk_executioner", 1, 4.0, -2.0], ["zealot", 2, 0, 4.0]]],
	["NorthWalkGuard", 40.0, -102.6, {"y": 46.0, "post": "watch", "yaw": 90.0, "named": "wk_templar", "named_chance": 0.15}, [["zealot", 1, 0, 0], ["wk_crossbowman", 1, 5.0, 0, {"perch": true}], ["wk_crossbowman", 1, 9.0, 0, {"perch": true}]]],
	["EastWalkPatrol", 100.8, -18.0, {"y": 46.0, "patrol": [Vector2(0, 0), Vector2(0, -28)]}, [["zealot", 2, 0, 0]]],
	["SkyBridgeBow", 97.0, -50.0, {"y": 46.0, "perch": true, "yaw": 90.0}, [["wk_crossbowman", 1, 0, 0]]],
	["NobleRoof", 61.0, -40.0, {"y": 36.4, "post": "watch", "yaw": 180.0}, [["zealot", 1, 0, 0], ["wk_crossbowman", 1, 0, -3.0, {"perch": true}]]],
	["ArmouryTower", 102.2, -2.9, {"y": BAILEY_Y}, [["wk_acolyte", 1, 0, 0]]],
	["ScarpBows", -100.8, -30.0, {"y": 46.0, "perch": true, "yaw": 90.0}, [["wk_crossbowman", 1, 0, 0], ["wk_crossbowman", 1, 0, -34.0]]],
	["WestfootWatch", -135.0, 50.0, {"y": 34.0, "perch": true, "yaw": 90.0}, [["wk_crossbowman", 1, 0, 0]]],
	["WestfootDogs", -144.0, 6.0, {}, [["war_dog", 2, 0, 0]]],
	["MiddenScavengers", -118.0, -50.0, {}, [["bleacher", 2, 0, 0], ["war_dog", 2, 3.0, 3.0]]],
	["ScarpTower", -97.4, -79.2, {"y": INNER_Y}, [["zealot", 1, 0, 0]]],
	["CulvertCLurker", 104.0, 30.0, {"y": -1.0}, [["bleacher", 1, 0, 0]]],
	["Cistern", 80.0, 22.0, {"y": -1.0}, [["drowned", 3, 0, 0]]],
	# The Gaolers: the Gaoler (a plain Executioner, a fixed elite; see the report) and an acolyte by the lever; the cell block; two drowned
	# prisoners in the open cells (the north row's second cell and the south row's first), standing watch (no wake trigger exists yet).
	["GaolersRoom", 52.0, -23.5, {"y": DEPTHS_Y, "post": "watch", "yaw": 180.0}, [["wk_executioner", 1, 0, 0], ["wk_acolyte", 1, 1.5, 2.0]]],
	["GaolBlock", 52.0, -12.0, {"y": DEPTHS_Y}, [["wk_acolyte", 2, 0, 0], ["wk_cleanser", 1, 3.0, 0]]],
	["GaolPrisoners", 48.8, -16.8, {"y": DEPTHS_Y, "post": "watch", "yaw": 180.0}, [["drowned", 1, 0, 0], ["drowned", 1, 1.4, 9.4]]],
	["ProcessionAcolyte", 21.8, -61.0, {"y": DEPTHS_Y, "post": "watch", "yaw": 180.0}, [["wk_acolyte", 1, 0, 0]]],
]

## Levers (stage 6, K11): [node, position, yaw degrees (the lever faces local +Z), the world flag it sets, prompt].
## The Gaoler's lever opens the Cell-Block Gate (C65) from the sewer side: it sets the gate's own flag.
static var LEVERS := [
	["GaolersLever", Vector3(55.75, DEPTHS_Y, -24.0), -90.0, &"opened_hc_cell_block", "Pull the Gaoler's lever"],
]
