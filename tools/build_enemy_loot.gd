extends SceneTree
## Made the first set of enemy loot files (LOOT_PLAN.md): the material items in
## data/items/materials/ and one EnemyLoot per enemy in data/loot/enemies/.
## After that, the .tres files are the truth: edit them in the Godot inspector.
## Running this again OVERWRITES those files (hand edits are lost), so only re-run it on purpose:
##   Godot_console.exe --headless --path . --script res://tools/build_enemy_loot.gd
## To write only some enemies' files (the safe way to add a new one), name them after "--":
##   ... --script res://tools/build_enemy_loot.gd -- enemy_wh_hunter enemy_wh_crossbowman
## Each enemy's coins, souls and item levels are copied from its old loot table.

const H := EnemyLoot.Kind.HUMANOID
const C := EnemyLoot.Kind.CREATURE
const ORD := EnemyLoot.Tier.ORDINARY
const ELITE := EnemyLoot.Tier.ELITE
const BOSS := EnemyLoot.Tier.BOSS

## id: [name, sell value, stack, color, flavor]
const MATERIALS := {
	"item_wolf_pelt": ["Wolf Pelt", 12, 10, Color(0.42, 0.38, 0.33), "Thick grey fur. A tanner pays for it."],
	"item_coarse_hide": ["Coarse Hide", 8, 10, Color(0.36, 0.28, 0.2), "Short, bristly hide from a war dog."],
	"item_fang": ["Fang", 4, 20, Color(0.88, 0.85, 0.75), "Long, yellowed and still sharp."],
	"item_claw": ["Claw", 3, 20, Color(0.3, 0.27, 0.24), "Blunted from running on stone."],
	"item_raw_meat": ["Raw Meat", 2, 10, Color(0.6, 0.22, 0.2), "Lean and stringy. Better cooked, if anyone could."],
	"item_scrap_leather": ["Scrap Leather", 3, 20, Color(0.4, 0.28, 0.18), "Cut from worn-out jerkins and belts."],
	"item_frayed_rope": ["Frayed Rope", 2, 20, Color(0.55, 0.47, 0.32), "Every bandit carries a length. Few ask why."],
	"item_crossbow_bolts": ["Crossbow Bolts", 1, 30, Color(0.45, 0.4, 0.35), "Short, iron-headed bolts. No use without a crossbow."],
	"item_tabard_scrap": ["Tabard Scrap", 4, 20, Color(0.9, 0.87, 0.8), "Ivory cloth, stitched with a red thread."],
	"item_order_seal": ["Order Seal", 15, 10, Color(0.65, 0.18, 0.2), "Red wax pressed with the Knights' cross. Proof of rank."],
	"item_candle_stub": ["Candle Stub", 2, 20, Color(0.9, 0.84, 0.62), "Tallow, burned down to the wick."],
	"item_ash_salts": ["Ash Salts", 6, 20, Color(0.6, 0.6, 0.58), "Grey powder in a twist of cloth. It stings the nose."],
	"item_lye_cake": ["Lye Cake", 5, 20, Color(0.92, 0.92, 0.86), "Bleaching lye from Highcrown's vats. Mind your hands."],
	"item_bog_moss": ["Bog Moss", 3, 20, Color(0.3, 0.38, 0.22), "Wet, heavy and smelling of the mire."],
	"item_black_iron_scrap": ["Black Iron Scrap", 6, 20, Color(0.18, 0.17, 0.17), "Broken links and rivets of rust-black iron."],
	"item_bone_fetish": ["Bone Fetish", 9, 10, Color(0.85, 0.8, 0.7), "Small bones bound with sinew. It rattles."],
}

# Shorthand for the usual outfits.
const BANDIT := {"chest": "leather_body", "hands": "leather_gloves", "legs": "leather_breeches", "feet": "leather_boots"}
const KNIGHT := {"chest": "chainmail_body", "hands": "mail_gauntlets", "legs": "mail_chausses"}
## The named knights: the great helm and steel shoulders they wear as well.
const KNIGHT_ELITE := {"head": "knight_great_helm", "shoulders": "knight_spaudlers", "chest": "chainmail_body", "hands": "mail_gauntlets", "legs": "mail_chausses"}

## Per enemy: kind, tier, gear (slot -> item name without "item_"), materials and consumables
## [[item, chance, min, max]], signature [[item, chance, min, max, rarity, first-time flag]], extra settings.
func _enemies() -> Dictionary:
	var bandit_mats := [["scrap_leather", 0.6, 1, 2], ["frayed_rope", 0.3, 1, 1]]
	var bandit_food := [["bread", 0.12, 1, 1], ["cooked_meat", 0.06, 1, 1], ["health_potion", 0.02, 1, 1]]
	var knight_mats := [["tabard_scrap", 0.6, 1, 2], ["order_seal", 0.2, 1, 1]]
	var knight_food := [["bandage", 0.12, 1, 2], ["bread", 0.06, 1, 1]]
	var mystic_mats := [["candle_stub", 0.6, 1, 3], ["ash_salts", 0.3, 1, 1]]
	var mystic_food := [["health_potion", 0.08, 1, 1], ["antidote", 0.06, 1, 1]]
	var mire_mats := [["bog_moss", 0.65, 1, 3]]
	var mire_food := [["antidote", 0.12, 1, 1]]
	var dark_mats := [["black_iron_scrap", 0.55, 1, 2], ["scrap_leather", 0.3, 1, 1]]
	var dark_food := [["cooked_meat", 0.12, 1, 1], ["health_potion", 0.03, 1, 1]]
	var wolf := [["wolf_pelt", 0.55, 1, 1], ["fang", 0.45, 1, 2], ["claw", 0.35, 1, 2], ["raw_meat", 0.6, 1, 1]]
	return {
		# --- Bandits (zone 1 and the Gullet) ---
		"enemy_bandit_sword": [H, ORD, _with(BANDIT, {"main_hand": "steel_sword", "off_hand": "round_shield", "shoulders": "leather_pauldrons"}), bandit_mats, bandit_food, []],
		"enemy_bandit_pick": [H, ORD, _with(BANDIT, {"main_hand": "iron_mace", "shoulders": "leather_pauldrons"}), bandit_mats, bandit_food, []],
		"enemy_bandit_lookout": [H, ORD, _with(BANDIT, {"main_hand": "steel_dagger", "off_hand": "iron_shield", "head": "leather_hood"}), bandit_mats, bandit_food, []],
		# The crossbow itself isn't a player item yet (LOOT_PLAN.md, open questions): bolts and leathers only.
		"enemy_bandit_archer": [H, ORD, BANDIT, bandit_mats + [["crossbow_bolts", 0.25, 3, 8]], bandit_food, []],
		"enemy_bandit_archer_ambush": [H, ORD, BANDIT, bandit_mats + [["crossbow_bolts", 0.25, 3, 8]], bandit_food, []],
		# The Gullet's chase item stays on the Captain and Rook (GULLET_DESIGN.md 5): they serve Harl.
		"enemy_bandit_captain": [H, ELITE, _with(BANDIT, {"main_hand": "steel_sword", "off_hand": "iron_shield"}),
				bandit_mats, [["health_potion", 0.4, 1, 1], ["cooked_meat", 0.25, 1, 1]], [["harls_pick", 0.005, 1, 1, 3]]],
		"enemy_bandit_rook": [H, ELITE, _with(BANDIT, {"main_hand": "iron_sword", "shoulders": "leather_pauldrons"}),
				bandit_mats, [["health_potion", 0.6, 1, 1]], [["harls_pick", 0.02, 1, 1, 3], ["iron_sword", 0.2, 1, 1, 2]]],
		"enemy_marauder": [H, ORD, _with(BANDIT, {"main_hand": "woodcutters_axe", "shoulders": "leather_pauldrons"}), bandit_mats, bandit_food, []],
		"enemy_hobb": [H, ELITE, _with(BANDIT, {"main_hand": "woodcutters_axe", "shoulders": "leather_pauldrons"}), bandit_mats + [["frayed_rope", 1.0, 1, 1]], bandit_food,
				[["hobbs_noose", 1.0, 1, 1, 4], ["woodcutters_axe", 0.2, 1, 1, 2]]],
		"enemy_harl": [H, BOSS, {"shoulders": "leather_pauldrons", "feet": "leather_boots", "chest": "chainmail_body"}, [], [], [],
				{"table": "loot_harl", "coins_chance": 0.0, "souls": Vector2i(0, 0)}],
		# --- The old candle cult (unused data) ---
		"enemy_acolyte": [H, ORD, {"main_hand": "rusty_sword", "feet": "leather_boots"}, mystic_mats, mystic_food, []],
		"enemy_tallow": [H, BOSS, {"main_hand": "flanged_mace", "feet": "leather_boots"}, mystic_mats, mystic_food,
				[["flanged_mace", 0.5, 1, 1, 2]]],
		# --- Wolves and dogs: parts of the animal, never equipment ---
		"enemy_hound": [C, ORD, {}, wolf, [], []],
		"enemy_mire_hound": [C, ORD, {}, wolf + [["bog_moss", 0.3, 1, 1]], [], []],
		"enemy_war_dog": [C, ORD, {}, [["coarse_hide", 0.55, 1, 1], ["fang", 0.45, 1, 2], ["claw", 0.35, 1, 2], ["raw_meat", 0.6, 1, 1]], [], []],
		# --- White Knights (the outpost and Highcrown) ---
		"enemy_zealot": [H, ORD, _with(KNIGHT, {"main_hand": "steel_sword", "off_hand": "kite_shield"}), knight_mats, knight_food, []],
		"enemy_wk_crossbowman": [H, ORD, KNIGHT, knight_mats + [["crossbow_bolts", 0.25, 3, 8]], knight_food, []],
		"enemy_wk_cleanser": [H, ORD, _with(KNIGHT, {"main_hand": "steel_sword"}), knight_mats + [["candle_stub", 0.3, 1, 2]], knight_food, []],
		"enemy_wk_recruit": [H, ORD, {"main_hand": "iron_sword", "legs": "leather_breeches", "feet": "leather_boots", "head": "leather_hood", "hands": "leather_gloves"}, knight_mats, knight_food, []],
		"enemy_wk_bellringer": [H, ORD, {"main_hand": "iron_mace", "legs": "leather_breeches", "feet": "leather_boots", "head": "leather_hood", "hands": "leather_gloves"}, knight_mats, knight_food, []],
		"enemy_wk_acolyte": [H, ORD, {"main_hand": "wooden_staff", "feet": "leather_boots", "head": "leather_hood"}, mystic_mats + [["tabard_scrap", 0.25, 1, 1]], mystic_food, []],
		"enemy_bleacher": [H, ORD, {"main_hand": "bronze_mace", "legs": "leather_breeches", "feet": "leather_boots", "head": "leather_hood", "chest": "leather_body"}, [["lye_cake", 0.6, 1, 2], ["scrap_leather", 0.25, 1, 1]], knight_food, []],
		"enemy_wk_executioner": [H, ELITE, {"main_hand": "steel_2h_sword", "head": "leather_hood", "chest": "chainmail_body", "hands": "leather_gloves", "legs": "leather_breeches", "feet": "leather_boots"},
				knight_mats, knight_food, [["steel_2h_sword", 0.2, 1, 1, 2]]],
		# The Town Headsman: what he wears and very rarely his own axe.
		"enemy_headsman": [H, ELITE, {"head": "leather_hood", "legs": "leather_breeches", "feet": "leather_boots"},
				knight_mats + [["frayed_rope", 1.0, 1, 1], ["order_seal", 0.6, 1, 1]], knight_food,
				[["executioners_axe", 0.02, 1, 1, 4]]],
		"enemy_wk_inquisitor": [H, ELITE, {"main_hand": "mystic_staff", "feet": "leather_boots", "head": "leather_hood", "hands": "leather_gloves"}, mystic_mats + [["order_seal", 0.4, 1, 1]], mystic_food,
				[["mystic_staff", 0.2, 1, 1, 2]]],
		"enemy_wh_hunter": [H, ORD, {"main_hand": "steel_sword", "off_hand": "iron_buckler", "chest": "leather_body", "hands": "leather_gloves", "feet": "leather_boots", "legs": "leather_breeches"},
				knight_mats + [["scrap_leather", 0.3, 1, 1]], knight_food, []],
		"enemy_wh_crossbowman": [H, ORD, {"chest": "leather_body", "hands": "mail_gauntlets", "feet": "leather_boots", "head": "knight_great_helm", "legs": "leather_breeches"},
				knight_mats + [["crossbow_bolts", 0.25, 3, 8]], knight_food, []],
		"enemy_wh_pyre_keeper": [H, ORD, {"main_hand": "steel_sword", "chest": "leather_body", "hands": "leather_gloves", "feet": "leather_boots", "head": "leather_hood", "legs": "leather_breeches"},
				knight_mats + [["candle_stub", 0.3, 1, 2]], knight_food, []],
		"enemy_wh_bellringer": [H, ORD, {"main_hand": "iron_mace", "chest": "leather_body", "hands": "leather_gloves", "feet": "leather_boots", "head": "leather_hood", "legs": "leather_breeches"}, knight_mats, knight_food, []],
		"enemy_wh_handler": [H, ORD, {"main_hand": "iron_sword", "chest": "leather_body", "hands": "leather_gloves", "feet": "leather_boots", "head": "leather_hood", "legs": "leather_breeches"},
				knight_mats + [["raw_meat", 0.3, 1, 1]], knight_food, []],
		"enemy_wh_hound": [C, ORD, {}, [["coarse_hide", 0.55, 1, 1], ["fang", 0.45, 1, 2], ["claw", 0.35, 1, 2], ["raw_meat", 0.6, 1, 1]], [], []],
		"enemy_wh_acolyte": [H, ORD, {"main_hand": "wooden_staff", "feet": "leather_boots", "head": "leather_hood", "hands": "leather_gloves"}, mystic_mats, mystic_food, []],
		"enemy_wh_inquisitor": [H, ELITE, {"main_hand": "mystic_staff", "feet": "leather_boots", "head": "leather_hood", "hands": "leather_gloves"}, mystic_mats + [["order_seal", 0.4, 1, 1]], mystic_food, []],
		"enemy_wh_templar": [H, ELITE, _with(KNIGHT, {"main_hand": "steel_2h_sword", "head": "knight_great_helm", "shoulders": "knight_spaudlers"}), knight_mats + [["order_seal", 0.5, 1, 1]], knight_food, []],
		"enemy_wh_witchfinder": [H, ELITE, {"main_hand": "steel_sword", "chest": "leather_body", "hands": "mail_gauntlets", "feet": "leather_boots", "legs": "leather_breeches"}, knight_mats + [["order_seal", 1.0, 1, 2]], knight_food, [["witchfinders_hat", 0.02, 1, 1, -1, "vale_finder_hat_found"]]],
		"enemy_vale_raider": [H, ORD, _with(BANDIT, {"main_hand": "woodcutters_axe", "off_hand": "iron_shield", "shoulders": "leather_pauldrons"}), dark_mats, dark_food, []],
		# --- Blackthorn Vale's coven ---
		"enemy_vale_brother": [H, ELITE, {"main_hand": "iron_mace", "feet": "leather_boots", "head": "leather_hood", "hands": "leather_gloves"}, [["frayed_rope", 1.0, 1, 1], ["candle_stub", 0.6, 1, 3]], mystic_food, []],
		"enemy_vale_mother": [H, ELITE, {"main_hand": "knotted_staff", "hands": "leather_gloves", "feet": "leather_boots"}, mire_mats + [["ash_salts", 0.6, 1, 2]], mire_food, []],
		"enemy_vale_witch": [H, ORD, {"main_hand": "wooden_staff", "head": "leather_hood", "feet": "leather_boots"}, mire_mats + [["ash_salts", 0.35, 1, 1]], mire_food, []],
		"enemy_vale_drowned": [H, ORD, {"main_hand": "iron_dagger"}, mire_mats, mire_food, [], {"coins_chance": 0.2}],
		"enemy_vale_hound": [C, ORD, {}, wolf, [], []],
		"enemy_vale_brute": [H, ORD, {"main_hand": "steel_mace", "legs": "leather_breeches", "feet": "leather_boots", "shoulders": "leather_pauldrons", "chest": "leather_body"}, mire_mats + [["scrap_leather", 0.3, 1, 1]], mire_food, []],
		"enemy_wk_sergeant": [H, ELITE, _with(KNIGHT_ELITE, {"main_hand": "steel_sword", "off_hand": "kite_shield"}), knight_mats + [["order_seal", 0.5, 1, 1]], knight_food, [["steel_sword", 0.2, 1, 1, 2]]],
		"enemy_wk_templar": [H, ELITE, _with(KNIGHT_ELITE, {"main_hand": "steel_2h_sword"}), knight_mats + [["order_seal", 0.5, 1, 1]], knight_food, [["steel_2h_sword", 0.2, 1, 1, 2], ["knight_breastplate", 0.1, 1, 1, 1]]],
		"enemy_sir_gaspard": [H, ELITE, _with(KNIGHT_ELITE, {"main_hand": "iron_2h_sword"}), knight_mats + [["order_seal", 0.6, 1, 1]], knight_food, [["iron_2h_sword", 0.2, 1, 1, 2], ["knight_leg_plates", 0.1, 1, 1, 1]]],
		"enemy_hc_aubrecht": [H, BOSS, _with(KNIGHT_ELITE, {"main_hand": "steel_sword", "off_hand": "kite_shield"}), knight_mats + [["order_seal", 1.0, 1, 2]], knight_food,
				[["steel_sword", 0.5, 1, 1, 2], ["kite_shield", 0.25, 1, 1, 2], ["knight_breastplate", 0.25, 1, 1, 1]]],
		"enemy_hc_vigil_knight": [H, BOSS, _with(KNIGHT_ELITE, {"main_hand": "steel_2h_sword"}), knight_mats + [["order_seal", 1.0, 1, 2]], knight_food,
				[["steel_2h_sword", 0.5, 1, 1, 2], ["knight_breastplate", 0.25, 1, 1, 1], ["knight_leg_plates", 0.25, 1, 1, 1]]],
		"enemy_hc_aldous_grey": [H, BOSS, _with(KNIGHT_ELITE, {"main_hand": "steel_2h_sword"}), knight_mats + [["order_seal", 1.0, 1, 2]], knight_food,
				[["steel_2h_sword", 0.5, 1, 1, 2], ["chainmail_body", 0.25, 1, 1, 2], ["knight_leg_plates", 0.25, 1, 1, 1]]],
		# Odo's gatebar is his unique (10%, always Legendary; tests/gatebar_check.gd).
		"enemy_hc_odo_vane": [H, BOSS, KNIGHT_ELITE, knight_mats + [["order_seal", 1.0, 1, 2]], knight_food,
				[["odo_gatebar", 0.1, 1, 1, 4], ["chainmail_body", 0.5, 1, 1, 2]]],
		# --- The Sallow Mire ---
		"enemy_drowned": [H, ORD, {"main_hand": "iron_dagger"}, mire_mats, mire_food, [], {"coins_chance": 0.2}],
		"enemy_mire_witch": [H, ORD, {"main_hand": "wooden_staff", "head": "leather_hood", "feet": "leather_boots"}, mire_mats + [["ash_salts", 0.35, 1, 1]], mire_food, []],
		"enemy_bog_brute": [H, ORD, {"main_hand": "steel_mace", "legs": "leather_breeches", "feet": "leather_boots", "shoulders": "leather_pauldrons", "chest": "leather_body"}, mire_mats + [["scrap_leather", 0.3, 1, 1]], mire_food, []],
		"enemy_bog_lantern": [H, ELITE, {"main_hand": "mystic_staff", "head": "leather_hood", "hands": "leather_gloves", "feet": "leather_boots"}, mire_mats + [["candle_stub", 0.8, 2, 4]], mire_food, [["mystic_staff", 0.2, 1, 1, 2]]],
		# --- The Dark Ages ---
		"enemy_da_raider": [H, ORD, _with(BANDIT, {"main_hand": "woodcutters_axe", "off_hand": "iron_shield", "shoulders": "leather_pauldrons"}), dark_mats, dark_food, []],
		"enemy_da_shaman": [H, ORD, {"main_hand": "wooden_staff", "head": "leather_hood", "feet": "leather_boots"}, [["bone_fetish", 0.5, 1, 1], ["ash_salts", 0.3, 1, 1]], dark_food, []],
		"enemy_da_blackguard": [H, ELITE, {"main_hand": "steel_sword", "off_hand": "iron_shield", "legs": "leather_breeches", "chest": "leather_body", "hands": "leather_gloves", "feet": "leather_boots"},
				dark_mats, dark_food, [["steel_sword", 0.2, 1, 1, 2]]],
		"enemy_da_berserker": [H, ELITE, {"main_hand": "woodcutters_axe", "legs": "leather_breeches", "feet": "leather_boots", "shoulders": "leather_pauldrons"}, dark_mats + [["fang", 0.4, 1, 2]], dark_food, [["woodcutters_axe", 0.2, 1, 1, 2]]],
		"enemy_da_blood_cultist": [H, ELITE, {"main_hand": "mystic_staff", "head": "leather_hood", "feet": "leather_boots"}, [["bone_fetish", 0.6, 1, 2], ["ash_salts", 0.4, 1, 1]], dark_food, [["mystic_staff", 0.2, 1, 1, 2]]],
		"enemy_da_plague_brute": [H, ELITE, {"main_hand": "steel_mace", "chest": "leather_body", "legs": "leather_breeches", "feet": "leather_boots", "shoulders": "leather_pauldrons"}, dark_mats, dark_food + [["antidote", 0.3, 1, 1]], [["steel_mace", 0.2, 1, 1, 2]]],
	}


func _with(base: Dictionary, extra: Dictionary) -> Dictionary:
	var d := base.duplicate()
	for k in extra:
		if extra[k] == null:
			d.erase(k)
		else:
			d[k] = extra[k]
	return d


func _initialize() -> void:
	DirAccess.make_dir_recursive_absolute("res://data/items/materials")
	DirAccess.make_dir_recursive_absolute("res://data/loot/enemies")
	var only := OS.get_cmdline_user_args()
	for id in (MATERIALS if only.is_empty() else {}):
		var m: Array = MATERIALS[id]
		var it := ItemData.new()
		it.id = StringName(id)
		it.display_name = m[0]
		it.value = m[1]
		it.stack_max = m[2]
		it.icon_color = m[3]
		it.flavor = m[4]
		it.slot = ItemData.Slot.NONE
		it.weight = 0.1
		_save(it, "res://data/items/materials/%s.tres" % id)
	var defs := _enemies()
	var missing := []
	for f in DirAccess.get_files_at("res://data/enemies"):
		var eid := f.get_basename()
		if not defs.has(eid):
			missing.append(eid)
	for eid in defs:
		if not only.is_empty() and not eid in only:
			continue
		var d: Array = defs[eid]
		var data := load("res://data/enemies/%s.tres" % eid) as EnemyData
		if data == null:
			push_error("no enemy data: " + eid)
			continue
		var loot := EnemyLoot.new()
		loot.enemy_id = data.id  # the id the game uses (not always the file name)
		loot.kind = d[0]
		loot.tier = d[1]
		for slot in d[2]:
			loot.set(StringName(slot), _item(d[2][slot]))
		loot.materials = _entries(d[3])
		loot.consumables = _entries(d[4])
		loot.signature = _entries(d[5])
		var old := data.loot_table
		if old:
			loot.item_level = old.item_level
			loot.coins = old.coins
			loot.souls = old.souls
		if loot.kind == C:
			loot.coins = Vector2i(0, 0)
			loot.coins_chance = 0.0
		var extra: Dictionary = d[6] if d.size() > 6 else {}
		if extra.has("table"):
			loot.signature_table = load("res://data/loot/%s.tres" % extra.table)
		for k in ["main_rolls", "slot_slices", "uncommon_share", "coins_chance", "souls"]:
			if extra.has(k):
				loot.set(k, extra[k])
		_save(loot, "res://data/loot/enemies/%s.tres" % eid)
	print("materials: %d, enemy loot files: %d, enemies without one: %s" % [MATERIALS.size(), defs.size(), missing])
	quit(1 if not missing.is_empty() else 0)


func _item(short: String) -> ItemData:
	var id := "item_" + short
	for sub in ["weapons", "armor", "jewelry", "consumables", "materials"]:
		var p := "res://data/items/%s/%s.tres" % [sub, id]
		if ResourceLoader.exists(p):
			return load(p)
	push_error("no item " + id)
	return null


func _entries(list: Array) -> Array[LootEntry]:
	var out: Array[LootEntry] = []
	for l in list:
		var e := LootEntry.new()
		e.item = _item(l[0])
		e.chance = l[1]
		e.count = Vector2i(l[2], l[3])
		e.rarity = l[4] if l.size() > 4 else 0
		e.first_time_flag = StringName(l[5]) if l.size() > 5 else &""
		out.append(e)
	return out


func _save(res: Resource, path: String) -> void:
	var err := ResourceSaver.save(res, path)
	if err != OK:
		push_error("could not save %s (%d)" % [path, err])
