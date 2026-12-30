# Drop tables

Made by `tools/make_drop_tables_doc.gd` from the game's files. Don't edit it by hand: change the numbers in `data/balance/enemy_loot_rules.tres` (all enemies) or `data/loot/enemies/` (one enemy) and run the tool again. The rules are in `LOOT_PLAN.md`.

**How to read it.** Every kill rolls **once** on the main table, which has 128 slots: 3/128 is about 1 kill in 43. "Always" drops come on every kill, and "side rolls" and "special" lines each have their own chance beside the main table.

## Gaunt Hound (level 3)

`enemy_hound` · Animal · item level 1-3 · souls 6-12

| | Item | How many | Chance |
|---|---|---|---|
| Side roll | Wolf Pelt | 1 | 55% |
| Side roll | Fang | 1-2 | 45% |
| Side roll | Claw | 1-2 | 35% |
| Side roll | Raw Meat | 1 | 60% |

## Bandit Archer (level 4)

`enemy_bandit_archer` · Ordinary · item level 3-6 · souls 8-16

Any piece of its own gear: **8/128** (1 in 16); 25% of those are Uncommon.

| | Item | How many | Chance |
|---|---|---|---|
| Weapons and armor | Leather Body | 1 | 2/128 (1 in 64) |
| Weapons and armor | Leather Gloves | 1 | 2/128 (1 in 64) |
| Weapons and armor | Leather Breeches | 1 | 2/128 (1 in 64) |
| Weapons and armor | Leather Boots | 1 | 2/128 (1 in 64) |
| Main table | Bread | 1 | 15/128 (12%) |
| Main table | Cooked Meat | 1 | 8/128 (1 in 16) |
| Main table | Health Potion | 1 | 3/128 (1 in 43) |
| Main table | Coins | 5-25 | 58/128 (45%) |
| Main table | Nothing |  | 36/128 |
| Side roll | Scrap Leather | 1-2 | 60% |
| Side roll | Frayed Rope | 1 | 30% |
| Side roll | Crossbow Bolts | 3-8 | 25% |

## Bandit Archer (level 4)

`enemy_bandit_archer_ambush` · Ordinary · item level 3-6 · souls 8-16

Any piece of its own gear: **8/128** (1 in 16); 25% of those are Uncommon.

| | Item | How many | Chance |
|---|---|---|---|
| Weapons and armor | Leather Body | 1 | 2/128 (1 in 64) |
| Weapons and armor | Leather Gloves | 1 | 2/128 (1 in 64) |
| Weapons and armor | Leather Breeches | 1 | 2/128 (1 in 64) |
| Weapons and armor | Leather Boots | 1 | 2/128 (1 in 64) |
| Main table | Bread | 1 | 15/128 (12%) |
| Main table | Cooked Meat | 1 | 8/128 (1 in 16) |
| Main table | Health Potion | 1 | 3/128 (1 in 43) |
| Main table | Coins | 5-25 | 58/128 (45%) |
| Main table | Nothing |  | 36/128 |
| Side roll | Scrap Leather | 1-2 | 60% |
| Side roll | Frayed Rope | 1 | 30% |
| Side roll | Crossbow Bolts | 3-8 | 25% |

## Bandit Lookout (level 4)

`enemy_bandit_lookout` · Ordinary · item level 3-6 · souls 8-16

Any piece of its own gear: **16/128** (13%); 25% of those are Uncommon.

| | Item | How many | Chance |
|---|---|---|---|
| Weapons and armor | Steel Dagger | 1 | 3/128 (1 in 43) |
| Weapons and armor | Iron Shield | 1 | 3/128 (1 in 43) |
| Weapons and armor | Leather Hood | 1 | 2/128 (1 in 64) |
| Weapons and armor | Leather Body | 1 | 2/128 (1 in 64) |
| Weapons and armor | Leather Gloves | 1 | 2/128 (1 in 64) |
| Weapons and armor | Leather Breeches | 1 | 2/128 (1 in 64) |
| Weapons and armor | Leather Boots | 1 | 2/128 (1 in 64) |
| Main table | Bread | 1 | 15/128 (12%) |
| Main table | Cooked Meat | 1 | 8/128 (1 in 16) |
| Main table | Health Potion | 1 | 3/128 (1 in 43) |
| Main table | Coins | 5-25 | 58/128 (45%) |
| Main table | Nothing |  | 28/128 |
| Side roll | Scrap Leather | 1-2 | 60% |
| Side roll | Frayed Rope | 1 | 30% |

## Bandit (level 4)

`enemy_bandit_pick` · Ordinary · item level 3-6 · souls 8-16

Any piece of its own gear: **13/128** (10%); 25% of those are Uncommon.

| | Item | How many | Chance |
|---|---|---|---|
| Weapons and armor | Iron Mace | 1 | 3/128 (1 in 43) |
| Weapons and armor | Leather Pauldrons | 1 | 2/128 (1 in 64) |
| Weapons and armor | Leather Body | 1 | 2/128 (1 in 64) |
| Weapons and armor | Leather Gloves | 1 | 2/128 (1 in 64) |
| Weapons and armor | Leather Breeches | 1 | 2/128 (1 in 64) |
| Weapons and armor | Leather Boots | 1 | 2/128 (1 in 64) |
| Main table | Bread | 1 | 15/128 (12%) |
| Main table | Cooked Meat | 1 | 8/128 (1 in 16) |
| Main table | Health Potion | 1 | 3/128 (1 in 43) |
| Main table | Coins | 5-25 | 58/128 (45%) |
| Main table | Nothing |  | 31/128 |
| Side roll | Scrap Leather | 1-2 | 60% |
| Side roll | Frayed Rope | 1 | 30% |

## Rook the Cutthroat (level 4)

`enemy_bandit_rook` · Named · item level 4-7 · souls 60-90

Any piece of its own gear: **26/128** (20%); 30% of those are Uncommon.

| | Item | How many | Chance |
|---|---|---|---|
| Always | Coins | 60-120 | every kill |
| Weapons and armor | Iron Sword | 1 | 6/128 (1 in 21) |
| Weapons and armor | Leather Pauldrons | 1 | 4/128 (1 in 32) |
| Weapons and armor | Leather Body | 1 | 4/128 (1 in 32) |
| Weapons and armor | Leather Gloves | 1 | 4/128 (1 in 32) |
| Weapons and armor | Leather Breeches | 1 | 4/128 (1 in 32) |
| Weapons and armor | Leather Boots | 1 | 4/128 (1 in 32) |
| Main table | Health Potion | 1 | 77/128 (60%) |
| Main table | Nothing |  | 25/128 |
| Side roll | Scrap Leather | 1-2 | 60% |
| Side roll | Frayed Rope | 1 | 30% |
| Special | Harl's Black Pick (Epic) | 1 | 1 in 50 |
| Special | Iron Sword (Rare) | 1 | 20% |

## Bandit (level 4)

`enemy_bandit_sword` · Ordinary · item level 3-6 · souls 8-16

Any piece of its own gear: **16/128** (13%); 25% of those are Uncommon.

| | Item | How many | Chance |
|---|---|---|---|
| Weapons and armor | Steel Sword | 1 | 3/128 (1 in 43) |
| Weapons and armor | Round Wooden Shield | 1 | 3/128 (1 in 43) |
| Weapons and armor | Leather Pauldrons | 1 | 2/128 (1 in 64) |
| Weapons and armor | Leather Body | 1 | 2/128 (1 in 64) |
| Weapons and armor | Leather Gloves | 1 | 2/128 (1 in 64) |
| Weapons and armor | Leather Breeches | 1 | 2/128 (1 in 64) |
| Weapons and armor | Leather Boots | 1 | 2/128 (1 in 64) |
| Main table | Bread | 1 | 15/128 (12%) |
| Main table | Cooked Meat | 1 | 8/128 (1 in 16) |
| Main table | Health Potion | 1 | 3/128 (1 in 43) |
| Main table | Coins | 5-25 | 58/128 (45%) |
| Main table | Nothing |  | 28/128 |
| Side roll | Scrap Leather | 1-2 | 60% |
| Side roll | Frayed Rope | 1 | 30% |

## Dark Ages Marauder (level 4)

`enemy_marauder` · Ordinary · item level 1-4 · souls 10-20

Any piece of its own gear: **13/128** (10%); 25% of those are Uncommon.

| | Item | How many | Chance |
|---|---|---|---|
| Weapons and armor | Woodcutter's Axe | 1 | 3/128 (1 in 43) |
| Weapons and armor | Leather Pauldrons | 1 | 2/128 (1 in 64) |
| Weapons and armor | Leather Body | 1 | 2/128 (1 in 64) |
| Weapons and armor | Leather Gloves | 1 | 2/128 (1 in 64) |
| Weapons and armor | Leather Breeches | 1 | 2/128 (1 in 64) |
| Weapons and armor | Leather Boots | 1 | 2/128 (1 in 64) |
| Main table | Bread | 1 | 15/128 (12%) |
| Main table | Cooked Meat | 1 | 8/128 (1 in 16) |
| Main table | Health Potion | 1 | 3/128 (1 in 43) |
| Main table | Coins | 6-18 | 58/128 (45%) |
| Main table | Nothing |  | 31/128 |
| Side roll | Scrap Leather | 1-2 | 60% |
| Side roll | Frayed Rope | 1 | 30% |

## White Knight Crossbowman (level 4)

`enemy_wk_crossbowman` · Ordinary · item level 2-5 · souls 14-26

Any piece of its own gear: **8-10/128** (1 in 14); 25% of those are Uncommon. It comes in 5 outfits and drops only what that one wears.

| | Item | How many | Chance |
|---|---|---|---|
| Weapons and armor | Kettle Hat (1 of its 5 outfits) | 1 | 2/128 (1 in 64) |
| Weapons and armor | Chainmail Body | 1 | 2/128 (1 in 64) |
| Weapons and armor | Leather Gloves (3 of its 5 outfits) | 1 | 2/128 (1 in 64) |
| Weapons and armor | Mail Chausses | 1 | 2/128 (1 in 64) |
| Weapons and armor | Leather Boots (4 of its 5 outfits) | 1 | 2/128 (1 in 64) |
| Weapons and armor | Knight's Great Helm (1 of its 5 outfits) | 1 | 2/128 (1 in 64) |
| Weapons and armor | Knight's Spaudlers (1 of its 5 outfits) | 1 | 2/128 (1 in 64) |
| Weapons and armor | Mail Gauntlets (2 of its 5 outfits) | 1 | 2/128 (1 in 64) |
| Main table | Bandage | 1-2 | 15/128 (12%) |
| Main table | Bread | 1 | 8/128 (1 in 16) |
| Main table | Coins | 12-30 | 58/128 (45%) |
| Main table | Nothing |  | 37-39/128 |
| Side roll | Tabard Scrap | 1-2 | 60% |
| Side roll | Order Seal | 1 | 20% |
| Side roll | Crossbow Bolts | 3-8 | 25% |

## White Knight Zealot (level 4)

`enemy_zealot` · Ordinary · item level 2-5 · souls 14-26

Any piece of its own gear: **11-16/128** (11%); 25% of those are Uncommon. It comes in 17 outfits and drops only what that one wears.

| | Item | How many | Chance |
|---|---|---|---|
| Weapons and armor | Steel Sword (4 of its 17 outfits) | 1 | 3/128 (1 in 43) |
| Weapons and armor | Kite Shield (6 of its 17 outfits) | 1 | 3/128 (1 in 43) |
| Weapons and armor | Knight's Great Helm (1 of its 17 outfits) | 1 | 2/128 (1 in 64) |
| Weapons and armor | Knight's Spaudlers (7 of its 17 outfits) | 1 | 2/128 (1 in 64) |
| Weapons and armor | Chainmail Body (13 of its 17 outfits) | 1 | 2/128 (1 in 64) |
| Weapons and armor | Mail Gauntlets (11 of its 17 outfits) | 1 | 2/128 (1 in 64) |
| Weapons and armor | Mail Chausses (11 of its 17 outfits) | 1 | 2/128 (1 in 64) |
| Weapons and armor | Steel 2H Sword (2 of its 17 outfits) | 1 | 3/128 (1 in 43) |
| Weapons and armor | Knight's Breastplate (2 of its 17 outfits) | 1 | 2/128 (1 in 64) |
| Weapons and armor | Knight's Leg Plates (2 of its 17 outfits) | 1 | 2/128 (1 in 64) |
| Weapons and armor | Steel Mace (3 of its 17 outfits) | 1 | 3/128 (1 in 43) |
| Weapons and armor | Steel Shield (3 of its 17 outfits) | 1 | 3/128 (1 in 43) |
| Weapons and armor | Plate Legs (4 of its 17 outfits) | 1 | 2/128 (1 in 64) |
| Weapons and armor | Iron Shield (2 of its 17 outfits) | 1 | 3/128 (1 in 43) |
| Weapons and armor | Platebody (2 of its 17 outfits) | 1 | 2/128 (1 in 64) |
| Weapons and armor | Iron 2H Sword (1 of its 17 outfits) | 1 | 3/128 (1 in 43) |
| Weapons and armor | Leather Gloves (6 of its 17 outfits) | 1 | 2/128 (1 in 64) |
| Weapons and armor | Leather Boots (10 of its 17 outfits) | 1 | 2/128 (1 in 64) |
| Weapons and armor | Iron Sword (2 of its 17 outfits) | 1 | 3/128 (1 in 43) |
| Weapons and armor | Woodcutter's Axe (2 of its 17 outfits) | 1 | 3/128 (1 in 43) |
| Weapons and armor | Round Wooden Shield (3 of its 17 outfits) | 1 | 3/128 (1 in 43) |
| Weapons and armor | Iron Mace (3 of its 17 outfits) | 1 | 3/128 (1 in 43) |
| Weapons and armor | Kettle Hat (2 of its 17 outfits) | 1 | 2/128 (1 in 64) |
| Main table | Bandage | 1-2 | 15/128 (12%) |
| Main table | Bread | 1 | 8/128 (1 in 16) |
| Main table | Coins | 12-30 | 58/128 (45%) |
| Main table | Nothing |  | 31-36/128 |
| Side roll | Tabard Scrap | 1-2 | 60% |
| Side roll | Order Seal | 1 | 20% |

## Candle Acolyte (level 5)

`enemy_acolyte` · Ordinary · item level 5-8 · souls 15-30

Any piece of its own gear: **5/128** (1 in 26); 25% of those are Uncommon.

| | Item | How many | Chance |
|---|---|---|---|
| Weapons and armor | Rusty Sword | 1 | 3/128 (1 in 43) |
| Weapons and armor | Leather Boots | 1 | 2/128 (1 in 64) |
| Main table | Health Potion | 1 | 10/128 (1 in 13) |
| Main table | Antidote | 1 | 8/128 (1 in 16) |
| Main table | Coins | 6-16 | 58/128 (45%) |
| Main table | Nothing |  | 47/128 |
| Side roll | Candle Stub | 1-3 | 60% |
| Side roll | Ash Salts | 1 | 30% |

## Bandit Captain (level 6)

`enemy_bandit_captain` · Named · item level 3-6 · souls 40-70

Any piece of its own gear: **28/128** (22%); 30% of those are Uncommon.

| | Item | How many | Chance |
|---|---|---|---|
| Always | Coins | 30-75 | every kill |
| Weapons and armor | Steel Sword | 1 | 6/128 (1 in 21) |
| Weapons and armor | Iron Shield | 1 | 6/128 (1 in 21) |
| Weapons and armor | Leather Body | 1 | 4/128 (1 in 32) |
| Weapons and armor | Leather Gloves | 1 | 4/128 (1 in 32) |
| Weapons and armor | Leather Breeches | 1 | 4/128 (1 in 32) |
| Weapons and armor | Leather Boots | 1 | 4/128 (1 in 32) |
| Main table | Health Potion | 1 | 51/128 (40%) |
| Main table | Cooked Meat | 1 | 32/128 (25%) |
| Main table | Nothing |  | 17/128 |
| Side roll | Scrap Leather | 1-2 | 60% |
| Side roll | Frayed Rope | 1 | 30% |
| Special | Harl's Black Pick (Epic) | 1 | 1 in 200 |

## Harl the Delver (level 6)

`enemy_harl` · Boss · item level 3-6 · souls 250-350

Any piece of its own gear: **24/128** (19%); 35% of those are Uncommon.

| | Item | How many | Chance |
|---|---|---|---|
| Always | Coins | 100-200 | every kill |
| Always | Health Potion | 2 | every kill |
| Weapons and armor | Leather Pauldrons | 1 | 8/128 (1 in 16) |
| Weapons and armor | Chainmail Body | 1 | 8/128 (1 in 16) |
| Weapons and armor | Leather Boots | 1 | 8/128 (1 in 16) |
| Main table | Nothing |  | 104/128 |
| Special | Steel Pickaxe (Uncommon) | 1 | 1 in 20 |
| Special | Steel Sword (Uncommon) | 1 | 1 in 30 |
| Special | Blackstone Amulet (Rare) | 1 | 1 in 100 |
| Special | Harl's Black Pick (Epic) | 1 | 1 in 128 |

## Hobb the Unhanged (level 6)

`enemy_hobb` · Named · item level 6-8 · souls 120-200

Any piece of its own gear: **26/128** (20%); 30% of those are Uncommon.

| | Item | How many | Chance |
|---|---|---|---|
| Always | Coins | 80-140 | every kill |
| Always | Frayed Rope | 1 | every kill |
| Always | Hobb's Noose (Legendary) | 1 | every kill |
| Weapons and armor | Woodcutter's Axe | 1 | 6/128 (1 in 21) |
| Weapons and armor | Leather Pauldrons | 1 | 4/128 (1 in 32) |
| Weapons and armor | Leather Body | 1 | 4/128 (1 in 32) |
| Weapons and armor | Leather Gloves | 1 | 4/128 (1 in 32) |
| Weapons and armor | Leather Breeches | 1 | 4/128 (1 in 32) |
| Weapons and armor | Leather Boots | 1 | 4/128 (1 in 32) |
| Main table | Bread | 1 | 15/128 (12%) |
| Main table | Cooked Meat | 1 | 8/128 (1 in 16) |
| Main table | Health Potion | 1 | 3/128 (1 in 43) |
| Main table | Nothing |  | 76/128 |
| Side roll | Scrap Leather | 1-2 | 60% |
| Side roll | Frayed Rope | 1 | 30% |
| Special | Woodcutter's Axe (Rare) | 1 | 20% |

## The Watcher (level 6)

`enemy_watcher` · Named · item level 8-16 · souls 400-650

Any piece of its own gear: **18/128** (14%); 30% of those are Uncommon.

| | Item | How many | Chance |
|---|---|---|---|
| Always | Coins | 150-300 | every kill |
| Weapons and armor | Sootsteel Shortsword | 1 | 6/128 (1 in 21) |
| Weapons and armor | Leather Body | 1 | 4/128 (1 in 32) |
| Weapons and armor | Leather Gloves | 1 | 4/128 (1 in 32) |
| Weapons and armor | Leather Boots | 1 | 4/128 (1 in 32) |
| Main table | Bandage | 1-2 | 15/128 (12%) |
| Main table | Bread | 1 | 8/128 (1 in 16) |
| Main table | Nothing |  | 87/128 |
| Side roll | Wolf Pelt | 1-2 | 60% |
| Side roll | Order Seal | 1 | 20% |
| Side roll | Scrap Leather | 1 | 30% |
| Special | Hunting Bow (Uncommon) | 1 | 20% |
| Special | Sootsteel Dagger (Rare) | 1 | 30% |
| Special | Sootsteel Hooked Knife (Rare) | 1 | 30% |

## White Knight Acolyte (level 7)

`enemy_wk_acolyte` · Ordinary · item level 5-9 · souls 28-50

Any piece of its own gear: **7/128** (1 in 18); 25% of those are Uncommon.

| | Item | How many | Chance |
|---|---|---|---|
| Weapons and armor | Wooden Staff | 1 | 3/128 (1 in 43) |
| Weapons and armor | Leather Hood | 1 | 2/128 (1 in 64) |
| Weapons and armor | Leather Boots | 1 | 2/128 (1 in 64) |
| Main table | Health Potion | 1 | 10/128 (1 in 13) |
| Main table | Antidote | 1 | 8/128 (1 in 16) |
| Main table | Coins | 18-40 | 58/128 (45%) |
| Main table | Nothing |  | 45/128 |
| Side roll | Candle Stub | 1-3 | 60% |
| Side roll | Ash Salts | 1 | 30% |
| Side roll | Tabard Scrap | 1 | 25% |

## Bell-ringer (level 7)

`enemy_wk_bellringer` · Ordinary · item level 5-9 · souls 28-50

Any piece of its own gear: **11/128** (1 in 12); 25% of those are Uncommon.

| | Item | How many | Chance |
|---|---|---|---|
| Weapons and armor | Iron Mace | 1 | 3/128 (1 in 43) |
| Weapons and armor | Leather Hood | 1 | 2/128 (1 in 64) |
| Weapons and armor | Leather Gloves | 1 | 2/128 (1 in 64) |
| Weapons and armor | Leather Breeches | 1 | 2/128 (1 in 64) |
| Weapons and armor | Leather Boots | 1 | 2/128 (1 in 64) |
| Main table | Bandage | 1-2 | 15/128 (12%) |
| Main table | Bread | 1 | 8/128 (1 in 16) |
| Main table | Coins | 18-40 | 58/128 (45%) |
| Main table | Nothing |  | 36/128 |
| Side roll | Tabard Scrap | 1-2 | 60% |
| Side roll | Order Seal | 1 | 20% |

## White Knight Recruit (level 7)

`enemy_wk_recruit` · Ordinary · item level 5-9 · souls 28-50

Any piece of its own gear: **11-13/128** (1 in 11); 25% of those are Uncommon. It comes in 4 outfits and drops only what that one wears.

| | Item | How many | Chance |
|---|---|---|---|
| Weapons and armor | Iron Sword (2 of its 4 outfits) | 1 | 3/128 (1 in 43) |
| Weapons and armor | Leather Hood (1 of its 4 outfits) | 1 | 2/128 (1 in 64) |
| Weapons and armor | Leather Gloves | 1 | 2/128 (1 in 64) |
| Weapons and armor | Leather Breeches (2 of its 4 outfits) | 1 | 2/128 (1 in 64) |
| Weapons and armor | Leather Boots | 1 | 2/128 (1 in 64) |
| Weapons and armor | Woodcutter's Axe (1 of its 4 outfits) | 1 | 3/128 (1 in 43) |
| Weapons and armor | Kettle Hat (2 of its 4 outfits) | 1 | 2/128 (1 in 64) |
| Weapons and armor | Iron Mace (1 of its 4 outfits) | 1 | 3/128 (1 in 43) |
| Weapons and armor | Chainmail Body (2 of its 4 outfits) | 1 | 2/128 (1 in 64) |
| Weapons and armor | Mail Chausses (2 of its 4 outfits) | 1 | 2/128 (1 in 64) |
| Main table | Bandage | 1-2 | 15/128 (12%) |
| Main table | Bread | 1 | 8/128 (1 in 16) |
| Main table | Coins | 18-40 | 58/128 (45%) |
| Main table | Nothing |  | 34-36/128 |
| Side roll | Tabard Scrap | 1-2 | 60% |
| Side roll | Order Seal | 1 | 20% |

## Bleacher (level 8)

`enemy_bleacher` · Ordinary · item level 5-9 · souls 28-50

Any piece of its own gear: **11/128** (1 in 12); 25% of those are Uncommon.

| | Item | How many | Chance |
|---|---|---|---|
| Weapons and armor | Bronze Mace | 1 | 3/128 (1 in 43) |
| Weapons and armor | Leather Hood | 1 | 2/128 (1 in 64) |
| Weapons and armor | Leather Body | 1 | 2/128 (1 in 64) |
| Weapons and armor | Leather Breeches | 1 | 2/128 (1 in 64) |
| Weapons and armor | Leather Boots | 1 | 2/128 (1 in 64) |
| Main table | Bandage | 1-2 | 15/128 (12%) |
| Main table | Bread | 1 | 8/128 (1 in 16) |
| Main table | Coins | 18-40 | 58/128 (45%) |
| Main table | Nothing |  | 36/128 |
| Side roll | Lye Cake | 1-2 | 60% |
| Side roll | Scrap Leather | 1 | 25% |

## Brother Tallow, the Candle-Saint (level 8)

`enemy_tallow` · Boss · item level 10-12 · souls 600-800

Any piece of its own gear: **20/128** (16%); 35% of those are Uncommon.

| | Item | How many | Chance |
|---|---|---|---|
| Always | Coins | 300-450 | every kill |
| Weapons and armor | Flanged Mace | 1 | 12/128 (1 in 11) |
| Weapons and armor | Leather Boots | 1 | 8/128 (1 in 16) |
| Main table | Health Potion | 1 | 10/128 (1 in 13) |
| Main table | Antidote | 1 | 8/128 (1 in 16) |
| Main table | Nothing |  | 90/128 |
| Side roll | Candle Stub | 1-3 | 60% |
| Side roll | Ash Salts | 1 | 30% |
| Special | Flanged Mace (Rare) | 1 | 50% |

## Highcrown War Dog (level 8)

`enemy_war_dog` · Animal · item level 5-9 · souls 28-50

| | Item | How many | Chance |
|---|---|---|---|
| Side roll | Coarse Hide | 1 | 55% |
| Side roll | Fang | 1-2 | 45% |
| Side roll | Claw | 1-2 | 35% |
| Side roll | Raw Meat | 1 | 60% |

## Cleanser (level 8)

`enemy_wk_cleanser` · Ordinary · item level 5-9 · souls 28-50

Any piece of its own gear: **11-13/128** (1 in 11); 25% of those are Uncommon. It comes in 5 outfits and drops only what that one wears.

| | Item | How many | Chance |
|---|---|---|---|
| Weapons and armor | Steel Sword (1 of its 5 outfits) | 1 | 3/128 (1 in 43) |
| Weapons and armor | Knight's Great Helm (1 of its 5 outfits) | 1 | 2/128 (1 in 64) |
| Weapons and armor | Knight's Spaudlers (2 of its 5 outfits) | 1 | 2/128 (1 in 64) |
| Weapons and armor | Chainmail Body | 1 | 2/128 (1 in 64) |
| Weapons and armor | Mail Gauntlets (4 of its 5 outfits) | 1 | 2/128 (1 in 64) |
| Weapons and armor | Mail Chausses (4 of its 5 outfits) | 1 | 2/128 (1 in 64) |
| Weapons and armor | Iron Sword (1 of its 5 outfits) | 1 | 3/128 (1 in 43) |
| Weapons and armor | Leather Gloves (1 of its 5 outfits) | 1 | 2/128 (1 in 64) |
| Weapons and armor | Leather Boots (3 of its 5 outfits) | 1 | 2/128 (1 in 64) |
| Weapons and armor | Iron Mace (2 of its 5 outfits) | 1 | 3/128 (1 in 43) |
| Weapons and armor | Steel Mace (1 of its 5 outfits) | 1 | 3/128 (1 in 43) |
| Weapons and armor | Plate Legs (1 of its 5 outfits) | 1 | 2/128 (1 in 64) |
| Main table | Bandage | 1-2 | 15/128 (12%) |
| Main table | Bread | 1 | 8/128 (1 in 16) |
| Main table | Coins | 18-40 | 58/128 (45%) |
| Main table | Nothing |  | 34-36/128 |
| Side roll | Tabard Scrap | 1-2 | 60% |
| Side roll | Order Seal | 1 | 20% |
| Side roll | Candle Stub | 1-2 | 30% |

## Sir Odo Vane, Warden of the Gate (level 10)

`enemy_hc_odo_vane` · Boss · item level 10-16 · souls 400-650

Any piece of its own gear: **40/128** (31%); 35% of those are Uncommon.

| | Item | How many | Chance |
|---|---|---|---|
| Always | Coins | 150-300 | every kill |
| Always | Order Seal | 1-2 | every kill |
| Weapons and armor | Knight's Great Helm | 1 | 8/128 (1 in 16) |
| Weapons and armor | Knight's Spaudlers | 1 | 8/128 (1 in 16) |
| Weapons and armor | Chainmail Body | 1 | 8/128 (1 in 16) |
| Weapons and armor | Mail Gauntlets | 1 | 8/128 (1 in 16) |
| Weapons and armor | Mail Chausses | 1 | 8/128 (1 in 16) |
| Main table | Bandage | 1-2 | 15/128 (12%) |
| Main table | Bread | 1 | 8/128 (1 in 16) |
| Main table | Nothing |  | 65/128 |
| Side roll | Tabard Scrap | 1-2 | 60% |
| Side roll | Order Seal | 1 | 20% |
| Special | Odo Vane's Gatebar (Legendary) | 1 | 10% |
| Special | Chainmail Body (Rare) | 1 | 50% |

## The Hollow Templar (level 11)

`enemy_hc_vigil_knight` · Boss · item level 10-16 · souls 400-650

Any piece of its own gear: **52/128** (41%); 35% of those are Uncommon.

| | Item | How many | Chance |
|---|---|---|---|
| Always | Coins | 150-300 | every kill |
| Always | Order Seal | 1-2 | every kill |
| Weapons and armor | Steel 2H Sword | 1 | 12/128 (1 in 11) |
| Weapons and armor | Knight's Great Helm | 1 | 8/128 (1 in 16) |
| Weapons and armor | Knight's Spaudlers | 1 | 8/128 (1 in 16) |
| Weapons and armor | Chainmail Body | 1 | 8/128 (1 in 16) |
| Weapons and armor | Mail Gauntlets | 1 | 8/128 (1 in 16) |
| Weapons and armor | Mail Chausses | 1 | 8/128 (1 in 16) |
| Main table | Bandage | 1-2 | 15/128 (12%) |
| Main table | Bread | 1 | 8/128 (1 in 16) |
| Main table | Nothing |  | 53/128 |
| Side roll | Tabard Scrap | 1-2 | 60% |
| Side roll | Order Seal | 1 | 20% |
| Special | Steel 2H Sword (Rare) | 1 | 50% |
| Special | Knight's Breastplate (Uncommon) | 1 | 25% |
| Special | Knight's Leg Plates (Uncommon) | 1 | 25% |

## Sir Gaspard, Twice-Buried (level 11)

`enemy_sir_gaspard` · Named · item level 10-16 · souls 400-650

Any piece of its own gear: **26/128** (20%); 30% of those are Uncommon.

| | Item | How many | Chance |
|---|---|---|---|
| Always | Coins | 150-300 | every kill |
| Weapons and armor | Iron 2H Sword | 1 | 6/128 (1 in 21) |
| Weapons and armor | Knight's Great Helm | 1 | 4/128 (1 in 32) |
| Weapons and armor | Knight's Spaudlers | 1 | 4/128 (1 in 32) |
| Weapons and armor | Chainmail Body | 1 | 4/128 (1 in 32) |
| Weapons and armor | Mail Gauntlets | 1 | 4/128 (1 in 32) |
| Weapons and armor | Mail Chausses | 1 | 4/128 (1 in 32) |
| Main table | Bandage | 1-2 | 15/128 (12%) |
| Main table | Bread | 1 | 8/128 (1 in 16) |
| Main table | Nothing |  | 79/128 |
| Side roll | Tabard Scrap | 1-2 | 60% |
| Side roll | Order Seal | 1 | 20% |
| Side roll | Order Seal | 1 | 60% |
| Special | Iron 2H Sword (Rare) | 1 | 20% |
| Special | Knight's Leg Plates (Uncommon) | 1 | 10% |

## Executioner (level 11)

`enemy_wk_executioner` · Named · item level 10-16 · souls 400-650

Any piece of its own gear: **26/128** (20%); 30% of those are Uncommon.

| | Item | How many | Chance |
|---|---|---|---|
| Always | Coins | 150-300 | every kill |
| Weapons and armor | Steel 2H Sword | 1 | 6/128 (1 in 21) |
| Weapons and armor | Leather Hood | 1 | 4/128 (1 in 32) |
| Weapons and armor | Chainmail Body | 1 | 4/128 (1 in 32) |
| Weapons and armor | Leather Gloves | 1 | 4/128 (1 in 32) |
| Weapons and armor | Leather Breeches | 1 | 4/128 (1 in 32) |
| Weapons and armor | Leather Boots | 1 | 4/128 (1 in 32) |
| Main table | Bandage | 1-2 | 15/128 (12%) |
| Main table | Bread | 1 | 8/128 (1 in 16) |
| Main table | Nothing |  | 79/128 |
| Side roll | Tabard Scrap | 1-2 | 60% |
| Side roll | Order Seal | 1 | 20% |
| Special | Steel 2H Sword (Rare) | 1 | 20% |

## The Inquisitor (level 11)

`enemy_wk_inquisitor` · Named · item level 10-16 · souls 400-650

Any piece of its own gear: **18/128** (14%); 30% of those are Uncommon.

| | Item | How many | Chance |
|---|---|---|---|
| Always | Coins | 150-300 | every kill |
| Weapons and armor | Mystic Staff | 1 | 6/128 (1 in 21) |
| Weapons and armor | Leather Hood | 1 | 4/128 (1 in 32) |
| Weapons and armor | Leather Gloves | 1 | 4/128 (1 in 32) |
| Weapons and armor | Leather Boots | 1 | 4/128 (1 in 32) |
| Main table | Health Potion | 1 | 10/128 (1 in 13) |
| Main table | Antidote | 1 | 8/128 (1 in 16) |
| Main table | Nothing |  | 92/128 |
| Side roll | Candle Stub | 1-3 | 60% |
| Side roll | Ash Salts | 1 | 30% |
| Side roll | Order Seal | 1 | 40% |
| Special | Mystic Staff (Rare) | 1 | 20% |

## Knight Sergeant (level 11)

`enemy_wk_sergeant` · Named · item level 10-16 · souls 400-650

Any piece of its own gear: **32/128** (25%); 30% of those are Uncommon.

| | Item | How many | Chance |
|---|---|---|---|
| Always | Coins | 150-300 | every kill |
| Weapons and armor | Steel Sword | 1 | 6/128 (1 in 21) |
| Weapons and armor | Kite Shield | 1 | 6/128 (1 in 21) |
| Weapons and armor | Knight's Great Helm | 1 | 4/128 (1 in 32) |
| Weapons and armor | Knight's Spaudlers | 1 | 4/128 (1 in 32) |
| Weapons and armor | Chainmail Body | 1 | 4/128 (1 in 32) |
| Weapons and armor | Mail Gauntlets | 1 | 4/128 (1 in 32) |
| Weapons and armor | Mail Chausses | 1 | 4/128 (1 in 32) |
| Main table | Bandage | 1-2 | 15/128 (12%) |
| Main table | Bread | 1 | 8/128 (1 in 16) |
| Main table | Nothing |  | 73/128 |
| Side roll | Tabard Scrap | 1-2 | 60% |
| Side roll | Order Seal | 1 | 20% |
| Side roll | Order Seal | 1 | 50% |
| Special | Steel Sword (Rare) | 1 | 20% |

## Dark Ages Raider (level 12)

`enemy_da_raider` · Ordinary · item level 9-14 · souls 45-80

Any piece of its own gear: **16/128** (13%); 25% of those are Uncommon.

| | Item | How many | Chance |
|---|---|---|---|
| Weapons and armor | Woodcutter's Axe | 1 | 3/128 (1 in 43) |
| Weapons and armor | Iron Shield | 1 | 3/128 (1 in 43) |
| Weapons and armor | Leather Pauldrons | 1 | 2/128 (1 in 64) |
| Weapons and armor | Leather Body | 1 | 2/128 (1 in 64) |
| Weapons and armor | Leather Gloves | 1 | 2/128 (1 in 64) |
| Weapons and armor | Leather Breeches | 1 | 2/128 (1 in 64) |
| Weapons and armor | Leather Boots | 1 | 2/128 (1 in 64) |
| Main table | Cooked Meat | 1 | 15/128 (12%) |
| Main table | Health Potion | 1 | 4/128 (1 in 32) |
| Main table | Coins | 26-55 | 58/128 (45%) |
| Main table | Nothing |  | 35/128 |
| Side roll | Black Iron Scrap | 1-2 | 55% |
| Side roll | Scrap Leather | 1 | 30% |

## Dark Ages Shaman (level 12)

`enemy_da_shaman` · Ordinary · item level 9-14 · souls 45-80

Any piece of its own gear: **7/128** (1 in 18); 25% of those are Uncommon.

| | Item | How many | Chance |
|---|---|---|---|
| Weapons and armor | Wooden Staff | 1 | 3/128 (1 in 43) |
| Weapons and armor | Leather Hood | 1 | 2/128 (1 in 64) |
| Weapons and armor | Leather Boots | 1 | 2/128 (1 in 64) |
| Main table | Cooked Meat | 1 | 15/128 (12%) |
| Main table | Health Potion | 1 | 4/128 (1 in 32) |
| Main table | Coins | 26-55 | 58/128 (45%) |
| Main table | Nothing |  | 44/128 |
| Side roll | Bone Fetish | 1 | 50% |
| Side roll | Ash Salts | 1 | 30% |

## Drowned (level 12)

`enemy_drowned` · Ordinary · item level 9-14 · souls 45-80

Any piece of its own gear: **3/128** (1 in 43); 25% of those are Uncommon.

| | Item | How many | Chance |
|---|---|---|---|
| Weapons and armor | Iron Dagger | 1 | 3/128 (1 in 43) |
| Main table | Antidote | 1 | 15/128 (12%) |
| Main table | Coins | 26-55 | 26/128 (20%) |
| Main table | Nothing |  | 84/128 |
| Side roll | Bog Moss | 1-3 | 65% |

## High Commander Aldous Grey (level 12)

`enemy_hc_aldous_grey` · Boss · item level 10-16 · souls 400-650

Any piece of its own gear: **52/128** (41%); 35% of those are Uncommon.

| | Item | How many | Chance |
|---|---|---|---|
| Always | Coins | 150-300 | every kill |
| Always | Order Seal | 1-2 | every kill |
| Weapons and armor | Steel 2H Sword | 1 | 12/128 (1 in 11) |
| Weapons and armor | Knight's Great Helm | 1 | 8/128 (1 in 16) |
| Weapons and armor | Knight's Spaudlers | 1 | 8/128 (1 in 16) |
| Weapons and armor | Chainmail Body | 1 | 8/128 (1 in 16) |
| Weapons and armor | Mail Gauntlets | 1 | 8/128 (1 in 16) |
| Weapons and armor | Mail Chausses | 1 | 8/128 (1 in 16) |
| Main table | Bandage | 1-2 | 15/128 (12%) |
| Main table | Bread | 1 | 8/128 (1 in 16) |
| Main table | Nothing |  | 53/128 |
| Side roll | Tabard Scrap | 1-2 | 60% |
| Side roll | Order Seal | 1 | 20% |
| Special | Steel 2H Sword (Rare) | 1 | 50% |
| Special | Chainmail Body (Rare) | 1 | 25% |
| Special | Knight's Leg Plates (Uncommon) | 1 | 25% |

## Templar Champion (level 12)

`enemy_wk_templar` · Named · item level 10-16 · souls 400-650

Any piece of its own gear: **26/128** (20%); 30% of those are Uncommon.

| | Item | How many | Chance |
|---|---|---|---|
| Always | Coins | 150-300 | every kill |
| Weapons and armor | Steel 2H Sword | 1 | 6/128 (1 in 21) |
| Weapons and armor | Knight's Great Helm | 1 | 4/128 (1 in 32) |
| Weapons and armor | Knight's Spaudlers | 1 | 4/128 (1 in 32) |
| Weapons and armor | Chainmail Body | 1 | 4/128 (1 in 32) |
| Weapons and armor | Mail Gauntlets | 1 | 4/128 (1 in 32) |
| Weapons and armor | Mail Chausses | 1 | 4/128 (1 in 32) |
| Main table | Bandage | 1-2 | 15/128 (12%) |
| Main table | Bread | 1 | 8/128 (1 in 16) |
| Main table | Nothing |  | 79/128 |
| Side roll | Tabard Scrap | 1-2 | 60% |
| Side roll | Order Seal | 1 | 20% |
| Side roll | Order Seal | 1 | 50% |
| Special | Steel 2H Sword (Rare) | 1 | 20% |
| Special | Knight's Breastplate (Uncommon) | 1 | 10% |

## Mire Hound (level 13)

`enemy_mire_hound` · Animal · item level 9-14 · souls 45-80

| | Item | How many | Chance |
|---|---|---|---|
| Side roll | Wolf Pelt | 1 | 55% |
| Side roll | Fang | 1-2 | 45% |
| Side roll | Claw | 1-2 | 35% |
| Side roll | Raw Meat | 1 | 60% |
| Side roll | Bog Moss | 1 | 30% |

## Mire Witch (level 13)

`enemy_mire_witch` · Ordinary · item level 9-14 · souls 45-80

Any piece of its own gear: **7/128** (1 in 18); 25% of those are Uncommon.

| | Item | How many | Chance |
|---|---|---|---|
| Weapons and armor | Wooden Staff | 1 | 3/128 (1 in 43) |
| Weapons and armor | Leather Hood | 1 | 2/128 (1 in 64) |
| Weapons and armor | Leather Boots | 1 | 2/128 (1 in 64) |
| Main table | Antidote | 1 | 15/128 (12%) |
| Main table | Coins | 26-55 | 58/128 (45%) |
| Main table | Nothing |  | 48/128 |
| Side roll | Bog Moss | 1-3 | 65% |
| Side roll | Ash Salts | 1 | 35% |

## Bog Brute (level 14)

`enemy_bog_brute` · Ordinary · item level 11-16 · souls 160-260

Any piece of its own gear: **11/128** (1 in 12); 25% of those are Uncommon.

| | Item | How many | Chance |
|---|---|---|---|
| Weapons and armor | Steel Mace | 1 | 3/128 (1 in 43) |
| Weapons and armor | Leather Pauldrons | 1 | 2/128 (1 in 64) |
| Weapons and armor | Leather Body | 1 | 2/128 (1 in 64) |
| Weapons and armor | Leather Breeches | 1 | 2/128 (1 in 64) |
| Weapons and armor | Leather Boots | 1 | 2/128 (1 in 64) |
| Main table | Antidote | 1 | 15/128 (12%) |
| Main table | Coins | 80-160 | 58/128 (45%) |
| Main table | Nothing |  | 44/128 |
| Side roll | Bog Moss | 1-3 | 65% |
| Side roll | Scrap Leather | 1 | 30% |

## The Berserker (level 14)

`enemy_da_berserker` · Named · item level 10-16 · souls 400-650

Any piece of its own gear: **18/128** (14%); 30% of those are Uncommon.

| | Item | How many | Chance |
|---|---|---|---|
| Always | Coins | 150-300 | every kill |
| Weapons and armor | Woodcutter's Axe | 1 | 6/128 (1 in 21) |
| Weapons and armor | Leather Pauldrons | 1 | 4/128 (1 in 32) |
| Weapons and armor | Leather Breeches | 1 | 4/128 (1 in 32) |
| Weapons and armor | Leather Boots | 1 | 4/128 (1 in 32) |
| Main table | Cooked Meat | 1 | 15/128 (12%) |
| Main table | Health Potion | 1 | 4/128 (1 in 32) |
| Main table | Nothing |  | 91/128 |
| Side roll | Black Iron Scrap | 1-2 | 55% |
| Side roll | Scrap Leather | 1 | 30% |
| Side roll | Fang | 1-2 | 40% |
| Special | Woodcutter's Axe (Rare) | 1 | 20% |

## The Blackguard (level 14)

`enemy_da_blackguard` · Named · item level 10-16 · souls 400-650

Any piece of its own gear: **28/128** (22%); 30% of those are Uncommon.

| | Item | How many | Chance |
|---|---|---|---|
| Always | Coins | 150-300 | every kill |
| Weapons and armor | Steel Sword | 1 | 6/128 (1 in 21) |
| Weapons and armor | Iron Shield | 1 | 6/128 (1 in 21) |
| Weapons and armor | Leather Body | 1 | 4/128 (1 in 32) |
| Weapons and armor | Leather Gloves | 1 | 4/128 (1 in 32) |
| Weapons and armor | Leather Breeches | 1 | 4/128 (1 in 32) |
| Weapons and armor | Leather Boots | 1 | 4/128 (1 in 32) |
| Main table | Cooked Meat | 1 | 15/128 (12%) |
| Main table | Health Potion | 1 | 4/128 (1 in 32) |
| Main table | Nothing |  | 81/128 |
| Side roll | Black Iron Scrap | 1-2 | 55% |
| Side roll | Scrap Leather | 1 | 30% |
| Special | Steel Sword (Rare) | 1 | 20% |

## The Blood Cultist (level 14)

`enemy_da_blood_cultist` · Named · item level 10-16 · souls 400-650

Any piece of its own gear: **14/128** (11%); 30% of those are Uncommon.

| | Item | How many | Chance |
|---|---|---|---|
| Always | Coins | 150-300 | every kill |
| Weapons and armor | Mystic Staff | 1 | 6/128 (1 in 21) |
| Weapons and armor | Leather Hood | 1 | 4/128 (1 in 32) |
| Weapons and armor | Leather Boots | 1 | 4/128 (1 in 32) |
| Main table | Cooked Meat | 1 | 15/128 (12%) |
| Main table | Health Potion | 1 | 4/128 (1 in 32) |
| Main table | Nothing |  | 95/128 |
| Side roll | Bone Fetish | 1-2 | 60% |
| Side roll | Ash Salts | 1 | 40% |
| Special | Mystic Staff (Rare) | 1 | 20% |

## The Plague Brute (level 14)

`enemy_da_plague_brute` · Named · item level 10-16 · souls 400-650

Any piece of its own gear: **22/128** (17%); 30% of those are Uncommon.

| | Item | How many | Chance |
|---|---|---|---|
| Always | Coins | 150-300 | every kill |
| Weapons and armor | Steel Mace | 1 | 6/128 (1 in 21) |
| Weapons and armor | Leather Pauldrons | 1 | 4/128 (1 in 32) |
| Weapons and armor | Leather Body | 1 | 4/128 (1 in 32) |
| Weapons and armor | Leather Breeches | 1 | 4/128 (1 in 32) |
| Weapons and armor | Leather Boots | 1 | 4/128 (1 in 32) |
| Main table | Cooked Meat | 1 | 15/128 (12%) |
| Main table | Health Potion | 1 | 4/128 (1 in 32) |
| Main table | Antidote | 1 | 38/128 (30%) |
| Main table | Nothing |  | 49/128 |
| Side roll | Black Iron Scrap | 1-2 | 55% |
| Side roll | Scrap Leather | 1 | 30% |
| Special | Steel Mace (Rare) | 1 | 20% |

## Lord Censor Aubrecht (level 14)

`enemy_hc_aubrecht` · Boss · item level 10-16 · souls 400-650

Any piece of its own gear: **64/128** (50%); 35% of those are Uncommon.

| | Item | How many | Chance |
|---|---|---|---|
| Always | Coins | 150-300 | every kill |
| Always | Order Seal | 1-2 | every kill |
| Weapons and armor | Steel Sword | 1 | 12/128 (1 in 11) |
| Weapons and armor | Kite Shield | 1 | 12/128 (1 in 11) |
| Weapons and armor | Knight's Great Helm | 1 | 8/128 (1 in 16) |
| Weapons and armor | Knight's Spaudlers | 1 | 8/128 (1 in 16) |
| Weapons and armor | Chainmail Body | 1 | 8/128 (1 in 16) |
| Weapons and armor | Mail Gauntlets | 1 | 8/128 (1 in 16) |
| Weapons and armor | Mail Chausses | 1 | 8/128 (1 in 16) |
| Main table | Bandage | 1-2 | 15/128 (12%) |
| Main table | Bread | 1 | 8/128 (1 in 16) |
| Main table | Nothing |  | 41/128 |
| Side roll | Tabard Scrap | 1-2 | 60% |
| Side roll | Order Seal | 1 | 20% |
| Special | Steel Sword (Rare) | 1 | 50% |
| Special | Kite Shield (Rare) | 1 | 25% |
| Special | Knight's Breastplate (Uncommon) | 1 | 25% |

## The Bog Lantern (level 15)

`enemy_bog_lantern` · Named · item level 10-16 · souls 400-650

Any piece of its own gear: **18/128** (14%); 30% of those are Uncommon.

| | Item | How many | Chance |
|---|---|---|---|
| Always | Coins | 150-300 | every kill |
| Weapons and armor | Mystic Staff | 1 | 6/128 (1 in 21) |
| Weapons and armor | Leather Hood | 1 | 4/128 (1 in 32) |
| Weapons and armor | Leather Gloves | 1 | 4/128 (1 in 32) |
| Weapons and armor | Leather Boots | 1 | 4/128 (1 in 32) |
| Main table | Antidote | 1 | 15/128 (12%) |
| Main table | Nothing |  | 95/128 |
| Side roll | Bog Moss | 1-3 | 65% |
| Side roll | Candle Stub | 2-4 | 80% |
| Special | Mystic Staff (Rare) | 1 | 20% |

## Drowned (level 16)

`enemy_vale_drowned` · Ordinary · item level 13-18 · souls 60-105

Any piece of its own gear: **3/128** (1 in 43); 25% of those are Uncommon.

| | Item | How many | Chance |
|---|---|---|---|
| Weapons and armor | Iron Dagger | 1 | 3/128 (1 in 43) |
| Main table | Antidote | 1 | 15/128 (12%) |
| Main table | Coins | 32-68 | 26/128 (20%) |
| Main table | Nothing |  | 84/128 |
| Side roll | Bog Moss | 1-3 | 65% |

## Dark Ages Raider (level 16)

`enemy_vale_raider` · Ordinary · item level 13-18 · souls 60-105

Any piece of its own gear: **16/128** (13%); 25% of those are Uncommon.

| | Item | How many | Chance |
|---|---|---|---|
| Weapons and armor | Woodcutter's Axe | 1 | 3/128 (1 in 43) |
| Weapons and armor | Iron Shield | 1 | 3/128 (1 in 43) |
| Weapons and armor | Leather Pauldrons | 1 | 2/128 (1 in 64) |
| Weapons and armor | Leather Body | 1 | 2/128 (1 in 64) |
| Weapons and armor | Leather Gloves | 1 | 2/128 (1 in 64) |
| Weapons and armor | Leather Breeches | 1 | 2/128 (1 in 64) |
| Weapons and armor | Leather Boots | 1 | 2/128 (1 in 64) |
| Main table | Cooked Meat | 1 | 15/128 (12%) |
| Main table | Health Potion | 1 | 4/128 (1 in 32) |
| Main table | Coins | 32-68 | 58/128 (45%) |
| Main table | Nothing |  | 35/128 |
| Side roll | Black Iron Scrap | 1-2 | 55% |
| Side roll | Scrap Leather | 1 | 30% |

## Bell-ringer (level 16)

`enemy_wh_bellringer` · Ordinary · item level 13-18 · souls 60-105

Any piece of its own gear: **13/128** (10%); 25% of those are Uncommon.

| | Item | How many | Chance |
|---|---|---|---|
| Weapons and armor | Iron Mace | 1 | 3/128 (1 in 43) |
| Weapons and armor | Leather Hood | 1 | 2/128 (1 in 64) |
| Weapons and armor | Leather Body | 1 | 2/128 (1 in 64) |
| Weapons and armor | Leather Gloves | 1 | 2/128 (1 in 64) |
| Weapons and armor | Leather Breeches | 1 | 2/128 (1 in 64) |
| Weapons and armor | Leather Boots | 1 | 2/128 (1 in 64) |
| Main table | Bandage | 1-2 | 15/128 (12%) |
| Main table | Bread | 1 | 8/128 (1 in 16) |
| Main table | Coins | 32-68 | 58/128 (45%) |
| Main table | Nothing |  | 34/128 |
| Side roll | Tabard Scrap | 1-2 | 60% |
| Side roll | Order Seal | 1 | 20% |

## Hunter Crossbowman (level 16)

`enemy_wh_crossbowman` · Ordinary · item level 13-18 · souls 60-105

Any piece of its own gear: **10/128** (1 in 13); 25% of those are Uncommon.

| | Item | How many | Chance |
|---|---|---|---|
| Weapons and armor | Knight's Great Helm | 1 | 2/128 (1 in 64) |
| Weapons and armor | Leather Body | 1 | 2/128 (1 in 64) |
| Weapons and armor | Mail Gauntlets | 1 | 2/128 (1 in 64) |
| Weapons and armor | Leather Breeches | 1 | 2/128 (1 in 64) |
| Weapons and armor | Leather Boots | 1 | 2/128 (1 in 64) |
| Main table | Bandage | 1-2 | 15/128 (12%) |
| Main table | Bread | 1 | 8/128 (1 in 16) |
| Main table | Coins | 32-68 | 58/128 (45%) |
| Main table | Nothing |  | 37/128 |
| Side roll | Tabard Scrap | 1-2 | 60% |
| Side roll | Order Seal | 1 | 20% |
| Side roll | Crossbow Bolts | 3-8 | 25% |

## Hound Handler (level 16)

`enemy_wh_handler` · Ordinary · item level 13-18 · souls 60-105

Any piece of its own gear: **13/128** (10%); 25% of those are Uncommon.

| | Item | How many | Chance |
|---|---|---|---|
| Weapons and armor | Iron Sword | 1 | 3/128 (1 in 43) |
| Weapons and armor | Leather Hood | 1 | 2/128 (1 in 64) |
| Weapons and armor | Leather Body | 1 | 2/128 (1 in 64) |
| Weapons and armor | Leather Gloves | 1 | 2/128 (1 in 64) |
| Weapons and armor | Leather Breeches | 1 | 2/128 (1 in 64) |
| Weapons and armor | Leather Boots | 1 | 2/128 (1 in 64) |
| Main table | Bandage | 1-2 | 15/128 (12%) |
| Main table | Bread | 1 | 8/128 (1 in 16) |
| Main table | Coins | 32-68 | 58/128 (45%) |
| Main table | Nothing |  | 34/128 |
| Side roll | Tabard Scrap | 1-2 | 60% |
| Side roll | Order Seal | 1 | 20% |
| Side roll | Raw Meat | 1 | 30% |

## Chapter Hound (level 16)

`enemy_wh_hound` · Animal · item level 13-18 · souls 60-105

| | Item | How many | Chance |
|---|---|---|---|
| Side roll | Coarse Hide | 1 | 55% |
| Side roll | Fang | 1-2 | 45% |
| Side roll | Claw | 1-2 | 35% |
| Side roll | Raw Meat | 1 | 60% |

## Witch-Hunter (level 16)

`enemy_wh_hunter` · Ordinary · item level 13-18 · souls 60-105

Any piece of its own gear: **14/128** (11%); 25% of those are Uncommon.

| | Item | How many | Chance |
|---|---|---|---|
| Weapons and armor | Steel Sword | 1 | 3/128 (1 in 43) |
| Weapons and armor | Iron Buckler | 1 | 3/128 (1 in 43) |
| Weapons and armor | Leather Body | 1 | 2/128 (1 in 64) |
| Weapons and armor | Leather Gloves | 1 | 2/128 (1 in 64) |
| Weapons and armor | Leather Breeches | 1 | 2/128 (1 in 64) |
| Weapons and armor | Leather Boots | 1 | 2/128 (1 in 64) |
| Main table | Bandage | 1-2 | 15/128 (12%) |
| Main table | Bread | 1 | 8/128 (1 in 16) |
| Main table | Coins | 32-68 | 58/128 (45%) |
| Main table | Nothing |  | 33/128 |
| Side roll | Tabard Scrap | 1-2 | 60% |
| Side roll | Order Seal | 1 | 20% |
| Side roll | Scrap Leather | 1 | 30% |

## Pyre-keeper (level 16)

`enemy_wh_pyre_keeper` · Ordinary · item level 13-18 · souls 60-105

Any piece of its own gear: **13/128** (10%); 25% of those are Uncommon.

| | Item | How many | Chance |
|---|---|---|---|
| Weapons and armor | Steel Sword | 1 | 3/128 (1 in 43) |
| Weapons and armor | Leather Hood | 1 | 2/128 (1 in 64) |
| Weapons and armor | Leather Body | 1 | 2/128 (1 in 64) |
| Weapons and armor | Leather Gloves | 1 | 2/128 (1 in 64) |
| Weapons and armor | Leather Breeches | 1 | 2/128 (1 in 64) |
| Weapons and armor | Leather Boots | 1 | 2/128 (1 in 64) |
| Main table | Bandage | 1-2 | 15/128 (12%) |
| Main table | Bread | 1 | 8/128 (1 in 16) |
| Main table | Coins | 32-68 | 58/128 (45%) |
| Main table | Nothing |  | 34/128 |
| Side roll | Tabard Scrap | 1-2 | 60% |
| Side roll | Order Seal | 1 | 20% |
| Side roll | Candle Stub | 1-2 | 30% |

## The Executioner (level 17)

`enemy_headsman` · Named · item level 10-16 · souls 400-650

Any piece of its own gear: **12/128** (1 in 11); 30% of those are Uncommon.

| | Item | How many | Chance |
|---|---|---|---|
| Always | Coins | 150-300 | every kill |
| Always | Frayed Rope | 1 | every kill |
| Weapons and armor | Leather Hood | 1 | 4/128 (1 in 32) |
| Weapons and armor | Leather Breeches | 1 | 4/128 (1 in 32) |
| Weapons and armor | Leather Boots | 1 | 4/128 (1 in 32) |
| Main table | Bandage | 1-2 | 15/128 (12%) |
| Main table | Bread | 1 | 8/128 (1 in 16) |
| Main table | Nothing |  | 93/128 |
| Side roll | Tabard Scrap | 1-2 | 60% |
| Side roll | Order Seal | 1 | 20% |
| Side roll | Order Seal | 1 | 60% |
| Special | The Executioner's Axe (Legendary) | 1 | 1 in 50 |

## Mire Hound (level 17)

`enemy_vale_hound` · Animal · item level 13-18 · souls 60-105

| | Item | How many | Chance |
|---|---|---|---|
| Side roll | Wolf Pelt | 1 | 55% |
| Side roll | Fang | 1-2 | 45% |
| Side roll | Claw | 1-2 | 35% |
| Side roll | Raw Meat | 1 | 60% |

## Mire Witch (level 17)

`enemy_vale_witch` · Ordinary · item level 13-18 · souls 60-105

Any piece of its own gear: **7/128** (1 in 18); 25% of those are Uncommon.

| | Item | How many | Chance |
|---|---|---|---|
| Weapons and armor | Wooden Staff | 1 | 3/128 (1 in 43) |
| Weapons and armor | Leather Hood | 1 | 2/128 (1 in 64) |
| Weapons and armor | Leather Boots | 1 | 2/128 (1 in 64) |
| Main table | Antidote | 1 | 15/128 (12%) |
| Main table | Coins | 32-68 | 58/128 (45%) |
| Main table | Nothing |  | 48/128 |
| Side roll | Bog Moss | 1-3 | 65% |
| Side roll | Ash Salts | 1 | 35% |

## Chapter Acolyte (level 17)

`enemy_wh_acolyte` · Ordinary · item level 13-18 · souls 60-105

Any piece of its own gear: **9/128** (1 in 14); 25% of those are Uncommon.

| | Item | How many | Chance |
|---|---|---|---|
| Weapons and armor | Wooden Staff | 1 | 3/128 (1 in 43) |
| Weapons and armor | Leather Hood | 1 | 2/128 (1 in 64) |
| Weapons and armor | Leather Gloves | 1 | 2/128 (1 in 64) |
| Weapons and armor | Leather Boots | 1 | 2/128 (1 in 64) |
| Main table | Health Potion | 1 | 10/128 (1 in 13) |
| Main table | Antidote | 1 | 8/128 (1 in 16) |
| Main table | Coins | 32-68 | 58/128 (45%) |
| Main table | Nothing |  | 43/128 |
| Side roll | Candle Stub | 1-3 | 60% |
| Side roll | Ash Salts | 1 | 30% |

## The Last Brother (level 18)

`enemy_vale_brother` · Named · item level 16-20 · souls 260-420

Any piece of its own gear: **18/128** (14%); 30% of those are Uncommon.

| | Item | How many | Chance |
|---|---|---|---|
| Always | Coins | 180-320 | every kill |
| Always | Frayed Rope | 1 | every kill |
| Weapons and armor | Iron Mace | 1 | 6/128 (1 in 21) |
| Weapons and armor | Leather Hood | 1 | 4/128 (1 in 32) |
| Weapons and armor | Leather Gloves | 1 | 4/128 (1 in 32) |
| Weapons and armor | Leather Boots | 1 | 4/128 (1 in 32) |
| Main table | Health Potion | 1 | 10/128 (1 in 13) |
| Main table | Antidote | 1 | 8/128 (1 in 16) |
| Main table | Nothing |  | 92/128 |
| Side roll | Candle Stub | 1-3 | 60% |

## Bog Brute (level 18)

`enemy_vale_brute` · Ordinary · item level 13-18 · souls 60-105

Any piece of its own gear: **11/128** (1 in 12); 25% of those are Uncommon.

| | Item | How many | Chance |
|---|---|---|---|
| Weapons and armor | Steel Mace | 1 | 3/128 (1 in 43) |
| Weapons and armor | Leather Pauldrons | 1 | 2/128 (1 in 64) |
| Weapons and armor | Leather Body | 1 | 2/128 (1 in 64) |
| Weapons and armor | Leather Breeches | 1 | 2/128 (1 in 64) |
| Weapons and armor | Leather Boots | 1 | 2/128 (1 in 64) |
| Main table | Antidote | 1 | 15/128 (12%) |
| Main table | Coins | 32-68 | 58/128 (45%) |
| Main table | Nothing |  | 44/128 |
| Side roll | Bog Moss | 1-3 | 65% |
| Side roll | Scrap Leather | 1 | 30% |

## The Inquisitor (level 18)

`enemy_wh_inquisitor` · Named · item level 16-20 · souls 260-420

Any piece of its own gear: **18/128** (14%); 30% of those are Uncommon.

| | Item | How many | Chance |
|---|---|---|---|
| Always | Coins | 180-320 | every kill |
| Weapons and armor | Mystic Staff | 1 | 6/128 (1 in 21) |
| Weapons and armor | Leather Hood | 1 | 4/128 (1 in 32) |
| Weapons and armor | Leather Gloves | 1 | 4/128 (1 in 32) |
| Weapons and armor | Leather Boots | 1 | 4/128 (1 in 32) |
| Main table | Health Potion | 1 | 10/128 (1 in 13) |
| Main table | Antidote | 1 | 8/128 (1 in 16) |
| Main table | Nothing |  | 92/128 |
| Side roll | Candle Stub | 1-3 | 60% |
| Side roll | Ash Salts | 1 | 30% |
| Side roll | Order Seal | 1 | 40% |

## Templar Champion (level 18)

`enemy_wh_templar` · Named · item level 16-20 · souls 260-420

Any piece of its own gear: **26/128** (20%); 30% of those are Uncommon.

| | Item | How many | Chance |
|---|---|---|---|
| Always | Coins | 180-320 | every kill |
| Weapons and armor | Steel 2H Sword | 1 | 6/128 (1 in 21) |
| Weapons and armor | Knight's Great Helm | 1 | 4/128 (1 in 32) |
| Weapons and armor | Knight's Spaudlers | 1 | 4/128 (1 in 32) |
| Weapons and armor | Chainmail Body | 1 | 4/128 (1 in 32) |
| Weapons and armor | Mail Gauntlets | 1 | 4/128 (1 in 32) |
| Weapons and armor | Mail Chausses | 1 | 4/128 (1 in 32) |
| Main table | Bandage | 1-2 | 15/128 (12%) |
| Main table | Bread | 1 | 8/128 (1 in 16) |
| Main table | Nothing |  | 79/128 |
| Side roll | Tabard Scrap | 1-2 | 60% |
| Side roll | Order Seal | 1 | 20% |
| Side roll | Order Seal | 1 | 50% |

## The Coven Mother (level 19)

`enemy_vale_mother` · Named · item level 16-20 · souls 260-420

Any piece of its own gear: **14/128** (11%); 30% of those are Uncommon.

| | Item | How many | Chance |
|---|---|---|---|
| Always | Coins | 180-320 | every kill |
| Weapons and armor | Knotted Staff | 1 | 6/128 (1 in 21) |
| Weapons and armor | Leather Gloves | 1 | 4/128 (1 in 32) |
| Weapons and armor | Leather Boots | 1 | 4/128 (1 in 32) |
| Main table | Antidote | 1 | 15/128 (12%) |
| Main table | Nothing |  | 99/128 |
| Side roll | Bog Moss | 1-3 | 65% |
| Side roll | Ash Salts | 1-2 | 60% |

## The Witchfinder (level 20)

`enemy_wh_witchfinder` · Named · item level 18-21 · souls 900-1300

Any piece of its own gear: **22/128** (17%); 30% of those are Uncommon.

| | Item | How many | Chance |
|---|---|---|---|
| Always | Coins | 500-800 | every kill |
| Always | Order Seal | 1-2 | every kill |
| Weapons and armor | Steel Sword | 1 | 6/128 (1 in 21) |
| Weapons and armor | Leather Body | 1 | 4/128 (1 in 32) |
| Weapons and armor | Mail Gauntlets | 1 | 4/128 (1 in 32) |
| Weapons and armor | Leather Breeches | 1 | 4/128 (1 in 32) |
| Weapons and armor | Leather Boots | 1 | 4/128 (1 in 32) |
| Main table | Bandage | 1-2 | 15/128 (12%) |
| Main table | Bread | 1 | 8/128 (1 in 16) |
| Main table | Nothing |  | 83/128 |
| Side roll | Tabard Scrap | 1-2 | 60% |
| Side roll | Order Seal | 1 | 20% |
| Special | Witchfinder's Hat (Legendary) | 1 | 1 in 50 (certain the first time) |
