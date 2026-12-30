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
| All of the above | `run.sh robe 24000`, then `run.sh hood_up 5200` and `run.sh hood_down 5200` (they lie on the finished robe), `run.sh coat 15000` | about 2 minutes each |
| Into the game | `game.sh` (runs `tools/build_class_look.gd`) | `assets/characters/hero/cloth/hero_mystic_hd.scn`, `hero_vanguard_hd.scn` |

The Vanguard's mail, hose and forearm steel are cut from the Norman mail set. What armor hides, and the default face: `hero_mystic_hd.gd`, `hero_vanguard_hd.gd`.
Look at the result: `gsee.sh visual_martial a stand` (also close, move, live, armor, weapons) with `KINGDOM_CLASS=class_lamplighter` or `class_bulwark`; fights: `fight.sh`; checks: `chk.sh`.

**The Mystic's habit (2026-12-29, from the owner's pictures):** a loose habit of undyed herringbone wool with wide sleeves. `finish.py robe` also makes the linen undersleeves, the rope and the wooden cross. The two hoods (`hood_up`, `hood_down`) are pieces of their own; which one shows is the "hood" choice in `style_kit.gd` (creation screen, and the button on the character screen).
Where the sleeves hang free of the body they are told apart from it by what they are joined to, not by where they are, or they stretch across the waist. The back of the skirt follows the calf, or a bent knee comes through it.
