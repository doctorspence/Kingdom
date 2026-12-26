extends Node
## Automated damage check: how many blows from a basic enemy kill each class, and that no
## single blow (or unfuried combo) kills a full-health character of the right level.
##   ... --headless --script res://tests/run.gd -- damage_check

const STARTING := []  # no extra gear: only what the class starts with
const LEATHER := ["item_leather_hood", "item_leather_pauldrons", "item_leather_body",
		"item_leather_gloves", "item_leather_breeches", "item_leather_boots"]
const CHAIN := ["item_leather_hood", "item_leather_pauldrons", "item_chainmail_body",
		"item_mail_gauntlets", "item_chainmail_legs", "item_leather_boots"]
const PLATE := ["item_leather_hood", "item_leather_pauldrons", "item_platebody",
		"item_mail_gauntlets", "item_plate_legs", "item_leather_boots"]
const CLASSES := [&"class_bulwark", &"class_headsman", &"class_lamplighter"]
## Player level, the zone's basic swing [enemy file, attack index], basic gear [items, item level],
## good gear, and the allowed hits-to-kill [basic, good].
const ROWS := [
	[1, ["bandit_pick", 0], [STARTING, 1], [LEATHER, 1], [2, 4], [3, 6]],
	[5, ["bandit_pick", 0], [STARTING, 1], [CHAIN, 5], [3, 4], [4, 6]],
	[10, ["wk_recruit", 1], [LEATHER, 1], [PLATE, 10], [4, 6], [6, 8]],
	[14, ["drowned", 0], [LEATHER, 5], [PLATE, 10], [4, 6], [6, 8]],
]
## The Vanguard is the tank: this many hits more than the others are still fine.
const TANK_EXTRA := 2

var failures := 0


func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	print("class     lvl | basic gear: hp armor dmg hits | good gear: hp armor dmg hits")
	for row in ROWS:
		var data := _enemy(row[1][0])
		var attack: AttackData = data.attacks[row[1][1]]
		for id in CLASSES:
			var line := "%-9s %3d |" % [Classes.by_id(id).display_name, row[0]]
			var hits: Array[int] = []
			for gear in [row[2], row[3]]:
				var s := _stats(id, row[0], gear)
				var dmg := _damage(s, attack.base_damage, data.level)
				hits.append(ceili(s.max_health() / dmg))
				line += " %4d %4d %5.1f %3d |" % [s.max_health(), roundi(s.effective_armor()), dmg, hits[-1]]
			print(line)
			var extra := TANK_EXTRA if id == &"class_bulwark" else 0
			for i in 2:
				var band: Array = row[4 + i]
				_check("%s level %d, %s gear: %d hits (%d to %d)" % [Classes.by_id(id).display_name, row[0],
						["basic", "good"][i], hits[i], band[0], band[1] + extra], hits[i] >= band[0] and hits[i] <= band[1] + extra)

	_check_better_armor_matters()
	_check_no_one_shots()
	await _check_player_uses_it()
	print("PASS: 0 problem(s)" if failures == 0 else "FAIL: %d problem(s)" % failures)
	get_tree().quit(1 if failures > 0 else 0)


## Leather, chain and plate at the same item level each soak more of a blow than the one before.
func _check_better_armor_matters() -> void:
	for lvl in [10, 14]:
		for id in CLASSES:
			var taken: Array[float] = []
			for gear in [LEATHER, CHAIN, PLATE]:
				taken.append(_damage(_stats(id, lvl, [gear, 10]), 50.0, lvl))
			_check("%s level %d: leather %.1f > chain %.1f > plate %.1f" % [Classes.by_id(id).display_name, lvl,
					taken[0], taken[1], taken[2]], taken[0] > taken[1] + 1.0 and taken[1] > taken[2] + 1.0)


## Every attack of every enemy against the flimsiest character (Mystic, basic gear) two levels
## under it: no single blow kills (also with grip and fury), and no full combo does without fury.
func _check_no_one_shots() -> void:
	var bad: Array[String] = []
	for file in DirAccess.get_files_at("res://data/enemies"):
		if not file.ends_with(".tres"):
			continue
		var data: EnemyData = load("res://data/enemies/" + file)
		var lvl := maxi(1, data.level - 2)
		var s := _stats(&"class_lamplighter", lvl, [LEATHER, 1] if lvl >= 8 else [STARTING, 1])
		var all: Array = []
		all.append_array(data.attacks)
		all.append_array(data.phase2_attacks)
		var grips := false
		for a: AttackData in all:
			grips = grips or a.grip
		for a: AttackData in all:
			var raw := a.base_damage
			var burst := a.burst_damage if a.burst_radius > 0.0 else 0.0
			var one := maxf(raw * (data.grip_damage_mult if grips else 1.0), burst) * (1.3 if data.martyr_fury else 1.0)
			if _damage(s, one, data.level) >= s.max_health():
				bad.append("%s '%s' one blow %.0f vs %.0f hp" % [file, a.display_name, _damage(s, one, data.level), s.max_health()])
			var combo := _damage(s, raw, data.level) * (1 + a.extra_hits.size())
			if a.extra_hits.size() > 0 and combo >= s.max_health():
				bad.append("%s '%s' combo %.0f vs %.0f hp" % [file, a.display_name, combo, s.max_health()])
			if raw > 100.0:
				bad.append("%s '%s' raw %.0f over 100" % [file, a.display_name, raw])
	for line in bad:
		print("      " + line)
	_check("no blow or combo kills a full-health character of the right level", bad.is_empty())


## A real blow on a real player loses what the player armor formula says.
func _check_player_uses_it() -> void:
	var scene: Node = load("res://levels/sandbox/combat_test.tscn").instantiate()
	get_tree().root.add_child(scene)
	await _frames(20)
	var player := get_tree().get_first_node_in_group(&"player") as Player
	for n in get_tree().get_nodes_in_group(&"enemies"):
		n.queue_free()
	player._set_class(Classes.by_id(&"class_headsman"))
	player._give_starting_gear()
	player.set_level(5)
	player.effects.clear_all()
	player.respawn()
	await _frames(120)
	var before := player.health
	var hit := HitInfo.new()
	hit.damage = 50.0
	hit.attacker_level = 4
	hit.unblockable = true
	hit.parryable = false
	hit.origin = player.global_position + Vector3(0, 0, 2)
	player.receive_hit(hit)
	var expected := 50.0 * (1.0 - HitInfo.player_armor_reduction(player.stats.effective_armor(), 4))
	_check("a real blow takes %.1f health (formula says %.1f)" % [before - player.health, expected],
			absf(before - player.health - expected) < 0.5)


func _enemy(file: String) -> EnemyData:
	return load("res://data/enemies/enemy_%s.tres" % file)


func _stats(id: StringName, lvl: int, gear: Array) -> CharacterStats:
	var s := CharacterStats.new(Classes.by_id(id))
	s.level = lvl
	var inv := Inventory.new()
	for base in s.class_data.starting_items:
		_wear(inv, base, 1)
	for item_id in gear[0]:
		_wear(inv, load("res://data/items/armor/%s.tres" % item_id), gear[1])
	s.gear = inv
	return s


func _wear(inv: Inventory, base: ItemData, ilvl: int) -> void:
	var it := ItemInstance.make(base, ilvl, ItemInstance.Rarity.COMMON)
	inv.backpack.add(it)
	inv.equip(it.uid)


func _damage(s: CharacterStats, raw: float, attacker_level: int) -> float:
	return raw * (1.0 - HitInfo.player_armor_reduction(s.effective_armor(), attacker_level))


func _check(what: String, ok: bool) -> void:
	print(("ok    " if ok else "FAIL  ") + what)
	if not ok:
		failures += 1


func _frames(n: int) -> void:
	for i in n:
		await get_tree().physics_frame
