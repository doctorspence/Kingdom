extends Node
## Does a friend's game know that a boss is fighting and in its second phase, and does it build
## the blows of that phase? Two copies, host first:
##   ... --headless --script res://tests/run.gd -- net_boss_phase_check host
##   ... --headless --script res://tests/run.gd -- net_boss_phase_check guest
## (tests/run_net_boss_phase_check.ps1 starts both.)

const BOSSES := ["harl", "tallow", "hc_odo_vane", "hc_aldous_grey", "hc_aubrecht", "hc_vigil_knight"]
var role := "host"
var failures := 0


func _ready() -> void:
	role = OS.get_cmdline_user_args()[1]
	Net.player_name = role
	get_tree().create_timer(60.0).timeout.connect(func() -> void:
		print("NET BOSS PHASE CHECK (%s): FAIL (timeout)" % role)
		get_tree().quit(3))
	if role == "host":
		Net.host_game()
	else:
		Net.join_game("127.0.0.1")
	_run.call_deferred()


func _check(what: String, ok: bool) -> void:
	print(("  ok   " if ok else "  FAIL ") + what)
	if not ok:
		failures += 1


func _run() -> void:
	while get_tree().get_nodes_in_group(&"player").size() < 2:
		await get_tree().process_frame
	var world := get_tree().current_scene
	var spawner := MultiplayerSpawner.new()
	spawner.name = "BossSpawner"
	world.add_child(spawner)
	spawner.spawn_path = NodePath("../Enemies")
	for id in BOSSES:
		spawner.add_spawnable_scene("res://game/enemies/%s.tscn" % id)
	await get_tree().create_timer(3.0).timeout
	var list: Array[Enemy] = []
	if role == "host":
		var me := get_tree().get_first_node_in_group(&"local_player") as Player
		for i in BOSSES.size():
			var b := (load("res://game/enemies/%s.tscn" % BOSSES[i]) as PackedScene).instantiate() as Enemy
			b.name = "Boss_" + BOSSES[i]
			b.position = Vector3(40, 0, 40 - i * 16)
			world.get_node("Enemies").add_child(b, true)
			b.set_physics_process(false)  # stands still: only what it tells friends matters here
			list.append(b)
		await get_tree().create_timer(3.0).timeout
		for b in list:
			b.target = me
			b.state = Enemy.State.CHASE
			b._phase = 2
			b._write_net_state()
		await get_tree().create_timer(6.0).timeout
	else:
		while list.size() < BOSSES.size():
			await get_tree().process_frame
			list.clear()
			for id in BOSSES:
				var b := world.get_node_or_null("Enemies/Boss_" + id) as Enemy
				if b:
					list.append(b)
		_check("before the change every boss is in phase 1", list.all(func(b: Enemy) -> bool: return b.net_phase == 1 and not b.net_engaged))
		await get_tree().create_timer(6.0).timeout
		for b in list:
			_check("%s: heard that it fights (%s) and its phase (%d)" % [b.name, b.net_engaged, b.net_phase], b.net_engaged and b.net_phase == 2)
			var wrong := 0
			for i in b.data.phase2_attacks.size():
				if b.make_hit(i).attack != b.data.phase2_attacks[i]:
					wrong += 1
			_check("%s: %d of %d phase 2 blows are the wrong ones" % [b.name, wrong, b.data.phase2_attacks.size()], wrong == 0)
			_check("%s: wears its phase 2 colour" % b.name, b._tinted)
	print("NET BOSS PHASE CHECK (%s): %s" % [role, "PASS" if failures == 0 else "FAILED (%d)" % failures])
	get_tree().quit(mini(failures, 1))
