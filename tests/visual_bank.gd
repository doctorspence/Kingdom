extends Node
## Screenshot of the bank (not a pass/fail check). Needs a window:
##   Godot_console.exe --path . --resolution 1920x1080 --script res://tests/run.gd -- visual_bank
## Saves user://shots/bank.png.


func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("user://shots"))
	var scene: Node = load("res://levels/sandbox/combat_test.tscn").instantiate()
	get_tree().root.add_child(scene)
	await _frames(30)
	var player := get_tree().get_first_node_in_group(&"player") as Player
	var inv := player.inventory
	for id: String in ["item_executioners_greatsword", "item_hunting_bow", "item_kite_shield", "item_platebody", "item_mail_gauntlets",
			"item_health_potion", "item_iron_ring", "item_boar_spear", "item_leather_boots", "item_wolf_pelt", "item_frayed_rope", "item_unsworn_longsword"]:
		inv.add_item(ItemDB.make_item(ItemDB.get_item(StringName(id)), 3, randi() % 4))
	for id: String in ["item_platebody", "item_health_potion", "item_boar_spear", "item_wolf_pelt"]:
		for it: ItemInstance in inv.backpack.items.values():
			if it.base.id == StringName(id):
				inv.move_between(it.uid)
				break
	# one thing turned on its side
	var sword := ItemDB.make_item(ItemDB.get_item(&"item_steel_sword"), 3, 1)
	for y in inv.bank.height:
		for x in inv.bank.width:
			if not inv.bank.items.has(sword.uid) and inv.bank.can_place(sword, Vector2i(x, y), "", true):
				inv.bank.place(sword, Vector2i(x, y), true)
	for hud: Hud in get_tree().root.find_children("*", "Hud", true, false):
		hud._shrine_bank()
	await _frames(20)
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("user://shots/bank.png")
	print("shot bank")
	get_tree().quit()


func _frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame
