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
	["outpost:vfx/FX04_wall_mounted_lantern", -21.5, 98.5, 51.0, 2.1, {"night": true, "energy": 1.0, "range": 6.0}],
	# L5: the alehouse cooking fire in the side yard; burns always.
	["outpost:vfx/FX09_campfire", -30.0, 99.0, 0.0, 0.0, {"energy": 1.5, "range": 6.0}],
	# L7: breadcrumb lantern posts up the road north.
	["props:lighting/LT04_lantern_post", 13.4, 86.0, 180.0, 0.0, {"night": true, "energy": 1.2, "range": 7.0, "solid": true}],
	["props:lighting/LT04_lantern_post", -8.8, 19.0, 0.0, 0.0, {"night": true, "energy": 1.2, "range": 7.0, "solid": true}],
]

# ["omni", x, y_above_ground, z, color, energy, range, opts]; opts.flicker adds the fire flicker.
const OMNIS := [
	# L6: coal glow over the smithy's BS12_coal_pile.
	["omni", 23.7, 0.45, 98.8, Color(1.0, 0.4, 0.15), 0.6, 3.0, {"flicker": true}],
	# L8: embers in the scorch at the raiders' camp edge.
	["omni", 54.0, 0.4, 136.0, Color(1.0, 0.3, 0.1), 0.4, 2.5, {"flicker": true}],
]

## Subtractive fog "clearings": [cx, cz, size_x, height, size_z, density(negative), albedo].
## They thin the global volumetric fog locally so near objects separate from the far haze.
const CLEARINGS := [
	# The green and the first 40 m north of the spawn (-2.8, 120.4).
	[-4.0, 98.0, 50.0, 8.0, 56.0, -0.021],
]
