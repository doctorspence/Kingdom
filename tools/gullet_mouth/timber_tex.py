"""End grain for the Gullet mouth's timber (the sides are Poly Haven's rough_wood, CC0)."""
from surface import *
from PIL import Image
OUT = "res://assets/quarry_mouth/timber/"
# --- end grain: one cut face, rings round the heart, checks running out from it -------------------------
n = 512; sh = (n, n); y, x = np.mgrid[0:n, 0:n].astype(np.float32)
dx, dy = x - n * .52, y - n * .47
a = np.arctan2(dy, dx); d = np.hypot(dx, dy) * (1 + (cloud(sh, 21, 2.0, 1, 20) - .5) * .25)
rings = .5 + .5 * np.sin(d / 7.5 + (cloud(sh, 22, 1.8, 2, 40) - .5) * 7)
col = np.zeros(sh + (3,), np.float32) + rgb("a08f78")
col = paint(col, rgb("6f5b45"), step(.62, .95, rings) * .8)
col = paint(col, rgb("7e6348"), step(120, 40, d) * .55)
col = paint(col, rgb("8d8172"), step(.45, .75, cloud(sh, 23, 1.8, 2, 60)) * .55)
q = rng(24); crack = np.zeros(sh, np.float32)
for i in range(13):
    a0 = q.random() * 6.283; L0 = q.uniform(0, 40); L1 = q.uniform(90, 260 if i < 4 else 170); W = q.uniform(.012, .03) * (2.4 if i < 3 else 1)
    da = np.angle(np.exp(1j * (a - a0 + (cloud(sh, 25 + i, 2.0, 3, 30) - .5) * .35)))
    t = np.clip((d - L0) / (L1 - L0), 0, 1)
    crack = np.maximum(crack, np.clip(1.4 - np.abs(da) * d / (.3 + W * 200 * t**1.3), 0, 1) * ((d > L0) & (d < L1)))
col = paint(col, rgb("2a1f16"), crack * .9)
col = col * (1 + (cloud(sh, 26, .5, 60, 250) - .5)[..., None] * .3)
col = paint(col, rgb("4e4133"), step(185, 250, d) * .8)
hgt = np.clip(.55 + (rings - .5) * .18 - crack * .5 + (cloud(sh, 27, 1.2, 10, 120) - .5) * .2, 0, 1)
save_png(OUT + "endgrain_c.png", np.clip(col, 0, 1)); save_png(OUT + "endgrain_n.png", normals(hgt, .6, .008) * .5 + .5, normal=True)
print("timber textures made")
