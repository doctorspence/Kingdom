# Item pictures

Every item in the game has a picture here, modelled in code and rendered in Blender.
The look the owner approved (2026-12-28): worn and muted, realistic proportions, upright and flat to the
viewer, no gold trim, no glossy outlines. They match what the item looks like in the game (mystic gear is plain blue wool).

- `kit.py`: materials (steel, iron, bronze, wood, leather, mail, wool...), shapes, light and camera.
- `weapons.py`, `clothes.py`, `goods.py`: one block per item, `with item('item_id', cells wide, cells high):`.
- `pack.py`: trims the sheets into `assets/ui/shop/` and writes the table in `game/ui/shop_art.gd`.

Draft (half size, quick): `blender -b -P weapons.py -- C:/out/weapons.png 12 50`
Final: `blender -b -P weapons.py -- C:/out/weapons.png 40`, the same for `clothes` and `goods`, all into one folder, then
`uv run --with pillow --with numpy python tools/item_icons/pack.py C:/out`, and let Godot import.
