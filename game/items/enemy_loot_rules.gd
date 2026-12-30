class_name EnemyLootRules
extends Resource
## The drop chances for enemies, all in one place: data/balance/enemy_loot_rules.tres.
## Old-school drop tables (LOOT_PLAN.md): every kill rolls once on a main table of 128 slots, and each
## thing the enemy can drop fills some of them. "3" means 3/128, about 1 kill in 43.
## Each list is [ordinary, elite (named), boss]. An enemy's own file (data/loot/enemies/) can override
## any line for itself. These are starting numbers for playtesting.

## How many slots the main table has.
const TABLE_SIZE := 128

## Slots out of 128 for each piece the enemy wears or holds. A new kind of slot counts as armor.
@export var slot_slices := {
	"main_hand": PackedInt32Array([3, 6, 12]), "off_hand": PackedInt32Array([3, 6, 12]),
	"head": PackedInt32Array([2, 4, 8]), "shoulders": PackedInt32Array([2, 4, 8]), "chest": PackedInt32Array([2, 4, 8]),
	"hands": PackedInt32Array([2, 4, 8]), "legs": PackedInt32Array([2, 4, 8]), "feet": PackedInt32Array([2, 4, 8]),
	"cloak": PackedInt32Array([2, 4, 8]), "accessory": PackedInt32Array([1, 2, 4]),
}
## Of the pieces that drop, how many are Uncommon instead of Common (0.25 = one in four).
@export var uncommon_share := PackedFloat32Array([0.25, 0.30, 0.35])
## Chance of coins. Below 1.0 they are a line on the main table; 1.0 = always, beside the table.
@export var coins_chance := PackedFloat32Array([0.45, 1.0, 1.0])


func pick(list: PackedFloat32Array, tier: int, override: float) -> float:
	if override >= 0.0:
		return override
	return list[clampi(tier, 0, list.size() - 1)]


## Slots out of 128 for one piece of gear.
func slices(slot: StringName, loot: EnemyLoot) -> int:
	if loot.slot_slices.has(String(slot)):
		return int(loot.slot_slices[String(slot)])
	var list: PackedInt32Array = slot_slices.get(String(slot), slot_slices["chest"])
	return list[clampi(loot.tier, 0, list.size() - 1)]
