"""Armor and clothing.  blender -b -P clothes.py -- sheet.png [samples] [percent]"""
import os, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from kit import *

MAIL = mat('mail', (.13, .135, .135), (.36, .365, .35), .42, .8, None, pattern='mail', fine_=2, bump=.9, grime=.75)
DARK_MAIL = mat('dark_mail', (.07, .072, .072), (.215, .215, .205), .45, .8, None, pattern='mail', fine_=2, bump=.9, grime=.75)
BLACK = mat('hollow', (.004, .003, .002), (.010, .008, .006), 1., bump=0, grime=0)


def cloth(name, dark, light, wear=None):
    return mat(name, dark, light, .92, 0, wear, .54, grime=.75, noise_size=4, pattern='weave', fine_=3, bump=.3, sheen=.15)


BLUE = cloth('blue', (.022, .038, .088), (.062, .098, .195), (.14, .19, .30))
DEEP_BLUE = cloth('deep_blue', (.014, .022, .060), (.040, .060, .135), (.10, .13, .23))
GREY = cloth('grey', (.075, .072, .065), (.185, .178, .160), (.30, .29, .26))
RED = cloth('red', (.085, .014, .012), (.215, .042, .032), (.34, .11, .085))
LINEN = cloth('linen', (.20, .165, .105), (.40, .345, .235), (.52, .46, .34))
BLACK_FELT = cloth('black_felt', (.014, .013, .012), (.046, .043, .040), (.115, .105, .095))
BROWN = mat('brown', (.085, .042, .018), (.215, .118, .055), .62, 0, (.40, .255, .135), bump=.45, noise_size=8)


def folds(n=9, amp=.05, seed=0., down=1.5):
    """Hanging cloth: ridges that wander, deeper toward the hem (t = 0)."""
    def f(a, t):
        w = noise.noise(Vector((math.cos(a) * 1.4, math.sin(a) * 1.4, t * down + seed)))
        return 1 + amp * (1.15 - t) * math.sin(a * n + w * 5 + seed) + amp * .7 * w
    return f


def opening(z, rx, ry, rim, r=.04, tilt=.09, back=None):
    """A hole seen from a little above: dark inside, a hem around it."""
    P = [(rx * math.cos(TAU * i / 32), -ry * math.sin(TAU * i / 32), z - tilt * math.sin(TAU * i / 32)) for i in range(33)]
    mesh([(0, 0, z)] + P[:-1], [(0, i + 1, (i + 1) % 32 + 1) for i in range(32)], BLACK, False)
    loft(P, r, r, rim, 10, None, False, sharp=True)


def belt(z, rx, ry, m, h=.07, buckle=BRASS, mod=None):
    lathe([(.9, -h), (1.03, -h), (1.05, -h * .6), (1.05, h * .6), (1.03, h), (.9, h)], m, 64, (0, 0, z), mod=mod).scale = (rx, ry, 1)
    if buckle:
        y = -ry * 1.08
        for a, b in (((-.09, -.09), (.09, -.09)), ((.09, -.09), (.09, .09)), ((.09, .09), (-.09, .09)), ((-.09, .09), (-.09, -.09))):
            rod([(a[0], y, z + a[1]), (b[0], y, z + b[1])], .018, buckle, sharp=True)
        rod([(-.09, y - .01, z), (.06, y - .02, z)], .013, buckle, sharp=True)


def sleeve(s, top, bottom, r0, r1, m, cuff=None, bend=.08, mod=None, cw=.1, uv=(6, 6)):
    a, b = Vector((s * top[0], 0, top[1])), Vector((s * bottom[0], 0, bottom[1]))
    mid = (a + b) / 2 + Vector((s * bend, 0, .03))
    loft([a, mid, b], [r0, (r0 + r1) / 2 * 1.02, r1], [r0 * .95, (r0 + r1) / 2, r1 * .95], m, 40, mod, True, uv)
    if cuff:
        d = (b - mid).normalized()
        loft([b - d * cw * .9, b, b + d * cw * .25], [r1 * 1.12, r1 * 1.16, r1 * 1.10], [r1 * 1.1, r1 * 1.14, r1 * 1.08], cuff, 32, mod, True, uv)


def torso(P, m, mod=None, uv=(10, 6), depth=.55):
    """P: [(z, half width)] from the hem to the neck."""
    n = 60
    zs = [P[0][0] + (P[-1][0] - P[0][0]) * i / n for i in range(n + 1)]
    pr = [((z - P[0][0]) / (P[-1][0] - P[0][0]), w) for z, w in P]
    w = [curve(pr, i / n) for i in range(n + 1)]
    return loft([(0, 0, z) for z in zs], w, [max(q * depth, .16) for q in w], m, 72, mod, True, uv, sharp=True, flat=True)


def laces(z0, z1, y, m=CORD, n=4, w=.07):
    for i in range(n):
        z = z0 + (z1 - z0) * i / n
        d = (z1 - z0) / n
        rod([(-w, y, z), (w, y - .012, z + d)], .012, m, sharp=True)
        rod([(w, y, z), (-w, y - .012, z + d)], .012, m, sharp=True)


def shirt(name, h, m, trim, sl=None, hem=.66, waist=.50, chest=.60, cuff=None, belt_m=LEATHER, buckle=BRASS, amp=.03, long=1., uv=6, extra=None, hands=.13, sleeve_m=None):
    with item(name, 2, h, pitch=5):
        H = h / 2 - .12
        mod = folds(8, amp, 2.)
        torso([(-H, hem), (-H * .35, waist), (H * .35, chest), (H * .76, chest * .94), (H * .90, .40), (H, .22)], m, mod, (uv * 1.8, uv))
        lathe([(.98, -.03), (1.02, -.03), (1.02, .03), (.98, .03)], trim, 72, (0, 0, -H + .03), mod=lambda a, z: mod(a, .01)).scale = (hem, hem * .55, 1)
        for s in (-1, 1):
            sleeve(s, (chest * .74, H * .66), (.80, H * .66 - .95 * long), .205, hands + .03, sleeve_m or m, cuff, .10, folds(4, amp * 1.3, s * 3.), uv=(uv * .7, uv))
        opening(H + .0, .235, .17, trim, .042)
        if belt_m:
            belt(-H * .35, waist * 1.04, waist * .60, belt_m, .065, buckle)
        if extra:
            extra(H)


def legs(name, h, m, amp=.03, uv=6, boots=None, cuff=None, waist=LEATHER, extra=None, buckle=BRASS, w=1.):
    with item(name, 2, h, pitch=4, scale=1. if h > 2 else .97):
        H = h / 2 - .12
        for s in (-1, 1):
            loft([(s * .44 * w, 0, -H), (s * .40 * w, 0, -H * .5), (s * .36 * w, 0, 0), (s * .30 * w, 0, H * .55), (s * .27 * w, 0, H * .72)], [.19, .235, .245, .30, .30], [.18, .22, .23, .27, .27], m, 48, folds(5, amp, s * 2.), True, (uv, uv))
            if cuff:
                lathe([(.17, -.05), (.225, -.05), (.235, 0), (.225, .05), (.17, .05)], cuff, 36, (s * .435 * w, 0, -H + .10))
        torso([(H * .30, .50 * w), (H * .62, .55 * w), (H * .95, .50 * w), (H, .49 * w)], m, folds(7, amp, 1.), (uv * 1.6, uv))
        opening(H, .48 * w, .27, waist, .045, .07)
        belt(H * .86, .515 * w, .30, waist, .06, buckle)
        if extra:
            extra(H)


def hat(name, m, band, brim_m=None, lean=.35, buckle=BRASS, trim=None, tall=1.):
    with item(name, 2, 2, pitch=9, tilt=-4):
        br = lambda a, h: 1 + .05 * noise.noise(Vector((math.cos(a) * 1.5, math.sin(a) * 1.5, 1)))
        o = lathe([(.30, .02), (.55, .015), (.80, -.03), (.90, -.045), (.91, -.02), (.88, .005), (.55, .06), (.40, .10)], brim_m or m, 72, (0, 0, -.56), sq=.62, mod=br)
        for v in o.data.vertices:
            v.co.z += .11 * (v.co.x / .9) ** 2 * (1 if v.co.x > 0 else .4) - .05 * noise.noise(v.co * 2.2)
        cr = lambda a, t: 1 + .07 * noise.noise(Vector((math.cos(a) * 1.2, math.sin(a), t * 7))) + .05 * math.sin(t * 34 + math.cos(a) * 2) * (t > .3) * min(1, (t - .3) * 3)
        loft([(0, 0, -.60), (-.01, 0, -.30), (.01, 0, .10), (.10 * lean / .35, 0, .45 * tall), (.10 + lean * .6, 0, .72 * tall), (.10 + lean * 1.25, 0, .74 * tall)], [.47, .42, .33, .215, .11, .02], [.33, .30, .25, .18, .10, .02], m, 48, cr, True, (8, 6), n=14)
        lathe([(.95, -.07), (1.03, -.07), (1.04, 0), (1.01, .07), (.93, .07)], band, 64, (0, 0, -.40)).scale = (.455, .325, 1)
        if buckle:
            for a, b in (((-.08, -.08), (.08, -.08)), ((.08, -.08), (.08, .08)), ((.08, .08), (-.08, .08)), ((-.08, .08), (-.08, -.08))):
                rod([(a[0], -.36, -.40 + a[1]), (b[0], -.355, -.40 + b[1])], .017, buckle, sharp=True)


def hood(name, m, trim, clasp=BRASS, stitch=None):
    with item(name, 2, 2, pitch=3):
        mod = folds(9, .045, 4.)
        loft([(0, 0, -.86), (0, 0, -.62), (0, 0, -.36), (0, 0, -.14)], [.86, .80, .60, .36], [.50, .47, .38, .30], m, 72, mod, True, (12, 6))
        lathe([(.98, -.03), (1.01, -.02), (1.01, .03), (.98, .03)], trim, 72, (0, 0, -.84), mod=lambda a, z: mod(a, .02)).scale = (.86, .5, 1)
        o = ball((0, .06, .26), .56, m, (.93, .82, 1.13))
        rough(o, .03, 2.5)
        face = [(0, .70), (-.22, .56), (-.33, .28), (-.30, -.02), (-.15, -.24), (0, -.31), (.15, -.24), (.30, -.02), (.33, .28), (.22, .56)]
        plate(face, BLACK, .01, .0, (0, .2), 6, y=-.435)
        P = path([(x * 1.03, -.36 - .10 * (1 - abs(z - .2) / .6), z * 1.02) for x, z in face + [face[0]]], 8)
        loft(P, .062, .085, m, 14, None, False, sharp=True)
        loft([p + Vector((0, -.07, 0)) for p in P], .030, .03, trim, 10, None, False, sharp=True)
        for s in (-1, 1):
            loft([(s * .04, -.42, -.33), (s * .10, -.50, -.58), (s * .13, -.55, -.84)], .028, .02, trim, 10)
        if clasp:
            ball((0, -.44, -.36), .065, clasp, (1, .6, 1))
            ball((0, -.475, -.36), .03, IRON, (1, .6, 1))


def glove(m, trim, flip=1, off=(0, 0), rot=0, plates=None):
    """One hand, fingers up; flip -1 for the other."""
    before = set(bpy.data.objects)
    parts = [loft([(0, 0, -.42), (0, 0, -.18), (.0, 0, .08), (0, 0, .17)], [.17, .215, .235, .20], [.12, .115, .11, .09], m, 24)]
    fingers = [(-.17, .13, .17, .60), (-.06, .16, -.05, .70), (.055, .15, .07, .67), (.16, .11, .20, .53)]
    for x0, z0, x1, z1 in fingers:
        x1 = x0 * 1.25
        parts.append(loft([(x0, 0, z0 - .08), ((x0 + x1) / 2, -.03, (z0 + z1) / 2), (x1, .0, z1 - .03), (x1, .01, z1)], [.063, .06, .052, .03], [.06, .06, .052, .03], m, 16))
    parts.append(loft([(-.13, -.02, -.20), (-.27, -.06, -.02), (-.345, -.07, .15), (-.35, -.07, .21)], [.08, .068, .055, .03], [.075, .065, .055, .03], m, 16))
    fuse(parts, m, .016, 5)
    loft([(0, 0, -.80), (0, 0, -.62), (0, 0, -.40), (0, 0, -.34)], [.27, .235, .185, .18], [.17, .16, .135, .13], trim, 32, lambda a, t: 1 + .02 * math.sin(a * 5), True, (6, 6))
    loft([(0, 0, -.82), (0, 0, -.77)], .285, .185, LEATHER, 32)
    loft([(0, 0, -.40), (0, 0, -.35)], .20, .15, LEATHER, 32)
    if plates:
        for i, (x0, z0, x1, z1) in enumerate(fingers):
            x1 = x0 * 1.25
            for k in range(3):
                t = .16 + k * .27
                ball((x0 + (x1 - x0) * t, -.045, z0 + (z1 - z0) * t), .07, plates, (.92, .55, .95))
        plate([(-.19, -.14), (-.215, .10), (0, .16), (.215, .10), (.19, -.14), (0, -.19)], plates, .03, .06, y=-.085)
        plate([(-.17, -.36), (-.185, -.16), (0, -.12), (.185, -.16), (.17, -.36), (0, -.41)], plates, .03, .06, y=-.085)
    else:
        for x in (-.09, .0, .09):
            rod([(x, -.115, -.12), (x * 1.05, -.112, .08)], .010, trim)
    r = bpy.data.objects.new('g', None)
    col.objects.link(r)
    for o in set(bpy.data.objects) - before - {r}:
        o.parent = r
    r.scale = (flip * .94, .94, .94)
    r.rotation_euler = (0, math.radians(rot), 0)
    r.location = (off[0], off[1], .05)


def gloves(name, m, trim, plates=None):
    with item(name, 2, 2):
        glove(m, trim, -1, (.40, .25), 9, plates)
        glove(m, trim, 1, (-.36, -.15), -9, plates)


def boot(m, trim, sole, x, y, z, tall=1., s=1.):
    before = set(bpy.data.objects)
    up = .82 * tall
    parts = [loft([(.16, 0, -.62), (.17, 0, -.35), (.15, 0, .05), (.15, 0, up)], [.20, .185, .235, .27], [.17, .16, .20, .23], m, 32, lambda a, t: 1 + .035 * math.sin(t * 26 + 2 * math.cos(a)) * (t < .6)),
             loft([(.28, 0, -.63), (.02, 0, -.58), (-.24, -.02, -.65), (-.45, -.03, -.70), (-.53, -.03, -.72)], [.17, .20, .15, .115, .05], [.17, .175, .19, .165, .07], m, 28)]
    o = fuse(parts, m, .02, 5)
    P = [(.36, -.79), (.38, -.70), (0, -.71), (-.40, -.735), (-.57, -.75), (-.57, -.81), (-.30, -.83), (.04, -.82), (.08, -.86), (.36, -.86)]
    plate(P, sole, .36, 0, y=.18, sharp=True, rings=4)
    loft([(.15, 0, up - .20), (.15, 0, up)], [.28, .295], [.24, .25], trim, 36, None, True)
    opening_at = [(.15 + .28 * math.cos(q), -.235 * math.sin(q), up - .05 * math.sin(q)) for q in [TAU * i / 24 for i in range(25)]]
    loft(opening_at, .025, .025, trim, 8, None, False, sharp=True)
    mesh([(.15, 0, up)] + opening_at[:-1], [(0, i + 1, (i + 1) % 24 + 1) for i in range(24)], BLACK, False)
    for zz in ((-.36, .05 * tall + .05) if tall > .7 else (-.36,)):
        loft([(.16, 0, zz - .035), (.16, 0, zz + .035)], .245 if zz > -.2 else .215, .215 if zz > -.2 else .19, trim, 32)
        box((.10, -.215 if zz > -.2 else -.19, zz), (.09, .03, .10), BRASS, .01)
    r = bpy.data.objects.new('b', None)
    col.objects.link(r)
    for o in set(bpy.data.objects) - before - {r}:
        o.parent = r
    r.location, r.scale = (x, y, z), (s,) * 3
    r.rotation_euler = (0, 0, math.radians(12))


def boots(name, m, trim, sole, tall=1.):
    with item(name, 2, 2, pitch=5):
        dz = .10 if tall < .8 else 0
        boot(m, trim, sole, .27, .5, .10 + dz, tall, .93)
        boot(m, trim, sole, -.22, -.2, -.05 + dz, tall, .95)


def make():
    # --- mail and plate
    shirt('item_chainmail_body', 3, MAIL, LEATHER, cuff=LEATHER, amp=.02, hem=.70, long=.92, buckle=IRON)
    legs('item_chainmail_legs', 3, MAIL, .02, cuff=LEATHER, buckle=IRON)
    legs('item_mail_chausses', 2, DARK_MAIL, .02, cuff=DARK_LEATHER, waist=DARK_LEATHER, buckle=IRON)
    gloves('item_mail_gauntlets', DARK_MAIL, DARK_MAIL, STEEL)

    with item('item_platebody', 2, 3, pitch=5):
        for s in (-1, 1):
            sleeve(s, (.52, .88), (.80, -.10), .19, .16, DARK_MAIL, LEATHER, .08)
        torso([(-.55, .50), (.10, .60), (.62, .68), (.95, .60), (1.14, .36), (1.22, .27)], STEEL, None, depth=.62)
        ridge = lambda s, x, z: .05 * max(0, 1 - abs(x) / .5)
        for i, (z, w) in enumerate(((-1.08, .72), (-.88, .66), (-.68, .59))):
            loft([(0, 0, z - .14), (0, 0, z + .03), (0, 0, z + .13)], [w * 1.03, w * .98, w * .92], [w * .62, w * .60, w * .56], STEEL, 64)
            loft([(0, 0, z - .155), (0, 0, z - .125)], w * 1.045, w * .635, IRON, 64)
            for s in (-1, 1):
                rivet(s * w * .62, -w * .50, z - .02, .026, BRASS)
        rod([(0, -.42, -.45), (0, -.455, .3), (0, -.40, .85)], .028, STEEL, [.4, 1, .4])
        rod([(-.50, -.30, .80), (-.26, -.40, .92), (0, -.41, .95), (.26, -.40, .92), (.50, -.30, .80)], .032, STEEL)
        belt(-.50, .56, .38, LEATHER, .05, IRON)
        for s in (-1, 1):
            for k in range(4):
                o = ball((s * (.60 + k * .045), 0, .92 - k * .13), .27 - k * .012, STEEL, (.92, .95, .62))
                o.rotation_euler = (0, s * .75, 0)
            rivet(s * .56, -.26, .97, .03, BRASS)
        opening(1.24, .28, .22, STEEL, .05, .08)

    with item('item_plate_legs', 2, 3, pitch=4):
        for s in (-1, 1):
            x = s * .37
            loft([(x + s * .07, 0, -1.02), (x + s * .05, 0, -.55), (x, 0, 0), (x - s * .06, 0, .85)], [.17, .21, .23, .27], [.16, .2, .21, .25], DARK_MAIL, 40)
            loft([(x + s * .07, -.01, -.98), (x + s * .06, -.01, -.62), (x + s * .04, -.01, -.22)], [.185, .245, .215], [.19, .235, .21], STEEL, 40)
            loft([(x + s * .01, -.01, .04), (x - s * .02, -.01, .42), (x - s * .05, -.01, .72)], [.235, .275, .285], [.23, .27, .28], STEEL, 40)
            for z, q in ((-.17, .205), (.00, .215)):
                loft([(x + s * .03, -.03, z - .05), (x + s * .02, -.03, z + .05)], q * 1.12, q * 1.1, IRON, 36)
            ball((x + s * .025, -.12, -.08), .185, STEEL, (1, .9, 1.02))
            rod([(x + s * .025, -.29, -.24), (x + s * .025, -.31, -.08), (x + s * .025, -.29, .08)], .02, STEEL, [.4, 1, .4])
            o = plate([(-.12, 0), (0, .15), (.12, .02), (0, -.15)], STEEL, .03, .03, y=0)
            o.location, o.rotation_euler = (x + s * .215, -.12, -.08), (0, 0, s * .8)
            for z in (-.42, -.82, .22, .56):
                loft([(x + s * (.05 if z < 0 else -.02), 0, z - .025), (x + s * (.05 if z < 0 else -.02), 0, z + .025)], .25 if z > -.6 else .225, .25 if z > -.6 else .22, LEATHER, 36)
                box((x + s * .15, -.225, z), (.07, .03, .075), BRASS, .008)
            parts = [loft([(x + s * .07, .05, -1.05), (x + s * .08, -.18, -1.16), (x + s * .09, -.42, -1.22)], [.17, .155, .08], [.13, .10, .06], STEEL, 28)]
            for k in range(3):
                ball((x + s * .078, -.12 - k * .09, -1.10 - k * .035), .165 - k * .016, STEEL, (1, .55, .62))
        torso([(.62, .60), (.92, .57), (1.2, .52), (1.32, .51)], DARK_MAIL, None, (10, 6))
        for i in range(3):
            loft([(0, 0, .80 + i * .13), (0, 0, .98 + i * .13)], [.62 - i * .03, .57 - i * .03], [.36 - i * .015, .34 - i * .015], STEEL, 64)
        belt(1.24, .53, .32, LEATHER, .06, BRASS)
        opening(1.33, .50, .28, LEATHER, .04, .06)

    # --- leather
    def jerkin(H):
        torso([(-H * .72, .60), (-H * .33, .53), (H * .35, .625), (H * .76, .57), (H * .90, .34)], BROWN, folds(6, .012, 1.), depth=.60)
        plate([(-.10, H * .84), (.10, H * .84), (.06, H * .1), (.0, -H * .1), (-.06, H * .1)], LINEN, .02, .03, y=-.355)
        laces(H * .12, H * .78, -.42, CORD, 5, .10)
        belt(-H * .33, .56, .345, DARK_LEATHER, .07, BRASS)
        for s in (-1, 1):
            ball((s * .55, 0, H * .72), .24, BROWN, (.8, .95, .60)).rotation_euler = (0, s * .8, 0)
            rod([(s * .30, -.33, H * .72), (s * .34, -.355, H * .1), (s * .30, -.33, -H * .25)], .012, CORD)
    shirt('item_leather_body', 3, LINEN, DARK_LEATHER, cuff=BROWN, belt_m=None, extra=jerkin)

    def patch(H):
        plate([(-.52, -.32), (-.30, -.30), (-.31, -.08), (-.53, -.10)], LINEN, .02, .015, y=-.225, sharp=True)
        laces(H * .42, H * .74, -.30, CORD, 3, .05)
    legs('item_leather_breeches', 2, LEATHER, .035, cuff=DARK_LEATHER, waist=DARK_LEATHER, extra=patch)
    boots('item_leather_boots', BROWN, DARK_LEATHER, DARK_LEATHER)
    gloves('item_leather_gloves', BROWN, LEATHER)
    hood('item_leather_hood', LEATHER, DARK_LEATHER, IRON)
    with item('item_leather_pauldrons', 2, 2, pitch=6):
        for s in (-1, 1):
            for k in range(4):
                o = ball((s * (.40 + k * .085), 0, .30 - k * .20), .40 - k * .025, BROWN, (.98, .85, .60))
                o.rotation_euler = (0, s * (.45 + k * .12), 0)
                a = [(s * (.40 + k * .085) + (.40 - k * .025) * .92 * math.cos(q), -.36 * math.sin(q), .245 - k * .20 - (s * .35) * math.cos(q) * (.40 + k * .05)) for q in [math.pi * i / 14 for i in range(15)]]
                loft(a, .024, .024, DARK_LEATHER, 8, None, True, sharp=True)
                rivet(s * (.40 + k * .085) - .16, -.355, .30 - k * .20 + s * .02, .024, BRASS)
                rivet(s * (.40 + k * .085) + .16, -.355, .30 - k * .20 - s * .05, .024, BRASS)
        for z in (.32, .12):
            loft([(-.34, -.30, z + .06), (0, -.40, z - .02), (.34, -.30, z + .06)], .045, .018, DARK_LEATHER, 12)
        for a, b in (((-.07, .03), (.07, .03)), ((.07, .03), (.07, .17)), ((.07, .17), (-.07, .17)), ((-.07, .17), (-.07, .03))):
            rod([(a[0], -.43, a[1]), (b[0], -.43, b[1])], .015, BRASS, sharp=True)

    # --- mystic: plain blue wool, linen edges, brown leather
    gloves('item_mystic_gloves', BROWN, BLUE)
    hat('item_mystic_hat', BLUE, BROWN, lean=.42, tall=1.12)
    hood('item_mystic_hood', BLUE, LINEN)
    boots('item_mystic_shoes', BROWN, LEATHER, DARK_LEATHER, .45)

    def skirt(name, m, trim, split=False):
        with item(name, 2, 3, pitch=5):
            mod = folds(11, .06, 3.)
            loft([(0, 0, -1.32), (0, 0, -.6), (0, 0, .3), (0, 0, 1.0), (0, 0, 1.3)], [.84, .74, .60, .48, .46], [.52, .46, .38, .32, .30], m, 96, mod, True, (12, 6), n=16)
            loft([(0, 0, -1.34), (0, 0, -1.20)], [.86, .85], [.535, .53], trim, 96, lambda a, t: mod(a, .03), True, (12, 6))
            if split:
                for s in (-1, 1):
                    loft([(s * .05, -.33, 1.1), (s * .09, -.45, .1), (s * .16, -.57, -1.26)], [.03, .035, .045], .03, trim, 10)
                plate([(-.04, 1.0), (.04, 1.0), (.14, -1.28), (-.14, -1.28)], DEEP_BLUE, .02, .0, y=-.50, sharp=True)
            belt(1.14, .50, .345, BROWN, .08, BRASS)
            opening(1.31, .45, .27, trim, .035, .06)
            loft([(.20, -.36, 1.10), (.24, -.42, .75), (.22, -.45, .42)], [.05, .045, .05], .018, BROWN, 12)
    skirt('item_mystic_robe_skirt', BLUE, LINEN)

    def pouch(H):
        rough(ball((-.36, -.33, -H * .52), .15, BROWN, (1, .7, 1.1)), .012, 5)
        plate([(-.50, -H * .40), (-.22, -H * .40), (-.25, -H * .55), (-.36, -H * .60), (-.47, -H * .55)], LEATHER, .03, .06, y=-.40)
        ball((-.36, -.49, -H * .56), .022, BRASS)
        loft([(.10, -.35, -H * .36), (.14, -.42, -H * .62), (.12, -.44, -H * .90)], [.05, .045, .05], .018, BROWN, 12)
        for s in (-1, 1):
            loft([(s * .17, -.25, H * .93), (s * .10, -.36, H * .6), (0, -.375, H * .34)], .032, .022, LINEN, 10)
    shirt('item_mystic_robe_top', 3, BLUE, LINEN, cuff=LINEN, amp=.045, extra=pouch, hands=.17, belt_m=BROWN)

    # --- wizard: deeper blue, wide
    with item('item_wizard_cloak', 2, 3, pitch=4):
        mod = folds(12, .055, 6.)
        loft([(0, .1, -1.34), (0, .1, -.6), (0, .1, .3), (0, .1, .95), (0, .1, 1.18)], [.88, .76, .60, .46, .27], [.50, .45, .38, .30, .20], DEEP_BLUE, 96, mod, True, (12, 6), n=16)
        plate([(-.03, .98), (.03, .98), (.16, .2), (.27, -.6), (.34, -1.30), (-.34, -1.30), (-.27, -.6), (-.16, .2)], BLACK, .01, 0, y=-.46, sharp=True)
        for s in (-1, 1):
            loft([(s * .05, -.24, 1.0), (s * .18, -.42, .2), (s * .30, -.52, -.6), (s * .38, -.55, -1.32)], [.05, .07, .08, .09], [.045, .05, .06, .07], DEEP_BLUE, 20)
            loft([(s * .02, -.28, 1.0), (s * .13, -.47, .2), (s * .235, -.575, -.6), (s * .305, -.61, -1.32)], .022, .02, BRASS, 8)
        loft([(0, .06, .70), (0, .06, .95), (0, .06, 1.16)], [.60, .50, .27], [.40, .36, .22], DEEP_BLUE, 72, folds(10, .04, 1.), True, (10, 6))
        loft([(.30 * math.cos(q), .02 - .24 * math.sin(q), 1.20 - .09 * math.sin(q)) for q in [TAU * i / 24 for i in range(25)]], .085, .075, DEEP_BLUE, 14, None, False, sharp=True)
        opening(1.22, .21, .15, DEEP_BLUE, .03, .06)
        ball((0, -.38, .98), .085, BRASS, (1, .55, 1))
        ball((0, -.43, .98), .04, IRON, (1, .5, 1))
    hat('item_wizard_hat', DEEP_BLUE, LEATHER, lean=.30)
    hat('item_wizard_hat_grey', GREY, LEATHER, lean=.36)
    hat('item_wizard_hat_red', RED, LEATHER, lean=.26)
    skirt('item_wizard_robe_bottom', DEEP_BLUE, BRASS, True)

    def sash(H):
        loft([(-.40, -.20, H * .80), (-.12, -.385, H * .40), (.22, -.38, 0), (.42, -.27, -H * .28)], .055, .02, LEATHER, 12)
        for s in (-1, 1):
            loft([(s * .16, -.26, H * .92), (s * .06, -.37, H * .62), (0, -.375, H * .5)], .026, .022, BRASS, 10)
    shirt('item_wizard_robe_top', 3, DEEP_BLUE, BRASS, cuff=BRASS, amp=.045, extra=sash, hands=.20, hem=.72)

    with item('item_witchfinders_hat', 2, 2, pitch=14, tilt=-3):
        o = lathe([(.30, .02), (.55, .015), (.82, -.02), (.92, -.03), (.93, -.005), (.90, .02), (.55, .055), (.38, .08)], BLACK_FELT, 72, (0, 0, -.38), sq=.68)
        for v in o.data.vertices:
            v.co.z += .16 * (v.co.x / .9) ** 2 - .10 * (v.co.y / .62) ** 2 * (v.co.y < 0) + .03 * noise.noise(v.co * 2)
        loft([(0, 0, -.42), (0, 0, -.15), (0, 0, .20), (.01, 0, .40), (.01, 0, .45), (.01, 0, .43)], [.43, .40, .37, .375, .30, .02], [.33, .31, .29, .29, .22, .02], BLACK_FELT, 56, lambda a, t: 1 + .03 * noise.noise(Vector((math.cos(a) * 1.5, math.sin(a) * 1.5, t * 4))), True, (8, 6))
        lathe([(.95, -.085), (1.03, -.085), (1.035, 0), (1.02, .085), (.95, .085)], RED, 64, (0, 0, -.21)).scale = (.425, .325, 1)
        for a, b in (((-.10, -.10), (.10, -.10)), ((.10, -.10), (.10, .10)), ((.10, .10), (-.10, .10)), ((-.10, .10), (-.10, -.10))):
            rod([(a[0], -.36, -.21 + a[1]), (b[0], -.355, -.21 + b[1])], .02, STEEL, sharp=True)
        o = plate([(-.36, -.20), (-.52, .10), (-.68, .52), (-.70, .72), (-.58, .55), (-.42, .15)], GREY, .015, .02, y=-.12, rings=6)
        rod([(-.36, -.15, -.20), (-.52, -.16, .15), (-.69, -.16, .70)], .012, BONE)


if __name__ == '__main__':
    run(make)
