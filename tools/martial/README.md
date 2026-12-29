# How the Martial's model is made

The body, clothes, hair and textures of the Martial (`class_headsman`) are made by the scripts in `pipeline/`
(Python with numpy, scipy, Pillow; `bake.py` runs in Blender through `bl.sh`). They read and write their working files
next to themselves, so they run from the working folder, not from here. The working folder with every step's data is
kept outside the repository: `F:/Kingdom-Martial-source/work`.

The scripts run in this order after a change to the clothes: `kit.py`, `legs.py`, `rig.py`, `final.py`, then `bl.sh bake.py -- cloth` (or `gear`, `skin`),
`paint.py cloth` (or `gear`, `skin`), `export_game.py`. After changing the head or hair: `head0.py`, `hairgen.py`,
`final.py`, bake and paint `skin`, `export_game.py`. For hair alone: `hairtex.py`, `hairgen.py`, `export_game.py`. `dye.py` makes the maps that say which cloth takes which dye.

Then pack it for the game (run twice, with a Godot import between, when textures changed):

    Godot_console --headless --path . --script res://tools/build_martial.gd -- <working folder>

`chunky.py` (used by `export_game.py`) holds the exaggerated shapes: how much bigger hands, bracers, boots, shoulders and belt kit are.
Its numbers can be changed without baking again. `paint.py` holds all colours, wear, stains, patches and painted light.

`export_rig.gd` writes the game skeleton and test poses the scripts fit everything to.

Checks: `cape_check` (cloak), `grip_check` (fingers round a handle), `armor_body_check`, `face_check`; pictures:
`visual_martial`; body showing through armor: `armor_poke_shots` + `find_pokes.py`.

The bare anatomy under the sculpt is from Blender Studio's Human Base Meshes (CC0, see `assets/CREDITS.md`).

## The faces and the strand hair

The faces have the shape of real scanned people (USC ICT-FaceKit, MIT). `ictload.py`, `reg.py`, `reg2.py` lay the scan model on our head,
`scan.py` picks the people (`HERO` = the default man, `WHO` = the ten head shapes) and moves our head into their shape. `mhload.py`, `mhfit.py`
find the same places on MakeHuman's head, so its skin photos (`scan.py photo`, used by `paint.py`) and its hair and eyebrows (`mhair.py`) land right.
`beardtex.py` draws the single hairs of the beards. `tear.py` finds every spot where the face is torn: run it after any change to a face.
The downloads are in `F:/Kingdom-Martial-source/downloads`.

## The knight's plate and the 12th century mail

`plate/` makes two armor sets fitted to his body, painted by code, no downloaded parts: `knight.py` (breastplate, spaudlers, great helm, leg plates)
and `mail.py` (long split mail shirt over a quilted coat, mail hood with a nose-guard helmet, mail hose; uses the helpers in `knight.py`).
`set_build.sh knight` or `set_build.sh mail` runs every step: shape, `pack.py`, `ao.py` (Blender shadows), `paint.py`, then `tools/build_knight_plate.gd`.
They run from the working folder (body measurements in `body.npz`); a copy with that data: `F:/Kingdom-Martial-source/plate_dec28/mail_fuller_dec29`.

The armor is slimmer than the body on purpose: the game hides the body under it (`hero_bare.gd` COVERS, COVERS_ALSO). The numbers that make it wide or
narrow are the `slim` tables. Boots end at the ankle under the leg plates and the mail hose (`character_model.gd` CLOSED_GREAVES).
On the slender body these pieces wear the older slender fits (`character_model.gd` SLENDER_FIT).

## Finer head, hair and hands

The head, eyes, hair and hands in the game now come from `human/` (see `human/README.md`); the clothes and the body still come from `pipeline/`.
