extends RefCounted
## Stage 2 data: the spawn-area blockout (PLAN 2.1, clusters S1-S10). Every cluster has a reason that fits
## what is already in the zone; nothing here is new lore. Coordinates are zone metres (x east, z south).
## Shapes: see overhaul_dressing.gd. Non-solid unless marked.

const P := "outpost:props/"
const SHRINE := Vector2(-9.0, 116.0)


static func groups() -> Array:
	var items: Array = []
	# S1 Shrine precinct: the oldest thing at the crossroads. Travellers leave small offerings (as at the
	# wayside shrines); worn flags break the perfect circle of the cobble disc on the W, S and N sides.
	items.append([P + "DT14_stone_piles", -12.8, 119.8, 40.0, -0.04, {"scale": 0.7, "tint": Color(0.34, 0.38, 0.27)}])      # a cairn of offerings, W side (round 5: no longer sunk out of sight, darker and mossy)
	items.append([P + "DT05_clay_plate", -9.4, 119.6, 20.0, 0.0])                         # left at the base, S side
	items.append(["outpost:market/MK14_clay_pots", -7.9, 119.4, 200.0, 0.0, {"scale": 0.8}])
	# S2 The great oak: its shade is where people sit on the green.
	# (round 5: the round-2 "rubble among the oak's roots" debris line is replaced by these two dark mossy piles; see debris())
	items.append([P + "DT14_stone_piles", -13.9, 113.6, 110.0, -0.04, {"scale": 0.55, "tint": Color(0.28, 0.33, 0.24)}])    # round 6: replaces the pale broken blocks on the plaza's W rim
	items.append([P + "DT14_stone_piles", -5.4, 99.0, 70.0, -0.04, {"scale": 0.8, "tint": Color(0.3, 0.35, 0.25)}])
	items.append([P + "DT14_stone_piles", -7.6, 103.8, 160.0, -0.04, {"scale": 0.65, "tint": Color(0.3, 0.35, 0.25)}])
	items.append(["outpost:inn/IN03_outdoor_bench", -6.6, 101.2, 90.0, 0.0, {"solid": true}])
	# S3 Alehouse (VillageW): it still serves. A trestle table and stools stand in the yard already.
	items.append(["outpost:inn/IN09_wooden_mugs", -18.5, 100.0, 15.0, 0.78])
	items.append(["outpost:market/MK15_ceramic_jugs", -17.9, 99.7, 80.0, 0.78])
	items.append(["outpost:inn/IN06_wooden_stools", -16.2, 101.7, 40.0, 0.0, {"tilt": Vector3(90.0, 0.0, 0.0)}])
	items.append(["outpost:blacksmith/BS13_firewood_stack", -32.3, 96.5, 100.0, 0.0, {"solid": true}])
	items.append(["outpost:inn/IN13_firewood_basket", -28.5, 93.0, 20.0, 0.0])
	items.append(["outpost:carpenter/CR08_cut_logs", -30.4, 94.3, 70.0, 0.0])
	items.append(["outpost:environment/ENV19_tree_stumps", -26.3, 88.3, 0.0, 0.0, {"scale": 0.7}])
	items.append(["outpost:carpenter/CR05_wooden_mallet", -26.3, 88.3, 30.0, 0.5])
	items.append([P + "DT12_scattered_firewood", -25.3, 87.6, 110.0, 0.0])
	# S4 Smithy (VillageE): Old Wenna trades here (rack, water barrel and bucket already stand on the W side).
	items.append(["outpost:blacksmith/BS03_anvil_on_stump", 23.2, 96.2, 70.0, 0.0])  # not solid (anvil, barrel): solid ones snagged a raider marching to the camp
	items.append(["outpost:blacksmith/BS14_quenching_barrel", 24.2, 95.0, 0.0, 0.0])
	items.append(["outpost:blacksmith/BS12_coal_pile", 24.8, 98.1, 30.0, 0.0])
	items.append(["outpost:blacksmith/BS21_ash_pile", 25.0, 97.6, 0.0, 0.0])
	items.append(["outpost:blacksmith/BS18_iron_tools", 23.5, 101.7, 120.0, 0.0])
	items.append([P + "DT07_old_iron_chain", 22.8, 94.0, 60.0, 0.0])
	# S5 VillageS: the household of the harvest cottage hangs its washing and keeps a garden going to weed.
	items.append(["outpost:cottages/CO08_clothesline", -27.1, 121.7, 35.0, 0.0])
	items.append(["outpost:cottages/CO09_hanging_linen", -27.1, 121.7, 35.0, 0.0])
	items.append(["outpost:cottages/CO10_laundry_basket", -25.0, 121.2, 70.0, 0.0])
	items.append(["outpost:cottages/CO06_vegetable_garden", -13.5, 128.2, 0.0, 0.0])
	# (its fence is in fences() below)
	# S6 Wall feet behind the spawn: the walls along the road are old; a hurdle was propped against one.
	items.append([P + "DT01_abandoned_wooden_bucket", -7.2, 129.5, 0.0, 0.0])
	# S7 Crossroads trough: animals are watered at the crossroads before the road north.
	items.append(["outpost:stable/ST08_water_trough", 11.5, 119.5, 90.0, 0.0, {"solid": true}])
	items.append(["outpost:stable/ST12_hitching_post", 11.5, 121.8, 90.0, 0.0, {"solid": true}])
	items.append(["outpost:blacksmith/BS15_water_bucket", 10.2, 118.6, 0.0, 0.0])
	items.append([P + "DT15_animal_tracks_and_hoofprints", 9.5, 120.5, 20.0, 0.0])
	# S8 East verge fence: an old rail fence along the green's edge, half fallen (it frames the right of the first view).
	# (its rail fence is in fences() below)
	# S9 West foreground: the edge of the green going wild toward VillageS.
	items.append(["outpost:environment/ENV19_tree_stumps", -14.5, 120.5, 40.0, 0.0])
	# R4 (round 5: raised from -0.26 to -0.04 and 2x bigger, they were buried; still low, dark and non-solid) a few half-sunk, dark mossy stones off the axis in the bare lower third (outside the intro corridor; none where a player stands at the green)
	items.append([P + "DT14_stone_piles", -7.0, 112.0, 20.0, -0.04, {"scale": 0.85, "tint": Color(0.30, 0.35, 0.25)}])
	items.append([P + "DT14_stone_piles", 9.4, 115.4, 150.0, -0.04, {"scale": 0.75, "tint": Color(0.30, 0.35, 0.25)}])
	items.append([P + "DT14_stone_piles", 4.8, 106.4, 80.0, -0.04, {"scale": 0.7, "tint": Color(0.30, 0.35, 0.25)}])
	items.append([P + "DT14_stone_piles", -8.0, 122.6, 210.0, -0.04, {"scale": 0.75, "tint": Color(0.30, 0.35, 0.25)}])
	return [[0.0, 0.0, 0.0, items]]


## S5 the garden plot's fence (open on the cottage side, the south side laid down), S6 a hurdle propped against the wall
## foot, S8 the old rail fence on the east verge (the south end fallen). Corners run so that fallen pieces tip away from the road.
static func fences() -> Array:
	return [
		["outpost:cottages/CO07_garden_fence", [Vector2(-13.8, 126.4), Vector2(-11.3, 126.4), Vector2(-11.3, 130.4), Vector2(-13.8, 130.4)], {"fallen": [2], "fall_sign": -1}],
		["outpost:cottages/CO07_garden_fence", [Vector2(-6.0, 132.2), Vector2(-6.0, 129.8)], {"lean": {0: 15.0}}],
		["outpost:stable/ST13_horse_fence_section", [Vector2(6.8, 125.3), Vector2(6.7, 122.6), Vector2(6.65, 117.1)], {"fallen": [0]}],
	]


static func debris() -> Array:
	return [
		# S1: ivy and fungi creeping over the shrine's W half
		["disc", "plant:ivy", -9.0, 116.0, 5.0, 10, 101, 0.8, 1.2, 0.0, {"rmin": 3.3, "arc": [100.0, 260.0]}],
		["disc", "plant:fungi", -9.0, 116.0, 5.0, 4, 102, 0.8, 1.2, 0.0, {"rmin": 3.3, "arc": [100.0, 260.0]}],
		# (round 6: the four pale-limestone "kit:block_broken" blocks on the plaza's W rim are gone: at night one read as a
		# white block at the plaza edge, and the shared debris mesh cannot be tinted. A dark mossy DT14 pile stands there instead, see groups().)
		# S2: rubble among the oak's roots: now two DT14 piles in groups() (round 5). The old MultiMesh rubble read as
		# pale see-through ghost blocks (overhaul_dressing.gd _flush_debris: visibility fade measured to a 128 m cell's centre).
		# S5: sorrel gone to weed in the garden
		["disc", "plant:sorrel", -14.0, 127.5, 1.8, 8, 105, 0.9, 1.3, 0.0],
		# S6: bramble and foxglove along the wall feet behind the spawn
		["line", "plant:bramble", "walls", 0.4, 1.0, 8.0, 106, 0.8, 1.2, 0.0, 124.0, 140.0],
		["line", "plant:foxglove", "walls", 0.4, 1.0, 8.0, 107, 0.8, 1.2, 0.0, 124.0, 140.0],
		# S8: bramble at the fence foot
		["disc", "plant:bramble", 6.7, 121.0, 2.2, 6, 108, 0.7, 1.0, 0.0, {"rmin": 0.6}],
		# S9
		["disc", "kit:rubble", -14.5, 120.5, 2.5, 5, 109, 0.4, 0.7, 0.03, {"rmin": 1.0}],
		["disc", "plant:bracken", -14.5, 120.5, 2.8, 4, 110, 0.6, 0.8, 0.0, {"rmin": 1.2}],
		["disc", "plant:foxglove", -14.5, 120.5, 2.8, 3, 111, 0.8, 1.1, 0.0, {"rmin": 1.2}],
	]


static func puddles() -> Array:
	# S10 The junction is trodden to mud: puddles in the ruts, z 106-118, x -3..5.
	return [
		[-2.6, 108.0, 0.8], [3.8, 106.6, 0.6], [4.6, 112.0, 0.9], [-2.9, 113.8, 0.7],
		[-2.0, 117.0, 0.6], [4.4, 116.8, 0.8], [-1.2, 110.4, 0.5], [3.2, 109.6, 0.5],
	]


static func decals() -> Array:
	return [
		# S1 moss on the disc's west half
		["moss", -11.8, 118.6, 20.0, 2.6, 1.8], ["moss", -12.4, 114.6, 100.0, 2.2, 1.6], ["moss", -8.6, 112.6, 60.0, 2.0, 1.4],
		# S2 leaf litter under the oak's crown
		["leaf_litter", -11.5, 101.0, 30.0, 4.5, 3.5], ["leaf_litter", -8.0, 105.5, 100.0, 3.5, 3.0], ["leaf_litter", -13.5, 105.0, 70.0, 3.5, 3.0],
		# S6 moss along the wall bases behind the spawn
		["moss", -5.2, 127.0, 90.0, 3.0, 1.0], ["moss", -5.4, 132.5, 85.0, 3.0, 1.0], ["moss", -5.7, 138.0, 85.0, 3.0, 1.0],
		["moss", 5.6, 129.0, 95.0, 3.0, 1.0], ["moss", 5.9, 135.0, 95.0, 3.0, 1.0],
		# S7 mud round the trough
		["mud", 10.6, 120.2, 40.0, 3.4, 2.6], ["mud", 12.8, 118.0, 100.0, 2.4, 2.0],
		# Ground variety round the green and the spawn: trampled bare earth, clover-moss, straw, litter.
		["path_wear", -2.0, 124.0, 30.0, 6.0, 4.0], ["path_wear", 3.0, 128.0, 100.0, 5.0, 3.5], ["path_wear", -13.0, 111.0, 60.0, 5.0, 3.0],
		["path_wear", 9.0, 106.0, 10.0, 4.5, 3.0], ["path_wear", -6.0, 98.0, 80.0, 5.0, 3.0], ["path_wear", 12.0, 125.5, 20.0, 4.0, 3.0],
		["moss", -4.0, 126.0, 50.0, 4.0, 3.0], ["moss", 2.0, 100.0, 20.0, 4.5, 3.0], ["moss", -16.0, 117.0, 70.0, 4.0, 3.0], ["moss", 8.5, 114.0, 120.0, 3.5, 2.6],
		["leaf_litter", -12.0, 109.0, 40.0, 4.0, 3.0], ["leaf_litter", -7.5, 100.0, 110.0, 3.5, 3.0],
		["mud", 9.5, 123.0, 60.0, 3.0, 2.2], ["mud", -9.5, 126.5, 20.0, 3.0, 2.2],
		# S10 mud at the lane mouths
		["mud", -6.0, 110.0, 10.0, 3.2, 2.4], ["mud", 6.0, 113.0, 80.0, 3.2, 2.4], ["damp", 1.0, 106.0, 0.0, 3.0, 2.0],
		# R4 the empty lower third of the first view: trodden paths (spawn to shrine, to the road, to the smithy side), cropped-turf
		# patches, a dry hollow. Flat decals only: the intro corridor and the spawn row get nothing with height.
		["path_wear", -5.2, 118.6, 30.0, 6.5, 2.0], ["path_wear", -7.4, 117.4, 55.0, 4.5, 2.0],
		["path_wear", -0.6, 114.0, 95.0, 6.0, 2.2], ["path_wear", 1.2, 108.5, 90.0, 5.5, 2.0],
		["path_wear", 4.8, 119.6, 10.0, 5.5, 2.2], ["path_wear", 8.0, 114.8, 70.0, 4.5, 2.0],
		["moss", -7.2, 111.5, 40.0, 4.0, 2.6], ["moss", 5.6, 110.6, 110.0, 3.6, 2.4], ["moss", 2.6, 116.4, 30.0, 3.0, 2.0],
		["mud", -5.0, 117.6, 25.0, 5.5, 1.6], ["mud", -0.8, 112.4, 92.0, 5.0, 1.5], ["mud", 5.0, 118.0, 8.0, 4.5, 1.6], ["mud", 7.4, 113.6, 75.0, 3.6, 1.4],
		["damp", 5.2, 107.6, 20.0, 2.6, 1.8], ["damp", -3.8, 109.0, 60.0, 3.2, 2.0], ["leaf_litter", -8.6, 121.6, 60.0, 3.0, 2.2],
	]
