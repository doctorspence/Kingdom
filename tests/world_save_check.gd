extends Node
## Is the host's world written when the host leaves or closes the game? Two steps, two copies:
##   ... --script res://tests/run.gd -- world_save_check play <leave|quit|close>
##   ... --script res://tests/run.gd -- world_save_check verify <leave|quit|close>
## play: host the real open world, change a flag, the time and drop a pile, then
##   leave = back to the menu through Net.leave(); quit = get_tree().quit();
##   close = the window's close request, then quit.
## verify: read the world file back and compare. Throw-away save folder only.

const ROOT := "user://test_saves_world_save_check"
var step := "play"
var mode := "leave"
var _t := 0.0
var _stage := 0


func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	step = args[1] if args.size() > 1 else "play"
	mode = args[2] if args.size() > 2 else "leave"
	SaveSystem.test_root = ROOT
	Net.save_settings_enabled = true
	Net.settings_path = ROOT.path_join("settings.cfg")
	Audio.settings_path = ROOT.path_join("settings.cfg")
	Net.player_name = "World Check"
	Net.world_name = "zz_world_check"
	if step == "verify":
		_verify()
		return
	_wipe()
	DirAccess.make_dir_recursive_absolute(ROOT)
	Net.world_scene = Net.REALM_SCENE
	Net.host_game()
	get_tree().create_timer(80.0).timeout.connect(func() -> void:
		print("RESULT play timeout")
		get_tree().quit(3))


func _physics_process(delta: float) -> void:
	if step != "play":
		return
	_t += delta
	var me := get_tree().get_first_node_in_group(&"local_player") as Player
	var dn := get_tree().get_first_node_in_group(&"day_night") as DayNight
	var session := get_tree().get_first_node_in_group(&"game_session")
	if _stage == 0 and me and dn and session and _t > 3.0:
		_stage = 1
		_t = 0.0
		WorldState.flags[&"zz_world_check"] = true
		dn.time = 0.77
		var id := 900001
		Loot._host_piles[id] = {"owner": 1, "name": "Dead Check", "items": [], "coins": 5, "souls": 0,
				"where": me.global_position, "expires": Time.get_ticks_msec() + 600000}
		var want: Dictionary = session.world_data()
		var f := FileAccess.open(ROOT.path_join("expected.json"), FileAccess.WRITE)
		f.store_string(JSON.stringify(want))
		f.close()
		print("RESULT play expects zone=%s time=%.2f piles=%d flag=%s" % [want.zone, dn.time, want.piles.size(), want.flags.has("zz_world_check")])
	elif _stage == 1 and _t > 1.0:
		_stage = 2
		if mode == "leave":
			Net.leave()
		elif mode == "close":
			get_tree().root.propagate_notification(NOTIFICATION_WM_CLOSE_REQUEST)
			get_tree().quit()
		else:
			get_tree().quit()
	elif _stage == 2 and _t > 4.0:
		get_tree().quit()  # (leave: the menu is up, the world should be on disk now)


func _verify() -> void:
	var ok := FileAccess.file_exists(ROOT.path_join("expected.json"))
	var want: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(ROOT.path_join("expected.json"))) if ok else {}
	var got := SaveSystem.load_world("zz_world_check")
	print("RESULT verify %s: world file %s" % [mode, "found" if not got.is_empty() else "MISSING"])
	var flag: bool = got.get("flags", {}).has("zz_world_check")
	var time_ok := absf(float(got.get("time", {}).get("time", -1.0)) - 0.77) < 0.001
	var zone_ok: bool = not got.is_empty() and str(got.get("zone")) == str(want.get("zone", "?"))
	var piles_ok: bool = (got.get("piles", []) as Array).size() == (want.get("piles", []) as Array).size() and (got.get("piles", []) as Array).size() > 0
	print("RESULT verify %s: flag=%s time=%s zone=%s (%s) piles=%s" % [mode, flag, time_ok, zone_ok, got.get("zone"), piles_ok])
	var pass_ := ok and flag and time_ok and zone_ok and piles_ok
	print("RESULT verify %s %s" % [mode, "PASS" if pass_ else "FAIL"])
	_wipe()
	get_tree().quit(0 if pass_ else 1)


func _wipe() -> void:
	for sub in ["characters", "worlds", ""]:
		var d := ROOT.path_join(sub) if sub != "" else ROOT
		var dir := DirAccess.open(d)
		if dir:
			for f in dir.get_files():
				DirAccess.remove_absolute(d.path_join(f))
			if sub != "":
				DirAccess.remove_absolute(d)
	DirAccess.remove_absolute(ROOT)
