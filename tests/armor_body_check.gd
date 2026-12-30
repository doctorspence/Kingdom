extends Node
## Checks the bare body under the class clothes (assets/characters/hero/hero_bare.gd): with every mix of
## armor, on every class look, each part of the body shows exactly once: clothes, skin or armor, never two
## skins on top of each other and never a gap.
##   Godot_console --headless --path . --script res://tests/run.gd -- armor_body_check

const Outcast := preload("res://assets/equipment/eq_outcast.gd")
const CHESTS := ["", "Chainmail/chainmail_body", "Plate/platebody", "Leather/leather_body", "Sunseam/sunseam_top", "Mystic/mystic_robe_top", "KnightPlate/knight_breastplate", "NormanMail/norman_hauberk"]
const LEGS := ["", "Chainmail/chainmail_legs", "Plate/plate_legs", "Leather/leather_breeches", "Sunseam/sunseam_bottom", "Mystic/mystic_robe_skirt", "KnightPlate/knight_leg_plates", "NormanMail/norman_hose"]
const HANDS := ["", "Leather/leather_gloves"]
const HEADS := ["", "Leather/leather_hood", "KnightPlate/knight_great_helm", "NormanMail/kettle_hat", "Sunseam/sunseam_hat"]
## look -> its own pieces for each part of the body
const OWN := {
	"outcast": {"neck": "skin", "torso": "shirt", "hands": "hands", "legs": "trousers"},
	"vanguard": {"neck": "", "torso": "coat", "hands": "", "legs": "hose"},
	"mystic": {"neck": "", "torso": "robe", "hands": "", "legs": "trousers"},
	"martial": {"neck": "", "torso": "shirt", "hands": "", "legs": "trousers"},   # with the sculpted body, neck and hands are the bare body's own
}

var _failures := 0
var _looked := 0
var _scenes: Dictionary = {"": null}


func _ready() -> void:
	for look: String in OWN:
		var cm := CharacterModel.new()
		cm.add_child((load("res://assets/characters/mannequin/UAL1_Standard.glb") as PackedScene).instantiate())
		add_child(cm)
		cm.set_body(false)
		cm.set_outfit(true, false, look)
		for section in Outcast.Bare.PIECES:
			_check("%s has the bare %s" % [look, section], cm._outfit.has("bare_" + section))
		for chest in CHESTS:
			for legs in LEGS:
				for hands in HANDS:
					for head in HEADS:
						_wear(cm, {"chest": chest, "legs": legs, "hands": hands, "head": head})
						_look_at(cm, look, chest, legs, hands, head)
		cm.queue_free()
	print("%s: %d problem(s) in %d outfits" % ["PASS" if _failures == 0 else "FAIL", _failures, _looked])
	get_tree().quit(_failures)


func _wear(cm: CharacterModel, set_: Dictionary) -> void:
	for slot in set_:
		var key: String = set_[slot]
		if not _scenes.has(key):
			_scenes[key] = load("res://assets/equipment/Armor/%s.scn" % key)
		cm.set_armor(slot, _scenes[key])


func _look_at(cm: CharacterModel, look: String, chest: String, legs: String, hands: String, head: String) -> void:
	_looked += 1
	var own: Dictionary = OWN[look]
	var tag := "%s [%s %s %s %s]" % [look, chest, legs, hands, head]
	_one(tag + " neck", [_shows(cm, own.neck), _shows(cm, "bare_neck")])
	# the skin in the open neck of the Mystic's robe is there on purpose
	_one(tag + " torso", [_shows(cm, own.torso), _shows(cm, "bare_chest") and not (look == "mystic" and _shows(cm, "robe")), chest != ""])
	if look != "martial":   # its short sleeves show the arm on purpose
		_one(tag + " upper arms", [_shows(cm, own.torso), _shows(cm, "bare_upper_arms"), chest != ""])
	_one(tag + " hands", [_shows(cm, own.hands), _shows(cm, "bare_hands"), hands != ""])
	_one(tag + " legs", [_shows(cm, own.legs), _shows(cm, "bare_legs"), legs != ""])
	_one(tag + " hips", [_shows(cm, own.legs), _shows(cm, "bare_hips"), legs != ""])
	_one(tag + " wrists", [_shows(cm, own.neck), _shows(cm, "bare_wrists"), chest == "Sunseam/sunseam_top"])
	var cape := false
	for n in cm._armor.get("head", []):
		cape = cape or (n.has_meta("mantle") and n.visible)
	if head.ends_with("_hood") and cape != (chest.begins_with("Leather") or chest.begins_with("Mystic") or (look == "mystic" and chest == "")):
		_check(tag + " the hood's shoulder cape is on only over soft armor", false)


func _shows(cm: CharacterModel, piece: String) -> bool:
	return cm._outfit.get(piece, []).any(func(n): return n.visible)


func _one(what: String, parts: Array) -> void:
	if parts.count(true) != 1:
		_check("%s shows exactly once (%s)" % [what, parts], false)


func _check(what: String, ok: bool) -> void:
	if not ok:
		_failures += 1
		if _failures < 30:
			print("FAIL  ", what)
