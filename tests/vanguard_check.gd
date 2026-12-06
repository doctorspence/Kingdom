extends Node
## Automated Vanguard check: Shield Bash (2x weapon damage, knockdown chance, works
## with or without a shield, the shove clip) and the tank's extra health and armor.
##   ... --headless --script res://tests/run.gd -- vanguard_check

var player: Player
var enemy: Enemy
var failures := 0


func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	var scene: Node = load("res://levels/sandbox/combat_test.tscn").instantiate()
	get_tree().root.add_child(scene)
	await _frames(20)
	player = get_tree().get_first_node_in_group(&"player") as Player
	enemy = scene.get_node("Enemies/Marauder") as Enemy
	var enemy2 := scene.get_node("Enemies/Marauder2") as Node3D
	enemy2.global_position = Vector3(60, 0, 60)

	var vanguard := Classes.by_id(&"class_bulwark")
	var bash: AbilityData = vanguard.abilities[0]
	_check("Shield Bash hits for 2x weapon damage (x%.1f)" % bash.attack.damage_mult, is_equal_approx(bash.attack.damage_mult, 2.0))
	_check("Shield Bash has a high knockdown chance (%d%%)" % roundi(bash.knockdown_chance * 100.0), bash.knockdown_chance >= 0.7)
	_check("Shield Bash no longer needs a shield", not bash.needs_shield)
	_check("the shove clip exists", player.model._anim.has_animation(&"cut/Guard_Shove"))

	# --- Health and armor ---------------------------------------------------------
	var tank := CharacterStats.new(vanguard)
	var martial := CharacterStats.new(Classes.by_id(&"class_headsman"))
	var mystic := CharacterStats.new(Classes.by_id(&"class_lamplighter"))
	for s in [tank, martial, mystic]:
		s.level = 10
	print("level 10 health: Vanguard %d, Martial %d, Mystic %d" % [tank.max_health(), martial.max_health(), mystic.max_health()])
	_check("Vanguard has the most health", tank.max_health() > martial.max_health() and tank.max_health() > mystic.max_health())
	_check("Vanguard armor counts 15%% more (%d -> %d)" % [tank.armor(), tank.effective_armor()],
			is_equal_approx(tank.effective_armor(), tank.armor() * 1.15))
	_check("other classes' armor counts as it is", is_equal_approx(martial.effective_armor(), martial.armor()))
	# The same blow, the same armor number: the Vanguard takes less.
	var blow := 100.0
	var tank_takes := blow * (1.0 - HitInfo.armor_reduction(60.0 * 1.15, 10))
	var other_takes := blow * (1.0 - HitInfo.armor_reduction(60.0, 10))
	print("a 100 blow on 60 armor: Vanguard takes %.1f, others %.1f" % [tank_takes, other_takes])

	# --- Knockdown odds (host rolls) --------------------------------------------------
	var downs := 0
	for i in 200:
		enemy.reset_from_rest()
		enemy.health = 10000.0
		var hit := HitInfo.new()
		hit.damage = 1.0
		hit.origin = enemy.global_position + Vector3(0, 0, 1)
		hit.knockdown_chance = bash.knockdown_chance
		enemy._apply_hit(hit)
		if enemy.state == Enemy.State.PARRIED:
			downs += 1
	_check("knockdowns land about 75%% of the time (%d of 200)" % downs, downs > 125 and downs < 175)

	# --- The bash itself, with a shield and without -------------------------------------
	for with_shield in [true, false]:
		await _setup(20)
		if not with_shield:
			player.inventory.unequip("off%d" % player.inventory.active_set)
			player._refresh_gear()
			await _frames(2)
		var label := "with a shield" if with_shield else "without a shield"
		_check("setup %s (shield: %s)" % [label, player.shield != null], (player.shield != null) == with_shield)
		var hp := enemy.health
		var expected := player.weapon_damage() * 2.0 * (1.0 - HitInfo.armor_reduction(enemy.armor(), player.level()))
		var used := player.caster.try_use(0)
		await _frames(2)
		var anim := player.model.current_anim()
		await _wait_down(1.2)
		var lost := hp - enemy.health
		print("bash %s: anim %s, lost %.1f (2x weapon after armor = %.1f), state %s" % [label, anim, lost, expected, Enemy.State.keys()[enemy.state]])
		_check("Shield Bash %s: used, plays the shove" % label, used and anim == &"cut/Guard_Shove")
		_check("Shield Bash %s: hits for about 2x weapon damage or more (%.1f vs %.1f)" % [label, lost, expected], lost >= expected * 0.85)

	print("PASS: 0 problem(s)" if failures == 0 else "FAIL: %d problem(s)" % failures)
	get_tree().quit(1 if failures > 0 else 0)


## Fresh Vanguard facing a fresh, alerted Marauder 2 m away.
func _setup(lvl: int) -> void:
	player._set_class(Classes.by_id(&"class_bulwark"))
	player._give_starting_gear()
	player.set_level(lvl)
	player.caster.refill()
	player.effects.clear_all()
	player.respawn()
	await _frames(2)
	player.global_position = Vector3(0, 0.05, 0)
	player.model.face_instantly(Vector3.FORWARD)
	player.camera_rig.yaw = 0.0
	player.reset_physics_interpolation()
	enemy.reset_from_rest()
	enemy.global_position = Vector3(0, 0, -2.0)
	enemy.model.face_instantly(Vector3.BACK)
	enemy.reset_physics_interpolation()
	await _frames(2)


func _wait_down(seconds: float) -> void:
	for i in ceili(seconds * 60.0):
		await get_tree().physics_frame


func _check(what: String, ok: bool) -> void:
	print(("ok    " if ok else "FAIL  ") + what)
	if not ok:
		failures += 1


func _frames(n: int) -> void:
	for i in n:
		await get_tree().physics_frame
