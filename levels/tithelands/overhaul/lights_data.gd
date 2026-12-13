class_name TitheLightsData
extends RefCounted
## Data for OverhaulLights (Stage 2: spawn area, shrine, green).
## LIGHTS entries: [asset, x, z, turn_deg, lift, opts]
##   asset prefixes: "props:", "outpost:", "hideout:" or a full res:// path.
##   opts: night (bool: burns only at night, fades with DayNight), energy (cap for every light
##   in the instance), range (cap), solid (keep collision, default false), shadow (default false).
## OMNIS entries: ["omni", x, y_above_ground, z, color, energy, range, opts]  (same opts)
## Lamps stay redder and dimmer than the amber shrine flame (energy 3.5, range 12).

const LIGHTS := [
	# L1: lantern post at the mouth of Mill Lane, under the oak's edge (arm points east to the road).
	["props:lighting/LT04_lantern_post", -8.0, 106.5, 0.0, 0.0, {"night": true, "energy": 1.2, "range": 7.0, "solid": true}],
	# L2: lantern post at the mouth of East Lane (arm points west to the road).
	["props:lighting/LT04_lantern_post", 9.0, 110.5, 180.0, 0.0, {"night": true, "energy": 1.2, "range": 7.0, "solid": true}],
	# L3: shrine candles on the ring NE of the shrine (4.4 m out, K4 needs 3), seen from the spawn; burn day and night.
	["props:lighting/LT07_shrine_candles", -12.4, 116.6, 0.0, 0.0, {"energy": 0.6, "range": 4.0}],
	# L4: alehouse wall lantern, NE face of VillageW (-24, 96), outward normal toward (0.78, 0.63).
	["outpost:vfx/FX04_wall_mounted_lantern", -20.5, 98.9, 51.0, 2.5, {"night": true, "dusk": true, "energy": 1.0, "range": 6.0}],
	# L5: the alehouse cooking fire in the side yard; burns always.
	["outpost:vfx/FX09_campfire", -30.9, 99.4, 0.0, 0.0, {"energy": 1.5, "range": 6.0}],
	# L7: breadcrumb lantern posts up the road north.
	["props:lighting/LT04_lantern_post", 13.4, 86.0, 180.0, 0.0, {"night": true, "energy": 1.2, "range": 7.0, "solid": true}],
	["props:lighting/LT04_lantern_post", -10.5, 16.7, 0.0, 0.0, {"night": true, "energy": 1.2, "range": 7.0, "solid": true}],
	# L9 (round 3): one more post on the west verge, 9+ m from the road centre line (KeepOut K2/K3 pass, the east
	# side is the road itself) and outside the intro corridor (x -3..+3); arm toward the road, lantern at about x -3.5.
	# At z 85-90 a bush row hides it, so it stands at z 80. Not solid, unshadowed.
	["props:lighting/LT04_lantern_post", -4.6, 80.0, 0.0, 0.0, {"night": true, "energy": 1.2, "range": 7.0}],
	# Round 5 (item D), beyond the village, dimmer than the village lamps (energy 0.9, range 6), none solid, none shadowed.
	# R5-1: Mill Lane's approach to the weir crossing, east verge about 4 m off the lane centre (x about -89.3 at z -0.5);
	# the crossing itself runs from about (-91, -4) to (-94, -10), 6+ m away. Arm points west to the lane.
	["props:lighting/LT04_lantern_post", -85.2, -0.5, 180.0, 0.0, {"night": true, "energy": 0.9, "range": 6.0}],
	# R5-2: a lamp left burning at the broken bridge's south end, east verge (the bridge guards' post).
	["props:lighting/LT04_lantern_post", 3.6, 11.0, 180.0, 0.0, {"night": true, "energy": 0.9, "range": 6.0}],
	# R6-B: the matching lamp at the north end, west verge (mirror of R5-2: arm points east to the road), so two lights
	# frame the broken gap. Same energy, range and culling as R5-2; plain lantern. Fixed coordinates, not tied to the bridge node.
	["props:lighting/LT04_lantern_post", -6.0, -10.0, 0.0, 0.0, {"night": true, "energy": 0.9, "range": 6.0}],
]

# ["omni", x, y_above_ground, z, color, energy, range, opts]; opts.flicker adds the fire flicker.
const OMNIS := [
	# L6: coal glow over the smithy's BS12_coal_pile.
	["omni", 24.8, 0.45, 98.1, Color(1.0, 0.4, 0.15), 0.6, 3.0, {"flicker": true}],
	# L8: embers in the scorch at the raiders' camp edge.
	["omni", 54.0, 0.4, 136.0, Color(1.0, 0.3, 0.1), 0.4, 2.5, {"flicker": true}],
	# L10 (round 3): the cold Camp Hearth's embers, a little stronger than the shrine's own 0.25.
	["omni", 40.0, 0.55, 128.0, Color(1.0, 0.32, 0.1), 1.1, 4.2, {"flicker": true, "night": true, "dusk": true}],
	# R5-4: firelight in the doorway of the raider-held mill (door on the east face at x -100.5, z 3.5; it matches the
	# distant doorway glow card). Low, redder and dimmer than the shrine flame.
	["omni", -98.1, 1.7, 4.64, Color(1.0, 0.4, 0.14), 0.9, 6.0, {"flicker": true, "night": true, "dusk": true}],
]

## Subtractive fog "clearings": [cx, cz, size_x, height, size_z, density(negative), albedo].
## They thin the global volumetric fog locally so near objects separate from the far haze.
const CLEARINGS := [
	# The green and the first 40 m north of the spawn (-2.8, 120.4).
	# Round 2: shrunk from 50 x 8 x 56 m (QA: ~0.5 ms) to roughly a third of the volume.
	[-3.0, 105.0, 30.0, 5.0, 42.0, -0.021],
]

## R6 A11 sightline corridors: [x0, z0, x1, z1, width, height, density(negative)]. Long thin boxes of negative fog from the broken
## bridge toward the mill wheel and the tithe barn so their silhouettes read; they only thin, never brighten, the murk
## (density stays well under the global 0.027). Volumetric fog reaches 64 m only, so the mill leg stops at 66 m.
## Fixed world coordinates (bridge at (0, 2), barn at (24, -50), mill wheel near (-100, -1)).
const CORRIDORS := [
	[-4.0, 1.0, -68.0, -0.6, 9.0, 7.0, -0.016],   # bridge -> mill wheel (west)
	[2.0, -6.0, 22.0, -46.0, 9.0, 7.0, -0.016],   # bridge -> tithe barn (north-north-east)
]

## Light pools (emission-only decals, night only), see materials/light_pools.gd.
## Ground entries: ["ground", x, z, diameter, kind]   kind: lamp, window, fire
## Wall entries:   ["wall", x, y_above_ground, z, normal_deg (outward, 0 = +x, 90 = +z), width, height, kind]
## Fire kinds flicker. Window pools are found at run time (WINDOW_HOUSES).
const POOLS := [
	["ground", -8.0, 106.5, 6.5, "lamp"],    # L1 lantern post, Mill Lane mouth
	["ground", 9.0, 110.5, 6.5, "lamp"],     # L2 lantern post, East Lane mouth
	["ground", 13.4, 86.0, 6.5, "lamp"],     # L7 lantern post, road north
	["ground", -10.5, 16.7, 6.5, "lamp"],     # L7 second post
	["ground", -19.3, 99.9, 5.0, "lamp"],    # L4 alehouse lantern, ground below it
	["wall", -20.6, 2.3, 98.9, 51.0, 3.6, 3.0, "lamp"],  # L4 on the alehouse wall
	["ground", -30.9, 99.4, 6.0, "fire"],    # L5 cooking fire (moved with the fire, round 6)
	["ground", 24.8, 98.1, 4.5, "fire"],     # L6 smithy coal glow
	["ground", 46.0, 125.4, 5.5, "lamp"],    # camp lean-to lantern
	["ground", -3.7, 80.0, 6.5, "lamp"],     # L9 lantern post, road verge
	["ground", 40.0, 128.0, 4.4, "fire"],    # L10 camp hearth embers
	["ground", -85.4, -0.5, 5.5, "lamp"],    # R5-1 lantern post at the weir approach
	["ground", 3.9, 11.0, 5.5, "lamp"],      # R5-2 lantern post at the bridge
	["ground", -6.3, -10.0, 5.5, "lamp"],    # R6-B lantern post at the bridge's north end
	["ground", -97.6, 4.64, 3.8, "fire"],     # R5-4 mill doorway firelight on the yard
	["ground", 29.0, -33.0, 5.5, "fire"],    # R5-5 the ford camp fire's glow on the ground
]

## Cottages whose lit windows get a pool on the ground outside: [x, z]. At most WINDOW_MAX each.
## Farm1 (-46, 84) is fled: no window pool, it stays dark.
const WINDOW_HOUSES := [[-24.0, 96.0], [18.0, 98.0], [-20.0, 124.0], [-36.0, 121.0]]
const WINDOW_MAX := 2


## Round 2 item 4 (world-designer 6.3). Positions are read at run time from the built zone, never
## copied: ["outpost", scene file name] = a building instanced under the Outpost node,
## ["place", node name] = a child of Places.
## Chimney smoke from the White Knights Outpost cottages and inn (none anywhere else: the village and
## the camps already smoke). The column starts at the building's own Smoke node if it has one,
## else at the top of its roof.
const DISTANT_SMOKE := [
	["outpost", "B08_medium_cottage"],
	["outpost", "B07_small_cottage"],
	["outpost", "B01_roadside_inn"],
]

## Distant warm lights at night: [source, name, kind, size_m]. kind "window" = steady lit pane on the
## south face; "fire" = low flickering firelight in a doorway (raider-held barn and mill: no home windows).
## Colours stay redder and dimmer than the shrine flame.
const DISTANT_LIGHTS := [
	["outpost", "B08_medium_cottage", "window", 2.6],
	["outpost", "B07_small_cottage", "window", 2.6],
	["outpost", "B01_roadside_inn", "window", 3.4],
	["place", "TitheBarn", "fire", 2.4],
	["place", "Mill", "fire", 2.4],
]
const DISTANT_WINDOW_COLOR := Color(0.55, 0.26, 0.09)
const DISTANT_FIRE_COLOR := Color(0.6, 0.18, 0.05)

## Round 3 (T6): lived-in cottages whose baked chimney `Smoke` is hidden and replaced by thin smoke.
## Names are children of Places. Farm1 is fled (cold), HamletCottage has none.
const CHIMNEY_HOUSES := ["VillageW", "VillageE", "VillageS", "Farm2"]
## The cold Camp Hearth wisp, world x, z (y is read from the ground).
const CAMP_WISP := Vector2(40.0, 128.0)

## Round 4 (audit item 2): by day the village is black silhouettes. Two small, shadowless, warm helps:
## 1. WINDOW_DAY: the existing WindowLights lamps within 9 m of an occupied cottage (WINDOW_HOUSES; Farm1 is
##    not in it) glow at this fraction of their night energy by day (no new lights).
const WINDOW_DAY := 0.3
## 2. DAY_FILL: [x, y_above_ground, z, color, energy, range]: ONE low omni over the green and the alehouse yard,
##    no shadow, fades out with the night. Range 34 reaches the alehouse (-24, 96) and VillageS (-20, 124).
const DAY_FILL := [-14.0, 9.0, 110.0, Color(1.0, 0.78, 0.55), 0.45, 26.0]
