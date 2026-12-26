extends Node
## Enemy loot check (LOOT_PLAN.md): enemies drop only what they carry, creatures drop only
## parts of themselves, and the drop rates match data/balance/enemy_loot_rules.tres over
## large simulated samples. Pure data, no level needed.
##   ... --headless --script res://tests/run.gd -- enemy_loot_check

var failures := 0
var rng := RandomNumberGenerator.new()


func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	rng.seed = 20261129
	_every_enemy_has_a_file()
	_gear_is_sane()
	_only_what_they_carry()
	_named_cases()
	_creatures()
	_rates()
	_bosses_and_named()
	_old_tables_still_work()
	print("enemy_loot_check: %s (%d failures)" % ["PASS" if failures == 0 else "FAIL", failures])
	get_tree().quit(1 if failures > 0 else 0)


## The loot for an enemy, found the way the game finds it: by the id inside its data file.
func _loot(file: String) -> EnemyLoot:
	var data := load("res://data/enemies/%s.tres" % file) as EnemyData
	return ItemDB.enemy_loot(data.id) if data else null


func _every_enemy_has_a_file() -> void:
	var missing := []
	for f in DirAccess.get_files_at("res://data/enemies"):
		var id := f.trim_suffix(".remap").get_basename()
		var loot := _loot(id)  # by the data's own id, as Loot.enemy_died does
		if loot == null or loot.resource_path.get_file().get_basename() != id:
			missing.append(id)
	_check("every enemy has its own loot file in data/loot/enemies (missing: %s)" % [missing], missing.is_empty())
	_check("the drop chances load from data/balance/enemy_loot_rules.tres", ItemDB.enemy_rules != null
			and ItemDB.enemy_rules.resource_path.ends_with("enemy_loot_rules.tres"))


## Each slot holds an item for that slot, and no unique hides in the ordinary gear.
func _gear_is_sane() -> void:
	var bad := []
	var fits := {
		&"main_hand": [ItemData.Slot.MAIN_HAND, ItemData.Slot.TWO_HAND], &"off_hand": [ItemData.Slot.OFF_HAND],
		&"head": [ItemData.Slot.HEAD], &"shoulders": [ItemData.Slot.SHOULDERS], &"chest": [ItemData.Slot.CHEST],
		&"hands": [ItemData.Slot.HANDS], &"legs": [ItemData.Slot.LEGS], &"feet": [ItemData.Slot.FEET],
		&"cloak": [ItemData.Slot.CLOAK], &"accessory": [ItemData.Slot.NECK, ItemData.Slot.RING],
	}
	for loot: EnemyLoot in ItemDB.all_enemy_loot():
		for slot in EnemyLoot.SLOTS:
			var it: ItemData = loot.get(slot)
			if it == null:
				continue
			if loot.kind == EnemyLoot.Kind.CREATURE:
				bad.append("%s: a creature with %s" % [loot.enemy_id, it.id])
			elif not (it.slot in fits[slot]):
				bad.append("%s: %s in %s" % [loot.enemy_id, it.id, slot])
			elif it.min_rarity >= ItemInstance.Rarity.RARE:
				bad.append("%s: unique %s in ordinary gear" % [loot.enemy_id, it.id])
	_check("gear slots hold the right kind of item, creatures hold none, uniques only in Signature %s" % [bad], bad.is_empty())


## The core rule: over many kills, every piece of equipment is one it carries (or its signature).
func _only_what_they_carry() -> void:
	var bad := []
	for loot: EnemyLoot in ItemDB.all_enemy_loot():
		var allowed := {}
		for p in loot.equipped():
			allowed[p.item.id] = true
		for e in loot.signature:
			allowed[e.item.id] = true
		if loot.signature_table:
			for e in loot.signature_table.entries:
				allowed[e.item.id] = true
			for it in loot.signature_table.always:
				allowed[it.id] = true
		for i in 3000:
			for it: ItemInstance in ItemDB.roll_enemy(loot, rng).items:
				if it.base.is_equipment() and not allowed.has(it.base.id):
					bad.append("%s dropped %s" % [loot.enemy_id, it.base.id])
	_check("3000 kills of every enemy: equipment only from what it carries %s" % [bad.slice(0, 5)], bad.is_empty())


func _drops_of(id: String, kills: int) -> Dictionary:
	var seen := {}
	var loot := _loot(id)
	for i in kills:
		for it: ItemInstance in ItemDB.roll_enemy(loot, rng).items:
			seen[it.base.id] = int(seen.get(it.base.id, 0)) + 1
	return seen


func _named_cases() -> void:
	var n := 50000
	var sword := _drops_of("enemy_bandit_sword", n)
	var robes := ["item_wizard_robe_top", "item_wizard_robe_bottom", "item_wizard_hat"]
	_check("sword-and-shield bandit: never a wizard robe in %d kills, but its own sword (%d) and shield (%d)" % [n, sword.get(&"item_steel_sword", 0), sword.get(&"item_round_shield", 0)],
			robes.all(func(r: String) -> bool: return not sword.has(StringName(r)))
			and sword.get(&"item_steel_sword", 0) > 0 and sword.get(&"item_round_shield", 0) > 0)
	var archer := _drops_of("enemy_bandit_archer", n)
	var weapons := archer.keys().filter(func(k: StringName) -> bool: return ItemDB.get_item(k).weapon != null)
	_check("crossbow bandit: no swords or other weapons (%s), bolts drop (%d)" % [weapons, archer.get(&"item_crossbow_bolts", 0)],
			weapons.is_empty() and archer.get(&"item_crossbow_bolts", 0) > 0)
	var acolyte := _drops_of("enemy_wk_acolyte", n)
	var allowed := [&"item_wooden_staff", &"item_leather_boots"]
	var gear := acolyte.keys().filter(func(k: StringName) -> bool: return ItemDB.get_item(k).is_equipment())
	_check("robed acolyte (caster): only its staff and boots %s" % [gear],
			gear.all(func(k: StringName) -> bool: return k in allowed) and gear.size() >= 2)


func _creatures() -> void:
	for id in ["enemy_hound", "enemy_mire_hound", "enemy_war_dog"]:
		var loot := _loot(id)
		var equipment := 0
		var coins := 0
		var parts := 0
		for i in 20000:
			var r := ItemDB.roll_enemy(loot, rng)
			coins += int(r.coins)
			for it: ItemInstance in r.items:
				if it.base.is_equipment():
					equipment += 1
				elif it.base.slot == ItemData.Slot.NONE:
					parts += 1
		_check("%s (creature): no weapons or armor and no coins in 20000 kills, %d animal parts" % [id, parts],
				loot.kind == EnemyLoot.Kind.CREATURE and equipment == 0 and coins == 0 and parts > 20000)
	var wolf := _drops_of("enemy_hound", 10000)
	_check("a wolf drops pelt, fangs, claws and meat", [&"item_wolf_pelt", &"item_fang", &"item_claw", &"item_raw_meat"].all(
			func(k: StringName) -> bool: return wolf.has(k)))


## Ordinary enemies: the configured chances, measured over 100,000 kills.
func _rates() -> void:
	var rules := ItemDB.enemy_rules
	var n := 100000
	var loot := _loot("enemy_bandit_sword")
	var common := 0
	var green := 0
	var rare_up := 0
	var more_than_one := 0
	var any_material := 0
	var any_food := 0
	var coins := 0
	for i in n:
		var r := ItemDB.roll_enemy(loot, rng)
		var pieces := 0
		var mat := false
		var food := false
		for it: ItemInstance in r.items:
			if it.base.is_equipment():
				pieces += 1
				if it.rarity == ItemInstance.Rarity.COMMON:
					common += 1
				elif it.rarity == ItemInstance.Rarity.UNCOMMON:
					green += 1
				else:
					rare_up += 1
			elif it.base.slot == ItemData.Slot.NONE:
				mat = true
			else:
				food = true
		more_than_one += 1 if pieces > 1 else 0
		any_material += 1 if mat else 0
		any_food += 1 if food else 0
		coins += 1 if r.coins > 0 else 0
	var c := common / float(n)
	var g := green / float(n)
	_check("bandit: Common gear %.2f%% (set %.0f%%), Uncommon %.2f%% (set %.0f%%), over %d kills" % [100 * c, 100 * rules.equipment_chance[0], 100 * g, 100 * rules.uncommon_chance[0], n],
			absf(c - rules.equipment_chance[0]) < 0.003 and absf(g - rules.uncommon_chance[0]) < 0.0015)
	_check("bandit: never Rare+ gear (%d) and never two pieces from one kill (%d)" % [rare_up, more_than_one], rare_up == 0 and more_than_one == 0)
	_check("bandit: materials %.0f%% (50-80), coins %.0f%% (30-60), food %.0f%% (10-20)" % [100.0 * any_material / n, 100.0 * coins / n, 100.0 * any_food / n],
			_in(any_material / float(n), 0.5, 0.8) and _in(coins / float(n), 0.3, 0.6) and _in(any_food / float(n), 0.1, 0.2))
	# Every ordinary humanoid: inside the brief's bands, and its gear stays in the 2-5% / 0.5-1.5% bands.
	var bad := []
	for l: EnemyLoot in ItemDB.all_enemy_loot():
		if l.tier != EnemyLoot.Tier.ORDINARY or l.kind != EnemyLoot.Kind.HUMANOID:
			continue
		var eq := rules.pick(rules.equipment_chance, l.tier, l.equipment_chance)
		var un := rules.pick(rules.uncommon_chance, l.tier, l.uncommon_chance)
		var p_mat := 1.0 - _none_chance(l.materials)
		var p_food := 1.0 - _none_chance(l.consumables)
		if not (_in(eq, 0.02, 0.05) and _in(un, 0.005, 0.015) and _in(p_mat, 0.5, 0.8) and _in(p_food, 0.1, 0.2)):
			bad.append("%s (gear %.3f/%.3f, materials %.2f, food %.2f)" % [l.enemy_id, eq, un, p_mat, p_food])
		for e in l.signature:
			if e.item.is_equipment():
				bad.append("%s has signature gear but is ordinary" % l.enemy_id)
	_check("every ordinary enemy's numbers sit in the brief's bands %s" % [bad], bad.is_empty())
	# Rare stays rare: the Gullet's chase item on the Captain, 1 in 200.
	var picks := int(_drops_of("enemy_bandit_captain", 100000).get(&"item_harls_pick", 0))
	_check("Captain: Harl's Black Pick %d in 100000 (about 1/200)" % picks, picks > 380 and picks < 620)


func _none_chance(entries: Array[LootEntry]) -> float:
	var p := 1.0
	for e in entries:
		p *= 1.0 - e.chance
	return p


func _bosses_and_named() -> void:
	var n := 20000
	var harl := _loot("enemy_harl")
	var potions_ok := true
	var picks := 0
	for i in n:
		var r := ItemDB.roll_enemy(harl, rng)
		var potions := 0
		for it: ItemInstance in r.items:
			if it.base.id == &"item_health_potion":
				potions += it.count
			if it.base.id == &"item_harls_pick":
				picks += 1
				potions_ok = potions_ok and it.rarity == ItemInstance.Rarity.EPIC
		potions_ok = potions_ok and potions >= 2 and r.coins >= 100
	_check("Harl keeps his Gullet table: 2 potions and 100+ coins every kill, Epic pick about 1/128 (%d in %d)" % [picks, n],
			potions_ok and picks > 80 and picks < 240)
	var odo := _loot("enemy_hc_odo_vane")
	var bars := 0
	var legendary := true
	var seals := true
	for i in n:
		var r := ItemDB.roll_enemy(odo, rng)
		var seal := false
		for it: ItemInstance in r.items:
			if it.base.id == &"item_odo_gatebar":
				bars += 1
				legendary = legendary and it.rarity == ItemInstance.Rarity.LEGENDARY
			seal = seal or it.base.id == &"item_order_seal"
		seals = seals and seal
	_check("Odo Vane: his gatebar about 10%% (%.1f%%), always Legendary, an Order Seal every kill" % (100.0 * bars / n),
			absf(bars / float(n) - 0.1) < 0.01 and legendary and seals)
	var nooses := int(_drops_of("enemy_hobb", 2000).get(&"item_hobbs_noose", 0))
	_check("Hobb always drops his noose (%d / 2000)" % nooses, nooses == 2000)
	_witchfinders_hat()
	# Bosses and elites get better gear odds than ordinary enemies.
	var rules := ItemDB.enemy_rules
	_check("gear odds rise with tier (ordinary < elite < boss)", rules.equipment_chance[0] < rules.equipment_chance[1]
			and rules.equipment_chance[1] < rules.equipment_chance[2] and rules.uncommon_chance[0] < rules.uncommon_chance[2])


## He wears it, so he can drop it: always the first time in a world, then about 1 kill in 50.
func _witchfinders_hat() -> void:
	var loot := _loot("enemy_wh_witchfinder")
	var flag: StringName = loot.signature[0].first_time_flag
	WorldState.flags.erase(flag)
	var first: Array[ItemInstance] = []
	Loot._first_time(loot, first)
	var again: Array[ItemInstance] = []
	Loot._first_time(loot, again)
	WorldState.flags.erase(flag)
	_check("the Witchfinder's Hat: one, Legendary, on the first kill in a world; not promised again", first.size() == 1
			and first[0].base.id == &"item_witchfinders_hat" and first[0].rarity == ItemInstance.Rarity.LEGENDARY and again.is_empty())
	var hats := int(_drops_of("enemy_wh_witchfinder", 50000).get(&"item_witchfinders_hat", 0))
	_check("...after that about 1 in 50 (%d in 50000)" % hats, hats > 850 and hats < 1150)


## Chests, raid rewards and vendors still roll their own tables, unchanged.
func _old_tables_still_work() -> void:
	var raid := load("res://data/loot/loot_raid.tres") as LootTable
	var ok := true
	for i in 500:
		var r := ItemDB.roll(raid, rng)
		ok = ok and r.items.size() >= 1 and r.items[0].rarity >= ItemInstance.Rarity.UNCOMMON and r.coins >= 60
	_check("the camp raid chest still gives its guaranteed Uncommon+ item and coins", ok)
	var hobb := load("res://data/loot/loot_hobb.tres") as LootTable
	_check("old named tables still roll (Hobb's noose via his old table)", ItemDB.roll(hobb, rng).items.any(
			func(it: ItemInstance) -> bool: return it.base.id == &"item_hobbs_noose"))


func _in(v: float, lo: float, hi: float) -> bool:
	return v >= lo - 0.0001 and v <= hi + 0.0001


func _check(label: String, ok: bool) -> void:
	print("%s  %s" % ["ok  " if ok else "FAIL", label])
	if not ok:
		failures += 1
