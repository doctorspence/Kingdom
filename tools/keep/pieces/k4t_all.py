"""The throne end of the Throne Hall: throne, great cross, two helmed knights, the painted wall. Run all, or name the ones to make."""
import sys
from sculpt import *
import sculpt as S
OUT = "res://assets/castle/keep/k4t/"
want = sys.argv[1:]
go = lambda n: not want or n in want

def lion(p):   # crouching, looks to +z, about 0.9 long, 0.75 high
    m = mirror(p); d = capsule(p, (0, .31, -.34), (0, .37, .12), .165, .175)
    d = su(d, ellipsoid(m, (.11, .24, -.30), (.105, .21, .20)), .05)
    d = su(d, path(m, [(.13, .16, -.22), (.15, .06, -.12), (.15, .045, .04)], [.075, .05, .045], .03), .03)   # hind foot
    d = su(d, path(m, [(.12, .36, .12), (.125, .20, .24), (.12, .07, .34)], [.085, .066, .055], .03), .04)
    d = su(d, ellipsoid(m, (.12, .045, .42), (.07, .05, .11)), .03)
    for k in (-1, 0, 1): d = ss(d, capsule(m, (.12 + k * .036, .06, .56), (.12 + k * .03, .075, .47), .008), .012)   # toes
    mane = ellipsoid(p, (0, .52, .22), (.21, .235, .19)); a = torch.atan2(p[:, 0], p[:, 1] - .50); r = torch.sqrt(p[:, 0]**2 + (p[:, 1] - .50)**2)
    mane = mane - .016 * torch.sin(a * 13 + 5 * torch.sin(r * 26)) * ((r - .04) / .1).clamp(0, 1)
    d = su(d, mane, .04)
    h = ellipsoid(p, (0, .555, .37), (.115, .125, .135)); h = su(h, box(p, (0, .50, .485), (.062, .05, .06), .035), .04)
    h = su(h, ellipsoid(m, (.052, .615, .435), (.05, .022, .04)), .02); h = su(h, ellipsoid(p, (0, .528, .545), (.034, .022, .018)), .012)
    h = ss(h, ellipsoid(m, (.052, .578, .478), (.022, .016, .022)), .008); h = su(h, sphere(m, (.052, .578, .463), .017), .003)
    h = ss(h, box(p, (0, .478, .54), (.055, .009, .06), .004), .012)
    d = su(d, h, .03); d = su(d, ss(ellipsoid(m, (.112, .67, .30), (.04, .05, .025)), ellipsoid(m, (.112, .67, .325), (.022, .032, .016)), .008), .02)
    return su(d, path(p, [(.02, .30, -.48), (.16, .16, -.52), (.27, .10, -.36), (.28, .16, -.14)], [.03, .026, .024, .045], .02), .03)
def throne(p):
    x, y, z = p[:, 0], p[:, 1], p[:, 2]; m = mirror(p)
    d = un(box(p, (0, .07, 0), (.98, .07, .66), .015), box(p, (0, .165, -.02), (.92, .04, .60), .02))
    seat = box(p, (0, .44, -.03), (.62, .26, .50), .02)
    u = torch.remainder(x + .155, .31) - .155; q = torch.stack([u, y, z], -1)   # a little arcade under the seat
    seat = ss(seat, torch.maximum(torch.minimum(cyl(q, (0, .49, .50), .105, .07, 2), box(q, (0, .36, .50), (.105, .13, .07))), x.abs() - .56), .012)
    seat = su(seat, box(p, (0, .70, -.02), (.66, .035, .54), .025), .01); d = su(d, seat, .01)
    d = su(d, ellipsoid(p, (0, .755, .04), (.56, .085, .46)), .02)
    for s in (-1, 1):
        l = p.clone(); l[:, 0] = l[:, 0] * s - .79; l[:, 1] = l[:, 1] - .19; l = l / torch.tensor([.98, 1.06, 1.12], device=D); d = su(d, lion(l) * .98, .02)
    arm = box(m, (.79, 1.03, -.06), (.135, .055, .56), .03); arm = su(arm, cyl(m, (.79, 1.05, .50), .10, .14, 0, .02), .03); d = su(d, arm, .03)
    out = torch.minimum(torch.maximum(x.abs() - .84, y - 3.05), torch.sqrt(x * x + (y - 3.05)**2) - .84)   # the back: a round-headed slab
    back = extrude(out, z + .54, .11, .02); inn = out + .17
    back = ss(back, extrude(inn, z + .40, .055, .015), .015); back = ss(back, extrude((out + .085).abs() - .018, z + .42, .02), .012)
    a = torch.atan2(x, y - 3.05); run = torch.where(y > 3.05, a.abs() * .755, (y - 3.05).abs()); g = (torch.remainder(run, .15) - .075); rim = torch.where(y > 3.05, torch.sqrt(x * x + (y - 3.05)**2) - .755, x.abs() - .755)
    back = su(back, torch.sqrt(g * g + rim * rim + (z + .43)**2) - .030, .006)
    c = pattee(x, y - 2.72, .46); back = su(back, extrude(c, z + .45, .055, .02), .01); back = ss(back, extrude(c + .05, z + .39, .012, .004), .008); back = su(back, ellipsoid(p, (0, 2.72, -.39), (.085, .085, .05)), .01)
    dia = torch.minimum(torch.remainder(x + y, .16), torch.remainder(x - y, .16)); back = torch.where((y < 2.1) & (inn < -.03), back + .006 * (1 - (dia / .03 - 1).abs().clamp(0, 1)), back)
    d = su(d, back, .015)
    post = cyl(m, (.92, 1.75, -.52), .075, 1.62, 1, .01); post = post - .010 * torch.sin(torch.atan2(m[:, 0] - .92, z + .52) * 2 + y * 26); d = su(d, post, .01)
    for yy in (1.2, 2.3, 3.38): d = su(d, torus(m, (.92, yy, -.52), .078, .024), .01)
    d = su(d, sphere(m, (.92, 3.52, -.52), .115), .02); d = su(d, capsule(m, (.92, 3.6, -.52), (.92, 3.74, -.52), .03, .012), .02)
    return su(d, extrude(pattee(x, y - 4.12, .25), z + .54, .05, .015), .02)
def throne_gilt(p):
    x, y, z = p[:, 0], p[:, 1], p[:, 2]; out = torch.minimum(torch.maximum(x.abs() - .84, y - 3.05), torch.sqrt(x * x + (y - 3.05)**2) - .84)
    g = ((out > -.17) & (z > -.49) & (z < -.3) & (y > 1.12)) | ((pattee(x, y - 2.72, .47) < 0) & (z > -.47) & (z < -.33) & ((pattee(x, y - 2.72, .47) > -.062) | (torch.sqrt(x**2 + (y - 2.72)**2) < .1))) | (y > 3.86)
    g |= ((x.abs() - .92)**2 + (z + .52)**2 < .021) & (y > .95) & ((y > 3.33) | ((y - 1.2).abs() < .035) | ((y - 2.3).abs() < .035)); g |= (y > .665) & (y < .705) & (z > -.4); g |= (y > .97) & (y < 1.12) & (z > .42)
    return g
def cross(p):
    x, y, z = p[:, 0], p[:, 1], p[:, 2]; s = 2.2; c = pattee(x, y, s); d = extrude(c, z, .10, .03)
    d = su(d, extrude((c + .07).abs() - .055, z - .11, .045, .02), .02); d = su(d, torch.sqrt((c + .20)**2 + (z - .10)**2) - .022 * (1 + .35 * torch.sin((x + y) * 60)), .008)
    a, b = torch.maximum(x.abs(), y.abs()), torch.where(x.abs() > y.abs(), y, x); fil = torch.sin(a * 34 + 2.2 * torch.sin(b * 22)) * torch.sin(b * 34 + 2.2 * torch.sin(a * 22)); d = torch.where((c < -.24) & (z > .05), d - .010 * fil.clamp(-.3, 1), d)
    for t, r in ((.62, .115), (1.02, .135), (1.46, .155), (1.90, .12)):
        q = torch.stack([b, a - t, z], -1); d = su(d, torus(q, (0, 0, .11), r + .02, .026, 2), .01); d = su(d, ellipsoid(q, (0, 0, .11), (r, r, .075)), .004)
    q = torch.stack([b.abs(), a, z], -1)
    for u, t in ((.40, 1.80), (.22, 1.24), (.52, 2.02)): d = su(d, torus(q, (u, t, .11), .062, .016, 2), .008); d = su(d, ellipsoid(q, (u, t, .11), (.052, .052, .045)), .004)
    d = su(d, torus(p, (0, 0, .12), .36, .05, 2), .02); d = su(d, torus(p, (0, 0, .14), .24, .02, 2), .01); return su(d, ellipsoid(p, (0, 0, .12), (.21, .21, .13)), .005)
def gems(p, odd):
    x, y, z = p[:, 0], p[:, 1], p[:, 2]; a, b = torch.maximum(x.abs(), y.abs()), torch.where(x.abs() > y.abs(), y, x); r = torch.zeros_like(x, dtype=torch.bool)
    for i, (t, e) in enumerate(((.62, .115), (1.02, .135), (1.46, .155), (1.90, .12))): 
        if i % 2 == odd: r |= (b**2 + (a - t)**2 < (e - .004)**2)
    if odd: 
        for u, t in ((.40, 1.80), (.22, 1.24), (.52, 2.02)): r |= ((b.abs() - u)**2 + (a - t)**2 < .049**2)
    else: r |= x * x + y * y < .205**2
    return r & (z > .11)
def body(p, pose):   # a helmed knight, 2.2 m, looks to +z
    x, y, z = p[:, 0], p[:, 1], p[:, 2]; m = mirror(p); a = torch.atan2(x, z)
    r = torch.as_tensor(np.interp(np.linspace(0, 2.4, 241), [0, .22, .60, 1.05, 1.18, 1.45, 1.62, 1.72, 2.4], [.27, .285, .26, .20, .19, .235, .235, .12, .1]), dtype=torch.float32, device=D)[(y * 100).long().clamp(0, 240)]
    fold = (.020 * torch.sin(a * 11 + 1.3 * torch.sin(y * 4)) + .010 * torch.sin(a * 23 + 2)) * ((1.12 - y) / .7).clamp(0, 1)
    d = (torch.sqrt(x * x + (z * 1.42)**2 + 1e-9) - r - fold) * .68; d = torch.maximum(d, torch.maximum(.20 - y, y - 1.76))
    d = su(d, torus(p * torch.tensor([1, 1, 1.42], device=D), (0, 1.13, 0), .195, .022), .012)   # belt
    d = su(d, capsule(m, (.10, 1.63, -.01), (.255, 1.58, 0), .085, .10), .05)
    for s in (-1, 1): d = su(d, un(capsule(p, (s * .11, .30, .03), (s * .12, .10, .04), .07, .055), ellipsoid(p, (s * .13, .065, .12), (.058, .05, .15))), .02)
    cloak = box(p, (0, .92, -.17), (.33, .78, .045), .04) - .022 * torch.sin(x * 34 + 2 * torch.sin(y * 3)) * ((1.6 - y) / 1.2).clamp(0, 1); d = su(d, cloak, .04)
    if pose == 0:   # both hands on the sword
        for s in (-1, 1): d = su(d, path(p, [(s * .27, 1.57, .01), (s * .345, 1.30, .10), (s * .06, 1.17, .29)], [.085, .070, .052], .02), .025)
        d = su(d, ellipsoid(p, (0, 1.17, .30), (.085, .07, .06)), .03); d = su(d, sphere(p, (0, 1.29, .30), .042), .01)
        d = su(d, box(p, (0, 1.075, .30), (.155, .017, .020), .012), .012); d = su(d, box(p, (0, .57, .30), (.036, .50, .013), .010), .008)
    else:   # a long kite shield before him, a spear beside
        q = p.clone(); q[:, 0] = q[:, 0] + .06; X, Y = q[:, 0], q[:, 1]
        w = torch.minimum(torch.maximum(X.abs() - .27, Y - 1.22), torch.sqrt(X * X + ((Y - 1.12) * .95)**2) - .29); w = torch.maximum(w, X.abs() * .955 - (Y - .10) * .295 / .955); Z = z - .26 + .9 * X * X
        d = su(d, extrude(w, Z, .022, .012), .015); d = su(d, extrude(w.abs() - .012, Z - .025, .012, .008), .006); d = su(d, extrude(pattee(X, Y - .98, .19), Z - .03, .010, .006), .005); d = su(d, sphere(p, (-.06, .98, .30), .045), .008)
        d = su(d, path(p, [(.27, 1.57, .01), (.375, 1.32, .06), (.36, 1.38, .22)], [.085, .070, .052], .02), .025); d = su(d, path(p, [(-.27, 1.57, .01), (-.35, 1.30, .05), (-.20, 1.14, .17)], [.085, .070, .055], .02), .025)
        d = su(d, ellipsoid(p, (.36, 1.39, .24), (.055, .065, .055)), .02); d = su(d, capsule(p, (.36, .05, .25), (.36, 2.10, .25), .017), .01); d = su(d, box(rot(p, (.36, 2.20, .25), 45), (.36, 2.20, .25), (.028, .11, .028), .012), .02)
    helm = cyl(p, (0, 1.925, .015), .128, .155, 1, .022); helm = su(helm, ellipsoid(p, (0, 1.90, .03), (.128, .16, .135)), .02); helm = torch.maximum(helm, y - 2.08)
    helm = su(helm, box(p, (0, 1.90, .155), (.012, .17, .016), .006), .006); helm = su(helm, torch.maximum(torch.sqrt(x * x + (z - .02)**2) - .148, (y - 1.975).abs() - .016), .006)
    helm = ss(helm, torch.maximum((y - 1.948).abs() - .0085, torch.maximum(-z + .06, x.abs() - .105)), .004)
    h = p.clone(); u = torch.remainder(h[:, 0] + .0125, .025) - .0125; v = torch.remainder(h[:, 1], .03) - .015; hole = torch.maximum(torch.sqrt(u * u + v * v) - .0055, torch.maximum((x.abs() - .06).abs() - .032, torch.maximum((y - 1.85).abs() - .045, .1 - z))); helm = ss(helm, hole, .003)
    d = su(d, torus(p, (0, 1.745, .0), .115, .035), .03); d = su(d, helm, .010)
    mail = .0022 * torch.sin(x * 330) * torch.sin(y * 330 + (z * 200)); d = torch.where((x.abs() > .24) & (y > 1.2) & (y < 1.66), d - mail, d)
    return su(d, box(p, (0, .03, .04), (.33, .03, .26), .012), .004)
def coat(p): x, y, z = p[:, 0], p[:, 1], p[:, 2]; return (y > .22) & (y < 1.66) & (x.abs() < .262) & (z > -.10)
def chest(p): x, y, z = p[:, 0], p[:, 1], p[:, 2]; return (pattee(x, y - 1.44, .115) < 0) & (z > .05)
def shieldface(p): X = p[:, 0] + .06; return (X.abs() < .3) & (p[:, 1] < 1.42) & (p[:, 1] > .1) & (p[:, 2] - .26 + .9 * X * X > -.005)

if go("throne"): sculpt(OUT + "throne", weather(throne, .010, .0010, .0005), (-1.08, -.02, -.72), (1.08, 4.42, .80), res=430, tris=16000, tex=2048, geo=260, gilt=throne_gilt,
    paint_a=lambda p: (((p[:, 1] > .705) & (p[:, 1] < .9) & (p[:, 0].abs() < .56) & (p[:, 2] > -.42)) | ((pattee(p[:, 0], p[:, 1] - 2.72, .47) < -.05) & (p[:, 2] > -.47) & (p[:, 2] < -.33) & (p[:, 1] > 2.2))), 
    paint_b=lambda p: (p[:, 0].abs() < .66) & (p[:, 1] > 1.0) & (p[:, 1] < 3.75) & (p[:, 2] < -.45) & (p[:, 2] > -.5))
if go("cross"): sculpt(OUT + "cross", weather(cross, .004, .0006, 0), (-2.28, -2.28, -.14), (2.28, 2.28, .30), res=520, tris=16000, tex=2048, geo=260, paint_a=lambda p: gems(p, 0), paint_b=lambda p: gems(p, 1), gilt=lambda p: ~(gems(p, 0) | gems(p, 1)))
for n, k in (("knight_sword", 0), ("knight_shield", 1)):
    if go(n): sculpt(OUT + n, weather(lambda p: body(p, k), .008, .0009, .0004), (-.47, -.01, -.30), (.47, 2.34, .46), res=400, tris=7000, tex=1024, geo=240,
        paint_a=lambda p: (chest(p) if k == 0 else (pattee(p[:, 0] + .06, p[:, 1] - .98, .19) < 0) & shieldface(p)), paint_b=lambda p: (coat(p) & ~chest(p)) if k == 0 else (shieldface(p) & ~(pattee(p[:, 0] + .06, p[:, 1] - .98, .19) < 0)) | (coat(p) & ~shieldface(p)),
        gilt=lambda p: (p[:, 1] > 1.955) & (p[:, 1] < 1.995) & (p[:, 0].abs() < .16) & (p[:, 2] > -.14))
if go("wall"):
    from surface import *
    W, H = 1024, 2048; w, h = 6.2, 14.0; y, x = np.mgrid[0:H, 0:W]; X = (x + .5) / W * w - w / 2; Y = h - (y + .5) / H * h; cy = 9.7; r = np.hypot(X, Y - cy); a = np.arctan2(X, Y - cy)
    age = cloud((H, W), 3, 2.0, 2); fine = cloud((H, W), 4, 1.2, 20); red = paint(np.ones((H, W, 3), np.float32) * rgb("#5E1518"), rgb("#7E2226"), step(.35, .7, age)); gold = rgb("#B98C3C") * (0.8 + .4 * fine[..., None])
    big = np.clip((np.cos(a * 16) - .55) * r * .30, 0, 1); wavy = np.clip((np.cos(a * 16 + np.pi + .35 * np.sin(r * 7)) - .80) * r * .45, 0, 1); ray = np.clip(np.maximum(big, wavy) * 60 / W * 60, 0, 1) * step(5.2, 4.0, r) * step(.9, 1.2, r)
    def star(X, Y, pit): u = (X + pit * .5 * (np.floor(Y / pit) % 2)) / pit; u = (u - np.floor(u) - .5) * pit; v = (Y / pit - np.floor(Y / pit) - .5) * pit; l = np.maximum(abs(u), abs(v)); m = np.minimum(abs(u), abs(v)); return np.clip((np.minimum(.018 + .30 * l - m, .085 - l)) * 160, 0, 1)
    dots = star(X, Y, .42) * step(4.0, 5.0, r); hoop = np.clip((.035 - abs(r - 3.02)) * 160, 0, 1) + np.clip((.012 - abs(r - 2.90)) * 160, 0, 1)
    edge = np.minimum(w / 2 - .09 - abs(X), 99); edge = np.where(Y > 10.9, 3.02 - np.hypot(X, Y - 10.9), edge); band = (edge < .34); zig = np.clip((.045 - abs(abs((Y * 2.6) % 1 - .5) * .44 - (edge - .06))) * 120, 0, 1); lines = np.clip((.016 - np.minimum(abs(edge - .36), abs(edge - .02))) * 160, 0, 1)
    lime = rgb("#CFC4A8"); c = red; m = np.clip(ray + dots * (~band) + hoop * (~band), 0, 1); c = paint(c, 0, 0) if False else c + (gold - c) * m[..., None]
    c = np.where(band[..., None], lime * (.8 + .3 * fine[..., None]), c); c = c + (rgb("#7E2226") - c) * (zig * band)[..., None]; c = c + (gold - c) * lines[..., None]
    lost = step(.60, .72, age * .7 + fine * .42); c = c + (rgb("#A79C86") * (.75 + .4 * fine[..., None]) - c) * (lost * .85)[..., None]; c *= (1 - .45 * step(2.5, 0, Y) * cloud((H, W), 9, 1.8, 2))[..., None]
    save_set(OUT + "wall", np.clip(c * .9, 0, 1), .6 + .25 * fine - .3 * lost + .1 * m, metres=w, depth=.02, rough=np.where(m > .5, .42, .9), metal=(m * (1 - lost) * (~band)) * .85, ao=False)
