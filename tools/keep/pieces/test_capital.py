from sculpt import *
# a stiff-leaf capital, 0.62 m across: a bell, two rows of curling leaves, an abacus
def f(p):
    bell = lathe(p, [(0, 0), (.17, 0), (.175, .05), (.17, .16), (.2, .28), (.27, .4), (.27, .42), (0, .42)])
    q = p.clone(); ab = box(q, (0, .47, 0), (.31, .05, .31), .012); ab = ss(ab, torus(p, (0, .425, 0), .40, .035), .01)
    d = su(bell, ab, .02)
    neck = torus(p, (0, .03, 0), .175, .026)
    for n, off, y0, h, rr, s in ((8, 0, .05, .2, .19, 1.0), (8, math.pi / 8, .12, .27, .2, 1.15)):
        l = polar(p, n, off); x, y, z = l[:, 0], l[:, 1], l[:, 2]; t = ((y - y0) / h).clamp(0, 1)
        out = rr + .015 + .09 * s * t**2.6; wid = .062 * s * torch.sqrt((1 - t**3).clamp_min(0)) + .006
        leaf = torch.sqrt((x / wid)**2 * .0004 + (z - out)**2 + 1e-9) - .018 + .007 * torch.exp(-(x / .006)**2) + .004 * torch.cos(x * 180 + y * 60)
        leaf = torch.maximum(torch.maximum(leaf, x.abs() - wid), torch.maximum(y0 - y, y - y0 - h))
        curl = ellipsoid(l, (0, y0 + h - .005, rr + .1 * s), (.045 * s, .028, .034)); curl = curl + .004 * torch.cos(x * 160)
        d = su(d, su(leaf, curl, .02), .012)
    return su(d, neck, .006)
sculpt("res://assets/castle/keep/test/capital", weather(f, .006, .0008, .0004), (-.36, -.01, -.36), (.36, .56, .36), res=300, tris=5000, tex=1024,
       paint_a=lambda p: ((p[:, 1] > .02) & (p[:, 1] < .42) & (torch.sqrt(p[:, 0]**2 + p[:, 2]**2) < .215 + .12 * (p[:, 1] / .42)**3)), gilt=lambda p: (p[:, 1] < .06) | ((p[:, 1] > .455) & (p[:, 1] < .485)))
