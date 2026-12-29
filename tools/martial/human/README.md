# The Martial's head, hair and hands (2026-12-29)

Working folder with all data: `F:/Kingdom-Martial-source/human_dec29` (these scripts are copies; they read `../work`, the first model's folder).

| Step | Script | Makes |
|---|---|---|
| Scan fitted to our head | `lpsreg.py`, `uvfix.py`, `height.py`, `clean.py`, `clean2.py` | skin colour and relief without baked light, stubble and brows |
| Shape, sliders | `geom.py` | `head2.pkl` |
| Layout and transfer | `atlas.py`, `maps.py`, `ao_in.py`, `bake_ao.py` (Blender) | work maps, 4096 wide |
| Skin pictures | `skin.py`, `pores.py` | head colour, relief, roughness, marks |
| Eyes, lashes | `eyes.py` | `eyes2.pkl` |
| Hair, brows, beards | `hairgen2.py` (`tex`: also the pictures of the locks) | `hair2.pkl` |
| Hands, neck | `body.py` | `body2.pkl`, body skin |
| Into the game | `rebuild.sh` (`export_head.py`, then `tools/build_martial_head.gd`) | `martial_face.res`, `hero_martial.scn` |

Look at the result: `insp.sh <tag> <picture> <columns> <views...>`, `port.sh <picture> <tag> <face codes...>`, `choices.py`, `sheets.py`.

Another character: a new `who` shape and skin tint give a new man on the same mesh, rig, shaders and hair.
Hair styles are one line each in `STY` in `hairgen2.py`; brows in `BROWS`.
