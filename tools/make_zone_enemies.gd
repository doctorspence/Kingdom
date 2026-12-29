extends SceneTree
## Makes the enemies of Highcrown and the Sallow Mire (CASTLE_SWAMP_PLAN.md) from the existing
## ones: each new kind copies a tested enemy (its data, attacks and scene, so the network
## setup stays right), then changes its name, numbers, look and moves. Run it again after
## changing anything below; it overwrites only the files it makes:
##   Godot_console --headless --path . --script res://tools/make_zone_enemies.gd
## WARNING (2026-12-25): the damage numbers in this file are from before the Dark Souls
## difficulty pass. Running it again would undo that pass for the enemies it makes.
## Only the witch hunters of Blackthorn Vale (leaves every other file alone): add  -- vale
## Output: data/enemies/enemy_<id>.tres, data/loot/loot_<zone>*.tres, game/enemies/<id>.tscn,
## game/enemies/torch_offhand.tscn. Looks (BD_<outfit>.scn) come from tools/build_bandit.gd.

const ED := "res://data/enemies/"
const EN := "res://game/enemies/"
const LOOT := "res://data/loot/"
const BD := "res://assets/characters/bandit/BD_%s.scn"
const W := "res://assets/equipment/Weapons/"


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	if "vale" in OS.get_cmdline_user_args():
		_vale()
		quit()
		return
	_loot("loot_highcrown", 0.6, Vector2i(1, 2), Vector2i(5, 9), Vector2i(18, 40), Vector2i(28, 50))
	_loot("loot_highcrown_elite", 0.95, Vector2i(2, 3), Vector2i(7, 11), Vector2i(60, 120), Vector2i(110, 180))
	_loot("loot_mire", 0.6, Vector2i(1, 2), Vector2i(9, 14), Vector2i(26, 55), Vector2i(45, 80))
	_loot("loot_mire_elite", 0.95, Vector2i(2, 3), Vector2i(11, 16), Vector2i(80, 160), Vector2i(160, 260))
	_loot("loot_zone_named", 1.0, Vector2i(3, 4), Vector2i(10, 16), Vector2i(150, 300), Vector2i(400, 650))
	# Sir Odo Vane: the named-boss loot, plus a 10% chance of his Gatebar (Legendary: keeps it out of the general pool).
	_loot("loot_hc_odo", 1.0, Vector2i(3, 4), Vector2i(10, 16), Vector2i(150, 300), Vector2i(400, 650),
			"res://data/items/weapons/item_odo_gatebar.tres", 0.10, 4)
	_torch_scene()

	# ---- Highcrown ----------------------------------------------------------------
	var zealot := ED + "enemy_zealot.tres"
	_enemy("wk_cleanser", zealot, EN + "zealot.tscn", {
		"display_name": "Cleanser", "max_health": 190.0, "level": 8, "armor": 30.0, "xp": 180,
		"loot": "loot_highcrown", "block_chance": 0.0, "offhand": EN + "torch_offhand.tscn",
		"dmg": 1.15, "perception": 1.1,
	}, func(d: EnemyData) -> void:
		# A wide torch sweep that leaves the ground burning where it lands.
		var sweep: AttackData = d.attacks[d.attacks.size() - 1].duplicate()
		sweep.display_name = "Torch sweep (burning ground)"
		sweep.anim = &"ual2/Sword_Regular_B"
		sweep.recovery_anim = &""
		sweep.anim_speed = 0.8
		sweep.windup_until = 0.18
		sweep.windup_speed_mult = 0.5
		sweep.hit_start = 0.22
		sweep.hit_end = 0.36
		sweep.end_time = 1.0
		sweep.track_until = 0.18
		sweep.extra_hits = PackedVector2Array()
		sweep.base_damage = 20.0
		sweep.base_poise_damage = 18.0
		sweep.reach = 2.6
		sweep.arc_degrees = 150.0
		sweep.fire_radius = 2.2
		sweep.fire_ahead = 2.4
		sweep.fire_time = 7.0
		sweep.weight = 1.6
		sweep.max_use_distance = 3.0
		d.attacks.append(sweep))
	_enemy("wk_bellringer", ED + "enemy_bandit_pick.tres", EN + "bandit_pick.tscn", {
		"display_name": "Bell-ringer", "max_health": 110.0, "level": 7, "armor": 15.0, "xp": 140,
		"loot": "loot_highcrown", "outfit": "bellringer", "weapon": W + "Maces/iron_mace.scn",
		"caller": true, "call_range": 45.0, "call_family": &"white_knights", "perception": 1.5,
		"sight_range": 28.0, "calm_style": "disciplined", "dmg": 0.9,
	})
	_factions(zealot)
	_enemy("bleacher", ED + "enemy_bandit_pick.tres", EN + "bandit_pick.tscn", {
		"display_name": "Bleacher", "max_health": 230.0, "level": 8, "armor": 18.0, "xp": 170,
		"loot": "loot_highcrown", "outfit": "bleacher", "weapon": W + "Maces/bronze_mace.scn",
		"walk_speed": 1.1, "run_speed": 2.8, "dmg": 1.1, "status": Effects.Status.POISON,
		"status_amount": 34.0, "call_family": &"white_knights", "poise": 55.0,
	})
	_enemy("war_dog", ED + "enemy_hound.tres", EN + "hound.tscn", {
		"display_name": "Highcrown War Dog", "max_health": 110.0, "level": 8, "armor": 10.0, "xp": 120,
		"loot": "loot_highcrown", "dmg": 1.3, "call_family": &"white_knights",
		"body_tint": Color(0.34, 0.3, 0.25), "scale": 1.1,
	})
	_enemy("sir_gaspard", zealot, EN + "zealot.tscn", {
		"display_name": "Sir Gaspard, Twice-Buried", "max_health": 900.0, "level": 11, "armor": 50.0,
		"xp": 1500, "loot": "loot_zone_named", "named": true, "poise": 140.0, "scale": 1.25,
		"block_chance": 0.3, "combo_chance": 0.4, "delay_chance": 0.35, "dmg": 1.5,
		"weapon": W + "TwoHandedSwords/iron_2h_sword.scn", "offhand_none": true,
	})

	# ---- the Sallow Mire ------------------------------------------------------------
	_enemy("drowned", ED + "enemy_bandit_pick.tres", EN + "bandit_pick.tscn", {
		"display_name": "Drowned", "max_health": 260.0, "level": 12, "armor": 12.0, "xp": 260,
		"loot": "loot_mire", "outfit": "drowned", "other_outfits": ["drowned_b"],
		"weapon": W + "Daggers/iron_dagger.scn", "walk_speed": 1.0, "run_speed": 2.7,
		"dmg": 1.4, "status": Effects.Status.BLEED, "status_amount": 22.0, "poise": 50.0,
		"call_family": &"mire", "ambush_range": 7.0, "guard_after_hits": 0, "hearing_range": 9.0,
		"calm_style": "none",
	})
	_enemy("mire_witch", ED + "enemy_bandit_archer.tres", EN + "bandit_archer.tscn", {
		"display_name": "Mire Witch", "max_health": 200.0, "level": 13, "armor": 10.0, "xp": 360,
		"loot": "loot_mire", "outfit": "mire_witch", "weapon": W + "Staves/wooden_staff.scn",
		"dmg": 1.6, "status": Effects.Status.POISON, "status_amount": 30.0, "call_family": &"mire",
		"keep_distance": 9.0, "crossbow": false,
	})
	_enemy("bog_brute", ED + "enemy_bandit_pick.tres", EN + "bandit_pick.tscn", {
		"display_name": "Bog Brute", "max_health": 650.0, "level": 14, "armor": 30.0, "xp": 700,
		"loot": "loot_mire_elite", "outfit": "bog_brute", "weapon": W + "Maces/steel_mace.scn",
		"scale": 1.45, "walk_speed": 1.2, "run_speed": 3.0, "poise": 120.0, "dmg": 2.0,
		"call_family": &"mire", "anim_speed": 0.8, "attack_cooldown_min": 1.4, "attack_cooldown_max": 2.6,
	})
	_enemy("mire_hound", ED + "enemy_hound.tres", EN + "hound.tscn", {
		"display_name": "Mire Hound", "max_health": 160.0, "level": 13, "armor": 8.0, "xp": 220,
		"loot": "loot_mire", "dmg": 1.6, "status": Effects.Status.BLEED, "status_amount": 18.0,
		"call_family": &"mire", "body_tint": Color(0.16, 0.18, 0.13),
	})
	_enemy("bog_lantern", ED + "enemy_bandit_pick.tres", EN + "bandit_pick.tscn", {
		"display_name": "The Bog Lantern", "max_health": 1400.0, "level": 15, "armor": 35.0, "xp": 2500,
		"loot": "loot_zone_named", "outfit": "bog_lantern", "weapon": W + "Staves/mystic_staff.scn",
		"named": true, "poise": 160.0, "scale": 1.2, "dmg": 1.8, "combo_chance": 0.35,
		"call_family": &"mire", "offhand": EN + "torch_offhand.tscn",
	}, func(d: EnemyData) -> void:
		var flame: AttackData = d.attacks[d.attacks.size() - 1].duplicate()
		flame.display_name = "Marsh-fire slam (unblockable, burning ground)"
		flame.anim = &"ual2/Sword_Heavy_Combo"
		flame.recovery_anim = &""
		flame.anim_speed = 0.8
		flame.windup_until = 0.3
		flame.windup_speed_mult = 0.55
		flame.hit_start = 0.36
		flame.hit_end = 0.56
		flame.end_time = 1.15
		flame.track_until = 0.3
		flame.base_damage = 60.0
		flame.base_poise_damage = 55.0
		flame.reach = 3.6
		flame.parryable = false
		flame.unblockable = true
		flame.fire_radius = 3.2
		flame.fire_ahead = 3.0
		flame.fire_time = 8.0
		flame.weight = 1.4
		flame.max_use_distance = 4.2
		d.attacks.append(flame))
	print("zone enemies made")
	quit()


## The owner's faction tiers (sheet pasted 2026-11-28). Tier 1 already in the game: the
## Swordsman (= White Knight Zealot), the Crossbowman, the Bandit and the Archer.
## Tier 2 are rare, named mini-bosses (their name over the health bar).
## Blackthorn Vale (zone 4, levels 15-20): the Ashen Chapter, a hard-line chapter of the White
## Knights (levels/witch_hunter/ENEMIES_AND_LORE_PLAN.md, round 2).
func _vale() -> void:
	_loot("loot_vale", 0.6, Vector2i(1, 2), Vector2i(13, 18), Vector2i(32, 68), Vector2i(60, 105))
	var wh := "res://assets/characters/witch_hunter/"
	var look := wh + "hunter_model.gd"
	_enemy("wh_hunter", ED + "enemy_zealot.tres", EN + "zealot.tscn", {
		"display_name": "Witch-Hunter", "max_health": 380.0, "level": 16, "armor": 45.0, "xp": 420,
		"loot": "loot_vale", "poise": 75.0, "dmg": 2.1, "combo_chance": 0.4, "delay_chance": 0.3,
		"faction": &"white_knights", "visual": look, "outfit_scene": wh + "WH_hat.scn",
		"offhand": wh + "WH_buckler.scn",
	})
	_enemy("wh_crossbowman", ED + "enemy_wk_crossbowman.tres", EN + "wk_crossbowman.tscn", {
		"display_name": "Hunter Crossbowman", "max_health": 270.0, "level": 16, "armor": 35.0, "xp": 380,
		"loot": "loot_vale", "poise": 50.0, "dmg": 1.6, "faction": &"white_knights",
		"visual": look, "outfit_scene": wh + "WH_helm.scn", "crossbow": true, "weapon": wh + "WH_crossbow.scn",
	})
	# ---- round 3: the chapter's other men ----
	_enemy("wh_pyre_keeper", ED + "enemy_wk_cleanser.tres", EN + "wk_cleanser.tscn", {
		"display_name": "Pyre-keeper", "max_health": 420.0, "level": 16, "armor": 30.0, "xp": 440,
		"loot": "loot_vale", "poise": 80.0, "dmg": 1.75, "faction": &"white_knights",
		"visual": look, "outfit_scene": wh + "WH_keeper.scn",
	})
	_enemy("wh_bellringer", ED + "enemy_wk_bellringer.tres", EN + "wk_bellringer.tscn", {
		"display_name": "Bell-ringer", "max_health": 300.0, "level": 16, "armor": 25.0, "xp": 380,
		"loot": "loot_vale", "dmg": 1.8, "faction": &"white_knights",
		"visual": look, "outfit_scene": wh + "WH_handler.scn",
	})
	_enemy("wh_handler", ED + "enemy_wk_recruit.tres", EN + "wk_recruit.tscn", {
		"display_name": "Hound Handler", "max_health": 330.0, "level": 16, "armor": 35.0, "xp": 390,
		"loot": "loot_vale", "poise": 60.0, "dmg": 1.8, "perception": 1.2, "faction": &"white_knights",
		"visual": look, "outfit_scene": wh + "WH_handler.scn",
	})
	_enemy("wh_hound", ED + "enemy_war_dog.tres", EN + "war_dog.tscn", {
		"display_name": "Chapter Hound", "max_health": 230.0, "level": 16, "armor": 15.0, "xp": 260,
		"loot": "loot_vale", "dmg": 1.7, "faction": &"white_knights", "body_tint": Color(0.13, 0.12, 0.12),
	})
	# ---- round 3: the coven and what it woke ----
	_enemy("vale_witch", ED + "enemy_mire_witch.tres", EN + "mire_witch.tscn", {
		"display_name": "Mire Witch", "max_health": 300.0, "night_damage_mult": 1.15, "level": 17, "armor": 18.0, "xp": 460,
		"loot": "loot_vale", "dmg": 1.3, "call_family": &"coven",
	})
	_enemy("vale_drowned", ED + "enemy_drowned.tres", EN + "drowned.tscn", {
		"display_name": "Drowned", "max_health": 360.0, "night_damage_mult": 1.15, "level": 16, "armor": 20.0, "xp": 360,
		"loot": "loot_vale", "dmg": 1.3, "call_family": &"coven",
	})
	_enemy("vale_hound", ED + "enemy_mire_hound.tres", EN + "mire_hound.tscn", {
		"display_name": "Mire Hound", "max_health": 230.0, "level": 17, "armor": 14.0, "xp": 300,
		"loot": "loot_vale", "dmg": 1.3, "call_family": &"coven",
	})
	_enemy("vale_brute", ED + "enemy_bog_brute.tres", EN + "bog_brute.tscn", {
		"display_name": "Bog Brute", "max_health": 950.0, "level": 18, "armor": 45.0, "xp": 1100,
		"loot": "loot_vale", "dmg": 1.25, "call_family": &"coven",
	})
	# ---- round 4: the Old Keep's readers, the raiders, the rares and the Coven Mother ----
	_loot("loot_vale_named", 1.0, Vector2i(1, 2), Vector2i(16, 20), Vector2i(180, 320), Vector2i(260, 420))
	_enemy("wh_acolyte", ED + "enemy_wk_acolyte.tres", EN + "wk_acolyte.tscn", {
		"display_name": "Chapter Acolyte", "max_health": 260.0, "level": 17, "armor": 15.0, "xp": 420,
		"loot": "loot_vale", "dmg": 1.7, "visual": look, "outfit_scene": wh + "WH_scholar.scn",
	})
	_enemy("vale_raider", ED + "enemy_da_raider.tres", EN + "da_raider.tscn", {
		"display_name": "Dark Ages Raider", "max_health": 420.0, "level": 16, "armor": 42.0, "xp": 420,
		"loot": "loot_vale", "dmg": 1.15,
	})
	_enemy("wh_inquisitor", ED + "enemy_wk_inquisitor.tres", EN + "wk_inquisitor.tscn", {
		"display_name": "The Inquisitor", "max_health": 1500.0, "level": 18, "armor": 40.0, "xp": 3200,
		"loot": "loot_vale_named", "poise": 150.0, "dmg": 1.3, "visual": look, "outfit_scene": wh + "WH_inquisitor.scn",
	})
	_enemy("wh_templar", ED + "enemy_wk_templar.tres", EN + "wk_templar.tscn", {
		"display_name": "Templar Champion", "max_health": 1800.0, "level": 18, "armor": 60.0, "xp": 3400,
		"loot": "loot_vale_named", "poise": 190.0, "dmg": 1.35,
	})
	_enemy("vale_mother", ED + "enemy_mire_witch.tres", EN + "mire_witch.tscn", {
		"display_name": "The Coven Mother", "max_health": 2200.0, "level": 19, "armor": 30.0, "xp": 5200,
		"loot": "loot_vale_named", "poise": 220.0, "scale": 1.3, "dmg": 1.6, "keep_distance": 7.0,
		"call_family": &"coven", "visual": look, "outfit_scene": wh + "WH_mother.scn", "weapon": W + "Staves/knotted_staff.scn",
		"attack_cooldown_min": 0.6, "attack_cooldown_max": 1.4,
	}, func(d: EnemyData) -> void:
		_fire_slam(d, "Witchfire (unblockable, burning ground)", 62.0)
		_make_boss(d, &"", "She calls the hounds!", "vale_hound", 2, [])
		d.phase2_tint = Color(0.75, 1.0, 0.75)
		d.leash_range = 34.0
		d.aggro_range = 16.0)
	# ---- round 5: the chapter's master, over the sealed undercroft in the Abbey ----
	_loot("loot_vale_boss", 1.0, Vector2i(2, 3), Vector2i(18, 21), Vector2i(500, 800), Vector2i(900, 1300))
	_enemy("wh_witchfinder", ED + "enemy_wk_cleanser.tres", EN + "wk_cleanser.tscn", {
		"display_name": "The Witchfinder", "max_health": 5600.0, "level": 20, "armor": 60.0, "xp": 9000,
		"loot": "loot_vale_boss", "poise": 380.0, "scale": 1.3, "dmg": 2.3, "combo_chance": 0.45, "delay_chance": 0.4,
		"block_chance": 0.0, "walk_speed": 1.5, "run_speed": 4.4, "perception": 1.3,
		"visual": look, "outfit_scene": wh + "WH_finder.scn", "weapon": W + "Swords/steel_sword.scn",
	}, _witchfinder_moves)
	# ---- round 6: the monastery's last monk (night only), slow and heavy ----
	_enemy("vale_brother", ED + "enemy_wk_bellringer.tres", EN + "wk_bellringer.tscn", {
		"display_name": "The Last Brother", "max_health": 2000.0, "level": 18, "armor": 25.0, "xp": 3600,
		"loot": "loot_vale_named", "poise": 220.0, "scale": 1.22, "dmg": 2.5, "anim_speed": 0.85, "caller": false,
		"walk_speed": 1.0, "run_speed": 2.7, "perception": 1.0, "sight_range": 18.0, "named": true, "faction": &"none",
		"visual": look, "outfit_scene": wh + "WH_brother.scn", "weapon": wh + "WH_clapper.scn",
	}, func(d: EnemyData) -> void:
		_headsman_charge(d)
		var toll: AttackData = d.attacks[d.attacks.size() - 1]
		toll.display_name = "The toll (parryable, slow and heavy)"
		toll.fire_radius = 0.0)


func _factions(zealot: String) -> void:
	var pick := ED + "enemy_bandit_pick.tres"
	var sword := ED + "enemy_bandit_sword.tres"
	var archer := ED + "enemy_bandit_archer.tres"
	var maraud := ED + "enemy_marauder.tres"
	var shield := "res://assets/characters/bandit/BD_shield_iron.scn"
	# ---- White Knights, tier 1 (the Order) ----
	_enemy("wk_recruit", sword, EN + "bandit_sword.tscn", {
		"display_name": "White Knight Recruit", "max_health": 150.0, "level": 7, "armor": 18.0, "xp": 140,
		"loot": "loot_highcrown", "outfit": "wk_recruit", "weapon": W + "Swords/iron_sword.scn", "offhand_none": true,
		"call_family": &"white_knights", "calm_style": "disciplined", "dmg": 1.1, "combo_chance": 0.35, "perception": 0.85,
	})
	_enemy("wk_acolyte", archer, EN + "bandit_archer.tscn", {
		"display_name": "White Knight Acolyte", "max_health": 130.0, "level": 7, "armor": 10.0, "xp": 160,
		"loot": "loot_highcrown", "outfit": "wk_acolyte", "weapon": W + "Staves/wooden_staff.scn", "crossbow": false,
		"call_family": &"white_knights", "calm_style": "disciplined", "dmg": 1.3, "keep_distance": 9.0,
	})
	# ---- White Knights, tier 2 (Knight Commanders) ----
	_enemy("wk_sergeant", zealot, EN + "zealot.tscn", {
		"display_name": "Knight Sergeant", "max_health": 1100.0, "level": 11, "armor": 60.0, "xp": 1600,
		"loot": "loot_zone_named", "named": true, "poise": 170.0, "scale": 1.25, "block_chance": 0.6,
		"guard_after_hits": 2, "counter_chance": 0.8, "combo_chance": 0.3, "dmg": 1.6,
		"weapon": W + "Swords/steel_sword.scn",
	})
	_enemy("wk_executioner", pick, EN + "bandit_pick.tscn", {
		"display_name": "Executioner", "max_health": 1300.0, "level": 11, "armor": 40.0, "xp": 1600,
		"loot": "loot_zone_named", "named": true, "outfit": "wk_executioner", "weapon": W + "TwoHandedSwords/steel_2h_sword.scn",
		"poise": 190.0, "scale": 1.25, "dmg": 2.4, "anim_speed": 1.0, "combo_chance": 0.45, "guard_after_hits": 2, "run_speed": 4.3,
		"perception": 1.3, "attack_cooldown_min": 0.5, "attack_cooldown_max": 1.2, "delay_chance": 0.4,
		"call_family": &"white_knights", "calm_style": "disciplined",
	}, _headsman_charge)
	_enemy("wk_inquisitor", archer, EN + "bandit_archer.tscn", {
		"display_name": "The Inquisitor", "max_health": 800.0, "level": 11, "armor": 30.0, "xp": 1600,
		"loot": "loot_zone_named", "named": true, "outfit": "wk_inquisitor", "weapon": W + "Staves/mystic_staff.scn",
		"crossbow": false, "poise": 120.0, "scale": 1.15, "dmg": 2.2, "keep_distance": 7.0,
		"call_family": &"white_knights", "calm_style": "disciplined",
	}, _fire_slam.bind("Purging flame (unblockable, burning ground)", 48.0))
	_enemy("wk_templar", zealot, EN + "zealot.tscn", {
		"display_name": "Templar Champion", "max_health": 1000.0, "level": 12, "armor": 50.0, "xp": 1800,
		"loot": "loot_zone_named", "named": true, "poise": 150.0, "scale": 1.3, "block_chance": 0.0,
		"combo_chance": 0.55, "delay_chance": 0.3, "dmg": 2.0, "run_speed": 4.2,
		"weapon": W + "TwoHandedSwords/steel_2h_sword.scn", "offhand_none": true,
	})
	# ---- Dark Ages, tier 1 (the Forsaken) ----
	_enemy("da_raider", maraud, EN + "marauder.tscn", {
		"display_name": "Dark Ages Raider", "max_health": 300.0, "level": 12, "armor": 35.0, "xp": 280,
		"loot": "loot_mire", "outfit": "marauder_b", "offhand": shield, "block_chance": 0.55, "poise": 70.0,
		"call_family": &"dark_ages", "dmg": 1.3,
	})
	_enemy("da_shaman", archer, EN + "bandit_archer.tscn", {
		"display_name": "Dark Ages Shaman", "max_health": 190.0, "level": 12, "armor": 12.0, "xp": 300,
		"loot": "loot_mire", "outfit": "da_shaman", "weapon": W + "Staves/wooden_staff.scn", "crossbow": false,
		"status": Effects.Status.FROST, "status_amount": 30.0, "call_family": &"dark_ages", "dmg": 1.5,
		"keep_distance": 9.0,
	})
	# ---- Dark Ages, tier 2 (the Ascendant) ----
	_enemy("da_blackguard", sword, EN + "bandit_sword.tscn", {
		"display_name": "The Blackguard", "max_health": 1200.0, "level": 14, "armor": 65.0, "xp": 2000,
		"loot": "loot_zone_named", "named": true, "outfit": "da_blackguard", "weapon": W + "Swords/steel_sword.scn",
		"offhand": shield, "block_chance": 0.6, "poise": 180.0, "scale": 1.25, "guard_after_hits": 2,
		"counter_chance": 0.8, "dmg": 1.8, "call_family": &"dark_ages",
	})
	_enemy("da_berserker", maraud, EN + "marauder.tscn", {
		"display_name": "The Berserker", "max_health": 900.0, "level": 14, "armor": 20.0, "xp": 2000,
		"loot": "loot_zone_named", "named": true, "outfit": "da_berserker", "poise": 130.0, "scale": 1.25,
		"combo_chance": 0.65, "delay_chance": 0.1, "run_speed": 4.6, "dmg": 2.0, "anim_speed": 1.15,
		"attack_cooldown_min": 0.3, "attack_cooldown_max": 0.8, "status": Effects.Status.BLEED, "status_amount": 25.0,
		"guard_after_hits": 0, "call_family": &"dark_ages",
	})
	_enemy("da_blood_cultist", archer, EN + "bandit_archer.tscn", {
		"display_name": "The Blood Cultist", "max_health": 800.0, "level": 14, "armor": 25.0, "xp": 2000,
		"loot": "loot_zone_named", "named": true, "outfit": "da_blood_cultist", "weapon": W + "Staves/mystic_staff.scn",
		"crossbow": false, "poise": 120.0, "scale": 1.15, "dmg": 2.3, "status": Effects.Status.BLEED,
		"status_amount": 35.0, "keep_distance": 7.0, "call_family": &"dark_ages",
	}, _fire_slam.bind("Blood rite (unblockable, burning ground)", 55.0))
	_enemy("da_plague_brute", pick, EN + "bandit_pick.tscn", {
		"display_name": "The Plague Brute", "max_health": 1400.0, "level": 14, "armor": 40.0, "xp": 2000,
		"loot": "loot_zone_named", "named": true, "outfit": "da_plague_brute", "weapon": W + "Maces/steel_mace.scn",
		"scale": 1.55, "walk_speed": 1.1, "run_speed": 3.0, "poise": 220.0, "dmg": 2.6, "anim_speed": 0.8,
		"status": Effects.Status.POISON, "status_amount": 40.0, "attack_cooldown_min": 1.2, "attack_cooldown_max": 2.4,
		"call_family": &"dark_ages",
	})
	_bosses(zealot)


## Highcrown's three bosses (HIGHCROWN_FORTRESS_PLAN.md). Each has a second phase below half
## health and a kill flag that opens the fortress's shortcut gates.
func _bosses(zealot: String) -> void:
	# Odo keeps the gate with the Gatebar, two-handed: the Templar Champion's moves, no shield.
	_enemy("hc_odo_vane", ED + "enemy_wk_templar.tres", EN + "zealot.tscn", {
		"display_name": "Sir Odo Vane, Warden of the Gate", "max_health": 2600.0, "level": 10, "armor": 55.0,
		"xp": 3000, "loot": "loot_hc_odo", "poise": 320.0, "scale": 1.4, "block_chance": 0.0,
		"combo_chance": 0.35, "delay_chance": 0.3, "dmg": 0.9, "anim_speed": 0.9,
		"weapon": "res://assets/equipment/Weapons/Bars/gatebar.scn", "offhand_none": true,
	}, func(d: EnemyData) -> void:
		for a: AttackData in d.attacks:
			if a.display_name.begins_with("Shield bash"):
				a.display_name = "Gatebar shove"  # the Templar's bash, here with the bar's butt
		_make_boss(d, &"hc_odo_killed", "He sounds the gate horn!", "zealot", 2, []))
	_enemy("hc_aldous_grey", ED + "enemy_wk_templar.tres", EN + "wk_templar.tscn", {
		"display_name": "High Commander Aldous Grey", "max_health": 3400.0, "level": 12, "armor": 60.0,
		"xp": 4500, "loot": "loot_zone_named", "poise": 360.0, "scale": 1.45, "dmg": 1.15,
	}, _make_boss.bind(&"hc_aldous_killed", "For the Order! The hall burns!", "wk_recruit", 2, ["fire"]))
	_enemy("hc_aubrecht", zealot, EN + "zealot.tscn", {
		"display_name": "Lord Censor Aubrecht", "max_health": 4600.0, "level": 14, "armor": 65.0,
		"xp": 7000, "loot": "loot_zone_named", "poise": 400.0, "scale": 1.5, "block_chance": 0.4,
		"combo_chance": 0.4, "delay_chance": 0.35, "dmg": 2.0, "weapon": W + "Swords/steel_sword.scn",
	}, _make_boss.bind(&"hc_aubrecht_killed", "He breaks the reliquary open!", "", 0, ["stone"]))
	# The Hollow Templar, the optional boss at the south end of the Crypt Hall (docs/highcrown/VIGIL_KNIGHT.md):
	# a White Knight's bones, slow and heavy, two-handed, no shield. Nothing about who he was is canon.
	_enemy("hc_vigil_knight", ED + "enemy_wk_templar.tres", EN + "zealot.tscn", {
		"display_name": "The Hollow Templar", "max_health": 2300.0, "level": 11, "armor": 48.0,
		"xp": 4200, "loot": "loot_zone_named", "poise": 340.0, "scale": 1.4, "block_chance": 0.0,
		"combo_chance": 0.5, "delay_chance": 0.4, "dmg": 1.1, "anim_speed": 0.88, "walk_speed": 1.3, "run_speed": 3.6,
		"weapon": W + "TwoHandedSwords/steel_2h_sword.scn", "offhand_none": true,
		"body_tint": Color(0, 0, 0, 0), "visual": "res://assets/characters/white_knight/wk_skeleton_model.gd",
	}, func(d: EnemyData) -> void:
		for a: AttackData in d.attacks:
			if a.display_name.begins_with("Shield bash"):
				a.display_name = "Pommel strike"  # no shield here
		d.dry_bones = true  # bone dust instead of blood
		_make_boss(d, &"hc_vigil_killed", "He will not lie down!", "", 0, []))


## Turn an enemy into a boss: boss bar, kill flag, a harder second phase. `extra` adds
## "fire" (a burning-ground slam) and/or "stone" (Harl's black stone eruptions and shards).
func _make_boss(d: EnemyData, flag: StringName, phase_text: String, adds: String, adds_count: int, extra: Array) -> void:
	d.boss = true
	d.named = true
	d.kill_flag = flag
	d.phase2_at = 0.5
	d.phase2_text = phase_text
	d.phase2_speed_mult = 1.2
	d.boss_health_per_player = 0.8
	d.stance_time = 3.0
	d.leash_range = 60.0
	d.aggro_range = 18.0
	var p2: Array[AttackData] = []
	for a: AttackData in d.attacks:
		var c: AttackData = a.duplicate()
		c.base_damage *= 1.2
		c.anim_speed *= 1.1
		p2.append(c)
	if extra.has("fire"):
		var tmp := EnemyData.new()
		tmp.attacks = [p2[p2.size() - 1]] as Array[AttackData]
		_fire_slam(tmp, "Purging fire (unblockable, burning ground)", 70.0)
		p2.append(tmp.attacks[1])
	if extra.has("stone"):
		var harl: EnemyData = load(ED + "enemy_harl.tres")
		for a: AttackData in harl.phase2_attacks:
			if a.burst_radius > 0.0 or String(a.display_name).begins_with("Black Shard"):
				var c: AttackData = a.duplicate()
				c.base_damage *= 1.3
				c.burst_damage *= 1.3
				p2.append(c)
	d.phase2_attacks = p2
	if adds != "":
		d.adds_scene = load(EN + adds + ".tscn")
		d.adds_count = adds_count


## The Executioner's gap-closer: from 4-7.5 m he hauls the blade up (a glint) and
## lunges five metres into a falling overhead, so backing off a step and poking
## him isn't safe. Parryable and blockable, but it hits like the axe it imitates.
func _headsman_charge(d: EnemyData) -> void:
	var a: AttackData = d.attacks[d.attacks.size() - 1].duplicate()
	a.display_name = "Headsman's charge (parryable)"
	a.windup_until = 0.3
	a.windup_speed_mult = 0.35
	a.track_until = 0.34
	a.telegraph_time = 0.25
	a.base_damage *= 1.25
	a.base_poise_damage = 40.0
	a.lunge_distance = 5.0
	a.lunge_start = 0.28
	a.lunge_end = 0.44
	a.reach = 2.8
	a.arc_degrees = 70.0
	a.weight = 1.0
	a.min_use_distance = 4.0
	a.max_use_distance = 7.5
	d.attacks.append(a)


## The Witchfinder: sword and torch, a lunge, blackthorn stakes thrown at anyone who keeps away;
## at half health he calls two of his hunters and burns the floor around him.
func _witchfinder_moves(d: EnemyData) -> void:
	var overhead: AttackData = d.attacks[2]
	_headsman_charge(d)
	var lunge: AttackData = d.attacks[d.attacks.size() - 1]
	lunge.display_name = "Judgement (parryable lunge)"
	lunge.fire_radius = 0.0
	var stake: AttackData = overhead.duplicate()
	stake.display_name = "Blackthorn stake (blockable, not parryable)"
	stake.anim = &"Spell_Simple_Shoot"
	stake.recovery_anim = &""
	stake.anim_speed = 0.8
	stake.windup_until = 0.2
	stake.windup_speed_mult = 0.45
	stake.hit_start = 0.24
	stake.hit_end = 0.34
	stake.end_time = 1.0
	stake.track_until = 0.22
	stake.telegraph_time = 0.1
	stake.base_damage = 42.0
	stake.base_poise_damage = 20.0
	stake.lunge_distance = 0.0
	stake.parryable = false
	stake.projectile_speed = 26.0
	stake.projectile_range = 40.0
	stake.min_use_distance = 6.0
	stake.max_use_distance = 24.0
	stake.weight = 1.2
	d.attacks.append(stake)
	d.far_attacks = true
	_make_boss(d, &"vale_witchfinder_killed", "Burn them all!", "wh_hunter", 2, [])
	var tmp := EnemyData.new()
	tmp.attacks = [overhead] as Array[AttackData]
	_fire_slam(tmp, "The pyre (unblockable, burning ground)", 85.0)
	d.phase2_attacks.append(tmp.attacks[1])


## A close-range slam that leaves burning ground (casters' answer to being rushed).
func _fire_slam(d: EnemyData, title: String, damage: float) -> void:
	var a: AttackData = d.attacks[d.attacks.size() - 1].duplicate()
	a.display_name = title
	a.anim = &"ual2/Sword_Heavy_Combo"
	a.recovery_anim = &""
	a.projectile_speed = 0.0
	a.anim_speed = 0.8
	a.windup_until = 0.3
	a.windup_speed_mult = 0.55
	a.hit_start = 0.36
	a.hit_end = 0.56
	a.end_time = 1.15
	a.track_until = 0.3
	a.base_damage = damage
	a.base_poise_damage = 50.0
	a.reach = 3.4
	a.arc_degrees = 140.0
	a.parryable = false
	a.unblockable = true
	a.fire_radius = 3.0
	a.fire_ahead = 2.6
	a.fire_time = 7.0
	a.weight = 1.0
	a.max_use_distance = 3.8
	d.attacks.append(a)


func _loot(file: String, chance: float, count: Vector2i, ilvl: Vector2i, coins: Vector2i, souls: Vector2i,
		unique := "", unique_chance := 0.0, unique_rarity := -1) -> void:
	var t: Resource = load(LOOT + "loot_zealot.tres").duplicate()
	if unique != "":
		var e := LootEntry.new()
		e.item = load(unique)
		e.chance = unique_chance
		e.rarity = unique_rarity
		t.entries = [e] as Array[LootEntry]
	t.drop_chance = chance
	t.item_count = count
	t.item_level = ilvl
	t.coins = coins
	t.souls = souls
	_save(t, LOOT + file + ".tres")


func _torch_scene() -> void:
	var torch := Node3D.new()
	torch.name = "Torch"
	torch.set_script(load("res://game/enemies/hand_torch.gd"))
	var ps := PackedScene.new()
	ps.pack(torch)
	_save(ps, EN + "torch_offhand.tscn")
	torch.free()


## Copy enemy `base_data` (and its scene) into enemy_<id>, changing what `o` says.
func _enemy(id: String, base_data: String, base_scene: String, o: Dictionary, extra := Callable()) -> void:
	var d: EnemyData = load(base_data).duplicate(true)
	d.id = StringName("enemy_" + id)
	d.looks = []  # a copy of the Zealot doesn't dress like him: tools/make_wk_look_data.gd lists the looks
	for key in ["display_name", "max_health", "level", "armor", "xp", "poise", "scale", "block_chance",
			"combo_chance", "delay_chance", "guard_after_hits", "counter_chance", "walk_speed", "run_speed", "caller",
			"call_range", "call_family", "perception", "sight_range", "hearing_range", "calm_style",
			"named", "faction", "night_damage_mult", "keep_distance", "ambush_range", "body_tint", "attack_cooldown_min", "attack_cooldown_max"]:
		if o.has(key):
			d.set(key, o[key])
	if o.has("loot"):
		d.loot_table = load(LOOT + String(o.loot) + ".tres")
	if o.has("weapon"):
		d.weapon_scene = load(o.weapon)
	if o.has("offhand"):
		d.offhand_scene = load(o.offhand)
	if o.get("offhand_none", false):
		d.offhand_scene = null
	var attacks: Array[AttackData] = []
	for a: AttackData in d.attacks:
		var c: AttackData = a.duplicate()
		c.base_damage *= float(o.get("dmg", 1.0))
		c.anim_speed *= float(o.get("anim_speed", 1.0))
		if o.has("status"):
			c.status = o.status
			c.status_amount = o.status_amount
		attacks.append(c)
	d.attacks = attacks
	if extra.is_valid():
		extra.call(d)
	var data_path := ED + "enemy_" + id + ".tres"
	_save(d, data_path)
	d = load(data_path)  # the scene must point at the saved file, not a copy

	var root: Node = load(base_scene).instantiate()
	root.name = id.to_pascal_case()
	root.set(&"data", d)
	var vis := root.get_node_or_null(^"Visual")
	if vis and o.has("visual"):
		vis.set_script(load(o.visual))
		if not o.get("crossbow", false):
			vis.set(&"idle_anim", &"Sword_Idle")
	if vis and o.has("outfit_scene"):
		vis.set(&"outfit", load(o.outfit_scene))
	if vis and o.has("outfit"):
		vis.set(&"outfit", load(BD % o.outfit))
		var others: Array[PackedScene] = []
		for name_: String in o.get("other_outfits", []):
			others.append(load(BD % name_))
		vis.set(&"other_outfits", others)
	if vis and o.has("crossbow"):
		vis.set(&"holds_crossbow", o.crossbow)
	if vis and o.has("body_tint"):
		vis.set(&"body_tint", o.body_tint)
	if d.boss:
		_share_boss_state(root)
	var ps := PackedScene.new()
	var err := ps.pack(root)
	if err != OK:
		push_error("could not pack %s" % id)
	_save(ps, EN + id + ".tscn")
	root.free()


## A boss made from an ordinary enemy's scene also tells friends that its fight is on (boss bar,
## music, fog gate) and which phase it is in (its attacks, look and music).
func _share_boss_state(root: Node) -> void:
	var sync := root.get_node(^"Sync") as MultiplayerSynchronizer
	var config: SceneReplicationConfig = sync.replication_config.duplicate()
	for prop in [^".:net_engaged", ^".:net_phase"]:
		if not config.has_property(prop):
			config.add_property(prop)
			config.property_set_spawn(prop, true)
			config.property_set_replication_mode(prop, SceneReplicationConfig.REPLICATION_MODE_ON_CHANGE)
	sync.replication_config = config


func _save(r: Resource, path: String) -> void:
	var err := ResourceSaver.save(r, path)
	if err != OK:
		push_error("could not save %s (%s)" % [path, error_string(err)])
	else:
		print("  ", path)
