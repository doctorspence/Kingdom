extends Node
## Does a friend's game see the Watcher as the host does: bow or sword in his hands, the boss bar only once blows are traded?
## Two copies, host first:  ... --headless --script res://tests/run.gd -- net_watcher_check host   (then: guest)

var role := "host"
var failures := 0


func _ready() -> void:
	role = OS.get_cmdline_user_args()[1]
	Net.player_name = role
	get_tree().create_timer(90.0).timeout.connect(func() -> void:
		print("  FAIL (%s) timeout" % role)
		get_tree().quit(3))
	if role == "host":
		Net.host_game()
	else:
		Net.join_game("127.0.0.1")
	_run.call_deferred()


func _check(what: String, ok: bool) -> void:
	print("  %s (%s) %s" % ["ok  " if ok else "FAIL", role, what])
	failures += int(not ok)


func _wait(s: float) -> void:
	await get_tree().create_timer(s).timeout


var _step := 0


## The friend's copy is done with this step (the two wait for each other: a busy computer can't upset it).
@rpc("any_peer", "call_remote", "reliable")
func _tell(step: int) -> void:
	_step = step


func _told(step: int) -> void:
	await _until(func() -> bool: return _step >= step)


func _until(so: Callable, most := 30.0) -> void:
	var t := 0.0
	while not so.call() and t < most:
		await get_tree().process_frame
		t += get_process_delta_time()


func _friend() -> Player:
	for n in get_tree().get_nodes_in_group(&"player"):
		if not n.is_multiplayer_authority():
			return n
	return null


func _run() -> void:
	while get_tree().get_nodes_in_group(&"player").size() < 2:
		await get_tree().process_frame
	var world := get_tree().current_scene
	var spawner := MultiplayerSpawner.new()
	spawner.name = "HunterSpawner"
	world.add_child(spawner)
	spawner.spawn_path = NodePath("../Enemies")
	spawner.add_spawnable_scene("res://game/enemies/watcher.tscn")
	await _wait(3.0)
	var him: Watcher
	if role == "host":
		him = (load("res://game/enemies/watcher.tscn") as PackedScene).instantiate()
		him.name = "Hunter"
		him.position = Vector3(20, 0, 20)
		world.get_node("Enemies").add_child(him, true)
		him.set_physics_process(false)   # stands still: only what it tells friends matters here
		await _told(1)
		him.target = get_tree().get_first_node_in_group(&"local_player") as Player
		him.state = Enemy.State.CHASE
		him._met = true
		him._wield(true)
		him._write_net_state()
		await _told(2)
		him._wield(false)
		await _told(3)
		var friend := _friend()
		await _until(func() -> bool: return friend.net_stolen != &"" and (him.model as WatcherModel).has_taken())
		_check("the host hears what he has of a friend's, and shows it", friend.net_stolen != &"" and (him.model as WatcherModel).has_taken())
		him._die()
		await _until(func() -> bool: return friend.net_stolen == &"" and friend.net_main != &"")
		_check("he fell: the friend has it back", friend.net_stolen == &"" and friend.net_main != &"")
		await _told(4)
	else:
		await _until(func() -> bool: return world.get_node_or_null("Enemies/Hunter") != null)
		him = world.get_node("Enemies/Hunter") as Watcher
		await _wait(1.0)
		_check("while he watches: sword, and no boss bar", not him.net_bow and not him.net_engaged and him.model.aimed_weapon() != &"bow")
		_tell.rpc_id(1, 1)
		await _until(func() -> bool: return him.net_engaged and him.net_bow)
		_check("then the boss bar, and the bow in his hands", him.net_engaged and him.model.aimed_weapon() == &"bow" and not (him.model as WatcherModel)._on_back.has("bow"))
		_tell.rpc_id(1, 2)
		await _until(func() -> bool: return not him.net_bow)
		_check("then the sword again, the bow on his back", him.model.aimed_weapon() != &"bow" and (him.model as WatcherModel)._on_back.has("bow"))
		var me := get_tree().get_first_node_in_group(&"local_player") as Player
		var mine := me.inventory.main_hand().uid
		me._last_foe = him
		me._last_foe_at = me._clock
		me._robbed_by(me._recent_foe())
		me.inventory.changed.emit()
		_check("he takes a friend's weapon", me.inventory.main_hand() == null and me.inventory.stolen.get("uid") == mine)
		_tell.rpc_id(1, 3)
		await _until(func() -> bool: return me.inventory.stolen.is_empty())
		_check("...and it is back in the friend's hand when he falls", me.inventory.stolen.is_empty() and me.inventory.main_hand() != null and me.inventory.main_hand().uid == mine)
		await _wait(1.0)
		_tell.rpc_id(1, 4)
		await _wait(0.3)
	print("net_watcher_check (%s): %s" % [role, "ALL PASSED" if failures == 0 else "FAILED"])
	get_tree().quit(failures)
