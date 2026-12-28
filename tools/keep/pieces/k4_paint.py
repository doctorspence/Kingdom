"""The Throne Hall's wall paintings: eight tall panels for the arcade's niches, two giants for the blind windows. English work of about 1170 in
manner: bands of colour, brown outlines, white lights. Helmed knights without names, a lion, a tree.   keep.py py tools/keep/pieces/k4_paint.py [niches|giants]"""
import sys, math
from surface import *
O = "res://assets/castle/keep/k4/"
hx = lambda s: tuple(int(s[i:i + 2], 16) for i in (1, 3, 5))
INK, IV, RD, DR, GD, BL, DB, GY, LG, OC, WH = map(hx, ("#2E1D16", "#DDD2B6", "#A03034", "#6A2024", "#C69A48", "#3F5D87", "#24344F", "#7C7F82", "#A9ABA8", "#B98A4A", "#EFE8D4"))
def dim(c, k): return tuple(int(max(0, min(255, v * k))) for v in c)
def curve(p, closed=True, n=10):   # a smooth line through points
    p = np.array(p, float); m = len(p); o = []
    for i in range(m if closed else m - 1):
        a, b, c, d = (p[(i + k) % m] if closed else p[min(max(i + k, 0), m - 1)] for k in (-1, 0, 1, 2)); t = np.linspace(0, 1, n, endpoint=False)[:, None]
        o.append(.5 * ((2 * b) + (c - a) * t + (2 * a - 5 * b + 4 * c - d) * t**2 + (3 * b - a - 3 * c + d) * t**3))
    if not closed: o.append(p[-1:])
    return np.concatenate(o)
class Panel:
    def __init__(s, w, h, px, bg): s.w, s.h, s.px = w, h, px; s.im = Image.new("RGB", (int(w * px), int(h * px)), bg); s.d = ImageDraw.Draw(s.im); s.o = (0, 0, 1.0, 1)
    def P(s, pts): ox, oy, k, f = s.o; return [((s.w / 2 + ox + x * k * f) * s.px, (s.h - oy - y * k) * s.px) for x, y in pts]
    def L(s, l): return max(1, int(l * s.o[2] * s.px))
    def blob(s, pts, fill, line=INK, lw=.014, smooth=True):
        q = s.P(curve(pts) if smooth else pts)
        if fill: s.d.polygon(q, fill=fill)
        if line: s.d.line(q + q[:2], fill=line, width=s.L(lw), joint="curve")
    def line(s, pts, col=INK, lw=.010, smooth=True): s.d.line(s.P(curve(pts, False) if smooth else pts), fill=col, width=s.L(lw), joint="curve")
    def dot(s, x, y, r, col, line=None, lw=.01):
        (a, b), = s.P([(x, y)]); q = r * s.o[2] * s.px
        if line: e = lw * s.o[2] * s.px; s.d.ellipse([a - q - e, b - q - e, a + q + e, b + q + e], fill=line)
        s.d.ellipse([a - q, b - q, a + q, b + q], fill=col)
    def limbs(s, ls, fill, line=INK, lw=.013):   # thick limbs that melt into one body: outlines first, then the colour
        for e, c in ((lw, line), (0, fill)):
            for pts, r0, r1 in ls:
                q = curve(pts, False, 24); n = len(q)
                for i, (x, y) in enumerate(q): s.dot(x, y, r0 + (r1 - r0) * i / (n - 1) + e, c)
    def rect(s, x0, y0, x1, y1, col): a, b = s.P([(x0, y0), (x1, y1)]); s.d.rectangle([min(a[0], b[0]), min(a[1], b[1]), max(a[0], b[0]), max(a[1], b[1])], fill=col)
    def pattee(s, x, y, r, col, line=None):
        for k in range(4):
            c, n = math.cos(k * math.pi / 2), math.sin(k * math.pi / 2); s.blob([(x + u * c - v * n, y + u * n + v * c) for u, v in ((.04 * r, .16 * r), (r, .46 * r), (r * .93, 0), (r, -.46 * r), (.04 * r, -.16 * r))], col, line, .008, False)
def star(p, x, y, r, col):
    q = []
    for k in range(16): a = k * math.pi / 8 + .2; rr = r if k % 2 == 0 else r * .42; q.append((x + math.cos(a) * rr, y + math.sin(a) * rr))
    p.blob(q, col, None, 0, False)
def device(p, kind, cx, top, w, h, a, b):   # what a shield shows
    if kind == 0: p.pattee(cx, top - h * .34, w * .40, b)
    elif kind == 1:
        for k in range(3): y = top - h * (.20 + .20 * k); p.blob([(cx - w * .5, y - .10), (cx, y), (cx + w * .5, y - .10), (cx + w * .5, y - .18), (cx, y - .08), (cx - w * .5, y - .18)], b, None, 0, False)
    elif kind == 2:
        for i in range(5):
            for j in range(9):
                if (i + j) % 2: s = w / 4.4; x, y = cx + (i - 2) * s, top - (j + .5) * s; p.blob([(x, y + s / 2), (x + s / 2, y), (x, y - s / 2), (x - s / 2, y)], b, None, 0, False)
    elif kind == 3:
        p.rect(cx - .035, top - h * .97, cx + .035, top + .02, b)
        for k in range(8): g = k * math.pi / 4 + .39; p.line([(cx, top - h * .34), (cx + math.cos(g) * w * .42, top - h * .34 + math.sin(g) * w * .5)], b, .026, False); p.dot(cx + math.cos(g) * w * .42, top - h * .34 + math.sin(g) * w * .5, .028, b)
        p.dot(cx, top - h * .34, .06, b, INK)
    else:
        for k in range(5): y = top - .08 - k * h * .19; p.line([(cx - w * .52, y - .05), (cx - w * .2, y + .03), (cx + w * .15, y - .05), (cx + w * .52, y + .02)], b, .055)
def shield(p, x, y, w, h, kind, a, b):   # kite: its top middle at (x, y)
    o = [(x - w * .5, y - .06), (x - w * .28, y + .035), (x, y + .055), (x + w * .28, y + .035), (x + w * .5, y - .06), (x + w * .47, y - h * .36), (x + w * .25, y - h * .74), (x, y - h), (x - w * .25, y - h * .74), (x - w * .47, y - h * .36)]
    big = Image.new("L", p.im.size, 0); q = p.P(curve(o)); ImageDraw.Draw(big).polygon(q, fill=255); save = p.im.copy(); p.blob(o, a, None); device(p, kind, x, y, w, h, a, b); p.line([(x + w * .30, y - .02), (x + w * .33, y - h * .36), (x + w * .14, y - h * .78)], dim(a, 1.25), .02); p.im = Image.composite(p.im, save, big); p.d = ImageDraw.Draw(p.im)
    p.blob(o, None, INK, .046); p.blob(o, None, GD, .026); 
def helm(p, x, y, look, gold=GD):   # flat-topped, a cross of brass on its face
    p.blob([(x - .125, y + .02), (x - .118, y + .19), (x - .11, y + .275), (x + .11, y + .275), (x + .118, y + .19), (x + .125, y + .02), (x + .07, y - .055), (x, y - .075), (x - .07, y - .055)], LG, INK, .016, False)
    p.blob([(x + .045, y + .27), (x + .11, y + .275), (x + .118, y + .19), (x + .125, y + .02), (x + .07, y - .05), (x + .06, y + .1)], GY, None, 0, False); p.rect(x - .118, y + .245, x + .118, y + .285, gold); p.rect(x - .122, y + .118, x + .122, y + .165, gold)
    c = x + look * .03; p.rect(c - .021, y - .06, c + .021, y + .25, gold); p.rect(x - .10, y + .128, c - .030, y + .152, INK); p.rect(c + .030, y + .128, x + .10, y + .152, INK)
    for k in range(3):
        for s in (-1, 1): p.dot(x + s * (.045 + .02 * (k % 2)), y + .075 - k * .035, .0075, INK)
    p.line([(x - .122, y + .02), (x - .118, y + .25)], WH, .009, False)
def mail(p, pts, col=GY):   # rings: rows of small arcs over a dark blob
    p.blob(pts, col); q = np.array(pts); x0, y0 = q.min(0); x1, y1 = q.max(0); m = Image.new("L", p.im.size, 0); ImageDraw.Draw(m).polygon(p.P(curve(pts)), fill=255); keep = p.im.copy(); y = y0; j = 0
    while y < y1:
        x = x0 + (j % 2) * .011
        while x < x1: p.line([(x - .009, y), (x, y + .008), (x + .009, y)], LG if (j % 3) else dim(col, .55), .006, False); x += .022
        y += .019; j += 1
    p.im = Image.composite(p.im, keep, m); p.d = ImageDraw.Draw(p.im); p.blob(pts, None)
def knight(p, x, y, k, look, coat, trim, dev, sa, sb, pose, flip=1):
    p.o = (x, y, k, flip)
    for s in (-1, 1):   # legs and turned out feet
        mail(p, [(s * .05, .62), (s * .06, .30), (s * .075, .07), (s * .15, .07), (s * .165, .32), (s * .19, .62)]); p.blob([(s * .06, .085), (s * .15, .09), (s * .25, .015), (s * .23, -.015), (s * .08, .0)], GY)
    p.blob([(-.21, 1.33), (-.215, 1.02), (-.20, .86), (-.27, .56), (-.31, .37), (-.16, .335), (0, .35), (.16, .335), (.31, .37), (.27, .56), (.20, .86), (.215, 1.02), (.21, 1.33), (0, 1.40)], coat)
    for i, (a, b, c) in enumerate(((-.10, -.16, -.20), (-.045, -.07, -.09), (.0, .01, .01), (.055, .08, .10), (.11, .17, .215))): p.line([(a, .86), (b, .6), (c, .365)], dim(coat, .62), .016); p.line([(a + .02, .84), (b + .026, .6), (c + .03, .38)], dim(coat, 1.45) if coat != IV else WH, .012)
    p.line([(-.31, .385), (-.16, .355), (0, .37), (.16, .355), (.31, .385)], trim, .034); p.line([(-.19, .875), (0, .85), (.19, .875)], DR if coat != RD else OC, .036); p.dot(0, .853, .026, GD, INK, .006)
    for q in range(-6, 7): p.dot(q * .048, .372 + abs(q % 2) * .003, .008, WH)
    if pose == "judge":
        for s in (-1, 1): mail(p, [(s * .19, 1.36), (s * .30, 1.22), (s * .315, 1.02), (s * .20, .90), (s * .05, .93), (s * .05, 1.0), (s * .19, 1.02), (s * .20, 1.14)])
        p.pattee(0, 1.17, .115, RD if coat != RD else IV, INK); p.blob([(-.032, .90), (-.028, .10), (0, .02), (.028, .10), (.032, .90)], LG, INK, .014, False); p.line([(0, .88), (0, .12)], WH, .010, False); p.rect(-.17, .905, .17, .955, INK); p.rect(-.16, .915, .16, .945, GD); p.rect(-.028, .945, .028, 1.09, DR); p.dot(0, 1.115, .042, GD, INK)
        for s in (-1, 1): p.blob([(s * .0, .965), (s * .075, .955), (s * .09, 1.02), (s * .055, 1.065), (0, 1.06)], IV)
    else:
        p.pattee(.06, 1.20, .085, RD if coat != RD else IV, None)
        if pose == "spear":
            p.line([(-.335, -.02), (-.335, 1.98)], INK, .036, False); p.line([(-.335, -.02), (-.335, 1.98)], OC, .020, False); p.blob([(-.335, 2.17), (-.295, 2.06), (-.315, 1.98), (-.355, 1.98), (-.375, 2.06)], LG, INK, .012, False)
            p.blob([(-.32, 1.95), (-.10, 1.90), (-.17, 1.84), (-.08, 1.77), (-.32, 1.75)], RD if coat != RD else IV, INK, .012, False)
        else:
            p.blob([(-.30, 1.16), (-.345, 1.95), (-.32, 2.03), (-.29, 1.96), (-.262, 1.16)], LG, INK, .013, False); p.line([(-.315, 1.92), (-.282, 1.2)], WH, .008, False); p.line([(-.375, 1.145), (-.19, 1.155)], GD, .036, False); p.dot(-.277, 1.02, .032, GD, INK, .008)
        mail(p, [(-.18, 1.36), (-.28, 1.24), (-.37, 1.08), (-.36, 1.02), (-.29, 1.03), (-.20, 1.14), (-.17, 1.18)]); p.blob([(-.375, 1.02), (-.30, 1.0), (-.255, 1.06), (-.28, 1.115), (-.36, 1.11)], IV)
        shield(p, .15, 1.24, .42, .92, dev, sa, sb)
    mail(p, [(-.19, 1.30), (-.15, 1.42), (-.10, 1.50), (.10, 1.50), (.15, 1.42), (.19, 1.30), (0, 1.25)]); helm(p, 0, 1.47, look)
def lion(p, x, y, k, col, flip=1):
    p.o = (x, y, k, flip); f = dim(col, .72)
    p.limbs([([(-.10, .52), (-.27, .55), (-.30, .80), (-.17, .93), (-.24, 1.16), (-.17, 1.28)], .030, .022)], col); p.limbs([([(-.17, 1.24), (-.12, 1.36), (-.20, 1.42)], .06, .012), ([(-.18, 1.26), (-.27, 1.34)], .045, .010)], RD)
    p.limbs([([(.0, .55), (.14, .42), (.10, .25), (.20, .10), (.29, .09)], .10, .035), ([(.08, 1.02), (.22, .98), (.27, .84), (.35, .82)], .075, .034)], f)
    p.limbs([([(-.03, .52), (-.02, .78), (.05, 1.08)], .125, .15), ([(-.05, .50), (-.15, .36), (-.07, .20), (-.10, .06), (.02, .04)], .11, .035), ([(.04, 1.10), (.18, 1.16), (.25, 1.32), (.34, 1.30)], .08, .036), ([(.05, 1.16), (.08, 1.34)], .13, .115), ([(.10, 1.36), (.20, 1.33)], .085, .055)], col)
    for a in range(9): g = 1.1 + a * .42; p.limbs([([(.05 + math.cos(g) * .10, 1.30 + math.sin(g) * .11), (.05 + math.cos(g) * .19 - .02, 1.28 + math.sin(g) * .19), (.05 + math.cos(g + .3) * .23 - .02, 1.27 + math.sin(g + .3) * .22)], .034, .010)], RD, INK, .008)
    p.dot(.125, 1.385, .020, WH, INK, .008); p.dot(.13, 1.385, .009, INK); p.line([(.24, 1.305), (.17, 1.30), (.13, 1.27)], INK, .014); p.limbs([([(.21, 1.29), (.24, 1.22), (.29, 1.20)], .014, .006)], RD, INK, .004); p.dot(.255, 1.355, .013, INK); p.blob([(.04, 1.43), (.05, 1.52), (.11, 1.45)], col, INK, .012, False)
    for (a, b) in ((.02, .04), (.29, .09), (.35, .82), (.34, 1.30)):
        for q in (-.4, .2, .8): p.line([(a, b), (a + math.cos(q) * .055, b + math.sin(q) * .05 - .01)], WH, .012, False)
    for q in range(5): p.line([(-.08 + q * .02, .60 + q * .10), (.0 + q * .018, .57 + q * .10), (.07 + q * .015, .62 + q * .10)], f, .014)
def tree(p, x, y, k):
    p.o = (x, y, k, 1); p.limbs([([(0, 0), (.02, .5), (-.02, 1.0), (0, 1.72)], .035, .016)], OC)
    for j, (yy, r) in enumerate(((.22, .165), (.66, .155), (1.10, .14))):
        for s in (-1, 1):
            q = [(s * .0, yy)] + [(s * (.165 - math.cos(a) * r * (1 - a / 9.5)), yy + .22 + math.sin(a) * r * (1 - a / 9.5)) for a in np.linspace(-1.0, 6.2, 16)]; p.limbs([(q, .022, .010)], OC); e = q[-1]
            for g in range(5): t = g * 1.257 + .5; p.dot(e[0] + math.cos(t) * .042, e[1] + math.sin(t) * .042, .028, RD if j % 2 == 0 else IV, INK, .007)
            p.dot(*e, .018, GD, INK, .006)
            for a in (1.0, 2.4, 3.8): b = (s * (.165 - math.cos(a) * r * 1.02), yy + .22 + math.sin(a) * r * 1.02); c = (s * (.165 - math.cos(a) * (r + .10)), yy + .22 + math.sin(a) * (r + .10)); p.limbs([([b, c], .034, .008)], LG if j % 2 else IV, INK, .007)
    for s in (-1, 1): p.o = (x + s * .20, y + 1.62 * k, k * .8, -s); p.limbs([([(-.16, .02), (.0, .06), (.10, .13)], .03, .055), ([(.10, .13), (.12, .22)], .045, .038), ([(-.02, .09), (-.14, .13)], .05, .012)], RD if s > 0 else BL); p.blob([(.15, .235), (.215, .215), (.15, .20)], GD, INK, .008, False); p.dot(.125, .232, .010, WH)
def ground(p, w, h, c1, c2, c3, dots, r):
    p.o = (0, 0, 1, 1); p.rect(-w, 0, w, h, c1); p.rect(-w, .80, w, h * .50, c3); p.rect(-w, h * .50, w, h * .52, IV)
    for _ in range(70):
        a, b = (r.random() - .5) * w, .9 + r.random() * (h - 1.0); (star if r.random() < .5 else (lambda q, x, y, s, c: q.dot(x, y, s * .4, c)))(p, a, b, .026, dots)
def curtain(p, w, top, col, fig, r):   # the painted cloth along every wall's foot
    p.o = (0, 0, 1, 1); n = 5; p.rect(-w, 0, w, top, dim(col, .62)); e = []
    for i in range(41): u = i / 40; e.append((-w / 2 + u * w, top - .05 - .05 * abs(math.sin(u * n * math.pi))**.8))
    p.blob([(-w / 2, 0)] + e + [(w / 2, 0)], col, INK, .01, False)
    for i in range(n * 2 + 1):
        u = -w / 2 + i * w / (n * 2); t = top - .06 - .04 * (i % 2); p.line([(u, t), (u + .012 * math.sin(i * 2.1), top * .5), (u - .008 * math.cos(i), 0)], dim(col, .55 if i % 2 else .74), .016 if i % 2 else .010); p.line([(u + .020, t), (u + .030 * 1, top * .5), (u + .018, .02)], dim(col, 1.18), .012)
    for i in range(3):
        for j in range(2): x, y = (i - 1) * w / 3, .22 + j * .27; p.dot(x, y, .070, None or fig); p.dot(x, y, .054, col); p.pattee(x, y, .042, fig)
    p.rect(-w, .02, w, .055, fig); p.rect(-w, top - .012, w, top + .02, INK); p.rect(-w, top, w, top + .014, GD)
def frame(p, w, h):
    p.o = (0, 0, 1, 1)
    for s in (-1, 1):
        p.rect(s * w / 2, 0, s * (w / 2 - .050), h, RD); p.rect(s * (w / 2 - .050), 0, s * (w / 2 - .062), h, IV)
        for k in range(int(h / .06)): p.dot(s * (w / 2 - .026), .03 + k * .06, .012, IV)
    p.rect(-w, h - .06, w, h, RD); p.rect(-w, h - .072, w, h - .06, IV)
def age(im, size, seed, soot=.35, keep=.80, gain=1.35):   # shrink, then a hand's wobble, a painter's uneven wash, flakes down to the plaster, damp from below, soot from above
    a = np.asarray(im.resize(size, Image.LANCZOS), np.float32) / 255; h, w = a.shape[:2]; a = warp(a, (cloud((h, w), seed, 2.0, 3) - .5) * 9, (cloud((h, w), seed + 1, 2.0, 3) - .5) * 9)
    iso = (im.size[0] / im.size[1], 1); wash = .78 + .44 * cloud((h, w), seed + 2, 1.7, 2, 1e9, iso); a = a * wash[..., None]; fine = cloud((h, w), seed + 3, 1.0, 40); a *= (.90 + .2 * fine)[..., None]
    fl = cloud((h, w), seed + 4, 1.7, 2, 1e9, iso) * .72 + cloud((h, w), seed + 5, 1.2, 12, 1e9, iso) * .28; y = np.linspace(1, 0, h)[:, None]; off = step(keep - .28, keep - .22, fl + .05 * (y < .12)); pl = np.array([.52, .46, .37]) * (.75 + .5 * cloud((h, w), seed + 6, 1.5, 3, 1e9, iso))[..., None]; a = lerp(a, pl, (off * .9)[..., None])
    a *= (1 - .45 * np.exp(-y / .06) - soot * step(.55, 1.0, y) * (.4 + cloud((h, w), seed + 7, 2.2, 1)))[..., None]; hgt = .5 + .22 * (cloud((h, w), seed + 8, 1.8, 3) - .5) + .10 * (fine - .5) - .20 * off; return np.clip(a * gain, 0, 1), hgt, off
want = sys.argv[1:] or ["niches", "giants"]
if "niches" in want:
    w, h, S = .775, 2.98, 1000; r = rng(5); cols = []; tops = []
    plan = [("k", IV, RD, 0, IV, RD, "spear", 1), ("k", RD, GD, 1, GD, DR, "sword", 1), ("lion",), ("k", BL, IV, 2, IV, BL, "spear", -1), ("k", OC, RD, 3, DR, GD, "sword", -1), ("tree",), ("k", IV, BL, 4, BL, IV, "sword", 1), ("k", DR, IV, 0, DR, IV, "spear", -1)]
    grounds = [(DB, RD, BL), (OC, RD, DB), (DR, DB, RD), (OC, DB, DR), (DB, OC, BL), (DR, RD, DB), (RD, OC, DR), (DB, DR, BL)]
    for i, q in enumerate(plan):
        p = Panel(w, h, S, IV); g = grounds[i]; ground(p, w, h, g[0], g[1], g[2], GD if i % 2 else IV, r)
        if q[0] == "k": p.o = (0, 0, 1, 1); p.blob([(-.5, .70), (-.5, .92), (-.2, .97), (.1, .90), (.5, .96), (.5, .70)], OC if g[2] != OC else RD); knight(p, 0, .88, .97, q[7], q[1], q[2], q[3], q[4], q[5], q[6], q[7])
        elif q[0] == "lion": lion(p, -.03, .92, 1.12, GD)
        else: tree(p, 0, .86, 1.03)
        curtain(p, w, .78, IV if i % 2 == 0 else dim(OC, 1.15), RD if i % 2 == 0 else DB, r); frame(p, w, h); a, hg, off = age(p.im, (512, 1024), 100 + i * 11); cols.append(a); tops.append(hg)
    C = np.concatenate([np.concatenate(cols[:4], 1), np.concatenate(cols[4:], 1)]); H = np.concatenate([np.concatenate(tops[:4], 1), np.concatenate(tops[4:], 1)]); save_set(O + "niches", C, H, metres=3.1, depth=.010, rough=.88, ao=False)
if "giants" in want:
    w, h, S = 1.90, 7.60, 420; cols = []; tops = []; r = rng(9)
    for i, (coat, trim, f) in enumerate(((IV, RD, 1), (RD, GD, -1))):
        p = Panel(w, h, S, DB); p.o = (0, 0, 1, 1); p.rect(-w, 0, w, h, dim(BL, .72))
        for a in range(5):
            for b in range(18): star(p, (a - 2) * .42 + (b % 2) * .21, .3 + b * .42, .055 + .03 * ((a * 3 + b) % 3 == 0), GD)
        p.rect(-w, 0, w, 1.05, RD); p.rect(-w, 1.05, w, 1.12, GD); p.rect(-w, 1.12, w, 1.15, INK)   # he stands on a painted arcade
        for a in range(5): x = (a - 2) * .38; p.blob([(x - .13, .08), (x - .13, .62), (x - .09, .78), (x, .86), (x + .09, .78), (x + .13, .62), (x + .13, .08)], DB, IV, .035, False)
        p.blob([(-1, 1.15), (-1, 1.30), (-.4, 1.36), (.2, 1.29), (1, 1.35), (1, 1.15)], OC, INK, .02)
        # his cloak, spread behind him
        p.o = (0, 1.34, 2.92, f); p.blob([(-.17, 1.38), (-.29, 1.0), (-.31, .45), (-.30, .10), (-.1, .16), (.1, .10), (.30, .14), (.31, .45), (.29, 1.0), (.17, 1.38)], DR if coat != RD else DB); [p.line([(s * .2, 1.25), (s * .27, .7), (s * (.22 + .03 * k), .14)], dim(DR if coat != RD else DB, 1.5), .012) for s in (-1, 1) for k in range(2)]
        knight(p, 0, 1.36, 2.92, 0, coat, trim, 0, IV, RD, "judge", f); p.o = (0, 0, 1, 1)
        for s in (-1, 1): p.rect(s * w / 2, 0, s * (w / 2 - .13), h, RD); p.rect(s * (w / 2 - .13), 0, s * (w / 2 - .16), h, IV); [p.dot(s * (w / 2 - .068), .08 + k * .16, .034, IV) for k in range(48)]
        a, hg, off = age(p.im, (512, 2048), 300 + i * 13, .10, .86, 1.75); cols.append(a); tops.append(hg)
    save_set(O + "giants", np.concatenate(cols, 1), np.concatenate(tops, 1), metres=3.8, depth=.010, rough=.88, ao=False)
