extends Node
## Screenshots of the merchant screen (not a pass/fail check). Needs a window:
##   Godot_console.exe --path . --resolution 1920x1080 --script res://tests/run.gd -- visual_shop
## Saves user://shots/shop_*.png.

var player: Player


func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("user://shots"))
	var scene: Node = load("res://levels/sandbox/combat_test.tscn").instantiate()
	get_tree().root.add_child(scene)
	await _frames(30)
	player = get_tree().get_first_node_in_group(&"player") as Player
	var hud: Hud
	for n in get_tree().root.find_children("*", "Hud", true, false):
		hud = n
	var shop := hud._shop_panel
	var wenna := scene.get_node("Merchants/OldWenna") as Vendor
	player.inventory.coins = 500
	hud._on_menu_requested(&"shop", wenna)
	await _frames(10)
	await _shot("shop_1_as_in_game")
	shop._hover_uid = wenna.stock[0].uid
	shop._redraw()
	await _frames(3)
	await _shot("shop_2_card")
	# a well-stocked merchant, to see a full grid
	seed(4)
	var ids := ["item_woodcutters_axe", "item_boar_spear", "item_iron_mace", "item_steel_sword", "item_hunting_bow", "item_executioners_axe", "item_bronze_dagger",
			"item_kite_shield", "item_platebody", "item_leather_boots", "item_mystic_staff", "item_iron_2h_sword", "item_iron_ring", "item_blackstone_amulet",
			"item_flanged_mace", "item_leather_hood"]
	wenna.stock.clear()
	for i in ids.size():
		wenna.stock.append(ItemDB.make_item(ItemDB.get_item(StringName(ids[i])), 1 + i % 4, [0, 1, 0, 2, 0, 3, 0, 1][i % 8]))
	shop._set_mode("buy")
	shop._hover_uid = wenna.stock[0].uid
	shop._redraw()
	await _frames(3)
	await _shot("shop_3_full")
	shop._hover_uid = wenna.stock[5].uid
	shop._say("Not enough coins")
	shop._redraw()
	await _frames(3)
	await _shot("shop_4_card_and_message")
	shop._set_tab(2)
	shop._hover_uid = ""
	shop._msg_time = 0.0
	await _frames(3)
	await _shot("shop_5_armor_tab")
	shop._set_tab(0)
	for it: ItemInstance in wenna.stock.slice(0, 9):
		player.inventory.add_item(it)
	player.inventory.add_item(ItemDB.make_item(ItemDB.get_item(&"item_frayed_rope"), 1, 0))
	shop._set_mode("sell")
	await _frames(3)
	await _shot("shop_6_sell")
	get_tree().quit()


func _shot(shot_name: String) -> void:
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("user://shots/%s.png" % shot_name)


func _frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame
