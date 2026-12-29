extends Node
## Does a guest keep their progress when they leave, or when the host's game closes? Two copies,
## host and guest, each with its own throw-away save folder and disposable characters
## ("Host Check", "Guest Check"); the real saves and settings are never touched.
##   ... --script res://tests/run.gd -- guest_save_check host leave
##   ... --script res://tests/run.gd -- guest_save_check guest leave
## second word: leave (the guest quits to the menu) or drop (the host closes the game)

var role := "host"
var mode := "leave"
var root := ""
var _t := 0.0
var _stage := 0


func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	role = args[1] if args.size() > 1 else "host"
	mode = args[2] if args.size() > 2 else "leave"
	root = "user://test_saves_guest_check_" + role
	_wipe()
	SaveSystem.test_root = root
	DirAccess.make_dir_recursive_absolute(root)
	Net.save_settings_enabled = true
	Net.world_scene = Net.REALM_SCENE  # the real open world, so world saving is exercised
	Net.settings_path = root.path_join("settings.cfg")
	Audio.settings_path = root.path_join("settings.cfg")
	Net.player_name = "Host Check" if role == "host" else "Guest Check"
	# A character on disk first, like a returning player: level 2 for both.
	SaveSystem.save_character({"name": Net.player_name, "class": String(Classes.ALL[1].id), "level": 2})
	if role == "host":
		Net.host_game()
	else:
		Net.join_game("127.0.0.1")
	get_tree().create_timer(90.0).timeout.connect(func() -> void:
		print("RESULT %s timeout" % role)
		_finish(3))


func _saved_level() -> int:
	return int(SaveSystem.load_character(Net.player_name).get("level", -1))


func _physics_process(delta: float) -> void:
	_t += delta
	var me := get_tree().get_first_node_in_group(&"local_player") as Player
	var players := get_tree().get_nodes_in_group(&"player")
	if _stage == 0 and me and players.size() >= 2:
		_stage = 1
		_t = 0.0
		me.stats.level = 7  # progress made since the last save
		print("RESULT %s joined, level now %d, on disk %d" % [role, me.stats.level, _saved_level()])
	elif _stage == 1 and _t > 3.0:
		_stage = 2
		_t = 0.0
		if role == "guest" and mode == "leave":
			Net.leave()
		elif role == "host" and mode == "drop":
			Net.leave()
	elif _stage == 2 and _t > 4.0:
		var lvl := _saved_level()
		var worlds := DirAccess.get_files_at(root.path_join("worlds")) if DirAccess.dir_exists_absolute(root.path_join("worlds")) else PackedStringArray()
		print("RESULT %s level on disk after: %d (expected 7); world files in this copy's folder: %s" % [role, lvl, worlds])
		# Whoever left (the guest, or the host in "drop") must have kept the progress; a host who
		# is still playing in "leave" only saves at its next autosave, so nothing is expected of it.
		var left := role == "guest" or mode == "drop"
		var good := (lvl == 7 or not left) and not (role == "guest" and not worlds.is_empty())
		print("RESULT %s %s" % [role, "PASS" if good else "FAIL"])
		_finish(0 if good else 1)


func _finish(code: int) -> void:
	_wipe()
	get_tree().quit(code)


func _wipe() -> void:
	for sub in ["characters", "worlds", ""]:
		var d := root.path_join(sub) if sub != "" else root
		var dir := DirAccess.open(d)
		if dir:
			for f in dir.get_files():
				DirAccess.remove_absolute(d.path_join(f))
			if sub != "":
				DirAccess.remove_absolute(d)
	DirAccess.remove_absolute(root)
