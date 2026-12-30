extends SceneTree
## Writes DROP_TABLES.md: every enemy's drop table, laid out like an old-school RuneScape wiki page.
## Everything is read from the game's own files, so run it again after changing a chance:
##   Godot_console.exe --headless --path . --script res://tools/make_drop_tables_doc.gd

const OUT := "res://DROP_TABLES.md"
const TIERS := ["Ordinary", "Named", "Boss"]
var db: Node


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	db = root.get_node("ItemDB")
	var files := Array(DirAccess.get_files_at("res://data/enemies"))
	files.sort()
	var enemies: Array[EnemyData] = []
	for f: String in files:
		enemies.append(load("res://data/enemies/" + f))
	enemies.sort_custom(func(a: EnemyData, b: EnemyData) -> bool:
		return a.level < b.level if a.level != b.level else a.resource_path < b.resource_path)
	var t := "# Drop tables\n\nMade by `tools/make_drop_tables_doc.gd` from the game's files. Don't edit it by hand: change the numbers in "
	t += "`data/balance/enemy_loot_rules.tres` (all enemies) or `data/loot/enemies/` (one enemy) and run the tool again. The rules are in `LOOT_PLAN.md`.\n\n"
	t += "**How to read it.** Every kill rolls **once** on the main table, which has 128 slots: 3/128 is about 1 kill in 43. "
	t += "\"Always\" drops come on every kill, and \"side rolls\" and \"special\" lines each have their own chance beside the main table.\n"
	for e in enemies:
		t += _enemy(e, db.enemy_loot(e.id))
	var f := FileAccess.open(OUT, FileAccess.WRITE)
	f.store_string(t)
	f.close()
	print("%s: %d enemies" % [OUT, enemies.size()])
	quit()


func _enemy(e: EnemyData, loot: EnemyLoot) -> String:
	var rules: EnemyLootRules = db.enemy_rules
	var t := "\n## %s (level %d)\n\n`%s` · %s" % [e.display_name, e.level, e.resource_path.get_file().get_basename(), "Animal" if loot.kind == EnemyLoot.Kind.CREATURE else TIERS[loot.tier]]
	t += " · item level %d-%d · souls %s\n\n" % [loot.item_level.x, loot.item_level.y, _span(loot.souls + (loot.signature_table.souls if loot.signature_table else Vector2i.ZERO))]
	var rows: PackedStringArray = []
	# always
	var coins := rules.pick(rules.coins_chance, loot.tier, loot.coins_chance)
	if coins >= 1.0:
		rows.append(_row("Always", "Coins", _span(loot.coins), "every kill"))
	elif loot.signature_table and loot.signature_table.coins_chance >= 1.0:
		rows.append(_row("Always", "Coins", _span(loot.signature_table.coins), "every kill"))
	var side: Array = loot.materials + loot.consumables.filter(func(x: LootEntry) -> bool: return x.chance >= 1.0)
	var special: Array = loot.signature + (loot.signature_table.entries if loot.signature_table else ([] as Array[LootEntry]))
	for x: LootEntry in side + special:
		if x.chance >= 1.0:
			rows.append(_row("Always", _name(x), _span(x.count), "every kill"))
	# the main table, once per look; the same line in several looks is shown once
	var looks: Array = e.looks.map(func(l: EnemyLook) -> EnemyLoot: return l.loot(loot)) if not e.looks.is_empty() else [loot]
	var gear := {}
	var lo := 999
	var hi := 0
	var empty := Vector2i(999, 0)
	for l: EnemyLoot in looks:
		var n := 0
		var used := 0
		for line: Dictionary in db.main_table(l):
			used += line.slices
			if line.what == &"gear":
				n += line.slices
				var key := [line.item, line.slices]
				gear[key] = int(gear.get(key, 0)) + 1
		lo = mini(lo, n)
		hi = maxi(hi, n)
		empty = Vector2i(mini(empty.x, 128 - used), maxi(empty.y, 128 - used))
	for key: Array in gear:
		var note := "" if looks.size() == 1 or gear[key] == looks.size() else " (%d of its %d outfits)" % [gear[key], looks.size()]
		rows.append(_row("Weapons and armor" , key[0].display_name + note, "1", _slots(key[1])))
	for line: Dictionary in db.main_table(looks[0]):
		if line.what == &"food":
			rows.append(_row("Main table", _name(line.entry), _span(line.entry.count), _slots(line.slices)))
		elif line.what == &"coins":
			rows.append(_row("Main table", "Coins", _span(loot.coins), _slots(line.slices)))
	if loot.main_rolls > 0 and hi > 0:
		rows.append(_row("Main table", "Nothing", "", "%s/128" % _span(empty)))
	for x: LootEntry in side:
		if x.chance < 1.0:
			rows.append(_row("Side roll", _name(x), _span(x.count), _odds(x.chance)))
	for x: LootEntry in special:
		if x.chance < 1.0:
			rows.append(_row("Special", _name(x), _span(x.count), _odds(x.chance) + (" (certain the first time)" if x.first_time_flag != &"" else "")))
	if hi > 0:
		var share := rules.pick(rules.uncommon_share, loot.tier, loot.uncommon_share)
		t += "Any piece of its own gear: **%s/128** (%s); %d%% of those are Uncommon.%s\n\n" % [_span(Vector2i(lo, hi)), _odds((lo + hi) / 256.0), roundi(share * 100),
				" It comes in %d outfits and drops only what that one wears." % looks.size() if looks.size() > 1 else ""]
	return t + "| | Item | How many | Chance |\n|---|---|---|---|\n" + "\n".join(rows) + "\n"


func _row(kind: String, item: String, count: String, chance: String) -> String:
	return "| %s | %s | %s | %s |" % [kind, item, count, chance]


func _name(x: LootEntry) -> String:
	var r := maxi(x.rarity, x.item.min_rarity)
	return x.item.display_name + (" (%s)" % ItemInstance.RARITY_NAMES[r] if r > 0 else "")


func _span(v: Vector2i) -> String:
	return str(v.x) if v.x == v.y else "%d-%d" % [v.x, v.y]


func _slots(n: int) -> String:
	return "%d/128 (%s)" % [n, _odds(n / 128.0)]


func _odds(c: float) -> String:
	return "%d%%" % roundi(c * 100) if c >= 0.1 else "1 in %d" % roundi(1.0 / c)
