extends Node
## Integration exercise in memory. No user save is opened or written.
const IDS := {"head":"item_wizard_hat","chest":"item_wizard_robe_top","legs":"item_wizard_robe_bottom"}
const PLAYER := preload("res://game/player/player.tscn")
var failed := false

func check(value: bool, why: String) -> void:
	if not value:
		push_error(why)
		failed = true

func _ready() -> void:
	Net.save_settings_enabled = false
	Net.character = {"class":&"class_headsman"}
	var hero: Player = PLAYER.instantiate()
	hero.default_class = preload("res://data/classes/class_headsman.tres")
	add_child(hero)
	hero.set_physics_process(false)
	hero.set_process(false)
	hero.visible = false
	var staff := ItemInstance.make(ItemDB.get_item(&"item_wooden_staff"), 9, 0)
	check(hero.inventory.add_item(staff), "add staff")
	check(hero.inventory.equip(staff.uid,"main1")=="", "equip staff")
	var preview := CharacterPreview.new()
	preview.size = get_viewport().get_visible_rect().size
	add_child(preview)
	for rank in 5:
		# Remove the previous test batch from the bag, keeping the equipped set.
		for uid in hero.inventory.backpack.items.keys():
			hero.inventory.remove_item(uid)
		for slot: String in IDS:
			var id: String = IDS[slot]
			var def := ItemDB.get_item(id)
			check(def != null and def.icon != null and def.model_scene.resource_path.contains("/Sunseam/"),id)
			var gear := ItemInstance.make(def,9,rank)
			check(hero.inventory.add_item(gear),"add "+id)
			check(hero.inventory.equip(gear.uid,slot)=="","equip "+id)
		var save := hero.inventory.to_dict()
		var inv := Inventory.new()
		inv.load_dict(save)
		preview.show_look(&"class_headsman",0,0,save)
		check(hero.net_finish == Vector3i(rank,rank,rank),"sync ranks")
		for slot: String in IDS:
			var worn: ItemInstance = inv.equipped[slot]
			check(worn.base.id == StringName(IDS[slot]) and worn.rarity==rank,"roundtrip "+slot)
			check(worn.armor()==hero.inventory.equipped[slot].armor(),"stats "+slot)
			var live: Array=hero.model._armor[slot]
			var shown: Array=preview._model._armor[slot]
			check(live.size()==shown.size(),"preview layer count")
			for i in live.size():
				check(live[i].mesh==shown[i].mesh and live[i].skin==shown[i].skin,"preview mesh "+slot)
				if DisplayServer.get_name()!="headless":
					check(live[i].get_instance_shader_parameter(&"grade")==float(rank),"finish "+slot)
		await get_tree().process_frame
		print("RANK ",rank," inventory, save, player, preview ",not failed)
	if DisplayServer.get_name()!="headless":
		for i in 40:
			await get_tree().process_frame
		await RenderingServer.frame_post_draw
		var path := OS.get_cmdline_user_args()[0]
		DirAccess.make_dir_recursive_absolute(path)
		preview._vp.get_texture().get_image().save_png(path+"/inventory.png")
		# A turn and a short stride should move both free edges. Teleports reset the springs.
		for slot in ["chest","legs"]:
			var cloth: MeshInstance3D = hero.model._armor[slot][0]
			cloth._process(1./60.)
			hero.rotate_y(0.2)
			hero.position.x += .08
			cloth._process(1./60.)
			var twist: float = cloth.get_instance_shader_parameter(&"twist")
			var trail: Vector2 = cloth.get_instance_shader_parameter(&"trail")
			check(absf(twist) > .0001 and trail.length() > .0001,"motion "+slot)
			hero.position.x += 2.
			cloth._process(1./60.)
			check(cloth.get_instance_shader_parameter(&"trail")==Vector2.ZERO,"reset "+slot)
	for slot: String in IDS:
		check(hero.inventory.unequip(slot)=="","unequip "+slot)
		check(not hero.model.armor_in(slot),"clear "+slot)
	print("SUNSEAM INTEGRATION ", "FAIL" if failed else "PASS")
	get_tree().quit(1 if failed else 0)
