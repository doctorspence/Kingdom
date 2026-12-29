# The Mystic's robe and the Vanguard's coat on the Martial's body (2026-12-29)

Both classes use the Martial's body, head, hands and hair; only their clothes and default face differ.
Working folder with all data: `F:/Kingdom-Martial-source/classes` (these scripts are copies; they read `../work`, the first model's folder, and have that drive path written in).

| Step | Script | Makes |
|---|---|---|
| Cloth and steel pictures | `tex.py` | `ctex/` |
| Rough shape round the body | `cut.py` | the garment before it hangs |
| Hanging, in Blender | `sim.py` | real folds; passing folds are put back in order |
| Game mesh, shadows in folds | `low.py` | |
| Weights, hems, rope, collar | `finish.py <robe or coat>` | |
| All of the above | `run.sh robe 22000`, `run.sh coat 15000` | about 2 minutes each |
| Into the game | `game.sh` (runs `tools/build_class_look.gd`) | `assets/characters/hero/cloth/hero_mystic_hd.scn`, `hero_vanguard_hd.scn` |

The Vanguard's mail, hose and forearm steel are cut from the Norman mail set. What armor hides, and the default face: `hero_mystic_hd.gd`, `hero_vanguard_hd.gd`.
Look at the result: `gsee.sh visual_martial a stand` (also close, move, live, armor, weapons) with `KINGDOM_CLASS=class_lamplighter` or `class_bulwark`; fights: `fight.sh`; checks: `chk.sh`.
