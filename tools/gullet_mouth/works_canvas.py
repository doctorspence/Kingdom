"""Grey, weathered tent canvas from the yard's sacking: the weave kept, the brown taken out, rain stains and mildew.
   python tools/keep/keep.py py tools/gullet_mouth/works_canvas.py"""
import numpy as np
from PIL import Image
a = np.asarray(Image.open("assets/quarry_mouth/yard/cloth_c.png").convert("RGB"), dtype=np.float32) / 255
h, w = a.shape[:2]
lum = a @ np.array([.3, .6, .1])
lum = 0.66 + (lum - lum.mean()) * 0.6
def soft(scale, seed):
    r = np.random.default_rng(seed).random((scale, scale)).astype(np.float32)
    r = np.tile(r, (3, 3))
    big = np.asarray(Image.fromarray((r * 255).astype(np.uint8)).resize((w * 3, h * 3), Image.BICUBIC), dtype=np.float32) / 255
    return big[h:2 * h, w:2 * w]
stain = np.clip((soft(5, 1) * .7 + soft(17, 2) * .3 - .45) * 2.6, 0, 1)
mild = np.clip((soft(23, 3) * .6 + soft(61, 4) * .4 - .55) * 3.0, 0, 1)
col = lum[..., None] * np.array([1.03, .99, .9])
col *= 1 - stain[..., None] * np.array([.11, .14, .18])
col *= 1 - mild[..., None] * np.array([.16, .13, .15])
Image.fromarray((np.clip(col, 0, 1) * 255).astype(np.uint8)).save("assets/quarry_mouth/works/canvas.png")
