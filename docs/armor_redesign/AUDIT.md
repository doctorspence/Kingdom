# Armor redesign: phase 1 audit (2026-11-29)

Brief: `BRIEF.md`. Reference: `reference_armor_collection.webp`. Pictures of today's armor: `docs/hero/hero_armor_*.png`.

## How armor is made in this project
- **No GLB/Blender pipeline for armor.** Every piece is built in code by `assets/equipment/eq_armor.gd` (tubes and rings shaped around a measured body profile), skinned to the UAL1 skeleton by copying the body's skin weights (`eq_mesh.gd`), baked to `assets/equipment/Armor/<Set>/<piece>.scn` (male) and `<piece>_f.scn` (slender/female body) by `tools/build_equipment.gd`.
- Paint: `assets/equipment/eq_paint.gd` bakes a per-piece painted atlas (`assets/equipment/Textures/item_<piece>_paint.png` + `_mask.png`).
- Exception: plate body and plate legs come from the owner's sculpted models (`Plate/platebody.glb`, `platelegs.glb`), simplified by `tools/prepare_glb_armor.gd` and refitted by `_fit_sculpt`.
- Items: `eq_armor.gd catalog()` (via `eq_catalog.gd`) feeds `game/items/item_db.gd`. Slots (`ItemData.Slot`): HEAD 1, SHOULDERS 2, CHEST 3, HANDS 4, LEGS 5, FEET 6, CLOAK 7 (shown as Utility), NECK, RING, weapons.
- Wearing: `CharacterModel.set_armor(slot, scene)`; armor hides the base outfit regions it covers (`eq_outcast.gd`). Male body = the new bandit-style "hero" (`assets/characters/hero/`, profile `hero`), **uncommitted work from 2026-11-28**; female = the mannequin profile.

## What exists today (14 items) vs the reference

| Set | Slot | Item id | Today | Reference sheet | Action |
|---|---|---|---|---|---|
| Leather | Chest | item_leather_body | jerkin + skirt flaps, 2 belts, buckles, front straps | plain jerkin, one belt, one cross strap, short sleeves over cloth | simplify (rebuild shape + repaint) |
| Leather | Legs | item_leather_breeches | dark trousers with leather patches | plain dark-brown trousers | simplify |
| Leather | Hands | item_leather_gloves | gloves + bracers | short gloves with cuffs | simplify |
| Leather | Feet | item_leather_boots | tall boots, bulky toe | worn calf boots with turned cuff | refine |
| Chain | Chest | item_chainmail_body | short-sleeve mail shirt, leather collar, belt | mail hauberk to mid-thigh, belt, short sleeves | refine (close already) |
| Chain | Legs | item_chainmail_legs | mail leggings | **plain brown trousers** on the sheet | question 5 |
| Plate | Chest | item_platebody | owner's sculpt, lumpy, mail sleeves | clean breastplate + fauld, plain | question 4 |
| Plate | Legs | item_plate_legs | owner's sculpt, lumpy, knee cops | cuisses, poleyns, greaves | question 4 |
| Wizard | Chest | item_wizard_robe_top | long blue robe, **gold trim, gold clasp**, strap | blue tunic (brief: brown tunic) | rebuild, no gold |
| Wizard | Legs | item_wizard_robe_bottom | wide blue robe skirt, **gold hem** | brown trousers | rebuild, no gold |
| Wizard | Cloak | item_wizard_cloak | blue cloak | plain blue hooded cloak | simplify |
| Wizard | Head | item_wizard_hat (+ _grey, _red) | tall pointed hat with buckle band | **hood** in the picture, pointed hat in the brief | question 3 |

## In the reference but not in the game (would be new items)
Head: leather hood + leather cap, chain coif + kettle/nasal helm, plate great helm + sallet, wizard cap. Shoulders: one pair per set (no shoulder items exist at all). Hands: chain gloves, plate gauntlets, wizard gloves. Feet: chain boots, plate sabatons, wizard boots. Cloaks: brown cloak, white cloak with the red cross. (The 2026-11-24 refit removed all head armor except the wizard hats.) Question 2.

## Technical notes
- Skeleton: UAL1, 65 bones; armor follows the body's own weights, so no skeleton change is needed.
- Every piece has two builds (hero male + slender female); both must be redone.
- "GLB exports": the game loads .scn; GLB copies can be written from the baked scenes as an extra (Godot's GLTFDocument), for use outside Godot.
- Mixing already works per slot; new slots (head, shoulders) need hiding rules (hair under helmets) in `eq_outcast.gd` / `CharacterModel`.

## Owner's answers (2026-11-29)
- **Scope:** redo the 14 existing items **and add head and shoulder pieces** for each set (helmets/hoods, pauldrons). Skip the sheet's extra gloves, boots and cloaks for now (chain, plate and wizard wear the leather gloves and boots).
- **Wizard:** follow the written brief: plain blue pointed hat (no buckle), brown tunic and brown trousers, blue cloak as the main feature, no gold anywhere. Grey and red hats stay.
- **Plate:** rebuild clean in code to match the sheet; the sculpt files stay on disk, unused.
- **Chain legs:** keep mail leggings, simpler than today.

## Progress
- **Leather, base tier (2026-11-29), waiting for the owner's OK.** Jerkin: plain, to the top of the thighs, dark hem band, stitched front seam, 3 laces at the neck, one belt, one strap across the chest, short leather cap sleeves over undyed cloth sleeves, plain bracers (no skirt strips, pouch, spaulders or extra bands). Legs: plain dark trousers with a waistband (belt removed). Gloves: no strap, short cuff. Boots: lower, plainer toe. New models for two items that were data only: **Leather Hood** (head: open face, soft point, short cowl; hides the hair) and **Leather Pauldrons** (shoulders: a rounded cap and one lame). Shoulders now show on the player and in the menu book (`net_shoulders` in `player.gd`/`player.tscn`, `character_preview.gd`). Pictures: `leather_front.png`, `leather_back.png`, `leather_running.png` (this folder). Rebuild: `tools/build_equipment.gd -- bake <ids>`, `--import`, `tools/build_equipment.gd -- <ids>`, icons with `tools/render_equipment_icons.gd -- <ids>`. Checks: loot, enemy_loot, death and the 3-player check pass. The slender body's `_f` versions are rebuilt too but still use the plain tiling materials (as before). Not playtested; dodge/roll/attack/block/death not yet pictured.
- **Leather, second pass (2026-11-29, owner: "make it look more like the one I sent", "too bulky").** Paint: a deeper, less orange brown with pale worn scuffs (`eq_paint.gd` STYLES leather / leather_dark and the leather branch of `_paint`; this changes every leather part baked from now on). Jerkin: V-neck showing the shirt, darker lapels, two strap bands on each bracer, dark buckle. Shoulders: a smaller cap and two lames down the arm. Boots: slimmer, a turned-down cuff, a strap at the ankle. **Fit:** the base outfit was already hidden under the armor; the bulk came from extra spacing. Every leather piece now sits 4-10 mm off the clothed body instead of 2-5 cm, and the trousers and boots follow the hero's real legs (measured from `hero_male.scn`: about 7 cm round the knee and 5 cm at the ankle, 2-3 cm less than the profile's `leg_r`; `LEATHER_LEG_FIT` in `eq_armor.gd`, hero only). Pictures: `leather_front.png`, `leather_back.png`, `leather_hood.png`, `leather_running.png`. The other sets still use the old spacing and `leg_r`; the same fit goes into each as it is redone.
- **Leather, rebuilt with the character kit (2026-11-29, owner: "make it like the default one, level of detail and polygons").** The broad body's leather pieces are no longer made by `eq_armor.gd`; they come from `assets/characters/hero/hero_armor.gd`, which uses the same parts and painter as the player's own clothes (`bandit_clothes.gd`, `bandit_armor.gd`, `hero_parts.gd`, `bandit_paint.gd`): linen shirt with laced V-neck and rolled sleeves, leather vest laced down the front with a short split skirt and dark hem, cross strap, belt with a dull square buckle, strapped bracers over wraps; plain trousers; cuffed boots with an ankle strap and a sole; gloves shaped from the hand itself; the deep hood with a dark lining; two-plate riveted shoulder guards. One 1024 px painted texture for the set (`assets/equipment/Textures/hero_leather.png`). Triangles: jerkin 1,661, trousers 336, gloves 464, boots 536, hood 314, shoulders 548 (the default outfit: shirt 777, trousers 336, boots 536). Each piece replaces the clothes it covers, so it sits at their size. Build: `tools/build_hero_armor.gd -- leather` (an `--import` and a second run the first time), then `tools/build_equipment.gd -- <ids>` (catalog entries marked `"kit": "hero"` keep that scene and only make the slender `_f` fit, still from `eq_armor.gd`), icons with `tools/render_equipment_icons.gd`. Pictures: `leather_front.png`, `leather_back.png`, `leather_hood.png`, `leather_running.png`. Checks: loot, enemy_loot, death, subclass pass. Not playtested; the slender body's leather is still the older style.
- **Tier 2 (levels 8-15)**: asked for by the owner 2026-11-29 (DESIGN_INBOX). Planned after the four base sets.

## Still open
1. The hero body and the armor repaint from 2026-11-28 are uncommitted (another session's work). Commit them as the starting point before the redesign touches `eq_armor.gd`.
2. Head pieces: the sheet shows two per set. Proposed: leather hood + leather cap, chain coif + nasal helm, plate closed helm (+ sallet), wizard pointed hats (existing). Stats and levels to be proposed with the leather set.
