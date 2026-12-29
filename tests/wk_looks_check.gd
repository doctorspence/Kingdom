extends Node
## White Knights' looks (EnemyLook): every look is whole, what it holds is what it drops, and no
## two that stand together match.
##   ... --headless --script res://tests/run.gd -- wk_looks_check
## Add "highcrown" to also fill the whole castle and measure its garrison.

const KINDS := ["zealot", "wk_crossbowman", "wk_cleanser", "wk_recruit"]
var failures := 0
var rng := RandomNumberGenerator.new()


func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	rng.seed = 20261215
	_drops()
	await _in_hand()
	await _squads()
	if "highcrown" in OS.get_cmdline_user_args():
		await _castle()
	print("wk_looks_check: %s (%d failures)" % ["PASS" if failures == 0 else "FAIL", failures])
	get_tree().quit(1 if failures > 0 else 0)


func _check(label: String, ok: bool) -> void:
	print("%s  %s" % ["ok  " if ok else "FAIL", label])
	failures += 0 if ok else 1


func _data(kind: String) -> EnemyData:
	return load("res://data/enemies/enemy_%s.tres" % kind)


## 20000 kills of every look: its own weapon drops, and never another.
func _drops() -> void:
	for kind: String in KINDS:
		var bad := []
		var never := []
		for look in _data(kind).looks:
			var loot := look.loot(ItemDB.enemy_loot(_data(kind).id))
			var seen := {}
			for i in 20000:
				for it: ItemInstance in ItemDB.roll_enemy(loot, rng).items:
					if it.base.is_equipment():
						seen[it.base] = int(seen.get(it.base, 0)) + 1
			var own := [look.main_hand, look.off_hand, look.head, look.shoulders, look.chest, look.hands, look.legs, look.feet]
			for item: ItemData in seen:
				if not item in own:
					bad.append("%s dropped %s" % [look.id, item.id])
			for item: ItemData in own:
				if item and not seen.has(item):
					never.append("%s never dropped %s" % [look.id, item.id])
		_check("%s: %d looks, each drops only what it carries %s" % [kind, _data(kind).looks.size(), bad], bad.is_empty() and _data(kind).looks.size() >= 4)
		_check("%s: and everything it carries can drop %s" % [kind, never], never.is_empty())


## Each look worn by a real enemy: the model in its hand is its item's (or the Order's own for it).
func _in_hand() -> void:
	for kind: String in KINDS:
		var bad := []
		for i in _data(kind).looks.size():
			var e: Enemy = (load("res://game/enemies/%s.tscn" % kind) as PackedScene).instantiate()
			e.net_look = i
			add_child(e)
			var look := e.look
			if look != _data(kind).looks[i] or e.outfit_key() != look.outfit.resource_path:
				bad.append("%d not worn" % i)
			if not look.keep_main_hand:
				var want := look.main_hand_scene if look.main_hand_scene else look.main_hand.weapon.visual_scene
				if e._weapon == null or e._weapon.scene_file_path != want.resource_path:
					bad.append("%s holds the wrong weapon" % look.id)
				if not look.keep_off_hand and (e.data.offhand_scene != null) != (look.off_hand != null):
					bad.append("%s shield" % look.id)
				if look.main_hand.slot == ItemData.Slot.TWO_HAND and look.off_hand:
					bad.append("%s: shield with a two-hander" % look.id)
			if e.data.id != _data(kind).id or e.data.max_health != _data(kind).max_health:
				bad.append("%s changed the enemy" % look.id)
			e.free()
		_check("%s: holds and wears what its look says %s" % [kind, bad], bad.is_empty())
	await get_tree().process_frame


## 60 mixed squads: everybody within 8 m of each other dressed differently.
func _squads() -> void:
	var same := 0
	var worn := {}
	for n in 60:
		var squad: Array[Enemy] = []
		for kind: String in ["zealot", "zealot", "zealot", "wk_crossbowman", "wk_recruit", "wk_recruit"]:
			var e: Enemy = (load("res://game/enemies/%s.tscn" % kind) as PackedScene).instantiate()
			e.position = Vector3(squad.size() % 3, 0, squad.size() / 3) * 1.6
			add_child(e)
			for o in squad:
				same += 1 if o.outfit_key() == e.outfit_key() else 0
			squad.append(e)
			worn[e.outfit_key()] = true
		for e in squad:
			e.free()
	_check("60 squads of six: no two alike (%d pairs alike), %d outfits seen" % [same, worn.size()], same == 0 and worn.size() >= 9)


func _castle() -> void:
	var level: Node = (load("res://levels/highcrown/highcrown.tscn") as PackedScene).instantiate()
	get_tree().root.add_child(level)
	for i in 60:
		await get_tree().process_frame
	var men: Array[Enemy] = []
	for n in get_tree().get_nodes_in_group(&"enemies"):
		if (n as Enemy).look:
			men.append(n)
	var alike := []
	for i in men.size():
		for j in i:
			var d := men[i].global_position.distance_to(men[j].global_position)
			if d < 8.0 and men[i].outfit_key() == men[j].outfit_key():
				alike.append("%s/%s %.1f m" % [men[i].name, men[j].name, d])
	_check("Highcrown: %d Knights with looks, none matching within 8 m %s" % [men.size(), alike], men.size() > 40 and alike.is_empty())
