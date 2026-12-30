extends Node3D
## Exercise creation, active set, inventory round-trip and the actual player hand attachments.
func _ready() -> void:
	Net.save_settings_enabled = false
	Net.character = {"class":&"class_lamplighter"}
	var hero: Player = preload("res://game/player/player.tscn").instantiate()
	hero.default_class = preload("res://data/classes/class_lamplighter.tres")
	add_child(hero)
	hero.set_physics_process(false)
	hero.set_process(false)
	hero._give_starting_gear()
	var preview := CharacterPreview.new()
	preview.size = get_viewport().get_visible_rect().size
	add_child(preview)
	var folder := OS.get_cmdline_user_args()[0]+"/"
	for id in [&"item_lantern_staff",&"item_blackthorn_rod",&"item_lantern_staff"]:
		var main := hero.inventory.main_hand()
		if not main or main.base.id!=id or not main.base.icon or hero.net_main!=id:
			push_error("Wrong weapon "+str(id))
			get_tree().quit(1)
			return
		var copy := Inventory.new()
		copy.load_dict(hero.inventory.to_dict())
		var w := main.base.weapon
		var held: Node3D = hero.model._hand_items.r
		if not w.two_handed:
			preview.turn(.82)
		preview.show_look(&"class_lamplighter",0,0,hero.inventory.to_dict())
		for i in 28:
			await get_tree().process_frame
		if copy.main_hand().base.id!=id or held.scene_file_path!=w.visual_scene.resource_path or preview._model._hand_items.r.scene_file_path!=held.scene_file_path or w.light_combo.is_empty() or not w.heavy:
			push_error("Weapon mismatch "+str(id))
			get_tree().quit(1)
			return
		await RenderingServer.frame_post_draw
		var img := preview._vp.get_texture().get_image()
		img.resize(624,864,Image.INTERPOLATE_LANCZOS)
		img.save_png(folder+str(id)+".png")
		if not w.two_handed:
			preview.turn(-.82)
		print("PASS ",id," hand, preview, save and moveset")
		hero.inventory.swap_weapon_set()
	print("HEDGE PASS")
	get_tree().quit()
