extends SceneTree
## Writes the game's own props as .glb files, for the shop picture that Blender renders
## (tools/shop_art/README.md). Run:
##   Godot_console.exe --headless --path . --script res://tools/shop_art/export_props.gd -- <folder>

const PROPS := {
	"helm": "res://assets/loot_models/item_kettle_helm.scn",
	"steel_sword": "res://assets/equipment/Weapons/Swords/steel_sword.scn",
	"iron_sword": "res://assets/equipment/Weapons/Swords/iron_sword.scn",
	"bronze_sword": "res://assets/equipment/Weapons/Swords/bronze_sword.scn",
	"great_sword": "res://assets/equipment/Weapons/TwoHandedSwords/steel_2h_sword.scn",
	"mace": "res://assets/equipment/Weapons/Maces/iron_mace.scn",
	"spear": "res://assets/loot_models/item_boar_spear.scn",
	"kite_shield": "res://assets/loot_models/item_kite_shield.scn",
	"barrel": "res://assets/hideout/Storage_Containers/barrel_large.scn",
	"barrel_small": "res://assets/hideout/Storage_Containers/barrel_small.scn",
	"lantern": "res://assets/props/lighting/LT05_candle_lantern.scn",
	"jugs": "res://assets/outpost/market/MK15_ceramic_jugs.scn",
	"coin_chest": "res://assets/outpost/market/MK22_merchant_coin_chest.scn",
}


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var out: String = OS.get_cmdline_user_args()[0]
	for key: String in PROPS:
		var packed := load(PROPS[key]) as PackedScene
		if packed == null:
			print("MISSING ", key)
			continue
		var node := packed.instantiate()
		root.add_child(node)
		var kinds := {}
		var box := AABB()
		for mi: MeshInstance3D in node.find_children("*", "MeshInstance3D", true, false):
			box = box.merge(mi.global_transform * mi.get_aabb())
			for s in mi.mesh.get_surface_count():
				var m := mi.get_active_material(s)
				kinds[(m.get_class() + ":" + m.resource_path.get_file()) if m else "none"] = true
		var doc := GLTFDocument.new()
		var state := GLTFState.new()
		var err := doc.append_from_scene(node, state)
		if err == OK:
			err = doc.write_to_filesystem(state, "%s/%s.glb" % [out, key])
		print(key, " err=", err, " size=", box.size.snappedf(0.01), " ", kinds.keys())
		node.queue_free()
	quit()
