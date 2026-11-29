extends RefCounted
## Every built prop in the starting-zone props library: [folder, ID_name, builder Callable].
## tools/export_props.gd bakes each to assets/props/<folder>/<ID_name>.scn. List: MANIFEST.md.

const LT := preload("res://assets/props/lighting/lighting.gd")
const CM := preload("res://assets/props/camp/camp.gd")
const BN := preload("res://assets/props/bones/bones.gd")


static func entries() -> Array:
	var e: Array = []
	e.append(["lighting", "LT01_fire_basket", LT.fire_basket])
	e.append(["lighting", "LT02_hanging_fire_basket", LT.hanging_fire_basket])
	e.append(["lighting", "LT03_plinth_brazier", LT.plinth_brazier])
	e.append(["lighting", "LT04_lantern_post", LT.lantern_post])
	e.append(["lighting", "LT05_candle_lantern", LT.candle_lantern])
	e.append(["lighting", "LT06_tall_lantern", LT.tall_lantern])
	e.append(["lighting", "LT07_shrine_candles", LT.shrine_candles])
	e.append(["camp", "CM01_leanto_tent", CM.leanto_tent])
	e.append(["camp", "CM02_cauldron_tripod", CM.cauldron_tripod])
	e.append(["camp", "CM03_travel_pack", CM.travel_pack])
	e.append(["camp", "CM04_pack_pile", CM.pack_pile])
	e.append(["camp", "CM05_water_skin", CM.water_skin])
	e.append(["bones", "BN01_skeleton_lying", BN.skeleton_lying])
	e.append(["bones", "BN02_skulls", BN.skulls])
	e.append(["bones", "BN03_scattered_bones", BN.scattered_bones])
	e.append(["bones", "BN04_rib_cage", BN.rib_cage])
	e.append(["bones", "BN05_bone_pile", BN.bone_pile])
	e.append(["bones", "BN06_stag_skull", BN.stag_skull])
	e.append(["bones", "BN07_body_under_cloth", BN.body_under_cloth])
	e.append(["bones", "BN08_skeleton_slumped", BN.skeleton_slumped])
	return e
