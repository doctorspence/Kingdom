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
**Placed in the Tithelands (2026-11-29)**, in `levels/tithelands/tithelands_dressing.gd` (the "Starting-zone props" block and the end of the list):
- Knights' road: lantern posts (4), plinth braziers (2), fire baskets (2).
- Quarry floor: 2 fire baskets, a pack and a water skin by the workers' fire.
- Camps: burned-hamlet bandit camp (lean-to, pack pile, skin, pack), Hobb's hollow (cauldron, pack pile, bone pile, stag skull, scattered bones), raider farmstead (lean-to, cauldron, pack pile), ford camp (cauldron, pack, skin), Camp Hearth (pack pile, skin).
- Dead places: both gallows (bones, skulls, body under cloth, skeleton), the burned hamlet (skulls, rib cage), the barrow (bone pile, skulls), the ruined chapel (altar candles, slumped skeleton, skulls), candles at the crossroads shrine.
Check with `tests/visual_props_zone.gd` (free camera, `x,z,side,dist,name`).

**Placed in the Gullet (2026-11-29)**, `game/world/gullet_props.gd` (list of [prop, x, z, yaw], hooked from `gullet.gd`): the entrance yard (a travellers' body and gear, fire baskets), old tunnels (bones), the hidden chest room (a slumped skeleton, skulls), the camp (bone trophies, packs, 2 fire baskets, a lantern post), shrine candles, the Excavation (slumped skeleton, body, 2 fire baskets, a lantern post), the fog-gate corridor (a warning of bones) and the deep chamber (bone piles, a body, a skeleton, fire baskets at the gate). Check with `tests/visual_gullet_props.gd`. `gullet_check` and `gullet_walk_check` pass.

**Not placed:** LT02 hanging fire basket (needs a beam to hang from), LT05/LT06 lanterns (meant for tables and walls), BN04 only one rib cage. Chapel interior and the barrow mouth could not be judged from the free camera (walls in the way): worth a look in the game. **Not yet done:** the older hideout/outpost props are not repainted to the darker look; Highcrown has no props from this set.

## Round 5 additions (2026-12-12): farm, tools, tableware, nature
Folders `farm/`, `tools/` (builders in `workshop.gd`), `table/`, `nature/`. Bake one folder at a time (a plain bake rewrites every .scn with new internal ids): `Godot_console --headless --path . --script res://tools/export_props.gd -- farm tools table nature`. Look at them: `visual_props.gd -- <out dir> farm tools table nature` or `@FM01,TL02` for close-ups. File names avoid `cart`, `crate`, `barrel`, `campfire` and `log_seat` (enemies seek props by those names).

| ID | Prop | Notes |
|---|---|---|
| FM01 | Hay wain | four spoked wheels, ladder rails, heaped old hay, shafts down; 3.0 x 2.4 x 5.0 m (long axis Z); **solid** |
| FM02 | Hay rick | round stack on a ring of logs, pole at the top; 3.0 m across, 3.3 m high; **solid** |
| FM03 | Scythe | lying on the ground, 2.5 m |
| FM04 | Pitchfork | stuck in the ground, leaning, 1.7 m |
| FM05 | Hay rake | lying, teeth up, 1.7 m |
| FM06 | Wheat stook | eight sheaves leaned together, two on top; 1.25 m |
| FM07 | Sheaf stack | ten tied sheaves in layers; 1.3 x 0.65 m |
| TL01 | Grindstone frame | sandstone wheel, crank, water trough; 1.3 m; **solid** |
| TL02 | Axe in a chopping block | block, chips, split logs, axe in the top; 1.4 m |
| TL03 | Sawhorse with half-cut log | saw stuck in the kerf, sawdust, sawn-off end; 1.8 m |
| TL04 | Digging tools | spade and hoe crossed on the ground |
| TL05 | Hand barrow | two poles, slatted bed, three sacks; 2.0 m |
| TB01 | Trestle table set | cloth, two bowls, jug, two tankards, loaf, knife; 1.8 m; **solid** |
| TB02 | Ground tableware | cloth with two bowls, tankard, jug, loaf, spoon; 0.9 m |
| TB03 | Broken pottery | jug on its side, shards, overturned and split bowls |
| TB04 | Bread board | two loaves, knife, cloth scrap |
| NT01 | Hollow log | 2.9 m, opening faces -X, moss, snapped stub |
| NT02 | Mushroom stump | shelf fungi, small caps, moss, hollowed top; 0.8 m |
| NT03 | Branch bundle | eleven forked branches tied twice, three loose; 2.2 m |

Not built because they exist: bowls, mugs, jugs, saw, tongs, hammers, bucket, plain sawhorse, hay bales, trough, stools, mossy rocks (see `docs/props/AUDIT.md`, round 5).

## Round 6 (2026-12-13): late summer, dark
- Owner's season decision: late summer, but dark and dangerous. `farm.gd`: `hay()` and `wheat()` retinted from golden to a dull grey-brown (tints 0.6/0.57/0.46 and 0.64/0.58/0.43, were 0.88/0.8/0.58 and 0.98/0.84/0.54); new `rot()` material (dark grey-green straw); every third sheaf of a stook is rotted, the hay wain load has a sunken rotted patch and the rick has three black mould patches. FM01-FM07 re-baked (`export_props.gd -- farm`). Nothing brighter, warmer or more saturated; no new lore.
- FM08 loose sacks: a standing and a slumped burlap sack, 0.95 x 0.56 x 0.69 m, **no collision**. Replaces the solid hideout `sack_grain` / `sack_slumped` in the mill yard (now 3 non-solid sack props: the door flank and the yard south of the mill).
- Solid props: still only the wain, rick, grindstone and trestle table.
- Placement: the Farm A wain and rick moved 1-1.5 m to the flattest ground nearby and are seated on the low side (see `tithelands_dressing.gd`); the mill and tithe-barn clusters moved out of the 1.3x footprints.
