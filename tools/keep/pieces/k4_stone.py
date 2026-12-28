"""The Throne Hall's carved stone: capitals, corbels, bosses.   keep.py py tools/keep/pieces/k4_stone.py [names]"""
import sys
from sculpt import *
O = "res://assets/castle/keep/k4/"
want = sys.argv[1:]
def go(n, *a, **k):
    if not want or n in want: sculpt(O + n, *a, **k)
def sbox(x, z, w, d, pw=4.0): return ((x.abs() / w)**pw + (z.abs() / d)**pw + 1e-9)**(1 / pw)
def helm(p, c, s, yaw=0.0, tip=0.0):   # a helmed knight's head, its face toward +z: flat-topped helm, brow band, nasal bar, eye slit, mail below
    q = rot(p, c, yaw, 1); q = rot(q, c, tip, 0); x, y, z = (q[:, 0] - c[0]) / s, (q[:, 1] - c[1]) / s, (q[:, 2] - c[2]) / s
    r = torch.sqrt(x * x + (z * .92)**2 + 1e-9)
    h = torch.maximum(r - (.30 - .05 * y.clamp(0, 1) + .02 * torch.cos(y * 3)), (y - .02).abs() - .36); h = h - .03
    band = torch.maximum((r - .335).abs() - .028, (y - .07).abs() - .05); bar = torch.maximum(x.abs() - .045, torch.maximum((r - .34).abs() - .035, (y + .08).abs() - .28))
    slit = torch.maximum((y - .005).abs() - .028, torch.maximum(x.abs() - .24, .2 - z)); mail = torch.sqrt((x / 1.15)**2 + ((y + .46) / .8)**2 + (z / 1.1)**2) * .36 / .36 - .36
    d = su(su(h, band, .02), bar, .02); d = ss(d, slit, .015); d = su(d, mail + .012 * torch.sin(x * 60) * torch.sin(y * 60), .05); return d * s
def capital(w0, d0, w1, d1, H, heads):
    def f(p):
        x, y, z = p[:, 0], p[:, 1], p[:, 2]; t = (y / H).clamp(0, 1); k = t**1.7; w = w0 + (w1 - w0) * k; dd = d0 + (d1 - d0) * k
        bell = (sbox(x, z, w * .9, dd * .92) - 1) * torch.minimum(w, dd) * .85; bell = torch.maximum(bell, y - H * .86); bell = torch.maximum(bell, -y)
        d = bell; ang = torch.atan2(x, z.clamp_min(-.05)); step = math.radians(30)
        for row, off, y0, y1, fat in ((0, 0.0, .02, .50, 1.0), (1, .5, .16, .80, 1.12)):
            i = torch.round(ang / step - off); i = i.clamp(-3 if off == 0 else -3, 3 if off == 0 else 2); a = (i + off) * step; s, c = torch.sin(a), torch.cos(a)
            u = ((y / H - y0) / (y1 - y0)); ty = u.clamp(0, 1); hh = (y0 + (y1 - y0) * ty); kk = hh**1.7; ww = w0 + (w1 - w0) * kk; dz = d0 + (d1 - d0) * kk
            R = 1 / ((s.abs() / ww)**4 + (c / dz)**4 + 1e-9)**.25; along = x * s + z * c; side = x * c - z * s; W = ww * .5
            wid = W * .56 * fat * torch.sqrt((1 - (ty * 1.5 - .62).abs().clamp(0, 1)**2.2).clamp_min(.02)) * (1 + .13 * torch.cos(ty * 19)); out = R * .94 + .10 * W * ty + .55 * W * (ty - .55).clamp_min(0)**1.5 * 2.2
            leaf = torch.sqrt((side / wid)**2 + ((along - out) / (.17 * W))**2 + ((u - .5).abs() * 2 - .9).clamp_min(0)**2 * 30 + 1e-9) - 1; leaf = leaf * .17 * W * .8
            leaf = leaf + .035 * W * torch.exp(-(side / (.07 * W))**2); d = su(d, leaf, .02)
            cy = y0 + (y1 - y0) * .93; ck = w0 + (w1 - w0) * cy**1.7; cd = d0 + (d1 - d0) * cy**1.7; RR = 1 / ((s.abs() / ck)**4 + (c / cd)**4 + 1e-9)**.25
            q = torch.stack([side / (.34 * W * fat), (y / H - cy) * H / (.22 * W), (along - RR * .98 - .33 * W) / (.26 * W)], -1); curl = (ln(q) - 1) * .2 * W; d = su(d, curl, .03)
        if heads:
            for sx in (-1, 1): d = su(d, helm(p, (sx * (w1 - .10), H * .60, d1 - .13), .40, sx * 40, 14), .02)
        ab = box(p, (0, H * .90, d1 * .5 - .1), (w1 + .03, H * .045, d1 * .5 + .13), .012); ab = un(ab, box(p, (0, H * .97, d1 * .5 - .1), (w1 + .09, H * .04, d1 * .5 + .19), .025))
        neck = (sbox(x, z, w0 + .03, d0 + .03, 3.0) - 1) * .35; neck = torch.sqrt(neck.clamp_min(-.05)**2 + ((y - .03))**2) - .035
        return torch.maximum(su(su(d, ab, .02), neck, .01), -z - .12)
    def bellpaint(p):
        x, y, z = p[:, 0], p[:, 1], p[:, 2]; k = (y / H).clamp(0, 1)**1.7; return ((sbox(x, z, w0 + (w1 - w0) * k, d0 + (d1 - d0) * k) < 1.0) & (y < H * .86) & (y > .07)).float()
    def gold(p):
        y = p[:, 1]; return ((y < .068) | ((y > H * .935) & (y < H * .955)) | ((y > H * .86) & (y < H * .885))).float()
    return f, bellpaint, gold
f, a, g = capital(.47, .44, .80, 1.0, .95, True)
go("cap_great", weather(f, .006, .0008, .0004), (-1.02, -.03, -.13), (1.02, .98, 1.22), res=400, tris=9000, tex=1024, geo=230, paint_a=a, gilt=g)
f, a, g = capital(.34, .38, .55, .72, .79, False)
go("cap_slim", weather(f, .005, .0008, .0004), (-.70, -.03, -.13), (.70, .82, .95), res=340, tris=5000, tex=1024, geo=200, paint_b=a, gilt=g)
# corbels: a helmed knight and a beast bowed under the shaft they carry. The wall at z = 0, their top at y = .8
def knight(p):
    d = box(p, (0, .74, .38), (.44, .06, .42), .02); d = su(d, box(p, (0, .64, .34), (.38, .05, .36), .03), .03)
    x, y, z = p[:, 0], p[:, 1], p[:, 2]; sh = ellipsoid(p, (0, .40, .16), (.42, .28, .26)); d = su(d, sh, .06)
    d = su(d, helm(p, (0, .36, .46), .62, 0, 16), .03); q = mirror(p); arm = path(q, [(.36, .36, .2), (.45, .52, .34), (.34, .63, .52)], [.09, .075, .07], .03); d = su(d, arm, .03)
    d = su(d, capsule(p, (0, .16, .12), (0, -.10, .03), .20, .05), .08); return torch.maximum(d, -z)
go("corbel_knight", weather(knight, .006, .001, .0005), (-.58, -.18, -.02), (.58, .82, .85), res=320, tris=5000, tex=1024, geo=190, paint_a=lambda p: (p[:, 1] > .60) & (p[:, 1] < .69), gilt=lambda p: (p[:, 1] > .69) & (p[:, 1] < .72))
def beast(p):   # a lion's mask swallowing a shaft: brow, muzzle, teeth, mane
    q = mirror(p); x, y, z = q[:, 0], q[:, 1], q[:, 2]
    d = box(p, (0, .70, .52), (.62, .07, .62), .02); d = su(d, box(p, (0, .57, .46), (.54, .07, .54), .03), .03)
    d = su(d, ellipsoid(p, (0, .16, .42), (.42, .40, .44)), .07); d = su(d, ellipsoid(p, (0, .02, .80), (.24, .17, .20)), .08); d = su(d, ellipsoid(q, (.13, .05, .88), (.11, .09, .10)), .03); d = su(d, ellipsoid(p, (0, .13, .97), (.075, .05, .05)), .02)
    d = su(d, capsule(q, (.05, .30, .80), (.30, .34, .64), .065, .05), .03); d = ss(d, sphere(q, (.175, .22, .82), .066), .015); d = su(d, sphere(q, (.175, .22, .785), .055), .004)
    d = ss(d, ellipsoid(p, (0, -.13, .80), (.21, .055, .26)), .02); d = su(d, ellipsoid(p, (0, -.23, .66), (.19, .075, .20)), .05)
    for tx in (.05, .13): d = su(d, capsule(q, (tx, -.06, .93 - tx * .5), (tx, -.14, .92 - tx * .5), .028, .012), .008)
    for i in range(7):
        a = math.radians(-68 + i * 29); c = (math.cos(a) * .40, .16 + math.sin(a) * .40, .36); e = (math.cos(a) * .58, .14 + math.sin(a) * .56, .24)
        d = su(d, su(capsule(q, c, e, .085, .06), sphere(q, (e[0], e[1], e[2] + .05), .075), .03), .03)
    d = su(d, ellipsoid(q, (.33, .42, .46), (.09, .12, .07)), .03); d = su(d, capsule(p, (0, -.2, .3), (0, -.62, .05), .30, .07), .12); return torch.maximum(d, -z)
go("corbel_beast", weather(beast, .007, .001, .0005), (-.75, -.75, -.02), (.75, .79, 1.18), res=360, tris=8000, tex=1024, geo=210, paint_a=lambda p: ((p[:, 1] > .50) & (p[:, 1] < .625)) | (ellipsoid(p, (0, -.13, .80), (.23, .07, .28)) < 0), gilt=lambda p: ((p[:, 1] > .625) & (p[:, 1] < .655)) | (sphere(mirror(p), (.175, .22, .785), .06) < 0))
# the bosses are carved looking up (+y) and hung face down
def whorl(p, n, r0, r1, w, lift, off=0.0, turn=0.0):
    l = polar(p, n, off); x, y, z = l[:, 0], l[:, 1], l[:, 2]; t = ((z - r0) / (r1 - r0)).clamp(0, 1); x = x - turn * torch.sin(t * 2.2); wid = w * torch.sqrt((1 - (t * 1.6 - .6).abs().clamp(0, 1)**2.4).clamp_min(.02)) * (1 + .15 * torch.cos(t * 16))
    yy = lift * torch.sin(t * 2.6) + .02; e = torch.sqrt((x / wid)**2 + ((y - yy) / .055)**2 + (((t - .5).abs() * 2 - .94).clamp_min(0) * 8)**2 + 1e-9) - 1
    d = e * .045 + .016 * torch.exp(-(x / (w * .12))**2); return su(d, ellipsoid(l, (turn * .8, lift * .386 - .005, r1 - .01), (w * .55, .05, .06)), .02)
def leafboss(p):
    d = cyl(p, (0, -.10, 0), .40, .12, 1, .04); d = su(d, whorl(p, 8, .12, .50, .15, .13, 0, .10), .02); d = su(d, whorl(p, 8, .08, .36, .11, .22, math.pi / 8, .07), .02)
    c = polar(p, 6); d = su(d, sphere(p, (0, .17, 0), .11), .02); d = su(d, sphere(c, (0, .17, .13), .055), .015); return su(d, torus(p, (0, -.12, 0), .44, .05), .02)
go("boss_leaf", weather(leafboss, .004, .0008, .0004), (-.60, -.24, -.60), (.60, .34, .60), res=340, tris=5000, tex=1024, geo=200, paint_a=lambda p: (p[:, 1] < .02) & (torch.sqrt(p[:, 0]**2 + p[:, 2]**2) < .40), gilt=lambda p: (torus(p, (0, -.12, 0), .44, .06) < 0) | (torch.sqrt(p[:, 0]**2 + p[:, 2]**2) < .19) & (p[:, 1] > .10))
def lionboss(p):   # a lion's face in a rope wreath, looking down
    q = torch.stack([p[:, 0], -p[:, 2], p[:, 1]], -1); m = mirror(q); x, y, z = m[:, 0], m[:, 1], m[:, 2]
    d = cyl(p, (0, -.12, 0), .42, .10, 1, .03); a = torch.atan2(p[:, 0], p[:, 2]); rr = torch.sqrt(p[:, 0]**2 + p[:, 2]**2); tw = torch.sin(a * 16 + torch.atan2(p[:, 1] + .04, rr - .45) * 2)
    d = su(d, torus(p, (0, -.04, 0), .45, .075) - .012 * tw, .015); d = su(d, ellipsoid(q, (0, .0, .03), (.27, .29, .22)), .04); d = su(d, ellipsoid(q, (0, -.09, .22), (.15, .10, .13)), .05); d = su(d, ellipsoid(m, (.075, -.08, .29), (.07, .06, .06)), .02); d = su(d, ellipsoid(q, (0, -.03, .34), (.05, .035, .035)), .015)
    d = su(d, capsule(m, (.03, .10, .23), (.19, .13, .14), .042, .032), .02); d = ss(d, sphere(m, (.11, .045, .235), .043), .012); d = su(d, sphere(m, (.11, .045, .21), .037), .004); d = ss(d, ellipsoid(q, (0, -.19, .22), (.13, .028, .16)), .015); d = su(d, ellipsoid(q, (0, -.24, .15), (.11, .045, .11)), .03)
    for i in range(8):
        g = math.radians(-80 + i * 23); d = su(d, capsule(m, (math.cos(g) * .24, math.sin(g) * .25, .02), (math.cos(g) * .39, math.sin(g) * .39, .03), .06, .035), .02)
    return d
go("boss_lion", weather(lionboss, .004, .0008, .0004), (-.58, -.26, -.58), (.58, .42, .58), res=340, tris=5000, tex=1024, geo=200, paint_a=lambda p: (p[:, 1] < .0) & (torch.sqrt(p[:, 0]**2 + p[:, 2]**2) < .38), gilt=lambda p: torus(p, (0, -.04, 0), .45, .095) < 0)
def sun(p):
    d = cyl(p, (0, -.10, 0), .62, .12, 1, .04); d = su(d, torus(p, (0, .02, 0), .50, .06), .02); d = su(d, whorl(p, 12, .52, .96, .13, .12, 0, .06), .02); l = polar(p, 12, math.pi / 12); d = su(d, capsule(l, (0, -.02, .5), (0, .0, 1.06), .07, .015), .02)
    c = torch.maximum(pattee(p[:, 0], p[:, 2], .43), (p[:, 1] - .05).abs() - .06) - .015; d = su(d, c, .01); return su(d, su(torus(p, (0, .16, 0), .10, .035), sphere(p, (0, .08, 0), .12), .02), .02)
go("boss_sun", weather(sun, .004, .0008, .0004), (-1.1, -.24, -1.1), (1.1, .26, 1.1), res=400, tris=9000, tex=1024, geo=240, paint_a=lambda p: (torch.maximum(pattee(p[:, 0], p[:, 2], .43), -p[:, 1]) - .02 < 0), paint_b=lambda p: (torch.sqrt(p[:, 0]**2 + p[:, 2]**2) < .46) & (p[:, 1] < .045), gilt=lambda p: (torus(p, (0, .02, 0), .50, .07) < 0) | (capsule(polar(p, 12, math.pi / 12), (0, -.02, .5), (0, .0, 1.06), .08, .025) < 0))
# for the arcade and the gallery: a small leaf capital (its shaft's middle at the origin), and a run of vine scroll 0.775 m long that joins its neighbours
f, a, g = capital(.072, .072, .135, .135, .315, False)
go("cap_small", weather(f, .0025, .0004, .0002), (-.24, -.02, -.13), (.24, .33, .24), res=300, tris=1800, tex=512, geo=150, paint_a=a, gilt=g)
def frieze(p):
    L = .775; x = p[:, 0] / L * 2 * math.pi; y, z = p[:, 1], p[:, 2]; d = box(p, (0, 0, .004), (.5, .098, .010))
    c, s = torch.cos(x), torch.sin(x); wave = .040 * s; slope = .040 * 2 * math.pi / L * c; stem = torch.sqrt(((y - wave) / torch.sqrt(1 + slope**2))**2 + (z - .024)**2 + 1e-9) - .0155; d = su(d, stem, .008)
    for k in (-1.5, -1, -.5, 0, .5, 1, 1.5):
        cx = (k + .25) * L; up = -1 if (k * 2) % 2 == 0 else 1; cy = up * .018; q = p - T((cx, cy, 0)); r = torch.sqrt(q[:, 0]**2 + q[:, 1]**2 + 1e-9); a = torch.atan2(q[:, 1] * up, q[:, 0])
        sp = torch.sqrt((r - (.066 - .010 * a / math.pi))**2 + (z - .026)**2 + 1e-9) - .0115; d = su(d, sp, .007)
        g = torch.round(a / (2 * math.pi / 5)) * (2 * math.pi / 5); lx, ly = r * torch.cos(a - g), r * torch.sin(a - g); pet = torch.sqrt(((lx - .029) / .021)**2 + (ly / .0135)**2 + ((z - .030) / .017)**2 + 1e-9) - 1; d = su(d, pet * .0135, .005); d = su(d, sphere(q, (0, 0, .040), .0135), .003)
        for ang in (.9, 2.3): e = (cx + math.cos(ang) * .082, cy + up * math.sin(ang) * .072, .026); d = su(d, ellipsoid(p, e, (.024, .016, .015)), .008)
        for sx in (-1, 1): d = su(d, su(ellipsoid(p, (cx + sx * .125, -up * .058, .024), (.036, .019, .017)), ellipsoid(p, (cx + sx * .150, -up * .036, .026), (.017, .017, .015)), .008), .008)
    return torch.maximum(d, y.abs() - .1)
go("frieze", weather(frieze, .002, .0004, .0002), (-.3875, -.104, -.004), (.3875, .104, .066), res=420, tris=3000, tex=1024, geo=300, paint_a=lambda p: (p[:, 2] < .0165), gilt=lambda p: p[:, 2] > .036)
