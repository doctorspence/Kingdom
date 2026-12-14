extends Node
## 3-player network check. Run three copies of the game:
##   ... --script res://tests/run.gd -- net_check host
##   ... --script res://tests/run.gd -- net_check a
##   ... --script res://tests/run.gd -- net_check b
## They connect over 127.0.0.1, follow the same timeline, and print
## "RESULT ..." lines that are compared afterwards.

var role := "host"
var me: Player
var enemy: Enemy
var started := false
var t := 0.0
var _done := {}
var _chat_seen := false
var _min_stamina := 999.0
var _bag := 0
var _coins := 0


func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	role = args[1] if args.size() > 1 else "host"
	Net.player_name = {"host": "Host", "a": "Alda", "b": "Bryn"}[role]
	Net.chat_received.connect(func(sender: String, text: String, _sys: bool) -> void:
		if text == "hello from A":
			_chat_seen = true
			print("RESULT %s chat_from=%s" % [role, sender]))
	if role == "host":
		Net.host_game()
	else:
		Net.join_game("127.0.0.1")
	Loot.roll_offered.connect(func(id: int, _item: ItemInstance, _s: float) -> void:
		var choice: int = {"host": Loot.Choice.PASS, "a": Loot.Choice.NEED, "b": Loot.Choice.GREED}[role]
		print("RESULT %s roll_offered=true" % role)
		Loot.choose(id, choice))
	get_tree().create_timer(80.0).timeout.connect(func() -> void:
		print("RESULT %s timeout=true" % role)
		get_tree().quit(3))


func _physics_process(delta: float) -> void:
	if _weather == null and get_tree().current_scene:
		_add_weather()  # as soon as the arena exists, before a join message can arrive
	var players := get_tree().get_nodes_in_group(&"player")
	if not started:
		if players.size() >= 3:
			started = true
			me = get_tree().get_first_node_in_group(&"local_player") as Player
			enemy = get_tree().current_scene.get_node("Enemies/Marauder") as Enemy
			print("RESULT %s players=%d" % [role, players.size()])
			_add_camp()
			if role == "host":
				print("RESULT host enemy_max_health=%d" % enemy.max_health)
		return
	t += delta
	if me and t > 10.0 and t < 13.0:
		_min_stamina = minf(_min_stamina, me.stamina)
	var b := _player_named("Bryn")
	var a := _player_named("Alda")

	if role == "host":
		if t < 40.0:
			_host_keep_enemy_still(b)
		_at(1.0, func() -> void:
			(get_tree().current_scene.get_node("Enemies/Marauder2") as Node3D).global_position = Vector3(60, 0, 60))
		_at(5.0, func() -> void: print("RESULT host enemy_health_after_A_hit=%d" % enemy.health))
		_at(6.0, func() -> void: _host_force_attack_on(b))
		_at(9.0, func() -> void: print("RESULT host sees_B_health=%d" % b.health))
		_at(10.6, func() -> void: _host_force_attack_on(b))
		_at(14.5, func() -> void: _host_force_attack_on(b))
		_at(17.0, func() -> void: print("RESULT host sees_B_state=%s" % Player.State.keys()[b.state]))
		_at(22.0, func() -> void: print("RESULT host sees_B_state_after_revive=%s" % Player.State.keys()[b.state]))
		_at(25.0, func() -> void:
			# One guaranteed Rare piece of the marauder's own gear (its axe), so a Need/Greed roll opens.
			var rich: EnemyLoot = ItemDB.enemy_loot(enemy.data.id).duplicate()
			var axe := LootEntry.new()
			axe.item = rich.main_hand
			axe.chance = 1.0
			axe.rarity = ItemInstance.Rarity.RARE
			var sig: Array[LootEntry] = [axe]
			var none: Array[LootEntry] = []
			rich.signature = sig
			rich.materials = none
			rich.consumables = none
			rich.equipment_chance = 0.0
			rich.uncommon_chance = 0.0
			ItemDB.set_enemy_loot(enemy.data.id, rich)
			enemy.global_position = Vector3(3, 0, -3)
			enemy.health = 0.0
			enemy._die())
		_at(31.0, func() -> void: print("RESULT host drops_after_pickup=%d" % Loot.drop_count()))
	if role != "host":
		_at(0.5, func() -> void: print("RESULT %s starts_at_spawn=%s health=%d" % [role, str(me.global_position.z > 10.0), me.health]))
	if role == "a":
		_at(1.0, func() -> void: _place(me, Vector3(0, 0.05, 2.2), Vector3.FORWARD))
		_at(3.0, func() -> void: _tap("light_attack"))
		_at(5.0, func() -> void: print("RESULT a sees_enemy_health=%d" % enemy.health))
		_at(17.5, func() -> void:
			_place(me, b.global_position + Vector3(0.8, 0, 0.5), Vector3.LEFT)
			Input.action_press("interact"))
		_at(21.5, func() -> void: Input.action_release("interact"))
		_at(22.0, func() -> void: print("RESULT a flasks_after_revive=%d" % me.flasks))
		_at(23.0, func() -> void: Net.send_chat("hello from A"))
		_at(29.5, func() -> void:
			_bag = me.inventory.backpack.items.size()
			_coins = me.inventory.coins
			for d in Loot.drops():
				d.call(&"interact", me))
		_at(30.5, func() -> void: print("RESULT a got_won_item=%s got_coins=%s" % [str(me.inventory.backpack.items.size() == _bag + 1), str(me.inventory.coins > 0)]))
		_at(33.0, func() -> void:
			_coins = me.inventory.coins
			print("RESULT a sees_bryn_pile=%s" % str(Loot.pile_count() == 1))
			for p in Loot.piles():
				p.call(&"interact", me))
		_at(34.5, func() -> void: print("RESULT a kept_none_of_bryns_coins=%s" % str(me.inventory.coins == _coins)))
	elif role == "b":
		_at(1.0, func() -> void: _place(me, Vector3(6, 0.05, 0), Vector3.FORWARD))
		_at(9.0, func() -> void: print("RESULT b own_health_after_hit=%d" % me.health))
		_at(10.0, func() -> void: Input.action_press("block"))
		_at(13.0, func() -> void:
			Input.action_release("block")
			print("RESULT b health_after_block=%d stamina_used=%s" % [me.health, str(_min_stamina < me.tuning.max_stamina - 5.0)]))
		_at(14.0, func() -> void: me.health = 1.0)
		_at(17.0, func() -> void: print("RESULT b state=%s" % Player.State.keys()[me.state]))
		_at(22.0, func() -> void: print("RESULT b state_after_revive=%s health=%d" % [Player.State.keys()[me.state], me.health]))
		_at(28.5, func() -> void:
			_bag = me.inventory.backpack.items.size()
			for d in Loot.drops():
				d.call(&"interact", me))
		_at(29.4, func() -> void: print("RESULT b took_alda_item=%s got_coins=%s" % [str(me.inventory.backpack.items.size() > _bag), str(me.inventory.coins > 0)]))
		_at(31.0, func() -> void:
			me.inventory.coins = 77
			me._die())
		_at(35.5, func() -> void: print("RESULT b coins_back_after_alda_recovered=%s (coins %d)" % [str(me.inventory.coins == 77), me.inventory.coins]))
	_at(40.0, func() -> void: print("RESULT %s chat_seen=%s" % [role, str(_chat_seen)]))

	# --- The camp: claimed by the host, raided, seen by everyone --------------------------
	if role == "host":
		_at(41.0, func() -> void:
			me.inventory.coins = 300
			print("RESULT host camp_claim=%s" % ("ok" if camp.claim(me) == "" else "refused")))
		_at(43.0, func() -> void: camp.raids.start_raid(3))
		_at(50.0, func() -> void: camp.raids.end_raid(&"fled"))
	# --- Weather: the host picks a state, every guest sees the same one -----------------------
	if role == "host":
		_at(3.0, func() -> void: _weather.set_weather(DayNight.WEATHER_STORM))
	_at(8.0, func() -> void: print("RESULT %s weather_synced=%s (weather %d)" % [role, str(_weather.weather == DayNight.WEATHER_STORM and DayNight.raining), _weather.weather]))
	_at(42.5, func() -> void: print("RESULT %s camp_claimed=%s" % [role, str(camp.is_claimed())]))
	_at(47.0, func() -> void:
		print("RESULT %s raid_active=%s raiders_seen=%d strength=%d messages=%d" % [role, str(camp.raids.active), _raiders_seen(), int(camp.raids.strength), _camp_messages]))
	_at(52.0, func() -> void:
		print("RESULT %s raid_over=%s raiders_left=%d" % [role, str(not camp.raids.active), _raiders_seen()])
		if role != "host":
			get_tree().quit(0))
	# The host stays a little longer, so the others never lose their world mid-check.
	_at(56.0, func() -> void: get_tree().quit(0))


## Run `action` once, the first frame after `time` seconds.
func _at(time: float, action: Callable) -> void:
	if t >= time and not _done.has(time):
		_done[time] = true
		action.call()


func _host_keep_enemy_still(b: Player) -> void:
	if enemy.state == Enemy.State.ATTACK:
		return
	enemy.target = null
	enemy._cooldown = 999.0
	enemy._set_state(Enemy.State.IDLE)
	var spot := Vector3(0, 0, 0) if t < 5.5 else b.global_position + Vector3(0, -0.05, -2.2)
	if t > 17.0:
		spot = Vector3(-10, 0, -10)  # out of the way for the revive
	enemy.global_position = spot
	enemy.model.face_instantly(Vector3.BACK)


func _host_force_attack_on(p: Player) -> void:
	enemy.global_position = p.global_position + Vector3(0, -0.05, -2.2)
	enemy.model.face_instantly(p.global_position - enemy.global_position)
	enemy.target = p
	enemy.start_attack(0)


func _player_named(n: String) -> Player:
	for x in get_tree().get_nodes_in_group(&"player"):
		if (x as Player).player_name == n:
			return x as Player
	return null


func _place(p: Player, where: Vector3, facing: Vector3) -> void:
	p.global_position = where
	p.model.face_instantly(facing)
	p.camera_rig.yaw = atan2(-facing.x, -facing.z)
	p.reset_physics_interpolation()


func _tap(action: StringName) -> void:
	var e := InputEventAction.new()
	e.action = action
	e.pressed = true
	Input.parse_input_event(e)
	var r := InputEventAction.new()
	r.action = action
	r.pressed = false
	Input.parse_input_event.call_deferred(r)


var camp: Camp
var _camp_messages := 0


## A camp in the test arena, and a spawner so raiders appear for everyone (the
## real zone has both already).
func _add_camp() -> void:
	var scene := get_tree().current_scene
	var spawner := MultiplayerSpawner.new()
	spawner.name = "RaidSpawner"
	scene.add_child(spawner)
	spawner.spawn_path = NodePath("../Enemies")
	for kind in ["marauder", "zealot", "hound"]:
		spawner.add_spawnable_scene("res://game/enemies/%s.tscn" % kind)
	var shrine: Node3D = (load("res://game/world/shrine.tscn") as PackedScene).instantiate()
	shrine.set_script(load("res://game/world/camp.gd"))
	shrine.set(&"shrine_name", "Camp Hearth")
	shrine.set(&"shrine_id", &"camp")
	shrine.name = "Camp"  # the same name on every machine, like in the real level
	scene.add_child(shrine)
	shrine.global_position = Vector3(0, 0, -60)
	camp = shrine as Camp
	camp.raids.enemies_root = scene.get_node("Enemies")
	camp.raids.message.connect(func(_t: String) -> void: _camp_messages += 1)


var _weather: DayNight


## The test arena has no DayNight; every machine adds one at the same path (the real zones have one).
func _add_weather() -> void:
	if _weather:
		return
	_weather = DayNight.new()
	_weather.name = "DayNight"
	get_tree().current_scene.add_child(_weather)
	# DayNight keeps its colour grade (a 3D texture) in a static; let it go at exit, or Godot
	# reports "resources still in use" and the runner counts that ERROR line as a failure.
	_weather.tree_exited.connect(func() -> void: DayNight._grade = null)


func _raiders_seen() -> int:
	var n := 0
	for e in get_tree().get_nodes_in_group(&"enemies"):
		if String(e.name).begins_with("Raider_") and (e as Enemy).state != Enemy.State.DEAD:
			n += 1
	return n
