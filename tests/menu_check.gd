extends Node
## The main menu starts a game: pick "Create New Character", name it, Enter World,
## and the world loads with that character (hosting, as playing alone does).
##   Godot_console.exe --headless --path . --script res://tests/run.gd -- menu_check


func _ready() -> void:
	_run.call_deferred()


const TEST_ROOT := "user://test_saves_menu_check"


func _run() -> void:
	# Own throw-away save folder: this check never reads or writes the real saves.
	_wipe(TEST_ROOT)
	SaveSystem.test_root = TEST_ROOT
	SaveSystem.save_character({"name": "Menu Taken", "level": 1})
	var menu: Control = load("res://game/ui/main_menu.tscn").instantiate()
	get_tree().root.add_child(menu)
	await _frames(10)
	var ok := true
	# A name you already use is refused.
	menu._select(-1)
	if true:
		menu._name_edit.text = "Menu Taken"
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
	SaveSystem.test_root = ""
	_wipe(TEST_ROOT)
	print("MENU CHECK: ", "PASS" if ok else "FAIL")
	get_tree().quit(0 if ok else 1)


func _check(ok: bool, cond: bool, what: String) -> bool:
	print(("  ok   " if cond else "  FAIL ") + what)
	return ok and cond


func _frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame


## Delete the check's own save folder (never anything else).
func _wipe(root: String) -> void:
	if not root.begins_with("user://test_saves_"):
		return
	for sub in ["characters", "worlds"]:
		var d := DirAccess.open(root.path_join(sub))
		if d:
			for f in d.get_files():
				DirAccess.remove_absolute(root.path_join(sub).path_join(f))
			DirAccess.remove_absolute(root.path_join(sub))
	DirAccess.remove_absolute(root)
