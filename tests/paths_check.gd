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
		var ok := sub.skills.size() == 12
		var fields := true
		for n in sub.skills:
			if ids.has(n.id) or spots.has(Vector2i(n.column, n.row)) or (n.requires != &"" and not ids.has(n.requires)):
				ok = false  # twice, on top of another, or listed before what it needs
			ids[n.id] = true
			spots[Vector2i(n.column, n.row)] = true
			if n.mods.is_empty() or n.text_at(1).contains("{") or (n.ability == null and TalentPanel._icon(n) == null) \
					or (n.ability and AbilityIcons.get_icon(n.ability) == null):
				fields = false
				print("     incomplete: ", n.id)
			if n.ability and (not n.ability in sub.abilities or n.required_level != n.ability.unlock_level):
				fields = false
		_check("%s: 12 skills, each in its own place, parents first" % sub.display_name, ok)
		_check("%s: every skill has an effect, a finished text and an icon" % sub.display_name, fields)

	var s := CharacterStats.new(Classes.by_id(&"class_headsman"))
	s.set_level(10)
	_check("no path: no skill points", s.skill_points_total() == 0)
	s.choose_subclass(Subclasses.by_id(&"subclass_knight"))
	_check("level 10 gives 1 skill point", s.skill_points_free() == 1)
	var strike := s.skill_by_id(&"skill_valiant_strike")
	var drill := s.skill_by_id(&"skill_knight_sword_drill")
	_check("the ability is locked until it is learned", not s.ability_unlocked(strike.ability))
	_check("a branch needs the skill above it", s.why_not_raise(drill).begins_with("Learn Valiant Strike"))
	_check("learning it unlocks the ability", s.raise_skill(strike) and s.ability_unlocked(strike.ability))
	_check("no points, no more ranks", not s.raise_skill(strike))
	s.set_level(12)
	_check("a rank-1 ability has no bonus yet", is_equal_approx(s.mod_mult("valiant_strike_damage_mult"), 1.0))
	s.raise_skill(strike)
	_check("rank 2 is 10% stronger", is_equal_approx(s.mod_mult("valiant_strike_damage_mult"), 1.1))
	s.raise_skill(drill)
	_check("a passive counts from rank 1", is_equal_approx(s.mod_mult("damage_mult"), 1.02))
	_check("level 15 skills wait for level 15", s.why_not_raise(s.skill_by_id(&"skill_answer_in_kind")) == "Needs level 15")
	s.set_level(30)
	_check("21 points at level 30, 3 spent", s.skill_points_total() == 21 and s.skill_points_free() == 18)
	for i in 8:
		s.raise_skill(strike)
	_check("a skill stops at its top rank", s.skill_rank(strike.id) == 5 and s.why_not_raise(strike) == "Mastered")
	s.load_skills({"skill_valiant_strike": 99, "skill_nonsense": 4, "skill_knight_unbowed": 1})
	_check("a tampered or old save keeps only what is allowed", s.skills == {&"skill_valiant_strike": 5})
	s.set_level(11)
	_check("too few levels for the points spent: they all come back", s.skills.is_empty() and s.skill_points_free() == 2)
	s.set_level(30)
	s.raise_skill(strike)
	s.clear_subclass()
	_check("leaving the path clears its skills", s.skills.is_empty() and s.skill_points_total() == 0)

	await _setup(&"subclass_knight", 12)
	player.stats.reset_skills()
	player.stats.raise_skill(player.stats.skill_by_id(&"skill_valiant_strike"))
	player.stats.raise_skill(player.stats.skill_by_id(&"skill_valiant_strike"))
	var saved: Dictionary = JSON.parse_string(JSON.stringify(player._skills_to_save()))
	player._load_character({"class": "class_headsman", "level": 12, "xp": 0, "talents": [], "subclass": "subclass_knight", "skills": saved, "inventory": {}})
	_check("ranks survive saving and loading (%s)" % str(player.stats.skills), player.stats.skill_rank(&"skill_valiant_strike") == 2)
	player._load_character({"class": "class_headsman", "level": 20, "xp": 0, "talents": [], "subclass": "subclass_warrior", "inventory": {}})
	_check("a Warrior from before the trees loads with 11 points to spend", player.stats.skill_points_free() == 11)

	# The Talents page, pressed like a player would.
	await _setup(&"subclass_ranger", 12)
	player.stats.reset_skills()
	var page := TalentPanel.new()
	page.player = player
	add_child(page)
	page.toggle()
	await _frames(3)
	_check("with points to spend the page opens on the path (%d medallions)" % page._nodes.size(), page._tab == "path" and page._nodes.size() == 12)
	(page._canvas.get_node("skill_heartseeker") as Button).pressed.emit()
	(page._canvas.get_node("skill_arrow_storm") as Button).pressed.emit()
	_check("a press spends a point; a locked skill refuses", player.stats.skills == {&"skill_heartseeker": 1})
	page._show_tab("class")
	await _frames(2)
	_check("the class tab still has its 12 talents", page._nodes.size() == 12)
	(page._canvas.get_node("talent_sharp_edge") as Button).pressed.emit()
	_check("...and they can still be picked", &"talent_sharp_edge" in player.stats.talents)
	page.queue_free()


# --- Knight -----------------------------------------------------------------------------

func _knight() -> void:
	await _setup(&"subclass_knight", 25)
	_learn_all(1)
	var hp := enemy.health
	_check("Valiant Strike can be used", player.caster.try_use(3))
	await _seconds(1.3)
	_check("Valiant Strike hits (%d -> %d)" % [hp, enemy.health], enemy.health < hp)

	await _setup(&"subclass_knight", 25)
	_learn_all(1)
	player.caster.try_use(4)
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
	player.caster.try_use(5)
	await _seconds(0.5)
	_check("Knight's Charge covers the ground, hits and floors it (%.1f m, %s)" % [from.distance_to(player.global_position), Enemy.State.keys()[enemy.state]],
			from.distance_to(player.global_position) > 4.0 and enemy.health < hp and enemy.state == Enemy.State.PARRIED)

	await _setup(&"subclass_knight", 25)
	var armor := player.stats.armor()
	var block := player.stats.mod_mult("block_stamina_mult")
	var poise := player.max_poise()
	_learn_all(5)
	_check("Knight passives: armor, balance, cheaper blocks", player.stats.armor() > armor + 20.0
			and player.max_poise() > poise * 1.2 and player.stats.mod_mult("block_stamina_mult") < block * 0.75)
	player.health = 5.0
	player.take_damage(500.0, true)
	_check("Unbowed: a killing blow leaves 1 health (%.0f)" % player.health, player.health == 1.0 and not player.is_dead())


# --- Warrior ----------------------------------------------------------------------------

func _warrior() -> void:
	await _setup(&"subclass_warrior", 25)
	_learn_all(1)
	_put(enemy2, Vector3(3, 0, -3))
	player.caster.try_use(4)
	await _seconds(0.5)
	_check("War Cry shakes everything near (deals x%.2f, takes x%.2f)" % [enemy.effects.product("damage_dealt"), enemy.effects.damage_taken_mult()],
			enemy.effects.has_mod(&"war_cry") and enemy2.effects.has_mod(&"war_cry") and enemy.effects.product("damage_dealt") < 0.9
			and absf(enemy.effects.damage_taken_mult() - 1.12) < 0.01)
	await _setup(&"subclass_warrior", 25)
	_learn_all(1)
	var hp := enemy.health
	player.caster.try_use(3)
	await _seconds(1.3)
	_check("Cleave still hits (%d -> %d)" % [hp, enemy.health], enemy.health < hp)

	await _setup(&"subclass_warrior", 25)
	_learn_all(3)
	player.caster.try_use(5)
	await _seconds(0.6)
	var left: float = player.effects.mods[&"red_mist"]["time"] if player.effects.has_mod(&"red_mist") else 0.0
	_check("Red Mist at rank 3 lasts 15 s (%.1f left)" % left, left > 14.0 and left <= 15.0)
	player.health = 40.0
	enemy.health = 1.0
	await _tap("light_attack")
	await _seconds(0.9)
	var after: float = player.effects.mods[&"red_mist"]["time"] if player.effects.has_mod(&"red_mist") else 0.0
	_check("a kill heals (Blood Price: 40 -> %.0f) and feeds the rage (%.1f s left)" % [player.health, after], player.health > 43.0 and after > left - 0.9 + 1.0)

	await _setup(&"subclass_warrior", 25)
	_learn_all(5)
	hp = enemy.effects.buildup[Effects.Status.BLEED]
	await _tap("light_attack")
	await _seconds(0.6)
	_check("Savage Edge: hits build bleed (%.0f)" % enemy.effects.buildup[Effects.Status.BLEED], enemy.effects.buildup[Effects.Status.BLEED] > hp)
	player.health = player.max_health()
	var well := player._skill_damage(enemy, player.weapon.light_combo[0])
	player.health = player.max_health() * 0.3
	_check("Last Stand: harder below 40%% health (x%.2f -> x%.2f)" % [well, player._skill_damage(enemy, player.weapon.light_combo[0])],
			player._skill_damage(enemy, player.weapon.light_combo[0]) > well * 1.2)


# --- Ranger -----------------------------------------------------------------------------

func _ranger() -> void:
	await _setup(&"subclass_ranger", 25)
	_learn_all(1)
	_check("Heartseeker needs a bow", player.caster.why_not(player.stats.abilities()[3]) == "Needs a bow")
	_give(&"item_steel_bow")
	_check("...and works with one", player.weapon.is_bow() and player.caster.why_not(player.stats.abilities()[3]) == "")
	_put(enemy, Vector3(0, 0, -12))
	var hp := enemy.health
	player.caster.try_use(3)
	await _seconds(1.6)
	_check("Heartseeker hits at 12 m (%d -> %d)" % [hp, enemy.health], enemy.health < hp)

	await _setup(&"subclass_ranger", 25)
	_learn_all(1)
	_give(&"item_steel_bow")
	_put(enemy, Vector3(0, 0, -12))
	hp = enemy.health
	player.caster.try_use(4)
	await _seconds(1.0)
	_check("the snare lies there, waiting", is_instance_valid(player.caster._snare) and enemy.health == hp)
	_put(enemy, player.caster._snare.global_position)
	await _seconds(0.2)
	_check("Hunter's Snare springs: hurt, bleeding, held (speed x%.2f)" % enemy.effects.move_mult(),
			enemy.health < hp and enemy.effects.move_mult() < 0.1 and enemy.effects.buildup[Effects.Status.BLEED] > 0.0)

	await _setup(&"subclass_ranger", 25)
	_learn_all(1)
	_give(&"item_steel_bow")
	hp = enemy.health
	player.caster.try_use(5)
	await _seconds(0.5)
	for n in CombatFx.world().get_children():
		if n.get_script() == load("res://game/classes/arrow_storm.gd"):
			(n as Node3D).global_position = enemy.global_position
	await _seconds(2.0)
	var mid := enemy.health
	await _seconds(1.5)
	_check("Arrow Storm keeps hitting (%d -> %d -> %d)" % [hp, mid, enemy.health], mid < hp and enemy.health < mid)

	await _setup(&"subclass_ranger", 25)
	_give(&"item_steel_bow")
	_put(enemy, Vector3(0, 0, -32))  # far enough that nothing lands while we count
	await _tap("light_attack")
	await _seconds(0.35)
	var one := _arrows()
	_learn_all(5)
	await _seconds(1.5)
	for n in _arrow_nodes():  # clear away the first one, wherever it stuck
		n.free()
	await _tap("light_attack")
	await _seconds(0.35)
	_check("Twin Nock: a light shot looses two arrows (%d, then %d)" % [one, _arrows()], one == 1 and _arrows() == 2)
	_put(enemy, Vector3(0, 0, -20))
	var far := player._skill_damage(enemy, player.weapon.light_combo[0])
	_put(enemy, Vector3(0, 0, -5))
	_check("Long Shot: more damage beyond 15 m (x%.2f)" % far, far > 1.2 and is_equal_approx(player._skill_damage(enemy, player.weapon.light_combo[0]), 1.0))
	_check("Fleet of Foot: rolls cost less (%.0f)" % player.roll_cost(), player.roll_cost() < player.tuning.roll_stamina * 0.8)


## Arrows in the air right now.
func _arrows() -> int:
	return _arrow_nodes().size()


func _arrow_nodes() -> Array:
	return CombatFx.world().get_children().filter(func(n: Node) -> bool:
		return n.get_script() == load("res://game/items/arrow.gd") and not n.is_queued_for_deletion())


# --- Assassin ---------------------------------------------------------------------------

func _assassin() -> void:
	var cuts := []
	for behind in [false, true]:
		await _setup(&"subclass_rogue", 25)
		_learn_all(1)
		_give(&"item_steel_dagger")
		player.weapon.crit_chance = -10.0  # no lucky crits in the comparison
		enemy.model.face_instantly(Vector3.FORWARD if behind else Vector3.BACK)
		enemy.data.turn_speed = 0.0
		var before := enemy.health
		player.caster.try_use(3)
		await _seconds(0.8)
		cuts.append(before - enemy.health)
	_check("Throat Cut: far worse from behind (%.0f, %.0f)" % [cuts[0], cuts[1]], cuts[0] > 0.0 and cuts[1] > cuts[0] * 2.0)
	enemy.data.turn_speed = 360.0

	await _setup(&"subclass_rogue", 25)
	_learn_all(1)
	_give(&"item_steel_dagger")
	player.caster.try_use(4)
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

	await _setup(&"subclass_rogue", 25)
	_learn_all(1)
	_give(&"item_steel_dagger")
	_put(enemy, Vector3(2, 0, -5))
	_put(enemy2, Vector3(0, 0, 4))
	hp = enemy.health
	var hp2 := enemy2.health
	player.caster.try_use(5)
	await _seconds(0.5)
	_check("Fan of Knives: hits and poisons what is ahead, not behind (%d -> %d, poison %.0f)" % [hp, enemy.health, enemy.effects.buildup[Effects.Status.POISON]],
			enemy.health < hp and enemy.effects.buildup[Effects.Status.POISON] > 30.0 and enemy2.health == hp2)

	await _setup(&"subclass_rogue", 25)
	_learn_all(5)
	_give(&"item_steel_dagger")
	player.caster.try_use(4)
	await _seconds(0.4)
	var wait: float = player.caster.cooldowns.get(&"ability_vanish", 0.0)
	enemy.health = 1.0
	player.model.face_instantly(enemy.global_position - player.global_position)
	await _tap("light_attack")
	await _seconds(0.6)
	_check("Killing Spree: a kill brings Vanish back sooner (%.1f -> %.1f s)" % [wait, player.caster.cooldowns.get(&"ability_vanish", 0.0)],
			wait > 5.0 and float(player.caster.cooldowns.get(&"ability_vanish", 0.0)) < wait - 9.0)

	# The poison you left counts as your kill too.
	await _setup(&"subclass_rogue", 25)
	_learn_all(5)
	_give(&"item_steel_dagger")
	player.weapon.crit_chance = -10.0
	player.model.face_instantly(enemy.global_position - player.global_position)
	player.caster.try_use(3)
	await _seconds(0.8)
	_check("Envenom: Throat Cut leaves poison as well as its bleed (%.0f, %.0f)" % [enemy.effects.buildup[Effects.Status.POISON], enemy.effects.buildup[Effects.Status.BLEED]],
			enemy.effects.buildup[Effects.Status.POISON] > 0.0 and enemy.effects.buildup[Effects.Status.BLEED] > 0.0)
	player.caster.cooldowns[&"ability_vanish"] = 20.0
	enemy.effects.poison_left = 10.0
	enemy.health = 1.0
	await _seconds(0.5)
	_check("Killing Spree: a death by your poison counts", enemy.state == Enemy.State.DEAD and player.caster.cooldowns[&"ability_vanish"] < 12.0)

	# Vanishing in the middle of its roll must not leave it untouchable.
	await _setup(&"subclass_rogue", 25)
	_learn_all(1)
	enemy._dodge_left = 0.45
	player.caster.cast_effect(player.stats.skill_by_id(&"skill_vanish").ability)
	await _seconds(0.7)
	_check("Vanish during its roll: it can still be hit", player.is_hidden() and enemy._dodge_left <= 0.0)

	# A sure critical counts for the knives.
	var knives := []
	for sure in [false, true]:
		await _setup(&"subclass_rogue", 25)
		_learn_all(1)
		_give(&"item_steel_dagger")
		enemy.model.face_instantly(player.global_position - enemy.global_position)
		if sure:
			player.effects.add_mod(&"feint", 5.0, {"guaranteed_crit": true})
		var full := enemy.health
		player.caster._throw_knives(player.stats.skill_by_id(&"skill_fan_of_knives").ability)
		knives.append(full - enemy.health)
	_check("Fan of Knives: a sure critical counts (%.0f, %.0f)" % knives, knives[0] > 0.0 and knives[1] > knives[0] * 1.3)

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


# --- Helpers ----------------------------------------------------------------------------

## Put points in everything, up to `ranks` each, without counting them.
func _learn_all(ranks: int) -> void:
	for n in player.stats.subclass.skills:
		player.stats.skills[n.id] = mini(ranks, n.max_rank)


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
		if n.get_script() in [load("res://game/items/arrow.gd"), load("res://game/classes/snare_trap.gd"), load("res://game/classes/arrow_storm.gd")]:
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


func _frames(n: int) -> void:
	for i in n:
		await get_tree().physics_frame


func _seconds(s: float) -> void:
	await _frames(ceili(s * Engine.physics_ticks_per_second))


func _check(label: String, ok: bool) -> void:
	print("%s  %s" % ["ok  " if ok else "FAIL", label])
	if not ok:
		failures += 1
