extends Node
## A night raid in the open world with Highcrown loaded too, and loaded first (you started there, or a friend is still
## up at the castle). The raiders must belong to the camp's own zone, start 40 to 100 m from the camp (they used to
## come out hundreds of metres away, by the other zone), and all reach it. (tests/raid_march_check.gd tries every
## direction.)
##   Godot_console --headless --fixed-fps 60 --path . --script res://tests/run.gd -- raid_realm_check

var _fails := 0


func _ready() -> void:
	_run.call_deferred()


func _ok(cond: bool, what: String) -> void:
	print(("  ok    " if cond else "  FAIL  ") + what)
	if not cond:
		_fails += 1


func _run() -> void:
	print("raid_realm_check")
	Net.world_scene = Net.REALM_SCENE
	Net.start_zone = "highcrown"
	_ok(Net.host_game() == OK, "host started")
	var me: Player
	for i in 1800:
		await get_tree().physics_frame
		me = get_tree().get_first_node_in_group(&"player") as Player
		if me:
			break
	var realm := get_tree().current_scene
	await _frames(120)
	_ok(me != null and realm.call(&"is_loaded", "highcrown"), "you start in Highcrown (%s)" % [realm.get(&"zones").keys()])
	me.process_mode = Node.PROCESS_MODE_DISABLED
	me.global_position = Vector3(40, 90, 128)
	realm.call(&"ensure", "highcrown", 6000.0)
	realm.call(&"ensure", "tithelands", 6000.0)
	for i in 7200:
		await get_tree().physics_frame
		if realm.call(&"is_loaded", "tithelands"):
			break
	await _frames(300)
	var camp := get_tree().get_first_node_in_group(&"camp") as Camp
	_ok(camp != null, "the Tithelands and its camp came second")
	if camp == null:
		return _end()
	me.global_position = camp.global_position + Vector3.UP * 45.0
	WorldState.set_flag(Camp.FLAG_CLAIMED, true)
	WorldState.set_flag(Camp.FLAG_COLD, false)
	for n in get_tree().get_nodes_in_group(&"enemies"):
		if (n as Node3D).global_position.distance_to(camp.global_position) < 120.0:
			n.queue_free()  # only the march is tested here
	await _frames(5)
	var raids := camp.raids
	_ok(realm.call(&"is_loaded", "highcrown"), "Highcrown is still loaded")
	var first := (get_tree().get_first_node_in_group(&"spawn_directors") as SpawnDirector).enemies_root
	_ok(not (realm.get(&"zones")["tithelands"] as Node).is_ancestor_of(first),
			"and its enemies come first in the list (%s, at %s)" % [first.get_path(), first.global_position])
	var root := raids._root()
	_ok((realm.get(&"zones")["tithelands"] as Node).is_ancestor_of(root), "raiders belong to the camp's zone (%s)" % root.get_path())
	raids._rng.seed = 3
	raids.start_raid(6)
	var list: Array = raids.raiders.duplicate()
	var near := INF
	var far := 0.0
	for e: Enemy in list:
		var d := e.global_position.distance_to(camp.global_position)
		near = minf(near, d)
		far = maxf(far, d)
	_ok(near > 40.0 and far < 100.0, "they start %.0f to %.0f m from the camp" % [near, far])
	var there := {}
	var frames := 0
	while frames < 120 * 60 and there.size() < list.size():
		await get_tree().physics_frame
		frames += 1
		raids.strength = 100.0
		for i in list.size():
			if is_instance_valid(list[i]) and not there.has(i):
				var off: Vector3 = list[i].global_position - camp.global_position
				if Vector2(off.x, off.z).length() <= CampRaids.DRAIN_RADIUS:
					there[i] = snappedf(frames / 60.0, 0.1)
	_ok(there.size() == list.size(), "every raider reaches the camp (%d of %d, seconds %s)" % [there.size(), list.size(), there.values()])
	raids.end_raid(&"fled")
	_end()


func _frames(n: int) -> void:
	for i in n:
		await get_tree().physics_frame


func _end() -> void:
	print("%s: %d problem(s)" % ["PASS" if _fails == 0 else "FAIL", _fails])
	get_tree().quit(1 if _fails > 0 else 0)
