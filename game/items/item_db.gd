extends Node
## Every base item in data/items/, looked up by ID, plus loot rolling.
## Runs at start-up (autoload "ItemDB").

const ITEMS_DIR := "res://data/items"
const ENEMY_LOOT_DIR := "res://data/loot/enemies"
var balance: LootBalance = load("res://data/balance/loot.tres")
## The enemy drop chances (LOOT_PLAN.md).
var enemy_rules: EnemyLootRules = load("res://data/balance/enemy_loot_rules.tres")

var _items := {}  # id -> ItemData
var _enemy_loot := {}  # enemy id -> EnemyLoot


func _ready() -> void:
	_scan(ITEMS_DIR)
	_scan_enemy_loot()


func _scan_enemy_loot() -> void:
	var dir := DirAccess.open(ENEMY_LOOT_DIR)
	if dir == null:
		return
	for f in dir.get_files():
		var file := f.trim_suffix(".remap")
		if file.ends_with(".tres"):
			var loot := load(ENEMY_LOOT_DIR.path_join(file)) as EnemyLoot
			if loot:
				_enemy_loot[loot.enemy_id] = loot


## What this enemy carries and can drop (null: it has no file, and its old loot table is used).
func enemy_loot(enemy_id: StringName) -> EnemyLoot:
	return _enemy_loot.get(enemy_id)


## For tests: use this loot for an enemy id (null puts the file's back).
func set_enemy_loot(enemy_id: StringName, loot: EnemyLoot) -> void:
	if loot:
		_enemy_loot[enemy_id] = loot
	else:
		_enemy_loot.erase(enemy_id)
		_scan_enemy_loot()


func all_enemy_loot() -> Array:
	return _enemy_loot.values()


func _scan(dir_path: String) -> void:
	var dir := DirAccess.open(dir_path)
	if dir == null:
		return
	for sub in dir.get_directories():
		_scan(dir_path.path_join(sub))
	for f in dir.get_files():
		# Exported games list "x.tres.remap"; load() still wants "x.tres".
		var file := f.trim_suffix(".remap")
		if file.ends_with(".tres"):
			var item := load(dir_path.path_join(file)) as ItemData
			if item:
				_items[item.id] = item


func get_item(id: StringName) -> ItemData:
	return _items.get(id)


func all_items() -> Array:
	return _items.values()


## Roll a table (drop_chance / always / entries): returns {"items": Array[ItemInstance], "coins": int, "souls": int}.
func roll(table: LootTable, rng: RandomNumberGenerator = null) -> Dictionary:
	if rng == null:
		rng = RandomNumberGenerator.new()
		rng.randomize()
	var out: Array[ItemInstance] = []
	for item in table.always:
		out.append(make_item(item, rng.randi_range(table.item_level.x, table.item_level.y), item.min_rarity, rng))
	_roll_entries(table.entries, table.item_level, rng, out)
	if rng.randf() < table.drop_chance:
		var n := rng.randi_range(table.item_count.x, table.item_count.y)
		for i in n:
			var base := _pick_base(table, rng)
			if base == null:
				continue
			var rarity := _pick_rarity(table.rarity_weights, rng)
			if i == 0:
				rarity = maxi(rarity, table.guaranteed_min_rarity)
			out.append(make_item(base, rng.randi_range(table.item_level.x, table.item_level.y), rarity, rng))
	return {
		"items": out,
		"coins": rng.randi_range(table.coins.x, table.coins.y) if rng.randf() < table.coins_chance else 0,
		"souls": rng.randi_range(table.souls.x, table.souls.y),
	}


## Roll one enemy's drops (LOOT_PLAN.md). Same result shape as roll().
##   - Materials and consumables: each line rolls on its own.
##   - Equipment: one roll per max_equipment. Uncommon chance first, then the Common chance;
##     if either hits, ONE piece of the enemy's own equipped gear drops. Never anything else.
##   - Creatures never drop equipment.
##   - Signature lines and table on top (named enemies and bosses).
func roll_enemy(loot: EnemyLoot, rng: RandomNumberGenerator = null) -> Dictionary:
	if rng == null:
		rng = RandomNumberGenerator.new()
		rng.randomize()
	var rules := enemy_rules if enemy_rules else EnemyLootRules.new()
	var out: Array[ItemInstance] = []
	_roll_entries(loot.materials, loot.item_level, rng, out)
	_roll_entries(loot.consumables, loot.item_level, rng, out)
	var pieces := loot.equipped()
	var common_chance := rules.pick(rules.equipment_chance, loot.tier, loot.equipment_chance)
	var green_chance := rules.pick(rules.uncommon_chance, loot.tier, loot.uncommon_chance)
	for k in loot.max_equipment:
		if pieces.is_empty():
			break
		var r := rng.randf()
		var rarity := -1
		if r < green_chance:
			rarity = ItemInstance.Rarity.UNCOMMON
		elif r < green_chance + common_chance:
			rarity = ItemInstance.Rarity.COMMON
		if rarity < 0:
			continue
		var piece := _pick_piece(pieces, rules, rng)
		pieces.erase(piece)
		var base: ItemData = piece.item
		out.append(make_item(base, rng.randi_range(loot.item_level.x, loot.item_level.y), maxi(rarity, base.min_rarity), rng))
	_roll_entries(loot.signature, loot.item_level, rng, out)
	var coins := 0
	if rng.randf() < rules.pick(rules.coins_chance, loot.tier, loot.coins_chance):
		coins = rng.randi_range(loot.coins.x, loot.coins.y)
	var souls := rng.randi_range(loot.souls.x, loot.souls.y)
	if loot.signature_table:
		var extra := roll(loot.signature_table, rng)
		out.append_array(extra.items)
		coins += int(extra.coins)
		souls += int(extra.souls)
	return {"items": out, "coins": coins, "souls": souls}


func _pick_piece(pieces: Array[Dictionary], rules: EnemyLootRules, rng: RandomNumberGenerator) -> Dictionary:
	var total := 0.0
	for p in pieces:
		total += float(rules.slot_weights.get(String(p.slot), 1.0))
	var r := rng.randf() * total
	for p in pieces:
		r -= float(rules.slot_weights.get(String(p.slot), 1.0))
		if r <= 0.0:
			return p
	return pieces.back()


## Old-school lines: each one rolls on its own (shared by loot tables and enemy loot).
func _roll_entries(entries: Array[LootEntry], item_level: Vector2i, rng: RandomNumberGenerator, out: Array[ItemInstance]) -> void:
	for entry in entries:
		if entry == null or entry.item == null or rng.randf() >= entry.chance:
			continue
		var level := rng.randi_range(item_level.x, item_level.y)
		var n := rng.randi_range(entry.count.x, entry.count.y)
		var rarity := maxi(entry.rarity, entry.item.min_rarity) if entry.rarity < 0 else entry.rarity
		if entry.item.stack_max > 1:
			var stack := make_item(entry.item, level, rarity, rng)
			stack.count = mini(n, entry.item.stack_max)
			out.append(stack)
		else:
			for i in n:
				out.append(make_item(entry.item, level, rarity, rng))


## Make a real item with random bonus rolls for its rarity.
func make_item(base: ItemData, ilvl: int, rarity: int, rng: RandomNumberGenerator = null) -> ItemInstance:
	if rng == null:
		rng = RandomNumberGenerator.new()
		rng.randomize()
	var it := ItemInstance.make(base, ilvl, rarity)
	if base.slot == ItemData.Slot.CONSUMABLE or base.slot == ItemData.Slot.NONE:
		it.rarity = ItemInstance.Rarity.COMMON
		return it
	var pool := PackedStringArray()
	for k in balance.bonus_ranges:
		if k in balance.weapon_only and base.weapon == null:
			continue
		pool.append(k)
	for i in ItemInstance.BONUS_COUNT[it.rarity]:
		if pool.is_empty():
			break
		var k := pool[rng.randi() % pool.size()]
		pool.remove_at(pool.find(k))
		var r: Vector2 = balance.bonus_ranges[k]
		var v := rng.randf_range(r.x, r.y)
		if not (k in balance.flat_bonuses):
			v *= 1.0 + balance.per_ilvl * (ilvl - 1)
			v = roundf(v)
		it.bonuses[k] = v
	return it


func _pick_base(table: LootTable, rng: RandomNumberGenerator) -> ItemData:
	var candidates: Array = table.items if not table.items.is_empty() else _general_pool(rng)
	candidates = candidates.filter(func(i: ItemData) -> bool: return i.min_rarity < ItemInstance.Rarity.LEGENDARY)
	if candidates.is_empty():
		return null
	return candidates[rng.randi() % candidates.size()]


## Pick a category (weapon / shield / armor / jewelry), then items of it.
func _general_pool(rng: RandomNumberGenerator) -> Array:
	var weights := balance.category_weights
	var total := 0.0
	for w in weights:
		total += w
	var r := rng.randf() * total
	var cat := 0
	for i in weights.size():
		r -= weights[i]
		if r <= 0.0:
			cat = i
			break
	return _items.values().filter(func(i: ItemData) -> bool:
		if i.made_for != &"":
			return false
		match cat:
			0: return i.weapon != null
			1: return i.shield != null
			2: return i.slot in [ItemData.Slot.HEAD, ItemData.Slot.SHOULDERS, ItemData.Slot.CHEST, ItemData.Slot.HANDS,
					ItemData.Slot.LEGS, ItemData.Slot.FEET, ItemData.Slot.CLOAK]
			_: return i.slot in [ItemData.Slot.NECK, ItemData.Slot.RING]
	)


func _pick_rarity(weights: PackedFloat32Array, rng: RandomNumberGenerator) -> int:
	var total := 0.0
	for w in weights:
		total += w
	var r := rng.randf() * total
	for i in weights.size():
		r -= weights[i]
		if r <= 0.0:
			return i
	return 0
