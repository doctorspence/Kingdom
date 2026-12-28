"""Weapons, staves, bows and shields.  blender -b -P weapons.py -- sheet.png [samples] [percent]"""
import os, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from kit import *


def blade(z0, z1, w, m, tip=.35, fuller=.6, t=.05, taper=.75, nick=.004, chips=(), square=False, leaf=0., base=1.):
    """A double-edged blade from z0 up to z1. chips: [(height 0..1, side, depth)]"""
    n, L_ = 90, z1 - z0
    v, f = [], []
    for i in range(n + 1):
        u = i / n
        z = z0 + L_ * u
        k = 1 - (1 - taper) * u + leaf * math.sin(math.pi * min(u * 1.15, 1)) ** 2
        k *= min(1., base + u * 5)
        left = max(0., z1 - z) / tip
        if square:
            k *= min(1, .82 + left * 2) if left < .1 else 1
        elif left < 1:
            k *= max(0., math.sin(left * math.pi / 2)) ** .8
        k = max(k, .012)
        e = [1., 1.]
        for s in (0, 1):
            e[s] += (noise.noise(Vector((z * 9, s * 7 + w * 40, 0))) * nick / w * 3)
            for h, side, d in chips:
                if side == s:
                    e[s] -= d * max(0, 1 - abs(u - h) / .022)
        full = 0 < fuller and u < fuller
        fd = .55 * min(1, (fuller - u) * 12) if full else 0
        for x, y in ((-w * k * e[0], 0), (-w * k * .52, -t * k), (-w * .17 * min(k * 1.5, 1), -t * k * (1 - .1)), (0, -t * k * (1.05 - fd)), (w * .17 * min(k * 1.5, 1), -t * k * (1 - .1)), (w * k * .52, -t * k), (w * k * e[1], 0), (0, t * k)):
            v.append((x, y, z))
    for i in range(n):
        for j in range(8):
            a, b = i * 8 + j, i * 8 + (j + 1) % 8
            f.append((a, b, b + 8, a + 8))
    f.append(tuple(range(8)))
    f.append(tuple(range(n * 8, n * 8 + 8)))
    return fix(mesh(v, f, m, False))


def guard(z, w, m, bend=0., r=.045, ends='ball', drop=0.):
    P = [(-w, 0, z + bend), (-w * .5, 0, z + bend * .25), (0, 0, z), (w * .5, 0, z + bend * .25), (w, 0, z + bend)]
    loft(P, [r * 1.15, r * .8, r * 1.25, r * .8, r * 1.15], [r * 1.1, r * .85, r * 1.5, r * .85, r * 1.1], m, 16)
    if ends == 'ball':
        for s in (-1, 1):
            ball((s * w, 0, z + bend), r * 1.45, m)
    box((0, 0, z), (r * 3.6, r * 3.4, r * 2.2), m, .015)


def pommel(z, r, m, kind='wheel'):
    if kind == 'wheel':
        lathe([(.001, -.5 * r), (r * .7, -.5 * r), (r, -.25 * r), (r, .25 * r), (r * .7, .5 * r), (.001, .5 * r)], m, 32, (0, 0, z), (90, 0, 0))
        ball((0, -.45 * r, z), r * .42, m, (1, .5, 1))
    elif kind == 'nut':
        lathe([(.001, -r), (r * .5, -.95 * r), (r, -.2 * r), (r * .85, .4 * r), (r * .45, .9 * r)], m, 8, (0, 0, z), smooth=False)
    else:
        ball((0, 0, z), r, m)
        lathe([(r * .5, 0), (r * .62, r * .1), (r * .5, r * .2)], m, 20, (0, 0, z + r * .8))


def sword(name, h, m, w=.125, hilt=.62, fit=None, g=.36, bend=0., kind='wheel', leather=None, **k):
    H = h / 2 - .10
    fit = fit or m
    with item(name, 1, h, tilt=k.pop('tilt', 0), spin=k.pop('spin', 0)):
        z = -H + hilt
        blade(z, H, w, m, **k)
        guard(z, g, fit, bend)
        grip(0, -H + .14, z - .04, .052, leather, turns=round(hilt * 16))
        pommel(-H + .08, .095, fit, kind)


def haft(z0, z1, r, m, wob=.01):
    P = [(noise.noise(Vector((z0 + i * .7, r * 90, 3))) * wob * 2, 0, z0 + (z1 - z0) * i / 6) for i in range(7)]
    return loft(P, [r * 1.12, r * .95, r, r * .92, r], r * .9, m, 20, lambda a, t: 1 + .05 * math.sin(a * 3 + t * 9))


def bands(zs, r, m, h=.05):
    for z in zs:
        lathe([(r * .8, -h), (r * 1.1, -h), (r * 1.16, -h * .7), (r * 1.16, h * .7), (r * 1.1, h), (r * .8, h)], m, 28, (0, 0, z))


def spiked(name, m, wood):
    with item(name, 1, 3):
        haft(-1.38, .98, .068, wood)
        grip(0, -1.32, -.66, .078, None, 9)
        ball((0, 0, -1.38), .085, m)
        bands([-.62, .62], .072, m, .03)
        lathe([(.06, -.28), (.10, -.26), (.085, -.12), (.13, .0), (.12, .05)], m, 24, (0, 0, .86))
        rough(ball((0, 0, 1.06), .235, m), .018, 5)
        for lat, cnt, off in ((0, 8, 0), (.72, 6, .4), (-.72, 6, .4), (1.571, 1, 0)):
            for i in range(cnt):
                a = off + TAU * i / cnt
                d = Vector((math.cos(a) * math.cos(lat), -math.sin(a) * math.cos(lat), math.sin(lat)))
                p = Vector((0, 0, 1.06)) + d * .19
                q = p + d * .185
                rod([p, p + d * .06, q], .058, m, (1, .74, .05), 4, sharp=True)


def shield_heater(name, w, h, face, rim, dome=.18, emblem=None, scale=1.):
    with item(name, w, h, tilt=0, spin=-9, pitch=4):
        a, b = w / 2 - .14, h / 2 - .12
        pts = [(-a, b), (-a * .5, b + .02), (0, b + .035), (a * .5, b + .02), (a, b), (a * 1.0, b * .45), (a * .93, 0), (a * .68, -b * .48), (a * .33, -b * .82), (0, -b), (-a * .33, -b * .82), (-a * .68, -b * .48), (-a * .93, 0), (-a, b * .45)]
        ridge = lambda s, x, z: .06 * (1 - min(abs(x) / a, 1))
        rough(plate(pts, face, .05, dome, (0, b * .15), prof=ridge, rings=22), .010, 4)
        outline_rim(pts[2:] + pts[:2], .048, rim, -.05)
        for i, (x, z) in enumerate(path([*pts, pts[0]], 2)[:-1:2] and [(p.x, p.z) for p in path([*pts, pts[0]], 1)[:-1]]):
            rivet(x * .93, -.105, z * .93 + .01, .026, rim)
        if emblem:
            emblem(a, b, dome)


def bow(name, wood, metal, fancy=0):
    with item(name, 2, 3, tilt=9):
        P = [(.44, 0, 1.33), (.30, 0, 1.26), (.18, 0, 1.02), (-.16, 0, .60), (-.36, 0, .22), (-.38, 0, 0), (-.36, 0, -.22), (-.16, 0, -.60), (.18, 0, -1.02), (.30, 0, -1.26), (.44, 0, -1.33)]
        loft(P, [.018, .036, .052, .062, .062, .058, .062, .062, .052, .036, .018], [.03, .045, .055, .06, .066, .066, .066, .06, .055, .045, .03], wood, 18, n=12)
        rod([(.33, 0, 1.27), (.33, 0, 0), (.33, 0, -1.27)], .0105, CORD, res=8)
        grip(-.38, -.20, .20, .078, DARK_LEATHER, 8)
        for s in (-1, 1):
            for q, z in ((.262, 1.17), (-.235, .50)):
                o = lathe([(.03, -.08), (.062, -.08), (.069, -.05), (.069, .05), (.062, .08), (.03, .08)], metal or CORD, 20, (q, 0, s * z), (0, s * 38 if z < 1 else s * 28, 0))
            if metal:
                ball((.445, 0, s * 1.33), .036, metal)
                if fancy:
                    for k in range(3):
                        o = lathe([(.05, -.018), (.071, -.018), (.071, .018), (.05, .018)], metal, 20, (-.05 + k * .075, 0, s * (.755 + k * .095)), (0, s * 38, 0))


def make():
    # --- swords
    sword('item_bronze_sword', 3, BRONZE, leaf=.35, taper=.8, w=.115, g=.29, kind='ball')
    sword('item_iron_sword', 3, IRON, w=.125, g=.34, kind='nut', fuller=.7)
    sword('item_steel_sword', 3, STEEL, w=.12, g=.37, bend=.07, fuller=.62, taper=.6)
    sword('item_rusty_sword', 3, RUSTY, w=.13, g=.33, kind='ball', leather=DARK_LEATHER, nick=.022, chips=((.22, 1, .5), (.48, 0, .45), (.55, 1, .35), (.78, 1, .6), (.70, 0, .3)))
    for m, n in ((BRONZE, 'bronze'), (IRON, 'iron'), (STEEL, 'steel')):
        sword('item_%s_2h_sword' % n, 4, m, w=.145, hilt=1.02, g=.42, bend={'bronze': 0, 'iron': -.04, 'steel': .12}[n], kind={'bronze': 'ball', 'iron': 'nut', 'steel': 'wheel'}[n], tip=.45, fuller=.5, taper=.7, t=.06)
        sword('item_%s_dagger' % n, 2, m, w=.115, hilt=.58, g=.25, bend={'bronze': 0, 'iron': 0, 'steel': .05}[n], kind={'bronze': 'ball', 'iron': 'nut', 'steel': 'wheel'}[n], tip=.75, fuller=0, taper=.72)
    sword('item_executioners_greatsword', 4, STEEL, w=.185, hilt=1.0, fit=BLACK_IRON, g=.36, kind='nut', leather=DARK_LEATHER, square=True, tip=.12, fuller=.42, taper=.96, t=.05, chips=((.62, 1, .12), (.8, 0, .1)))
    # --- maces
    spiked('item_bronze_mace', BRONZE, WOOD)
    spiked('item_iron_mace', IRON, WOOD)
    spiked('item_steel_mace', STEEL, DARK_WOOD)
    with item('item_flanged_mace', 1, 3, spin=12):
        haft(-1.38, 1.0, .060, IRON, 0)
        grip(0, -1.32, -.62, .078, DARK_LEATHER, 10)
        pommel(-1.36, .085, IRON, 'nut')
        bands([-.57, .42], .07, IRON, .035)
        for i in range(7):
            o = plate([(.03, .50), (.13, .56), (.29, .80), (.30, .92), (.21, 1.10), (.10, 1.24), (.03, 1.26)], STEEL, .02, .012, (.12, .9), 5, n=3, y=.012)
            o.rotation_euler = (0, 0, TAU * i / 7 + .2)
        lathe([(.06, 0), (.09, .02), (.075, .08), (.05, .13), (.001, .2)], IRON, 20, (0, 0, 1.22))
    # --- axes and picks
    with item('item_woodcutters_axe', 1, 3):
        loft([(.13, 0, -1.40), (.16, 0, -1.15), (.12, 0, -.6), (.13, 0, .2), (.13, 0, 1.36)], [.095, .075, .062, .058, .062], [.075, .06, .05, .05, .055], PALE_WOOD, 20)
        edge = lambda s, x, z: -.075 * max(0, min(1, (-.02 - x) / .42))
        plate([(.24, .82), (.24, 1.17), (.0, 1.15), (-.20, 1.24), (-.40, 1.33), (-.455, 1.05), (-.43, .72), (-.36, .46), (-.21, .66), (-.02, .80)], IRON, .095, 0, (0, .98), 16, edge, n=5)
        plate([(-.36, 1.30), (-.40, 1.33), (-.455, 1.05), (-.43, .72), (-.36, .46), (-.335, .62), (-.385, .90), (-.40, 1.1)], STEEL, .022, 0, (-.405, .92), 5, y=.0, n=4)
        box((.29, 0, .995), (.12, .17, .30), IRON, .02, chip=.008)
        rivet(.13, -.10, 1.0, .03, IRON)
    with item('item_executioners_axe', 1, 4):
        haft(-1.88, 1.78, .055, PALE_WOOD)
        edge = lambda s, x, z: -.07 * max(0, min(1, (x - .06) / .36))
        crescent = [(-.09, .72), (-.09, 1.28), (.06, 1.30), (.20, 1.46), (.27, 1.78), (.40, 1.52), (.455, 1.1), (.44, .74), (.36, .42), (.20, .18), (.21, .46), (.10, .70)]
        plate(crescent, STEEL, .085, 0, (.16, 1.0), 18, edge, n=5)
        bands([.66, 1.36], .066, BLACK_IRON, .035)
        for z in (.84, 1.16):
            rivet(-.0, -.095, z, .028, BLACK_IRON)
        grip(0, -1.70, -.86, .068, DARK_LEATHER, 13)
        bands([-1.83], .066, BLACK_IRON, .05)
    for name, m, wood in (('item_harls_pick', BLACK_IRON, WOOD), ('item_steel_pickaxe', STEEL, PALE_WOOD)):
        harl = 'harl' in name
        with item(name, 1, 3, spin=0):
            haft(-1.40, 1.26, .062, wood)
            grip(0, -1.34, -.66, .076, DARK_LEATHER, 9)
            P = [(-.455, 0, .72), (-.34, 0, .97), (-.17, 0, 1.10), (0, 0, 1.13), (.17, 0, 1.10), (.34, 0, .97), (.455, 0, .72)]
            q = loft(P, [.012, .05, .078, .10, .078, .05, .012], [.012, .05, .07, .09, .07, .05, .03], m, 6, smooth=not harl, n=6)
            if harl:
                rough(q, .035, 7)
                for z in (.72, .77, .82):
                    rope([(-.068, -.05, z), (.0, -.075, z + .012), (.068, -.05, z + .02)], .018, CORD)
            box((0, 0, 1.12), (.20, .22, .22), m, .025, chip=.012)
            bands([.93], .07, m if not harl else BRASS, .035)
    with item('item_boar_spear', 1, 4):
        haft(-1.9, .86, .052, WOOD)
        blade(1.02, 1.9, .155, STEEL, tip=.62, fuller=0, leaf=.35, taper=.8, t=.06, base=.3)
        lathe([(.062, 0), (.075, .02), (.06, .08), (.05, .32), (.035, .40)], IRON, 24, (0, 0, .70))
        loft([(-.30, 0, .93), (-.15, 0, .87), (0, 0, .88), (.15, 0, .87), (.30, 0, .93)], [.018, .036, .05, .036, .018], [.018, .034, .05, .034, .018], IRON, 14)
        for k in range(3):
            rope([(-.055, -.045, .46 + k * .06), (.055, -.045, .49 + k * .06)], .017, CORD)
        grip(0, -.52, .02, .063, None, 9)
        lathe([(.001, 0), (.03, .02), (.058, .16), (.05, .18)], IRON, 20, (0, 0, -1.93))
    with item('item_odo_gatebar', 1, 4):
        rough(bake(box((0, 0, .15), (.25, .20, 3.25), DARK_WOOD, .03), 5), .022, 3)
        for z in (1.62, 1.14, .55, -.05, -.55):
            rough(bake(box((0, 0, z), (.31, .26, .15), BLACK_IRON, .02), 3), .010, 6)
            for s in (-1, 1):
                rivet(s * .095, -.135, z, .030, IRON)
        for s in (-1, 1):
            loft([(s * .10, 0, 1.70), (s * .19, 0, 1.80), (s * .13, 0, 1.92)], [.05, .045, .008], [.05, .045, .008], BLACK_IRON, 8)
        grip(0, -1.40, -.70, .15, DARK_LEATHER, 8)
        o = lathe([(.10 + .028 * math.cos(q), .028 * math.sin(q)) for q in [TAU * i / 12 for i in range(13)]], IRON, 28, (0, -.02, -1.72), (90, 0, 0))
        rough(bake(box((0, 0, -1.52), (.29, .24, .16), BLACK_IRON, .02), 3), .010, 6)
    # --- staves
    with item('item_wooden_staff', 1, 4):
        loft([(.02, 0, -1.9), (-.03, 0, -1), (.03, 0, 0), (-.02, 0, 1), (.02, 0, 1.72)], [.052, .05, .056, .054, .062], .05, PALE_WOOD, 20, lambda a, t: 1 + .1 * noise.noise(Vector((math.cos(a), math.sin(a), t * 14))))
        ball((.02, 0, 1.78), .105, PALE_WOOD, lump=.03)
        bands([-1.82], .058, IRON, .06)
        grip(0, .1, .62, .064, None, 8)
    with item('item_knotted_staff', 1, 4):
        kn = lambda a, t: 1 + .28 * max(0, noise.noise(Vector((math.cos(a) * 1.3, math.sin(a) * 1.3, t * 11)))) + .1 * math.sin(a * 3 + t * 40)
        loft([(.05, 0, -1.9), (-.07, 0, -1.2), (.06, 0, -.5), (-.05, 0, .2), (.07, 0, .8), (-.02, 0, 1.22)], [.05, .058, .066, .062, .072, .08], [.05, .058, .066, .062, .072, .08], WOOD, 24, kn)
        loft([(-.02, 0, 1.15), (-.20, 0, 1.36), (-.18, 0, 1.68), (.04, 0, 1.82), (.21, 0, 1.68), (.18, 0, 1.46), (.04, 0, 1.42)], [.08, .07, .062, .058, .05, .04, .018], [.08, .07, .062, .058, .05, .04, .018], WOOD, 20, kn)
        loft([(.05, 0, .72), (.17, 0, .86), (.21, 0, 1.0)], [.05, .03, .01], [.05, .03, .01], WOOD, 12)
        for k in range(5):
            rope([(-.075, -.05, -.28 + k * .05), (.07, -.055, -.25 + k * .05)], .017, CORD)
    crystal = mat('crystal', (.07, .025, .13), (.30, .15, .46), .12, 0, (.72, .55, .85), emit=.25, bump=.05, grime=.2, clear=.5)
    with item('item_mystic_staff', 1, 4):
        loft([(.02, 0, -1.9), (-.02, 0, -.6), (.02, 0, .5), (0, 0, 1.18)], [.05, .05, .054, .062], .05, DARK_WOOD, 20, lambda a, t: 1 + .06 * math.sin(a * 2 + t * 30))
        bands([1.12, -1.82], .064, BRASS, .05)
        for s, yy in ((-1, 0), (1, 0), (-.35, -.13), (.35, .13)):
            loft([(s * .04, yy * .3, 1.14), (s * .19, yy, 1.30), (s * .20, yy, 1.54), (s * .09, yy * .6, 1.72)], [.036, .032, .025, .008], [.036, .032, .025, .008], DARK_WOOD if abs(s) < 1 else BRASS, 12)
        lathe([(.001, -.24), (.10, -.06), (.125, .06), (.001, .33)], crystal, 6, (0, 0, 1.46), (0, 0, 15), smooth=False)
        grip(0, .0, .56, .064, DARK_LEATHER, 9)
    flame = mat('flame', (1., .33, .05), (1., .62, .20), emit=2.6, grime=0)
    with item('item_lantern_staff', 1, 4):
        haft(-1.9, 1.50, .05, DARK_WOOD, .02)
        ball((-.0, 0, 1.55), .085, WOOD, lump=.02)
        rod([(0, 0, 1.55), (.06, 0, 1.78), (.20, 0, 1.80), (.27, 0, 1.66)], .025, BLACK_IRON)
        lathe([(.001, 0), (.05, -.02), (.135, -.12), (.135, -.145), (.05, -.145)], BLACK_IRON, 6, (.27, 0, 1.64), smooth=False)
        lathe([(.115, 0), (.135, 0), (.135, -.05), (.115, -.05)], BLACK_IRON, 6, (.27, 0, 1.17), smooth=False)
        lathe([(.095, -.36), (.105, -.18), (.095, -.0)], mat('pane', (.5, .17, .03), (.95, .42, .11), .3, emit=1.0, grime=.2), 6, (.27, 0, 1.50), smooth=False)
        for i in range(6):
            a = TAU * i / 6
            rod([(.27 + math.cos(a) * .115, math.sin(a) * .115, 1.13), (.27 + math.cos(a) * .115, math.sin(a) * .115, 1.52)], .013, BLACK_IRON, res=8, sharp=True)
        ball((.27, -.11, 1.29), .04, flame, (1, .4, 2.1))
        grip(0, -.1, .5, .063, DARK_LEATHER, 9)
        bands([-1.82], .055, IRON, .06)
    # --- bows
    bow('item_hunting_bow', PALE_WOOD, None)
    bow('item_bronze_bow', WOOD, BRONZE)
    bow('item_iron_bow', DARK_WOOD, IRON, 1)
    bow('item_steel_bow', WOOD, STEEL, 1)
    # --- shields
    ox = mat('oxblood', (.075, .014, .010), (.19, .040, .026), .68, 0, (.30, .12, .07), bump=.4, scratch=.35)
    planks = mat('planks', (.055, .030, .014), (.18, .105, .05), .75, 0, (.32, .21, .11), grain=(5, 5, .7), bump=.7)
    shield_heater('item_bronze_shield', 2, 3, planks, BRONZE, emblem=lambda a, b, d: boss(0, .35, .27, BRONZE, d))
    shield_heater('item_steel_shield', 2, 3, STEEL, IRON, emblem=lambda a, b, d: boss(0, .35, .22, STEEL, d))
    shield_heater('item_iron_shield', 2, 2, IRON, BLACK_IRON, .16, emblem=lambda a, b, d: boss(0, .2, .17, IRON, d))

    with item('item_kite_shield', 2, 3, spin=-9, pitch=4):
        a, b = .84, 1.38
        pts = [(0, b), (-a * .5, b * .95), (-a * .9, b * .72), (-a, b * .38), (-a * .86, -.05), (-a * .55, -b * .5), (-a * .2, -b * .88), (0, -b), (a * .2, -b * .88), (a * .55, -b * .5), (a * .86, -.05), (a, b * .38), (a * .9, b * .72), (a * .5, b * .95)]
        rough(plate(pts, ox, .05, .20, (0, .3), 22, lambda s, x, z: .06 * (1 - min(abs(x) / a, 1))), .010, 4)
        outline_rim(pts, .048, IRON, -.05)
        for p in path([*pts, pts[0]], 1)[:-1]:
            rivet(p.x * .93, -.11, p.z * .93 + .02, .026, IRON)
        boss(0, .08, .17, IRON, .2)
    with item('item_round_shield', 2, 2, spin=-10, pitch=5):
        for i in range(7):
            x0, x1 = -.86 + i * .246, -.86 + (i + 1) * .246 - .012
            pts = []
            for x, up in ((x0, 1), ((x0 + x1) / 2, 1), (x1, 1), (x1, -1), ((x0 + x1) / 2, -1), (x0, -1)):
                pts.append((x, up * math.sqrt(max(.86 ** 2 - x * x, .02))))
            plate(pts, planks, .06 + random.random() * .015, .0, None, 6, lambda s, x, z: .14 * (1 - (x * x + z * z) / .75), sharp=True)
        ring = [(math.cos(TAU * i / 16) * .87, math.sin(TAU * i / 16) * .87) for i in range(16)]
        outline_rim(ring, .055, DARK_LEATHER, -.04)
        for i in range(20):
            a = TAU * i / 20
            rivet(math.cos(a) * .86, -.10, math.sin(a) * .86, .022, IRON)
        boss(0, 0, .25, IRON, .16)
    with item('item_iron_buckler', 2, 2, spin=-10, pitch=6, scale=.86):
        ring = [(math.cos(TAU * i / 16) * .84, math.sin(TAU * i / 16) * .84) for i in range(16)]
        rough(plate(ring, IRON, .04, .16, (0, 0), 24, lambda s, x, z: .035 * math.exp(-((s - .62) / .05) ** 2)), .016, 4)
        outline_rim(ring, .05, IRON, -.04)
        for i in range(8):
            a = TAU * i / 8 + .2
            rivet(math.cos(a) * .72, -.115, math.sin(a) * .72, .032, STEEL)
        boss(0, 0, .30, IRON, .16)


def boss(x, z, r, m, d):
    o = lathe([(r * 1.32, 0), (r * 1.30, .025), (r * 1.02, .035), (r * .95, .08), (r * .72, .17), (r * .38, .225), (.001, .24)], m, 40, (x, -.075 - d * .93, z), (90, 0, 0))
    for i in range(6):
        a = TAU * i / 6 + .5
        rivet(x + math.cos(a) * r * 1.17, -.115 - d * .93, z + math.sin(a) * r * 1.17, r * .09, m)


if __name__ == '__main__':
    run(make)
