class_name EnemyLootRules
extends Resource
## The drop chances for enemies, all in one place: data/balance/enemy_loot_rules.tres.
## Each list is [ordinary, elite (named), boss]. An enemy's own file (data/loot/enemies/)
## can override any of them for itself. These are starting numbers for playtesting.

## Chance of one Common piece of the enemy's own gear.
@export var equipment_chance := PackedFloat32Array([0.03, 0.08, 0.20])
## Chance of one Uncommon piece of its gear instead (checked first; the two never both happen).
@export var uncommon_chance := PackedFloat32Array([0.01, 0.03, 0.08])
## Chance it carries coins.
@export var coins_chance := PackedFloat32Array([0.45, 0.80, 1.0])
## Which piece of gear drops, when one does: relative weights per slot.
@export var slot_weights := {
	"main_hand": 2.0, "off_hand": 2.0, "head": 1.0, "shoulders": 1.0, "chest": 1.0,
	"hands": 1.0, "legs": 1.0, "feet": 1.0, "cloak": 1.0, "accessory": 0.5,
}


func pick(list: PackedFloat32Array, tier: int, override: float) -> float:
	if override >= 0.0:
		return override
	return list[clampi(tier, 0, list.size() - 1)]
