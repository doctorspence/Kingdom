extends Node
## Pictures of shaping a face on the character creation screen (not a pass/fail check). Windowed:
##   Godot_console --path . --resolution 1920x1080 --script res://tests/run.gd -- visual_face_menu [out dir]

const Kit := preload("res://game/characters/faces/face_kit.gd")


func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	var args := OS.get_cmdline_user_args()
	var out := args[1] if args.size() > 1 else "user://shots"
	DirAccess.make_dir_recursive_absolute(out)
	seed(7)
	var menu: Control = load("res://game/ui/main_menu.tscn").instantiate()
	get_tree().root.add_child(menu)
	await _frames(20)
	menu._select(-1)
	menu._name_edit.text = "Aeldric"
	var preset: String = load("res://game/characters/faces/face_presets.gd").code(29)
	var looks := {
		"outcast": [2, 0, {"nose": 2, "beard": 6, "brow": 2, "hair": 6, "hair_color": 3}],
		"vanguard": [0, 0, {"chin": 1, "hair": 9, "marks": 3, "skin": 3, "hair_color": 0}],
		"mystic": [1, 0, {"hair": 2, "shape": 2, "nose": 10, "mood": 6}],
		"slender": [2, 1, {"hair": 10, "marks": 6, "brow": 6, "skin": 0, "hair_color": 3}],
		"slender_dark": [1, 1, {"hair": 12, "nose": 1, "shape": 6, "skin": 4, "hair_color": 0, "mood": 7}],
	}
	for k: String in looks:
		menu._shape_face(false)
		menu._class_id = Classes.ALL[looks[k][0]].id
		menu._body = looks[k][1]
		var c := Kit.default_choice()
		c.merge(looks[k][2], true)
		menu._face = Kit.encode(c)
		menu._new_face = menu._face
		menu._show_hero()
		menu._refresh()
		menu._shape_face(true)
		await _frames(60)
		await _shot("%s/face_menu_%s.png" % [out, k])
	menu._shape_face(false)
	menu._class_id = Classes.ALL[0].id
	menu._body = 0
	menu._face = preset
	menu._show_hero()
	menu._refresh()
	menu._shape_face(true)
	await _frames(60)
	await _shot(out + "/face_menu_preset.png")
	menu._shape_face(false)
	await _frames(70)
	await _shot(out + "/face_menu_whole.png")
	# the Martial (sculpted head) with his own hair and beard, whole and close
	menu._class_id = &"class_headsman"
	menu._face = load("res://game/characters/faces/face_presets.gd").code(0)
	menu._show_hero()
	menu._refresh()
	await _frames(60)
	await _shot(out + "/face_menu_martial_whole.png")
	menu._shape_face(true)
	await _frames(70)
	await _shot(out + "/face_menu_martial.png")
	get_tree().quit()


func _shot(path: String) -> void:
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(path)
	print("saved ", path)


func _frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame
