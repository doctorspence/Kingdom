class_name ItemData
extends Resource
## A base item (the fixed part). Files live in data/items/. What you actually
## find in the world is an ItemInstance: this base plus item level, rarity and
## random bonus rolls.

enum Slot { NONE, HEAD, SHOULDERS, CHEST, HANDS, LEGS, FEET, CLOAK, NECK, RING, MAIN_HAND, OFF_HAND, TWO_HAND, CONSUMABLE }

## Permanent ID used by saves and the network. Never change it.
@export var id := &"item_unnamed"
@export var display_name := "Item"
@export_multiline var flavor := ""
@export var slot := Slot.NONE
## Size on the inventory grid (columns × rows).
@export var grid_size := Vector2i(1, 1)
## Equip load (kg-ish).
@export var weight := 1.0
## Sell price at item level 1 (buy price is 4×). Rarity and item level raise it.
@export var value := 10
## Fallback tile color when an item has no icon.
@export var icon_color := Color(0.5, 0.5, 0.5)
## Inventory icon, rendered from the item's own 3D model (assets/equipment/InventoryIcons).
@export var icon: Texture2D
## The worn model of armor (a skinned mesh for the character's skeleton). Weapons and shields
## use their WeaponData / ShieldData visual_scene instead.
@export var model_scene: PackedScene
## Level you should be to use this (shown in the item details).
@export var required_level := 1
## Material tier for display: bronze, iron, steel...
@export var tier := &""
## The path this was made for (a subclass id, e.g. &"subclass_knight"). Only a hint on the item card:
## anyone may use it. These never turn up in the general loot or a merchant's random stock.
@export var made_for := &""
## Lowest rarity this base can drop as (unique items set this to Legendary).
@export var min_rarity := 0

@export_group("Base stats (at item level 1; grow 10% per level)")
@export var armor := 0.0
## Fixed stats, e.g. {"strength": 2, "poise": 5}.
@export var stats := {}

@export_group("Weapons and shields")
@export var weapon: WeaponData
@export var shield: ShieldData

@export_group("Consumables")
@export var stack_max := 1
## What using it does: "cure_poison", "cure_frost", "heal" (flat), "heal_percent" (use_amount is a share, 0.1 = 10%).
@export var use_effect := &""
@export var use_amount := 0.0

@export_group("Unique / legendary")
## Set for named uniques: their special effect, as modifiers (same names as talents).
@export var legendary_mods := {}
@export_multiline var legendary_text := ""


func is_equipment() -> bool:
	return slot != Slot.NONE and slot != Slot.CONSUMABLE


func is_weapon() -> bool:
	return weapon != null


enum Category { WEAPON, OFF_HAND, ARMOR, JEWELRY, CONSUMABLE, OTHER }

## What kind of thing this is, for the inventory filters and sorting.
func category() -> Category:
	match slot:
		Slot.MAIN_HAND, Slot.TWO_HAND: return Category.WEAPON
		Slot.OFF_HAND: return Category.OFF_HAND
		Slot.HEAD, Slot.SHOULDERS, Slot.CHEST, Slot.HANDS, Slot.LEGS, Slot.FEET, Slot.CLOAK: return Category.ARMOR
		Slot.NECK, Slot.RING: return Category.JEWELRY
		Slot.CONSUMABLE: return Category.CONSUMABLE
	return Category.OTHER


## "Made for the Knight", or "" when it is for anyone.
func made_for_text() -> String:
	var s := Subclasses.by_id(made_for) if made_for != &"" else null
	return "Made for the %s" % s.display_name if s else ""


static func slot_name(s: Slot) -> String:
	return ["—", "Head", "Shoulders", "Chest", "Hands", "Legs", "Feet", "Cloak (utility)", "Neck", "Ring",
			"Main hand", "Off hand", "Two-handed", "Consumable"][s]
