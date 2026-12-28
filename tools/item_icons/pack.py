"""Trim the rendered sheets, save them for the game and write the table in game/ui/shop_art.gd.
Sheets that are not in the folder keep the picture and the rows they have.
uv run --with pillow --with numpy python tools/item_icons/pack.py <folder with weapons/clothes/goods/tier2 .png + .json>"""
import json, re, sys
from pathlib import Path
import numpy as np
from PIL import Image

root = Path(__file__).resolve().parents[2]
src = Path(sys.argv[1])
gd = root / 'game/ui/shop_art.gd'
s = gd.read_text(encoding='utf-8')
rows = []
# 'armor' is laid out from the bag pictures of the knight's plate and the mail set (tools/martial/plate/icons_a.py, icons_b.py)
armor = set(re.findall(r'&"(\w+)": \[ARMOR', s))
for name in ('weapons', 'clothes', 'goods', 'tier2', 'armor'):
    if not (src / f'{name}.json').exists():
        rows += re.findall(rf'\t&"[^\n]*\[{name.upper()}, [^\n]*', s)
        continue
    im = Image.open(src / f'{name}.png').convert('RGBA')
    info = json.loads((src / f'{name}.json').read_text())
    px = im.width / info['size'][0]
    a = np.asarray(im)[..., 3]
    m = int(px * .14)   # shapes may lean a little out of their cells
    for id_, (x, y, w, h) in info['items'].items():
        if id_ in armor and name != 'armor':
            continue
        x0, y0 = max(int(x * px) - m, 0), max(int(y * px) - m, 0)
        part = a[y0:int((y + h) * px) + m, x0:int((x + w) * px) + m] > 10
        if not part.any():
            sys.exit(f'{id_} is empty')
        ys, xs = np.where(part.any(1))[0], np.where(part.any(0))[0]
        rows.append(f"\t&\"{id_}\": [{name.upper()}, Rect2({x0 + xs[0] - 1}, {y0 + ys[0] - 1}, {xs[-1] - xs[0] + 3}, {ys[-1] - ys[0] + 3})],")
    im.save(root / f'assets/ui/shop/{name}.png', optimize=True)
s = re.sub(r'const REGIONS := \{.*?\n\}\n', lambda _: 'const REGIONS := {\n' + '\n'.join(rows) + '\n}\n', s, flags=re.S)
gd.write_text(s, encoding='utf-8', newline='\n')
print(len(rows), 'pictures')
