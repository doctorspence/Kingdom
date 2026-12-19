extends Node
## The main menu starts a game: pick "Create New Character", name it, Enter World,
## and the world loads with that character (hosting, as playing alone does).
##   Godot_console.exe --headless --path . --script res://tests/run.gd -- menu_check


func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	get_tree().change_scene_to_file(Net.MENU_SCENE)
	await get_tree().scene_changed
	var menu := get_tree().current_scene as Control
	await _frames(10)
	var ok := true
	# A name you already use is refused.
	var saves := SaveSystem.list_characters()
	menu._select(-1)
	if not saves.is_empty():
		menu._name_edit.text = str(saves[0].get("name", ""))
		menu._enter_world()
		ok = _check(ok, Net.mode == Net.Mode.OFFLINE and menu._status.text.contains("already"), "a used name is refused")
	menu._name_edit.text = "Menu Check"
	menu._class_id = Classes.ALL[1].id
	menu._enter_world()
	await _frames(240)
	var player := get_tree().get_first_node_in_group(&"player") as Player
	ok = _check(ok, Net.mode == Net.Mode.HOST, "hosting")
	ok = _check(ok, player != null, "the world loaded with a player")
	if player:
		ok = _check(ok, Net.player_name == "Menu Check", "with the typed name")
		ok = _check(ok, player.stats.class_data.id == Classes.ALL[1].id, "and the chosen class")
	# Exercise the actual return path and let queued nodes leave the tree.
	if Net.mode == Net.Mode.HOST:
		Net.leave()
		await get_tree().scene_changed
		await _frames(30)
		ok = _check(ok, get_tree().current_scene.scene_file_path == Net.MENU_SCENE and Net.mode == Net.Mode.OFFLINE, "returned to the menu")
	print("MENU CHECK: ", "PASS" if ok else "FAIL")
	get_tree().quit(0 if ok else 1)


func _check(ok: bool, cond: bool, what: String) -> bool:
	print(("  ok   " if cond else "  FAIL ") + what)
	return ok and cond


func _frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame
