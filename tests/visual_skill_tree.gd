extends Node
## Pictures of the Talents page and the choice of path (not a pass/fail check). Needs a window:
##   Godot_console.exe --path . --resolution 1920x1080 --script res://tests/run.gd -- visual_skill_tree
## Saves user://shots/tree_*.png.

var player: Player


func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("user://shots"))
	get_tree().root.add_child(load("res://levels/sandbox/combat_test.tscn").instantiate())
	await _frames(20)
	player = get_tree().get_first_node_in_group(&"player") as Player
	var hud := get_tree().root.find_children("*", "Hud", true, false)[0] as Hud
	player._set_class(Classes.by_id(&"class_headsman"))
	player._give_starting_gear()
	player.set_level(10)
	hud._subclass_panel.open(player)
	await _shot("tree_choose")
	hud._close_panels()
	for id: StringName in [&"subclass_knight", &"subclass_warrior", &"subclass_ranger", &"subclass_rogue"]:
		player.clear_subclass()
		player.set_level(20)
		player.choose_subclass(id)
		var s := player.stats
		for i in [0, 1, 2, 2, 2, 2, 2, 3, 4, 4, 4, 5, 6, 7, 8, 8, 9]:
			s.raise_skill(s.subclass.skills[i])
		hud._show_book_page("skills")
		await _frames(12)
		var look: String = {&"subclass_knight": "skill_answer_in_kind", &"subclass_warrior": "skill_ground_breaker",
				&"subclass_ranger": "skill_heartseeker", &"subclass_rogue": "skill_assassin_cruel_cuts"}[id]
		(hud._talents._canvas.get_node(look) as Button).mouse_entered.emit()
		await _shot("tree_%s" % s.subclass.display_name.to_lower())
		if id == &"subclass_ranger":
			hud._show_book_page("character")
			await _shot("tree_sheet")
			hud._show_book_page("talents")
			await _shot("tree_class")
		hud._close_panels()
		if id == &"subclass_ranger":
			await _shot("tree_hotbar")
	player.clear_subclass()
	hud._show_book_page("skills")
	await _shot("tree_none")
	# The empty hall, for the tester page (docs/skill_trees/build_tester.py).
	for part: Control in [hud._talents._canvas, hud._talents._front, hud._talents._reset, hud._talents._close, hud._talents._box]:
		part.visible = false
	await _shot("tree_hall")
	get_tree().quit()


func _shot(n: String) -> void:
	await _frames(12)
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("user://shots/%s.png" % n)
	print("saved ", n)


func _frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame
