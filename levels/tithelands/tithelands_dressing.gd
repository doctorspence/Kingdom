extends RefCounted
## What people left lying around the Tithelands: each group tells what happens
## at that place. [scene, x, z, yaw, scale]. Read by SetDressing.

const HAY := "res://levels/tithelands/props/hay_bale.tscn"

# Starting-zone props (assets/props, 2026-11-29): lights on the Knights' road and at the quarry,
# gear at the camps, bones where something died.
const P := "res://assets/props/%s.scn"
const FIRE_BASKET := "res://assets/props/lighting/LT01_fire_basket.scn"
const PLINTH := "res://assets/props/lighting/LT03_plinth_brazier.scn"
const LAMP_POST := "res://assets/props/lighting/LT04_lantern_post.scn"
const SHRINE_CANDLES := "res://assets/props/lighting/LT07_shrine_candles.scn"
const LEANTO := "res://assets/props/camp/CM01_leanto_tent.scn"
const CAULDRON := "res://assets/props/camp/CM02_cauldron_tripod.scn"
const PACK := "res://assets/props/camp/CM03_travel_pack.scn"
const PACKS := "res://assets/props/camp/CM04_pack_pile.scn"
const SKIN := "res://assets/props/camp/CM05_water_skin.scn"
const SKELETON := "res://assets/props/bones/BN01_skeleton_lying.scn"
const SKULLS := "res://assets/props/bones/BN02_skulls.scn"
const BONES := "res://assets/props/bones/BN03_scattered_bones.scn"
const RIBS := "res://assets/props/bones/BN04_rib_cage.scn"
const BONE_PILE := "res://assets/props/bones/BN05_bone_pile.scn"
const STAG := "res://assets/props/bones/BN06_stag_skull.scn"
const BODY := "res://assets/props/bones/BN07_body_under_cloth.scn"
const SLUMPED := "res://assets/props/bones/BN08_skeleton_slumped.scn"

var items := [
	# The alehouse on the green (VillageW): a trestle table and stools outside, a torch.
	["Camp_Equipment/table_trestle", -18.5, 100.0, 51.0],
	["Camp_Equipment/stool_0", -17.4, 98.9, 20.0],
	["Camp_Equipment/stool_1", -19.7, 101.3, 200.0],
	["Storage_Containers/barrel_stack", -28.5, 98.5, 30.0],
	["Lighting_Props/torch_stand", -19.5, 103.5, 0.0],
	# The smithy (VillageE, where Old Wenna trades): rack, water barrel, bucket.
	["Environmental_Props/weapon_rack", 13.2, 101.0, -55.0, 1.0, -0.53],
	["Storage_Containers/barrel_water", 12.6, 98.6, 0.0],
	["Storage_Containers/bucket_water", 14.2, 103.2, 0.0],
	# VillageS: the harvest coming in.
	["Storage_Containers/basket_turnips", -15.8, 120.8, 10.0],
	["Storage_Containers/sack_grain", -15.0, 123.0, 60.0],
	["Mining_Equipment/wheelbarrow_loaded", -13.6, 118.6, 30.0],
	# Farmstead A: yard toward the lane, hay by the paddock.
	["Mining_Equipment/wheelbarrow_empty", -41.6, 89.4, 70.0],
	["Storage_Containers/sack_grain", -50.8, 87.6, 10.0],
	["Storage_Containers/sack_slumped", -51.3, 86.2, 80.0],
	["Storage_Containers/basket_turnips", -43.4, 90.6, 0.0],
	[HAY, -34.0, 76.0, 20.0],
	[HAY, -30.6, 77.6, 75.0],
	# Farmstead B.
	["Storage_Containers/barrel_water", -40.6, 116.8, 0.0],
	["Storage_Containers/bucket_empty", -39.4, 115.8, 0.0],
	["Storage_Containers/crate_small", -31.4, 117.4, 15.0],
	# The burned hamlet: looted and smashed, bandits camped behind the one standing house.
	["Storage_Containers/barrel_broken", -63.2, 66.0, 40.0],
	["Storage_Containers/crate_broken", -64.6, 64.4, 10.0],
	["Storage_Containers/chest_broken", -82.6, 57.4, 113.0],
	["Storage_Containers/sack_slumped", -66.6, 58.0, 0.0],
	["Mining_Equipment/broken_tools", -84.0, 50.0, 30.0],
	["Mining_Equipment/rubble_small", -58.2, 73.4, 0.0],
	["Camp_Equipment/campfire_ring", -65.8, 43.8, 0.0],
	["Camp_Equipment/stool_0", -64.3, 45.0, 0.0],
	["Camp_Equipment/stool_2", -67.4, 42.6, 0.0],
	["Camp_Equipment/bedding_straw", -63.2, 47.6, 30.0],
	# The mill: grain in, flour out.
	["Storage_Containers/sack_grain", -98.0, 7.0, 0.0],
	["Storage_Containers/sack_grain", -97.3, 8.2, 50.0],
	["Storage_Containers/sack_slumped", -98.6, 8.6, 20.0],
	["Storage_Containers/barrel_grain", -98.8, 10.6, 0.0],
	["Storage_Containers/crate_large", -100.0, 12.0, 15.0],
	# The tithe yard: the village's tithe, stacked and counted.
	["Storage_Containers/barrel_stack", 20.0, -40.0, 0.0],
	["Storage_Containers/sack_grain", 24.0, -39.5, 0.0],
	["Storage_Containers/sack_grain", 25.2, -40.2, 40.0],
	["Storage_Containers/sack_grain", 23.4, -41.0, 80.0],
	["Storage_Containers/crate_large", 30.0, -40.0, 10.0],
	["Storage_Containers/basket_turnips", 27.6, -39.6, 0.0],
	["Storage_Containers/crate_large", 20.0, -60.0, 0.0],
	["Storage_Containers/crate_small", 21.6, -61.0, 30.0],
	["Storage_Containers/barrel_grain", 28.0, -60.5, 0.0],
	["Storage_Containers/barrel_large", 29.4, -59.8, 0.0],
	["Lighting_Props/torch_stand", 13.6, -46.8, 0.0],
	["Lighting_Props/torch_stand", 13.6, -53.2, 0.0],
	# The Knights' checkpoint: supplies and arms.
	["Storage_Containers/crate_large", 10.5, -110.0, 0.0],
	["Storage_Containers/barrel_small", 11.4, -112.6, 0.0],
	["Environmental_Props/weapon_rack", -9.5, -115.0, 90.0, 1.0, -0.53],
	# The quarry: crane over the floor, the winch on the bench, ore carts, tools, the workers' shelter.
	["Mining_Equipment/pulley_gantry", -150.0, -108.5, 0.0],
	["Mining_Equipment/winch", -154.0, -113.6, 0.0],
	["Mining_Equipment/mine_cart_loaded", -145.0, -96.0, 90.0],
	["Mining_Equipment/ore_pile", -160.0, -95.0, 0.0],
	["Mining_Equipment/rubble_large", -165.0, -102.5, 40.0],
	["Mining_Equipment/rubble_small", -138.0, -90.0, 0.0],
	["Mining_Equipment/wheelbarrow_loaded", -140.0, -106.0, 30.0],
	["Mining_Equipment/pickaxe", -158.4, -93.8, 30.0],
	["Mining_Equipment/shovel", -157.4, -95.6, 80.0],
	["Storage_Containers/mining_box_tools", -150.0, -91.0, 0.0],
	["Mining_Equipment/rope_coil", -151.2, -90.4, 0.0],
	["Camp_Equipment/campfire_ring", -155.0, -87.6, 0.0],
	["Camp_Equipment/stool_1", -153.6, -86.4, 0.0],
	# Greenwood stage 5: ladders and staging between the cut terraces, a cart by the adit, the spoil heap.
	["Wooden_Structures/ladder_3m", -163.6, -106.6, 0.0],
	["Wooden_Structures/ladder_3m", -143.0, -106.6, 0.0],
	["Wooden_Structures/scaffold", -167.6, -105.0, 90.0],
	["Mining_Equipment/mine_cart_empty", -162.0, -94.0, 75.0],
	["Mining_Equipment/rubble_large", -127.0, -121.0, 10.0, 1.0, -0.5],
	["Mining_Equipment/rubble_large", -131.0, -124.0, 140.0, 1.0, -0.5],
	["Mining_Equipment/rubble_small", -124.0, -118.0, 0.0],
	["Mining_Equipment/mining_hammer", -156.6, -103.0, 40.0],
	# Hobb's hollow.
	["Camp_Equipment/bedding_straw", -115.2, 29.6, 20.0],
	["Camp_Equipment/bedding_rolled", -109.2, 35.6, 70.0],
	["Camp_Equipment/meat_rack", -108.2, 26.6, 30.0],
	["Environmental_Props/weapon_rack", -117.2, 27.8, 120.0, 1.0, -0.53],
	# Hobb's hollow, more lived in: a firelit table and stools, torches, bedding, loot sorted into piles,
	# a water bucket and lantern by the seats, tools taken from the quarry, rubble along the rim.
	["Camp_Equipment/table_slab", -114.6, 36.6, 100.0],
	["Camp_Equipment/utensils", -107.6, 31.0, 40.0],
	["Camp_Equipment/stool_0", -113.8, 29.3, 30.0],
	["Camp_Equipment/stool_2", -116.0, 35.2, 200.0],
	["Camp_Equipment/bedding_blanket", -116.8, 30.6, 160.0],
	["Camp_Equipment/bedding_open", -108.4, 41.0, 250.0],
	["Camp_Equipment/bedding_rolled", -120.6, 37.4, 10.0],
	["Lighting_Props/torch_stand", -108.4, 28.8, 0.0],
	["Lighting_Props/torch_stand", -116.6, 28.6, 0.0],
	["Lighting_Props/torch_stand", -104.4, 36.2, 0.0],
	["Lighting_Props/lantern", -110.0, 29.8, 0.0],
	["Storage_Containers/bucket_water", -113.4, 27.8, 0.0],
	["Storage_Containers/bucket_empty", -119.0, 31.8, 0.0],
	["Storage_Containers/sack_grain", -119.2, 33.4, 50.0],
	["Storage_Containers/sack_slumped", -104.2, 39.8, 120.0],
	["Storage_Containers/sack_grain", -103.6, 38.6, 10.0],
	["Storage_Containers/basket_empty", -109.8, 36.2, 20.0],
	["Storage_Containers/basket_bread", -112.4, 28.4, 0.0],
	["Storage_Containers/barrel_broken", -121.8, 35.6, 70.0],
	["Storage_Containers/crate_broken", -103.6, 34.6, 30.0],
	["Storage_Containers/chest_open", -121.0, 41.0, 20.0],
	["Storage_Containers/crate_open", -119.4, 40.4, 75.0],
	["Mining_Equipment/pickaxe", -120.6, 28.6, 70.0],
	["Mining_Equipment/shovel", -121.6, 29.4, 100.0],
	["Mining_Equipment/rope_coil", -102.6, 41.6, 0.0],
	["Mining_Equipment/rubble_small", -125.4, 36.2, 20.0],
	["Mining_Equipment/rubble_small", -101.4, 28.6, 130.0],
	["Mining_Equipment/rubble_large", -126.6, 41.0, 40.0, 0.8, -0.3],
	["Mining_Equipment/broken_tools", -106.0, 43.0, 150.0],
	# The raiders' farmstead: stolen goods broken open.
	["Storage_Containers/chest_open", 126.0, -79.0, 200.0],
	["Storage_Containers/crate_broken", 118.0, -89.0, 0.0],
	["Storage_Containers/barrel_broken", 130.0, -82.0, 0.0],
	["Storage_Containers/sack_slumped", 117.0, -80.0, 0.0],
	# The ford camp.
	["Camp_Equipment/bedding_rolled", 25.8, -30.0, 30.0],
	["Camp_Equipment/utensils", 31.2, -30.6, 0.0],
	# An abandoned cart by the road: someone fled and left their goods.
	["Storage_Containers/barrel_broken", -11.6, 32.6, 0.0],
	["Storage_Containers/sack_slumped", -8.0, 32.2, 40.0],
	# The watchtower's summit.
	["Environmental_Props/weapon_rack", 110.0, 23.0, -90.0, 1.0, -0.53],
	["Storage_Containers/barrel_water", 99.0, 22.0, 0.0],
	["Storage_Containers/crate_small", 100.2, 20.8, 20.0],
	# --- Starting-zone props. The Knights' road: lantern posts, plinth braziers, fire baskets.
	[LAMP_POST, -6.6, -150.0, 0.0],
	[LAMP_POST, 6.6, -150.0, 180.0],
	[LAMP_POST, -6.6, -120.0, 0.0],
	[LAMP_POST, 6.6, -120.0, 180.0],
	[PLINTH, -8.2, -132.0, 0.0],
	[PLINTH, 8.2, -132.0, 0.0],
	[FIRE_BASKET, 7.5, -107.0, 0.0],
	[FIRE_BASKET, -7.5, -107.0, 0.0],
	# The quarry floor: two fire baskets and the workers' gear by their fire.
	[FIRE_BASKET, -148.5, -100.5, 0.0],
	[FIRE_BASKET, -160.0, -99.0, 0.0],
	[PACK, -152.0, -85.2, 20.0],
	[SKIN, -156.5, -86.0, 60.0],
	# The burned hamlet's bandit camp: a lean-to open to the fire, packs, a water skin.
	[LEANTO, -60.0, 41.5, -90.0],
	[PACKS, -62.0, 49.8, 200.0],
	[SKIN, -66.8, 46.6, 40.0],
	[PACK, -68.6, 47.4, 70.0],
	# Hobb's hollow: a pot on the fire, a pile of gear, and what he has eaten.
	[CAULDRON, -111.8, 31.8, 0.0],
	[PACKS, -112.5, 36.5, 30.0],
	[BONE_PILE, -105.5, 24.0, 0.0],
	[STAG, -107.0, 21.5, 60.0],
	[BONES, -104.0, 29.0, 20.0],
	[BONES, -110.0, 26.6, 140.0],
	[BONES, -121.0, 31.4, 60.0],
	[SKULLS, -103.0, 31.8, 200.0],
	[RIBS, -108.5, 20.5, 10.0],
	[SKIN, -109.0, 33.4, 60.0],
	[PACK, -119.6, 29.4, 130.0],
	# The raiders' farmstead camp.
	[LEANTO, 112.0, -83.0, 90.0],
	[CAULDRON, 122.5, -84.5, 0.0],
	[PACKS, 119.5, -77.0, 160.0],
	# The ford camp.
	[CAULDRON, 28.6, -33.4, 0.0],
	[PACK, 28.2, -28.6, 40.0],
	[SKIN, 29.4, -29.9, 100.0],
	# The Camp Hearth: a traveller's gear by the shrine.
	[PACKS, 36.5, 131.5, 90.0],
	[SKIN, 37.8, 125.5, 30.0],
	# Gallows next to the spawn, and the hamlet's: bones under them, the dead left lying.
	[BONES, -6.8, 143.6, 10.0],
	[SKULLS, -11.5, 140.8, 40.0],
	[BONE_PILE, -73.8, 75.8, 0.0],
	[BODY, -80.2, 76.2, 30.0],
	[SKELETON, -73.0, 70.0, 100.0],
	[SKULLS, -81.6, 55.4, 20.0],
	[RIBS, -61.0, 62.0, 20.0],
	# The crossroads shrine's candles.
	[SHRINE_CANDLES, -6.6, 114.6, 30.0],
	# The ruined chapel: candles on the altar, someone who died against the west wall.
	[SHRINE_CANDLES, -41.7, 160.0, 90.0],
	[SLUMPED, -54.5, 161.6, 90.0],
	[SKULLS, -47.0, 157.4, 70.0],
	# The old barrow: what was left at its mouth.
	[BONE_PILE, 142.0, -133.0, 0.0],
	[SKULLS, 144.5, -130.5, 30.0],
]
