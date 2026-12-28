"""The skill and ability pictures: every subject sculpted in one pale, worn bone colour with strong light from the
upper left, so it reads like a carving set in its medal. All our own subjects. Shapes come from tools/item_icons/kit.py.
blender -b -P skills.py -- C:/out/skills.png 24 100 [only,these,names]
Then cut the sheet up with tools/build_skill_medals.gd (it replaces only the pictures on the sheet), let Godot import,
and rebuild the tester page with docs/skill_trees/build_tester.py."""
import os, sys
sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', 'item_icons'))
import kit
from kit import *

kit.SHEET_W = 13.3
B = mat('carved', (.30, .245, .15), (.50, .43, .29), .5, 0, (.80, .73, .55), bump=.16, noise_size=5, grime=.85)
T = mat('carved_dark', (.10, .07, .038), (.22, .16, .09), .6, 0, (.42, .33, .20), bump=.3, noise_size=8, grime=.8)
D = mat('hollow', (.006, .005, .004), (.014, .011, .008), .9, bump=0, grime=0)
S = math.sin
C = math.cos
only = sys.argv[sys.argv.index('--') + 4].split(',') if len(sys.argv) - sys.argv.index('--') > 4 else None
ICONS = {}


def icon(f):
    ICONS[f.__name__] = f


class part:
    """Everything made inside is moved, turned (degrees, clockwise) and scaled together."""
    def __init__(s, x=0, z=0, tilt=0, k=1., y=0., spin=0, pitch=0):
        s.a = (x, z, tilt, k, y, spin, pitch)

    def __enter__(s):
        s.before = set(bpy.data.objects)

    def __exit__(s, *e):
        x, z, tilt, k, y, spin, pitch = s.a
        r = bpy.data.objects.new('part', None)
        kit.col.objects.link(r)
        for o in set(bpy.data.objects) - s.before - {r}:
            if o.parent is None:
                o.parent = r
        r.rotation_euler = (Matrix.Rotation(math.radians(tilt), 3, 'Y') @ Matrix.Rotation(math.radians(pitch), 3, 'X') @ Matrix.Rotation(math.radians(spin), 3, 'Z')).to_euler()
        r.location, r.scale = (x, y, z), (k,) * 3


def g(x, z, cx, cz, sx, sz, a):
    return a * math.exp(-((x - cx) / sx) ** 2 - ((z - cz) / sz) ** 2)


def two(x, z, cx, cz, sx, sz, a):
    return g(abs(x), z, cx, cz, sx, sz, a)


def seg(x, z, ax, az, bx, bz):
    """How far a point is from a line."""
    dx, dz = bx - ax, bz - az
    t = max(0, min(1, ((x - ax) * dx + (z - az) * dz) / (dx * dx + dz * dz)))
    return math.hypot(x - ax - dx * t, z - az - dz * t)


def relief(half, f, dome=.2, thick=.05, m=B, rings=54, y=0., n=12):
    """A carved front: half an outline from the top down the right side, mirrored, and f(x, z) for its features."""
    pts = half + [(-x, z) for x, z in reversed(half) if x > .001]
    return plate(pts, m, thick, dome, (0, sum(p[1] for p in half) / len(half)), rings, lambda s, x, z: f(x, z) * min(1, (1 - s) * 9 + .12), y, edge=.4, n=n)


# --- weapons ---------------------------------------------------------------------------
def blade(z0, z1, w, m=B, t=.05, saw=0., y=0.):
    n, v, f = 60, [], []
    for i in range(n + 1):
        q = i / n
        z = z0 + (z1 - z0) * q
        r = w * (1 - .12 * q) * min(1, ((1 - q) * 3.1 + .01) ** .85) * (1 + saw * ((q * 9) % 1))
        for x, d in ((-r, 0), (-r * .72, .45), (-r * .16, 1 if q > .8 else .55), (0, 1 if q > .8 else .38), (r * .16, 1 if q > .8 else .55), (r * .72, .45), (r, 0), (0, -.6)):
            v.append((x, y - t * d * min(1, (1 - q) * 4), z))
    for i in range(n):
        for k in range(8):
            a, b = i * 8 + k, i * 8 + (k + 1) % 8
            f.append((a, b, b + 8, a + 8))
    return fix(mesh(v, f, m, False))


def sword(length=.92, w=.068, y=0.):
    """Upright, middle at 0, point up."""
    top, bot = length / 2, -length / 2
    guard = bot + length * .25
    blade(guard, top, w, y=y)
    k = w / .068
    loft([(-.17 * k, y, guard - .025), (-.08 * k, y - .01, guard + .01), (.08 * k, y - .01, guard + .01), (.17 * k, y, guard - .025)], [.034 * k, .026 * k, .026 * k, .034 * k], .03, B, 16)
    grip(0, bot + .05, guard, .03 * k, T, 5, y)
    ball((0, y, bot + .035), .05 * k, B)


def dagger(length=.7, w=.07, saw=0., y=0.):
    top, bot = length / 2, -length / 2
    guard = bot + length * .33
    blade(guard, top, w, saw=saw, y=y)
    loft([(-.12, y, guard + .01), (0, y - .01, guard - .01), (.12, y, guard + .01)], [.03, .024, .03], .028, B, 14)
    grip(0, bot + .03, guard, .03, T, 4, y)
    ball((0, y, bot + .02), .042, B)


def arrow(length=.95, y=0., k=1., head=True, barbs=False):
    top, bot = length / 2, -length / 2
    rod([(0, y, bot), (0, y, top - .1)], .019 * k, T)
    if head and barbs:
        plate([(0, top + .02), (.045 * k, top - .08), (.13 * k, top - .27), (.045 * k, top - .19), (0, top - .23), (-.045 * k, top - .19), (-.13 * k, top - .27), (-.045 * k, top - .08)], B, .02, .05 * k, y=y - .01, sharp=True, rings=8)
    elif head:
        plate([(0, top + .03), (.045 * k, top - .07 * k), (.085 * k, top - .17 * k), (.03 * k, top - .15 * k), (-.03 * k, top - .15 * k), (-.085 * k, top - .17 * k), (-.045 * k, top - .07 * k)], B, .02, 0, (0, top - .09 * k), 14, lambda s, x, z: .05 * max(0, 1 - abs(x) / (.09 * k)), y - .005, sharp=True)
        lathe([(.03 * k, top - .24 * k), (.034 * k, top - .2 * k), (.02 * k, top - .15 * k)], B, 14, (0, y, 0))
    for s in (-1, 1):
        q = [(0, bot + .04), (s * .075 * k, bot - .01), (s * .08 * k, bot + .16), (0, bot + .27)]
        plate(q, B, .012, .02, y=y - .012, rings=8, sharp=True, prof=lambda t, x, z: .008 * S((z - abs(x)) * 150))


def axe(length=.95, k=1., double=False):
    top, bot = length / 2, -length / 2
    rod([(0, 0, bot), (.012, 0, 0), (0, 0, top)], .032, T, [1.15, 1, 1])
    for s in ((-1, 1) if double else (-1,)):
        c = top - .16
        q = [(.0, c + .06), (.13, c + .075), (.24, c + .16)]
        q += [(.24 + .135 * S(math.pi * i / 10), c + .16 - .043 * i) for i in range(1, 11)]
        q += [(.16, c - .15), (.10, c - .07), (.0, c - .06)]
        q = [(s * x * k, c + (z - c) * k) for x, z in q]
        edge = lambda x, z: math.hypot((abs(x) / k - .22) / .15, ((z - c) / k + .05) / .22)
        plate(q, B, .02, .0, (s * .21 * k, c - .03 * k), 26, lambda t, x, z: .055 * min(1, (1 - t) * 3.2) + .03 * math.exp(-((abs(x) / k - .245) / .012) ** 2), n=6, sharp=True)
    loft([(0, 0, top - .25), (0, 0, top - .07)], .058, .075, B, 20)
    if not double:
        plate([(.03, top - .10), (.15, top - .07), (.15, top - .23), (.03, top - .21)], B, .06, .02, sharp=True, rings=6)


def hammer(length=.95):
    top, bot = length / 2, -length / 2
    rod([(0, 0, bot), (0, 0, top)], .034, T, [1.2, 1, 1])
    box((0, -.01, top - .14), (.44, .2, .21), B, .03, chip=.01)
    for s in (-1, 1):
        box((s * .2, -.012, top - .14), (.06, .24, .25), B, .025, chip=.008)
    lathe([(.05, bot), (.055, bot + .03), (.04, bot + .06)], B, 16)


def bow():
    P = [(.24, .45), (.17, .36), (.0, .27), (-.12, .12), (-.12, 0), (-.12, -.12), (.0, -.27), (.17, -.36), (.24, -.45)]
    loft(P, [.016, .032, .04, .046, .04, .032, .016], [.02, .04, .05, .055, .05, .04, .02], B, 20)
    loft([(-.12, -.0, -.09), (-.125, 0, .09)], .052, .062, T, 20, lambda a, t: 1 + .08 * S(t * 60))
    rod([(.235, .43), (.235, -.43)], .008, B)


def heater(k=1., cross=True, boss=False):
    q = [(-.33, .40), (0, .435), (.33, .40), (.335, .10), (.25, -.18), (.11, -.37), (0, -.46), (-.11, -.37), (-.25, -.18), (-.335, .10)]
    q = [(x * k, z * k) for x, z in q]
    f = (lambda s, x, z: .028 * (1 if min(abs(x) / k, abs(z / k - .12)) < .055 else 0)) if cross else None
    plate(q, B, .03, .11, rings=44, prof=f, n=9)
    outline_rim(q, .034 * k, B, -.03)
    if boss:
        ball((0, -.13, .06 * k), .10 * k, B)
    for x, z in ((-.27, .34), (.27, .34), (-.22, -.13), (.22, -.13)):
        rivet(x * k, -.08, z * k, .024, T)


def buckler(r=.38):
    lathe([(.001, .16), (.07, .15), (.115, .11), (.125, .07), (.16, .068), (r * .72, .05), (r * .74, .068), (r * .82, .068), (r * .84, .04), (r * .95, .02), (r, .03), (r + .02, .0), (r, -.03)], B, 64, rot=(90, 0, 0))
    for i in range(8):
        a = TAU * (i + .5) / 8
        rivet(C(a) * r * .78, -.08, S(a) * r * .78, .02, T)


# --- bodies ----------------------------------------------------------------------------
HEAD = [(0, .46), (.13, .445), (.24, .37), (.295, .24), (.30, .08), (.285, -.08), (.25, -.22), (.17, -.36), (.07, -.44), (0, -.45)]


def face(mood='calm', ears=True):
    mouth = {'calm': 0, 'shout': 1, 'rage': 2}[mood]

    def f(x, z):
        a = abs(x)
        brow = .115 + (a - .12) * (.55 if mouth else -.15)
        h = two(x, z, .13, .035, .075, .05, -.085)                               # sockets
        h += .05 * math.exp(-((z - brow) / .035) ** 2) * (1 if a < .24 else math.exp(-((a - .24) / .03) ** 2))
        h += .10 * math.exp(-(a / .034) ** 2) * max(0, min(1, (.12 - z) / .22)) * (1 if z > -.10 else math.exp(-((z + .10) / .022) ** 2))
        h += two(x, z, .038, -.105, .026, .025, .045)                             # nostrils
        h += two(x, z, .20, -.05, .07, .05, .045)                                 # cheekbones
        h += two(x, z, .19, -.24, .06, .08, -.03) + g(x, z, 0, -.38, .08, .04, .05)
        if mouth == 0:
            h += two(x, z, .13, .035, .06, .034, .062)                            # closed eyelids
            h -= .03 * math.exp(-((z - .018 - (a - .13) ** 2 * 6) / .008) ** 2) * (1 if .07 < a < .195 else 0)
            h += g(x, z, 0, -.215, .085, .018, .034) + g(x, z, 0, -.265, .07, .022, .036) - g(x, z, 0, -.238, .10, .008, .035)
        else:
            h += two(x, z, .13, .03, .042, .022, .05)
            q = math.hypot(x / .105, (z + .265) / (.125 if mouth == 1 else .07))
            h += .04 * math.exp(-((q - 1.15) / .2) ** 2) - .12 * max(0, min(1, (1 - q) * 5))
            h -= .03 * math.exp(-((a - .10 - (.0 - z) * .55) / .015) ** 2) * (1 if -.24 < z < -.06 else 0)
            h -= .02 * math.exp(-((a - .022) / .009) ** 2) * (1 if .1 < z < .2 else 0)
        return h
    relief(HEAD, f, .22, .07, rings=70, n=14)
    if mouth:
        rz = .115 if mouth == 1 else .06
        ball((0, -.135, -.265), .1, D, (.9, .35, rz / .1))
        for s in (1, -1):
            for i in range(-3, 4):
                ball((i * .024, -.185 + abs(i) * .008, -.265 + s * (rz - .012 - abs(i) * .007)), .0155, B, (.9, .7, 1.35))
        for s in (-1, 1):
            ball((s * .13, -.225, .033), .02, D, (1, .4, .8))
    if ears:
        for s in (-1, 1):
            loft([(s * .30, .02, .10), (s * .345, .0, .08), (s * .335, .0, -.03), (s * .29, .02, -.10)], [.02, .034, .03, .016], .04, B, 14)


def skull(jaw=True):
    q = [(0, .45), (.15, .43), (.28, .33), (.325, .17), (.30, .02), (.245, -.06), (.235, -.15), (.155, -.20), (.15, -.30), (.13, -.40), (0, -.42)]
    if not jaw:
        q = q[:8] + [(.13, -.27), (0, -.28)]

    def f(x, z):
        a = abs(x)
        e = math.hypot((a - .135) / .088, (z - .03 + (a - .13) * .25) / .078)
        h = -.13 * max(0, min(1, (1.12 - e) * 4)) + .035 * math.exp(-((e - 1.3) / .2) ** 2)
        n = max(a / (.02 + max(0, .0 - z) * .35), abs(z + .095) / .065)
        h -= .10 * max(0, min(1, (1.1 - n) * 5))
        h += two(x, z, .23, -.09, .05, .04, .04) + two(x, z, .20, .30, .10, .08, .02)
        if z < -.17:
            h += .015 - .035 * math.exp(-((((x + 5) / .05) % 1 - .5) / .16) ** 2) - (.05 * math.exp(-((z + .272) / .012) ** 2) if jaw else 0)
        return h
    relief(q, f, .24, .07, rings=74, n=14)
    for s in (-1, 1):
        ball((s * .137, -.155, .026), .082, D, (1, .35, .9))
    ball((0, -.185, -.10), .03, D, (.8, .35, 1.7))


def torso(cuts=()):
    q = [(0, .40), (.10, .41), (.20, .40), (.34, .36), (.40, .24), (.37, .10), (.30, .06), (.285, -.10), (.265, -.25), (.29, -.42), (0, -.45)]

    def f(x, z):
        a = abs(x)
        h = two(x, z, .145, .17, .12, .085, .10) - .04 * math.exp(-(a / .018) ** 2) * (1 if z < .27 else 0)
        h -= .035 * math.exp(-((z - .075 - (a - .14) ** 2 * 1.5) / .018) ** 2) * (1 if .02 < a < .27 else 0)
        h += two(x, z, .36, .29, .08, .10, .08)
        h += sum(two(x, z, .066, zz, .05, .04, .04) for zz in (-.02, -.125, -.24))
        h += two(x, z, .20, -.20, .05, .16, .02) - two(x, z, .135, -.16, .018, .17, .03)
        h += two(x, z, .09, .37, .07, .02, .03)
        for c in cuts:
            d = seg(x, z, *c)
            h += .035 * math.exp(-((d - .036) / .014) ** 2) - .11 * max(0, 1 - d / .028)
        return h
    relief(q, f, .13, .07, rings=74, n=14)
    loft([(0, .02, .36), (0, .02, .47)], [.105, .10], .08, B, 24)


def drop(x=0, z=0, k=1., y=0.):
    o = lathe([(.001, -.40), (.10, -.385), (.19, -.33), (.25, -.24), (.265, -.14), (.24, -.03), (.18, .10), (.11, .24), (.05, .36), (.012, .45), (.001, .46)], B, 40)
    o.location, o.scale = (x, y, z), (k, k * .75, k)


def heart(k=1., veins=True):
    o = [loft([(-.13, 0, .20), (-.11, 0, .02), (.0, 0, -.18), (.07, 0, -.40)], [.10, .21, .17, .03], [.10, .20, .17, .03], B, 32),
         loft([(.15, 0, .20), (.16, 0, .04), (.10, 0, -.14), (.07, 0, -.36)], [.10, .19, .16, .03], [.09, .17, .15, .03], B, 32)]
    if veins:
        o += [loft([(-.03, -.02, .12), (-.02, -.05, .30), (.07, -.05, .39), (.19, 0, .36)], [.085, .075, .07, .065], .07, B, 20),
              loft([(-.16, 0, .15), (-.20, 0, .30), (-.22, 0, .41)], [.07, .055, .05], .055, B, 18),
              loft([(.03, 0, .3), (.02, 0, .46)], [.04, .038], .04, B, 16)]
    h = fuse(o, B, .016, 5)
    if veins:
        for P in ([(-.05, -.20, .10), (.02, -.21, -.02), (.0, -.20, -.14), (.05, -.12, -.28)], [(.02, -.21, -.02), (.12, -.185, -.08), (.16, -.14, -.18)], [(-.14, -.19, .06), (-.17, -.17, -.05), (-.10, -.16, -.17)]):
            rod(P, .014, B, [1, .8, .4])
    h.scale = (k,) * 3 if not veins else (1,) * 3
    return h


def hand(curl=0., spread=1., thumb=1.):
    """An open left hand, palm to the viewer, fingers up."""
    o = [loft([(0, 0, -.46), (0, 0, -.34), (.0, 0, -.22), (.0, 0, -.05), (.0, 0, .04)], [.095, .09, .15, .175, .15], [.07, .07, .085, .075, .055], B, 28),
         ball((.10, -.05, -.17), .095, B, (.9, .6, 1.3)), ball((-.10, -.045, -.16), .075, B, (.8, .6, 1.5))]
    for x, l, a in ((-.135, .27, -.20), (-.048, .355, -.05), (.045, .37, .06), (.132, .32, .19)):
        a *= spread
        P = [(x + a * l * t, -.02 - curl * t * t, -.02 + l * t * (1 - curl * .8 * t)) for t in (0, .35, .7, 1.12)]
        o.append(loft(P, [.044, .043, .041, .036, .018], [.045, .043, .04, .034, .018], B, 16))
        o.append(ball((P[-1][0], P[-1][1], P[-1][2] - .015), .021, B))
    o.append(loft([(.10, -.03, -.20), (.20, -.07, -.10), (.27 * thumb, -.08, .0), (.31 * thumb, -.07, .09)], [.07, .056, .045, .024], [.06, .05, .042, .024], B, 16))
    fuse(o, B, .011, 3)


def fist(wrist=True):
    o = [ball((0, .02, .03), .25, B, (1.25, .6, .95))]
    for i, x in enumerate((-.235, -.08, .075, .22)):
        d = (.0, .025, .015, -.02)[i]
        o.append(loft([(x, -.05, .24 + d), (x, -.19, .19 + d), (x, -.235, .06), (x, -.17, -.07 + d * .5)], [.066, .080, .076, .06], [.06, .075, .07, .06], B, 18))
    f = fuse(o, B, .010, 2)
    fuse([loft([(-.33, -.02, -.10), (-.26, -.17, -.16), (-.08, -.24, -.145), (.07, -.24, -.10)], [.08, .078, .068, .055], [.07, .07, .062, .05], B, 18), ball((.07, -.24, -.10), .055, B)], B, .010, 2)
    if wrist:
        loft([(0, .02, -.08), (0, .02, -.24), (0, .02, -.46)], [.24, .165, .19], [.15, .13, .14], B, 28)


FLAME = [(0, -.45), (.14, -.42), (.25, -.31), (.29, -.16), (.255, -.01), (.30, .14), (.20, .08), (.165, .00), (.145, .14), (.09, .27), (.115, .47),
         (-.01, .37), (-.09, .22), (-.105, .08), (-.17, .14), (-.19, .29), (-.28, .13), (-.305, -.06), (-.27, -.24), (-.16, -.40)]


def flame(k=1., z=0., y=0., inner=True):
    """One carved flame with licking tongues, and a smaller one inside it."""
    for q, d, m, back in ([(FLAME, .0, B, 0.)] + ([([(x * .50 + .005, c * .50 - .19) for x, c in FLAME], .135, B, 0.)] if inner else [])):
        q = [(x * k, c * k + z) for x, c in q]
        w = .30 * k * (.5 if d else 1)
        plate(q, m, .03, .13 * k * (.55 if d else 1), (0, (-.20 if not d else -.29) * k + z), 44,
              lambda s, x, c: .022 * k * S(x / k * 34 + S(c / k * 11) * 1.5) * min(1, (1 - s) * 5), y - d * k * .75, n=8)
        if d:
            plate([(x * 1.16, (c - z + .29 * k) * 1.13 - .29 * k + z) for x, c in q], T, .02, .05 * k, (0, -.29 * k + z), 20, None, y - .085 * k, n=8)


def spikes(n=9, r0=.2, r1=.47, y=.06, a0=0., a1=360., w=.05):
    for i in range(n):
        a = math.radians(a0 + (a1 - a0) * i / (n if a1 - a0 == 360 else n - 1))
        r = r1 * (1 if i % 2 == 0 else .82)
        loft([(S(a) * r0, y, C(a) * r0), (S(a) * r, y, C(a) * r)], [w, .003], [.04, .003], B, 4, smooth=False, sharp=True)


def snake(P, r, head=True):
    loft(P, [r * .8, r, r * 1.05, r, r * .8, r * .12], [r * .8, r, r * 1.05, r, r * .8, r * .12], B, 22, lambda a, t: 1 + .05 * S(t * 170) * S(a * 6), n=16)
    if head:
        x, y, z = P[0]
        fuse([ball((x, y - .01, z), r * 1.35, B, (1.0, .75, 1.3)), ball((x, y - .03, z + r * 1.1), r * .85, B, (1, .7, 1.2))], B, .009, 2)
        for s in (-1, 1):
            ball((x + s * r * .75, y - r * .95, z + r * .5), r * .22, D)


def hood(inside=True):
    q = [(0, .46), (.14, .40), (.26, .26), (.315, .06), (.32, -.12), (.40, -.30), (.44, -.42), (0, -.46)]

    def f(x, z):
        e = math.hypot(x / .185, (z - .02) / (.29 if z > 0 else .24))
        h = .10 * math.exp(-((e - 1.12) / .16) ** 2) - .20 * max(0, min(1, (1 - e) * 5))
        return h + .022 * S(abs(x) * 60 + z * 9) * (1 if z < -.24 else .35) * max(0, min(1, (e - 1.2) * 4))
    relief(q, f, .20, .08, rings=70, n=14)
    if inside:
        ball((0, -.10, .01), .2, D, (.93, .5, 1.3))
        for s in (-1, 1):
            loft([(s * .035, -.215, .02), (s * .075, -.215, .035), (s * .115, -.205, .055)], [.004, .017, .004], .01, B, 10)


def boot():
    o = [loft([(-.13, 0, .40), (-.12, 0, .16), (-.14, 0, -.10), (-.15, 0, -.24)], [.155, .125, .115, .135], [.14, .12, .11, .12], B, 28),
         loft([(-.20, 0, -.25), (.02, 0, -.235), (.20, 0, -.29), (.33, 0, -.325)], [.12, .125, .10, .06], [.11, .125, .13, .09], B, 28)]
    fuse(o, B, .012, 4)
    loft([(-.285, 0, -.355), (-.06, 0, -.355), (.18, 0, -.365), (.375, 0, -.365)], [.032, .03, .03, .02], [.12, .11, .14, .09], T, 16)
    box((-.18, 0, -.395), (.20, .24, .08), T, .015)
    loft([(-.13, 0, .33), (-.13, 0, .43)], [.165, .185], [.15, .165], B, 30)
    for z, r in ((.10, .138), (-.08, .132)):
        loft([(-.13, 0, z - .028), (-.13, 0, z + .028)], r, r, T, 26)
        box((-.10, -.14, z), (.075, .03, .085), B, .012)


def wing(k=1.):
    for i in range(7):
        a = math.radians(-12 + i * 17)
        l = (.46 - i * .035) * k
        P = [(0, -.01 * i, 0), (S(a + .15) * l * .55, -.01 * i - .02, C(a + .15) * l * .55), (S(a) * l, -.01 * i, C(a) * l)]
        loft([(-p[0], p[1], p[2]) for p in P], [.03 * k, .055 * k, .045 * k, .006], [.02, .03, .02, .004], B, 14)


def shackle(x, z, r=.09, tilt=0, y=0., gap=0.):
    n = 26
    P = [(r * .72 * S(gap / 2 + (TAU - gap) * i / n), 0, r * 1.25 * C(gap / 2 + (TAU - gap) * i / n)) for i in range(n + 1)]
    with part(x, z, tilt, 1., y):
        loft(P, .032, .036, B, 12, None, True, sharp=True)


def swirl(turns=2., r=.42, w=.05, a0=0., cx=0., cz=0., y=0., end=.05):
    P = []
    for i in range(50):
        t = i / 49
        a = a0 + turns * TAU * t
        q = r + (end - r) * t
        P.append((cx + C(a) * q, y - .05 * t, cz + S(a) * q))
    loft(P, [.003, w, w, w * .7, .01], [.003, w * .8, w * .8, w * .6, .01], B, 14, None, True, sharp=True)


def streaks(rows, x0=-.46, x1=.1, y=.08):
    for z, l in rows:
        loft([(x0 + (1 - l) * .2, y, z), (x0 + (x1 - x0) * .6, y, z), (x1, y, z)], [.002, .02, .028], [.002, .02, .02], B, 10)


# --- the skills ------------------------------------------------------------------------
@icon
def armor():
    q = [(0, .30), (.09, .31), (.16, .38), (.25, .37), (.27, .22), (.33, .10), (.31, -.10), (.24, -.27), (0, -.31)]

    def f(x, z):
        a = abs(x)
        h = .05 * math.exp(-(a / .02) ** 2) + two(x, z, .15, .10, .12, .10, .06)
        h -= .03 * math.exp(-((z + .10 - a * .35) / .012) ** 2)
        return h + .03 * math.exp(-((z - .27 + a * .1) / .02) ** 2) * (a < .13)
    relief(q, f, .17, .06, rings=60)
    for i in range(3):
        loft([(-.24 - i * .02, -.02, -.28 - i * .06), (0, -.15 - i * .01, -.315 - i * .065), (.24 + i * .02, -.02, -.28 - i * .06)], .034, .05, B, 14)
    for s in (-1, 1):
        for i in range(3):
            ball((s * (.33 + i * .025), -.03 - i * .012, .27 - i * .09), .13 - i * .008, B, (.95, .8, .62))


@icon
def sword_():
    with part(0, 0, 42):
        sword(1.06, .115)


@icon
def shield():
    heater(1.)


@icon
def boot_():
    boot()


@icon
def hourglass():
    lathe([(.18, -.32), (.19, -.22), (.15, -.10), (.035, -.0), (.15, .10), (.19, .22), (.18, .32)], B, 40)
    for s in (-1, 1):
        lathe([(.001, .05), (.26, .05), (.285, .02), (.285, -.03), (.25, -.05), (.001, -.05)], B, 48, (0, 0, s * .37), (8 * s, 0, 0))
        rod([(s * .24, -.07, -.34), (s * .235, -.07, 0), (s * .24, -.07, .34)], .026, T, mod=lambda a, t: 1 + .3 * S(t * 26) ** 2)
        lathe([(.18, .0), (.197, .0), (.197, .03), (.18, .03)], T, 40, (0, 0, s * .30 - .015))
    loft([(0, -.17, -.29), (0, -.15, -.18)], [.13, .01], [.03, .01], T, 20)


@icon
def eye():
    q = [(-.45, -.02), (-.30, .13), (-.10, .225), (.10, .225), (.30, .13), (.45, -.04), (.28, -.15), (.08, -.205), (-.12, -.20), (-.30, -.13)]
    ball((0, -.03, .01), .205, B, (1, .75, 1))
    lathe([(.10, .0), (.108, .016), (.098, .024), (.05, .012), (.001, .01)], T, 36, (0, -.17, .01), (90, 0, 0))
    ball((0, -.18, .01), .052, D, (1, .4, 1))
    ball((-.035, -.205, .05), .02, B)
    up, low = [(-.45, -.0, -.02), (-.26, -.10, .125), (0, -.16, .205), (.26, -.10, .125), (.45, -.0, -.04)], [(-.43, -.0, -.03), (-.24, -.08, -.115), (0, -.13, -.175), (.24, -.08, -.125), (.43, 0, -.045)]
    loft(up, [.012, .055, .068, .055, .012], [.012, .05, .06, .05, .012], B, 18)
    loft(low, [.01, .038, .044, .038, .01], [.01, .035, .04, .035, .01], B, 18)
    loft([(-.43, .0, .16), (-.20, -.07, .33), (.08, -.10, .36), (.42, -.02, .20)], [.02, .055, .058, .01], [.02, .05, .05, .01], B, 18, lambda a, t: 1 + .10 * S(t * 90 + a * 2))
    loft([(-.33, .02, -.22), (0, -.05, -.32), (.33, .02, -.23)], [.006, .03, .006], [.006, .03, .006], B, 14)


@icon
def heart_():
    with part(0, 0, 6):
        heart()


@icon
def crown():
    with part(0, -.05, 0, 1.12, 0, 12, 16):
        n, k, v, f = 80, 10, [], []
        for i in range(n):
            a = TAU * i / n
            p = abs(((i / 10) % 1) - .5) * 2
            top = .02 + .26 * p ** 1.3
            for j in range(k + 1):
                z = -.20 + (top + .20) * j / k
                r = .32 + .10 * (z + .2)
                v.append((C(a) * r, S(a) * r, z))
        for i in range(n):
            for j in range(k):
                a, b = i * (k + 1) + j, (i + 1) % n * (k + 1) + j
                f.append((a, b, b + 1, a + 1))
        o = fix(mesh(v, f, B))
        s = o.modifiers.new('s', 'SOLIDIFY')
        s.thickness = .035
        for z, r in ((-.20, .335), (-.05, .35)):
            lathe([(r + .026 * C(q), .03 * S(q)) for q in [TAU * i / 10 for i in range(11)]], B, 64, (0, 0, z))
        for i in range(8):
            a = TAU * i / 8
            ball((C(a) * .365, S(a) * .365, .30), .036, B)
            ball((C(a + TAU / 16) * .345, S(a + TAU / 16) * .345, -.125), .036, T, (1, 1, 1.2))


@icon
def riposte():
    with part(.02, .02, 38, 1, -.05):
        sword(1.04, .09)
    with part(-.02, .02, -62, 1, .05):
        sword(1.04, .09)
    with part(.075, .09, 0, 1, -.12):
        spikes(8, .01, .15, 0, w=.025)


@icon
def fist_():
    with part(0, .06, 0, 1.12):
        fist()


@icon
def claw():
    for x, l, t in ((-.24, .86, -10), (.0, .98, 0), (.24, .86, 10)):
        with part(x, 0, t):
            loft([(.06, .0, l * .47), (-.05, -.05, l * .22), (-.06, -.05, -l * .10), (.04, 0, -l * .50)], [.075, .10, .072, .004], [.07, .09, .065, .004], B, 22, lambda a, q: 1 + .025 * S(q * 34))
            loft([(.09, .0, l * .52), (.045, -.01, l * .40)], [.09, .10], [.08, .095], T, 18)


@icon
def wound():
    torso([(-.26, .27, .20, -.10), (-.15, .32, .27, .02), (-.27, .11, .08, -.23)])


@icon
def flame_():
    flame(1.08, .0)


@icon
def crit():
    spikes(12, .10, .48, .03, w=.062)
    lathe([(.001, .13), (.10, .12), (.155, .07), (.17, 0)], B, 40, rot=(90, 0, 0))
    ball((0, -.115, 0), .055, D, (1, .4, 1))


@icon
def drop_():
    drop(0, -.02, 1.05)


@icon
def skull_():
    skull()


@icon
def banner():
    rod([(-.27, 0, -.47), (-.25, 0, .46)], .024, T)
    ball((-.25, 0, .46), .042, B, (.9, .9, 1.4))
    q = [(-.25, .42), (-.05, .45), (.18, .38), (.45, .42), (.34, .16), (.45, -.13), (.18, -.17), (-.05, -.10), (-.25, -.14)]
    plate(q, B, .03, .05, (.05, .14), 40, lambda s, x, z: .05 * S(x * 21 + z * 5) * min(1, (1 - s) * 4), n=9)


@icon
def bow_():
    with part(.0, 0, 24, 1.05):
        bow()


@icon
def wind():
    for z, l, r, s in ((.20, .30, .13, 1), (.0, .42, .11, 1), (-.20, .24, .12, -1)):
        P = [(-.46, 0, z), (-.2, -.02, z + .02), (l - r, -.03, z)]
        for i in range(1, 9):
            a = -math.pi / 2 + i * .62
            P.append((l - r + C(a) * r * (1 - i * .06), -.03 - i * .006, z + s * (r + S(a) * r * (1 - i * .06))))
        loft(P, [.004, .035, .055, .055, .045, .01], [.004, .035, .05, .05, .04, .01], B, 16, n=6)


@icon
def arrow_():
    with part(0, 0, 45, 1.08):
        arrow(1.04, k=1.9)


@icon
def twin():
    for s in (-1, 1):
        with part(s * .11, -s * .11, 45, 1.):
            arrow(.94, k=1.6)


@icon
def dagger_():
    with part(0, 0, 40, 1.22):
        dagger(.80, .11)


@icon
def twin_dagger():
    for s in (-1, 1):
        with part(s * .17, .0, s * 9, 1.15, s * .02):
            dagger(.8, .09)


@icon
def mask():
    q = [(0, .22), (.12, .27), (.30, .30), (.45, .36), (.42, .12), (.32, -.08), (.18, -.15), (.07, -.10), (.045, -.20), (0, -.24)]

    def f(x, z):
        a = abs(x)
        e = math.hypot((a - .20) / .105, (z - .085 - (a - .2) * .45) / .056)
        return -.14 * max(0, min(1, (1 - e) * 4)) + .035 * math.exp(-((e - 1.25) / .2) ** 2) + .07 * math.exp(-(a / .04) ** 2) * (z < .2) + .012 * S((z - a * .6) * 80) * max(0, min(1, (a - .3) * 9))
    relief(q, f, .17, .05, rings=70, n=12)
    for s in (-1, 1):
        with part(s * .205, .088, -s * 24, 1, -.125):
            ball((0, 0, 0), .1, D, (1, .35, .52))
        loft([(s * .43, .04, .26), (s * .44, .04, .05), (s * .36, .05, -.16), (s * .42, .05, -.38)], [.03, .035, .03, .012], .015, T, 12)


@icon
def poison():
    lathe([(.001, -.42), (.18, -.42), (.27, -.35), (.32, -.20), (.30, -.05), (.20, .08), (.10, .15), (.09, .27), (.135, .29), (.135, .33), (.08, .335)], B, 48)
    lathe([(.075, .32), (.085, .40), (.10, .44), (.001, .45)], T, 24)
    with part(0, -.16, 0, .46, -.22):
        skull()


# --- new subjects, so no two skills of a path share a picture ----------------------------
@icon
def bull():
    q = [(0, .30), (.12, .32), (.21, .25), (.215, .10), (.17, -.08), (.135, -.24), (.165, -.35), (.11, -.45), (0, -.47)]

    def f(x, z):
        a = abs(x)
        h = two(x, z, .16, .10, .05, .035, -.05) + two(x, z, .15, .165, .07, .028, .06) + .05 * math.exp(-(a / .07) ** 2) * (z > -.3)
        h += two(x, z, .085, -.36, .055, .045, .05) - two(x, z, .085, -.355, .028, .022, .10)
        return h + .022 * S(z * 50 + 3 * S(x * 40)) * max(0, min(1, (z - .16) * 9)) * (a < .13)
    relief(q, f, .20, .08, rings=64)
    for s in (-1, 1):
        loft([(s * .17, 0, .27), (s * .36, -.03, .27), (s * .45, -.07, .38), (s * .40, -.10, .50)], [.075, .066, .042, .004], [.07, .06, .04, .004], B, 20)
        loft([(s * .19, .02, .14), (s * .30, .0, .13), (s * .40, .02, .07)], [.03, .05, .008], [.03, .03, .008], B, 14)
        ball((s * .165, -.145, .10), .026, D, (1, .5, .8))
        ball((s * .083, -.215, -.355), .028, D, (1, .4, .8))
    P = [(S(a) * .07, -.24, -.42 - .06 + C(a) * .06) for a in [-2.6 + 5.2 * i / 20 for i in range(21)]]
    loft([(x, y, -.40 - (z + .48)) for x, y, z in P], .015, .015, B, 10, sharp=True)


@icon
def torso_():
    torso()


@icon
def trophy():
    rod([(0, .05, -.48), (0, .05, .48)], .026, T)
    with part(0, .0, 0):
        blade(.36, .54, .05, y=.03)
    with part(0, -.02, 6, .86):
        skull(False)
    for s in (-1, 1):
        loft([(s * .04, -.06, -.27), (s * .12, -.06, -.36), (s * .09, -.05, -.48)], [.02, .032, .006], .012, T, 10)


@icon
def rage():
    face('rage')


@icon
def hawk():
    o = [ball((-.05, 0, .12), .27, B, (1.08, .8, .95)), loft([(-.12, 0, .10), (-.17, 0, -.14), (-.20, 0, -.46)], [.24, .22, .27], [.19, .18, .2], B, 32)]
    body = fuse(o, B, .012, 4)
    loft([(.10, 0, .15), (.27, 0, .16), (.40, 0, .06), (.385, 0, -.12)], [.13, .115, .075, .004], [.10, .085, .05, .004], B, 24)
    loft([(.10, 0, .02), (.24, 0, -.01), (.32, 0, -.05)], [.06, .045, .01], [.07, .05, .01], B, 18)
    rod([(.09, -.10, .055), (.24, -.085, .055), (.335, -.045, .02)], .010, D)
    ball((.03, -.19, .155), .062, T, (1, .5, 1))
    ball((.03, -.215, .155), .038, D, (1, .5, 1))
    ball((.02, -.235, .172), .011, B)
    loft([(-.10, -.18, .20), (.03, -.225, .245), (.16, -.14, .20)], [.014, .035, .012], [.014, .035, .012], B, 14)
    for r in range(4):
        for i in range(5 + r % 2):
            x = -.36 + i * .085 + (.0 if r % 2 else .04) + (.0 - r * .012)
            d = max(0, 1 - ((x + .17) / .26) ** 2) ** .5
            z = -.06 - r * .10
            loft([(x, -.20 * d + .01, z + .07), (x, -.225 * d - .012, z), (x + .008, -.20 * d - .015, z - .09)], [.03, .046, .004], [.012, .02, .004], B, 12)


@icon
def winged_boot():
    with part(.13, -.05, -6, .86):
        boot()
    with part(.0, -.04, -14, 1.12, .10):
        wing()


@icon
def barbs():
    with part(0, -.02, 0, 1.05):
        rod([(0, 0, -.48), (0, 0, .1)], .036, T)
        plate([(0, .47), (.10, .22), (.31, -.17), (.27, -.24), (.13, -.09), (.055, -.13), (-.055, -.13), (-.13, -.09), (-.27, -.24), (-.31, -.17), (-.10, .22)], B, .025, .0, (0, .05), 30, lambda s, x, z: .07 * max(0, 1 - abs(x) / (.02 + max(0, .47 - z) * .42)), sharp=True)
        for i in range(4):
            loft([(-.05, -.0, -.15 - i * .035), (0, -.05, -.155 - i * .035), (.05, 0, -.16 - i * .035)], .018, .02, B, 10)


@icon
def long_shot():
    for r, w in ((.42, .034), (.25, .028)):
        lathe([(r + w * C(q), w * S(q)) for q in [TAU * i / 12 for i in range(13)]], B, 72, (0, .05, 0), (90, 0, 0))
    ball((0, .05, 0), .075, B)
    with part(-.02, -.02, 45, 1., -.10):
        arrow(1.06, k=1.6)


@icon
def feather():
    with part(.0, .02, 32, 1.06):
        q = [(0, .47), (.10, .36), (.155, .18), (.15, .0), (.115, -.16), (.03, -.28), (0, -.29), (-.05, -.26), (-.12, -.12), (-.165, .06), (-.15, .24), (-.08, .39)]
        barb = lambda x, z: .012 * S((z - abs(x) * 1.1) * 95) - .07 * max(0, 1 - abs((z - abs(x) * .9 - (.10 if x > 0 else -.06))) / .02) * min(1, max(0, abs(x) - .05) * 14)
        plate(q, B, .02, .06, (0, .08), 50, lambda s, x, z: barb(x, z) * min(1, (1 - s) * 8 + .3), n=10)
        rod([(.0, -.085, .40), (.012, -.10, .1), (.0, -.07, -.2), (-.03, 0, -.49)], .017, B, [.3, .8, 1, 1.1])


@icon
def snake_():
    P = [(.10, -.12, .30), (.02, -.06, .20), (-.24, -.03, .19), (-.32, 0, .05), (-.12, -.02, -.04), (.16, -.02, -.06), (.32, 0, -.18), (.16, 0, -.33), (-.12, 0, -.34), (-.36, .02, -.42)]
    snake(P, .082)
    for s in (-1, 1):
        rod([(.10, -.12, .43), (.10, -.12, .49), (.10 + s * .03, -.12, .53)], .007, T)


@icon
def cruel():
    with part(.0, 0, 40, 1.22):
        dagger(.82, .10, .5)


@icon
def skulls():
    for x, z, k, y in ((-.21, -.17, .56, 0), (.21, -.17, .56, 0), (0, .19, .62, -.08)):
        with part(x, z, 0, k, y):
            skull()


@icon
def mercy():
    with part(0, -.12, 6, .86, .06):
        heart()
    with part(.0, .06, 180, 1, -.16):
        sword(1.0, .085)


# --- the medal ----------------------------------------------------------------------------
@icon
def medal_rim():
    """A slim aged ring with a finer one inside it; a knotted clasp and a bud above, a knot below, small collars at the sides."""
    M = mat('aged', (.115, .095, .05), (.29, .25, .145), .45, .25, (.62, .56, .38), bump=.2, noise_size=7, grime=.8, rust=.10, rust_col=(.05, .075, .05))
    for r, w, y in ((.400, .026, 0), (.360, .011, .01)):
        lathe([(r + w * C(q), w * 1.2 * S(q)) for q in [TAU * i / 14 for i in range(15)]], M, 128, (0, y, 0), (90, 0, 0))
    for up in (1, -1):
        for s in (-1, 1):
            P = [(s * a, -.03 - d, up * z) for a, d, z in ((.175, .0, .365), (.115, .02, .425), (.045, .0, .405), (-.03, .03, .45), (-.075, .01, .485), (-.02, .0, .515))]
            loft(P, [.006, .020, .021, .021, .017, .006], [.006, .02, .021, .021, .017, .006], M, 12)
            loft([(s * .20, -.02, up * .335), (s * .14, -.045, up * .39), (s * .06, -.055, up * .445), (s * .0, -.045, up * .425)], [.005, .015, .017, .006], [.005, .015, .017, .006], M, 12)
        ball((0, -.05, up * .47), .03, M, (1, .8, 1.1))
    lathe([(.001, 0), (.022, .01), (.036, .035), (.026, .065), (.001, .095)], M, 20, (0, -.03, .485))
    for a in (90, -90):
        with part(0, 0, a):
            loft([(-.045, -.0, .40), (0, -.035, .403), (.045, 0, .40)], [.030, .040, .030], .03, M, 14)
            ball((0, -.02, .435), .018, M)


# --- the abilities -----------------------------------------------------------------------
@icon
def ability_answer_in_kind():
    with part(.0, .0, 48, 1, .14):
        sword(1.06, .075)
    with part(0, 0, -10, .74):
        heater(1.)


@icon
def ability_arcane_bolt():
    ball((.20, -.05, .20), .17, B)
    spikes_at = [(-.46, -.42, .07), (-.42, -.12, .045), (-.10, -.46, .045)]
    for x, z, w in spikes_at:
        loft([(.20, -.02, .20), (.20 + (x - .20) * .5 + .04, -.02, .20 + (z - .20) * .5 - .03), (x, 0, z)], [.13, w, .003], [.12, w, .003], B, 18)
    swirl(1.1, .27, .025, 2.2, .20, .20, -.05, .24)


@icon
def ability_arrow_storm():
    for x, z, l, y in ((-.27, .05, .78, .03), (-.02, -.06, .84, -.05), (.24, .10, .74, .02)):
        with part(x, z, 197, 1, y):
            arrow(l, k=1.45)


@icon
def ability_battle_fury():
    with part(0, .13, 0, 1, .07):
        spikes(9, .16, .40, 0, -100, 100, .05)
    axe(1.0, 1.15, True)


@icon
def ability_beacon():
    lathe([(.001, -.14), (.10, -.12), (.25, -.03), (.29, .03), (.26, .05), (.20, .02), (.001, .0)], B, 44)
    loft([(0, 0, -.46), (0, 0, -.30), (0, 0, -.13)], [.13, .05, .07], [.12, .05, .07], B, 24, lambda a, t: 1 + .06 * S(t * 30))
    lathe([(.001, .03), (.20, .03), (.21, 0), (.001, 0)], T, 30, (0, 0, -.46))
    flame(.68, .27)
    for a in (-60, 60):
        with part(0, .24, 0, 1, .1):
            spikes(3, .33, .47, 0, a - 20, a + 20, .025)


@icon
def ability_cleave():
    P = [(C(a) * .43, .06, S(a) * .43) for a in [2.5 - 3.6 * i / 30 for i in range(31)]]
    loft(P, [.004, .03, .055, .03, .004], [.004, .03, .04, .03, .004], B, 14, sharp=True)
    with part(.0, -.02, 36, 1.0, -.06):
        axe(.98, 1., True)


@icon
def ability_fan_of_knives():
    for i, a in enumerate((-64, -32, 0, 32, 64)):
        t = math.radians(a)
        with part(S(t) * .19, -.24 + C(t) * .19, a, 1, -.02 * (2 - abs(i - 2))):
            dagger(.76, .075)


@icon
def ability_feint():
    with part(.13, .03, 9, .82, .10):
        face('calm', False)
    with part(-.12, -.02, -8, .86, -.08):
        face('calm', False)


@icon
def ability_ghost_lunge():
    with part(.05, .05, 45, 1., -.08):
        sword(1.04, .10)
    for s, w in ((-1, .07), (1, .07), (.15, .05)):
        loft([(.12 + s * .05, .05, .12 - s * .05), (-.08 + s * .16, .05, -.02 - s * .16), (-.20 + s * .06, .05, -.22 - s * .06), (-.40 + s * .12, .05, -.38 - s * .12)], [.02, w, w * .7, .004], [.02, w * .7, w * .5, .004], B, 16)


@icon
def ability_ground_breaker():
    with part(-.06, .12, -40, .9, -.06):
        hammer(.95)
    with part(0, 0, 180, .9, .0):
        pass
    for x, z, a, k in ((-.33, -.33, -8, .20), (-.10, -.36, 5, .22), (.14, -.33, -6, .21), (.35, -.36, 9, .19)):
        rough(box((x, 0, z), (k, .2, .17), B, .02, (0, a, 0), .02), .0)
    for x, z, a in ((-.42, -.12, -24), (-.02, -.14, 8), (.44, -.14, 26)):
        with part(x, z, a, 1, .02):
            loft([(0, 0, -.07), (0, 0, .12)], [.045, .003], [.04, .003], B, 4, smooth=False, sharp=True)


@icon
def ability_heartseeker():
    with part(0, 0, 4, .92):
        heart()
    with part(-.33, -.27, 52, 1, -.14):
        rod([(0, 0, -.22), (0, .10, .22)], .026, T)
        for s in (-1, 1):
            plate([(0, -.16), (s * .10, -.24), (s * .10, -.04), (0, .08)], B, .012, .02, y=-.01, rings=8, sharp=True, prof=lambda t, x, z: .008 * S((z - abs(x)) * 140))
    with part(.37, .28, 52, 1, -.06):
        blade(-.08, .16, .075)
        rod([(0, .06, -.2), (0, 0, -.05)], .026, T)


@icon
def ability_hex():
    with part(0, -.10, 0, .80):
        skull()
    for s in (-1, 1):
        loft([(s * .16, 0, .14), (s * .32, -.02, .30), (s * .43, -.02, .20), (s * .40, -.05, .02), (s * .31, -.07, .04)], [.075, .07, .055, .035, .004], [.07, .065, .05, .03, .004], B, 20, lambda a, t: 1 + .08 * S(t * 75), n=12)


@icon
def ability_hold_the_line():
    for x, y, k in ((-.25, .06, .66), (.25, .06, .66), (0, -.06, .82)):
        with part(x, -.01, 0, k, y):
            heater(1., k > .7)


@icon
def ability_hunters_snare():
    for s in (-1, 1):
        P = [(C(a) * .40, -.05 - .03 * S(a), s * (.06 + S(a) * .30)) for a in [math.pi * i / 24 for i in range(25)]]
        loft(P, .034, .04, B, 14, sharp=True)
        for i in range(1, 8):
            a = math.pi * i / 8
            x, z = C(a) * .385, s * (.06 + S(a) * .29)
            loft([(x, -.08, z), (x * .80, -.13, z - s * (.13 if 2 <= i <= 6 else .08))], [.036, .003], [.03, .003], B, 8, sharp=True)
    lathe([(.001, .05), (.085, .045), (.10, .0)], T, 30, rot=(90, 0, 0))
    for s in (-1, 1):
        lathe([(.001, .07), (.06, .06), (.075, 0)], B, 24, (s * .42, 0, 0), (90, 0, 0))


@icon
def ability_iron_resolve():
    helm(False)


def helm(plume=True):
    q = [(0, .42), (.13, .40), (.235, .31), (.275, .14), (.275, -.08), (.255, -.27), (.13, -.38), (0, -.43)]

    def f(x, z):
        a = abs(x)
        h = .055 * math.exp(-(a / .028) ** 2) + .032 * math.exp(-((z - .16) / .035) ** 2) + .032 * math.exp(-((z - .02) / .03) ** 2)
        h -= .12 * (1 if abs(z - .09 - a * .06) < .026 and .035 < a < .235 else 0)
        for i in range(3):
            for j in range(4):
                h -= .06 * max(0, 1 - math.hypot(a - .09 - i * .055, z + .09 + j * .06 + i * .012) / .018)
        return h
    relief(q, f, .23, .08, rings=90, n=16)
    for s in (-1, 1):
        rod([(s * .045, -.235, .093), (s * .14, -.20, .098), (s * .225, -.10, .103)], .019, D)
    if plume:
        for i in range(6):
            a = -.95 + i * .28
            loft([(0, .04, .36), (S(a) * .16 + .03, .02 - .01 * i, .46 + .02 * C(a)), (S(a) * .30 + .12, .03, .44 + .03 * C(a) - abs(a) * .1), (S(a) * .33 + .22, .04, .30 - i * .03)], [.03, .05, .045, .004], .03, B, 12)


@icon
def ability_knights_charge():
    with part(.0, .0, 48, 1, .22):
        rod([(0, 0, -.52), (0, 0, .34)], .03, T, [1.3, 1, .8])
        lathe([(.045, .30), (.06, .32), (.004, .54)], B, 20)
        lathe([(.03, -.24), (.13, -.30), (.13, -.32), (.03, -.30)], B, 30)
    with part(.02, -.06, 0, .84):
        helm(True)


@icon
def ability_lunge():
    with part(.04, .04, 45, 1.05, -.06):
        sword(1.04, .105)
    with part(0, 0, -45):
        streaks(((.15, .9), (-.15, .9), (.25, .5), (-.25, .5)), -.44, .12)


@icon
def ability_mend():
    with part(-.04, -.02, 0, 1.0, 0):
        hand(.12, 1.5)
    with part(-.04, .0, 0, 1, -.15):
        drop(0, -.12, .36)


@icon
def ability_pitch_arrow():
    with part(.05, .06, 45, 1.0, .02):
        rod([(0, 0, -.55), (0, 0, .2)], .028, T)
        for s in (-1, 1):
            plate([(0, -.50), (s * .10, -.57), (s * .11, -.36), (0, -.24)], B, .012, .02, y=-.012, rings=8, sharp=True, prof=lambda t, x, z: .008 * S((z - abs(x)) * 140))
        blade(.18, .46, .08, y=-.03)
    with part(.06, .11, -14, .66, -.12):
        flame(1., .0, 0)


@icon
def ability_pyre():
    for x, z, a in ((-.0, -.38, 80), (.0, -.33, -78), (.0, -.24, 90)):
        with part(x, z, a, 1, -.10 if a < 0 else -.04):
            rod([(0, 0, -.44), (0, 0, .44)], .062, T, mod=lambda q, t: 1 + .07 * S(q * 9))
            for s in (-1, 1):
                lathe([(.05, 0), (.045, .012), (.001, .013)], B, 18, (0, 0, s * .43), (0 if s > 0 else 180, 0, 0))
    flame(.98, .06, .0)


@icon
def ability_rallying_bellow():
    with part(0, -.02, 0, 1.05):
        loft([(.40, -.05, .30), (.24, -.03, .02), (-.02, 0, -.17), (-.28, 0, -.10), (-.42, 0, .12)], [.155, .115, .08, .05, .028], [.15, .11, .08, .05, .028], B, 34, lambda a, t: 1 + .02 * S(t * 60))
        with part(.41, .315, 31, 1, -.05):
            lathe([(.155, 0), (.185, .02), (.17, .045), (.13, .03), (.10, -.05), (.001, -.08)], B, 40)
            lathe([(.001, .012), (.125, .014)], D, 30)
        for q in ((.12, -.085, 60), (-.17, -.155, 82)):
            with part(q[0], q[1], q[2]):
                lathe([(.10, -.03), (.115, 0), (.10, .03)] if q[0] > 0 else [(.066, -.025), (.08, 0), (.066, .025)], T, 28)
        rod([(.10, .04, -.02), (-.05, .06, .30), (-.18, .04, -.10)], .018, T)


@icon
def ability_red_mist():
    drop(0, .02, .78, -.06)
    for a, r, y in ((.3, .45, .06), (.3 + TAU / 3, .45, .06), (.3 + TAU * 2 / 3, .45, .06)):
        P = [(C(a + 2. * t) * (r - .10 * t), y, S(a + 2. * t) * (r - .10 * t)) for t in [i / 24 for i in range(25)]]
        loft(P, [.004, .06, .055, .004], [.004, .045, .04, .004], B, 14, sharp=True)


@icon
def ability_shield_bash():
    spikes(11, .25, .50, .06, w=.06)
    with part(0, 0, 0, .80, -.02):
        buckler(.38)


@icon
def ability_shield_slam():
    with part(.20, .06, 0, 1, .08):
        spikes(6, .06, .34, 0, 20, 160, .055)
    with part(-.09, 0, 10, .90, -.04):
        heater(1., False, True)


@icon
def ability_shield_throw():
    with part(.10, .08, 18, .80, -.04, 0, 30):
        buckler(.40)
    with part(0, 0, -38):
        streaks(((.16, 1.), (.0, .9), (-.16, 1.)), -.50, -.10, .05)


@icon
def ability_snuff():
    lathe([(.001, -.02), (.10, .0), (.13, .03), (.135, -.0), (.13, -.20), (.15, -.36), (.001, -.36)], B, 36, mod=lambda a, h: 1 + .05 * S(a * 5) * (h < 0))
    for x, l in ((-.10, .16), (.05, .22), (.12, .10)):
        loft([(x, -.10, .0), (x * 1.05, -.125, -l * .6), (x * 1.05, -.125, -l)], [.022, .02, .032], [.02, .02, .026], B, 12)
    lathe([(.001, .0), (.27, .02), (.30, .06), (.28, .02), (.22, -.05), (.001, -.05)], B, 44, (0, 0, -.38))
    rod([(0, -.0, 0), (.01, 0, .07)], .014, D)
    loft([(.01, 0, .08), (-.07, 0, .17), (.06, 0, .27), (-.03, 0, .37), (.05, 0, .49)], [.01, .035, .05, .04, .003], [.01, .03, .04, .03, .003], B, 16)


@icon
def ability_throat_cut():
    loft([(0, .04, .0), (0, .03, -.22), (0, .03, -.33), (0, .03, -.47)], [.15, .145, .20, .42], [.13, .13, .14, .16], B, 34)
    with part(.0, .20, -7, .66, -.05):
        face('calm')
    with part(.02, -.215, 74, 1.02, -.24):
        dagger(.86, .07)
    for x, l in ((-.10, .10), (-.03, .16), (.05, .12)):
        with part(x, -.29, 0, 1, -.17):
            loft([(0, 0, .05), (0, 0, -l * .6), (0, 0, -l)], [.012, .016, .026], [.012, .016, .022], T, 10)


@icon
def ability_unbroken():
    with part(0, .13, 0, .98):
        fist()
    loft([(0, .02, -.31), (0, .02, -.22)], [.20, .20], [.165, .165], T, 30)
    for i, x in enumerate((-.42, -.28, -.14, 0, .14, .28, .42)):
        shackle(x, -.36 + .05 * abs(i - 3) * .6, .088, 90 + (i - 3) * -9, -.13 + .02 * (i % 2), 1.4 if i in (0, 6) else 0.)


@icon
def ability_valiant_strike():
    with part(0, .08, 0, 1, .07):
        spikes(9, .16, .46, 0, -116, 116, .045)
    with part(0, 0, 0, 1.0, -.05):
        sword(1.06, .115)


@icon
def ability_vanish():
    hood()


@icon
def ability_venom_arrow():
    with part(.0, .0, 45, 1.):
        arrow(1.06, k=1.7)
        P = [(.10, -.13, .13), (.13, -.09, .02)] + [(C(a) * .11, -.13 * S(a), .0 - .055 * a / 2) for a in [.6 + i * .62 for i in range(20)]]
        P += [(P[-1][0] + .1, 0, P[-1][2] - .06)]
        snake(P[:1] + P[2:], .046)


@icon
def ability_war_cry():
    with part(0, .0, 0, 1.03):
        face('shout')


@icon
def ability_whirlwind():
    for i, (z, r, w) in enumerate(((.34, .40, .060), (.18, .32, .056), (.03, .24, .050), (-.11, .165, .044), (-.24, .105, .038), (-.36, .055, .03))):
        cx = (.0, .03, .03, .0, -.03, -.03)[i]
        P = [(cx + C(a) * r, S(a) * r * .8, z + S(a) * r * .26 + .02 * a / TAU) for a in [2.4 + 5.9 * j / 40 for j in range(41)]]
        loft(P, [.006, w, w, w, .006], [.006, w * .8, w * .8, w * .8, .006], B, 14, sharp=True)
    loft([(-.03, 0, -.38), (.0, 0, -.44), (.04, 0, -.50)], [.03, .02, .003], [.03, .02, .003], B, 10)


for name, make in ICONS.items():
    if only is None or name.strip('_') in only:
        with item(name.rstrip('_'), 1, 1):
            make()
a = sys.argv[sys.argv.index('--') + 1:]
shoot(a[0], int(a[1]), int(a[2]))
