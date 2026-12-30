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

**The Mystic's habit (2026-12-29, from the owner's pictures):** a loose habit of undyed herringbone wool with wide sleeves. `finish.py robe` also makes the linen undersleeves, and the rope. The two hoods (`hood_up`, `hood_down`) are pieces of their own; which one shows is the "hood" choice in `style_kit.gd` (creation screen, and the button on the character screen).
Where the sleeves hang free of the body they are told apart from it by what they are joined to, not by where they are, or they stretch across the waist. The back of the skirt follows the calf, or a bent knee comes through it.

**The hoods (2026-12-30)** no longer come from `cut.py`/`sim.py` but from `hood.py`: a rectangle of wool folded over the head, sewn up the back and onto the neckline, with extra length that rolls over the seam (`BO`, `BD`). Every point keeps its place in the pattern, which also gives the weave its direction. Settings used (environment variables), then `fine.py` (even finer cloth), `low.py` (shadows only) and `finish.py`:

- common: `NH=38 ND=28 Q=5 F=36 PC=0 D=.43 RX=.130 RB=.124 L=.56 PE=.25 SEED=7`
- raised (lies on the head, front edge at the hairline, hangs along the cheeks): `TAG=q3 SEED=7 ASY=.2 V=.25 G=.04 BV=.22 B=60 BO=.022 BD=.034 L=.46 D=.30 PC=.03 PE=.08 FZ=.092 FY=1.812 CM=1.835 W0=.088 WN=.35 ZD=.035 NH=38 ND=28 bl.sh hood.py -- up`, then `fine.py upq3 up 54 40 0.000001 14` (the last number evens the face edge). `D` is how deep the hood is cut: at .375 the front stood out like a tunnel. `CM` is the crown height: higher leaves a crease like a cap band.
- lowered: laid back from a raised hood made with `TAG=8 ASY=.2 V=.20 G=.20 B=60 FY=1.785 W0=.068 FZ=.185 Q=6 F=44`; then `TAG=8 B=400 G=0 bl.sh hood.py -- down` and `fine.py down8 down 54 40 0.000002`

Above about 45 x 34 points the cloth crumples into many small wrinkles and takes minutes; keep the simulation coarse and let `fine.py` smooth it.
