extends Node
## The Mystic's own hood in the game: the button on the character screen raises and lowers it, it is saved with him, and
## it steps aside for a helmet. In a window it also saves user://shots/hood_*.png.
##   Godot_console --headless --path . --script res://tests/run.gd -- hood_check

const Style := preload("res://game/characters/looks/style_kit.gd")

var _bad := 0
var player: Player


func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("user://shots"))
	get_tree().root.add_child(load("res://levels/sandbox/combat_test.tscn").instantiate())
	await _frames(30)
	player = get_tree().get_first_node_in_group(&"player") as Player
	var hud: Hud = get_tree().root.find_children("*", "Hud", true, false)[0]
	player._load_character({"class": "class_headsman", "level": 3, "xp": 0, "talents": [], "inventory": {}})
	hud._show_book_page("character")
	await _frames(8)
	var book := hud._book
	_check("another class has no hood button", not book._hood_button.visible)
	player._load_character({"class": "class_lamplighter", "level": 3, "xp": 0, "talents": [], "inventory": {}})
	hud._show_book_page("character")
	await _frames(20)
	_check("the Mystic has one", book._hood_button.visible and book._hood_button.text == "Lower hood")
	await _shot("hood_up")
	book._hood_button.pressed.emit()
	await _frames(20)
	_check("pressed, the hood is down", not player.own_hood_up() and book._hood_button.text == "Raise hood")
	_check("and it is in his saved clothes", int(Style.decode(player.net_style).hood) == 1)
	await _shot("hood_down")
	var it := ItemDB.make_item(ItemDB.get_item(&"item_leather_hood"), 1, 0)
	player.inventory.add_item(it)
	player.inventory.equip(it.uid)
	await _frames(8)
	_check("no button while a helmet covers it", not book._hood_button.visible)
	print("hood_check: %s (%d failures)" % ["PASS" if _bad == 0 else "FAIL", _bad])
	get_tree().quit(_bad)


func _shot(what: String) -> void:
	if DisplayServer.get_name() == "headless":
		return
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("user://shots/%s.png" % what)


func _frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame


func _check(what: String, ok: bool) -> void:
	if not ok:
		_bad += 1
	print("  %s %s" % ["ok  " if ok else "FAIL", what])
