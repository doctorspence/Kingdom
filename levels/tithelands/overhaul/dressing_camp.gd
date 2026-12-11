extends RefCounted
## Stage 4 data: the Camp Hearth (40, 128) dressed as a travellers' camp that was attacked and left
## (PLAN 4.1, clusters C1-C9). The dressing is the same whether or not the camp is claimed, and stays out
## of the camp's own rings (store crates r 4.5, palisade r 10, watchfires r 14), its west gate, the banner
## and the lane to the East Lane (keep_out.gd K6). Non-solid unless marked (at most three solid pieces).
## Shapes: see overhaul_dressing.gd.

const P := "outpost:props/"
const HEARTH := Vector2(40.0, 128.0)


static func _at(r: float, deg: float) -> Vector2:
	return HEARTH + Vector2(cos(deg_to_rad(deg)), sin(deg_to_rad(deg))) * r


static func groups() -> Array:
	var items: Array = []
	# C1 Hearth ring: a meal abandoned half-eaten (small things in the band between the fire and the store crates).
	var q := _at(3.15, 15.0)
	items.append([P + "DT04_wooden_spoon", q.x, q.y, 40.0, 0.0])
	q = _at(3.15, 85.0)
	items.append([P + "DT05_clay_plate", q.x, q.y, 100.0, 0.0])
	q = _at(3.15, 130.0)
	items.append(["outpost:market/MK16_wooden_bowls", q.x, q.y, 20.0, 0.0, {"scale": 0.8}])
	q = _at(3.35, 55.0)
	items.append(["outpost:inn/IN11_cooking_pot", q.x, q.y, 10.0, 0.0, {"scale": 0.33}])
	q = _at(3.4, 272.0)
	items.append(["outpost:market/MK09_bread_basket", q.x, q.y, 70.0, 0.0, {"tilt": Vector3(0.0, 0.0, 95.0), "scale": 0.8}])
	# Bedding where people slept, between the crates and the palisade ring.
	q = _at(7.0, 62.0)
	items.append(["hideout:Camp_Equipment/bedding_rolled", q.x, q.y, 120.0, 0.0])
	# C2 East shelter: a lean-to where someone slept (solid, 1 of 3), bedding under it, a pack and a water skin.
	items.append(["props:camp/CM01_leanto_tent", 47.1, 128.0, 90.0, 0.0, {"solid": true}])
	items.append(["hideout:Camp_Equipment/bedding_straw", 47.1, 128.0, 90.0, 0.0])
	items.append(["props:camp/CM03_travel_pack", 44.0, 122.2, 40.0, 0.0])
	items.append(["props:camp/CM05_water_skin", 44.7, 123.5, 100.0, 0.0])
	# The iron lantern hung from the lean-to's ridge pole (lit scene: it brings its own small light).
	items.append(["outpost:castle_approach/CP17_iron_lantern", 46.0, 125.4, 0.0, 1.35])
	# C3 South collapsed tent: pulled down in the attack (sunk), torn cloth, empty sacks, a broken crate.
	items.append(["hideout:Camp_Equipment/tent_small", 40.0, 135.0, 70.0, -0.35, {"scale": 0.85}])
	items.append([P + "DT03_empty_sack", 45.6, 130.2, 100.0, 0.0])
	items.append([P + "DT03_empty_sack", 44.3, 135.0, 10.0, 0.0])
	items.append([P + "DT02_broken_crate", 44.5, 133.0, 60.0, 0.0, {"scale": 0.8, "tint": Color(0.55, 0.5, 0.42)}])
	# C4 S woodpile: gathered for the fire, never burned (solid, 2 of 3).
	items.append(["outpost:blacksmith/BS13_firewood_stack", 36.0, 133.7, 40.0, 0.0])
	items.append([P + "DT12_scattered_firewood", 37.6, 135.0, 70.0, 0.0])
	# C5 E fallen weapons: the defenders' rack knocked over.
	items.append(["hideout:Environmental_Props/weapon_rack", 46.0, 123.6, 80.0, -0.53, {"tilt": Vector3(0.0, 0.0, 80.0), "settle": false}])
	items.append([P + "DT20_abandoned_spear", 42.5, 121.8, 110.0, 0.0])
	# C6 N hanging gear: a line of washing and torn cloth (north of the lane to the East Lane).
	items.append(["outpost:cottages/CO08_clothesline", 38.6, 121.6, 0.0, 0.0])
	# R4: the two bare posts get their washing back: cloths hung on the line, one torn rag fallen below (reads as a camp from the road).
	items.append(["outpost:cottages/CO09_hanging_linen", 38.6, 121.6, 0.0, 0.0, {"tint": Color(0.62, 0.58, 0.5)}])
	# C7 Barricade remnants: a hasty barricade, overturned, east and south.
	items.append(["outpost:castle_approach/CP07_movable_timber_barricade", 51.9, 128.0, 90.0, 0.0, {"tilt": Vector3(70.0, 0.0, 0.0), "scale": 0.75}])
	items.append(["outpost:castle_approach/CP07_movable_timber_barricade", 40.0, 139.9, 0.0, 0.0, {"tilt": Vector3(70.0, 0.0, 0.0), "scale": 0.75}])
	items.append([P + "DT14_stone_piles", 56.5, 134.0, 30.0, 0.0])
	# C8 Scorch and the trail: something burned east of the camp, goods were dragged toward the woods.
	items.append(["outpost:blacksmith/BS21_ash_pile", 54.0, 136.0, 20.0, 0.0])
	items.append([P + "DT12_scattered_firewood", 55.2, 135.2, 130.0, 0.0])
	items.append([P + "DT03_empty_sack", 57.0, 126.0, 100.0, 0.0])
	items.append(["outpost:market/MK06_fruit_basket", 59.6, 124.6, 30.0, 0.0, {"tilt": Vector3(95.0, 0.0, 0.0)}])
	items.append([P + "DT20_abandoned_spear", 62.0, 122.8, 80.0, 0.0])
	items.append(["props:bones/BN07_body_under_cloth", 61.2, 123.6, 120.0, 0.0])
	return [[0.0, 0.0, 0.0, items]]


static func debris() -> Array:
	return [
		# bramble where the trail meets the East Woods
		["disc", "plant:bramble", 63.0, 122.0, 3.0, 6, 401, 1.0, 1.6, 0.0],
		# rank grass where the fire burned, and tussocks round the trampled ring
		["disc", "plant:tussock", 54.0, 136.0, 3.2, 5, 402, 0.9, 1.4, 0.0, {"rmin": 2.2}],
		["disc", "plant:thistle", 36.0, 142.0, 3.5, 4, 403, 0.9, 1.3, 0.0],
		["disc", "kit:rubble", 52.5, 127.0, 2.2, 5, 404, 0.4, 0.8, 0.04],
	]


static func puddles() -> Array:
	return [[35.0, 131.0, 0.9], [46.0, 121.0, 0.7], [44.0, 138.0, 0.8], [33.0, 125.0, 0.7]]


static func decals() -> Array:
	return [
		# scorch where something burned
		["scorch", 54.0, 136.0, 0.0, 3.4, 3.4], ["scorch", 56.0, 134.0, 40.0, 2.4, 2.0], ["scorch", 52.0, 138.0, 80.0, 2.4, 2.0], ["scorch", 51.4, 129.0, 20.0, 2.0, 2.0],
		# trampled ground: many feet went round the fire
		["mud", 35.0, 130.0, 10.0, 3.0, 2.4], ["mud", 45.0, 130.0, 70.0, 3.0, 2.4], ["mud", 38.0, 124.0, 30.0, 2.6, 2.2],
		["mud", 41.0, 133.5, 100.0, 3.0, 2.4], ["mud", 33.5, 127.0, 60.0, 3.0, 2.4], ["mud", 47.0, 124.0, 15.0, 2.6, 2.2],
		["damp", 36.0, 134.0, 0.0, 4.0, 3.0], ["damp", 44.0, 136.5, 30.0, 4.0, 3.0], ["damp", 48.0, 121.0, 80.0, 3.5, 3.0], ["damp", 33.0, 122.0, 40.0, 3.5, 3.0],
		# the dragged trail toward the woods
		["path_wear", 59.0, 124.5, 25.0, 6.0, 1.6], ["mud", 61.5, 123.0, 25.0, 2.4, 2.0],
		# R4: a trampled path of short grass and bare earth from the road (24,120) to the camp ring (36,126)
		["path_wear", 25.5, 120.8, 15.0, 4.5, 2.4], ["path_wear", 29.5, 122.4, 20.0, 4.5, 2.4],
		["path_wear", 33.5, 124.2, 25.0, 4.5, 2.6], ["moss", 31.0, 119.8, 80.0, 3.0, 2.0],
	]

