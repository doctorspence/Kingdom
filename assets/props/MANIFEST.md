# Starting-zone props library

*Built from the owner's props reference sheet (`docs/props/reference_props_sheet.webp`). Audit of what was missing: `docs/props/AUDIT.md`. First pass: Lighting, Camp, Bones (Storage needed no new props). All built in code like the outpost and hideout kits: a builder per prop, `catalog.gd`, baked by `tools/export_props.gd`. Hand-painted outpost materials, real-world size, origin at the centre of the base on y = 0.*

Bake: `Godot_console --headless --path . --script res://tools/export_props.gd` (writes `assets/props/<folder>/<ID_name>.scn`).
Look at them: `Godot_console --path . --resolution 1600x900 --script res://tests/visual_props.gd -- <out dir> lighting camp bones` (or `@CM03,BN08` for close-ups).

Reuse, don't duplicate: hideout `Storage_Containers`, outpost `CP14/CP15` (barrels, crates), `FX09` (campfire), `CP17` (lantern), `DT*` (story props).

| ID | Prop | Notes |
|---|---|---|
| LT01 | Fire basket | slatted iron cage on three legs, lit, 0.95 m |
| LT02 | Hanging fire basket | on a chain, hangs from its origin |
| LT03 | Plinth brazier | iron bowl on stacked stone, lit, casts shadows |
| LT04 | Lantern post | timber upright, braced arm, chain, CP17 lantern, 2.7 m |
| LT05 | Candle lantern | small, lit, stands or hangs |
| LT06 | Tall lantern | square cage, peaked top, lit |
| LT07 | Shrine candles | stone step, many candles, wax run, lit |
| CM01 | Lean-to tent | ragged canvas on a ridge pole, ropes and pegs, straw bedding |
| CM02 | Cauldron tripod | pot on a chain over a stone ring, lit |
| CM03 | Travel pack | rucksack with bedroll |
| CM04 | Pack pile | three packs, roped bundle, rope coil, sack |
| CM05 | Water skin | |
| BN01 | Skeleton lying | on its back, 1.7 m |
| BN02 | Skulls | three |
| BN03 | Scattered bones | long bones, ribs, jaw, vertebrae |
| BN04 | Rib cage | spine, ribs, pelvis |
| BN05 | Bone pile | heap with three skulls |
| BN06 | Stag skull | antlers, lying |
| BN07 | Body under cloth | rag over a body, boot and hand showing |
| BN08 | Skeleton slumped | sitting against a wall (wall at z = 0), dagger on the floor |

**Still to do from the sheet:** Tableware, Tools, Farm, Religious, Execution, Market, Reading, Nature, Signs, Cloth, Misc, Interactables (most overlap the outpost library: check first). Bones are stand-ins made from simple shapes; the stag skull and the packs are the weakest, and sculpted GLBs from the asset studio would be better.
**Not yet done:** none are placed in the zone, no colliders on bones (walk-over by design), and the older hideout/outpost props are not repainted to the darker look.
