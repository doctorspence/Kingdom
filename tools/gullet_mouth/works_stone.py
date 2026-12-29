"""Quarried stone for the quarry's works: dressed blocks with chipped arrises, wedge pits and pick strokes, a half-dressed one,
a heap of waste spalls and a single spall. Carved by tools/keep/sculpt.py; coloured in the game by works_stone.gdshader.
   python tools/keep/keep.py py tools/gullet_mouth/works_stone.py"""
import random
from sculpt import *
O = "res://assets/quarry_mouth/works/"

def block(w, h, d, seed, pits=0, breaks=(), rough=None):
    def f(p):
        x, y, z = p[:, 0], p[:, 1], p[:, 2]
        q = p + seed * 3.17
        bulge = (fbm(q * 3.0, 3) - .5) * .045
        e = box(p, (0, h / 2, 0), (w / 2, h / 2, d / 2), .012) + bulge * .55
        for k, (nx, ny, nz, cut) in enumerate(breaks):   # knocked-off corners, split not sawn
            n = T([nx, ny, nz]); n = n / n.norm()
            far = abs(nx) * w / 2 + abs(ny) * h / 2 + abs(nz) * d / 2
            far = far / (nx * nx + ny * ny + nz * nz) ** .5
            s = ((p - T([0, h / 2, 0])) * n).sum(-1) - (far - cut) + (fbm(q * 7 + k, 3) - .5) * .09
            e = torch.maximum(e, s)
        # arrises spalled: bite where two faces meet
        dx, dy, dz = w / 2 - x.abs(), h / 2 - (y - h / 2).abs(), d / 2 - z.abs()
        m = torch.stack([dx, dy, dz], -1).sort(-1).values[:, 1]
        e = e + .075 * (fbm(q * 9, 3) - .44).clamp_min(0) * (1 - m / .09).clamp(0, 1) * 2.2
        e = e + .012 * (fbm(q * 22, 3) - .5)
        # pick dressing: slanted strokes across every face
        st = torch.sin((x * 1.0 + y * 1.7 + z * .6) * 95 + 4 * noise(q * 6))
        e = e + .0028 * (st - .6).clamp_min(0) * ((noise(q * 4.5) - .45) * 3).clamp(0, 1)
        for i in range(pits):
            px = -w * .36 + w * .72 * i / max(1, pits - 1)
            e = ss(e, box(p, (px, h, d * .17), (.038, .065, .016), .004), .006)
        if rough:
            side = ((x * rough[0] + z * rough[1]) / (abs(rough[0]) * w / 2 + abs(rough[1]) * d / 2) - .25).clamp(0, 1)
            e = e + side * ((fbm(q * 2.6, 4) - .42) * .42)
        return torch.maximum(e, -y)
    return f

def one(name, f, w, h, d, tris, tex):
    sculpt(O + name, f, (-w / 2 - .09, -.03, -d / 2 - .09), (w / 2 + .09, h + .1, d / 2 + .09), res=300, tris=tris, tex=tex, geo=170)

one("block_a", block(1.35, .62, .78, 1, pits=5, breaks=((1, 1, 1, .17), (-1, 1, -1, .1), (-1, -1, 1, .12))), 1.35, .62, .78, 1100, 1024)
one("block_b", block(.95, .6, .7, 2, breaks=((-1, 1, .6, .2), (1, -.2, -1, .13), (1, 1, 1, .09))), .95, .6, .7, 900, 512)
one("block_c", block(1.75, .5, .64, 3, pits=6, breaks=((-1, .8, -1, .16), (1, 1, 1, .14), (1, -1, -1, .1))), 1.75, .5, .64, 1100, 1024)
one("block_r", block(1.2, .76, .92, 4, pits=3, breaks=((1, 1, -1, .24), (-1, 1, 1, .12)), rough=(1, .5)), 1.2, .76, .92, 1600, 1024)

# a single spall
def chip(p):
    e = box(p, (0, .05, 0), (.13, .055, .09), .006)
    for n, o in (((1, .9, .4), .1), ((-.8, .7, -1), .09), ((-1, .3, .8), .11), ((.6, .5, -.9), .1)):
        n = T(list(n)); n = n / n.norm(); e = torch.maximum(e, (p * n).sum(-1) - o)
    return e + .03 * (fbm(p * 18, 3) - .5)
sculpt(O + "chip", chip, (-.17, -.03, -.13), (.17, .14, .13), res=90, tris=70, tex=128, geo=90)

# a heap of waste: a low cone of fines with spalls of every size lying in it
r = random.Random(7)
shards = []
for i in range(150):
    a = r.random() * 6.283; k = r.random() ** .6
    x, z = math.cos(a) * 1.45 * k, math.sin(a) * 1.15 * k
    y = .62 * max(0, 1 - k) ** .9 + .06
    s = r.uniform(.09, .23) * (1.4 if r.random() < .12 else 1)
    shards.append(((x, y, z), (s * r.uniform(.8, 1.5), s * r.uniform(.35, .7), s), (r.uniform(-40, 40), r.uniform(0, 180), r.uniform(-40, 40))))
def heap(p):
    d = ellipsoid(p, (0, -.26, 0), (1.4, .72, 1.1)) + .26 * (fbm(p * 4.5, 4) - .5)
    for c, half, (ax, ay, az) in shards:
        q = rot(rot(rot(p, c, ay, 1), c, ax, 0), c, az, 2)
        e = box(q, c, half, .006)
        v = q - T(list(c))
        for n in ((1, 1, .5), (-.6, 1, -1)):
            n = T(list(n)); n = n / n.norm(); e = torch.maximum(e, (v * n).sum(-1) - half[0] * .62)
        d = torch.minimum(d, e)
    return torch.maximum(d + .012 * (fbm(p * 30, 2) - .5), -p[:, 1])
sculpt(O + "heap", heap, (-1.8, -.03, -1.5), (1.8, 1.15, 1.5), res=380, tris=3500, tex=1024, geo=260)
