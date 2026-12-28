"""The Throne Hall's inlay: mosaic bands, two fields, marbles. Every small stone has its own tone, polish and tilt.   keep.py py tools/keep/pieces/k4_floor.py"""
from surface import *
O = "res://assets/castle/keep/k4/floor_"
PAL = np.stack([rgb(c) for c in ("#D9D1BB", "#8C2A2E", "#4C5866", "#C09A4C", "#26282E", "#A9A493", "#6E1E24")]); IV, RD, SL, GD, CO, GR, DR = range(7)
def stones(ids, pal, seed, tone=.30, tilt=.10, gone=.012):   # ids: a number per stone; pal: its colour. Drawn at twice the size, shrunk here. Returns colour, roughness, normal
    u, inv = np.unique(ids, return_inverse=True); inv = inv.reshape(ids.shape); r = rng(seed); n = len(u); h, w = ids.shape
    gap = np.zeros(ids.shape, bool)
    for a, k in ((0, 1), (1, 1), (0, 2), (1, 2)): gap |= np.roll(ids, k, a) != ids
    miss = r.random(n) < gone; tn = 1 + tone * (r.random(n) - .5) * 2; warm = (r.random(n) - .5) * .10
    vein = cloud((h, w), seed + 1, 1.5, 6); c = PAL[pal] * tn[inv][..., None]; c = c * (1 + np.stack([warm, 0 * warm, -warm], -1)[inv]) * (.72 + .56 * vein)[..., None]
    mort = np.array([.115, .10, .085]); m = gap | miss[inv]; c[m] = mort * (.7 + .6 * vein[m])[:, None]
    ro = (.10 + .22 * r.random(n)**2)[inv]; ro[m] = .92; tx, ty = ((r.random((2, n)) - .5) * 2 * tilt); nx, ny = tx[inv], ty[inv]; g = gaussian_filter(m.astype(np.float32), 1.6, mode="wrap")
    nx = nx + (np.roll(g, -1, 1) - np.roll(g, 1, 1)) * 1.6; ny = ny - (np.roll(g, -1, 0) - np.roll(g, 1, 0)) * 1.6
    half = lambda a: a.reshape(h // 2, 2, w // 2, 2, *a.shape[2:]).mean((1, 3)); nn = np.stack([nx, ny, np.ones_like(nx)], -1); nn /= np.linalg.norm(nn, axis=-1, keepdims=True)
    return half(c.astype(np.float32)), half(ro.astype(np.float32)), half(nn.astype(np.float32))
def save(name, c, r, n): save_png(O + name + "_c.png", np.dstack([c, r])); save_png(O + name + "_n.png", n * .5 + .5, normal=True); print("made", name, c.shape, flush=True)
def ix(*a): r = np.zeros(np.broadcast(*a).shape, np.int64); 
def key(*a):
    r = 0
    for v in a: r = r * 1009 + np.asarray(v, np.int64) + 7
    return r
# --- eight bands, 2048 x 256 each: an ivory edge, 224 of mosaic, an ivory edge
H, W = 512, 4096; G = 40; Y, X = np.mgrid[0:H, 0:W]; y = Y - G; hh = H - 2 * G
def tiers(n, cols, w):   # rows of standing and hanging triangles
    t = np.clip(y * n // hh, 0, n - 1); f = (y - t * hh / n) / (hh / n); q = X / w + .5 * (t % 2); c = np.floor(q); lx = q - c; up = np.abs(lx - .5) * 2 < f; side = np.where(up, 0, np.where(lx < .5, 1, 2)); c2 = np.where(side == 1, c - 1, c)
    pal = np.where(up, np.array(cols)[(t * 2 + (c.astype(int) % 2)) % len(cols)], IV); return key(t, np.where(up, c, c2 + 5000), up), pal
def onpoint(s, cols):   # little squares standing on their corners
    a, b = np.floor((X + y) / s).astype(int), np.floor((X - y) / s).astype(int); return key(a, b), np.array(cols)[(a + 2 * b) % len(cols)]
def stars(s):   # eight-pointed stars in squares
    a, b = np.floor(X / s), np.floor(y / s); u, v = np.abs((X / s - a) * 2 - 1), np.abs((y / s - b) * 2 - 1); big, sm = np.maximum(u, v), np.minimum(u, v)
    d1 = big; d2 = (u + v) / 1.35; star = np.minimum(d1, d2) < .56; core = (u + v) < .42; corner = u + v > 1.42; sx, sy = (X / s - a) > .5, (y / s - b) > .5; oct_ = np.where(u > v, 0, 1) + 2 * sx + 4 * sy
    p = np.where(core, RD, np.where(star, GD, np.where(corner, IV, np.where((a + b) % 2 == 0, SL, DR)))); return key(a, b, np.where(core, 0, np.where(star, 1 + oct_ * 0 + (np.arctan2((y / s - b) - .5, (X / s - a) - .5) // (np.pi / 4)), np.where(corner, 20 + oct_, 40 + oct_)))), p
def lozenges(w, c1, c2):   # tall lozenges cut in four, on a ground of triangles
    a = np.floor(X / w); u = (X / w - a) * 2 - 1; v = y / hh * 2 - 1; d = np.abs(u) + np.abs(v); q = (u > 0) + 2 * (v > 0); ins = d < 1; mid = d < .42; k = np.floor((1 - d) * -4)
    return key(a, q, np.where(mid, 9, np.where(ins, 1 + (d > .72), 3 - k)), 0), np.where(mid, IV, np.where(ins, np.where(d > .72, c2, c1), np.where((k + q) % 2 == 0, SL, IV)))
def guilloche(per):   # two strands plaited round discs
    v = (y - hh / 2) / (hh / 2); ph = X / per * np.pi; s1, s2 = .66 * np.cos(ph), -.66 * np.cos(ph); wd = .17 * np.sqrt(1 + (.66 * np.sin(ph) * np.pi * hh / 2 / per)**2); a1, a2 = np.abs(v - s1) < wd, np.abs(v - s2) < wd; over = np.sin(ph) > 0
    k = np.round(X / per); r = np.hypot((X - k * per) / (hh / 2), v); disc = r < .36; ring = r < .43; seg = np.floor(X / 74); t = 34; gx, gy = np.floor(X / t), np.floor(y / t); tr = ((X / t - gx) + (y / t - gy)) > 1; p = np.where((gx + gy) % 2 == 0, np.where(tr, GD, CO), np.where(tr, CO, DR)); i = key(gx, gy, tr, 3)
    p = np.where(ring, IV, p); i = np.where(ring, key(k, 11, 0, 5), i); p = np.where(disc, np.where(k % 2 == 0, RD, SL), p); i = np.where(disc, key(k, 12, 0, 5), i)
    for a, n in ((np.where(over, a1, a2), np.where(over, 1, 2)), (np.where(over, a2, a1), np.where(over, 2, 1))): p = np.where(a, IV, p); i = np.where(a, key(seg, n, 0, 6), i)
    return i, p
rows = [tiers(3, [RD, RD, SL, SL, GD, GD], 128), stars(hh // 3 if False else 216), stars(216), guilloche(512), onpoint(64, [RD, IV, GD, IV]), onpoint(64, [SL, IV, DR, IV]), lozenges(256, RD, GD), lozenges(512, DR, GD)]
cs, rs, ns = [], [], []
for k, (i, p) in enumerate(rows):
    e = (y < 0) | (y >= hh); i = np.where(e, key(np.floor((X + (y < 0) * 300) / (4096 / 9)), (y < 0), 99, 1), i); p = np.where(e, IV, p); c, r, n = stones(i, p.astype(int), 40 + k); cs.append(c); rs.append(r); ns.append(n)
save("strips", np.concatenate(cs), np.concatenate(rs), np.concatenate(ns))
# --- the two fields, 1024 = 2 m: great slabs in a net of small stones
def net(turn, slab, slab2, small, cross, seed, wd):
    N = 2048; Y, X = np.mgrid[0:N, 0:N]; s, t = ((X + Y).astype(float), (X - Y).astype(float)) if turn else (X.astype(float), Y.astype(float)); L = 1024
    a, b = np.floor(s / L + .5), np.floor(t / L + .5); u, v = s - a * L, t - b * L; bu, bv = np.abs(u) < wd, np.abs(v) < wd; both = bu & bv; g = wd * 2 / 1.0; k = L / round(L / g)
    along, off = np.where(bu, t, s), np.where(bu, u, v); c = np.floor(along / k); f = along / k - c; o = off / (2 * wd) + .5; d1, d2 = f > o, f > 1 - o; q = d1 * 1 + d2 * 2; pal = np.where((q == 0) | (q == 3), np.array(small)[(c.astype(int)) % len(small)], IV); ids = key(np.where(bu, a, b + 300), c, q, bu)
    sa, sb = np.floor(s / L), np.floor(t / L); pal = np.where(bu | bv, pal, np.where((sa + sb) % 2 == 0, slab, slab2)); ids = np.where(bu | bv, ids, key(sa, sb, 0, 77)); r = np.abs(u) + np.abs(v)
    ids = np.where(both, np.where(r < wd * .95, key(a, b, 1, 78), key(a, b, 2 + (u > 0) + 2 * (v > 0), 78)), ids); pal = np.where(both, np.where(r < wd * .95, cross, IV), pal)
    # ids must come round: number the lattice modulo the picture
    m = 2048 // L * (2 if turn else 1); return ids, pal.astype(int), seed
def seamless(turn, *a):
    i, p, s = net(turn, *a); N = 2048
    # stones that meet over the picture's edge get one number: compare the first and last rows and columns
    par = {}
    def f(x):
        while par.get(x, x) != x: x = par[x]
        return x
    for u, v in list(zip(i[0], i[-1])) + list(zip(i[:, 0], i[:, -1])):
        a, b = f(u), f(v)
        if a != b: par[a] = b
    big = {k: f(k) for k in par}; o = i.copy()
    for k, v in big.items(): o[i == k] = v
    return stones(o, p, s, tone=.16, tilt=.035, gone=.01)
save("dark", *seamless(True, SL, CO, [GD, RD], RD, 71, 44))
save("pale", *seamless(False, GR, IV, [SL, RD, SL, GD], DR, 72, 40))
# --- marbles: R veined ivory, G porphyry's speckle, B slate, A cracks
n = 1024; a = cloud((n, n), 1, 1.9); w1 = (cloud((n, n), 2, 2.0) - .5) * 260; w2 = (cloud((n, n), 3, 2.0) - .5) * 260; v = warp(cloud((n, n), 4, 2.2, 2), w1, w2); vein = np.exp(-((v - .5) / .012)**2) * cloud((n, n), 5, 1.6); r = np.clip(.62 + .5 * (a - .5) - .75 * vein + .10 * (cloud((n, n), 6, .8, 20) - .5), 0, 1)
i, d = cells((n, n), 2600, 9, 1); sp = (per(i, 3) > .62) & (d > 2.4 + 3 * per(i, 4)); g = np.clip(.40 + .16 * (cloud((n, n), 7, 1.4) - .5) + .42 * gaussian_filter(sp.astype(np.float32), .8, mode="wrap") * (.4 + .6 * per(i, 5)), 0, 1)
b = np.clip(.48 + .55 * (cloud((n, n), 8, 1.6, 2, 1e9, (3, 1)) - .5) + .16 * (cloud((n, n), 10, .6, 30) - .5), 0, 1)
i2, d2 = cells((n, n), 14, 12, 1); d2 = warp(d2, (cloud((n, n), 13, 1.8, 3) - .5) * 90, (cloud((n, n), 14, 1.8, 3) - .5) * 90); cr = np.exp(-(d2 / 1.3)**2) * step(.52, .62, cloud((n, n), 15, 2.0, 1))
save_png(O + "marble.png", np.dstack([r, g, b, cr])); print("made marble")
