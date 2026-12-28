extends Node
## Checks how weapons sit in the hands: a bow goes to the left hand and comes back for the guard, survives switching from bow to
## bow and going on the back, and long weapons keep both hands on the handle through their swings.
##   Godot_console --headless --path . --script res://tests/run.gd -- weapon_hold_check

var _failures := 0
var cm: CharacterModel


func _ready() -> void:
	cm = CharacterModel.new()
	cm.add_child((load("res://assets/characters/mannequin/UAL1_Standard.glb") as PackedScene).instantiate())
	add_child(cm)
	cm.set_body(false)
	cm.set_outfit(true, false, "martial")
	for id in ["steel_bow", "hunting_bow", "steel_bow", "hartshorn_longbow", "hartshorn_shortbow", "steel_bow"]:
		await _take(id)
		cm.play(&"Idle", 0.0)
		await _frames(3)
		_check(cm.bow_in_left(), "%s in the left hand" % id)
		_check(cm.is_gripping("l"), "%s: the left hand is closed" % id)
	cm.play(&"Spell_Simple_Shoot", 0.0)
	await _frames(12)
	_check(cm.bow_in_left(), "the bow stays left while shooting")
	cm.play(CharacterModel.ANIM_BLOCK, 0.0)
	await _frames(3)
	_check(not cm.bow_in_left() and cm.is_gripping("r"), "the guard takes the bow in the right hand")
	cm.play(&"Idle", 0.0)
	await _frames(3)
	cm.sheathe(true)
	_check(not cm.is_gripping("l") and not cm.is_gripping("r"), "a bow on the back leaves the hands open")
	cm.sheathe(false)
	await _frames(3)
	_check(cm.bow_in_left(), "drawn again, it is back in the left hand")
	for id in ["steel_2h_sword", "unsworn_greatsword", "reaver_greataxe", "reaver_maul", "executioner_greatsword", "odo_gatebar", "knotted_staff", "mystic_staff"]:
		var w: WeaponData = await _take(id)
		_check(cm.both_hands, "%s is held in both hands" % id)
		for a: AttackData in w.light_combo + [w.heavy]:
			if a == null or a.projectile_speed > 0.0:
				continue
			cm.play(a.anim, 0.0)
			await _frames(12)
			var worst := 0.0
			for i in 50:
				await cm._skeleton.skeleton_updated
				if cm._two_hand_hold.holding:
					worst = maxf(worst, cm._two_hand_hold.miss)
			_check(worst < 0.03, "%s, %s: left hand on the handle (%.3f m off)" % [id, a.anim, worst])
	print("weapon_hold_check: %s (%d failures)" % ["PASS" if _failures == 0 else "FAIL", _failures])
	get_tree().quit(mini(_failures, 1))


func _take(id: String) -> WeaponData:
	var w := load("res://data/weapons/weapon_%s.tres" % id) as WeaponData
	cm.clear_hands()
	cm.both_hands = w.both_hands_always
	cm.hands_choke = w.hands_choke
	cm.hands_apart = w.hands_apart
	cm.attach_to_hand(w.visual_scene.instantiate(), "r")
	await _frames(3)
	return w


func _check(ok: bool, what: String) -> void:
	if not ok:
		_failures += 1
		print("FAIL: ", what)


func _frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame
