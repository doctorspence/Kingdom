class_name EnemyLook
extends Resource
## One way a kind of enemy can be dressed and armed (EnemyData.looks), so a squad isn't copies of
## one man. Files live in data/enemy_looks/ (made by tools/make_wk_look_data.gd).
##
## The weapon and shield are the game's own items: the enemy holds that item's model and that
## item is what it can drop (LOOT_PLAN.md: they drop what they carry). Same for the armor.

@export var id := &""
## What it wears: skinned meshes on the shared skeleton. Two enemies match if this matches.
@export var outfit: PackedScene

@export_group("Carries (shown in its hands, and can drop)")
## Keep the weapon and off-hand of the enemy's own data file (the crossbow, which is no item).
@export var keep_main_hand := false
## Keep only the off-hand (the Cleanser's torch).
@export var keep_off_hand := false
@export var main_hand: ItemData
@export var off_hand: ItemData
## Another model for the same item (the Order's painted heater for the Kite Shield).
@export var main_hand_scene: PackedScene
@export var off_hand_scene: PackedScene

@export_group("Wears (can drop)")
@export var head: ItemData
@export var shoulders: ItemData
@export var chest: ItemData
@export var hands: ItemData
@export var legs: ItemData
@export var feet: ItemData


## The enemy's data with this look's weapon and shield in it (a copy; the file is left alone).
func arm(data: EnemyData) -> EnemyData:
	var d: EnemyData = data.duplicate()
	if not keep_main_hand:
		d.weapon_scene = main_hand_scene if main_hand_scene else main_hand.weapon.visual_scene
		if not keep_off_hand:
			d.offhand_scene = null
			if off_hand:
				d.offhand_scene = off_hand_scene if off_hand_scene else off_hand.shield.visual_scene
			else:
				d.block_chance = 0.0   # no shield to block behind
	return d


## The enemy's loot with the gear swapped for what this look carries and wears. Chances, coins,
## materials and everything else stay the enemy's own.
func loot(base: EnemyLoot) -> EnemyLoot:
	var l: EnemyLoot = base.duplicate()
	if not keep_main_hand:
		l.main_hand = main_hand
		if not keep_off_hand:
			l.off_hand = off_hand
	l.head = head
	l.shoulders = shoulders
	l.cloak = null
	l.chest = chest
	l.hands = hands
	l.legs = legs
	l.feet = feet
	return l

