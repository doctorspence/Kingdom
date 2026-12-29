"""Full grain sacks: slumped, creased, tied at the neck. Carved by tools/keep/sculpt.py; the weave is laid round them in the game.
   python tools/keep/keep.py py tools/gullet_mouth/yard_sacks.py"""
from sculpt import *
O = "res://assets/quarry_mouth/yard/"

def upright(seed, lean, fat):
    def bend(p):
        q = p.clone(); t = p[:, 1].clamp(0, 1)
        q[:, 0] = p[:, 0] - lean * t * t; q[:, 2] = p[:, 2] - lean * .35 * t
        return q
    def body(p):
        q = bend(p); x, y, z = q[:, 0], q[:, 1], q[:, 2]
        a = torch.atan2(z, x)
        d = ellipsoid(q, (0, .19, 0), (.31 * fat, .25, .26 * fat))
        d = su(d, ellipsoid(q, (.02, .34, 0), (.23 * fat, .24, .19)), .14)
        d = su(d, capsule(q, (0, .38, 0), (0, .60, 0), .15, .055), .09)
        d = su(d, ellipsoid(q, (.19, .085, .06), (.14, .09, .15)), .08)          # the grain's own weight, pushed out at the foot
        d = su(d, ellipsoid(q, (-.17, .09, -.08), (.15, .1, .14)), .08)
        return d, a, x, y, z
    def f(p):
        d, a, x, y, z = body(p)
        n = noise(p * 7 + seed)
        gather = step_(.36, .56, y) * step_(.66, .56, y)
        d = d + .026 * gather * torch.sin(a * 9 + 4 * n)                          # pleats drawn in under the cord
        fold = step_(.05, .2, y) * step_(.46, .26, y)
        d = d + .027 * fold * (torch.sin(y * 62 + 3.2 * torch.sin(a * 2 + seed) + 5 * n)).clamp_min(.2) * noise(p * 5 + 2 * seed)
        d = d + .040 * (noise(p * 6 + seed * 3) - .5) + .006 * (noise(p * 26) - .5)
        # the ears above the cord: a ragged frill of loose cloth
        q = bend(p); rr = torch.sqrt(q[:, 0]**2 + q[:, 2]**2 + 1e-9)
        top = .675 + .022 * torch.sin(a * 3 + seed) + .012 * torch.sin(a * 7)
        flare = .048 + (q[:, 1] - .59).clamp_min(0) * .22 + .015 * torch.sin(a * 5 + seed)
        frill = torch.maximum(torch.maximum((rr - flare).abs() - .011, .585 - q[:, 1]), q[:, 1] - top)
        d = su(d, frill, .025)
        d = su(d, torus(q, (0, .585, 0), .062, .017), .008)
        d = su(d, capsule(q, (.05, .58, .045), (.11, .45, .13), .011, .009), .01)   # the cord's loose end
        return -su(-d, p[:, 1], .045)                                             # flat where it stands
    def rope(p):
        q = bend(p)
        return (torch.minimum(torus(q, (0, .585, 0), .062, .017), capsule(q, (.05, .58, .045), (.11, .45, .13), .011, .009)) < .006).float()
    return f, rope

def step_(a, b, x):
    t = ((x - a) / (b - a)).clamp(0, 1); return t * t * (3 - 2 * t)

def damp(p):   # dirt and wet drawn up from the ground, with a ragged upper edge
    return step_(.24, .06, p[:, 1] + .12 * (noise(p * 9) - .5) + .05 * (noise(p * 30) - .5))

def lying(seed):
    def f(p):
        x, y, z = p[:, 0], p[:, 1], p[:, 2]
        n = noise(p * 7 + seed)
        d = ellipsoid(p, (-.08, .15, 0), (.38, .19, .27))
        d = su(d, ellipsoid(p, (-.24, .13, .02), (.22, .17, .29)), .1)
        d = su(d, ellipsoid(p, (.14, .14, -.02), (.24, .16, .23)), .12)
        d = su(d, capsule(p, (.22, .14, 0), (.42, .12, 0), .12, .045), .08)
        a = torch.atan2(z, y - .12)
        d = d + .018 * step_(.2, .38, x) * step_(.5, .42, x) * torch.sin(a * 9 + 3 * n)
        d = d + .028 * torch.sin(x * 48 + z * 22 + 6 * noise(p * 3 + seed)).clamp_min(.3) * noise(p * 5 + 4)
        d = d + .03 * (noise(p * 6 + seed * 3) - .5) + .006 * (noise(p * 26) - .5)
        rr = torch.sqrt((y - .12)**2 + z * z + 1e-9)
        flare = .04 + (x - .43).clamp_min(0) * .25 + .014 * torch.sin(a * 6)
        frill = torch.maximum(torch.maximum((rr - flare).abs() - .011, .43 - x), x - .51 - .012 * torch.sin(a * 3))
        d = su(d, frill, .022)
        d = su(d, torus(p, (.43, .12, 0), .052, .016, axis=0), .008)
        return -su(-d, p[:, 1], .05)
    rope = lambda p: (torus(p, (.43, .12, 0), .052, .016, axis=0) < .006).float()
    return f, rope

f, rope = upright(1.0, .09, 1.0)
sculpt(O + "sack_a", f, (-.45, -.02, -.4), (.48, .84, .4), res=300, tris=4200, tex=512, paint_a=rope, paint_b=damp, geo=200)
f, rope = upright(5.0, -.14, 1.12)
sculpt(O + "sack_b", f, (-.52, -.02, -.44), (.48, .84, .44), res=300, tris=4200, tex=512, paint_a=rope, paint_b=damp, geo=200)
f, rope = lying(9.0)
sculpt(O + "sack_c", f, (-.56, -.02, -.38), (.62, .42, .38), res=300, tris=3800, tex=512, paint_a=rope, paint_b=damp, geo=200)
