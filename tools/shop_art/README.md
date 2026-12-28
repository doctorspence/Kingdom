# The shop screen's pictures

`assets/ui/shop/backdrop.png` (frame, cells, alcove) and `scales.png` are rendered here. To change them:

1. `Godot_console.exe --headless --path . --script res://tools/shop_art/export_props.gd -- <folder>` writes the game's own barrels, weapons and so on as .glb files.
2. `blender -b -P tools/shop_art/build_shop_art.py -- <folder> render.png 72 100` renders the scene (1 to 3 minutes). `... 24 50` is a quick half-size draft; `... scales.png 64 100 scales` renders the scales.
3. `python tools/shop_art/paint_finish.py render.png assets/ui/shop/backdrop.png` gives it the painted finish (needs numpy, scipy, pillow).
4. Import: `Godot_console.exe --headless --path . --import`.

The cells, tabs and button bar are drawn into the picture: their positions at the top of `build_shop_art.py` must match the ones at the top of `game/ui/shop_panel.gd`.

`gear.png`, `clothes.png`, `weapons.png`, `symbols.png` are cleaned copies (`clean_icons.py`) of the painted item sheets made for the inventory in `assets/ui/armory`.

Checks: `shop_check` (pass/fail), `visual_shop` (pictures, needs a window).
