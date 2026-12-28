"""Turns the Blender render into painted artwork: brush-like patches (a Kuwahara filter),
a colour grade, soft vignette and a little canvas grain.
  python paint_finish.py <render.png> <out.png>
"""
import sys
import numpy as np
from PIL import Image
from scipy.ndimage import uniform_filter, gaussian_filter


def kuwahara(a, r):
    """Each pixel takes the calmest of the four patches around it."""
    lum = a.mean(2)
    size = r + 1
    off = r / 2
    best, var = None, None
    mean = np.stack([uniform_filter(a[..., c], size) for c in range(3)], 2)
    v = uniform_filter(lum ** 2, size) - uniform_filter(lum, size) ** 2
    o = int(round(off))
    total, weight = 0, 0
    for dy in (-o, o):
        for dx in (-o, o):
            m = np.roll(mean, (dy, dx), (0, 1))
            w = 1. / (1e-5 + np.roll(v, (dy, dx), (0, 1))) ** 1.6
            total = total + m * w[..., None]
            weight = weight + w[..., None]
    return total / weight


a = np.asarray(Image.open(sys.argv[1]).convert('RGB')).astype(np.float64) / 255
h, w, _ = a.shape
k = w / 1920
soft = kuwahara(kuwahara(a, max(2, round(4 * k))), max(2, round(3 * k)))
fine = kuwahara(a, 2)
yy, xx = np.mgrid[0:h, 0:w]
right = np.clip((xx / w - .54) / .03, 0, 1)[..., None]      # the frame stays crisp, the alcove is painted
p = fine * (1 - right) + (soft * .68 + fine * .32) * right
p += (p - np.stack([gaussian_filter(p[..., c], 6 * k) for c in range(3)], 2)) * .35
lum = p.mean(2, keepdims=True)
p = lum + (p - lum) * .92
p = p * np.array([1.0, .965, .84])
p = np.clip(p, 0, 1)
p = p * .86 + (p * p * (3 - 2 * p)) * .14
d = np.hypot((xx / w - .5) / .62, (yy / h - .47) / .68)[..., None]
p *= 1 - .55 * np.clip(d - .55, 0, 1) ** 1.4
rng = np.random.default_rng(3)
g = gaussian_filter(rng.normal(size=(h, w)), .8)[..., None]
p *= 1 + g * .035
Image.fromarray((np.clip(p, 0, 1) * 255 + .5).astype(np.uint8)).save(sys.argv[2])
