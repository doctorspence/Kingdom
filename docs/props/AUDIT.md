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
