extends RefCounted
## Stage 3 data: the road and the village (PLAN 3.1, clusters R1-R8, with bigger pieces). Nothing here is
## new lore: a working road gone rank, houses that each keep their own trade, a fled cart, a burned hamlet.
## Shapes: see overhaul_dressing.gd (groups / debris / puddles / decals) and ground_ribbons.gd (ribbons).
## Everything is non-solid unless marked: the walk sweeps and the raid march must stay clean.

const P := "outpost:props/"
const ST := "outpost:stable/"
const CO := "outpost:cottages/"
const BS := "outpost:blacksmith/"
const CR := "outpost:carpenter/"
const DEAD := "res://levels/tithelands/overhaul/"
## The five cottages: [centre x, centre z, front x, front z] (front = the way the door faces; the door is 3.4 m out).
const DOORS := [[-24.5, 96.2, 0.777, 0.629], [18.4, 98.2, -0.819, 0.574], [-19.9, 124.5, 0.799, -0.602], [-46.3, 83.6, -0.309, 0.951], [-36.4, 121.2, 0.0, -1.0]]


static func ribbons() -> Array:
	return [
		# The Tithe Road: wheel ruts, mud, scuffed verges and the wet ditch strip, from the bridge's north bank to the village.
		["road", 0, 2.75, 5.2, 1, -30.0, 30.0, 18.0, 178.0],
		# Mill Lane to the burned hamlet's street, East Lane to the camp and on.
		["road", 1, 2.0, 3.8, 0, -78.0, -7.5, 60.0, 125.0],
		["road", 2, 2.0, 3.8, 0, 7.5, 72.0, 90.0, 125.0],
		# Footpaths from every door to the nearest lane or the green: [points], trodden width.
		["path", [Vector2(-21.4, 98.2), Vector2(-20.4, 102.2), Vector2(-20.2, 106.0)], 1.5],                                        # alehouse
		["path", [Vector2(15.3, 99.9), Vector2(14.2, 105.0), Vector2(13.4, 110.0), Vector2(13.0, 113.6)], 1.5],                  # smithy cottage
		["path", [Vector2(-17.4, 122.0), Vector2(-12.0, 122.3), Vector2(-6.0, 123.0), Vector2(-2.0, 123.6)], 1.4],              # harvest cottage
		["path", [Vector2(-47.0, 87.2), Vector2(-46.4, 93.0), Vector2(-45.2, 99.0)], 1.5],                                         # Farmstead A
		["path", [Vector2(-36.0, 117.7), Vector2(-35.0, 111.0), Vector2(-33.4, 105.0)], 1.5],                                       # Farmstead B
		["path", [Vector2(-46.0, 87.5), Vector2(-50.0, 80.0), Vector2(-51.5, 77.0)], 1.2],                                          # Farm A to its pen
	]


static func groups() -> Array:
	var items: Array = []
	# ---- R2 The fled cart: someone left their goods and ran (the cart and a broken barrel already stand here).
	items.append([P + "DT03_empty_sack", -11.2, 31.0, 40.0, 0.0])
	items.append(["outpost:market/MK07_vegetable_basket", -12.4, 33.6, 10.0, 0.0, {"tilt": Vector3(100.0, 0.0, 0.0)}])
	items.append([P + "DT12_scattered_firewood", -9.5, 31.0, 110.0, 0.0])
	items.append([P + "DT10_broken_wagon_wheel", -13.0, 30.5, 20.0, 0.0])
	items.append(["outpost:market/MK06_fruit_basket", -7.2, 29.8, 100.0, 0.0, {"tilt": Vector3(95.0, 0.0, 0.0)}])
	# ---- R3 A cart left at the roadside after losing a wheel, a split-rail fence behind it with gaps.
	items.append([P + "DT10_broken_wagon_wheel", 14.2, 68.4, 30.0, 0.0])
	items.append([CR + "CR12_cart_wheels", 17.0, 66.8, 65.0, 0.0, {"tilt": Vector3(0.0, 0.0, 78.0)}])
	# (the split-rail fence is in fences() below)
	# ---- Big readable pieces along the north road: hay at the east milestone, a woodstore and a stranded wain on the west.
	items.append([ST + "ST04_rectangular_hay_bales", 15.5, 88.5, 20.0, 0.0, {"scale": 1.5}])
	items.append([ST + "ST04_rectangular_hay_bales", 18.2, 90.3, -35.0, 0.0, {"scale": 1.5}])
	items.append([ST + "ST04_rectangular_hay_bales", 16.6, 89.2, 8.0, 1.5, {"scale": 1.4}])
	items.append([ST + "ST05_loose_hay_piles", 13.6, 91.6, 80.0, 0.0, {"scale": 1.5}])
	items.append([BS + "BS13_firewood_stack", -12.4, 83.6, 95.0, 0.0, {"scale": 2.2, "solid": true}])
	items.append([BS + "BS13_firewood_stack", -12.1, 80.6, 85.0, 0.0, {"scale": 1.8}])
	items.append([CR + "CR08_cut_logs", -14.6, 86.4, 60.0, 0.0, {"scale": 1.0}])
	items.append([CR + "CR11_wooden_cart", -16.6, 73.4, 25.0, 0.0, {"tilt": Vector3(0.0, 0.0, 14.0)}])
	items.append([P + "DT10_broken_wagon_wheel", -14.3, 76.6, 70.0, 0.0])
	# ---- Dead trees: tall bare silhouettes that read through the fog and break the long line of grass.
	items.append([DEAD + "dead_tree_a.res", 11.6, 92.6, 40.0, -0.1, {"scale": 1.1}])
	items.append([DEAD + "dead_tree_b.res", -9.6, 90.4, 200.0, -0.1, {"scale": 1.15}])
	items.append([DEAD + "dead_tree_c.res", -18.6, 113.6, 120.0, -0.1, {"scale": 1.1}])
	items.append([DEAD + "dead_tree_a.res", 21.5, 82.0, 260.0, -0.1, {"scale": 1.2}])
	items.append([DEAD + "dead_tree_c.res", -58.0, 78.0, 10.0, -0.1, {"scale": 1.0}])
	# ---- Each house keeps its own trade.
	# Alehouse (VillageW): barrels and crates at the side, a hanging herb bundle's worth of crates.
	items.append(["outpost:market/MK08_grain_sacks", -29.0, 90.4, 20.0, 0.0])
	items.append(["outpost:inn/IN13_firewood_basket", -31.0, 91.4, -15.0, 0.0])
	# Smithy cottage (VillageE): hay for the horses it shoes, the farrier's box.
	items.append([ST + "ST04_rectangular_hay_bales", 24.4, 91.2, 40.0, 0.0])
	# Harvest cottage (VillageS): a woodpile against its back wall and a trough.
	items.append([BS + "BS13_firewood_stack", -24.6, 127.6, 37.0, 0.0, {"scale": 1.4}])
	items.append([ST + "ST07_wooden_feeding_trough", -23.0, 119.2, 30.0, 0.0])
	# ---- R5 Farmstead A: the animals are gone. Empty pen, gate open, coop door hanging.
	items.append([CO + "CO13_chicken_coop", -56.8, 84.6, 70.0, 0.0])
	items.append([CO + "CO12_animal_pen", -50.0, 76.0, 10.0, 0.0])
	# The gate hangs open from the pen's gap post (hinge post on the pen's own post, swung 90 degrees out, so nothing crosses the pen wall).
	items.append([ST + "ST14_stable_gate", -49.87, 79.06, -80.0, 0.0])
	items.append([ST + "ST07_wooden_feeding_trough", -50.2, 76.0, 0.0, 0.0])
	items.append([P + "DT01_abandoned_wooden_bucket", -49.6, 78.0, 0.0, 0.0, {"tilt": Vector3(90.0, 0.0, 0.0)}])
	items.append([P + "DT08_rusted_tools", -50.6, 82.4, 100.0, 0.0])
	# ---- R6 Farmstead B still works its wood: a big woodpile at the wall, a chopping block, a barrow, tools.
	items.append([BS + "BS13_firewood_stack", -31.4, 123.2, 90.0, 0.0, {"scale": 1.8, "solid": true}])
	items.append(["outpost:environment/ENV19_tree_stumps", -42.6, 115.8, 20.0, 0.0, {"scale": 0.8}])
	items.append([CR + "CR08_cut_logs", -43.4, 118.4, 100.0, 0.0])
	items.append([P + "DT12_scattered_firewood", -40.0, 116.0, 70.0, 0.0])
	items.append([ST + "ST23_wheelbarrow", -39.2, 114.0, 35.0, 0.0])
	items.append([CO + "CO15_household_tools", -41.2, 121.8, 90.0, 0.0])
	items.append([CO + "CO06_vegetable_garden", -42.0, 110.6, 0.0, 0.0])
	# ---- R7 The burned hamlet: looted, smashed, fought over.
	items.append([P + "DT20_abandoned_spear", -81.0, 69.2, 100.0, 0.0])
	items.append([P + "DT10_broken_wagon_wheel", -57.4, 66.0, 20.0, 0.0])
	items.append(["hideout:Mining_Equipment/rubble_small", -84.0, 48.6, 0.0, 0.0])
	return [[0.0, 0.0, 0.0, items]]


## R3 the split-rail fence behind the lost-wheel cart (one section lies in the gap), R5 a rail section fallen beside the
## empty pen, R6 the two fences of the farm B garden (the south one leaning). See overhaul_dressing.gd for the format.
static func fences() -> Array:
	return [
		["outpost:stable/ST13_horse_fence_section", [Vector2(17.8, 72.0), Vector2(17.9, 69.0), Vector2(17.9, 66.0), Vector2(17.9, 63.5), Vector2(17.8, 57.0)], {"gaps": [2], "fallen": [1]}],
		["outpost:stable/ST13_horse_fence_section", [Vector2(-55.2, 73.1), Vector2(-52.4, 72.1)], {"fallen": [0]}],
		["outpost:cottages/CO07_garden_fence", [Vector2(-43.2, 108.8), Vector2(-40.8, 108.8)], {}],
		["outpost:cottages/CO07_garden_fence", [Vector2(-43.2, 112.5), Vector2(-40.8, 112.5)], {"lean": {0: 25.0}}],
	]


static func debris() -> Array:
	return [
		# R1 Tithe Road verges and ditch line: rank growth in clumps with bare stretches, stones in the ditch.
		["line", "plant:tussock", "tithe_road", 3.3, 6.0, 34.0, 301, 0.9, 1.5, 0.0, 30.0, 96.0],
		["line", "plant:thistle", "tithe_road", 3.4, 5.5, 9.0, 302, 0.9, 1.4, 0.0, 30.0, 96.0],
		["line", "plant:dock", "tithe_road", 3.3, 5.0, 12.0, 303, 0.9, 1.4, 0.0, 30.0, 96.0],
		["line", "plant:rush", "tithe_road", 3.6, 4.6, 14.0, 304, 0.9, 1.4, 0.0, 30.0, 96.0],
		["line", "plant:tussock", "tithe_road", 3.3, 6.0, 34.0, 306, 0.9, 1.5, 0.0, 126.0, 176.0],
		["line", "plant:cow_parsley", "tithe_road", 3.6, 6.5, 12.0, 307, 0.9, 1.3, 0.0, 126.0, 176.0],
		["line", "plant:dock", "tithe_road", 3.3, 5.0, 12.0, 308, 0.9, 1.4, 0.0, 126.0, 176.0],
		# R1b Lane verges, thinner.
		["line", "plant:tussock", "mill_lane", 2.6, 4.6, 22.0, 311, 0.9, 1.4, 0.0, 60.0, 125.0],
		["line", "plant:dock", "mill_lane", 2.6, 4.2, 7.0, 312, 0.9, 1.3, 0.0, 60.0, 125.0],
		["line", "plant:tussock", "east_lane", 2.6, 4.6, 22.0, 314, 0.9, 1.4, 0.0, 90.0, 125.0],
		["line", "plant:dock", "east_lane", 2.6, 4.2, 7.0, 315, 0.9, 1.3, 0.0, 90.0, 125.0],
		# Hedgerow stretches on the far verges of the north road (A11: low and see-through, never solid), gaps from the noise.
		["line", "plant:holly", "tithe_road", 7.5, 10.0, 70.0, 321, 1.7, 2.3, 0.15, 56.0, 98.0, {"side": 1.0}],
		["line", "plant:bramble", "tithe_road", 7.0, 10.5, 70.0, 322, 1.7, 2.4, 0.1, 56.0, 98.0, {"side": 1.0}],
		["line", "plant:holly", "tithe_road", 8.5, 11.5, 60.0, 323, 1.6, 2.2, 0.15, 56.0, 98.0, {"side": -1.0}],
		["line", "plant:bramble", "tithe_road", 8.0, 12.0, 60.0, 324, 1.6, 2.3, 0.1, 56.0, 98.0, {"side": -1.0}],
		["line", "plant:foxglove", "tithe_road", 7.0, 11.0, 14.0, 325, 1.2, 1.6, 0.0, 56.0, 98.0],
		# R8 Wall feet and field edges: uncut growth where the scythe does not reach.
		["line", "plant:tussock", "walls", 0.4, 1.2, 20.0, 331, 0.9, 1.4, 0.0],
		["line", "plant:ivy", "walls", 0.3, 0.9, 12.0, 332, 0.9, 1.4, 0.0],
		["line", "plant:bramble", "fields", 0.6, 2.5, 12.0, 333, 1.0, 1.7, 0.0],
		["line", "plant:cow_parsley", "fields", 0.5, 2.2, 10.0, 334, 0.9, 1.4, 0.0],
		# A collapsed run of dry-stone wall on the east verge (a heap of fallen blocks, nothing solid).
		["disc", "kit:block_broken", 19.5, 78.0, 2.6, 9, 341, 1.1, 1.7, 0.2, {"rmin": 0.4}],
		["disc", "kit:rubble", 19.5, 78.0, 3.2, 8, 342, 0.9, 1.4, 0.05, {"rmin": 1.0}],
		["disc", "plant:bramble", 19.5, 78.0, 3.4, 5, 343, 1.0, 1.5, 0.0, {"rmin": 1.6}],
		# Farm A pen and coop: weeds in the empty run, bramble round the coop.
		["disc", "plant:tussock", -50.0, 76.0, 2.2, 7, 351, 1.0, 1.5, 0.0],
		["disc", "plant:bramble", -56.8, 84.6, 2.6, 4, 352, 0.8, 1.2, 0.0, {"rmin": 1.2}],
		# The garden at Farm B gone to weed.
		["disc", "plant:dock", -42.0, 110.6, 1.5, 5, 353, 0.9, 1.3, 0.0],
		# The burned hamlet: nettles-and-bramble where the thatch fell.
		["disc", "plant:bramble", -62.0, 68.0, 3.0, 6, 361, 1.0, 1.5, 0.0, {"rmin": 1.5}],
		["disc", "plant:cow_parsley", -80.0, 66.0, 3.0, 6, 362, 1.0, 1.4, 0.0, {"rmin": 1.5}],
		["disc", "kit:rubble", -84.0, 48.0, 2.5, 7, 363, 0.5, 1.0, 0.05],
	]


static func puddles() -> Array:
	return [
		["road", 0, 22, 0.5, 1.1, 71, 30.0, 96.0],
		["road", 0, 8, 0.5, 1.1, 72, 126.0, 176.0],
		["road", 1, 6, 0.4, 0.9, 73, 70.0, 124.0],
		["road", 2, 6, 0.4, 0.9, 74, 96.0, 124.0],
		# by the doors and at the pen
		[-20.6, 106.4, 0.8], [13.2, 112.6, 0.8], [-33.8, 106.0, 0.7], [-45.4, 99.4, 0.7],
	]


static func decals() -> Array:
	return [
		# worn and muddy ground at the doors
		["mud", -21.4, 99.4, 20.0, 2.6, 2.0], ["mud", 15.0, 101.0, 60.0, 2.6, 2.0], ["mud", -17.2, 122.0, 100.0, 2.4, 2.0],
		["mud", -47.2, 88.4, 15.0, 2.6, 2.0], ["mud", -36.0, 118.8, 0.0, 2.6, 2.0],
		# the farm B yard, trampled
		["path_wear", -38.0, 116.0, 80.0, 6.0, 3.0], ["mud", -40.4, 118.0, 30.0, 2.4, 2.0],
		# the pen of farm A
		["mud", -50.0, 76.6, 20.0, 3.2, 3.0], ["path_wear", -51.5, 79.0, 60.0, 3.0, 1.6],
		# the fled cart, hoofprints and spill
		["mud", -11.6, 32.6, 20.0, 3.4, 2.8], ["damp", -9.0, 31.0, 80.0, 3.0, 2.0],
		# the lost wheel by the east fence
		["mud", 15.5, 67.0, 60.0, 3.4, 2.6],
		# woodpile chips and trodden grass under the north-road woodstore
		["path_wear", -12.4, 82.4, 90.0, 4.0, 3.0], ["leaf_litter", -14.0, 85.0, 20.0, 3.0, 2.4],
		# hay trodden at the east bales
		["path_wear", 16.2, 90.0, 20.0, 4.0, 3.0],
		# the burned hamlet
		["scorch", -84.0, 48.0, 0.0, 3.0, 3.0], ["scorch", -82.6, 67.8, 30.0, 3.0, 2.6], ["scorch", -57.4, 66.0, 70.0, 3.0, 2.6],
		# moss on the collapsed wall
		["moss", 19.5, 78.0, 40.0, 4.0, 3.0],
	]
