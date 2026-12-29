extends Node
## The bugs found in the December 25 scan that need the whole open world: a world last saved in
## Highcrown, hosted, with the Tithelands (and its camp) loading second. Throw-away saves only.
##   ... --headless --script res://tests/run.gd -- realm_fixes_check

const ROOT := "user://test_saves_realm_fixes_check"
const WORLD := "zz_realm_fixes"
var failures := 0
var realm: Node


func _ready() -> void:
	_run.call_deferred()


func _check(what: String, ok: bool) -> void:
	print(("  ok   " if ok else "  FAIL ") + what)
	if not ok:
		failures += 1


func _s(t: float) -> void:
	await get_tree().create_timer(t).timeout


func _load_zone(id: String) -> void:
	realm.call(&"ensure", id, 200.0)
	while not realm.call(&"is_loaded", id):
		await get_tree().process_frame
	await _s(0.3)


func _run() -> void:
	get_tree().create_timer(170.0).timeout.connect(func() -> void:
		print("REALM FIXES CHECK: FAIL (timeout)")
		get_tree().quit(3))
	SaveSystem.test_root = ROOT
	Net.save_settings_enabled = true
	Net.settings_path = ROOT.path_join("settings.cfg")
	Audio.settings_path = ROOT.path_join("settings.cfg")
	DirAccess.make_dir_recursive_absolute(ROOT)
	SaveSystem.save_world({"name": WORLD, "zone": "highcrown", "flags": {"camp_claimed": true}, "time": {}, "piles": []})
	Net.world_name = WORLD
	Net.world_scene = Net.REALM_SCENE
	Net.character = {"class": &"class_bulwark", "body": 0, "color": 0, "face": ""}
	Net.host_game()
	var me: Player = null
	while me == null:
		await get_tree().process_frame
		me = get_tree().get_first_node_in_group(&"local_player") as Player
	await _s(1.0)
	realm = get_tree().current_scene
	me.set_physics_process(false)
	await _load_zone("tithelands")
	_check("Highcrown loaded first, then the Tithelands (%s)" % str(realm.get(&"zones").keys()), realm.get(&"zones").keys()[0] == "highcrown")
	await _camp(me)
	await _chests()

	# Leaving with the chat line open: the world is saved, and the next game listens to your keys.
	var hud: Node = realm.find_children("Hud", "", true, false)[0]
	WorldState.set_flag(&"zz_probe", true)
	hud._open_chat()
	Net.leave()
	await _s(1.0)
	_check("a flag set just before leaving is in the world's save", SaveSystem.load_world(WORLD).get("flags", {}).has("zz_probe"))
	_check("leaving with the chat line open: no longer typing", not Net.typing)
	_wipe(ROOT)
	print("REALM FIXES CHECK: ", "PASS" if failures == 0 else "FAILED (%d)" % failures)
	get_tree().quit(mini(failures, 1))


func _camp(me: Player) -> void:
	var camp := get_tree().get_first_node_in_group(&"camp") as Camp
	var ground := (realm.get(&"zones")["tithelands"] as Node).get_node("Terrain") as ZoneTerrain
	var p := camp.global_position + Vector3(8, 0, 8)
	_check("the camp stands on its own zone's ground (%.1f, really %.1f)" % [camp._ground(p.x, p.z), ground.ground_y(p)],
			absf(camp._ground(p.x, p.z) - ground.ground_y(p)) < 0.05)
	var root := camp.raids._root()
	_check("raiders belong to the camp's zone (%s)" % root.get_path(), (realm.get(&"zones")["tithelands"] as Node).is_ancestor_of(root))
	camp.raids.start_raid(4)
	await get_tree().physics_frame
	var near := INF
	var far := 0.0
	var off := 0.0
	for e in camp.raids.raiders:
		var d := e.global_position.distance_to(camp.global_position)
		near = minf(near, d)
		far = maxf(far, d)
		off = maxf(off, absf(e.global_position.y - ground.ground_y(e.global_position)))
	_check("raiders come from %.0f to %.0f m away, on the ground (%.1f m off at most)" % [near, far, off],
			camp.raids.raiders.size() == 4 and near > 40.0 and far < 100.0 and off < 1.5)
	camp.raids.end_raid(&"fled")
	# Esc in the camp upgrades closes everything; its own Close button goes back to the shrine menu.
	var hud: Node = realm.find_children("Hud", "", true, false)[0]
	hud._on_menu_requested(&"shrine", camp)
	hud._shrine_camp()
	hud._close_panels()
	_check("Esc in the camp upgrades closes every menu", not hud._any_panel_open())
	hud._on_menu_requested(&"shrine", camp)
	hud._shrine_camp()
	hud._camp_panel.close_panel()
	_check("...and its Close button goes back to the shrine menu", hud._shrine_menu.visible)
	hud._close_panels()


func _chest(path: NodePath) -> LootChest:
	return (realm.get(&"zones")["tithelands"] as Node).get_node_or_null(path) as LootChest


func _chests() -> void:
	var zone: Node = realm.get(&"zones")["tithelands"]
	var paths: Array[NodePath] = []
	for n in get_tree().get_nodes_in_group(&"respawn_on_rest"):
		if n is LootChest and zone.is_ancestor_of(n):
			paths.append(zone.get_path_to(n))
	_check("the Tithelands have a chest to try (%d)" % paths.size(), not paths.is_empty())
	_chest(paths[0])._net_open()
	await _s(0.8)
	realm.call(&"_let_go", "tithelands")
	await _s(0.5)
	await _load_zone("tithelands")
	_check("a chest you opened is still empty when its zone comes back", _chest(paths[0]).opened
			and absf(_chest(paths[0])._lid.rotation_degrees.x) > 30.0)
	realm.call(&"_let_go", "tithelands")
	await _s(0.5)
	var shrine := get_tree().get_nodes_in_group(&"interactables").filter(func(n: Node) -> bool: return n is Shrine)[0] as Shrine
	shrine._respawn_enemies()  # someone rests in Highcrown
	await _load_zone("tithelands")
	_check("...and after a rest far away it is full again", not _chest(paths[0]).opened)


func _wipe(dir: String) -> void:
	for sub in DirAccess.get_directories_at(dir):
		_wipe(dir.path_join(sub))
	for f in DirAccess.get_files_at(dir):
		DirAccess.remove_absolute(dir.path_join(f))
	DirAccess.remove_absolute(dir)
