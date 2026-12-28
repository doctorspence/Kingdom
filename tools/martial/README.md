# How the Martial's model is made

The body, clothes, hair and textures of the Martial (`class_headsman`) are made by the scripts in `pipeline/`
(Python with numpy, scipy, Pillow; `bake.py` runs in Blender through `bl.sh`). They read and write their working files
next to themselves, so they run from the working folder, not from here. The working folder with every step's data is
kept outside the repository: `F:/Kingdom-Martial-source/work`.

After changing the clothes: `kit.py`, `legs.py`, `rig.py`, `final.py`, then `bl.sh bake.py -- cloth` (or `gear`, `skin`),
`paint.py cloth` (or `gear`, `skin`), `export_game.py`. After changing the head or hair: `head0.py`, `hairgen.py`,
`final.py`, bake and paint `skin`, `export_game.py`.

Then pack it for the game (run twice, with a Godot import between, when textures changed):

    Godot_console --headless --path . --script res://tools/build_martial.gd -- <working folder>

`export_rig.gd` writes the game skeleton and test poses the scripts fit everything to.

Checks: `cape_check` (cloak), `grip_check` (fingers round a handle), `armor_body_check`, `face_check`; pictures:
`visual_martial`; body showing through armor: `armor_poke_shots` + `find_pokes.py`.

The bare anatomy under the sculpt is from Blender Studio's Human Base Meshes (CC0, see `assets/CREDITS.md`).
