# Enemy loot: they drop what they carry

Built 2026-11-29 from the owner's brief ("Enemy-specific loot and equipment drop redesign", filed in `DESIGN_INBOX.md`).

**Since 2026-12-30 (owner: "similar to old school runescape drop tables"):** every kill makes one roll out of 128 on a main table, and each piece an enemy wears or holds is its own line on it. **All 60 tables, ready to read: `DROP_TABLES.md`** (made from the game's files by `tools/make_drop_tables_doc.gd`; run it again after changing a number).

## The rule
- An enemy can only drop equipment it is **visibly wearing or holding**. A bandit with a sword and shield can drop that sword or that shield; it can't drop a wizard robe.
- **Confirmed by the owner, 2026-12-26: "No, only what they carry."** The "pouch" of hidden rare finds from the 17 Dec review is turned down. A rare find has to be something you can see on the enemy.
- **Kept as exceptions (owner, 2026-12-26: "keep them"):** Harl's Black Pick on the Captain and Rook, Harl's steel sword and Blackstone amulet. No new exceptions without asking. (The list also named the Blackthorn Vale Executioner's greatsword; the same night, in the Executioner's own chat, the owner asked for his axe as the drop instead, so that one is swapped.)
- **Creatures** (wolves, war dogs) never drop weapons, armor or coins, only parts of themselves: pelt or hide, fangs, claws, meat.
- Equipment is a **find**: an ordinary enemy drops one piece of its gear in 2 to 14 kills out of 100, depending on how much it wears (it was a flat 4 before 2026-12-30), and never more than one piece per kill from the main table.
- Named enemies and bosses have **signature** drops: their uniques (Hobb's Noose, Odo's gatebar, Harl's Black Pick) and a better chance of a Rare piece of their own gear.

## Where things live
| What | File |
|---|---|
| What each enemy carries and drops (one file per enemy, same name as its file in `data/enemies/`) | `data/loot/enemies/<that name>.tres` |
| All the chances, in one place | `data/balance/enemy_loot_rules.tres` |
| The new materials (pelts, fangs, scraps, seals, reagents) | `data/items/materials/` |
| The file format | `game/items/enemy_loot.gd`, `game/items/enemy_loot_rules.gd` |
| The roll | `ItemDB.roll_enemy()` in `game/items/item_db.gd` |
| Where a kill uses it | `Loot.enemy_died()` in `game/items/loot_manager.gd` |
| The checks | `tests/enemy_loot_check.gd` |

Open any of the `.tres` files in the Godot inspector to change it. `tools/build_enemy_loot.gd` made the first set; running it again overwrites hand edits.

The game finds the file by the id written inside the enemy's data file (`enemy_id`), which isn't always the file name: `enemy_marauder.tres` is `enemy_dark_ages_marauder`. An enemy without a loot file still uses its old `loot_table`, so a newly added enemy never breaks; `enemy_loot_check` fails until it gets one.

## Enemies that don't all look the same (2026-12-15)
The White Knight Zealot, Crossbowman, Cleanser and Recruit each have several **looks** (`data/enemy_looks/`, class `EnemyLook`): an outfit plus the weapon, shield and armor items it carries. The host gives every one that spawns the look least like anyone near it. A look swaps the gear slots of the enemy's loot file for its own, so a Knight with a mace can drop that mace and never a sword; chances, coins and materials still come from the enemy's own file. Who wears and carries what is the `WHO` table in `tools/make_wk_look_data.gd` (run it after changing a row, and after `make_zone_enemies.gd`, which clears the lists). Gear the game has no item for yet (the pointed helms, the quilted coat, the red coat of plates, crossbows) can't drop. Since 2026-12-28 looks also list head and shoulders: the red-cross knight drops the Knight's Great Helm and Spaudlers, the plate knight the Knight's Breastplate, Leg Plates and Spaudlers (the checkered one keeps the older Platebody and Plate Legs), the iron-hat man and the levy the Kettle Hat. Check: `tests/wk_looks_check.gd`.

## Each enemy's file
- **Kind**: Humanoid or Creature. Creatures can't have gear, and the roll ignores gear for them anyway.
- **Tier**: Ordinary, Elite (named) or Boss. Picks the chances from the rules file.
- **Equipped**: main hand, off hand, head, shoulders, chest, hands, legs, feet, cloak, accessory. Empty = not wearing anything there = can't drop anything from that slot. Uniques never go here.
- **Main table**: how many rolls (1), this enemy's own slots for a piece (`slot_slices`, empty = the rules file's), its Uncommon share, item levels.
- **Materials**: side rolls, each on its own. **Consumables**: lines on the main table.
- **Coins** (range and chance) and **souls**.
- **Signature**: lines with their own chance (1.0 = guaranteed), and optionally a whole old table on top (Harl keeps his Gullet table this way).

## The numbers (starting values for playtesting)
One roll out of 128 per kill. Each line fills some of the slots; what is left over is nothing.

| Slots out of 128 | Ordinary | Elite (named) | Boss |
|---|---|---|---|
| Weapon, and shield (each) | 3 (1 in 43) | 6 (1 in 21) | 12 (1 in 11) |
| Each piece of armor | 2 (1 in 64) | 4 (1 in 32) | 8 (1 in 16) |
| Amulet or ring | 1 | 2 | 4 |
| Of the gear that drops, Uncommon | 25% | 30% | 35% |
| Coins | 58 (45%), a line on the table | every kill | every kill |

- The table comes from the gear slots, so an enemy's table can't list something it doesn't wear. A White Knight's table follows the outfit that one spawned in.
- Food and potions are lines on the same table, so an ordinary enemy gives gear, food, coins or nothing. Materials and signature lines roll beside it.
- Lines with a chance of 1.0 always drop. Harl has the main table for his gear beside his Gullet table.
- No shared "rare drop table" (gems and the like, as in old-school games): that would break the rule above, which the owner confirmed on 2026-12-26.
- Each ordinary humanoid has a 50-80% chance of at least one material.
- Rare and better gear only comes from signature lines (named enemies, bosses, and the Gullet's chase item).

## Who carries what (summary)
- **Gaps filled (2026-12-30):** enemies whose model shows a hood, leather pauldrons, jerkin, gloves, boots or breeches that others already dropped now drop them too (31 enemies; the exact lists are in `DROP_TABLES.md`). The Vale's Templar Champion drops the great helm and spaudlers he wears, the Hunter Crossbowman his great helm, Harl his mail shirt. Where the lines below disagree, `DROP_TABLES.md` is right.
- **Still worn but with no item, so they can't drop:** crossbows; the iron nasal cap and plate shoulders of the Captain and the Blackguard (the Highcrown Executioner has the shoulders too); the Knights' steel boots; cloaks, fur mantles and capelets; the coloured robes; the Hunter's roped hat; Harl's candle helmet; the Last Brother's bell clapper (he drops an iron mace).
- **Tier 2 weapons (planned; owner, 2026-12-28):** they drop from tier-two enemies who carry them (list: `CLASS_PLAN.md`, "Tier 2 weapons"). Those enemies aren't built yet; when one is, put the weapon it holds in its loot file.
- **Bandits**: leather jerkin, gloves, breeches and boots, plus what each holds: steel sword and round wooden shield (swordsman), iron mace and pauldrons (pick), steel dagger, iron shield, hood and tattered cloak (lookout), woodcutter's axe (marauder). Materials: scrap leather, frayed rope.
- **Bandit crossbowmen**: leathers and crossbow bolts only (see open questions).
- **Bandit Captain**: steel sword, iron shield, kettle helm, mail mantle, cloak; keeps the Gullet's 1-in-200 Harl's Black Pick. **Rook**: iron sword and cloak, 1-in-50 Black Pick, 20% Rare iron sword. **Hobb**: his axe; his noose every time.
- **Knight's plate** (2026-12-28): the sergeant, templar, Sir Gaspard and the four Highcrown bosses can drop the great helm and spaudlers they wear. On their own lines (Uncommon): breastplate 10% from the templar, 25% from Aubrecht and the Vigil Knight; leg plates 10% from Sir Gaspard, 25% from Aldous Grey and the Vigil Knight. Old Wenna's random stock can hold any of it, rarely.
- **White Knights** (zealot, sergeant, templar, Sir Gaspard, the Highcrown bosses): mail shirt, mantle, gauntlets, chausses and iron-shod boots, plus their sword, two-hander or kite shield. Materials: tabard scraps, Order Seals. Recruits and bell-ringers: padded cowl and gambeson; acolytes and the Inquisitor: padded cowl and robe, a staff, and candle stubs and ash salts.
- **Witch hunters** (Blackthorn Vale): leather coat body and boots at item level 13-18; the swordsman also leather gloves, his steel sword and iron buckler, the crossbowman steel gauntlets and bolts. Tabard scraps, Order Seals; scrap leather from the swordsman. The hat, bucket helm, capelet and cloak have no matching items yet, so they don't drop.
- **Blackthorn Vale, the others** (2026-12-25): Pyre-keeper, Bell-ringer and Hound Handler wear the same leather body, gloves and boots, with a steel sword, iron mace or iron sword; hounds only hide, fangs, claws and meat. The coven drops what the Sallow Mire's own do (staff, dagger, mace, bog moss), at item level 13-18.
- **Blackthorn Vale, the Last Brother** (2026-12-25): an iron mace, boots, frayed rope, candle stubs; item level 16-20.
- **Blackthorn Vale, the Witchfinder** (2026-12-25): his steel sword, leather body, mail gauntlets, boots, always an Order Seal; item level 18-21. **The Witchfinder's Hat** (Legendary, the one he wears; agility and vitality): certain the first time he falls in a world, then 1 in 50 (`first_time_flag` in `game/items/loot_entry.gd`).
- **Blackthorn Vale, the rares** (2026-12-25): the Inquisitor his staff, boots and seals; the Templar Champion his knight's kit and two-hander; the Coven Mother her knotted staff; item level 16-20. The Executioner in the town: The Executioner's Axe 2% (Legendary, the one he carries; owner, 2026-12-26). No signature rares for the others: the ones proposed were things they don't carry.
- **Sallow Mire**: the Drowned only their dagger (rags aren't worth taking; 20% coins); witch, brute and Bog Lantern their own staff, mace, cowl and robe; bog moss.
- **Dark Ages**: raider leathers, axe and iron shield; shaman and cultist hood/robe and staff; blackguard kettle helm, mantle, rusty hauberk; black iron scrap and bone fetishes.
- **Wolves** (forest and mire): wolf pelt, fangs, claws, raw meat. **War dogs**: coarse hide instead of a pelt.
- **Bosses**: Harl keeps his whole Gullet table, and since 2026-12-30 his mail shirt, pauldrons and boots. Odo Vane: his gatebar 10% (always Legendary), a Rare mail shirt 50%, Order Seals. Aubrecht and Aldous Grey: their weapon Rare 50%, shield or mail Rare 25%.

## Multiplayer
Nothing new on the network: the host rolls (as before) and each item goes through the same drop, Need/Greed and pickup code. The 3-player check still passes.

## What's not changed
Chests (`loot_gullet_chest`), the camp raid chest, vendors' stock and the old loot tables all roll exactly as before. The enemies' own data files are untouched; their old `loot_table` stays as the fallback.

## Open questions for the owner
1. **Crossbows**: bandit and Knight crossbowmen carry crossbows, but there's no crossbow for players yet (no player crossbow hold or shot). For now they drop bolts and their armor only. Add a player crossbow?
2. **The materials have no use yet** beyond selling to a merchant (there's no crafting). They're stand-ins with plain colored icons.
3. **The Gullet's Harl's Black Pick** stays on the Captain (1/200) and Rook (1/50), as `GULLET_DESIGN.md` 5 asks, even though neither holds it: they serve Harl. **Kept (owner, 2026-12-26).**
4. **Harl's table** still has a steel sword and the Blackstone amulet that he doesn't visibly carry (also from `GULLET_DESIGN.md`). **Kept (owner, 2026-12-26).**
5. White Knights wear a great helm that has no matching item, so their head slot is empty and drops nothing.
6. Ordinary bandits now drop the **steel** sword they hold (it's the model they carry), not the bronze sword the old table gave, at 3/128 per kill.
