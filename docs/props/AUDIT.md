# Starting-zone props: what exists and what is missing

*2026-11-29. Reference picture: `reference_props_sheet.webp`. Checked against the hideout library (`assets/hideout/`, catalog in `Materials/catalog.gd`), the outpost library (`assets/outpost/MANIFEST.md`), `assets/nature/` and `assets/loot_models/` (those are item pickups, not set dressing). First four groups only: Lighting, Storage, Camp, Bones.*

Short answer: **Storage and Camp are almost fully covered, Lighting is half covered, Bones does not exist at all.** I did not look at the finished look of each existing prop, only at what exists. Whether they match the darker sheet is a separate question (see the end).

## 1. Lighting and fire

| Sheet item | Have | Missing |
|---|---|---|
| Hanging iron lantern | hideout `lantern`, outpost `CP17_iron_lantern`, `FX04_wall_mounted_lantern` | other lantern shapes: small candle lantern, taller cage lantern (sheet shows three) |
| Wall torch | hideout `torch_wall_bracket`, `torch_wall_cresset`, outpost `CP04_stone_torch_holder`, `FX01` | none |
| Candles | hideout `candles_1`, `candles_3`, outpost `FX05_candle_cluster`, `oil_lamp` | candles on an altar/stone step with wax pooling (religious look) |
| Standing brazier | hideout `brazier`, outpost `CP05_standing_iron_brazier`, `torch_stand` | wide fire bowl on a stacked-stone plinth |
| Fire basket (slatted iron cage) | nothing | **fire basket**, standing and hanging versions |
| Post with a hanging fire/lantern arm | nothing | **lantern gallows post** (timber upright with a bracket arm and chain) |

New: fire basket, bowl brazier on plinth, lantern post, two lantern variants, shrine candles. About 6.

## 2. Storage and supply

| Sheet item | Have | Missing |
|---|---|---|
| Crates | hideout `crate_small/large/open/broken`, outpost `CP15`, `DT02` | iron-strapped crate; a ready-made crate stack |
| Barrels | hideout `barrel_small/large/water/grain/broken/stack`, outpost `CP14`, `IN08` | iron-banded heavy barrel variant (if the current ones lack bands) |
| Sacks | hideout `sack_grain`, `sack_slumped`, outpost `MK08`, `DT03` | sack pile |
| Chests | hideout `chest_closed/open/broken`, outpost `CP12`, `MK22` | iron-bound studded chest if the current one is plain |
| Baskets | hideout `basket_*`, outpost `ST11`, `MK06-09` | none |

New: probably none, only variants. The gap is how they are painted, not what exists.

## 3. Camp and travel

| Sheet item | Have | Missing |
|---|---|---|
| Campfire with stones | hideout `campfire_ring`, `campfire_communal`, outpost `FX09_campfire` | none |
| Cauldron on a tripod | hideout `tripod_pot` | hanging pot on crossed poles over the fire (sheet's version), if `tripod_pot` differs |
| Tent | hideout `tent_small`, Tithelands `tent_0..3` | ragged canvas lean-to on poles |
| Bedrolls | hideout `bedding_rolled/open/blanket/straw`, outpost `IN16`, `IN17`, `ST17` | none |
| Rope | hideout `hanging_rope_2m`, rope coil, outpost `CP16`, `DT06` | none |
| Travel packs, bundles | nothing | **packs and tied bundles**, a stack of them |
| Water skin | nothing | water skin and flask |

New: lean-to tent, packs and bundles, water skin, maybe a hanging-pot rig. About 4.

## 4. Bones and remains: nothing exists

No bone, skull, skeleton or carcass prop anywhere. (The word "skeleton" in the code is the character rig.)

New, all of them:
- full human skeleton lying on the ground
- skull, a few variants, human and small
- scattered long bones and ribs
- rib cage
- bone pile
- stag skull with antlers
- body under a rag or cloth
- skeleton slumped against a wall, for corners and the Gullet

About 8.

## Total: about 18 new props

Lighting 6, Camp 4, Bones 8, Storage 0 to 2 variants. That fits the existing way of making assets: a builder script, a catalog entry, baked `.scn`.

## Open

1. **Look.** The hideout kit uses realistic PBR materials; the outpost kit and the world are now hand-painted. The sheet is darker and dirtier than both. New props should use the hand-painted materials, and I would repaint the existing Storage, Camp and Lighting props to match afterwards, not now.
2. **Where they live.** Suggest a new folder `assets/props/` with its own `MANIFEST.md` (lighting, camp, bones), not mixed into the hideout or outpost folders.
3. **Made in code or as GLBs.** ChatGPT suggested single-prop reference images so each can be turned into a GLB with the asset studio. Built-in-code is faster for simple shapes (baskets, lanterns, tents); bones and skulls are organic and would look better as sculpted models.

---

# Round 5 audit: Farm and rural, Tools and workshop, Tableware and daily life, Nature details

*2026-12-12. Same method as above: checked against the outpost library (`assets/outpost/MANIFEST.md`, 228 assets), the hideout library (`assets/hideout/`), `assets/nature/`, `levels/tithelands/props/`, the Tithelands dressing (`levels/tithelands/overhaul/dressing_*.gd`, `r2_fields.gd`) and the props already built (`assets/props/`).*

Short answer: **the loose small things mostly exist already (bowls, mugs, jugs, saw, tongs, hammers, bucket, sawhorse, hay bales, troughs, stumps, mossy rocks). What is missing are the bigger set pieces and the rural hand tools.** 19 new props.

## 5. Farm and rural

| Sheet item | Have | Missing |
|---|---|---|
| Hay cart / hay wain | outpost `CR11_wooden_cart`, `ST22_manure_cart`, `DT09` handcart; Tithelands `cart.tscn` (off limits: enemies sit at it) | **a hay wain with a heaped load**, four spoked wheels, ladder rails, shafts down |
| Hay bales, rick bits | outpost `ST04` bales, `ST05` loose hay; `hay_bale.tscn`; four ricks in `r2_fields.gd` (scaled card meshes inside the fields) | a free-standing **hay rick** as a prop for yards |
| Scythe | nothing | **scythe** |
| Pitchfork | nothing (`ST06` hay rack is a fixture) | **pitchfork** |
| Wheat sheaf / stook | nothing (the fields have crop tufts) | **wheat stook**, **sheaf stack** |
| Water trough | outpost `ST08_water_trough`, `ST07` feed trough | none |
| Hay rake | nothing | **hay rake** |

New: FM01 hay wain, FM02 hay rick, FM03 scythe, FM04 pitchfork, FM05 hay rake, FM06 wheat stook, FM07 sheaf stack.

## 6. Tools and workshop

| Sheet item | Have | Missing |
|---|---|---|
| Grindstone on a frame | nothing | **grindstone frame** |
| Saw | outpost `CR04_hand_saw` | none (a saw sticks in the new sawhorse log) |
| Tongs, hammers | outpost `BS06_hammers`, `BS07_tongs`, `BS18_iron_tools`, hideout `mining_hammer` | none |
| Shovel, spade | hideout `shovel`, `pickaxe` | **spade and hoe** pair |
| Bucket | outpost `BS15`, `DT01`, hideout `bucket_*` | none |
| Axe in a chopping block | nothing | **axe in a chopping block** |
| Sawhorse with a half-cut log | outpost `CR03_sawhorse` (empty) | **sawhorse with a half-cut log** |
| (mill yard) hand barrow | outpost `ST23_wheelbarrow`, hideout wheelbarrows | **hand barrow** (two poles, carried by two) |

New: TL01 grindstone frame, TL02 axe in a chopping block, TL03 sawhorse with half-cut log, TL04 digging tools, TL05 hand barrow.

## 7. Tableware and daily life

| Sheet item | Have | Missing |
|---|---|---|
| Bowls | outpost `MK16_wooden_bowls`, `DT05_clay_plate` | none as loose items |
| Tankards, mugs | outpost `IN09`, `IN10` | none |
| Jugs, pottery | outpost `MK15_ceramic_jugs`, `MK14`, `MK13` | broken pottery |
| Bread loaf | outpost `MK09_bread_basket`, hideout `basket_bread` | **a loaf on a board** |
| Trestle table with cloth and things on it | hideout `table_trestle` (bare), `table_slab`, outpost `IN04`, `IN05`, `MK04` (bare) | **a laid trestle table**: cloth, bowls, jug, tankards, loaf |
| Stool | hideout `stool_0..2`, outpost `IN06` | none (the hideout stools are placed beside the table) |
| (camp meal) | nothing | **a hearth-side meal on a cloth** |

New: TB01 trestle table set, TB02 ground tableware, TB03 broken pottery, TB04 bread board.

## 8. Nature details

| Sheet item | Have | Missing |
|---|---|---|
| Hollow log | `levels/tithelands/props/log_fallen.tscn` (solid trunk), outpost `CR08` | **hollow log** (open end, dark inside) |
| Mushroom-covered stump | `assets/nature/tree_stump_01/02`, outpost `ENV19` (plain) | **mushroom stump** |
| Dead branch bundle | `assets/nature/dry_branches_medium_01` (loose plant), outpost `DT12` (firewood) | **tied branch bundle** |
| Mossy rock cluster | `assets/nature/rock_moss_set_01/02`, outpost `ENV13`, zone rocks | none: not built |

New: NT01 hollow log, NT02 mushroom stump, NT03 branch bundle.

## Look (answers the "open" question above)
All 19 use the outpost hand-painted textures tinted darker and dirtier (grey weathered wood, rusted iron, dull straw, grubby linen, muted clay). They are chunky builders in code like the first pass; the weakest are the hay card-like banding of the thatch texture on very big blobs, the mushrooms and the ground cloth items, which read well only at 3-8 m. A sculpted wain would beat this one.
