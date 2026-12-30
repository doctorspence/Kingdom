extends Node
## Automated class check: every ability of all three classes, plus XP,
## leveling, talents, status effects and threat.
##   ... --headless --script res://tests/run.gd -- class_check

var player: Player
var enemy: Enemy
var enemy2: Enemy
var failures := 0


func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	var scene: Node = load("res://levels/sandbox/combat_test.tscn").instantiate()
	get_tree().root.add_child(scene)
	await _frames(20)
	player = get_tree().get_first_node_in_group(&"player") as Player
	enemy = scene.get_node("Enemies/Marauder") as Enemy
	enemy2 = scene.get_node("Enemies/Marauder2") as Enemy
	enemy2.global_position = Vector3(60, 0, 60)
	# No lucky blocks or rolls: here they only have to take the hit (combat_check tests reflexes).
	for e: Enemy in [enemy, enemy2]:
		e.data = e.data.duplicate()
		e.data.guard_after_hits = 0
		e.data.reflex_block_chance = 0.0
		e.data.dodge_roll_chance = 0.0


	# --- XP and levels -------------------------------------------------------
	await _setup("class_bulwark", 1)
	enemy.health = 1.0
	await _tap("light_attack")
	await _seconds(1.0)
	_check("killing a Marauder gives XP and a level (level %d, xp %d)" % [player.stats.level, player.stats.xp],
			player.stats.level == 2 and player.stats.xp == 120 - 100)
	player.set_level(10)
	_check("level 10: more health than level 1 (%d)" % player.max_health(), player.max_health() > 130.0)

	# --- Unlocks: abilities at levels 2, 4 and 6, three per class -------------------
	for cid in ["class_headsman", "class_bulwark", "class_lamplighter"]:
		var cd := Classes.by_id(StringName(cid))
		var levels: Array = []
		for a in cd.abilities:
			levels.append(a.unlock_level)
		var want: Array = [1, 4, 6] if cid == "class_lamplighter" else [2, 4, 6]  # Arcane Surge is known from the start
		_check("%s has exactly three abilities, unlocking at %s (%s)" % [cd.display_name, str(want), str(levels)],
				levels == want)
	await _setup("class_lamplighter", 1)
	_check("Locked abilities refuse (Mend at level 1)", not player.caster.try_use(1))
	_check("Arcane Surge is usable at level 1", player.caster.why_not(player.stats.class_data.abilities[0]) == "")
	player.set_level(2)
	_check("Level 2 unlocks the first ability", player.caster.why_not(player.stats.class_data.abilities[0]) == "")
	_check("Level 2 does not unlock the second", player.caster.why_not(player.stats.class_data.abilities[1]) != "")
	player.set_level(10)
	_check("Level 10 still has all three (no abilities lost)", player.stats.class_data.abilities.size() == 3
			and player.stats.ability_unlocked(player.stats.class_data.abilities[2]))

	# --- Martial -------------------------------------------------------------------
	await _setup("class_headsman", 20)
	_check("Martial has a two-handed greatsword", player.weapon.two_handed and player.shield == null)
	enemy.global_position = Vector3(3.0, 0, -6.0)  # ahead and off to the side
	var ehp := enemy.health
	var start := player.global_position
	player.caster.try_use(0)  # Lunge
	await _seconds(0.1)
	var inv := player.is_invulnerable()
	await _seconds(0.9)
	_check("Lunge closes on the target and hits it (moved %.1f m, hp %d -> %d)" % [start.distance_to(player.global_position), ehp, enemy.health],
			start.distance_to(player.global_position) > 3.0 and enemy.health < ehp)
	_check("Lunge: invulnerable at the start", inv)
	await _setup("class_headsman", 20)
	enemy2.global_position = Vector3(-1.6, 0, 1.6)  # behind you
	enemy2.reset_physics_interpolation()
	ehp = enemy.health
	var e2hp := enemy2.health
	player.caster.try_use(1)  # Whirlwind
	await _seconds(1.4)
	_check("Whirlwind hits enemies in front AND behind (%d -> %d, %d -> %d)" % [ehp, enemy.health, e2hp, enemy2.health],
			enemy.health < ehp and enemy2.health < e2hp)
	_park_enemy2()
	await _setup("class_headsman", 20)
	player.caster.try_use(2)  # Battle Fury
	await _seconds(0.7)
	_check("Battle Fury: more damage and faster attacks (x%.2f dmg, x%.2f speed)" % [player.effects.product("damage_dealt"), player.effects.product("attack_speed")],
			player.effects.product("damage_dealt") > 1.2 and player.effects.product("attack_speed") > 1.2)
	_check("Battle Fury has a cooldown", player.caster.cooldown_left(player.stats.class_data.abilities[2]) > 30.0)

	# --- Vanguard --------------------------------------------------------------------
	await _setup("class_bulwark", 20)
	_check("Vanguard has a shield and sword", player.shield != null and player.weapon.id == &"weapon_rusty_sword")
	for i in 10:  # a 75% chance each time
		player.caster.try_use(0)  # Shield Bash
		await _wait_state(Enemy.State.PARRIED, 1.2)
		if enemy.state == Enemy.State.PARRIED:
			break
		await _setup("class_bulwark", 20)
	_check("Shield Bash knocks the Marauder off balance, open to a riposte (%s)" % Enemy.State.keys()[enemy.state], enemy.state == Enemy.State.PARRIED)
	await _setup("class_bulwark", 20)
	enemy.global_position = Vector3(0, 0, -6.0)
	enemy2.global_position = Vector3(0, 0, -9.0)
	enemy2.reset_physics_interpolation()
	ehp = enemy.health
	e2hp = enemy2.health
	player.caster.try_use(1)  # Shield Throw
	await _seconds(0.5)
	_check("Shield Throw: the shield is away (no blocking)", player.effects.any("shield_away"))
	await _seconds(1.5)
	_check("Shield Throw hits both enemies in its path (%d -> %d, %d -> %d)" % [ehp, enemy.health, e2hp, enemy2.health],
			enemy.health < ehp and enemy2.health < e2hp)
	await _seconds(2.0)
	_check("Shield Throw: the shield comes back", not player.effects.any("shield_away"))
	# Far from the world origin too: the range is measured from the thrower.
	_park_enemy2()
	await _setup("class_bulwark", 20)
	var far := Vector3(400, 0, 300)
	var ground := StaticBody3D.new()
	var shape := CollisionShape3D.new()
	shape.shape = WorldBoundaryShape3D.new()
	ground.add_child(shape)
	scene.add_child(ground)
	var homes: Array[Transform3D] = [enemy._spawn, enemy2._spawn]
	player.global_position = far + Vector3(0, 0.05, 0)
	player.reset_physics_interpolation()
	enemy._spawn.origin = far + Vector3(0, 0, -6.0)  # or they give up and walk home
	enemy2._spawn.origin = far + Vector3(0, 0, -9.0)
	enemy.reset_from_rest()
	enemy2.reset_from_rest()
	await _frames(5)
	ehp = enemy.health
	e2hp = enemy2.health
	player.caster.try_use(1)
	await _seconds(2.0)
	_check("Shield Throw works far from the origin (%d -> %d, %d -> %d)" % [ehp, enemy.health, e2hp, enemy2.health],
			enemy.health < ehp and enemy2.health < e2hp)
	await _seconds(2.0)
	enemy._spawn = homes[0]
	enemy2._spawn = homes[1]
	ground.queue_free()
	_park_enemy2()
	await _setup("class_bulwark", 20)
	player.effects.clear_all()
	player.caster.try_use(2)  # Iron Resolve
	await _seconds(0.6)
	_check("Iron Resolve: less damage and poise taken (x%.2f, x%.2f)" % [player.effects.damage_taken_mult(), player.effects.product("poise_taken")],
			player.effects.damage_taken_mult() < 0.65 and player.effects.product("poise_taken") < 0.5)
	var icons := StatusIcons.new()
	icons.refresh(player.effects)
	player.effects.add_mod(&"slow", 3.0, {"move": 0.7})
	player.effects.add_mod(&"wading", 0.25, {"move": 0.8})
	icons.refresh(player.effects)
	_check("Buff/debuff icons: Iron Resolve and a slow show, wading does not (%d)" % icons.count(), icons.count() == 2)
	icons.free()
	await _setup("class_bulwark", 1)
	_check("Shield Bash is locked at level 1", not player.caster.try_use(0))

	# --- Mystic ----------------------------------------------------------------------
	await _setup("class_lamplighter", 20)
	_check("Mystic starts full of Mana (%d)" % player.caster.resource, player.caster.resource >= 99.0)
	enemy.global_position = Vector3(0, 0, -8.0)
	ehp = enemy.health
	player.caster.try_use(0)  # Arcane Surge (a short channel, then the wave)
	await _seconds(0.15)
	_check("Arcane Surge: nothing is paid while channelling (Mana %d)" % player.caster.resource,
			player.caster.resource >= 99.0 and player.caster.cooldown_left(player.stats.class_data.abilities[0]) <= 0.0)
	await _seconds(1.3)
	_check("Arcane Surge damages the enemy (%d -> %d), costs 20 Mana (%d) and starts its cooldown" % [ehp, enemy.health, player.caster.resource],
			enemy.health < ehp and player.caster.resource < 85.0 and player.caster.resource > 78.0
			and player.caster.cooldown_left(player.stats.class_data.abilities[0]) > 1.0)
	await _setup("class_lamplighter", 20)
	player.health = 30.0
	player.caster.try_use(1)  # Mend (nobody else is here, so it heals you)
	await _seconds(0.8)
	_check("Mend heals you with no friend in front (hp 30 -> %.1f)" % player.health, player.health > 70.0)
	await _setup("class_lamplighter", 20)
	player.caster.try_use(2)  # Hex
	await _seconds(0.8)
	_check("Hex curses the enemy (less damage dealt, more taken)",
			enemy.effects.has_mod(&"hex") and enemy.effects.product("damage_dealt") < 0.8 and enemy.effects.damage_taken_mult() > 1.15)
	await _setup("class_lamplighter", 20)
	player.caster.resource = 0.0
	_check("Mystic abilities need Mana", not player.caster.try_use(1))

	# --- Talents and threat ----------------------------------------------------------
	await _setup("class_lamplighter", 9)
	var reservoir: TalentData = player.stats.class_data.talents[0]
	var keen: TalentData = player.stats.class_data.talents[1]
	var steady: TalentData = player.stats.class_data.talents[4]
	_check("Row 2 talent locked with 0 points spent", not player.stats.can_pick(steady))
	player.stats.pick(reservoir)
	player.stats.pick(keen)
	_check("Keen Mind: Arcane Surge x1.25", absf(player.stats.mod_mult("arcane_bolt_damage_mult") - 1.25) < 0.01)
	_check("Talent points: 3 at level 9, 1 left", player.stats.talent_points_total() == 3 and player.stats.talent_points_free() == 1)
	var bulwark := await _light_hit_threat("class_bulwark")
	var headsman := await _light_hit_threat("class_headsman")
	# (Per hit the gap is smaller: the Martial's greatsword hits harder than the sword.)
	_check("Vanguard makes far more threat for the same damage (%.1fx vs %.1fx)" % [bulwark.y, headsman.y],
			bulwark.y > headsman.y * 2.0 and headsman.y > 0.0)
	_check("...and more per hit, even against a greatsword (%.0f vs %.0f)" % [bulwark.x, headsman.x], bulwark.x > headsman.x)

	print("\n%s: %d problem(s)" % ["PASS" if failures == 0 else "FAIL", failures])
	get_tree().quit(1 if failures > 0 else 0)


## One light attack, never a critical: x = the threat it made, y = threat per point of damage.
func _light_hit_threat(class_id: String) -> Vector2:
	await _setup(class_id, 5)
	var crit_was := player.weapon.crit_chance
	player.weapon.crit_chance = -10.0
	var before := enemy.health
	await _tap("light_attack")
	await _seconds(0.8)
	player.weapon.crit_chance = crit_was
	var made: float = enemy.threat.get(1, 0.0)
	return Vector2(made, made / maxf(before - enemy.health, 0.01))


## Put the second Marauder back out of the way, fresh.
func _park_enemy2() -> void:
	enemy2.reset_from_rest()
	enemy2.global_position = Vector3(60, 0, 60)
	enemy2.reset_physics_interpolation()


## Fresh player of a class and level facing a fresh, passive Marauder 2 m away.
func _setup(class_id: String, lvl: int) -> void:
	player._set_class(Classes.by_id(StringName(class_id)))
	player._give_starting_gear()
	player.set_level(lvl)
	player.caster.refill()
	player.effects.clear_all()
	await _setup_keep()


func _setup_keep() -> void:
	player.respawn()
	await _frames(2)
	player.global_position = Vector3(0, 0.05, 0)
	player.model.face_instantly(Vector3.FORWARD)
	player.camera_rig.yaw = 0.0
	player.reset_physics_interpolation()
	if player.stats.class_data.resource_kind == ClassData.ResourceKind.OIL:
		player.caster.resource = player.stats.resource_max()
	enemy.reset_from_rest()
	enemy.global_position = Vector3(0, 0, -2.0)
	enemy.model.face_instantly(Vector3.BACK)
	enemy.reset_physics_interpolation()
	enemy.target = player
	enemy._set_state(Enemy.State.CHASE)
	enemy._cooldown = 999.0
	await _frames(10)


func _force_attack(index: int) -> void:
	enemy.model.face_instantly(player.global_position - enemy.global_position)
	enemy.target = player
	enemy.start_attack(index)
	await get_tree().physics_frame


func _wait_state(s: Enemy.State, seconds: float) -> void:
	for i in ceili(seconds * 60.0):
		if enemy.state == s:
			return
		await get_tree().physics_frame


func _aim_embers_at(where: Vector3) -> void:
	for n in CombatFx.world().get_children():
		if n.get_script() == load("res://game/classes/ember.gd"):
			n.set(&"to", where)


func _move_areas_to(where: Vector3) -> void:
	for n in CombatFx.world().get_children():
		if n.get_script() == load("res://game/classes/area_effect.gd"):
			(n as Node3D).global_position = where


func _tap(action: StringName) -> void:
	var e := InputEventAction.new()
	e.action = action
	e.pressed = true
	Input.parse_input_event(e)
	await get_tree().physics_frame
	var r := InputEventAction.new()
	r.action = action
	r.pressed = false
	Input.parse_input_event(r)


func _frames(n: int) -> void:
	for i in n:
		await get_tree().physics_frame


func _seconds(s: float) -> void:
	await _frames(ceili(s * Engine.physics_ticks_per_second))


func _check(label: String, ok: bool) -> void:
	print("%s  %s" % ["ok  " if ok else "FAIL", label])
	if not ok:
		failures += 1
