extends Node
## Screenshots of the main menu / character select (not a pass/fail check). Needs a window:
##   Godot_console.exe --path . --resolution 1920x1080 --script res://tests/run.gd -- visual_main_menu
## Saves user://shots/menu_*.png (%APPDATA%\Godot\app_userdata\Kingdom\shots).
## Shows whatever characters are saved on this PC (it only reads them).


func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("user://shots"))
	var menu: Control = load("res://game/ui/main_menu.tscn").instantiate()
	get_tree().root.add_child(menu)
	await _frames(40)
	await _shot("menu_select")
	if menu._saves.size() > 1:
		menu._select(1)
		await _frames(20)
		await _shot("menu_select_2")
	menu._select(-1)
	menu._name_edit.text = "Aeldric"
	menu._class_id = Classes.ALL[2].id
	menu._show_hero()
	menu._refresh()
	await _frames(20)
	await _shot("menu_create")
	menu._host_mode = false
	menu._refresh()
	await _frames(5)
	await _shot("menu_join")
	get_tree().quit()


func _shot(shot_name: String) -> void:
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("user://shots/%s.png" % shot_name)
	print("shot ", shot_name)


func _frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame
