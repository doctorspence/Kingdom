extends Node
## Autosave must not pile up exploration pollers: after many autosaves the local player
## still has exactly one timer that calls _explore. Uses its own throw-away save folder.
##   Godot_console.exe --headless --path . --script res://tests/run.gd -- autosave_check

const TEST_ROOT := "user://test_saves_autosave_check"


func _ready() -> void:
	_run.call_deferred()


func _explorers(player: Node) -> int:
	var n := 0
	for t in player.find_children("*", "Timer", false, false):
		for c in (t as Timer).timeout.get_connections():
			if (c["callable"] as Callable).get_method() == &"_explore":
				n += 1
	return n


func _run() -> void:
	SaveSystem.test_root = TEST_ROOT
	var menu: Control = load("res://game/ui/main_menu.tscn").instantiate()
	get_tree().root.add_child(menu)
	await get_tree().process_frame
	menu._select(-1)
	menu._name_edit.text = "Autosave Check"
	menu._class_id = Classes.ALL[1].id
	menu._enter_world()
	for i in 240:
		await get_tree().process_frame
	var player := get_tree().get_first_node_in_group(&"local_player")
	var ok := player != null
	print(("  ok   " if ok else "  FAIL ") + "the world loaded with a local player")
	if player:
		var before := _explorers(player)
		for i in 5:
			player._autosave()
		var after := _explorers(player)
		var good := before == 1 and after == 1
		ok = ok and good
		print(("  ok   " if good else "  FAIL ") + "one exploration poller before (%d) and after 5 autosaves (%d)" % [before, after])
	SaveSystem.test_root = ""
	for sub in ["characters", "worlds"]:
		var d := DirAccess.open(TEST_ROOT.path_join(sub))
		if d:
			for f in d.get_files():
				DirAccess.remove_absolute(TEST_ROOT.path_join(sub).path_join(f))
			DirAccess.remove_absolute(TEST_ROOT.path_join(sub))
	DirAccess.remove_absolute(TEST_ROOT)
	print("AUTOSAVE CHECK: ", "PASS" if ok else "FAIL")
	get_tree().quit(0 if ok else 1)
