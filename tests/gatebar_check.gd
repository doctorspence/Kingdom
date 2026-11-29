extends Node
## Odo Vane's Gatebar (boss weapon of Highcrown's first boss): the item, its numbers, the boss
## wielding it, and its 10% drop from his loot table.
##   ... --headless --path . --script res://tests/run.gd -- gatebar_check

var failures := 0


func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	var item := ItemDB.get_item(&"item_odo_gatebar")
	_check("the item exists", item != null)
	if item == null:
		_finish()
		return
	var w := item.weapon
	_check("it is named Odo Vane's Gatebar", item.display_name == "Odo Vane's Gatebar" and w.display_name == item.display_name)
	_check("it has its flavor text", item.flavor.contains("Great Gate") and item.flavor.contains("never once lifted"))
	_check("it is two-handed (two-hand slot, no shield)", w.two_handed and item.slot == ItemData.Slot.TWO_HAND)
	_check("it has a model and an inventory icon", w.visual_scene != null and item.icon != null)
	_check("level requirement in line with Highcrown (7-12): %d" % item.required_level, item.required_level >= 7 and item.required_level <= 12)
	_check("it is a unique: Legendary, so never in the general loot pool", item.min_rarity == ItemInstance.Rarity.LEGENDARY)

	var most_poise := 0.0
	var heaviest := 0.0
	var slowest := 99.0
	var others := 0
	for other: ItemData in ItemDB.all_items():
		if other == item or other.weapon == null or not other.weapon.two_handed:
			continue
		others += 1
		most_poise = maxf(most_poise, other.weapon.poise_damage)
		heaviest = maxf(heaviest, other.weight)
		slowest = minf(slowest, other.weapon.light_combo[0].anim_speed if not other.weapon.light_combo.is_empty() else 99.0)
	_check("poise damage %.0f beats every other two-hander (%d, best %.0f)" % [w.poise_damage, others, most_poise],
			others > 0 and w.poise_damage > most_poise)
	_check("heavier (%.1f vs %.1f) and slower (%.2f vs %.2f) than the others" % [item.weight, heaviest, w.light_combo[0].anim_speed, slowest],
			item.weight > heaviest and w.light_combo[0].anim_speed < slowest)
	_check("its heavy blow has more poise damage than any other two-hander's",
			w.heavy.poise_mult * w.poise_damage > 2.5 * most_poise)
	_check("its model builds (a bar with a Tip marker)", _model_ok(w.visual_scene))

	var odo := load("res://data/enemies/enemy_hc_odo_vane.tres") as EnemyData
	_check("Odo Vane's data exists and is a boss with the kill flag", odo != null and odo.boss and odo.kill_flag == &"hc_odo_killed"
			and odo.phase2_at > 0.0 and not odo.phase2_attacks.is_empty())
	_check("Odo wields the Gatebar (the weapon model he carries)", odo.weapon_scene == w.visual_scene)
	_check("...with no shield", odo.offhand_scene == null)
	var names := ""
	for a: AttackData in odo.attacks:
		names += a.display_name + " | "
	_check("...and the two-handed attack set (%s)" % names, odo.attacks.size() == 3 and not names.contains("Shield"))
	_check("his scene exists", load("res://game/enemies/hc_odo_vane.tscn") != null)

	var table := odo.loot_table
	_check("Odo has his own loot table", table != null and table.resource_path.ends_with("loot_hc_odo.tres"))
	var rng := RandomNumberGenerator.new()
	rng.seed = 424242
	var n := 6000
	var got := 0
	var rarity_ok := true
	var other_loot := true
	for i in n:
		var r := ItemDB.roll(table, rng)
		other_loot = other_loot and r.items.size() >= 3 and r.coins >= 150
		for it: ItemInstance in r.items:
			if it.base.id == &"item_odo_gatebar":
				got += 1
				rarity_ok = rarity_ok and it.rarity == ItemInstance.Rarity.LEGENDARY
	_check("the Gatebar drops about 10%% of the time (%.1f%%)" % (100.0 * got / n), absf(got / float(n) - 0.10) < 0.015)
	_check("...always Legendary, and the named-boss loot still drops with it", rarity_ok and other_loot)
	_finish()


func _model_ok(scene: PackedScene) -> bool:
	if scene == null:
		return false
	var n := scene.instantiate()
	var ok := n.get_node_or_null(^"Mesh") is MeshInstance3D and n.get_node_or_null(^"Tip") != null
	var box := (n.get_node(^"Mesh") as MeshInstance3D).get_aabb()
	ok = ok and box.size.y > 1.4 and box.size.x < 0.4
	n.free()
	return ok


func _check(label: String, ok: bool) -> void:
	print(("ok   " if ok else "FAIL ") + label)
	if not ok:
		failures += 1


func _finish() -> void:
	print("PASS: 0 problem(s)" if failures == 0 else "FAIL: %d problem(s)" % failures)
	get_tree().quit(1 if failures > 0 else 0)
