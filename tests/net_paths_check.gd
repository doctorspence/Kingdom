extends Node
## The Martial paths over the network: a host and one joining player ("a") who uses the
## abilities on the host's enemy. Run both on this PC, the host first:
##   ... --script res://tests/run.gd -- net_paths_check host
##   ... --script res://tests/run.gd -- net_paths_check a
## Each machine prints "RESULT <role> <name>=PASS|FAIL ..." lines.

const SPOT := Vector3(30, 0, -30)  # open ground, away from the arena's walls

var role := "host"
var me: Player
var enemy: Enemy
var step := 0
var _was_blessed := false  # the host, at some time


func _init() -> void:
	name = "NetPathsCheck"


func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	role = args[1] if args.size() > 1 else "host"
	Net.player_name = "Host" if role == "host" else "Alda"
	if role == "host":
		Net.host_game()
	else:
		Net.join_game("127.0.0.1")
	get_tree().create_timer(75.0).timeout.connect(func() -> void:
		print("RESULT %s timeout=FAIL" % role)
		get_tree().quit(3))
	while get_tree().get_nodes_in_group(&"player").size() < 2:
		await get_tree().physics_frame
	me = get_tree().get_first_node_in_group(&"local_player") as Player
	enemy = get_tree().current_scene.get_node("Enemies/Marauder") as Enemy
	if role == "host":
		(get_tree().current_scene.get_node("Enemies/Marauder2") as Node3D).global_position = Vector3(-60, 0, -60)
		enemy.data = enemy.data.duplicate()
		enemy.data.guard_after_hits = 0
		enemy.data.reflex_block_chance = 0.0
		enemy.data.dodge_roll_chance = 0.0
		await _seconds(2.0)
		_reset()
		print("host stands %.0f m from the enemy" % me.global_position.distance_to(enemy.global_position))
		_go.rpc()


## The joiner says it has just done something; the host looks at its enemy.
@rpc("any_peer", "call_remote", "reliable")
func _did(what: String) -> void:
	await _seconds(0.5)
	var f := _friend()
	match what:
		"ready":
			_res("friend_path_seen", f.stats.subclass != null and f.stats.subclass.id == &"subclass_rogue", f.net_subclass)
		"vanish":
			_res("vanish_reaches_host_enemy", f.is_hidden() and enemy.target != f and enemy.state != Enemy.State.CHASE,
					"hidden %s, enemy %s, after %s" % [f.is_hidden(), Enemy.State.keys()[enemy.state], enemy.target.player_name if enemy.target else "nobody"])
			# with a friend in plain sight, it turns on the friend instead
			enemy.global_position = SPOT
			me.global_position = SPOT + Vector3(0, 0.05, 6.0)
			enemy.model.face_instantly(Vector3.BACK)
			enemy.target = f
			enemy._set_state(Enemy.State.CHASE)
			await _seconds(0.5)
			_res("it_turns_on_the_visible_friend", f.is_hidden() and enemy.target == me,
					"hidden %s, after %s" % [f.is_hidden(), enemy.target.player_name if enemy.target else "nobody"])
		"bolt":
			_res("disease_bolt_hurts_and_poisons", enemy.health < enemy.max_health and (enemy.effects.buildup[Effects.Status.POISON] > 15.0 or enemy.effects.poison_left > 0.0)
					and not f.is_hidden(), "health %.0f / %.0f, hidden %s" % [enemy.health, enemy.max_health, f.is_hidden()])
		"entangle":
			_res("roots_hold_host_enemy", enemy.effects.move_mult() < 0.1, "speed x%.2f" % enemy.effects.move_mult())
			_res("host_sees_the_roots", CombatFx.world().get_children().any(func(n: Node) -> bool: return n.get(&"kind") == &"roots"), "")
		"darkness":
			_res("darkness_on_host_enemy", enemy.effects.has_mod(&"engulfed") and enemy.health < enemy.max_health, "")
			var lost := []
			for shaken in [true, false]:
				if not shaken:
					enemy.effects.remove_mod(&"engulfed")
				enemy.global_position = f.global_position + Vector3(0, 0, -1.2)
				var had := f.health
				enemy.arrow_hit_player(f, 0, enemy.global_position)
				await _seconds(1.5)
				lost.append(had - f.health)
			_res("darkness_protects_the_joiner", lost[1] > 0.0 and absf(lost[0] / lost[1] - 0.85) < 0.04, "lost %.1f weakened, %.1f not" % lost)
		"killed":
			# Life Tap, first rank: 0.8% of about 180 health, paid once.
			_res("joiner_paid_for_the_kill", enemy.state == Enemy.State.DEAD and f.health > 41.0 and f.health < 42.2, "enemy %s, health 40 -> %.1f" % [Enemy.State.keys()[enemy.state], f.health])
		"pitch":
			_res("pitch_arrow_burns_host_enemy", enemy.effects.has_mod(&"burning") and enemy.health < enemy.max_health, "health %.0f / %.0f" % [enemy.health, enemy.max_health])
		"cold":
			_res("cold_arrow_freezes_host_enemy", enemy.effects.move_mult() < 0.1, "speed x%.2f" % enemy.effects.move_mult())
		"bash":
			_res("shield_bash_stuns_host_enemy", enemy.state in [Enemy.State.STAGGER, Enemy.State.PARRIED], Enemy.State.keys()[enemy.state])
		"friends":
			_res("vanish_hides_the_friend", me.effects.has_mod(&"shadowed") and me.is_hidden(), "")
			_res("ancestral_call_reaches_the_friend", me.effects.has_mod(&"ancestral_call") and me.effects.product("damage_dealt") > 1.15, "x%.2f" % me.effects.product("damage_dealt"))
			_res("healing_reaches_the_friend", me.health > 40.0 + me.max_health() * 0.3, "40 -> %.0f of %.0f" % [me.health, me.max_health()])
			_res("blessed_reaches_the_friend", _was_blessed, "")
		"done":
			_quit.rpc()
			await _seconds(0.3)
			get_tree().quit(0)
			return
	_reset()
	if what == "darkness":
		enemy.health = 1.0  # the next blow kills
	if what == "bash":
		me.health = 40.0  # something to heal
	_go.rpc()


func _physics_process(_delta: float) -> void:
	_was_blessed = _was_blessed or (me != null and me.effects.has_mod(&"blessed"))


func _reset() -> void:
	me.global_position = Vector3(-60, 0.05, 60)  # the host keeps well out of it
	enemy.effects.clear_all()
	enemy.health = enemy.max_health
	enemy.global_position = SPOT
	enemy._spawn.origin = SPOT
	enemy.velocity = Vector3.ZERO
	enemy._set_state(Enemy.State.CHASE)
	enemy.target = _friend()
	enemy._cooldown = 999.0
	enemy._awareness[1] = 1.0  # it noticed the host once, before the host walked off


@rpc("authority", "call_remote", "reliable")
func _quit() -> void:
	get_tree().quit(0)


## The joiner's turn: the next thing on the list.
@rpc("authority", "call_remote", "reliable")
func _go() -> void:
	step += 1
	match step:
		1:
			_become(&"subclass_rogue")
			await _seconds(0.5)
			_did.rpc_id(1, "ready")
		2:
			await _use(&"vanish")
			_did.rpc_id(1, "vanish")
		3:
			await _use(&"disease_bolt")
			_did.rpc_id(1, "bolt")
		4:
			_become(&"subclass_ranger")
			await _use(&"entangle")
			_did.rpc_id(1, "entangle")
		5:
			_become(&"subclass_rogue")
			await _use(&"engulfing_darkness")
			_did.rpc_id(1, "darkness")
		6:
			me.health = 40.0
			me.global_position = SPOT + Vector3(0, 0.05, 1.8)
			me.model.face_instantly(Vector3.FORWARD)
			await _seconds(0.3)
			for down in [true, false]:
				var ev := InputEventAction.new()
				ev.action = &"light_attack"
				ev.pressed = down
				Input.parse_input_event(ev)
				await get_tree().physics_frame
			await _seconds(1.0)
			_did.rpc_id(1, "killed")
		7:
			_become(&"subclass_ranger", 10)
			var bow := ItemDB.make_item(ItemDB.get_item(&"item_steel_bow"), 5, 0)
			me.inventory.add_item(bow)
			me.inventory.equip(bow.uid, "main1")
			me._refresh_gear()
			await _use(&"pitch_arrow")
			_did.rpc_id(1, "pitch")
		8:
			await _use(&"cold_arrow")
			_did.rpc_id(1, "cold")
		9:
			_become(&"subclass_knight", 10)
			var got := {}
			for id: StringName in [&"item_steel_dagger", &"item_kite_shield"]:
				got[id] = ItemDB.make_item(ItemDB.get_item(id), 5, 0)
				me.inventory.add_item(got[id])
				me.inventory.equip(got[id].uid, "main1" if id == &"item_steel_dagger" else "off1")
			me._refresh_gear()
			me.global_position = SPOT + Vector3(0, 0.05, 1.7)
			me.model.face_instantly(Vector3.FORWARD)
			await _seconds(0.4)
			print("bash: ", _try(&"shield_slam"))
			await _seconds(0.1)
			_did.rpc_id(1, "bash")
		10:
			var host := get_tree().get_nodes_in_group(&"player").filter(func(x: Node) -> bool: return x != me)[0] as Player
			for way: Array in [[&"subclass_warrior", &"ancestral_call"], [&"subclass_knight", &"healing"], [&"subclass_rogue", &"vanish"]]:
				_become(way[0], 10)
				me.global_position = host.global_position + Vector3(2, 0.05, 0)
				await _seconds(0.5)
				print("for the friend: ", _try(way[1]))
				await _seconds(0.9)
			_did.rpc_id(1, "friends")
		11:
			_did.rpc_id(1, "done")


func _become(path: StringName, rank := 1) -> void:
	me._set_class(Classes.by_id(&"class_headsman"))
	me.clear_subclass()
	me.set_level(25)
	me.choose_subclass(path)
	for n in me.stats.subclass.skills:
		me.stats.skills[n.id] = mini(rank, n.max_rank)
	me.caster.refill()


## Uses an ability by name ("vanish").
func _try(what: StringName) -> bool:
	var all := me.stats.abilities()
	for i in all.size():
		if all[i].id == StringName("ability_%s" % what):
			return me.caster.try_use(i)
	return false


func _use(what: StringName) -> void:
	me.global_position = SPOT + Vector3(0, 0.05, 3.0)
	me.model.face_instantly(Vector3.FORWARD)
	me.camera_rig.yaw = 0.0
	me.reset_physics_interpolation()
	await _seconds(0.4)
	print("used %s: %s" % [what, _try(what)])
	await _seconds(0.6)


func _friend() -> Player:
	for x in get_tree().get_nodes_in_group(&"player"):
		if (x as Player).player_name == "Alda":
			return x as Player
	return null


func _seconds(s: float) -> void:
	for i in ceili(s * Engine.physics_ticks_per_second):
		await get_tree().physics_frame


func _res(label: String, ok: bool, detail: String) -> void:
	print("RESULT %s %s=%s %s" % [role, label, "PASS" if ok else "FAIL", detail])
