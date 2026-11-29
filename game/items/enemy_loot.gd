class_name EnemyLoot
extends Resource
## What one kind of enemy carries, and so what it can drop (LOOT_PLAN.md).
## One file per enemy: data/loot/enemies/<same name as its data/enemies file>.tres. ItemDB finds
## it by enemy_id (the id inside the enemy's data file), so that file doesn't change. The chances live in one place:
## data/balance/enemy_loot_rules.tres (a -1 here means "use that file's number").
##
## The rule: an enemy can only drop equipment it is visibly wearing or holding (the slots below).
## A creature never drops equipment at all, only parts of itself (its materials).

enum Kind { HUMANOID, CREATURE }
## Ordinary enemies, named elites, bosses: each tier has its own chances in the rules file.
enum Tier { ORDINARY, ELITE, BOSS }

## The id inside the enemy's data file (data/enemies/*.tres). It isn't always the file name
## (enemy_marauder.tres has the id enemy_dark_ages_marauder).
@export var enemy_id := &""
@export var kind := Kind.HUMANOID
@export var tier := Tier.ORDINARY

@export_group("Equipped (only these can drop as equipment)")
## Leave a slot empty if the enemy isn't wearing anything there. Named uniques
## (Rare or better) don't go here: put them in Signature, with their own chance.
@export var main_hand: ItemData
@export var off_hand: ItemData
@export var head: ItemData
@export var shoulders: ItemData
@export var chest: ItemData
@export var hands: ItemData
@export var legs: ItemData
@export var feet: ItemData
@export var cloak: ItemData
@export var accessory: ItemData

@export_group("Equipment roll")
## Chance of one ordinary (Common) piece of its gear. -1 = the tier's number in the rules file.
@export_range(-1.0, 1.0) var equipment_chance := -1.0
## Chance of one Uncommon piece instead. -1 = the tier's number in the rules file.
@export_range(-1.0, 1.0) var uncommon_chance := -1.0
## Most pieces of gear one kill can drop (each is a separate roll, never the same piece twice).
@export var max_equipment := 1
@export var item_level := Vector2i(1, 3)

@export_group("Other drops")
## Parts and trophies (pelts, fangs, scraps, seals...). Each line rolls on its own.
@export var materials: Array[LootEntry] = []
## Food and potions. Each line rolls on its own.
@export var consumables: Array[LootEntry] = []
@export var coins := Vector2i(3, 10)
## Chance the coins drop at all. -1 = the tier's number in the rules file. Creatures: 0.
@export_range(-1.0, 1.0) var coins_chance := -1.0
@export var souls := Vector2i(5, 12)

@export_group("Signature (named enemies and bosses)")
## Its own special drops (uniques, trophies), each with its own chance; 1.0 = guaranteed.
@export var signature: Array[LootEntry] = []
## A whole old-style table rolled on top (Harl keeps his Gullet table this way).
@export var signature_table: LootTable


## Every piece it has equipped, as {"slot": name, "item": ItemData}. Creatures: none, ever.
func equipped() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	if kind == Kind.CREATURE:
		return out
	for slot in SLOTS:
		var it: ItemData = get(slot)
		if it:
			out.append({"slot": slot, "item": it})
	return out


const SLOTS := [&"main_hand", &"off_hand", &"head", &"shoulders", &"chest", &"hands", &"legs", &"feet", &"cloak", &"accessory"]
