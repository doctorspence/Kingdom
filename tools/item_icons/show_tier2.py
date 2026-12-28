"""A labelled picture of the 12 tier 2 weapons, laid out four to a row.
uv run --with pillow --with numpy python tools/item_icons/show_tier2.py <folder with tier2.png + .json> <out.png>"""
import json, sys
from pathlib import Path
from PIL import Image, ImageDraw, ImageFont

src, out = Path(sys.argv[1]), sys.argv[2]
ROWS = [('unsworn_longsword', 'Unsworn Longsword', 'Knight'), ('unsworn_shield', 'Unsworn Shield', 'Knight'), ('unsworn_greatsword', 'Unsworn Greatsword', 'Knight'),
        ('reaver_greataxe', "Reaver's Greataxe", 'Barbarian'), ('reaver_axe', "Reaver's Axe", 'Barbarian'), ('reaver_maul', "Reaver's Maul", 'Barbarian'),
        ('hartshorn_longbow', 'Hartshorn Longbow', 'Archer'), ('hartshorn_shortbow', 'Hartshorn Shortbow', 'Archer'), ('hartshorn_spear', 'Hartshorn Spear', 'Archer'),
        ('sootsteel_dagger', 'Sootsteel Dagger', 'Assassin'), ('sootsteel_hooked_knife', 'Sootsteel Hooked Knife', 'Assassin'), ('sootsteel_shortsword', 'Sootsteel Shortsword', 'Assassin')]
S = 720
im = Image.open(src / 'tier2.png').convert('RGBA')
info = json.loads((src / 'tier2.json').read_text())
px = im.width / info['size'][0]
sheet = Image.new('RGBA', (S * 4, S * 3), (50, 47, 42, 255))
d = ImageDraw.Draw(sheet)
big, small = ImageFont.truetype('georgiab.ttf', 36), ImageFont.truetype('georgiab.ttf', 27)
for n, (id_, name, path) in enumerate(ROWS):
    x, y, w, h = info['items']['item_' + id_]
    m = .12
    p = im.crop((int((x - m) * px), int((y - m) * px), int((x + w + m) * px), int((y + h + m) * px)))
    p = p.crop(p.getbbox())
    if 'shield' not in id_:
        p = p.rotate(-45, Image.BICUBIC, expand=True)
        p = p.crop(p.getbbox())
    k = min((S - 60) / p.width, (S - (130 if 'shield' in id_ else 90)) / p.height)
    p = p.resize((int(p.width * k), int(p.height * k)), Image.LANCZOS)
    cx, cy = n % 4 * S, n // 4 * S
    sheet.alpha_composite(p, (cx + (S - p.width) // 2 + 10, cy + S - p.height - 25))
    d.text((cx + 26, cy + 20), name, font=big, fill=(232, 220, 190))
    d.text((cx + 26, cy + 66), path, font=small, fill=(160, 140, 105))
sheet.convert('RGB').save(out)
