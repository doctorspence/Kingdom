"""The Throne Hall's eight windows: 12th-century medallion windows, small thick pieces of glass in lead, painted detail, iron bars.
Each is 1.8 x 7.4 m with a round head. Colour is what the glass lets through (sRGB), alpha is lead, iron and paint that stop the light.
  keep.py py F:/Kingdom-Keep/tools/keep/pieces/light_windows.py [numbers 1..8]
Also light_glass_small.png (all eight side by side, blurred: the beams and the dust) and window_N_p.png (what falls on the floor)."""
import sys, os, numpy as np, cv2
from PIL import Image
import sculpt as _s
from surface import cloud
OUT = "res://assets/castle/keep/light/"
W, H, OW, OH = 1536, 6312, 768, 3156
S = W / 1.8
RUBY = (.52, .008, .014); BLUE = (.022, .100, .52); DEEP = (.012, .045, .30); SKY = (.17, .34, .72); IVORY = (.80, .72, .50); AMBER = (.88, .40, .045); GOLD = (.92, .60, .15); WINE = (.24, .008, .045); SMOKE = (.42, .42, .40)
yy, xx = np.mgrid[0:H, 0:W].astype(np.float32); X = (xx + .5) / S - .9; Y = 7.397 - (yy + .5) / S; del xx, yy
EDGE = np.where(Y > 6.5, .9 - np.hypot(X, Y - 6.5), np.minimum(.9 - np.abs(X), np.maximum(Y, 0)))

def pts(s):   # "x,y x,y! ..." : ! marks a sharp corner
    p = []; c = []
    for t in s.split(): c.append(t.endswith("!")); p.append([float(v) for v in t.rstrip("!").split(",")])
    return np.array(p), c
def curve(p, sharp=None, closed=True, n=10):
    p = np.asarray(p, float); m = len(p); sharp = sharp or [False] * m; o = []
    for i in range(m if closed else m - 1):
        a, b = p[i], p[(i + 1) % m]; pa = p[i - 1] if closed or i > 0 else a; nb = p[(i + 2) % m] if closed or i + 2 < m else b
        t0 = (b - a) if sharp[i] else (b - pa) * .5; t1 = (b - a) if sharp[(i + 1) % m] else (nb - a) * .5; t = np.linspace(0, 1, n, endpoint=False)[:, None]
        o.append((2 * t**3 - 3 * t**2 + 1) * a + (t**3 - 2 * t**2 + t) * t0 + (3 * t**2 - 2 * t**3) * b + (t**3 - t**2) * t1)
    r = np.concatenate(o); return r if closed else np.r_[r, p[-1:]]
def ribbon(path, widths, n=8):   # a strip along a curve, its half widths given from end to end
    c = curve(path, closed=False, n=n); w = np.interp(np.linspace(0, 1, len(c)), np.linspace(0, 1, len(widths)), widths); d = np.gradient(c, axis=0); d /= np.linalg.norm(d, axis=1, keepdims=True) + 1e-9; q = np.c_[-d[:, 1], d[:, 0]] * w[:, None]
    return np.r_[c + q, (c - q)[::-1]]
def circle(cx, cy, r, n=96): a = np.linspace(0, 2 * np.pi, n, endpoint=False); return np.c_[cx + r * np.cos(a), cy + r * np.sin(a)]
def shape(kind, cx, cy, r):
    a = np.linspace(0, 2 * np.pi, 720, endpoint=False)
    if kind == "circle": q = np.full(720, r)
    elif kind == "quatrefoil":
        o = .52 * r; k = r - o; q = max_r = np.zeros(720)
        for j in range(4):
            c = np.cos(a - j * np.pi / 2) * o; q = np.maximum(q, np.where(c**2 - o * o + k * k > 0, c + np.sqrt(np.maximum(c**2 - o * o + k * k, 0)), 0))
    elif kind == "lozenge": q = r / (np.abs(np.cos(a)) / .86 + np.abs(np.sin(a)) / 1.16)
    elif kind == "vesica":   # two arcs, 1.45 r tall and .92 r wide
        b, h = .92 * r, 1.45 * r; R = (h * h + b * b) / (2 * b); d = R - b; c = np.abs(np.cos(a)); q = -d * c + np.sqrt(d * d * c * c - d * d + R * R)
    elif kind == "star": q = r * .7071 / np.minimum(np.cos((a + np.pi / 4) % (np.pi / 2) - np.pi / 4), np.cos(a % (np.pi / 2) - np.pi / 4))
    elif kind == "square": q = r / np.maximum(np.abs(np.cos(a)), np.abs(np.sin(a)))
    return np.c_[cx + q * np.cos(a), cy + q * np.sin(a)]

class Win:
    def __init__(s, seed):
        s.r = np.random.default_rng(seed); s.lab = np.zeros((H, W), np.int32); s.col = [(0, 0, 0)]; s.fig = [0]; s.ink = np.zeros((H, W), np.uint8); s.bar = np.zeros((H, W), np.uint8); s.arm = np.zeros((H, W), np.uint8); s.clip = EDGE > 0; s.tf = (0, 0, 1, 1, 0); s.figure = 0
    def at(s, x, y, k, flip=False, rot=0): s.tf = (x, y, k, -1 if flip else 1, rot); return s
    def home(s): s.tf = (0, 0, 1, 1, 0); return s
    def go(s, p):
        x, y, k, f, r = s.tf; p = np.asarray(p, float) * (k * f, k); c, n = np.cos(r), np.sin(r); return np.c_[x + p[:, 0] * c - p[:, 1] * n, y + p[:, 0] * n + p[:, 1] * c]
    def px(s, p): p = s.go(p); return np.round(np.c_[(p[:, 0] + .9) * S, (7.397 - p[:, 1]) * S] * 16).astype(np.int32)
    def tint(s, c, var=.22):
        c = np.array(c) * np.exp(s.r.normal(0, var)); c = np.clip(c * (1 + s.r.normal(0, .07, 3)), 0, .97); s.col.append(tuple(c)); s.fig.append(s.figure); return len(s.col) - 1
    def mask(s, p):
        q = s.px(p); x0, y0 = np.maximum(q.min(0) // 16 - 2, 0); x1, y1 = np.minimum(q.max(0) // 16 + 3, (W, H)); m = np.zeros((max(y1 - y0, 1), max(x1 - x0, 1)), np.uint8); cv2.fillPoly(m, [q - (x0 * 16, y0 * 16)], 1, cv2.LINE_8, 4); r = (slice(y0, y0 + m.shape[0]), slice(x0, x0 + m.shape[1])); return r, (m > 0) & s.clip[r]
    def fill(s, p, c, var=.16): r, m = s.mask(p); s.lab[r][m] = s.tint(c, var)
    def piece(s, t, c, var=.16): p, k = pts(t); s.fill(curve(p, k), c, var)
    def band(s, t, w, c): s.fill(ribbon(pts(t)[0], w), c)
    def line(s, t, w=.012, closed=False, v=255):   # painted line, w in metres
        p = pts(t)[0] if isinstance(t, str) else np.asarray(t); c = curve(p, closed=closed) if isinstance(t, str) else p; cv2.polylines(s.ink, [s.px(c)], closed, v, max(1, int(w * S)), cv2.LINE_AA, 4)
    def dot(s, x, y, r, v=255): q = s.px([[x, y]])[0]; cv2.circle(s.ink, (int(q[0]), int(q[1])), int(r * S * 16), v, -1, cv2.LINE_AA, 4)
    def coded(s, r, m, code, cols, var=.2):   # every different number in `code` becomes a piece; cols(code) its colour
        u, i = np.unique(code[m], return_inverse=True); s.lab[r][m] = np.array([s.tint(cols(k), var) for k in u], np.int32)[i]
    def mosaic(s, r, m, step, cols, squash=1.0):   # broken small, as they had to
        h, w = m.shape; k = step * S; g = np.full((h, w), 255, np.uint8)
        for j in np.arange(k * .5, h + k, k * squash):
            for i in np.arange(k * .5, w + k, k): a = int(j + s.r.normal(0, .24) * k); b = int(i + s.r.normal(0, .24) * k); g[np.clip(a, 0, h - 1), np.clip(b, 0, w - 1)] = 0
        _, l = cv2.distanceTransformWithLabels(g, cv2.DIST_L2, 5, labelType=cv2.DIST_LABEL_PIXEL); s.coded(r, m, l, lambda k: cols[s.r.integers(len(cols))], .26)
    def beads(s, p, r=.021, gap=2.35):   # a dark strip with a row of clear beads scratched out of it
        s.line(p, r * 2.5, True); q = np.r_[p, p[:1]]; l = np.r_[0, np.cumsum(np.hypot(*np.diff(q, axis=0).T))]; n = int(l[-1] / (r * gap)); t = np.linspace(0, l[-1], n, endpoint=False)
        for a, b in zip(np.interp(t, l, q[:, 0]), np.interp(t, l, q[:, 1])): s.dot(a, b, r * .90, 0)
    def iron(s, p, w=.026, closed=True, free=False): cv2.polylines(s.bar if free else s.arm, [s.px(p)], closed, 255, int(w * S), cv2.LINE_AA, 4)
    def frame(s, kind, cx, cy, r, ground, cols=(RUBY, IVORY, BLUE), step=.17, bars=True):   # a medallion: coloured rim, beaded rim, thin rim, broken ground
        s.home(); p = shape(kind, cx, cy, r)
        for k, (f, c, n) in enumerate([(1, cols[0], 20), (1 - .052 / r, cols[1], 14), (1 - .118 / r, cols[2], 18), (1 - .145 / r, None, 0)]):
            q = (p - (cx, cy)) * f + (cx, cy); rr, m = s.mask(q)
            if c is None: s.mosaic(rr, m, step, ground)
            else: a = np.arctan2(Y[rr] - cy, X[rr] - cx); s.coded(rr, m, np.floor((a + np.pi) / (2 * np.pi) * n + k * .5) % n, lambda j, c=c: c, .14)
        s.beads((p - (cx, cy)) * (1 - .085 / r) + (cx, cy))
        if bars: s.iron((p - (cx, cy)) * (1 + .012 / r) + (cx, cy))
        return r - .145
    def leaf(s, x, y, k, rot, c, c2=None, flat=False):   # a palmette growing upward from x, y
        s.at(x, y, k, rot=rot)
        for f in (1, -1):
            t = "0,0! .2,.06 .50,.20 .70,.50 .62,.80 .42,.80 .34,.64 .47,.60 .44,.44 .28,.32 .08,.28"; p, q = pts(t); s.fill(curve(p * (f, 1), q), c2 or c); s.line(curve(np.array([[.1, .13], [.38, .28], [.57, .52], [.54, .70]]) * (f, 1), closed=False), .009)
        s.piece("0,0! -.17,.36 -.13,.70 0,1.02! .13,.70 .17,.36", c); s.line("0,.15 0,.78", .011); s.line("-.09,.42 0,.32 .09,.42", .008); s.line("-.08,.62 0,.52 .08,.62", .008); s.home()
    def border(s, style, cols):   # the band along the stone
        L = np.r_[np.c_[np.full(66, -.9), np.linspace(0, 6.5, 66)], np.c_[-.9 * np.cos(np.linspace(0, np.pi, 60)[1:]), 6.5 + .9 * np.sin(np.linspace(0, np.pi, 60)[1:])], np.c_[np.full(65, .9), np.linspace(6.5, 0, 66)[1:]]]
        l = np.r_[0, np.cumsum(np.hypot(*np.diff(L, axis=0).T))]; T = l[-1]
        def rim(t, d): x = np.interp(t, l, L[:, 0]); y = np.interp(t, l, L[:, 1]); a = np.maximum(y - 6.5, 0); n = np.hypot(x, a) + 1e-9; return np.c_[x - x / n * d, y - a / n * d]
        def quad(t0, t1, d0, d1): t = np.linspace(t0, t1, 8); return np.r_[rim(t, d0), rim(t[::-1], d1)]
        n = 86
        for k in range(n):   # thin clear fillet, block, thin fillet
            a, b = T * k / n, T * (k + 1) / n; s.fill(quad(a, b, 0, .03), IVORY if k % 5 == 2 else SMOKE if k % 2 else SKY)
            s.fill(quad(a, b, .03, .142), cols[k % len(cols)]); s.fill(quad(a, b, .142, .168), cols[2] if style % 2 else IVORY)
            c = rim((a + b) / 2, .086)[0]; o = rim((a + b) / 2, .03)[0] - c; ang = np.arctan2(o[1], o[0]) - np.pi / 2
            if style in (0, 3) and k % 2 == 0: s.at(c[0], c[1], .052, rot=ang); s.piece('0,-1! -.62,-.1 -.42,.55 0,1.05! .42,.55 .62,-.1', IVORY if k % 4 else GOLD); s.line('0,-.6 0,.7', .008); s.line('-.32,.1 0,-.2 .32,.1', .007); s.home()
            elif style == 1: s.fill(circle(*c, .040), GOLD if k % 2 else IVORY); s.dot(*c, .016)
            elif style == 2: t = (a + b) / 2; s.fill(np.array([rim(t - .075, .086)[0], rim(t, .036)[0], rim(t + .075, .086)[0], rim(t, .136)[0]]), GOLD if k % 2 else IVORY); s.dot(*c, .018)
        for k in range(12): a = -.732 + 1.464 * k / 12; s.fill([(a, 0), (a + .122, 0), (a + .122, .14), (a, .14)], cols[k % len(cols)]); s.fill(circle(a + .061, .07, .038), GOLD if k % 2 else IVORY); s.dot(a + .061, .07, .015)
        s.fill([(-.73, .14), (.73, .14), (.73, .166), (-.73, .166)], IVORY)
        s.clip = (EDGE > .168) & (Y > .166); s.iron(rim(np.linspace(0, T, 300), .158), .016, False, True); s.iron([(-.74, .158), (.74, .158)], .016, False, True)
    def ground(s, kind, cols):   # the field between the medallions
        r = (slice(0, H), slice(0, W)); m = s.clip; p = .118
        if kind == "trellis": a = np.floor((X + Y * .72) / p); b = np.floor((X - Y * .72) / p); s.coded(r, m, a * 997 + b, lambda k: cols[int((k // 997 + k % 997) % 2)] if k % 3 else cols[2])
        elif kind == "scales": j = np.floor(Y / .10); d = (X + (j % 2) * .075) / .15; i = np.floor(d + .5); hi = np.hypot((d - i) * .15, Y - j * .10) > .088; j2 = j + hi; d2 = (X + (j2 % 2) * .075) / .15; s.coded(r, m, j2 * 997 + np.floor(d2 + .5), lambda k: cols[int(k // 997 % len(cols))])
        elif kind == "chequer": i = np.floor((X + 9) / .124); j = np.floor(Y / .124); a = np.hypot((X + 9) / .124 - i - .5, Y / .124 - j - .5) < .33; s.coded(r, m, (i * 997 + j) * 2 + a, lambda k: cols[2] if k % 2 else cols[int((k // 2 // 997 + k // 2 % 997) % 2)])
        elif kind == "broken": s.mosaic(r, m, .15, cols)
    # ---- beasts and riders: each about 1.7 across, 1.3 high, facing right
    def horse(s, c=IVORY, trap=RUBY, mane=AMBER):
        s.piece("-.54,.14 -.70,.17 -.86,.02 -.95,-.20! -.80,-.12 -.70,.02 -.56,.03", mane); s.line("-.58,.09 -.74,.07 -.86,-.08")
        s.piece("-.42,-.08 -.20,-.18 -.29,-.34 -.42,-.42 -.45,-.55 -.38,-.63! -.53,-.63! -.56,-.45 -.49,-.33 -.48,-.2", c); s.piece("-.53,-.02 -.34,-.18 -.49,-.31 -.62,-.37 -.73,-.50 -.80,-.58! -.90,-.51! -.75,-.35 -.68,-.23 -.62,-.10", c)
        s.piece(".22,-.12 .40,-.16 .53,-.33 .47,-.48 .52,-.60! .40,-.60! .37,-.48 .42,-.35 .24,-.28", c); s.piece(".33,-.06 .50,-.09 .71,-.17 .82,-.33 .87,-.46! .77,-.49! .71,-.34 .60,-.25 .40,-.25", c)
        s.piece("-.55,.02 -.48,.18 -.30,.23 0,.16 .28,.20 .43,.12 .46,-.06 .34,-.20 .05,-.27 -.25,-.23 -.45,-.25 -.59,-.12", c); s.piece(".22,.17 .30,.40 .46,.60 .58,.68 .60,.80! .67,.67 .78,.55 .92,.36 .89,.27 .80,.27 .70,.39 .61,.40 .55,.27 .50,.04 .36,.0", c)
        s.piece(".20,.20 .25,.42 .42,.64 .57,.72 .55,.62 .42,.50 .34,.34 .31,.18", mane); s.line(".27,.30 .36,.36"); s.line(".33,.44 .42,.46"); s.line(".42,.55 .48,.55"); s.dot(.70, .56, .022); s.line(".86,.34 .82,.33"); s.line(".56,.42 .66,.52 .80,.44", .011); s.line(".60,.40 .30,.24", .012)
        s.line("-.40,.10 -.34,-.04 -.40,-.18", .011); s.line(".30,.08 .36,-.04 .30,-.14", .011); s.piece("-.24,.24! .22,.24! .27,.02 .16,-.12! -.02,-.05 -.20,-.12! -.27,.04", trap)
        for x in (-.16, -.04, .08, .18): s.dot(x, .0, .015)
    def rider(s, coat=IVORY, shield=RUBY, horse=IVORY, helm=GOLD, trap=RUBY, pennon=AMBER):
        s.fill(ribbon([(-.62, .50), (1.02, .60)], [.016, .016]), GOLD); s.piece(".94,.61! .94,.80! .62,.84! .72,.72! .60,.60!", pennon); s.line(".88,.70 .72,.75", .01)
        s.horse(horse, trap); s.piece("-.04,.22 .14,.22 .18,.02 .22,-.20 .37,-.27! .34,-.34! .14,-.32 .06,-.10 -.02,.05", SMOKE); s.line(".04,.08 .14,.06", .008); s.line(".08,-.08 .18,-.10", .008)
        s.piece("-.36,.10 -.16,.24 -.14,.46 -.08,.62 .02,.67 .14,.62 .22,.44 .20,.20 .02,.14 -.20,.05", coat); s.line("-.26,.12 -.10,.26 -.04,.44", .01); s.line("-.12,.12 .02,.26", .01)
        s.piece("-.09,.62! -.10,.80 .02,.98! .14,.80 .15,.62! .03,.58", helm); s.line("-.10,.76 .15,.76", .02); s.line(".09,.76 .10,.62", .016); s.line(".02,.97 .02,.77", .01); s.line(".0,.70 .07,.70", .02)
        s.piece("-.20,.60! -.02,.67 .16,.60! .18,.36 .02,.0! -.16,.34", shield); s.piece("-.05,.63! .01,.63! .0,.45! .16,.47! .16,.41! .0,.39! .01,.10! -.05,.10! -.04,.39! -.18,.41! -.19,.47! -.04,.45!", IVORY)
    def lion(s, c=AMBER, mane=GOLD, wing=None, beak=False):
        s.fill(ribbon([(-.50, .08), (-.74, .02), (-.88, .22), (-.76, .44), (-.54, .44), (-.46, .58)], [.05, .035, .032, .03, .028, .03]), c); s.leaf_in("-.48,.54! -.62,.66 -.52,.86! -.44,.74 -.32,.80! -.36,.62", mane)
        s.piece("-.36,.0 -.14,-.04 -.07,-.20 -.13,-.34 -.05,-.50 .05,-.54 .06,-.63! -.19,-.63! -.22,-.46 -.28,-.30 -.30,-.14", c); s.piece("-.55,.05 -.28,.04 -.29,-.16 -.39,-.30 -.33,-.49 -.22,-.55 -.21,-.63! -.47,-.63! -.49,-.46 -.55,-.30 -.58,-.10", c)
        s.piece(".16,-.02 .37,-.04 .35,-.30 .37,-.49 .47,-.54 .48,-.63! .23,-.63! .21,-.48 .19,-.28", c); s.piece(".34,.05 .50,.02 .66,.11 .80,.07 .92,.14 .95,.02 .81,-.07 .64,-.04 .50,-.13 .35,-.11", c)
        for x, y in ((.44, -.59), (.38, -.59), (.0, -.59), (-.06, -.59), (-.27, -.59), (-.33, -.59)): s.line([(x, y - .035), (x, y + .03)], .009)
        s.piece("-.57,.06 -.40,.22 0,.13 .25,.22 .42,.10 .40,-.11 .10,-.17 -.20,-.09 -.42,-.13 -.59,-.06", c); s.line("-.42,.12 -.34,0 -.40,-.12", .011)
        for x in (-.12, -.03, .06): s.line([(x, .04), (x + .03, -.08)], .009)
        s.piece(".16,.28 .16,.50 .30,.66 .52,.66 .68,.50 .68,.24 .52,.02 .30,.0", mane)
        for a in np.linspace(-2.6, 1.2, 11): s.line([(.42 + .16 * np.cos(a), .34 + .18 * np.sin(a)), (.42 + .245 * np.cos(a + .25), .34 + .30 * np.sin(a + .25))], .010)
        if beak: s.piece(".34,.48 .46,.62 .62,.56 .84,.42 .88,.22! .74,.30 .60,.22 .44,.24", IVORY); s.line(".88,.24 .72,.36 .62,.36", .011); s.piece(".36,.56! .34,.78! .46,.60!", c)
        else: s.piece(".36,.40 .44,.54 .60,.54 .70,.44 .84,.36 .85,.24 .74,.18 .56,.18 .42,.24", c); s.line(".85,.27 .74,.27 .66,.24", .012); s.dot(.82, .36, .02); s.piece(".34,.52 .32,.66 .44,.62 .46,.52", c)
        s.dot(.60, .42, .024)
        if wing: s.wing(wing)
    def leaf_in(s, t, c): s.piece(t, c)
    def wing(s, cols):
        s.piece("-.02,.02 -.16,.28 -.30,.58 -.38,.92! -.24,.78 -.16,.88! -.08,.70 .02,.78! .06,.58 .16,.62! .22,.36 .26,.14 .14,.02", cols[0]); s.piece("-.02,.0 -.10,.20 -.02,.36 .12,.36 .24,.22 .26,.08 .12,-.02", cols[1])
        for a, b in (((-.12, .32), (-.30, .76)), ((-.02, .38), (-.13, .74)), ((.07, .38), (.02, .66)), ((.15, .34), (.13, .52))): s.line([a, b], .012)
        for k in range(4): s.line([(.02 + .05 * k, .10 + .02 * k), (.05 + .05 * k, .20 + .02 * k)], .010)
    def stag(s, c=AMBER, horn=IVORY, antlers=True):
        s.piece("-.48,.15 -.58,.24 -.60,.14! -.50,.06", IVORY); s.piece("-.36,.0 -.16,-.06 -.21,-.22 -.37,-.34 -.44,-.53 -.49,-.64! -.59,-.60! -.51,-.36 -.42,-.22", c); s.piece("-.51,.06 -.29,-.02 -.39,-.20 -.59,-.30 -.74,-.47 -.84,-.55! -.89,-.46! -.72,-.28 -.57,-.13", c)
        s.piece(".17,-.05 .34,-.06 .46,-.23 .60,-.25 .74,-.38! .66,-.44! .56,-.34 .40,-.33 .24,-.17", c); s.piece(".24,-.01 .38,.01 .56,-.09 .71,-.05 .88,-.13! .85,-.21! .70,-.14 .54,-.19 .34,-.13", c)
        s.piece("-.52,.06 -.40,.19 0,.10 .24,.19 .37,.06 .35,-.09 .05,-.15 -.25,-.09 -.45,-.11", c); s.piece(".14,.16 .28,.38 .38,.52 .48,.59 .61,.52 .77,.41 .77,.32 .61,.33 .53,.31 .46,.08 .33,-.03", c); s.piece(".42,.54 .27,.64! .34,.50", c)
        s.dot(.56, .50, .022); s.line(".76,.36 .68,.38", .01); s.line(".28,.16 .36,.02", .011); s.line("-.36,.12 -.30,.0 -.36,-.08", .011)
        for x in (-.22, -.10, .02): s.dot(x, .05, .016); s.dot(x + .05, -.03, .014)
        if antlers:
            for p in ([(.46, .56), (.36, .70), (.40, .84), (.52, .95)], [(.385, .66), (.27, .70), (.20, .80)], [(.38, .80), (.28, .86), (.24, .96)], [(.52, .55), (.62, .68), (.74, .72), (.84, .84)], [(.60, .66), (.60, .78), (.66, .88)]): s.fill(ribbon(p, [.026, .024, .010]), horn)
    def eagle(s, c=GOLD, wc=IVORY, w2=RUBY):
        w = wc
        for f in (1, -1):
            x, y, k, fl, r = s.tf; s.tf = (x, y, k, fl * f, r)
            for j, (a, b, d) in enumerate((((.66, .50), (.90, .22), (.90, -.10)), ((.54, .46), (.74, .10), (.72, -.30)), ((.42, .38), (.56, -.02), (.54, -.44)), ((.31, .28), (.38, -.08), (.37, -.46)), ((.21, .18), (.23, -.10), (.23, -.40)))): s.fill(ribbon([a, b, d], [.06, .075, .012]), w if j % 2 == 0 else c); s.line([a, b, (d[0], d[1] + .1)], .009)
            s.piece(".08,.10 .14,.34 .34,.60 .58,.72 .80,.62! .74,.46 .58,.36 .40,.28 .26,.12 .16,-.02", w2)
            for a in ((.24, .34), (.36, .46), (.50, .54), (.64, .56)): s.dot(*a, .026)
            s.piece(".04,-.26 .16,-.30 .30,-.52 .40,-.50! .38,-.62! .30,-.72! .24,-.60 .10,-.42", GOLD); s.tf = (x, y, k, fl, r)
        for a in (-.24, .24, 0): s.fill(ribbon([(a * .2, -.26), (a * .6, -.52), (a, -.84)], [.05, .075, .03]), w if a else c); s.line([(a * .2, -.32), (a, -.76)], .009)
        s.piece("0,.40 .15,.30 .19,.05 .13,-.20 0,-.34 -.13,-.20 -.19,.05 -.15,.30", c)
        for j in range(4):
            for i in range(-1, 2): s.line([(i * .09 - .03 + (j % 2) * .03, .20 - j * .11), (i * .09 + (j % 2) * .03, .16 - j * .11), (i * .09 + .03 + (j % 2) * .03, .20 - j * .11)], .009)
        s.piece("-.11,.32 -.12,.54 -.02,.68 .12,.68 .20,.60 .34,.50! .30,.44! .16,.48 .11,.34", c); s.dot(.09, .59, .024); s.line(".18,.54 .30,.50", .01)
    def boar(s, c=WINE, b=AMBER):
        for t in ("-.50,-.10 -.30,-.10 -.34,-.36 -.30,-.52! -.46,-.52! -.50,-.32", "-.22,-.12 -.04,-.14 -.08,-.38 -.04,-.52! -.20,-.52! -.22,-.34", ".08,-.14 .26,-.12 .20,-.36 .26,-.52! .10,-.52! .08,-.34", ".30,-.10 .46,-.08 .44,-.32 .52,-.48! .36,-.50! .32,-.30"): s.piece(t, c)
        s.fill(ribbon([(-.58, .10), (-.72, .20), (-.68, .32), (-.60, .26)], [.02, .02, .016, .012]), c); s.piece("-.62,.04 -.46,.28 -.10,.37 .22,.32 .42,.16 .64,.02 .80,-.08 .82,-.20! .66,-.21 .46,-.20 .20,-.25 -.20,-.24 -.50,-.18 -.64,-.08", c)
        s.piece("-.48,.27 -.40,.44! -.32,.36 -.22,.50! -.14,.40 -.02,.52! .06,.40 .18,.48! .24,.34 .02,.33 -.2,.33", b); s.piece(".62,-.14! .70,.06! .75,-.12!", IVORY); s.piece(".26,.28 .22,.44! .38,.30 .36,.20", b); s.dot(.52, .02, .022); s.line(".80,-.14 .62,-.15", .011); s.line(".34,.16 .30,-.04 .36,-.18", .012); s.line("-.40,.14 -.30,.0 -.36,-.14", .012)
    def wyvern(s, c=IVORY, wc=(RUBY, GOLD)):
        s.piece(".10,-.30 .26,-.28 .30,-.50 .42,-.56 .40,-.66! .18,-.64! .16,-.48", c); s.fill(ribbon([(.44, .50), (.28, .26), (.34, -.04), (.14, -.30), (-.22, -.28), (-.36, .0), (-.62, .10), (-.80, -.10), (-.68, -.36), (-.46, -.44)], [.09, .11, .17, .18, .15, .11, .08, .06, .045, .012], 12), c)
        for t in np.linspace(.12, .82, 15):
            q = curve([(.44, .50), (.28, .26), (.34, -.04), (.14, -.30), (-.22, -.28), (-.36, .0), (-.62, .10), (-.80, -.10), (-.68, -.36), (-.46, -.44)], closed=False, n=12); a = q[int(t * len(q))]; s.dot(a[0], a[1], .03 * (1 - .6 * t))
        x, y, k, f, r = s.tf; s.tf = (x + (.06 if f > 0 else -.06) * k, y + .02 * k, k * .9, f, r); s.wing(wc); s.tf = (x, y, k, f, r)
        s.piece(".34,.46 .36,.64 .50,.70 .66,.62 .86,.58! .84,.48! .70,.46! .84,.36! .66,.36 .54,.38", c); s.piece(".40,.64! .28,.82! .50,.68!", GOLD); s.dot(.56, .58, .022); s.piece(".80,.44! 1.0,.42! .94,.50!", RUBY)
    def tree(s, stem=AMBER, l1=IVORY, l2=GOLD, k=1.0):
        x, y, z, f, r = s.tf; s.fill(ribbon([(0, -.8), (0, -.3), (0, .5)], [.07, .05, .035]), stem)
        for q in (1, -1): s.fill(ribbon([(0, -.42), (.22 * q, -.20), (.40 * q, -.24)], [.04, .03, .02]), stem); s.fill(ribbon([(0, .0), (.24 * q, .22), (.44 * q, .18)], [.035, .028, .02]), stem)
        g = [(.40, -.26, -1.9, .30), (-.40, -.26, 1.9, .30), (.42, .16, -1.6, .34), (-.42, .16, 1.6, .34), (.10, .30, -.7, .36), (-.10, .30, .7, .36), (0, .44, 0, .46)]
        for i, (a, b, o, m) in enumerate(g): s.leaf(x + a * z, y + b * z, m * z, o, l1 if i % 2 else l2); s.at(x, y, z)
        s.line("0,-.70 0,.40", .012)
    def bird(s, c=SKY, wc=RUBY):
        w = wc
        s.piece("-.30,.0 -.62,-.22 -.86,-.52! -.66,-.52 -.70,-.66! -.46,-.44 -.18,-.20", w); s.line("-.34,-.12 -.70,-.50", .011); s.piece("-.34,.02 -.18,.20 .10,.24 .20,.44 .34,.56 .48,.50 .64,.40! .50,.38 .42,.20 .36,-.08 .14,-.26 -.12,-.24", c); s.piece("-.40,-.06 -.20,.12 .06,.14 .16,.0 -.02,-.12 -.24,-.18", w)
        for a in (-.26, -.14, -.02): s.line([(a, .06), (a + .05, -.10)], .010)
        s.dot(.40, .47, .024); s.fill(ribbon([(.10, -.22), (.12, -.50)], [.018, .014]), GOLD); s.fill(ribbon([(.0, -.22), (.0, -.50)], [.018, .014]), GOLD)
    def castle(s, c=IVORY, d=AMBER):
        for x, w, h in ((-.48, .20, .34), (.48, .20, .34), (0, .25, .62)):
            s.fill([(x - w, -.55), (x + w, -.55), (x + w, h), (x - w, h)], c)
            for k in range(3): a = x - w * 1.12 + w * .86 * k; s.fill([(a, h), (a + w * .52, h), (a + w * .52, h + .13), (a, h + .13)], c)
            s.fill([(x - w * 1.14, h - .07), (x + w * 1.14, h - .07), (x + w * 1.14, h), (x - w * 1.14, h)], d); s.piece(f"{x-.045},{h-.32}! {x-.045},{h-.18} {x},{h-.13} {x+.045},{h-.18} {x+.045},{h-.32}!", DEEP)
            for j in range(6):
                y = -.45 + j * .155
                if y < h - .12: s.line([(x - w, y), (x + w, y)], .008); [s.line([(x - w + (i + .5 * (j % 2)) * .13, y), (x - w + (i + .5 * (j % 2)) * .13, y + .155)], .007) for i in range(1, int(w * 2 / .13))]
        s.fill([(-.30, -.55), (.30, -.55), (.30, -.12), (-.30, -.12)], c); s.piece("-.15,-.55! -.15,-.30 0,-.16 .15,-.30 .15,-.55!", RUBY); s.line("-.05,-.55 -.05,-.20", .01); s.line(".05,-.55 .05,-.20", .01); s.line("-.15,-.40 .15,-.40", .01); s.fill(ribbon([(0, .72), (0, .98)], [.012, .012]), GOLD); s.piece("0,.97! .26,.92! .16,.86! .26,.79! 0,.80!", RUBY)
    def knight(s):
        for f in (1, -1): s.fill(np.array(ribbon([(.10, -.30), (.13, -.58), (.12, -.82)], [.06, .05, .04])) * (f, 1), SMOKE); s.fill(curve(np.array([[.08, -.80], [.18, -.78], [.26, -.90], [.10, -.90]]) * (f, 1)), SMOKE)
        s.fill(ribbon([(.44, -.30), (.44, .70)], [.034, .022]), IVORY); s.fill([(.32, -.28), (.56, -.28), (.56, -.22), (.32, -.22)], GOLD); s.fill(circle(.44, -.42, .045), GOLD); s.line("0.44,-.18 .44,.60", .01)
        s.piece("-.24,.42 0,.50 .24,.42 .26,.10 .30,-.36 .12,-.44 0,-.40 -.12,-.44 -.30,-.36 -.26,.10", RUBY)
        for x in (-.16, -.06, .06, .16): s.line([(x * .8, .10), (x * 1.3, -.36)], .011)
        s.fill(ribbon([(.20, .38), (.36, .16), (.42, -.24)], [.07, .055, .045]), SMOKE); s.piece("-.16,.44! -.17,.66 -.12,.80 .12,.80 .17,.66 .16,.44! 0,.40", GOLD); s.line("-.15,.64 .15,.64", .03); s.line("0,.78 0,.44", .024)
        for x, y in ((-.08, .56), (.08, .56), (-.08, .50), (.08, .50)): s.dot(x, y, .014)
        s.piece("-.58,.30! -.36,.36 -.12,.30! -.10,.02 -.34,-.46! -.58,.02", IVORY); s.cross(-.345, .08, .17, RUBY)
    def cross(s, x, y, k, c, c2=None):
        for j in range(4): a = j * np.pi / 2; q = np.array([[.12, 0], [.16, .13], [1, .46], [.92, 0], [1, -.46], [.16, -.13]]) * k; q = q @ np.array([[np.cos(a), np.sin(a)], [-np.sin(a), np.cos(a)]]); s.fill(q + (x, y), c if j % 2 == 0 or not c2 else c2)
        s.fill(circle(x, y, .19 * k), GOLD); s.dot(x, y, .06 * k * s.tf[2])
    def star(s, x, y, r, c, n=8, inner=.46, c2=None):
        if r < .2: a = np.pi / 2 + np.pi * np.arange(12) / 6; q = np.where(np.arange(12) % 2 == 0, r * 1.25, r * .56); s.fill(np.c_[x + q * np.cos(a), y + q * np.sin(a)], c); s.dot(x, y, r * .2); return
        for j in range(n): a = np.pi / 2 + 2 * np.pi * j / n; d = np.pi / n; s.fill([(x, y), (x + r * inner * np.cos(a - d), y + r * inner * np.sin(a - d)), (x + r * np.cos(a), y + r * np.sin(a)), (x + r * inner * np.cos(a + d), y + r * inner * np.sin(a + d))], c2 if c2 and j % 2 else c)
        s.fill(circle(x, y, r * .2), RUBY)
    def man(s, coat=RUBY, sickle=False):
        s.fill(ribbon([(-.05, .05), (-.13, -.28), (-.20, -.62)], [.075, .06, .045]), SKY); s.fill(ribbon([(.08, .04), (.13, -.26), (.08, -.60), (.18, -.64)], [.075, .06, .045, .02]), SKY)
        s.piece("-.18,.02 -.17,.42 -.05,.58 .10,.54 .17,.30 .23,.0 .02,-.08 -.22,-.04", coat); s.line("-.10,.02 -.06,.30", .01); s.line(".06,.0 .06,.28", .01); s.line("-.17,.22 .17,.20", .022); s.fill(circle(.05, .69, .105), IVORY); s.dot(.09, .71, .015); s.piece("-.10,.72 .0,.88 .12,.86 .18,.74 .30,.71 .02,.73 -.16,.68", AMBER)
        if sickle: s.fill(ribbon([(.04, .46), (.28, .50), (.44, .66)], [.06, .05, .035]), coat); s.fill(ribbon([(.44, .64), (.60, .88), (.86, .84), (.92, .62)], [.02, .03, .03, .006]), IVORY)
        else: s.fill(ribbon([(.02, .46), (.24, .32), (.46, .20)], [.06, .05, .035]), coat)
    def ox(s, c=AMBER):
        s.fill(ribbon([(-.56, .14), (-.70, .0), (-.72, -.26)], [.022, .018, .03]), c)
        for t in ("-.52,-.06 -.30,-.10 -.36,-.34 -.32,-.58! -.48,-.58! -.52,-.34", "-.22,-.12 -.06,-.14 -.10,-.36 -.06,-.58! -.20,-.58! -.24,-.34", ".14,-.12 .32,-.10 .26,-.34 .30,-.58! .15,-.58! .12,-.34", ".34,-.04 .48,-.04 .52,-.30 .60,-.50! .46,-.56! .38,-.30"): s.piece(t, c)
        s.piece("-.58,.04 -.48,.22 -.10,.18 .24,.24 .44,.20 .48,-.02 .30,-.20 -.10,-.22 -.46,-.16 -.60,-.08", c); s.piece(".34,.20 .48,.38 .66,.36 .80,.18 .86,.02 .76,-.04 .60,.04 .46,.02", c); s.dot(.64, .24, .02); s.line(".84,.03 .76,.04", .01); s.fill(ribbon([(.56, .34), (.66, .50), (.84, .50)], [.026, .022, .006]), IVORY); s.fill(ribbon([(.50, .36), (.46, .54), (.56, .64)], [.026, .022, .006]), IVORY)
        s.fill(ribbon([(.26, .30), (.36, .0), (.34, -.14)], [.03, .034, .03]), RUBY); s.line("-.36,.10 -.28,-.04 -.34,-.16", .011)
    def hill(s, x, y, r, c=(AMBER, WINE)):   # ground to stand on inside a medallion
        s.home(); old = s.clip; q = shape("circle", x, y, r); rr, m = s.mask(q); m &= (Y[rr] < y - r * .60 + .03 * np.sin(X[rr] * 9 + y)); i = np.floor((X[rr] + 3) / .19 + .4 * np.sin(Y[rr] * 9)); s.coded(rr, m, i, lambda k: c[int(k) % len(c)])
        for a in np.arange(-r, r, .075): s.line([(x + a, y - r * .70), (x + a + .03, y - r * .64)], .008)
    def finish(s, n):
        L = s.lab; e = np.zeros((H, W), bool); d = L[1:] != L[:-1]; e[1:] |= d; e[:-1] |= d; d = L[:, 1:] != L[:, :-1]; e[:, 1:] |= d; e[:, :-1] |= d; dist = cv2.distanceTransform((~e).astype(np.uint8), cv2.DIST_L2, 5) / S; del e
        k = len(s.col); C = np.array(s.col, np.float32); f = np.array(s.fig, np.float32)[L]; r = s.r; a = r.random(k) * 6.28; fr = r.uniform(6, 20, k); ph = r.random(k) * 6.28
        wave = np.sin((X * np.cos(a)[L] + Y * np.sin(a)[L]) * fr[L] + ph[L]).astype(np.float32); streak = np.tile(cloud((1024, 512), n + 50, 1.3, 4, 400, (1, .16)), (7, 3))[:H, :W]; seedy = np.tile(cloud((1024, 1024), n + 80, .9, 60, 500), (7, 2))[:H, :W]; pat = cv2.resize(cloud((790, 192), n + 90, 1.9), (W, H), interpolation=cv2.INTER_LINEAR)
        q = 1 + .17 * wave + .9 * (streak - .5) + .35 * (seedy - .5); q *= (.66 + .68 * pat) * (1 + .3 * f); st = lambda lo, hi, x: (lambda t: t * t * (3 - 2 * t))(np.clip((x - lo) / (hi - lo), 0, 1))
        q *= .42 + .58 * st(.003, .017, dist); q *= 1 - f * .42 * (1 - st(.004, .05, dist)); q *= 1 - .92 * s.ink.astype(np.float32) / 255
        thick = 1 - st(.0040, .0062, dist); bar = np.maximum(s.bar, np.where(EDGE > .155, s.arm, 0)).astype(np.float32) / 255; solid = np.maximum(np.maximum(thick, bar), 1 - st(0, .004, EDGE)); q *= 1 - .35 * cv2.GaussianBlur(bar, (0, 0), .02 * S)
        rgb = np.clip(C[L] * q[..., None], 0, 1); half = lambda v: cv2.resize(v, (OW, OH), interpolation=cv2.INTER_AREA); op = half(1 - solid); rgb = half(rgb * (1 - solid)[..., None]) / np.maximum(op, .02)[..., None]
        srgb = np.where(rgb < .0031308, rgb * 12.92, 1.055 * np.maximum(rgb, 1e-6)**(1 / 2.4) - .055); p = OUT + f"window_{n}.webp"; g = p.replace("res://", _s.R); os.makedirs(os.path.dirname(g), exist_ok=True); im = np.dstack([srgb, 1 - op]); Image.fromarray((np.clip(im, 0, 1) * 255 + .5).astype(np.uint8), "RGBA").save(g, quality=93, method=4)
        if not os.path.exists(g + ".import"): open(g + ".import", "w", newline="\n").write((_s.IMPORT % (p, 2)).replace("high_quality=false", "high_quality=true"))
        lin = rgb * op[..., None]; small = cv2.resize(cv2.GaussianBlur(lin, (0, 0), 9), (60, 256), interpolation=cv2.INTER_AREA); np.save(f"F:/kingdom_keep_queue/win_{n}.npy", small); fl = np.zeros((384, 384, 3), np.float32); hh, ww = round(7.397 * np.cos(np.radians(42)) / 5.9 * 384), round(1.8 / 5.9 * 384); fl[192 - hh // 2:192 - hh // 2 + hh, 192 - ww // 2:192 - ww // 2 + ww] = cv2.resize(cv2.GaussianBlur(lin, (0, 0), 9), (ww, hh), interpolation=cv2.INTER_AREA)
        g = fl.mean(-1, keepdims=True); fl = np.maximum(g + (fl - g) * 1.45, 0) * 2.1; fl = fl / np.maximum(1, fl.max(-1, keepdims=True)); _s.save_png(OUT + f"floor_{n}.png", np.where(fl < .0031308, fl * 12.92, 1.055 * np.maximum(fl, 1e-6)**(1 / 2.4) - .055))
        print("window", n, "pieces", k, "mean light", np.round(lin.mean((0, 1)), 3), flush=True)

ON_BLUE = (BLUE, DEEP, BLUE, SKY, BLUE, DEEP); ON_RED = (RUBY, RUBY, WINE, RUBY)
def beast(w, k, x, y, r, what, flip=False, **kw):
    w.hill(x, y, r); w.figure = 1; w.at(x + (.03 if flip else -.03) * r, y + .02 * r, r * .97, flip); getattr(w, what)(**kw); w.figure = 0; w.home()
def plough(w, x, y, r):
    w.hill(x, y, r); w.figure = 1; w.at(x + .34 * r, y - .06 * r, r * .62); w.ox(IVORY); w.at(x - .52 * r, y - .02 * r, r * .66); w.man(); w.at(x, y, r); w.fill(ribbon([(-.30, .12), (-.16, -.26), (-.02, -.44)], [.024, .03, .035]), GOLD); w.fill(ribbon([(-.12, -.30), (.14, -.20), (.44, -.10)], [.022, .02, .018]), GOLD); w.piece("-.10,-.40! .06,-.36 .10,-.56! -.06,-.54!", SMOKE); w.figure = 0; w.home()
def reap(w, x, y, r):
    w.hill(x, y, r); w.figure = 1
    for a in np.linspace(.12, .74, 7):
        w.at(x, y, r); w.fill(ribbon([(a, -.62), (a + .03, -.1), (a + .02, .18)], [.018, .015, .013]), GOLD); w.piece(f"{a+.02},.14! {a-.03},.26 {a+.03},.44! {a+.08},.26", GOLD); w.line([(a + .02, .18), (a + .03, .40)], .008)
    w.at(x - .22 * r, y + .0 * r, r * .86); w.man(SKY and RUBY, True); w.at(x - .66 * r, y - .34 * r, r * .5); w.piece("-.30,-.5! -.12,0 -.34,.5 0,.62 .34,.5 .12,0 .30,-.5!", GOLD); w.line("-.14,0 .14,0", .03); [w.line([(a * .3, -.4), (a * .3, .5)], .008) for a in (-.6, -.2, .2, .6)]; w.figure = 0; w.home()
def birds(w, x, y, r):
    w.figure = 1; w.at(x, y - .02 * r, r * .86); w.tree()
    for f in (False, True): w.at(x + (.50 if f else -.50) * r, y - .30 * r, r * .56, f); w.bird()
    w.figure = 0; w.home()
def centred(w, x, y, r, what, **kw): w.figure = 1; w.at(x, y, r * .92); getattr(w, what)(**kw); w.figure = 0; w.home()
def sides(w, ys, r, ground, leaf=IVORY):   # half medallions against the border
    for y in ys:
        for f in (1, -1): w.frame("circle", f * .76, y, r, ground, (BLUE, GOLD, RUBY), .12); w.leaf(f * .72, y, r * .66, f * np.pi / 2, leaf, GOLD)
def tops(w, y, r, c=GOLD): w.frame("circle", 0, y, r, ON_BLUE); w.figure = 1; w.star(0, y, (r - .145) * .94, c, 8, .46, IVORY); w.figure = 0

def w1(w):   # riders and beasts in round medallions
    w.border(0, (RUBY, BLUE, RUBY)); w.ground("trellis", (BLUE, RUBY, SKY)); R = .67
    sides(w, (1.69, 3.14, 4.59), .27, ON_RED)
    for k, y in enumerate((.96, 2.41, 3.86, 5.31)):
        r = w.frame("circle", 0, y, R, ON_BLUE if k % 2 == 0 else ON_RED, (RUBY, IVORY, GOLD) if k % 2 == 0 else (BLUE, IVORY, GOLD))
        [lambda: beast(w, k, 0, y, r, "rider", True, trap=RUBY), lambda: beast(w, k, 0, y, r, "lion"), lambda: beast(w, k, 0, y, r, "rider", False, coat=RUBY, shield=SKY, trap=BLUE, horse=GOLD, helm=IVORY), lambda: beast(w, k, 0, y, r, "stag")][k]()
    tops(w, 6.55, .52)
def w2(w):   # the year's work: quatrefoils
    w.border(1, (BLUE, RUBY, IVORY)); w.ground("scales", (BLUE, DEEP, RUBY)); 
    for y in (2.03, 3.90): 
        for f in (1, -1): w.leaf(f * .60, y - .22, .30, 0, GOLD, IVORY); w.leaf(f * .60, y + .22, .30, np.pi, GOLD, IVORY)
    for k, y in enumerate((1.09, 2.97, 4.84)):
        r = w.frame("quatrefoil", 0, y, .73, ON_RED if k == 1 else ON_BLUE, (GOLD, IVORY, BLUE) if k == 1 else (RUBY, IVORY, GOLD)); (plough if k == 0 else birds if k == 1 else reap)(w, 0, y, r * .97)
    for y in (2.03, 3.90): w.frame("circle", 0, y, .30, ON_BLUE, (RUBY, IVORY, BLUE), .1); w.star(0, y, .15, GOLD)
    r = w.frame("circle", 0, 6.32, .60, ON_RED, (BLUE, IVORY, GOLD)); centred(w, 0, 6.32, r, "eagle", w2=BLUE)
def w3(w):   # lozenges
    w.border(2, (RUBY, DEEP, GOLD)); w.ground("chequer", (RUBY, BLUE, GOLD))
    for k, y in enumerate((1.14, 2.98, 4.82)):
        w.frame("lozenge", 0, y, .84, (BLUE, DEEP), (BLUE, IVORY, GOLD), .15); r = w.frame("circle", 0, y, .53, ON_RED if k != 1 else ON_BLUE, (GOLD, IVORY, BLUE), .15, False)
        [lambda: beast(w, k, 0, y, r, "lion", False, c=GOLD, mane=IVORY, wing=(SKY, IVORY), beak=True), lambda: centred(w, 0, y, r, "castle"), lambda: beast(w, k, 0, y, r, "wyvern", False, wc=(BLUE, GOLD))][k]()
        for f in (1, -1): w.leaf(0, y + f * .60, .27, 0 if f > 0 else np.pi, IVORY, GOLD)
    for y in (2.06, 3.90): [w.leaf(f * .69, y, .34, f * np.pi / 2, IVORY, SKY) for f in (1, -1)]
    r = w.frame("circle", 0, 6.33, .60, ON_BLUE, (RUBY, IVORY, GOLD)); w.figure = 1; w.cross(0, 6.33, r * .86, RUBY, IVORY); w.figure = 0
def w4(w):   # the hunt: rounds in squares
    w.border(3, (BLUE, RUBY, GOLD)); w.ground("broken", ON_BLUE)
    for k, y in enumerate((.95, 2.45, 3.95, 5.45)):
        w.frame("square", 0, y, .735, ON_RED if k % 2 else ON_BLUE, (GOLD, IVORY, RUBY), .15)
        for a in range(4): w.leaf(.57 * np.sign(np.cos(a * np.pi / 2 + .78)), y + .57 * np.sign(np.sin(a * np.pi / 2 + .78)), .24, a * np.pi / 2 + .78 + np.pi / 2, IVORY, GOLD)
        r = w.frame("circle", 0, y, .635, ON_BLUE if k % 2 else ON_RED, (RUBY, IVORY, GOLD) if k % 2 else (BLUE, IVORY, GOLD), bars=False)
        [lambda: beast(w, k, 0, y, r, "boar", False, c=AMBER, b=IVORY), lambda: beast(w, k, 0, y, r, "rider", False, coat=IVORY, shield=RUBY, horse=AMBER, trap=IVORY), lambda: beast(w, k, 0, y, r, "stag", True, c=IVORY, horn=GOLD), lambda: beast(w, k, 0, y, r, "stag", False, c=GOLD, antlers=False)][k]()
    tops(w, 6.72, .42)
def w5(w):   # a vine
    w.border(1, (RUBY, IVORY, BLUE)); w.ground("broken", ON_BLUE); w.home(); vine = lambda p, q, c=IVORY: w.fill(ribbon(p, q, 10), c)
    ys = (1.05, 2.15, 3.25, 4.35, 5.45)
    for k, y in enumerate(ys):
        f = 1 if k % 2 == 0 else -1; x = .17 * f; r = .50; a = np.linspace(-1.9, 4.1, 15); c = np.c_[x + f * r * np.cos(a) * np.linspace(1.06, .86, 15), y + r * np.sin(a) * np.linspace(1.06, .86, 15)]; w.fill(circle(x, y, r), RUBY if k % 2 else WINE); rr, m = w.mask(circle(x, y, r)); w.mosaic(rr, m, .16, ON_RED); vine(c, [.045, .05, .045, .032], GOLD if k % 2 else IVORY)
        for j, q in enumerate((.5, 1.5, 2.6)): w.leaf(x + f * r * 1.02 * np.cos(q), y + r * 1.02 * np.sin(q), .21, (q - np.pi / 2) if f > 0 else (np.pi / 2 - q), IVORY if j % 2 else SKY, GOLD)
        [lambda: beast_free(w, x, y, .40, "bird", f < 0, c=IVORY, wc=SKY), lambda: beast_free(w, x, y, .40, "stag", f < 0, c=GOLD), lambda: beast_free(w, x, y, .40, "lion", f < 0, c=IVORY, mane=AMBER), lambda: beast_free(w, x, y, .40, "wyvern", f < 0, c=GOLD, wc=(SKY, IVORY)), lambda: beast_free(w, x, y, .40, "bird", f < 0, c=SKY, wc=IVORY)][k]()
        w.leaf(-.56 * f, y - .02, .34, f * -.2, IVORY, GOLD); w.leaf(-.55 * f, y - .46, .22, f * .9, SKY, GOLD)
        w.iron([(-.75, y + .55), (.75, y + .55)], .024, False)
    vine([(0, .16), (.10, .40), (.36, .56)], [.07, .05, .04], IVORY); vine([(0, 5.9), (0, 6.3)], [.05, .035]); [w.leaf(f * .06, 6.10 + .06 * j, .50 - .03 * j, f * -(1.75 - .75 * j), (IVORY, GOLD, SKY)[j], (GOLD, IVORY, GOLD)[j]) for j in range(3) for f in (1, -1)]; w.leaf(0, 6.28, .66, 0, IVORY, GOLD); w.star(0, 7.06, .09, GOLD)
def beast_free(w, x, y, r, what, flip, **kw): w.figure = 1; w.at(x, y, r, flip); getattr(w, what)(**kw); w.figure = 0; w.home()
def w6(w):   # almonds: the helmed knight
    w.border(0, (BLUE, WINE, RUBY)); w.ground("trellis", (RUBY, BLUE, GOLD))
    for k, y in enumerate((1.26, 3.52, 5.78)):
        r = w.frame("vesica", 0, y, .70 if k < 2 else .68, ON_BLUE if k != 1 else ON_RED, (RUBY, IVORY, GOLD) if k != 1 else (BLUE, IVORY, GOLD), .17); [lambda: centred(w, 0, y, r * 1.12, "knight"), lambda: birds(w, 0, y - .04, r * 1.12), lambda: centred(w, 0, y, r, "eagle", c=AMBER)][k]()
        if k != 0: w.star(0, y - r * 1.2, .11, GOLD) 
    for y in (2.39, 4.65):
        for f in (1, -1): w.frame("circle", f * .50, y, .30, ON_RED if y > 3 else ON_BLUE, (GOLD, IVORY, BLUE), .11); beast_free(w, f * .50, y, .16, "lion" if y < 3 else "stag", f > 0, c=IVORY)
def w7(w):   # eight-pointed stars
    w.border(2, (BLUE, RUBY, IVORY)); w.ground("scales", (RUBY, WINE, BLUE))
    for k, y in enumerate((.98, 2.46, 3.94, 5.42)):
        w.frame("star", 0, y, .735, ON_BLUE, (GOLD, IVORY, RUBY), .15); r = w.frame("circle", 0, y, .50, ON_RED if k % 2 == 0 else ON_BLUE, (BLUE, IVORY, GOLD), .15, False)
        [lambda: beast(w, k, 0, y, r, "wyvern", True, c=GOLD), lambda: centred(w, 0, y, r, "castle", c=GOLD, d=RUBY), lambda: beast(w, k, 0, y, r, "rider", True, shield=RUBY), lambda: centred(w, 0, y, r, "eagle", c=IVORY, wc=GOLD)][k]()
    for y in (1.72, 3.20, 4.68): [w.leaf(f * .70, y, .32, f * np.pi / 2, IVORY, GOLD) for f in (1, -1)]
    tops(w, 6.62, .49)
def w8(w):   # the great cross on a field of stars
    w.border(3, (RUBY, DEEP, IVORY)); w.ground("broken", (DEEP, BLUE, DEEP, BLUE, BLUE)); w.figure = 1
    for i, (x, y) in enumerate([(a * .5, b) for b in np.arange(2.05, 7.2, .46) for a in (-1, 1)] + [(0, 6.98)]): w.star(x * (1 if i % 4 < 2 else .92), y, .085 if i % 3 else .115, GOLD if i % 2 else IVORY)
    w.fill(ribbon([(0, 1.6), (0, 4.0), (0, 4.9)], [.075, .06, .055]), GOLD)
    for k in range(9): y = 1.75 + k * .33; w.fill([(-.10, y - .02), (.10, y - .02), (.10, y + .02), (-.10, y + .02)], RUBY); w.dot(0, y + .16, .025); (k in (2, 5)) and [w.leaf(f * .05, y + .05, .40, -f * 1.05, IVORY if k == 2 else GOLD, GOLD if k == 2 else IVORY) or w.home() for f in (1, -1)]; w.home()
    w.home(); q = shape("circle", 0, 5.28, .69); w.fill(circle(0, 5.28, .70), GOLD); w.frame("circle", 0, 5.28, .69, (BLUE, SKY, BLUE), (GOLD, IVORY, RUBY)); w.cross(0, 5.28, .60, RUBY)
    for j in range(4): a = j * np.pi / 2; c, n = np.cos(a), np.sin(a); w.line(np.array([(.22, .07), (.46, .19), (.46, -.19), (.22, -.07)]) @ np.array([[c, n], [-n, c]]) + (0, 5.28), .012, True); w.leaf(.10 * np.sign(np.cos(a + .78)), 5.28 + .10 * np.sign(np.sin(a + .78)), .36, a + .78 - np.pi / 2, IVORY, GOLD); 
    w.figure = 0; r = w.frame("circle", 0, .98, .67, ON_RED, (BLUE, IVORY, GOLD)); beast(w, 0, 0, .98, r, "rider", False, coat=RUBY, shield=BLUE, trap=SKY)
    for f in (1, -1): w.leaf(f * .1, 1.72, .42, -f * .9, IVORY, GOLD)
    w.iron([(-.75, 2.4), (.75, 2.4)], .024, False); w.iron([(-.75, 3.4), (.75, 3.4)], .024, False); w.iron([(-.75, 4.45), (.75, 4.45)], .024, False)

ALL = [w1, w2, w3, w4, w5, w6, w7, w8]
if __name__ == "__main__":
    for n in ([int(a) for a in sys.argv[1:]] or range(1, 9)):
        w = Win(n * 7 + 3); ALL[n - 1](w)
        for y in np.arange(.60, 6.6, .74): w.iron([(-.9, y), (.9, y)], .009, False, True)
        w.finish(n)
    to = lambda v: np.where(v < .0031308, v * 12.92, 1.055 * np.maximum(v, 1e-6)**(1 / 2.4) - .055)
    if all(os.path.exists(f"F:/kingdom_keep_queue/win_{n}.npy") for n in range(1, 9)):
        sm = np.zeros((256, 512, 3), np.float32)
        for n in range(8): sm[:, n * 64 + 2:n * 64 + 62] = np.load(f"F:/kingdom_keep_queue/win_{n+1}.npy")
        _s.save_png(OUT + "glass_small.png", to(sm)); _s.save_png(OUT + "haze.png", np.repeat(cloud((256, 256), 5, 1.7)[..., None], 3, -1))
    big = [np.asarray(Image.open((OUT + f"window_{n}.webp").replace("res://", _s.R)).convert("RGBA")).astype(np.float32) for n in range(1, 9) if os.path.exists((OUT + f"window_{n}.webp").replace("res://", _s.R))]
    Image.fromarray(np.concatenate([(b[..., :3] * (1 - b[..., 3:] / 255)).astype(np.uint8) for b in big], 1)).resize((len(big) * 480, 1972), Image.LANCZOS).save("F:/kingdom_keep_shots/light/glass.png")
