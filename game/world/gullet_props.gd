class_name GulletProps
extends RefCounted
## Starting-zone props (assets/props) placed in the Gullet: [scene, x, z, yaw degrees]. Local
## meters, floor at y = 0 (same frame as gullet.gd). Light and fire come with the props.
## Order of the story: travellers who never left the yard, the three men who refused to leave the
## sealed passage, bandit trophies in the camp, workers who died in the Excavation, and what
## Harl has left in the deep chamber.

const FIRE_BASKET := "lighting/LT01_fire_basket"
const LAMP_POST := "lighting/LT04_lantern_post"
const SHRINE_CANDLES := "lighting/LT07_shrine_candles"
const PACK := "camp/CM03_travel_pack"
const PACKS := "camp/CM04_pack_pile"
const SKIN := "camp/CM05_water_skin"
const SKELETON := "bones/BN01_skeleton_lying"
const SKULLS := "bones/BN02_skulls"
const BONES := "bones/BN03_scattered_bones"
const RIBS := "bones/BN04_rib_cage"
const BONE_PILE := "bones/BN05_bone_pile"
const STAG := "bones/BN06_stag_skull"
const BODY := "bones/BN07_body_under_cloth"
const SLUMPED := "bones/BN08_skeleton_slumped"

const ITEMS := [
	# 1 Entrance yard: what the bandits left of the travellers who vanished on the road.
	[BODY, -52.0, 29.5, 20.0],
	[PACKS, -47.5, 18.8, 200.0],
	[SKIN, -46.2, 19.6, 70.0],
	[SKULLS, -50.5, 20.0, 40.0],
	[FIRE_BASKET, -44.5, 20.5, 0.0],
	[FIRE_BASKET, -44.5, 31.0, 0.0],
	# 2 Old tunnels.
	[BONES, -35.0, 26.2, 10.0],
	[RIBS, -30.0, 23.8, 80.0],
	# Hidden chest room: one of the three men who refused to leave.
	[SLUMPED, -56.5, 4.2, 90.0],
	[SKULLS, -52.0, 5.6, 120.0],
	# 3 Bandit camp: trophies, packs, light.
	[BONE_PILE, -12.5, -15.5, 0.0],
	[BONES, -8.5, -16.0, 30.0],
	[STAG, 20.5, -16.3, 100.0],
	[PACK, -0.5, 7.6, 30.0],
	[PACKS, 13.5, 7.4, 190.0],
	[SKIN, 9.0, 3.0, 60.0],
	[FIRE_BASKET, -12.0, -8.0, 0.0],
	[FIRE_BASKET, 24.5, -4.5, 0.0],
	[LAMP_POST, 1.3, -11.2, 0.0],
	# 4 Shrine alcove.
	[SHRINE_CANDLES, 22.4, 17.2, 90.0],
	# 5 The Excavation: workers who died there.
	[SLUMPED, 55.0, 4.6, 180.0],
	[BODY, 50.0, -14.0, 25.0],
	[RIBS, 58.0, -2.0, 10.0],
	[SKULLS, 59.5, -6.0, 60.0],
	[FIRE_BASKET, 40.5, -1.0, 0.0],
	[FIRE_BASKET, 60.0, -12.5, 0.0],
	[LAMP_POST, 44.0, -8.0, 0.0],
	# The corridor to the fog gate: a warning.
	[BONES, 49.0, 12.0, 0.0],
	[SKULLS, 50.0, 18.5, 30.0],
	# 6 Deep chamber: Harl's leavings.
	[FIRE_BASKET, 46.2, 26.0, 0.0],
	[FIRE_BASKET, 51.8, 26.0, 0.0],
	[BONE_PILE, 10.5, 28.0, 0.0],
	[BONE_PILE, 56.0, 38.0, 90.0],
	[BONE_PILE, 33.0, 39.0, 0.0],
	[BODY, 24.0, 26.0, 70.0],
	[SKELETON, 44.0, 34.0, 15.0],
	[SLUMPED, 36.5, 40.7, 180.0],
]


static func place(parent: Node3D) -> void:
	var cache := {}
	for it in ITEMS:
		var path := "res://assets/props/%s.scn" % it[0]
		if not cache.has(path):
			cache[path] = load(path)
		var ps := cache[path] as PackedScene
		if ps == null:
			push_warning("GulletProps: missing %s" % path)
			continue
		var n := ps.instantiate() as Node3D
		n.position = Vector3(it[1], 0.0, it[2])
		n.rotation_degrees.y = it[3]
		parent.add_child(n)
