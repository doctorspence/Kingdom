extends SceneTree
## Who among the White Knights wears and carries what: makes data/enemy_looks/*.tres (EnemyLook)
## and lists them in each enemy's data file. Change a row and run it again:
##   Godot_console --headless --path . --script res://tools/make_wk_look_data.gd
## Weapons and shields are the game's own items, so what they hold is what they can drop.

const WK := "res://assets/characters/white_knight/WK_%s.scn"
const BD := "res://assets/characters/bandit/%s.scn"
const ITEMS := "res://data/items/%s/item_%s.tres"
const OUT := "res://data/enemy_looks/"

## Armor each outfit shows, as items: [chest, hands, legs, feet, head, shoulders] ("" = nothing the game has yet).
const WEARS := {
	"white_knight": ["chainmail_body", "mail_gauntlets", "mail_chausses", "", "knight_great_helm", "knight_spaudlers"],
	"plate": ["knight_breastplate", "mail_gauntlets", "knight_leg_plates", "", "", "knight_spaudlers"],
	"brigandine": ["chainmail_body", "mail_gauntlets", "plate_legs", "", "", "knight_spaudlers"],
	"checker": ["platebody", "mail_gauntlets", "plate_legs", "", "", "knight_spaudlers"],
	"brown": ["chainmail_body", "leather_gloves", "mail_chausses", "leather_boots", "", ""],
	"sergeant": ["chainmail_body", "leather_gloves", "mail_chausses", "leather_boots", "", ""],
	"kettle": ["chainmail_body", "leather_gloves", "mail_chausses", "leather_boots", "kettle_hat", ""],
	"mantle": ["chainmail_body", "mail_gauntlets", "mail_chausses", "leather_boots", "", ""],
	"levy": ["", "leather_gloves", "leather_breeches", "leather_boots", "kettle_hat", ""],
	"fur": ["chainmail_body", "mail_gauntlets", "mail_chausses", "leather_boots", "", ""],
	"recruit": ["", "leather_gloves", "leather_breeches", "leather_boots", "leather_hood", ""],
}
## Models of the Order's own for an item (otherwise the item's model is held).
const MODELS := {"heater": ["kite_shield", WK % "heater_shield"], "red_heater": ["kite_shield", WK % "heater_shield_red"],
		"round": ["round_shield", BD % "BD_shield"], "axe": ["woodcutters_axe", BD % "BD_axe"]}

## enemy data file: [outfit, weapon, shield]. "own" = the one in the enemy's data file.
const WHO := {
	"zealot": [
		["white_knight", "steel_sword", "heater"],
		["plate", "steel_2h_sword", ""], ["plate", "steel_mace", "steel_shield"],
		["brigandine", "steel_mace", "steel_shield"], ["brigandine", "steel_sword", "iron_shield"],
		["checker", "steel_sword", "steel_shield"], ["checker", "steel_2h_sword", ""],
		["brown", "iron_2h_sword", ""], ["brown", "iron_sword", "heater"],
		["sergeant", "axe", "round"], ["sergeant", "iron_mace", "round"],
		["kettle", "iron_sword", "round"], ["kettle", "axe", "iron_shield"],
		["mantle", "iron_mace", "red_heater"], ["mantle", "steel_sword", "red_heater"],
		["fur", "iron_mace", "heater"], ["fur", "steel_mace", "red_heater"],
	],
	"wk_crossbowman": [["kettle", "own", "own"], ["sergeant", "own", "own"], ["white_knight", "own", "own"], ["brown", "own", "own"], ["mantle", "own", "own"]],
	"wk_cleanser": [["white_knight", "steel_sword", "own"], ["brown", "iron_sword", "own"], ["mantle", "iron_mace", "own"], ["brigandine", "steel_mace", "own"], ["fur", "iron_mace", "own"]],
	"wk_recruit": [["recruit", "iron_sword", ""], ["levy", "axe", ""], ["sergeant", "iron_mace", ""], ["kettle", "iron_sword", ""]],
}


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	DirAccess.make_dir_recursive_absolute(OUT)
	for enemy: String in WHO:
		var paths: Array[String] = []
		for row: Array in WHO[enemy]:
			paths.append(_look(enemy, row[0], row[1], row[2]))
		_list(enemy, paths)
	quit()


func _item(kind: String, name: String) -> ItemData:
	return load(ITEMS % [kind, name]) if name != "" else null


func _look(enemy: String, outfit: String, weapon: String, shield: String) -> String:
	var l := EnemyLook.new()
	l.id = StringName("look_%s_%s%s" % [enemy, outfit, "" if weapon == "own" else "_" + weapon])
	l.outfit = load(BD % "BD_wk_recruit" if outfit == "recruit" else WK % outfit)
	l.keep_main_hand = weapon == "own"
	l.keep_off_hand = shield == "own"
	if not l.keep_main_hand:
		var m: Array = MODELS.get(weapon, [weapon, ""])
		l.main_hand = _item("weapons", m[0])
		if m[1] != "":
			l.main_hand_scene = load(m[1])
	if not l.keep_off_hand and shield != "":
		var m: Array = MODELS.get(shield, [shield, ""])
		l.off_hand = _item("weapons", m[0])
		if m[1] != "":
			l.off_hand_scene = load(m[1])
	var wears: Array = WEARS[outfit]
	l.chest = _item("armor", wears[0])
	l.hands = _item("armor", wears[1])
	l.legs = _item("armor", wears[2])
	l.feet = _item("armor", wears[3])
	l.head = _item("armor", wears[4])
	l.shoulders = _item("armor", wears[5])
	var path := OUT + String(l.id) + ".tres"
	var err := ResourceSaver.save(l, path)
	if err != OK:
		push_error("%s: %d" % [path, err])
	print("  ", path)
	return path


## Put the list in the enemy's data file as text, so the rest of the file isn't rewritten.
func _list(enemy: String, paths: Array[String]) -> void:
	var file := ProjectSettings.globalize_path("res://data/enemies/enemy_%s.tres" % enemy)
	var keep: PackedStringArray = []
	for line in FileAccess.get_file_as_string(file).split("\n"):
		if not ("id=\"look" in line or line.begins_with("looks = ")):
			keep.append(line)
	var text := "\n".join(keep).strip_edges(false, true) + "\n"
	var ext := ""
	var ids: PackedStringArray = []
	for i in paths.size():
		ext += "[ext_resource type=\"Resource\" path=\"%s\" id=\"look_%d\"]\n" % [paths[i], i]
		ids.append("ExtResource(\"look_%d\")" % i)
	ext += "[ext_resource type=\"Script\" path=\"res://game/enemies/enemy_look.gd\" id=\"look_script\"]\n"
	var at := text.find("[ext_resource")
	text = text.insert(at, ext)
	text += "looks = Array[ExtResource(\"look_script\")]([%s])\n" % ", ".join(ids)
	var f := FileAccess.open(file, FileAccess.WRITE)
	f.store_string(text)
