extends Node
## A real host loads the streamed world, leaves it, then opens it again.
## Use tests/run.gd -- realm_save_check --nointro with APPDATA under build/.

var failures := 0


func _ready() -> void:
	_run.call_deferred()


func _check(ok: bool, label: String) -> void:
	print(("ok    " if ok else "FAIL  ") + label)
	if not ok:
		failures += 1


func _host() -> Player:
	if Net.host_game() != OK:
		return null
	for i in 1800:
		await get_tree().process_frame
		var p := get_tree().get_first_node_in_group(&"local_player") as Player
		if p:
			await get_tree().create_timer(0.5).timeout
			return p
	return null


func _run() -> void:
	var build := ProjectSettings.globalize_path("res://build/").simplify_path().trim_suffix("/") + "/"
	if not OS.get_user_data_dir().simplify_path().begins_with(build) or "--nointro" not in OS.get_cmdline_user_args():
		print("Use an isolated profile under build/ and pass --nointro.")
		get_tree().quit(2)
		return
	Net.port = 31678
	Net.player_name = "Realm tester %d" % OS.get_process_id()
	Net.world_name = "Realm check %d" % OS.get_process_id()
	Net.world_scene = Net.REALM_SCENE
	Net.save_settings_enabled = true
	var p := await _host()
	if not p:
		get_tree().quit(2)
		return
	WorldState.set_flag(&"test_opened", true)
	Loot.create_death_pile(Net.player_name, [], 37, 0, p.global_position + Vector3.RIGHT * 3.0)
	_check(Loot.save_piles().size() == 1, "the host dropped a pile")
	Net.leave()
	await get_tree().scene_changed
	var saved := SaveSystem.load_world(Net.world_name)
	_check(saved.get("zone") == "tithelands", "leaving saved the host's zone")
	_check(saved.get("flags", {}).get("test_opened", false), "leaving saved the world flag")
	_check(saved.get("piles", []).size() == 1, "leaving saved the pile")
	WorldState.reset()
	p = await _host()
	_check(p != null and WorldState.get_flag(&"test_opened"), "reopening restored the world flag")
	var piles := Loot.save_piles()
	_check(piles.size() == 1 and piles[0].coins == 37, "reopening restored exactly one 37-coin pile")
	Net.leave()
	await get_tree().scene_changed
	print("Realm save check complete, %d problem(s)" % failures)
	get_tree().quit(1 if failures else 0)
