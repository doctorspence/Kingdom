extends Node
## Leaving the open world while a zone is still loading must not leave detached scene trees behind.
## Counts orphan nodes (nodes outside any tree) before and after.
##   Godot_console.exe --headless --path . --script res://tests/run.gd -- travel_orphan_check

const TEST_ROOT := "user://test_saves_travel_orphan_check"


func _ready() -> void:
	_run.call_deferred()


func _orphans() -> int:
	return int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT))


func _frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame


func _run() -> void:
	SaveSystem.test_root = TEST_ROOT  # nothing here may touch the real saves
	await _frames(5)
	var base := _orphans()
	var realm: Node = load("res://levels/realm/realm.tscn").instantiate()
	get_tree().root.add_child(realm)
	await _frames(30)
	realm.call(&"ensure", "highcrown")
	realm.call(&"ensure", "sallow_mire")
	await _frames(3)  # loading has started, parts are still waiting to be added
	var pending := 0
	for id in realm.get(&"_parts"):
		pending += (realm.get(&"_parts")[id] as Array).size()
	print("  zones still loading: %s, parts waiting: %d" % [realm.get(&"_parts").keys(), pending])
	get_tree().root.remove_child(realm)  # the player quits to the menu / travels away mid-load
	realm.queue_free()
	await _frames(10)
	var left := _orphans() - base
	print("  orphan nodes left behind: %d (before the check: %d)" % [left, base])
	var ok := pending > 0 and left <= 0
	if pending == 0:
		print("  FAIL  nothing was loading, the check proves nothing")
	print("TRAVEL ORPHAN CHECK: ", "PASS" if ok else "FAIL")
	SaveSystem.test_root = ""
	get_tree().quit(0 if ok else 1)
