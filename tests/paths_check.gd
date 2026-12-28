extends Node
## Automated check of the four Martial paths (Knight, Warrior, Ranger, Assassin):
## the skill trees as data, the point rules, saving, the Talents page, and what
## every ability and every kind of passive does in the arena. One path at a time:
##   ... --headless --script res://tests/run.gd -- paths_check [rules|knight|warrior|ranger|assassin]
## With no name it runs them all.

const PATHS: Array[StringName] = [&"subclass_knight", &"subclass_warrior", &"subclass_ranger", &"subclass_rogue"]

var player: Player
var enemy: Enemy
var enemy2: Enemy
var failures := 0


func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	var args := OS.get_cmdline_user_args()
	var only := args[1] if args.size() > 1 else ""
	var scene: Node = load("res://levels/sandbox/combat_test.tscn").instantiate()
	get_tree().root.add_child(scene)
	await _frames(20)
	player = get_tree().get_first_node_in_group(&"player") as Player
	enemy = scene.get_node("Enemies/Marauder") as Enemy
	enemy2 = scene.get_node("Enemies/Marauder2") as Enemy
	for e: Enemy in [enemy, enemy2]:  # they only have to take the hit: no lucky blocks or rolls
		e.data = e.data.duplicate()
		e.data.guard_after_hits = 0
		e.data.reflex_block_chance = 0.0
		e.data.dodge_roll_chance = 0.0
		e.data.max_health = 4000.0
	for part in ["rules", "knight", "warrior", "ranger", "assassin"]:
		if only == "" or only == part:
			print("--- %s" % part)
			await call("_%s" % part)
	print("\n%s: %d problem(s)" % ["PASS" if failures == 0 else "FAIL", failures])
	get_tree().quit(1 if failures > 0 else 0)


# --- Data, points, saves, the page ------------------------------------------------------

func _rules() -> void:
	for id in PATHS:
		var sub := Subclasses.by_id(id)
		var ids := {}
		var spots := {}
		var ok := sub.skills.size() in range(13, 17)
		var fields := true
		for n in sub.skills:
			for m in spots:  # nothing on top of another
				if spots[m].y == n.row and absf(spots[m].x - n.across) * 900.0 < 130.0:
					ok = false
			for up in n.requires:  # listed, and drawn, after everything it needs
				if not ids.has(up) or spots.get(up, Vector2(0, 99)).y >= n.row:
					ok = false
			if ids.has(n.id):
				ok = false
			ids[n.id] = true
			spots[n.id] = Vector2(n.across, n.row)
			if n.mods.is_empty() or n.text_at(1).contains("{") or (n.ability == null and TalentPanel._icon(n) == null) \
					or (n.ability and AbilityIcons.get_icon(n.ability) == null):
				fields = false
				print("     incomplete: ", n.id)
			if n.ability and (not n.ability in sub.abilities or n.required_level != n.ability.unlock_level or n.bonus_5 == "" or n.bonus_10 == ""):
				fields = false
				print("     incomplete ability: ", n.id)
			# the numbers in the text are the numbers in the game (passives)
			if n.ability == null and not n.amounts.is_empty():
				var per := absf(float(n.mods.values()[0]))
				if not is_equal_approx(n.amounts[0].y, per) and not is_equal_approx(n.amounts[0].y, per * 100.0):
					fields = false
					print("     text and effect differ: ", n.id)
		_check("%s: %d skills, each in its own place, parents first" % [sub.display_name, sub.skills.size()], ok)
		_check("%s: every skill has an effect, a true text and an icon" % sub.display_name, fields)
		_check("%s: no more abilities than there are keys" % sub.display_name, 3 + sub.abilities.size() <= Hotbar.MAX_SLOTS)
		_check("%s: anyone can reach and master everything by level 30 (random builds)" % sub.display_name, _random_builds(sub))

	var s := CharacterStats.new(Classes.by_id(&"class_headsman"))
	s.set_level(10)
	_check("no path: no skill points", s.skill_points_total() == 0)
	s.choose_subclass(Subclasses.by_id(&"subclass_knight"))
	_check("level 10 gives 2 skill points", s.skill_points_free() == 2)
	var strike := s.skill_by_id(&"skill_valiant_strike")
	var drill := s.skill_by_id(&"skill_k_slashing")
	var plate := s.skill_by_id(&"skill_k_blunt")
	var answer := s.skill_by_id(&"skill_answer_in_kind")
	_check("the ability is locked until it is learned", not s.ability_unlocked(strike.ability))
	_check("a branch needs the skill above it", s.why_not_raise(strike) == "Learn Slashing Weapons first")
	_check("a skill with two parents names both", s.why_not_raise(answer) == "Learn Blunt Weapons and Slashing Weapons first")
	s.raise_skill(drill)
	_check("the second rank waits for the next level", s.why_not_raise(drill) == "Needs level 11")
	_check("learning it unlocks the ability", s.raise_skill(strike) and s.ability_unlocked(strike.ability))
	_check("no points, no more ranks", s.why_not_raise(plate) == "No skill points left")
	s.set_level(12)
	_check("a rank-1 ability has no bonus yet", is_equal_approx(s.mod_mult("valiant_strike_damage_mult"), 1.0))
	s.raise_skill(strike)
	_check("rank 2 is 4.7% stronger", is_equal_approx(s.mod_mult("valiant_strike_damage_mult"), 1.047))
	_check("a passive counts from rank 1", is_equal_approx(s.mod_mult("slashing_damage_mult"), 1.015))
	s.raise_skill(plate)
	_check("with both parents, the skill can be learned", s.why_not_raise(answer) == "")
	s.set_level(30)
	_check("69 points at level 30, 4 spent", s.skill_points_total() == 69 and s.skill_points_free() == 65)
	for i in 12:
		s.raise_skill(strike)
	_check("a skill stops at its top rank", s.skill_rank(strike.id) == 10 and s.why_not_raise(strike) == "Mastered")
	s.load_skills({"skill_k_slashing": 1, "skill_valiant_strike": 99, "skill_nonsense": 4, "skill_k_blessed": 1})
	_check("a tampered or old save keeps only what is allowed", s.skills == {&"skill_k_slashing": 1, &"skill_valiant_strike": 10})
	s.set_level(11)
	_check("fewer levels: no rank beyond the level, none unpaid (%s)" % str(s.skills), s.skill_points_free() >= 0 and s.skill_rank(strike.id) <= 2)
	s.set_level(30)
	s.clear_subclass()
	_check("leaving the path clears its skills", s.skills.is_empty() and s.skill_points_total() == 0)

	await _setup(&"subclass_knight", 12)
	player.stats.reset_skills()
	for id in [&"skill_k_slashing", &"skill_valiant_strike", &"skill_valiant_strike"]:
		player.stats.raise_skill(player.stats.skill_by_id(id))
	var saved: Dictionary = JSON.parse_string(JSON.stringify(player._skills_to_save()))
	player._load_character({"class": "class_headsman", "level": 12, "xp": 0, "talents": [], "subclass": "subclass_knight", "skills": saved, "inventory": {}})
	_check("ranks survive saving and loading (%s)" % str(player.stats.skills), player.stats.skill_rank(&"skill_valiant_strike") == 2)
	player._load_character({"class": "class_headsman", "level": 20, "xp": 0, "talents": [], "subclass": "subclass_warrior", "skills": {"skill_cleave": 5, "skill_war_cry": 3}, "inventory": {}})
	_check("a Warrior saved with the old tree gets the points back (%d free)" % player.stats.skill_points_free(), player.stats.skill_points_free() == 29)

	# The Talents page, pressed like a player would.
	await _setup(&"subclass_ranger", 12)
	player.stats.reset_skills()
	var page := TalentPanel.new()
	page.player = player
	add_child(page)
	page.toggle()
	await _frames(3)
	_check("with points to spend the page opens on the path (%d medallions)" % page._nodes.size(), page._tab == "path" and page._nodes.size() == player.stats.subclass.skills.size())
	(page._canvas.get_node("skill_r_archery") as Button).pressed.emit()
	(page._canvas.get_node("skill_explode_arrow") as Button).pressed.emit()
	_check("a press spends a point; a locked skill refuses", player.stats.skills == {&"skill_r_archery": 1})
	var m := page._canvas.get_node("skill_explode_arrow") as Button
	m.mouse_entered.emit()
	await _frames(3)
	var box: String = page._box_text.get_parsed_text()
	_check("pointing at a skill opens its box: level, details, bonuses, what is missing", page._box.visible and box.contains("Explode Arrow")
			and box.contains("Req'd level: 20") and box.contains("At rank 5") and box.contains("Learn Fire Arrow first"))
	_check("...and the box stays on the page", Rect2(Vector2.ZERO, TalentPanel.PAGE).encloses(page._box.get_rect()))
	m.mouse_exited.emit()
	_check("...and closes when you point away", not page._box.visible)
	page._show_tab("class")
	await _frames(2)
	_check("the class tab still has its 12 talents", page._nodes.size() == 12)
	(page._canvas.get_node("talent_sharp_edge") as Button).pressed.emit()
	_check("...and they can still be picked", &"talent_sharp_edge" in player.stats.talents)
	page.queue_free()

	# The menu's own tab for it.
	var hud := get_tree().root.find_children("*", "Hud", true, false)[0] as Hud
	hud._show_book_page("inventory")
	hud._book._cycle_page(1)
	hud._book._cycle_page(1)
	hud._book._cycle_page(1)
	_check("the menu has a Skill Tree tab after Talents (%s)" % hud._book.page, hud._book.page == "skills" and hud._talents.visible and hud._talents._tab == "path")
	_check("T closes it from there", hud._skill_page() == "skills")
	# A real mouse, moved over a medallion and away again.
	hud._talents._hide_box()
	await _drawn(3)
	var target := hud._talents._canvas.get_node("skill_r_critical") as Button
	get_tree().root.notification(NOTIFICATION_WM_MOUSE_ENTER)
	for spot: Vector2 in [target.get_global_rect().get_center(), Vector2(400, 1000)]:
		for nudge in 4:  # a hand moves the mouse many times; the first only enters the window
			var move := InputEventMouseMotion.new()
			move.position = target.get_viewport().get_screen_transform() * (spot + Vector2(nudge * 2, 0))
			move.global_position = move.position
			Input.parse_input_event(move)
			await _drawn(3)
		if spot.y < 900:
			_check("the mouse over a medallion opens its box", hud._talents._box.visible and hud._talents._box_text.get_parsed_text().contains("Critical Hit"))
		else:
			_check("...and moving off closes it", not hud._talents._box.visible)
	# Keys or a gamepad: the box follows the choice.
	target.grab_focus()
	for down in [true, false]:
		var key := InputEventKey.new()
		key.keycode = KEY_DOWN
		key.physical_keycode = KEY_DOWN
		key.pressed = down
		Input.parse_input_event(key)
		await _drawn(2)
	_check("moving down with keys opens the next one's box (%s)" % str(hud._talents._shown.get(&"display_name") if hud._talents._shown else "none"), hud._talents._box.visible)
	hud._close_panels()
	player.clear_subclass()
	hud._show_book_page("skills")
	await _frames(3)
	_check("with no path the tab explains itself", hud._talents.visible and hud._talents._nodes.is_empty())
	hud._close_panels()


## Spend points at random, level by level: never stuck before the tree is out of room.
func _random_builds(sub: SubclassData) -> bool:
	for n in 60:
		var s := CharacterStats.new(Classes.by_id(&"class_headsman"))
		s.set_level(10)
		s.choose_subclass(sub)
		for l in range(10, 31):
			s.set_level(l)
			while true:
				var open := sub.skills.filter(func(x: SkillData) -> bool: return s.why_not_raise(x) == "")
				if open.is_empty():
					break
				s.raise_skill(open[randi() % open.size()])
			if s.skill_points_free() > 0 and l == 30:
				return false
	return true


# --- Knight -----------------------------------------------------------------------------

func _knight() -> void:
	await _setup(&"subclass_knight", 25)
	_learn_all(1)
	var hp := enemy.health
	_check("Valiant Strike can be used", _use(&"valiant_strike"))
	await _seconds(1.3)
	_check("Valiant Strike hits (%d -> %d)" % [hp, enemy.health], enemy.health < hp)

	await _setup(&"subclass_knight", 25)
	_learn_all(1)
	_use(&"answer_in_kind")
	await _seconds(0.5)
	_check("Answer in Kind: 15%% less damage taken (x%.2f)" % player.effects.damage_taken_mult(), absf(player.effects.damage_taken_mult() - 0.85) < 0.01)
	player.caster.on_blocked()
	_check("...and a block readies a 50%% stronger blow (x%.2f)" % player.effects.product("next_hit"), absf(player.effects.product("next_hit") - 1.5) < 0.01)
	hp = enemy.health
	await _tap("light_attack")
	await _seconds(0.9)
	_check("...which one hit uses up", enemy.health < hp and not player.effects.has_mod(&"answer_ready"))

	await _setup(&"subclass_knight", 25)
	_learn_all(1)
	_put(enemy, Vector3(0, 0, -7))
	hp = enemy.health
	var from := player.global_position
	_use(&"knights_charge")
	await _seconds(0.5)
	_check("Knight's Charge covers the ground, hits and floors it (%.1f m, %s)" % [from.distance_to(player.global_position), Enemy.State.keys()[enemy.state]],
			from.distance_to(player.global_position) > 4.0 and enemy.health < hp and enemy.state == Enemy.State.PARRIED)

	await _setup(&"subclass_knight", 25)
	var wind := player.max_stamina()
	var poise := player.max_poise()
	_learn_all(10)
	_check("Endurance and Strong Stance: more stamina, more balance", player.max_stamina() > wind * 1.14 and player.max_poise() > poise * 1.2)
	enemy.global_position = Vector3(60, 0, 50)
	player.health = 40.0
	await _seconds(2.0)
	_check("Bind Wound: 5%% of your health in 10 s (40 -> %.2f)" % player.health, absf(player.health - 40.0 - player.max_health() * 0.01) < 0.15)
	_check("Blessed: 10%% more damage, 10%% less taken (x%.2f, x%.2f)" % [player.effects.product("damage_dealt"), player.effects.damage_taken_mult()],
			absf(player.effects.product("damage_dealt") - 1.1) < 0.01 and absf(player.effects.damage_taken_mult() - 0.9) < 0.01)
	var sick := player.effects.buildup[Effects.Status.POISON] as float
	player._apply_status(Effects.Status.POISON, 50.0)
	_check("Natural Resistance: 50 poison counts as 35", absf(player.effects.buildup[Effects.Status.POISON] - sick - 35.0) < 0.5)
	await _riposte_check(&"subclass_knight")
	for rank in [1, 10]:
		await _setup(&"subclass_knight", 30)
		_learn_all(rank)
		_put(enemy, Vector3(0, 0, -10))
		_put(enemy2, Vector3(2.0, 0, -10.5))
		var had := [enemy.health, enemy2.health]
		_use(&"hammer_of_wrath")
		await _seconds(0.5)
		_check("Hammer of Wrath, rank %d: falls 10 m away%s" % [rank, "" if rank == 1 else ", on the one beside it too, and stuns"], enemy.health < had[0]
				and (enemy2.health < had[1]) == (rank == 10) and (rank == 1 or enemy.state in [Enemy.State.STAGGER, Enemy.State.PARRIED]))
		await _setup(&"subclass_knight", 30)
		_learn_all(rank)
		_put(enemy, Vector3(0, 0, 11 if rank == 10 else 6))
		_use(&"blinding_light")
		await _seconds(0.5)
		_check("Blinding Light, rank %d: leaves it reeling, even behind you" % rank, enemy.state == Enemy.State.STAGGER and enemy.effects.has_mod(&"blinded") == (rank == 10))
		await _healing_check(&"subclass_knight", rank)


	await _setup(&"subclass_knight", 30)
	_learn_all(1)
	_check("Shield Slam needs a shield", player.shield != null or player.caster.why_not(_ability(&"shield_slam")) == "Needs a shield")
	_give_shield()
	_put(enemy2, Vector3(0.5, 0, -2.2))
	var hps := [enemy.health, enemy2.health]
	_check("...and can be used with one", _use(&"shield_slam"))
	await _seconds(0.9)
	_check("Shield Slam strikes one enemy only", (enemy.health < hps[0]) != (enemy2.health < hps[1]))
	await _setup(&"subclass_knight", 30)
	_learn_all(10)
	_give_shield()
	_put(enemy2, Vector3(0.5, 0, -2.2))
	hps = [enemy.health, enemy2.health]
	var stunned := false
	_use(&"shield_slam")
	for i in 40:
		await _frames(1)
		stunned = stunned or enemy.state in [Enemy.State.STAGGER, Enemy.State.PARRIED]
	_check("...at rank 10 several, and it stuns", enemy.health < hps[0] and enemy2.health < hps[1] and stunned)

	await _setup(&"subclass_knight", 30)
	_learn_all(10)
	_put(enemy2, Vector3(0, 0, -4.2))  # out of the sword's reach, close to the target
	hps = [enemy.health, enemy2.health]
	_use(&"valiant_strike")
	await _seconds(0.7)
	_check("Valiant Strike, rank 10: floors its target and hits the one behind (%s)" % Enemy.State.keys()[enemy.state],
			enemy.state == Enemy.State.PARRIED and enemy.health < hps[0] and enemy2.health < hps[1])
	await _setup(&"subclass_knight", 30)
	_learn_all(10)
	_use(&"answer_in_kind")
	await _seconds(0.3)
	_check("Answer in Kind, rank 5: 11 s", player.effects.mods[&"answer_stance"]["time"] > 10.0)
	await _setup(&"subclass_knight", 30)
	_learn_all(10)
	_put(enemy, Vector3(0, 0, -5))
	_put(enemy2, Vector3(2.2, 0, -4.5))
	_use(&"knights_charge")
	await _seconds(0.9)  # (the blow's pause holds the charge up a moment)
	_check("Knight's Charge, rank 10: whoever stands by falls too (%s)" % Enemy.State.keys()[enemy2.state], enemy2.state == Enemy.State.PARRIED)


# --- Warrior ----------------------------------------------------------------------------

func _warrior() -> void:
	for rank in [1, 10]:
		await _setup(&"subclass_warrior", 30)
		_learn_all(1)
		player.stats.skills[&"skill_slam"] = rank
		player.weapon.crit_chance = -10.0
		var had := enemy.health
		_use(&"slam")
		for i in 60:  # it keeps its guard up until the blow is there
			if enemy.health == had and enemy.state != Enemy.State.GUARD:
				enemy._set_state(Enemy.State.GUARD)
				enemy.model.face_instantly(player.global_position - enemy.global_position)
			await _frames(1)
		_check("Slam, rank %d, against a raised guard (-%.0f)" % [rank, had - enemy.health], (had - enemy.health > player.weapon_damage()) == (rank == 10))
	player.caster.cooldowns[&"ability_slam"] = 8.0
	player.caster.on_kill()
	_check("Slam, rank 10: ready again after a kill", player.caster.cooldown_left(_ability(&"slam")) == 0.0)

	for rank in [1, 10]:
		await _setup(&"subclass_warrior", 30)
		_learn_all(1)
		player.stats.skills[&"skill_ancestral_call"] = rank
		_use(&"ancestral_call")
		await _seconds(0.5)
		_check("Ancestral Call, rank %d: +20%% damage and speed for %.0f s" % [rank, player.effects.mods[&"ancestral_call"]["time"]],
				absf(player.effects.product("damage_dealt") - 1.2) < 0.01 and absf(player.effects.product("attack_speed") - 1.2) < 0.01
				and absf(player.effects.mods[&"ancestral_call"]["time"] - (14.0 + rank)) < 1.0 and player.effects.any("no_stagger") == (rank == 10))

	var sweeps := []
	for rank in [1, 5, 10]:
		await _setup(&"subclass_warrior", 30)
		_learn_all(1)
		player.stats.skills[&"skill_cleave"] = rank
		player.weapon.crit_chance = -10.0
		_put(enemy2, Vector3(0, 0, 2.0))
		enemy._poise = 9999.0  # so only the skill itself can floor them
		enemy2._poise = 9999.0
		var had := [enemy.health, enemy2.health]
		var floored := false
		_use(&"cleave")
		for i in 90:
			await _frames(1)
			floored = floored or enemy2.state == Enemy.State.PARRIED
		sweeps.append([had[0] - enemy.health, had[1] - enemy2.health, floored])
	_check("Cyclone: all round, then twice, then it floors them %s" % str(sweeps), sweeps[0][0] > 0.0 and sweeps[0][1] > 0.0
			and sweeps[1][0] > sweeps[0][0] * 1.4 and not sweeps[0][2] and sweeps[2][2])

	await _setup(&"subclass_warrior", 25)
	_learn_all(10)
	player.health = player.max_health()
	var well := player._skill_damage(enemy, player.weapon.light_combo[0])
	player.health = player.max_health() * 0.3
	_check("Berserker Rage: harder below 40%% health (x%.2f -> x%.2f)" % [well, player._skill_damage(enemy, player.weapon.light_combo[0])],
			player._skill_damage(enemy, player.weapon.light_combo[0]) > well * 1.2)
	# Weapon skills: each counts for its own kind of weapon only.
	for pair in [[&"item_steel_dagger", "slashing_damage_mult"], [&"item_reaver_maul", "blunt_damage_mult"], [&"item_reaver_greataxe", "slashing_damage_mult"]]:
		await _setup(&"subclass_warrior", 25)
		_give(pair[0])
		var plain := player.weapon_damage()
		_learn_all(10)
		_check("%s: the right weapon skill counts (x%.3f)" % [pair[0], player.weapon_damage() / plain], is_equal_approx(player.weapon_damage() / plain, 1.15)
				and is_equal_approx(player.stats.mod_mult(pair[1]), 1.15))
	# Luck, counted over many tries.
	await _setup(&"subclass_warrior", 25)
	_learn_all(10)
	var shot := HitInfo.new()
	shot.attack = AttackData.new()
	shot.attack.projectile_speed = 30.0
	shot.origin = Vector3(0, 0, -10)
	var missed := 0
	for i in 400:
		missed += 1 if player.receive_hit(shot) == HitInfo.Result.DODGED else 0
	_check("Dodge: about 30%% of arrows miss (%d of 400)" % missed, missed > 80 and missed < 160)
	await _setup(&"subclass_warrior", 25)
	_learn_all(10)
	var stuns := 0
	for i in 200:
		enemy.health = 4000.0
		enemy._poise = 9999.0
		enemy._set_state(Enemy.State.CHASE)
		player._land_hit(enemy, player.weapon.light_combo[0])
		stuns += 1 if enemy.state == Enemy.State.STAGGER else 0
	_check("Stunning Strike: about 15%% of blows stun (%d of 200)" % stuns, stuns > 10 and stuns < 55)
	await _riposte_check(&"subclass_warrior")

	await _setup(&"subclass_warrior", 30)
	_learn_all(1)
	_give(&"item_steel_dagger")
	_check("Ground Pound needs a two-handed weapon", player.caster.why_not(_ability(&"ground_breaker")) == "Needs a two-handed weapon")
	for rank in [1, 10]:
		await _setup(&"subclass_warrior", 30)
		_learn_all(rank)
		player.weapon = player.weapon.duplicate()
		player.weapon.two_handed = true
		_put(enemy, Vector3(0, 0, 3.0))
		_put(enemy2, Vector3(0, 0, -4.7))
		var had := [enemy.health, enemy2.health]
		_use(&"ground_breaker")
		await _seconds(0.6)
		_check("Ground Pound, rank %d: hits behind you%s" % [rank, "" if rank == 1 else ", 4.7 m away, and stuns"], enemy.health < had[0]
				and (enemy2.health < had[1]) == (rank == 10) and (rank == 1 or enemy.state in [Enemy.State.STAGGER, Enemy.State.PARRIED]))


# --- Ranger -----------------------------------------------------------------------------

func _ranger() -> void:
	await _setup(&"subclass_ranger", 25)
	_learn_all(1)
	_check("Multi Fire needs a bow", player.caster.why_not(_ability(&"multi_fire")) == "Needs a bow")
	for rank in [1, 5, 10]:
		await _setup(&"subclass_ranger", 30)
		player.stats.skills[&"skill_multi_fire"] = rank
		_give(&"item_steel_bow")
		_put(enemy, Vector3(0, 0, -34))  # far enough that nothing lands while we count
		_use(&"multi_fire")
		await _seconds(0.5)
		_check("Multi Fire, rank %d: %d arrows" % [rank, _arrows()], _arrows() == {1: 3, 5: 5, 10: 7}[rank])
	await _setup(&"subclass_ranger", 30)
	player.stats.skills[&"skill_multi_fire"] = 10
	_give(&"item_steel_bow")
	player.weapon.crit_chance = -10.0
	_put(enemy, Vector3(0, 0, -1.5))
	enemy.model.face_instantly(player.global_position - enemy.global_position)
	var full := enemy.health
	_use(&"multi_fire")
	await _seconds(0.9)
	_check("...point blank, all in one enemy: no more than 2.5x (%.1fx)" % ((full - enemy.health) / player.weapon_damage()),
			enemy.health < full and full - enemy.health < player.weapon_damage() * 2.5)

	# The four special arrows, and what the ranks add.
	for id: StringName in [&"pitch_arrow", &"venom_arrow", &"cold_arrow", &"explode_arrow"]:
		for rank in [1, 10]:
			await _setup(&"subclass_ranger", 30)
			_learn_all(1)
			player.stats.skills[StringName("skill_%s" % id)] = rank
			player.stats.skills.erase(&"skill_r_penetrating")
			_give(&"item_steel_bow")
			_put(enemy, Vector3(0, 0, -8))
			_put(enemy2, Vector3(4.0 if id == &"explode_arrow" else 1.8, 0, -8.5))
			var had := [enemy.health, enemy2.health]
			var floored := false
			_use(id)
			for i in 60:
				await _frames(1)
				floored = floored or enemy2.state == Enemy.State.PARRIED
			var now := enemy.health
			var held := enemy.effects.move_mult()
			var beside := enemy2.effects.move_mult()
			await _seconds(1.5)
			match id:
				&"pitch_arrow":
					var burn: float = enemy.effects.mods[&"burning"]["time"] if enemy.effects.has_mod(&"burning") else 0.0
					_check("Fire Arrow, rank %d: hits, burns on (%.0f -> %.0f -> %.0f), %.1f s to go" % [rank, had[0], now, enemy.health, burn],
							now < had[0] and enemy.health < now and (burn > 5.0) == (rank == 10) and burn > 0.0)
				&"venom_arrow":
					var venom := enemy.effects.buildup[Effects.Status.POISON] as float
					_check("Poison Arrow, rank %d: poison %.0f%s" % [rank, venom, "" if rank == 1 else ", the cloud reaches the next one"],
							(venom > 5.0 or enemy.effects.poison_left > 0.0) and (enemy2.effects.buildup[Effects.Status.POISON] > 5.0) == (rank == 10))
				&"cold_arrow":
					_check("Cold Arrow, rank %d: slowed to x%.2f, the next one x%.2f" % [rank, held, beside], now < had[0]
							and (held < 0.1 if rank == 10 else absf(held - 0.65) < 0.01) and (beside < 0.1) == (rank == 10))
				&"explode_arrow":
					_check("Explode Arrow, rank %d: the one 4 m away is %s" % [rank, "safe" if rank == 1 else "hit and floored"],
							now < had[0] and (enemy2.health < had[1]) == (rank == 10) and floored == (rank == 10))

	for rank in [1, 10]:
		await _setup(&"subclass_ranger", 30)
		_learn_all(rank)
		_put(enemy, Vector3(0, 0, -12))
		_put(enemy2, Vector3(4.0, 0, -12))
		_use(&"entangle")
		await _seconds(0.6)
		_check("Entangle, rank %d: held 12 m away (x%.2f), the next one x%.2f" % [rank, enemy.effects.move_mult(), enemy2.effects.move_mult()],
				enemy.effects.move_mult() < 0.1 and (enemy2.effects.move_mult() < 0.1) == (rank == 10))
		var cold := player.make_hit(1.0, 0.0)
		cold.slow = 0.35
		cold.slow_time = 3.0
		enemy.receive_hit(cold)
		_check("...and a lighter slow doesn't free it", enemy.effects.move_mult() < 0.1)
	await _setup(&"subclass_ranger", 30)
	_put(enemy, Vector3(0, 0, -30))
	_learn_all(1)
	_use(&"entangle")
	await _seconds(0.5)
	_check("Entangle with no one in reach holds no one", enemy.effects.move_mult() == 1.0)

	await _setup(&"subclass_ranger", 30)
	_give(&"item_steel_bow")
	var bow := player.weapon_damage()
	_learn_all(10)
	_check("Archery: +15%% with a bow (x%.3f)" % (player.weapon_damage() / bow), is_equal_approx(player.weapon_damage() / bow, 1.15))
	var through := 0
	for i in 400:
		through += player.caster.pierces(null)
	_check("Penetrating Arrows: about 30%% go through (%d of 400)" % through, through > 80 and through < 160)
	await _healing_check(&"subclass_ranger", 1)


## Arrows in the air right now.
func _arrows() -> int:
	return _arrow_nodes().size()


func _arrow_nodes() -> Array:
	return CombatFx.world().get_children().filter(func(n: Node) -> bool:
		return n.get_script() == load("res://game/items/arrow.gd") and not n.is_queued_for_deletion())


# --- Assassin ---------------------------------------------------------------------------

func _assassin() -> void:
	for rank in [1, 10]:
		await _setup(&"subclass_rogue", 30)
		_learn_all(1)
		player.stats.skills[&"skill_harm_touch"] = rank
		_give(&"item_steel_dagger")
		player.weapon.crit_chance = -10.0
		player.health = 40.0
		var had := enemy.health
		_use(&"harm_touch")
		await _seconds(0.8)
		_check("Harm Touch, rank %d: a terrible blow (-%.0f)%s" % [rank, had - enemy.health, "" if rank == 1 else ", and it heals (40 -> %.0f)" % player.health],
				had - enemy.health > player.weapon_damage() * 2.8 and (player.health > 45.0) == (rank == 10))

	await _setup(&"subclass_rogue", 25)
	_learn_all(1)
	_give(&"item_steel_dagger")
	_use(&"vanish")
	await _seconds(0.4)
	_check("Vanish: the enemy loses you (%s, no target)" % Enemy.State.keys()[enemy.state],
			player.is_hidden() and enemy.target == null and enemy.is_unaware())
	await _seconds(1.5)
	_check("...and doesn't find you while it lasts", player.is_hidden() and enemy.target == null)
	enemy._cooldown = 999.0
	player.model.face_instantly(enemy.global_position - player.global_position)
	var hp := enemy.health
	await _tap("light_attack")
	await _seconds(0.8)
	var sneak := hp - enemy.health
	_check("...a blow from the smoke is a sneak attack (%.0f) and gives you away" % sneak,
			sneak > player.weapon_damage() * 2.0 and not player.is_hidden() and enemy.target == player)

	# Vanishing in the middle of its roll must not leave it untouchable.
	await _setup(&"subclass_rogue", 25)
	_learn_all(1)
	enemy._dodge_left = 0.45
	player.caster.cast_effect(player.stats.skill_by_id(&"skill_vanish").ability)
	await _seconds(0.7)
	_check("Vanish during its roll: it can still be hit", player.is_hidden() and enemy._dodge_left <= 0.0)

	# A friend's hit carries its bonus against bleeding enemies; the host decides.
	var bled := []
	for bleeding in [false, true]:
		await _setup(&"subclass_rogue", 25)
		if bleeding:
			enemy.effects.buildup[Effects.Status.BLEED] = 40.0
		var h := player.make_hit(100.0, 0.0)
		h.bleeding_mult = 1.25
		h = HitInfo.from_dict(h.to_dict())
		h.attacker = player
		var full2 := enemy.health
		enemy.receive_hit(h)
		bled.append(full2 - enemy.health)
	_check("a friend's hit is stronger on a bleeding enemy (%.0f, %.0f)" % bled, is_equal_approx(bled[1], bled[0] * 1.25))


	# Disease Bolt: with a dagger in hand; from rank 10 it finds its own way.
	for rank in [1, 10]:
		await _setup(&"subclass_rogue", 30)
		_learn_all(1)
		player.stats.skills[&"skill_disease_bolt"] = rank
		_give(&"item_steel_dagger")
		_put(enemy, Vector3(0, 0, -10))
		var had := enemy.health
		_use(&"disease_bolt")
		await _seconds(0.9)
		_check("Disease Bolt, rank %d: hurts and poisons at 10 m (-%.0f, %.0f)" % [rank, had - enemy.health, enemy.effects.buildup[Effects.Status.POISON]],
				enemy.health < had and (enemy.effects.buildup[Effects.Status.POISON] > 15.0 or enemy.effects.poison_left > 0.0))
	for seeking in [false, true]:
		await _setup(&"subclass_rogue", 30)
		_put(enemy, Vector3(4.0, 0, -9))
		var bolt: Node3D = load("res://game/items/arrow.gd").new()
		bolt.set(&"shooter", player)
		bolt.set(&"attack", player.stats.skill_by_id(&"skill_disease_bolt").ability.attack)
		bolt.set(&"direction", Vector3.FORWARD)
		bolt.set(&"seeks", seeking)
		CombatFx.world().add_child(bolt)
		bolt.global_position = Vector3(0, 1.4, -0.5)
		var had := enemy.health
		var closest := 99.0
		for i in 48:
			await _frames(1)
			if is_instance_valid(bolt):
				closest = minf(closest, bolt.global_position.distance_to(enemy.global_position + Vector3.UP))
		_check("a bolt that flies past %s (came within %.1f m; enemy %s)" % ["bends to its mark" if seeking else "misses", closest, Enemy.State.keys()[enemy.state]],
				(enemy.health < had) == seeking)

	for rank in [1, 10]:
		await _setup(&"subclass_rogue", 30)
		_learn_all(rank)
		_put(enemy, Vector3(0, 0, -10))
		_put(enemy2, Vector3(3.8, 0, -10))
		var had := [enemy.health, enemy2.health]
		_use(&"engulfing_darkness")
		await _seconds(0.6)
		var mid := enemy.health
		var reeling := enemy.state in [Enemy.State.STAGGER, Enemy.State.PARRIED]
		await _seconds(1.0)
		_check("Engulfing Darkness, rank %d: hurts, goes on hurting (%.0f, %.0f, %.0f), weakens" % [rank, had[0], mid, enemy.health], mid < had[0] and enemy.health < mid
				and absf(enemy.effects.product("damage_dealt") - 0.85) < 0.01 and (enemy2.health < had[1]) == (rank == 10) and (rank == 1 or reeling))
		await _setup(&"subclass_rogue", 30)
		_learn_all(rank)
		_put(enemy, Vector3(0, 0, -4.2 if rank == 10 else -2.6))
		had = [enemy.health]
		_use(&"disease_shield")
		await _seconds(2.5)
		_check("Disease Shield, rank %d: whoever is near is hurt and poisoned (-%.1f)" % [rank, had[0] - enemy.health], enemy.health < had[0]
				and (enemy.effects.buildup[Effects.Status.POISON] > 5.0 or enemy.effects.poison_left > 0.0)
				and absf(player.effects.product("damage_taken") - (0.85 if rank == 10 else 1.0)) < 0.01)
	await _setup(&"subclass_rogue", 30)
	_learn_all(1)
	_put(enemy, Vector3(60, 0, 50))
	_use(&"disease_trail")
	await _seconds(0.5)
	for i in 6:
		player.global_position += Vector3(1.5, 0, 0)
		await _seconds(0.4)
	var clouds := CombatFx.world().get_children().filter(func(n: Node) -> bool: return n.get_script() == load("res://game/classes/area_effect.gd") and not n.is_queued_for_deletion())
	_check("Disease Trail: clouds behind you (%d)" % clouds.size(), clouds.size() >= 3 and clouds[0].global_position.distance_to(clouds[-1].global_position) > 3.0)
	_put(enemy, (clouds[-1] as Node3D).global_position)
	await _seconds(1.5)
	_check("...that poison whoever walks in", enemy.effects.buildup[Effects.Status.POISON] > 5.0)

	await _setup(&"subclass_rogue", 25)
	_learn_all(10)
	_give(&"item_steel_dagger")
	player.health = 40.0
	enemy.health = 1.0
	player.model.face_instantly(enemy.global_position - player.global_position)
	await _tap("light_attack")
	await _seconds(0.6)
	_check("Life Tap: a kill heals (40 -> %.0f)" % player.health, enemy.state == Enemy.State.DEAD and player.health > 45.0)
	await _setup(&"subclass_rogue", 25)
	_learn_all(10)
	player.health = 40.0
	enemy._last_hitter = player
	enemy.effects.poison_left = 10.0
	enemy.health = 0.5
	await _seconds(1.0)
	_check("...and so does a death by your poison (%.0f)" % player.health, enemy.state == Enemy.State.DEAD and player.health > 45.0)
	await _setup(&"subclass_rogue", 25)
	_learn_all(10)
	_give(&"item_steel_dagger")
	await _tap("light_attack")
	await _seconds(0.6)
	_check("Disease Blade: blows build poison (%.0f)" % enemy.effects.buildup[Effects.Status.POISON], enemy.effects.buildup[Effects.Status.POISON] > 15.0)
	await _riposte_check(&"subclass_rogue")


# --- Skills more than one path has --------------------------------------------------------

func _riposte_check(path: StringName) -> void:
	await _setup(path, 25)
	_learn_all(10)
	var back := 0
	for i in 200:
		player.health = player.max_health()
		player._poise = 9999.0
		player.effects.clear_all()
		var blow := HitInfo.new()
		blow.attacker = enemy
		blow.origin = enemy.global_position
		blow.damage = 5.0
		var had := enemy.health
		player.receive_hit(blow)
		back += 1 if enemy.health < had else 0
	_check("Riposte: about 30%% of blows go back (%d of 200)" % back, back > 35 and back < 85)


func _healing_check(path: StringName, rank: int) -> void:
	await _setup(path, 30)
	_learn_all(rank)
	_put(enemy, Vector3(60, 0, 50))
	player.health = 10.0
	_use(&"healing")
	await _seconds(0.6)
	var want := player.max_health() * (0.18 + 0.02 * rank) + 10.0
	_check("Healing, rank %d (10 -> %.0f of %.0f)" % [rank, player.health, player.max_health()], absf(player.health - want) < 2.0)


# --- Helpers ----------------------------------------------------------------------------

## Put points in everything, up to `ranks` each, without counting them.
func _learn_all(ranks: int) -> void:
	for n in player.stats.subclass.skills:
		player.stats.skills[n.id] = mini(ranks, n.max_rank)


func _ability(short: StringName) -> AbilityData:
	return player.stats.skill_by_id(StringName("skill_%s" % short)).ability


## Use an ability by name, wherever it sits on the hotbar.
func _use(short: StringName) -> bool:
	return player.caster.try_use(player.stats.abilities().find(_ability(short)))


func _give_shield() -> void:
	_give(&"item_steel_longsword" if ItemDB.get_item(&"item_steel_longsword") else &"item_steel_dagger")
	var it := ItemDB.make_item(ItemDB.get_item(&"item_kite_shield"), 5, 0)
	player.inventory.add_item(it)
	player.inventory.equip(it.uid, "off1")
	player._refresh_gear()
	player.weapon = player.weapon.duplicate()


func _give(id: StringName) -> void:
	var it := ItemDB.make_item(ItemDB.get_item(id), 5, 0)
	player.inventory.add_item(it)
	player.inventory.equip(it.uid, "main1")
	player._refresh_gear()
	player.weapon = player.weapon.duplicate()


func _put(e: Enemy, where: Vector3) -> void:
	e.global_position = where
	e.model.face_instantly(player.global_position - where)
	e.reset_physics_interpolation()


func _setup(path: StringName, lvl: int) -> void:
	for n in CombatFx.world().get_children():
		if n.get_script() in [load("res://game/items/arrow.gd"), load("res://game/classes/snare_trap.gd"), load("res://game/classes/arrow_storm.gd"), load("res://game/classes/area_effect.gd")]:
			n.free()
	player._set_class(Classes.by_id(&"class_headsman"))
	player._give_starting_gear()
	player.net_subclass = &""
	player.set_level(lvl)
	player.choose_subclass(path)
	player.caster.refill()
	player.effects.clear_all()
	player.respawn()
	await _frames(2)
	player.global_position = Vector3(0, 0.05, 0)
	player.model.face_instantly(Vector3.FORWARD)
	player.camera_rig.yaw = 0.0
	player.reset_physics_interpolation()
	for e: Enemy in [enemy, enemy2]:
		e.reset_from_rest()
		_put(e, Vector3(0, 0, -2.0) if e == enemy else Vector3(60, 0, 60))
		e.target = player
		e._set_state(Enemy.State.CHASE if e == enemy else Enemy.State.IDLE)
		e._cooldown = 999.0
	await _frames(10)


func _tap(action: StringName) -> void:
	for down in [true, false]:
		var ev := InputEventAction.new()
		ev.action = action
		ev.pressed = down
		Input.parse_input_event(ev)
		await get_tree().physics_frame


## Frames of the screen, for anything typed or clicked.
func _drawn(n: int) -> void:
	for i in n:
		await get_tree().process_frame


func _frames(n: int) -> void:
	for i in n:
		await get_tree().physics_frame


func _seconds(s: float) -> void:
	await _frames(ceili(s * Engine.physics_ticks_per_second))


func _check(label: String, ok: bool) -> void:
	print("%s  %s" % ["ok  " if ok else "FAIL", label])
	if not ok:
		failures += 1
