extends Node
## Pictures of the customization screen, one per page (not a pass/fail check). Windowed:
##   Godot_console --path . --resolution 1920x1080 --script res://tests/run.gd -- visual_face_menu [names...]
## Pictures: user://shots/creator_<name>.png. No names = all of them.

const Kit := preload("res://game/characters/faces/face_kit.gd")
const Style := preload("res://game/characters/looks/style_kit.gd")
## name -> [class number, body, page, ready-made Martial or -1 (-2: his own default face), face parts, starting gear]
const LOOKS := {
	"class": [2, 0, &"class", 0, {}, false],
	"face": [2, 0, &"face", 6, {}, false],
	"hair": [2, 0, &"hair", 4, {}, false],
	"marks": [2, 0, &"marks", 3, {}, false],
	"clothes": [2, 0, &"clothes", 5, {}, false],
	"gear": [2, 0, &"class", 7, {}, true],
	"vanguard": [0, 0, &"face", -1, {"chin": 1, "hair": 9, "skin": 3}, false],
	"mystic": [1, 0, &"class", -1, {"hair": 2, "shape": 2, "nose": 10, "mood": 6}, true],
	"mystic_face": [1, 0, &"face", -2, {}, false],
	"mystic_clothes": [1, 0, &"clothes", -2, {}, false],
	"slender": [2, 1, &"hair", -1, {"hair": 10, "marks": 6, "brow": 6, "hair_color": 3}, false],
}


func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("user://shots"))
	seed(7)
	var only := OS.get_cmdline_user_args().slice(1)
	var menu: Control = load("res://game/ui/main_menu.tscn").instantiate()
	get_tree().root.add_child(menu)
	await _frames(20)
	menu._select(-1)
	menu._name_edit.text = "Aeldric"
	menu._customize(true)
	for k: String in LOOKS:
		if not only.is_empty() and not k in only:
			continue
		var l: Array = LOOKS[k]
		menu._customize(false)
		menu._class_id = Classes.ALL[l[0]].id
		menu._body = l[1]
		var c := Kit.default_choice()
		c.merge(l[4], true)
		menu._face = Style.version_face(l[3]) if l[3] >= 0 else ("" if l[3] == -2 else Kit.encode(c))
		menu._style = Style.version_style(l[3]) if l[3] >= 0 else ""
		menu._creator._gear.button_pressed = l[5]
		menu._customize(true)
		menu._creator.open_page(l[2])
		menu._take_look()
		await _frames(110)
		await _shot(k)
	menu._on_enter()
	await _frames(70)
	await _shot("done")
	get_tree().quit()


func _shot(what: String) -> void:
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("user://shots/creator_%s.png" % what)
	print("saved creator_", what)


func _frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame
