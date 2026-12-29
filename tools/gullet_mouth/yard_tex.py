"""Surfaces of the cart and stores at the Gullet's mouth: bark, pale hewn wood, end grain, old iron, sackcloth.
   python tools/keep/keep.py py tools/gullet_mouth/yard_tex.py"""
from surface import *
O = "res://assets/quarry_mouth/yard/"

def cracks(n, seed, count, lo, hi, width):   # long wandering splits running down the picture (the grain)
    # (boards themselves use the scanned oak; these splits are for the hewn wood)
    r = rng(seed)
    def go(d, s):
        for _ in range(count):
            x, y, L = r.random() * n, r.random() * n, r.uniform(lo, hi) * n
            pts = []; dx = 0
            for k in range(13):
                dx += r.uniform(-1, 1) * n * .0035; pts.append((x + dx, y + L * k / 12))
            w = width * r.uniform(.5, 1.6)
            for ox in (-n, 0, n):
                for oy in (-n, 0):
                    for k in range(12):
                        t = 1 - abs(k - 5.5) / 6.2
                        d.line([((pts[k][0] + ox) * s, (pts[k][1] + oy) * s), ((pts[k + 1][0] + ox) * s, (pts[k + 1][1] + oy) * s)], fill=255, width=max(1, int(w * t * s)))
    return draw((n, n), 3, go)

# --- bark: narrow upright plates parted by short cracks, a calm brown-grey
m = 1024
ids, edge = cells((m // 6, m), 170, 31, relax=1)
up = lambda a: np.asarray(Image.fromarray(a.astype(np.float32), "F").resize((m, m), Image.BILINEAR))
edge = up(edge); tone = up(per(ids, 32))
wx = (cloud((m, m), 33, 1.3, 8, 90) - .5) * 16
edge = warp(edge, wx, 0 * wx); tone = warp(tone, wx, 0 * wx)
crack = step(3.5, .3, edge) * step(.3, .6, cloud((m, m), 37, 1.6, 4, 40))
s = cloud((m, m), 34, .9, 10, 300, stretch=(8, 1)); g = cloud((m, m), 35, .8, 40)
col = lerp(rgb("#675a4b"), rgb("#7d7262"), np.clip(tone * .7 + (s - .5) * .8 + .15, 0, 1)[..., None])
col = paint(col, rgb("#8d877a"), step(.52, .8, cloud((m, m), 36, 1.8, 2, 30)) * .45)
col = paint(col * (.86 + .28 * g)[..., None], rgb("#3d3024"), crack * .7)
h = np.clip(.55 + .12 * step(0, 6, edge) + .3 * (s - .5) + .15 * (g - .5) - .3 * crack, 0, 1)
save_set(O + "bark", np.clip(col, 0, 1), h, metres=1.0, depth=.02, rough=.92)

# --- freshly hewn points: pale, the axe's long facets
n = 512
s = warp(cloud((n, n), 41, 1.0, 4, 200, stretch=(10, 1)), (cloud((n, n), 42, 2.0, 1, 8) - .5) * 20, np.zeros((n, n)))
ids, edge = cells((n // 4, n), 40, 43, relax=1)
up = lambda a: np.asarray(Image.fromarray(a.astype(np.float32), "F").resize((n, n), Image.BILINEAR))
fac = up(per(ids, 44)); cr = cracks(n, 45, 40, .08, .35, 2.2)
col = lerp(rgb("#8a6c48"), rgb("#c2a981"), np.clip(fac * .6 + (s - .5) * 1.3 + .2, 0, 1)[..., None])
col = paint(col, rgb("#6a5640"), step(.55, .8, cloud((n, n), 46, 1.7, 2, 40)) * .7)
col = paint(col * (.88 + .24 * cloud((n, n), 47, .8, 30))[..., None], rgb("#2c2014"), cr)
h = np.clip(.5 + .3 * (fac - .5) + .25 * (s - .5) - .4 * cr, 0, 1)
save_set(O + "hewn", np.clip(col, 0, 1), h, metres=.6, depth=.008, rough=.82)

# --- end grain: rings about the middle of the picture, 0.6 m a repeat
y, x = np.mgrid[0:n, 0:n] - n / 2 + .5
wx = (cloud((n, n), 51, 2.0, 1, 12) - .5) * 40; wy = (cloud((n, n), 52, 2.0, 1, 12) - .5) * 40
r = np.hypot(x + wx, y + wy); a = np.arctan2(y, x)
ring = .5 + .5 * np.sin(r / 6.5 + 2 * cloud((n, n), 53, 1.5, 3, 40))
col = lerp(rgb("#66503a"), rgb("#ab9270"), step(.15, .9, ring)[..., None])
split = np.zeros((n, n))
for k, (ang, L) in enumerate(((.3, 150), (2.2, 110), (3.9, 180), (5.3, 90))):
    da = np.angle(np.exp(1j * (a - ang + .02 * np.sin(r / 11 + k))))
    split = np.maximum(split, step(4.0, 1.0, np.abs(da) * r) * step(L, L * .4, r))
col = paint(col * (.85 + .3 * cloud((n, n), 54, .8, 30))[..., None], rgb("#24180f"), split)
h = np.clip(.5 + .2 * ring - .5 * split, 0, 1)
save_set(O + "endgrain", np.clip(col, 0, 1), h, metres=.6, depth=.006, rough=.85)

# --- iron left out: near black, brown with rust in patches
pat = cloud((n, n), 61, 1.6, 2, 80); g = cloud((n, n), 62, .7, 30)
col = lerp(rgb("#302d2b"), rgb("#41322a"), step(.55, .75, pat)[..., None]) * (.75 + .5 * g)[..., None]
h = np.clip(.5 + .4 * (g - .5) + .3 * (pat - .5), 0, 1)
save_set(O + "iron", np.clip(col, 0, 1), h, metres=.5, depth=.004, rough=.62, metal=np.clip(.65 - step(.45, .68, pat) * .5, 0, 1))

# --- sackcloth: a coarse plain weave, 0.3 m a repeat
y, x = np.mgrid[0:n, 0:n].astype(float)
k = 2 * np.pi * 40 / n
x2 = x + (cloud((n, n), 71, 1.6, 4, 60) - .5) * 14; y2 = y + (cloud((n, n), 72, 1.6, 4, 60) - .5) * 14
wa = np.abs(np.sin(x2 * k / 2)); we = np.abs(np.sin(y2 * k / 2)); over = (np.floor(x2 * k / (2 * np.pi)) + np.floor(y2 * k / (2 * np.pi))) % 2
h = np.where(over > 0, wa ** .6 * (.6 + .4 * we), we ** .6 * (.6 + .4 * wa))
h = np.clip(h * .85 + .3 * (cloud((n, n), 73, .8, 40) - .5), 0, 1)
col = lerp(rgb("#4f3d27"), rgb("#b39566"), np.clip(h, 0, 1)[..., None]) * (.82 + .36 * cloud((n, n), 74, 1.4, 3, 90))[..., None]
save_png(O + "cloth_c.png", np.clip(col, 0, 1))   # laid round the sacks by carved.gdshader
