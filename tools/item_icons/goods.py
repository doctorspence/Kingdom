"""Potions, food, jewelry, materials and the shop's small symbols.
blender -b -P goods.py -- sheet.png [samples] [percent]"""
import os, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from kit import *

SCALE = 1.0
CORK = mat('cork', (.13, .08, .04), (.30, .20, .11), .85, bump=.5, noise_size=14)
CLOTH = mat('rag', (.34, .275, .17), (.70, .59, .40), .92, 0, (.55, .50, .39), pattern='weave', fine_=3, bump=.4)
PAPER = mat('paper', (.27, .21, .12), (.50, .42, .27), .9, 0, (.58, .51, .36), bump=.3)
WAX = mat('wax', (.13, .010, .008), (.32, .030, .020), .35, 0, (.50, .10, .07), bump=.15, clear=.3)
STONE = mat('stone', (.12, .115, .10), (.29, .28, .25), .85, 0, (.42, .41, .37), bump=.8)
INK = mat('ink', (.03, .022, .015), (.07, .055, .04), .9, bump=0)


def one(name, **k):
    return item(name, 1, 1, **k)


def flask(name, liquid, kind):
    glass = mat(name + '_glass', tuple(v * .30 for v in liquid), liquid, .10, 0, tuple(min(1, v * 1.9 + .05) for v in liquid), wear_at=.56, bump=.04, grime=.45, clear=1., emit=.10, noise_size=3)
    with one(name, pitch=6, tilt={'round': 5, 'tall': -5, 'squat': 3}[kind]):
        if kind == 'round':
            lathe([(.001, -.43), (.16, -.43), (.25, -.36), (.305, -.22), (.30, -.08), (.21, .06), (.095, .14), (.085, .26), (.115, .28), (.115, .32), (.08, .32)], glass)
            z = .30
        elif kind == 'tall':
            lathe([(.001, -.44), (.17, -.44), (.20, -.41), (.205, -.02), (.18, .06), (.085, .14), (.08, .25), (.105, .27), (.105, .31), (.075, .31)], glass, 8, smooth=False)
            z = .29
        else:
            lathe([(.001, -.40), (.27, -.40), (.33, -.35), (.34, -.12), (.29, -.01), (.11, .07), (.10, .20), (.13, .22), (.13, .26), (.09, .26)], glass)
            z = .24
        rough(lathe([(.001, -.06), (.075, -.06), (.085, .10), (.07, .13), (.001, .13)], CORK, 20, (0, 0, z)), .008, 9)
        for k in range(3):
            loft([(.10 * math.cos(q), -.10 * math.sin(q), z - .075 - k * .025) for q in [TAU * i / 20 for i in range(21)]], .016, .016, CORD, 8, None, False, sharp=True)
        if kind == 'round':
            loft([(.08, -.09, z - .1), (.13, -.17, z - .22), (.12, -.24, z - .32)], .012, .012, CORD, 8)
        if kind == 'tall':
            plate([(-.13, -.12), (.13, -.13), (.125, -.34), (-.125, -.33)], PAPER, .015, 0, y=-.195, sharp=True)
            rod([(0, -.225, -.17), (0, -.225, -.29)], .011, INK)
            rod([(-.05, -.225, -.22), (.05, -.225, -.20)], .011, INK)
        if kind == 'squat':
            loft([(0, 0, -.30), (0, 0, -.17)], [.342, .345], [.342, .345], LEATHER, 40)
            rod([(-.02, -.36, -.30), (.02, -.36, -.17)], .012, CORD)


def ring(name, m, extra=None):
    with one(name, pitch=34, tilt=-14):
        R, r = .30, .052
        o = lathe([(R + r * 1.0 * math.cos(q), r * 1.55 * math.sin(q)) for q in [TAU * i / 16 for i in range(17)]], m, 72)
        rough(o, .008, 7)
        if extra:
            extra(R)


def neck(P, r=.022):
    rope(P, r, LEATHER, 2, 14, 10)


def hide(name, m, edge, pts, fur=0):
    with one(name, tilt=-7, scale=.95):
        o = plate(pts, m, .035, .03, (0, 0), 26, lambda s, x, z: .035 * noise.noise(Vector((x * 4, z * 4, 2))) + .02, n=6)
        if fur:
            v, f = [], []
            P = path([(x, 0, z) for x, z in pts + [pts[0]]], 6)
            for i in range(fur):
                p = P[int(random.random() * (len(P) - 1))] * math.sqrt(random.random()) * 1.0
                a = -math.pi / 2 + random.uniform(-.5, .5) + p.x * .9
                l = random.uniform(.05, .10)
                d = Vector((math.cos(a), 0, math.sin(a))) * l
                n = Vector((-d.z, 0, d.x)).normalized() * .0085
                y = -.075 - random.random() * .03
                b = len(v)
                v += [(p.x - n.x, y, p.z - n.z), (p.x + n.x, y, p.z + n.z), (p.x + d.x, y - .035, p.z + d.z)]
                f.append((b, b + 1, b + 2))
            mesh(v, f, edge, False)


def tooth(P, r, m, **k):
    return loft(P, r, [q * .85 for q in r], m, 24, **k)


def coin(x, y, z, r, m, rx=0, ry=0):
    o = lathe([(.001, 0), (r * .80, 0), (r * .84, .012), (r * .97, .012), (r, 0), (r, -.03), (.001, -.03)], m, 36)
    o.rotation_euler, o.location = (math.radians(90 + rx), 0, math.radians(ry)), (x, y, z)
    c = plate([(-.02, .3), (.02, .3), (.05, 0), (.02, -.3), (-.02, -.3), (-.05, 0)], m, .012, .006)
    c.scale = (r * 1.7,) * 3
    c.parent = None
    c.rotation_euler, c.location = (math.radians(rx), 0, math.radians(ry)), (x, y - .004, z)
    d = plate([(-.24, .03), (.24, .03), (.24, -.03), (-.24, -.03)], m, .012, .0, sharp=True)
    d.scale = (r * 1.7,) * 3
    d.rotation_euler, d.location = (math.radians(rx), 0, math.radians(ry)), (x, y - .004, z + r * .15)
    return o


def make():
    # --- bottles and food
    flask('item_health_potion', (.24, .012, .011), 'round')
    flask('item_antidote', (.050, .115, .036), 'tall')
    flask('item_warming_draught', (.30, .115, .022), 'squat')
    with one('item_bandage', pitch=18, tilt=8):
        for k in range(5):
            r = .315 - k * .055
            lathe([(r - .045, -.19), (r, -.20), (r + .006, 0), (r, .20), (r - .045, .19)], CLOTH, 48, (-.05, 0, .02))
        lathe([(.001, .185), (.10, .185)], INK, 24, (-.05, 0, .02))
        loft([(.24, -.12, .02), (.36, -.16, -.06), (.38, -.18, -.24), (.44, -.18, -.34)], [.19, .17, .15, .13], .012, CLOTH, 16)
    crust = mat('crust', (.13, .055, .018), (.36, .19, .075), .75, 0, (.52, .33, .15), bump=.5, noise_size=5)
    crumb = mat('crumb', (.36, .27, .15), (.60, .50, .32), .9, bump=.8, noise_size=16)
    with one('item_bread', tilt=-16, pitch=-14):
        o = ball((0, 0, 0), .42, crust, (1, .62, .60))
        rough(o, .025, 3)
        for k in range(3):
            x = -.20 + k * .19
            loft([(x - .06, -.17, .17), (x, -.262, .05), (x + .05, -.23, -.10)], [.012, .034, .012], [.01, .022, .01], crumb, 12)
    meat = mat('meat', (.085, .026, .012), (.27, .105, .042), .42, 0, (.42, .21, .10), bump=.6, noise_size=6, clear=.25)
    raw = mat('raw', (.17, .018, .016), (.40, .075, .060), .35, 0, (.58, .25, .20), bump=.4, noise_size=5, clear=.4)
    fat = mat('fat', (.44, .32, .23), (.62, .52, .40), .45, bump=.2, clear=.3)
    with one('item_cooked_meat', tilt=38):
        rough(loft([(0, 0, -.12), (0, 0, .0), (.0, 0, .20), (0, 0, .40), (0, 0, .44)], [.07, .19, .265, .15, .02], [.065, .16, .21, .13, .02], meat, 36), .035, 4)
        loft([(0, 0, -.42), (0, 0, -.30), (0, 0, .0)], [.052, .040, .045], .042, BONE, 16)
        for s in (-1, 1):
            ball((s * .042, 0, -.435), .058, BONE)
    with one('item_raw_meat', tilt=10):
        pts = [(-.38, .05), (-.28, .28), (-.02, .32), (.24, .24), (.40, .02), (.30, -.22), (.06, -.27), (-.12, -.20), (-.30, -.22)]
        plate(pts, fat, .07, .02, n=8)
        rough(plate([(x * .87 + .005, z * .84) for x, z in pts], raw, .085, .035, n=8, rings=18), .012, 6)
        for q in ([(-.24, .1), (-.05, .15), (.12, .08)], [(.02, -.12), (.16, -.05), (.26, .06)], [(-.2, -.06), (-.08, -.03), (.02, .02)]):
            loft([(x, -.118, z) for x, z in q], [.006, .016, .006], .014, fat, 8)
        lathe([(.001, .03), (.05, .03), (.062, 0), (.062, -.05)], BONE, 20, (.20, -.105, .11), (90, 0, 0))
    # --- worn
    with one('item_blackstone_amulet'):
        neck([(-.02, 0, -.04), (-.20, 0, .10), (-.30, 0, .30), (-.18, 0, .43), (0, 0, .45), (.18, 0, .43), (.30, 0, .30), (.20, 0, .10), (.02, 0, -.04)])
        o = lathe([(.001, -.42), (.10, -.34), (.165, -.16), (.13, .0), (.001, .06)], mat('blackstone', (.006, .006, .008), (.028, .028, .034), .16, 0, (.20, .20, .23), bump=.3, clear=.6), 7, smooth=False)
        rough(bake(o, 0), .03, 4)
        for z, w in ((-.02, .125), (.01, .11), (-.05, .14)):
            loft([(w * math.cos(q), -w * math.sin(q), z + .02 * math.cos(q)) for q in [TAU * i / 20 for i in range(21)]], .015, .015, LEATHER, 8, None, False, sharp=True)
    with one('item_bone_amulet'):
        neck([(-.02, 0, .02), (-.20, 0, .14), (-.30, 0, .32), (-.18, 0, .43), (0, 0, .45), (.18, 0, .43), (.30, 0, .32), (.20, 0, .14), (.02, 0, .02)])
        ball((0, 0, .0), .05, BRASS)
        loft([(0, 0, -.04), (0, 0, -.12), (0, 0, -.32)], [.05, .036, .045], .035, BONE, 18)
        for s in (-1, 1):
            ball((s * .045, 0, -.36), .062, BONE)
            ball((s * .04, 0, -.035), .052, BONE)
            tooth([(s * .13, -.01, .03), (s * .17, -.02, -.06), (s * .15, -.02, -.20)], [.034, .032, .006], BONE)
        rod([(-.02, -.045, -.12), (.01, -.045, -.26)], .006, INK)
    with one('item_hobbs_noose'):
        rope([(0, 0, .46), (.01, 0, .30), (0, 0, .10)], .040, CORD)
        rope([(0, 0, .02), (-.17, 0, -.08), (-.235, 0, -.25), (-.13, 0, -.40), (.05, 0, -.42), (.20, 0, -.32), (.21, 0, -.15), (.03, 0, .02)], .040, CORD)
        for k in range(6):
            z = -.02 + k * .055
            loft([(.075 * math.cos(q), -.06 * math.sin(q), z + .012 * math.cos(q)) for q in [TAU * i / 20 for i in range(21)]], .032, .032, CORD, 10, None, False, sharp=True)
        for k in range(5):
            rod([(0, 0, .44), (-.05 + k * .025, -.01, .485)], .008, CORD)
    COPPER = mat('copper', (.17, .060, .028), (.40, .165, .085), .38, .85, (.72, .40, .25), rust=.18, rust_col=(.03, .075, .055), bump=.2)
    ring('item_copper_ring', COPPER)

    def notches(R):
        for i in range(9):
            a = TAU * (i + .5) / 9
            box((math.cos(a) * (R + .05), -math.sin(a) * (R + .05), 0), (.018, .05, .10), BLACK_IRON, .005, (0, 0, -math.degrees(a)))
    ring('item_iron_ring', IRON, notches)
    # --- materials
    ash = mat('ash', (.17, .165, .155), (.40, .39, .37), .95, bump=.9, noise_size=24)
    with one('item_ash_salts', pitch=16):
        fan = lambda a, t: 1 + .07 * math.sin(a * 9 + t * 5) * t
        loft([(0, 0, -.38), (0, 0, -.30), (0, 0, -.08), (0, 0, .10), (0, 0, .17), (0, 0, .32)], [.20, .33, .33, .15, .09, .27], [.17, .28, .28, .13, .08, .22], CLOTH, 72, fan, False)
        rough(ball((0, 0, .20), .19, ash, (1, .8, .55)), .02, 8)
        for k in range(2):
            loft([(.10 * math.cos(q), -.09 * math.sin(q), .15 + k * .025) for q in [TAU * i / 20 for i in range(21)]], .016, .016, CORD, 8, None, False, sharp=True)
        rough(ball((.27, -.30, -.36), .10, ash, (1.5, .8, .32)), .02, 9)
    with one('item_black_iron_scrap'):
        def link(x, z, a, y=0, R=.15, tilt_=0):
            P = [(x + (math.cos(q) * R * .72) * math.cos(a) - math.sin(q) * R * 1.15 * math.sin(a), y + math.cos(q) * tilt_, z + (math.cos(q) * R * .72) * math.sin(a) + math.sin(q) * R * 1.15 * math.cos(a)) for q in [TAU * i / 28 for i in range(29)]]
            loft(P, .040, .040, BLACK_IRON, 10, None, False, sharp=True)
        link(-.20, .22, .9, .05, .17, .05)
        link(-.03, .06, .5, -.05, .17, -.06)
        link(.14, -.12, 1.1, .02, .17, .05)
        rough(bake(box((-.22, -.05, -.22), (.30, .06, .20), BLACK_IRON, .015, (0, 24, 0)), 4), .02, 5)
        for x, z in ((-.30, -.18), (-.14, -.26)):
            rivet(x, -.10, z, .032, IRON)
        rod([(.18, -.05, .32), (.34, -.05, .14)], .032, BLACK_IRON, sharp=True)
        ball((.17, -.05, .335), .062, BLACK_IRON, (1, 1, .7))
    moss = mat('moss', (.018, .030, .008), (.085, .115, .028), .95, 0, (.17, .20, .06), bump=.8, noise_size=16)
    moss2 = mat('moss2', (.045, .055, .012), (.15, .17, .045), .95, bump=.4)
    with one('item_bog_moss'):
        for i in range(9):
            a = TAU * i / 9
            rough(ball((math.cos(a) * .19 * (i > 0), .02, math.sin(a) * .14 * (i > 0) - .05), .19, moss, (1, .7, .8)), .05, 7)
        for i in range(420):
            a, q = random.random() * TAU, math.sqrt(random.random())
            x, z = math.cos(a) * q * .34, math.sin(a) * q * .27 - .05
            l = random.uniform(.05, .12)
            b = a + random.uniform(-.7, .7)
            y = -.17 * (1 - q) - .05
            rod([(x, y, z), (x + math.cos(b) * l * .5, y - .05, z + math.sin(b) * l * .5 + .02), (x + math.cos(b) * l, y - .04, z + math.sin(b) * l - .01)], .008, moss2 if random.random() < .6 else moss, [1, .8, .3], 5, 2)
    with one('item_bone_fetish', tilt=6):
        for x, a, l in ((-.10, -.42, .40), (.02, .05, .44), (.13, .48, .38)):
            d = Vector((math.sin(a), 0, math.cos(a)))
            c = Vector((x * .2, -.02 + x * .2, 0))
            loft([c - d * l * .9, c, c + d * l * .8], [.038, .026, .036], .03, BONE, 14)
            for q in (-.95, .85):
                e = c + d * l * q
                for s in (-1, 1):
                    ball(e + Vector((d.z, 0, -d.x)) * s * .032, .043, BONE)
        for k in range(6):
            rope([(-.075, -.05, -.07 + k * .028), (0, -.09, -.06 + k * .028), (.075, -.05, -.07 + k * .028)], .017, CORD)
        neck([(.05, -.07, -.06), (.12, -.08, -.20), (.10, -.08, -.34)], .014)
        rough(ball((.10, -.08, -.38), .05, STONE), .01, 9)
    tallow = mat('tallow', (.38, .30, .165), (.62, .54, .36), .42, 0, (.72, .66, .49), bump=.2, noise_size=4, clear=.2)
    with one('item_candle_stub', pitch=14):
        loft([(0, 0, -.40), (0, 0, -.33), (0, 0, -.28)], [.36, .30, .18], [.30, .25, .16], tallow, 48, lambda a, t: 1 + .14 * noise.noise(Vector((math.cos(a) * 2, math.sin(a) * 2, 5))))
        loft([(0, 0, -.32), (0, 0, .0), (.01, 0, .20), (.01, 0, .24), (.01, 0, .19)], [.175, .16, .165, .13, .02], [.17, .155, .16, .125, .02], tallow, 40, lambda a, t: 1 + .05 * noise.noise(Vector((math.cos(a) * 2, math.sin(a) * 2, t * 3))))
        for x, z0, z1 in ((-.10, .18, -.18), (.06, .19, -.02), (.13, .16, -.24), (-.03, .16, .02)):
            loft([(x, -.13, z0), (x * 1.05, -.16, (z0 + z1) / 2), (x * 1.08, -.165, z1)], [.022, .025, .036], [.02, .025, .032], tallow, 12)
        rod([(.01, 0, .18), (.015, 0, .30), (.05, 0, .37)], .014, BLACK_IRON)
    with one('item_censors_papers', tilt=-9):
        for k, a in enumerate((9, -6, 2)):
            o = plate([(-.27, .38), (0, .385), (.27, .375), (.275, 0), (.265, -.37), (0, -.38), (-.265, -.375), (-.27, 0)], PAPER, .012, .012, n=3, y=-k * .03)
            o.rotation_euler = (0, math.radians(a), 0)
        for i in range(8):
            z = .27 - i * .065
            if abs(z) < .05:
                continue
            rod([(-.20, -.095, z), (-.05, -.097, z + .006), (.19 - (i % 3) * .05, -.095, z - .004)], .009, INK, res=6)
        plate([(-.30, .035), (.30, .035), (.30, -.045), (-.30, -.045)], mat('ribbon', (.10, .012, .010), (.24, .035, .028), .7, bump=.2), .02, .01, y=-.09, sharp=True)
        rough(lathe([(.001, .05), (.075, .05), (.085, .035), (.115, .045), (.125, .02), (.12, 0)], WAX, 32, (.02, -.10, -.01), (90, 0, 0)), .012, 7)
        rod([(.02, -.155, -.06), (.02, -.155, .04)], .011, WAX)
        rod([(-.03, -.155, .005), (.07, -.155, .005)], .011, WAX)
    claw = mat('claw', (.022, .016, .011), (.12, .088, .055), .32, 0, (.32, .26, .18), bump=.25, clear=.35)
    with one('item_claw'):
        for dx, dz, s in ((.12, .05, .85), (-.10, -.02, 1.)):
            loft([(dx + .22 * s, dz * 2, dz + .34 * s), (dx + .06 * s, dz * 2, dz + .30 * s), (dx - .13 * s, dz * 2, dz + .12 * s), (dx - .19 * s, dz * 2, dz - .14 * s), (dx - .10 * s, dz * 2, dz - .36 * s)], [.105 * s, .125 * s, .10 * s, .06 * s, .008], [.08, .09, .07, .045, .008], claw, 28)
            rough(ball((dx + .20 * s, dz * 2, dz + .335 * s), .115 * s, DARK_LEATHER, (1, .8, .85)), .025, 9)
    skin = mat('skin', (.10, .055, .026), (.27, .17, .085), .8, 0, (.40, .28, .16), bump=.5, noise_size=9)
    bristle = mat('bristle', (.055, .030, .014), (.19, .115, .058), .9, bump=0, noise_size=20, grime=.3)
    furr = mat('fur', (.055, .054, .050), (.24, .235, .22), .95, bump=0, noise_size=12, grime=.35)
    beast = [(-.10, .44), (0, .40), (.10, .44), (.15, .30), (.36, .36), (.42, .24), (.26, .12), (.24, -.10), (.38, -.28), (.32, -.40), (.14, -.30), (0, -.36), (-.14, -.30), (-.32, -.40), (-.38, -.28), (-.24, -.10), (-.26, .12), (-.42, .24), (-.36, .36), (-.15, .30)]
    hide('item_coarse_hide', skin, bristle, [(-.30, .40), (0, .33), (.28, .41), (.40, .28), (.30, .02), (.42, -.24), (.28, -.40), (.03, -.31), (-.26, -.41), (-.41, -.27), (-.31, .0), (-.41, .26)], 900)
    hide('item_wolf_pelt', furr, furr, beast, 2600)
    with one('item_crossbow_bolts', tilt=0):
        for k, a in enumerate((-20, 14, -3)):
            before = set(bpy.data.objects)
            y = -k * .07
            rod([(0, y, -.42), (0, y, .24)], .021, PALE_WOOD if k != 1 else WOOD, res=10, sharp=True)
            lathe([(.03, 0), (.034, .05), (.022, .06)], IRON, 14, (0, y, .20))
            lathe([(.03, .24), (.056, .29), (.001, .46)], IRON, 4, (0, y, 0), smooth=False)
            for s in (-1, 1):
                plate([(s * .015, -.18), (s * .065, -.25), (s * .068, -.40), (s * .015, -.36)], LEATHER, .010, 0, y=y - .0, sharp=True)
            r = bpy.data.objects.new('b', None)
            col.objects.link(r)
            for o in set(bpy.data.objects) - before - {r}:
                o.parent = r
            r.rotation_euler = (0, math.radians(a), 0)
        for k in range(3):
            rope([(-.08, -.16, -.03 + k * .03), (0, -.21, -.03 + k * .03), (.08, -.16, -.03 + k * .03)], .017, CORD)
    with one('item_fang', tilt=0):
        tooth([(.13, 0, .40), (.06, 0, .22), (-.03, 0, -.02), (-.03, 0, -.24), (.04, 0, -.44)], [.085, .135, .115, .065, .006], BONE)
        rough(loft([(.15, 0, .43), (.12, 0, .36), (.07, 0, .25)], [.05, .10, .137], [.05, .09, .115], mat('root', (.10, .055, .028), (.27, .17, .09), .8, bump=.6), 24), .012, 9)
    with one('item_frayed_rope', pitch=0):
        for k in range(3):
            R = .235 + k * .035
            rope([(R * math.cos(q) * 1.08, -.05 * k + .04 * math.sin(3 * q), .04 + R * math.sin(q) * .95) for q in [TAU * i / 16 + k for i in range(17)]], .040, CORD, n=4)
        rope([(.20, -.17, -.10), (.28, -.19, -.26), (.20, -.19, -.37)], .038, CORD)
        for k in range(9):
            rod([(.20, -.19, -.36), (.13 + k * .012, -.20, -.40 - (k % 3) * .012), (.07 + k * .024, -.20, -.455 + (k % 2) * .02)], .008, CORD, res=6)
        for k in range(4):
            loft([(-.27 + .075 * math.cos(q) * 1.4, -.06 - .11 * math.sin(q), .02 + k * .045) for q in [TAU * i / 16 for i in range(17)]], .026, .026, CORD, 8, None, False, sharp=True)
    with one('item_gaolers_note', tilt=7):
        plate([(-.31, .36), (-.10, .39), (.12, .355), (.33, .37), (.30, .12), (.335, -.10), (.29, -.36), (.10, -.33), (-.08, -.385), (-.31, -.35), (-.285, -.12), (-.33, .10)], PAPER, .015, .02, (0, 0), 14, lambda s, x, z: .025 * math.sin(z * 8 + .6) + .01 * noise.noise(Vector((x * 5, z * 5, 0))), n=3)
        for r in range(4):
            for g in range(3 if r != 2 else 2):
                x, z = -.22 + g * .165, .25 - r * .155
                for k in range(4):
                    rod([(x + k * .028, -.075, z + .045), (x + k * .028 + .006, -.075, z - .045)], .0065, INK, res=6, sharp=True)
                rod([(x - .018, -.078, z - .03), (x + .10, -.078, z + .03)], .0065, INK, res=6, sharp=True)
        rod([(-.24, -.08, -.05), (.0, -.08, -.075), (.12, -.08, -.045)], .011, INK, res=6)
    with one('item_lye_cake', pitch=22, spin=26, tilt=0):
        lye = mat('lye', (.36, .33, .25), (.62, .59, .48), .6, 0, (.74, .72, .62), bump=.5, noise_size=7)
        rough(bake(box((0, 0, -.06), (.56, .38, .26), lye, .035), 5), .016, 5)
        rough(bake(box((.03, .02, .16), (.44, .32, .17), lye, .035, (0, 0, 14)), 5), .016, 5)
        for x in (-.10,):
            loft([(x, -.20, -.21), (x, -.215, -.02), (x, -.20, .07)], .020, .012, CORD, 8)
    with one('item_order_seal', tilt=-6):
        for s in (-1, 1):
            plate([(s * .02, -.10), (s * .15, -.10), (s * .22, -.44), (s * .145, -.39), (s * .07, -.46)], CLOTH, .015, .01, y=.02, sharp=True)
        rough(lathe([(.001, .075), (.19, .075), (.205, .055), (.23, .06), (.29, .085), (.325, .05), (.315, 0)], WAX, 56, (0, -.02, .10), (90, 0, 0), mod=lambda a, z: 1 + .06 * noise.noise(Vector((math.cos(a) * 2, math.sin(a) * 2, 1)))), .008, 6)
        plate([(-.035, .15), (.035, .15), (.028, .035), (.15, .035), (.15, -.035), (.028, -.035), (.035, -.15), (-.035, -.15), (-.028, -.035), (-.15, -.035), (-.15, .035), (-.028, .035)], WAX, .035, 0, sharp=True, y=0).location = (0, -.09, .10)
    with one('item_ossuary_relic', pitch=16, spin=-24):
        rough(bake(box((0, 0, -.12), (.60, .36, .32), STONE, .02), 5), .012, 5)
        rough(bake(box((0, 0, .085), (.67, .43, .09), STONE, .02), 5), .012, 5)
        o = loft([(-.31, 0, .13), (.31, 0, .13)], [.10, .10], [.20, .20], STONE, 4, smooth=False)
        for z in (-.02,):
            plate([(-.09, .09), (.09, .09), (.09, -.13), (-.09, -.13)], CLOTH, .012, .01, y=-.182, sharp=True)
        for s in (-1, 1):
            rod([(s * .19, -.19, -.22), (s * .19, -.19, -.0)], .014, STONE)
            rod([(s * .19 - .05, -.19, -.05), (s * .19 + .05, -.19, -.05)], .014, STONE)
    with one('item_scrap_leather', tilt=0):
        for m, a, pts, y in ((LEATHER, 20, [(-.34, .22), (.05, .30), (.33, .20), (.28, -.10), (-.02, -.16), (-.30, -.10)], .03), (DARK_LEATHER, -28, [(-.32, .12), (.02, .18), (.30, .10), (.33, -.14), (.05, -.10), (-.27, -.22)], -.03), (LEATHER, -5, [(-.24, -.08), (.12, -.04), (.30, -.16), (.18, -.40), (-.08, -.34), (-.30, -.38)], -.09)):
            o = plate(pts, m, .035, .02, (0, 0) if y > -.05 else (0, -.22), 14, lambda s, x, z: .03 * math.sin(x * 7 + z * 5), n=3, y=y)
            o.rotation_euler = (0, math.radians(a), 0)
        for k in range(6):
            rod([(-.20 + k * .07, -.17, -.12 - k * .004), (-.17 + k * .07, -.17, -.15 - k * .004)], .010, CORD, res=6, sharp=True)
    with one('item_tabard_scrap', tilt=8):
        ivory = mat('ivory', (.48, .41, .28), (.82, .74, .56), .92, 0, None, pattern='weave', fine_=3, bump=.35)
        thread = mat('thread', (.16, .012, .010), (.36, .035, .028), .8, bump=0)
        plate([(-.34, .34), (-.05, .39), (.30, .35), (.34, .05), (.28, -.10), (.36, -.24), (.20, -.30), (.12, -.42), (-.02, -.31), (-.15, -.40), (-.22, -.27), (-.36, -.30), (-.31, .0)], ivory, .018, .015, (0, 0), 22, lambda s, x, z: .03 * math.sin(x * 9 + z * 2) + .012 * math.sin(z * 11), n=3)
        for k in range(9):
            z = .26 - k * .055
            rod([(-.012, -.095, z), (.012, -.095, z - .038)], .014, thread, res=6, sharp=True)
        for k in range(8):
            x = -.20 + k * .055
            rod([(x, -.095, .09), (x + .036, -.095, .10)], .014, thread, res=6, sharp=True)

    # --- small symbols for the shop's tabs and numbers
    COIN = mat('coin', (.14, .095, .035), (.36, .255, .10), .40, .85, (.74, .58, .30), rust=.10, bump=.25)
    SILVER = mat('silver', (.20, .20, .19), (.44, .44, .42), .36, .9, (.80, .79, .74), bump=.25)
    with one('coins'):
        for i in range(4):
            coin(-.17 + (i % 2) * .015, 0, -.30 + i * .055, .20, COIN, 68, 0)
        for i in range(2):
            coin(.20 - i * .02, -.02, -.32 + i * .055, .19, SILVER if i else COIN, 68, 0)
        coin(-.16, 0, -.06, .20, COIN, 62, 10)
        coin(.13, -.20, .06, .235, COIN, 8, 14)
        coin(-.08, -.36, -.24, .17, SILVER, 20, -16)
    with one('souls', pitch=10):
        ghost = mat('ghost', (.10, .30, .26), (.35, .72, .62), .1, emit=.55, bump=.05, grime=.2, clear=.8, noise_size=4)
        lathe([(.001, -.40), (.17, -.38), (.26, -.24), (.25, -.05), (.13, .10), (.08, .16), (.08, .27)], ghost)
        lathe([(.001, -.05), (.10, -.05), (.115, .03), (.08, .09), (.001, .12)], BLACK_IRON, 24, (0, 0, .28))
        for i in range(5):
            a = TAU * i / 5 + .3
            rod([(math.cos(a) * .10, -math.sin(a) * .10, .26), (math.cos(a) * .27, -math.sin(a) * .27, -.05), (math.cos(a) * .27, -math.sin(a) * .27, -.26), (math.cos(a) * .08, -math.sin(a) * .08, -.43)], .018, BLACK_IRON)
    with one('attack', tilt=45):
        plate([(-.055, -.10), (-.06, .30), (0, .46), (.06, .30), (.055, -.10)], STEEL, .03, 0, (0, .1), 8, lambda s, x, z: .03 * (1 - min(1, abs(x) / .06)), sharp=True)
        loft([(-.17, 0, -.10), (0, 0, -.12), (.17, 0, -.10)], [.035, .045, .035], .04, IRON, 14)
        grip(0, -.36, -.13, .042, LEATHER, 5)
        ball((0, 0, -.40), .06, IRON)
    with one('defense', spin=-8):
        pts = [(0, .42), (-.22, .41), (-.35, .38), (-.35, .10), (-.26, -.18), (0, -.42), (.26, -.18), (.35, .10), (.35, .38), (.22, .41)]
        rough(plate(pts, STEEL, .04, .10, (0, .06), 18, lambda s, x, z: .04 * (1 - min(1, abs(x) / .35))), .006, 5)
        outline_rim(pts, .030, IRON, -.03)
        ball((0, -.17, .08), .08, IRON, (1, .7, 1))
    with one('blade'):
        for s in (-1, 1):
            before = set(bpy.data.objects)
            y = .08 * s
            plate([(-.050, -.18), (-.055, .34), (0, .52), (.055, .34), (.050, -.18)], STEEL, .025, 0, (0, .1), 8, lambda q, x, z: .025 * (1 - min(1, abs(x) / .055)), sharp=True, y=y)
            loft([(-.14, y, -.18), (0, y, -.20), (.14, y, -.18)], [.028, .038, .028], .035, IRON, 12)
            grip(0, -.40, -.21, .036, LEATHER, 5, y)
            ball((0, y, -.44), .05, IRON)
            r = bpy.data.objects.new('b', None)
            col.objects.link(r)
            for o in set(bpy.data.objects) - before - {r}:
                o.parent = r
            r.rotation_euler = (0, s * math.radians(38), 0)


if __name__ == '__main__':
    run(make)
