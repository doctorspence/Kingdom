"""Copies the painted item sheets for the shop, without the stray half-clear specks round the items.
  python clean_icons.py <folder with gear/clothes/weapons/symbols.png> <out folder>
"""
import sys
import numpy as np
from PIL import Image
from scipy.ndimage import label

for n in ('gear', 'clothes', 'weapons', 'symbols'):
    a = np.array(Image.open(f'{sys.argv[1]}/{n}.png').convert('RGBA'))
    al = a[..., 3].astype(float)
    al = np.clip((al - 40) / 215 * 1.0, 0, 1) * 255
    parts, k = label(al > 60)
    size = np.bincount(parts.ravel())
    speck = (size < 60)
    speck[0] = False
    al[speck[parts]] = 0
    a[..., 3] = al.astype(np.uint8)
    a[al == 0] = 0
    Image.fromarray(a).save(f'{sys.argv[2]}/{n}.png', optimize=True)
    print(n, k)
