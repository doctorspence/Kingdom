"""Renders the shop screen's backdrop (frame, cell grid, merchant's alcove) with Blender.
See README.md in this folder. Every position is in screen pixels of a 1920 x 1080 picture,
and must match the constants at the top of game/ui/shop_panel.gd.

  blender -b -P build_shop_art.py -- <glb folder> <out.png> [samples] [percent] [scales]
"""
import bpy, math, random, sys, os
from mathutils import Vector, Matrix

args = sys.argv[sys.argv.index('--') + 1:]
GLB, OUT = args[0], args[1]
SAMPLES = int(args[2]) if len(args) > 2 else 48
PERCENT = int(args[3]) if len(args) > 3 else 100
ONLY_SCALES = len(args) > 4 and args[4] == 'scales'
TEX = os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', '..', 'assets', 'textures_painted')
random.seed(7)

# --- the layout, in pixels (keep in step with shop_panel.gd)
GRID = (68, 296, 9, 7, 96)          # left, top, columns, rows, cell
TABS = [290, 430, 570, 710]         # tab centres
FOOT = (68, 990, 932, 1062)
AX, AZ_PX = 1465, 400               # the arch: centre
R_IN, R_OUT = 3.15, 3.9

bpy.ops.wm.read_factory_settings(use_empty=True)
sc = bpy.context.scene
col = sc.collection


def X(px): return (px - 960) / 100.0
def Z(py): return (540 - py) / 100.0


# --- materials --------------------------------------------------------------------
def mat(name, c1, c2, rough=.8, metal=0., tex=None, scale=.35, bump=.35, noise=2.5, emit=None, wear=None, vary=.22):
    m = bpy.data.materials.new(name)
    m.use_nodes = True
    nt = m.node_tree
    N, L = nt.nodes, nt.links
    b = N['Principled BSDF']
    b.inputs['Roughness'].default_value = rough
    b.inputs['Metallic'].default_value = metal
    geo = N.new('ShaderNodeNewGeometry')
    n = N.new('ShaderNodeTexNoise')
    n.inputs['Scale'].default_value = noise
    n.inputs['Detail'].default_value = 7
    n.inputs['Roughness'].default_value = .62
    L.new(geo.outputs['Position'], n.inputs['Vector'])
    r = N.new('ShaderNodeValToRGB')
    r.color_ramp.elements[0].position, r.color_ramp.elements[1].position = .32, .7
    r.color_ramp.elements[0].color = (*c1, 1)
    r.color_ramp.elements[1].color = (*c2, 1)
    L.new(n.outputs['Fac'], r.inputs['Fac'])
    out = r.outputs['Color']
    height = n.outputs['Fac']
    if tex:
        mp = N.new('ShaderNodeMapping')
        mp.inputs['Scale'].default_value = (scale,) * 3
        L.new(geo.outputs['Position'], mp.inputs['Vector'])
        t = N.new('ShaderNodeTexImage')
        t.image = bpy.data.images.load(os.path.join(TEX, tex, 'color.png'), check_existing=True)
        t.projection, t.projection_blend = 'BOX', .3
        L.new(mp.outputs['Vector'], t.inputs['Vector'])
        bw = N.new('ShaderNodeRGBToBW')
        L.new(t.outputs['Color'], bw.inputs['Color'])
        k = N.new('ShaderNodeMapRange')
        k.inputs['From Min'].default_value, k.inputs['From Max'].default_value = .05, .5
        k.inputs['To Min'].default_value, k.inputs['To Max'].default_value = .45, 1.5
        L.new(bw.outputs['Val'], k.inputs['Value'])
        v = N.new('ShaderNodeVectorMath')
        v.operation = 'SCALE'
        L.new(out, v.inputs[0])
        L.new(k.outputs['Result'], v.inputs['Scale'])
        out = v.outputs['Vector']
        height = bw.outputs['Val']
    # each stone, plank or jar a little lighter or darker than the next
    oi = N.new('ShaderNodeObjectInfo')
    k2 = N.new('ShaderNodeMapRange')
    k2.inputs['To Min'].default_value, k2.inputs['To Max'].default_value = 1 - vary, 1 + vary
    L.new(oi.outputs['Random'], k2.inputs['Value'])
    v2 = N.new('ShaderNodeVectorMath')
    v2.operation = 'SCALE'
    L.new(out, v2.inputs[0])
    L.new(k2.outputs['Result'], v2.inputs['Scale'])
    out = v2.outputs['Vector']
    if wear:  # bright worn edges, like brushed-on highlights
        pt = N.new('ShaderNodeValToRGB')
        pt.color_ramp.elements[0].position, pt.color_ramp.elements[1].position = .5, .62
        L.new(geo.outputs['Pointiness'], pt.inputs['Fac'])
        mx = N.new('ShaderNodeMix')
        mx.data_type = 'RGBA'
        L.new(pt.outputs['Color'], mx.inputs['Factor'])
        L.new(out, mx.inputs['A'])
        mx.inputs['B'].default_value = (*wear, 1)
        out = mx.outputs['Result']
    L.new(out, b.inputs['Base Color'])
    bm = N.new('ShaderNodeBump')
    bm.inputs['Strength'].default_value = bump
    bm.inputs['Distance'].default_value = .05
    L.new(height, bm.inputs['Height'])
    L.new(bm.outputs['Normal'], b.inputs['Normal'])
    if emit:
        b.inputs['Emission Color'].default_value = (*emit[:3], 1)
        b.inputs['Emission Strength'].default_value = emit[3]
    return m


STONE = mat('stone', (.16, .13, .085), (.27, .225, .145), .9, tex='cliff', scale=.22, wear=(.40, .335, .22))
STONE_RED = mat('stone_red', (.075, .036, .020), (.14, .070, .038), .85, tex='cliff', scale=.3, wear=(.24, .135, .08))
BRICK = mat('brick', (.075, .075, .052), (.17, .162, .112), .92, tex='cliff', scale=.3, wear=(.25, .235, .165))
MORTAR = mat('mortar', (.04, .038, .026), (.075, .07, .048), 1.)
WALL = mat('wall', (.018, .024, .015), (.055, .062, .036), .95, tex='plaster', scale=.16, noise=.7, bump=.5, vary=0.)
LEATHER = mat('leather', (.050, .026, .011), (.115, .060, .024), .7, tex='plaster', scale=.3, noise=1.3, bump=.4)
CELL = mat('cell', (.052, .035, .017), (.105, .072, .036), .9, tex='plaster', scale=.35, noise=1.6, bump=.35)
BRONZE = mat('bronze', (.075, .056, .028), (.24, .185, .095), .48, .55, noise=5, bump=.5, wear=(.62, .52, .30))
GRIDBAR = mat('gridbar', (.055, .042, .021), (.15, .115, .060), .75, .1, noise=8, bump=.6, wear=(.30, .24, .13))
WOOD = mat('wood', (.055, .032, .015), (.15, .090, .044), .75, tex='wood', scale=.45, wear=(.32, .21, .11))
CLAY = mat('clay', (.12, .10, .065), (.30, .25, .16), .45, noise=2, wear=(.5, .43, .3))
PEWTER = mat('pewter', (.085, .080, .058), (.20, .19, .145), .50, .6, noise=4, bump=.6, wear=(.50, .47, .36))
IRON = mat('iron', (.05, .048, .04), (.15, .14, .115), .5, .7, noise=5, wear=(.42, .4, .32))
GLASS_G = mat('glass_green', (.022, .036, .024), (.055, .080, .050), .15, noise=1.5)
GLASS_B = mat('glass_brown', (.05, .028, .012), (.13, .075, .03), .15, noise=1.5)
FLAME = mat('flame', (1, .5, .15), (1, .6, .2), emit=(1., .50, .16, 14.))
GLOWPANE = mat('pane', (.4, .16, .04), (.6, .25, .07), .3, emit=(1., .42, .11, 2.2))


# --- shapes -----------------------------------------------------------------------
def add(me, m, name='o', smooth=False):
    o = bpy.data.objects.new(name, me)
    col.objects.link(o)
    if m:
        me.materials.append(m)
    if smooth:
        for p in me.polygons:
            p.use_smooth = True
    return o


def bevel(o, w, seg=2):
    b = o.modifiers.new('b', 'BEVEL')
    b.width, b.segments = w, seg
    b.limit_method = 'ANGLE'
    return o


def box(c, s, m, bev=.02, rot=None):
    v = [Vector((x * s[0] / 2, y * s[1] / 2, z * s[2] / 2)) for x in (-1, 1) for y in (-1, 1) for z in (-1, 1)]
    f = [(0, 1, 3, 2), (4, 6, 7, 5), (0, 4, 5, 1), (2, 3, 7, 6), (0, 2, 6, 4), (1, 5, 7, 3)]
    me = bpy.data.meshes.new('box')
    me.from_pydata(v, [], f)
    o = add(me, m)
    o.location = c
    if rot:
        o.rotation_euler = rot
    return bevel(o, bev) if bev else o


def lathe(profile, c, m, seg=48, scale=1., half=False):
    """profile: [(radius, height)], bottom to top."""
    v, f = [], []
    for r, h in profile:
        for i in range(seg):
            a = (math.pi * i / (seg - 1)) if half else math.tau * i / seg
            v.append((r * scale * math.cos(a), r * scale * math.sin(a), h * scale))
    for j in range(len(profile) - 1):
        for i in range(seg - 1 if half else seg):
            k = (i + 1) % seg
            f.append((j * seg + i, j * seg + k, (j + 1) * seg + k, (j + 1) * seg + i))
    me = bpy.data.meshes.new('lathe')
    me.from_pydata(v, [], f)
    o = add(me, m, smooth=True)
    o.location = c
    return o


def tube(pts, r, m, taper=None, closed=False, res=4):
    """A round bar through the points. taper(t) scales its thickness along the way."""
    cu = bpy.data.curves.new('tube', 'CURVE')
    cu.dimensions = '3D'
    cu.bevel_depth, cu.bevel_resolution = r, res
    cu.use_fill_caps = True
    sp = cu.splines.new('POLY')
    sp.points.add(len(pts) - 1)
    for i, p in enumerate(pts):
        sp.points[i].co = (*p, 1)
        sp.points[i].radius = taper(i / max(len(pts) - 1, 1)) if taper else 1.
    sp.use_cyclic_u = closed
    sp.use_smooth = True
    o = bpy.data.objects.new('tube', cu)
    cu.materials.append(m)
    col.objects.link(o)
    return o


def ball(c, r, m, sq=(1, 1, 1)):
    n = 14
    o = lathe([(max(math.sin(math.pi * i / n), .001) * r, -math.cos(math.pi * i / n) * r) for i in range(n + 1)], c, m, 24)
    o.scale = sq
    return o


def smooth_path(P, n=10):
    """Catmull-Rom through the points."""
    P = [Vector(p) for p in P]
    Q = [P[0] * 2 - P[1]] + P + [P[-1] * 2 - P[-2]]
    out = []
    for i in range(1, len(Q) - 2):
        a, b, c, d = Q[i - 1], Q[i], Q[i + 1], Q[i + 2]
        for k in range(n):
            t = k / n
            out.append(.5 * (2 * b + (c - a) * t + (2 * a - 5 * b + 4 * c - d) * t * t + (3 * b - a - 3 * c + d) * t ** 3))
    out.append(P[-1])
    return out


# --- the bronze frame ----------------------------------------------------------------
FY = -.09


def P(px, py, y=FY): return (X(px), y, Z(py))


def curl(px, py, dx, dy, size=16, turns=1.35, r=.035):
    """A vine tip that rolls up: starts at (px, py), heads along dx, rolls towards dy."""
    pts = []
    for i in range(40):
        t = i / 39
        a = t * math.tau * turns
        rad = size * (1 - .72 * t)
        pts.append(P(px + dx * (math.sin(a) * rad + t * size * .35), py + dy * (size - math.cos(a) * rad) * .9, FY - .03 * t))
    tube(pts, r, BRONZE, lambda t: 1.15 - .55 * t)
    ball(pts[-1], r * 1.5, BRONZE)


def rail(px0, px1, py, r=.05, knots=True):
    pts = [P(px0 + (px1 - px0) * i / 60, py + math.sin(i * 1.9) * .7) for i in range(61)]
    tube(pts, r, BRONZE)
    tube([(p[0], p[1] + .02, p[2] - r * 1.5) for p in pts], r * .45, BRONZE)
    # a thin stem wound round the bar
    if knots:
        n = int(abs(px1 - px0) / 5)
        tube([P(px0 + (px1 - px0) * i / n, py + math.sin(i * .55) * r * 95, FY - math.cos(i * .55) * r * 1.05) for i in range(n + 1)], r * .30, BRONZE)


def bud(px, py, s=1., up=1):
    """A thistle-like bud on a rail."""
    ball(P(px, py, FY - .03), .085 * s, BRONZE, (1, .8, .8))
    ball(P(px, py - up * 14 * s, FY - .03), .068 * s, BRONZE, (.9, .8, 1.5))
    ball(P(px, py - up * 27 * s, FY - .03), .026 * s, BRONZE, (.8, .8, 1.6))
    for sx in (-1, 1):
        tube(smooth_path([P(px, py), P(px + sx * 9 * s, py - up * 5 * s), P(px + sx * 13 * s, py - up * 17 * s), P(px + sx * 8 * s, py - up * 23 * s)]), .022 * s, BRONZE, lambda t: 1.2 - .7 * t)


def corner(px, py, sx, sy):
    """Vines gathered at the end of a rail."""
    curl(px, py, sx, sy, 17)
    curl(px - sx * 26, py, sx, -sy, 11, 1.2, .026)
    for k in (0, 9, 18):
        o = ball(P(px - sx * k, py, FY - .02), .075, BRONZE, (.45, 1, 1.05))
    tube(smooth_path([P(px - sx * 46, py), P(px - sx * 22, py + sy * 15), P(px + sx * 4, py + sy * 11), P(px + sx * 24, py + sy * 20)]), .028, BRONZE, lambda t: 1.2 - .75 * t)


def tab(cx):
    """One tab: a dark niche in a frame of vines."""
    w, top, bot = 58, 164, 280
    y0 = FY - .02
    side = lambda s: smooth_path([P(cx + s * 40, bot + 4, y0), P(cx + s * 55, bot - 14, y0), P(cx + s * 50, bot - 40, y0),
                                  P(cx + s * 57, bot - 66, y0), P(cx + s * 52, top + 20, y0), P(cx + s * 34, top + 6, y0), P(cx + s * 12, top - 4, y0), P(cx, top - 10, y0)])
    for s in (-1, 1):
        tube(side(s), .052, BRONZE)
        inner = [Vector((X(cx) + (p[0] - X(cx)) * .88, y0 + .03, Z(222) + (p[2] - Z(222)) * .9)) for p in side(s)]
        tube(inner, .02, BRONZE)
        ball(P(cx + s * 53, top + 20, y0 - .02), .07, BRONZE, (.8, .8, 1.2))
        ball(P(cx + s * 51, bot - 40, y0 - .02), .062, BRONZE, (1.1, .8, .7))
        curl(cx + s * 40, bot + 2, -s, -1, 9, 1.1, .024)
    bud(cx, top - 8, .9)
    # the dark inside
    pts = [p for p in side(1)] + [p for p in reversed(side(-1))]
    me = bpy.data.meshes.new('niche')
    me.from_pydata([(p[0], -.035, p[2]) for p in pts], [], [tuple(range(len(pts)))])
    add(me, WALL)


def plane(px0, py0, px1, py1, y, m):
    me = bpy.data.meshes.new('plane')
    me.from_pydata([(X(px0), y, Z(py1)), (X(px1), y, Z(py1)), (X(px1), y, Z(py0)), (X(px0), y, Z(py0))], [], [(0, 1, 2, 3)])
    return add(me, m)


def left_side():
    plane(-60, -60, 1062, 1140, 0, WALL)
    plane(-60, 156, 1175, 262, -.012, LEATHER)
    rail(-40, 1168, 150)
    rail(-40, 250, 264)
    rail(750, 1112, 264)
    # a gable of vines over the tabs
    for s in (-1, 1):
        c = 500
        tube(smooth_path([P(c + s * 430, 150), P(c + s * 330, 142), P(c + s * 250, 128), P(c + s * 170, 132), P(c + s * 90, 122), P(c + s * 40, 126), P(c, 112)], 14), .045, BRONZE)
        corner(c + s * 432, 138, s, -1)
        bud(c + s * 250, 124, .75)
        curl(c + s * 210, 131, -s, -1, 12, 1.2, .026)
        curl(c + s * 60, 122, s, -1, 10, 1.2, .024)
    bud(500, 112, 1.35)
    for cx in TABS:
        tab(cx)
    corner(236, 264, 1, 1)
    corner(764, 264, -1, 1)
    # the cells
    gx, gy, w, h, s = GRID
    plane(gx - 4, gy - 4, gx + w * s + 4, gy + h * s + 4, -.02, CELL)
    for y in range(h):
        for x in range(w):
            if random.random() < .55:   # uneven, some darker
                o = plane(gx + x * s + 5, gy + y * s + 5, gx + (x + 1) * s - 5, gy + (y + 1) * s - 5, -.024, CELL)
    for i in range(w + 1):
        r = .040 if i in (0, w) else .028
        tube([P(gx + i * s + math.sin(k * 1.7 + i) * .7, gy + h * s * k / 50, -.035) for k in range(51)], r, GRIDBAR)
    for j in range(h + 1):
        r = .040 if j in (0, h) else .028
        tube([P(gx + w * s * k / 60, gy + j * s + math.sin(k * 1.3 + j) * .7, -.035) for k in range(61)], r, GRIDBAR)
    for i in range(w + 1):
        for j in range(h + 1):
            ball(P(gx + i * s, gy + j * s, -.04), .045, GRIDBAR, (1, .8, 1))
    rail(gx - 14, gx + w * s + 14, gy - 10, .046)
    for s_, px in ((-1, gx - 12), (1, gx + w * s + 12)):
        corner(px, gy - 10, s_, 1)
    # the bar for the buttons
    x0, y0, x1, y1 = FOOT
    plane(x0, y0, x1, y1, -.02, LEATHER)
    rail(x0 - 14, x1 + 14, y0 - 4, .040)
    rail(x0 - 14, x1 + 14, y1 + 2, .040)
    for sx, px in ((-1, x0 - 10), (1, x1 + 10)):
        tube([P(px, y0 - 4), P(px, y1 + 2)], .05, BRONZE)
        ball(P(px, y0 - 4, FY - .03), .09, BRONZE)
        ball(P(px, y1 + 2, FY - .03), .09, BRONZE)


# --- the merchant's alcove --------------------------------------------------------------
CX, CZ = X(AX), Z(AZ_PX)
FLOOR = -5.15


def brick_at(a, r, z, w, h, m, tilt=0.):
    """A block on the round back wall, facing the middle."""
    c = Vector((CX + math.cos(a) * r * math.cos(tilt), .1 + math.sin(a) * r * math.cos(tilt), z + math.sin(tilt) * r))
    o = box(c, (w, .22, h), m, .035)
    o.rotation_euler = Matrix.Rotation(a - math.pi / 2, 3, 'Z').to_4x4().to_3x3().__matmul__(Matrix.Rotation(tilt, 3, 'X')).to_euler()
    return o


def alcove():
    # the wall around the arch
    n = 48
    ring = [(CX + math.cos(math.pi * i / n) * (R_IN + .3), CZ + math.sin(math.pi * i / n) * (R_IN + .3)) for i in range(n + 1)]
    v, f = [], []
    for x, z in ring:
        v += [(x, .0, z), (x, .0, 7.)]
    for i in range(n):
        f.append((2 * i, 2 * i + 1, 2 * i + 3, 2 * i + 2))
    me = bpy.data.meshes.new('spandrel')
    me.from_pydata(v, [], f)
    add(me, WALL)
    plane(1062, -200, AX - (R_IN + .3) * 100, 1200, .0, WALL)
    plane(AX + (R_IN + .3) * 100, -200, 2000, 1200, .0, WALL)
    # mortar behind the bricks
    lathe([(R_IN + .16, FLOOR - 1), (R_IN + .16, CZ)] + [((R_IN + .16) * math.cos(t * math.pi / 32), CZ + (R_IN + .16) * math.sin(t * math.pi / 32)) for t in range(1, 17)], (CX, .1, 0), MORTAR, 96, half=True)
    # bricks up the wall, then up the dome
    z, row = FLOOR, 0
    while z < CZ - .1:
        h = random.uniform(.36, .52)
        a = math.pi * -.02 - random.random() * .2
        while a < math.pi * 1.02:
            w = random.uniform(.55, 1.15)
            a0, a1 = max(a, .02), min(a + w / R_IN, math.pi - .02)
            da = w / R_IN
            w = (a1 - a0) * R_IN
            if w > .15:
                brick_at((a0 + a1) / 2, R_IN + .08 + random.uniform(-.03, .03), z + h / 2, w - .045, h - .045, BRICK)
            a += da
        z += h
    t = (z - CZ) / R_IN
    while t < math.pi / 2 - .1:
        dt = .15
        circ = R_IN * math.cos(t + dt / 2)
        n = max(3, round(math.pi * circ / .72))
        cuts = [0.] + [(q + (row + q) % 2 * .3 + random.uniform(-.12, .12)) / n for q in range(1, n)] + [1.]
        row += 1
        for q in range(n):
            a0, a1 = [min(max(math.pi * c, .03), math.pi - .03) for c in cuts[q:q + 2]]
            brick_at((a0 + a1) / 2, R_IN + .08, CZ, (a1 - a0) * circ - .05, dt * R_IN - .05, BRICK, t + dt / 2)
        t += dt
    # the arch: wedge stones, with mouldings inside and out
    k = 19
    for i in range(k):
        a = math.pi * (i + .5) / k
        rm = (R_IN + R_OUT) / 2 + .10
        w = math.pi * rm / k - .03
        o = box((CX + math.cos(a) * rm, -.12, CZ + math.sin(a) * rm), (w, .55, R_OUT - R_IN - .22), STONE, .05)
        o.rotation_euler = (0, math.pi / 2 - a, 0)
    arc = lambda r, y: [(CX + math.cos(math.pi * i / 60) * r, y, CZ + math.sin(math.pi * i / 60) * r) for i in range(61)]
    tube(arc(R_IN + .06, -.30), .10, STONE_RED)
    tube(arc(R_IN - .06, -.12), .10, STONE)
    tube(arc(R_IN + .26, -.40), .07, STONE_RED)
    tube(arc(R_OUT + .04, -.32), .09, STONE)
    # columns
    for s in (-1, 1):
        cx = CX + s * 3.52
        z0 = FLOOR + .95
        top = CZ - .62
        cuts = [z0, z0 + 1.45, z0 + 3.0, top]
        for i in range(3):
            a, b = cuts[i], cuts[i + 1]
            r = .47 - .02 * i
            lathe([(r - .03, a), (r, a + .035), (r - .012, (a + b) / 2), (r - .012, b - .035), (r - .042, b)], (cx, -.25, 0), STONE, 64)
        lathe([(.44, top - .05), (.50, top), (.50, top + .07), (.45, top + .10), (.47, top + .17), (.58, top + .33), (.66, top + .39), (.66, top + .47), (.60, top + .50), (.72, top + .56), (.72, top + .66), (.6, top + .68)], (cx, -.25, 0), STONE, 64)
        lathe([(.80, FLOOR - .4), (.80, FLOOR + .42), (.74, FLOOR + .48), (.62, FLOOR + .52), (.68, FLOOR + .60), (.68, FLOOR + .70), (.56, FLOOR + .76), (.60, FLOOR + .84), (.58, FLOOR + .92), (.46, FLOOR + .97)], (cx, -.25, 0), STONE, 64)
        box((cx, -.25, FLOOR - .1), (1.75, 1.3, .55), STONE, .05)
    # floor
    for i in range(-3, 4):
        for j in range(-3, 6):
            box((CX + i * .95 + (j % 2) * .4, j * .75, FLOOR - .16), (.92, .72, .3), STONE_RED if random.random() < .25 else BRICK, .03)
    shelf()
    goods()


def shelf():
    zs = CZ - .72
    n, r0, r1 = 40, 2.05, R_IN - .02
    v, f = [], []
    for i in range(n + 1):
        a = math.pi * i / n
        for r, z in ((r0, zs), (r1, zs), (r1, zs - .13), (r0, zs - .13)):
            v.append((CX + math.cos(a) * r, .1 + math.sin(a) * r, z))
    for i in range(n):
        for e in range(4):
            f.append((i * 4 + e, i * 4 + (e + 1) % 4, i * 4 + 4 + (e + 1) % 4, i * 4 + 4 + e))
    me = bpy.data.meshes.new('shelf')
    me.from_pydata(v, [], f)
    bevel(add(me, WOOD), .02)
    for deg in (28, 90, 152):
        a = math.radians(deg)
        pts = [(CX + math.cos(a) * r, .1 + math.sin(a) * r, z) for r, z in ((r1 - .05, zs - 1.15), (r1 - .08, zs - .8), (r1 - .35, zs - .4), (r0 + .25, zs - .16))]
        tube(smooth_path(pts), .06, WOOD)

    def at(deg, r=2.6): return (CX + math.cos(math.radians(deg)) * r, .1 + math.sin(math.radians(deg)) * r, zs + .005)
    jar = [(.001, 0), (.30, 0), (.36, .05), (.38, .2), (.38, .72), (.33, .86), (.24, .92), (.24, .98), (.30, .99), (.30, 1.05), (.20, 1.13), (.06, 1.18), (.05, 1.22), (.09, 1.27), (.06, 1.33), (.001, 1.35)]
    pot = [(.001, 0), (.22, 0), (.34, .15), (.38, .35), (.30, .56), (.17, .66), (.16, .74), (.22, .80), (.20, .82), (.12, .80), (.001, .8)]
    tin = [(.001, 0), (.25, 0), (.25, .55), (.27, .57), (.27, .68), (.24, .70), (.12, .78), (.05, .80), (.05, .86), (.001, .88)]
    bottle = [(.001, 0), (.17, 0), (.2, .05), (.2, .42), (.15, .55), (.06, .64), (.055, .85), (.08, .86), (.08, .92), (.05, .93), (.001, .99)]
    lathe(jar, at(158, 2.55), GLASS_G, scale=1.22)
    lathe(bottle, at(142, 2.45), GLASS_B, scale=.95)
    lathe(bottle, at(133, 2.75), GLASS_G, scale=.8)
    lathe(tin, at(98, 2.4), PEWTER, scale=1.0)
    lathe(jar, at(84, 2.72), CLAY, scale=.95)
    lathe(pot, at(114, 2.7), CLAY, scale=1.0)
    lathe(bottle, at(46, 2.45), GLASS_B, scale=.75)
    lathe(jar, at(24, 2.55), GLASS_B, scale=1.35)
    prop('lantern', at(62, 2.42), 3.3, 20)
    lp = Vector(at(62, 2.42)) + Vector((0, -.05, .42))
    light(lp + Vector((0, -.32, .15)), 60, (1., .52, .20), .12)


def prop(name, at, scale, turn=0., tilt=(0, 0), centre='base', m=None):
    before = set(bpy.data.objects)
    bpy.ops.import_scene.gltf(filepath=os.path.join(GLB, name + '.glb'))
    new = [o for o in bpy.data.objects if o not in before]
    bpy.context.view_layer.update()
    pts = [o.matrix_world @ Vector(v.co) for o in new if o.type == 'MESH' for v in o.data.vertices]
    lo = Vector([min(p[i] for p in pts) for i in range(3)])
    hi = Vector([max(p[i] for p in pts) for i in range(3)])
    mid = (lo + hi) / 2
    if centre == 'base':
        mid.z = lo.z
    elif centre == 'top':
        mid.z = hi.z
    e = bpy.data.objects.new(name, None)
    col.objects.link(e)
    for o in new:
        if o.parent is None:
            o.parent = e
            o.matrix_parent_inverse = Matrix.Translation(-mid)
        if m and o.type == 'MESH':
            for s in o.material_slots:
                s.material = m
    e.scale = (scale,) * 3
    e.rotation_euler = (math.radians(tilt[0]), math.radians(tilt[1]), math.radians(turn))
    e.location = at
    return hi - lo


def light(c, power, color, size=.3):
    l = bpy.data.lights.new('p', 'POINT')
    l.energy, l.color, l.shadow_soft_size = power, color, size
    o = bpy.data.objects.new('p', l)
    o.location = c
    col.objects.link(o)


def armour(x, y, z):
    """A plain, heavy breastplate: barrel chest, waist, skirt of three bands, layered shoulders."""
    def shell(profile, dz, sq=.66, r=1., ridge=.10):
        o = lathe(profile, (x, y, z + dz), PEWTER, 64, r)
        for v in o.data.vertices:    # a keel down the front, as on real plate
            a = math.atan2(-v.co.y, v.co.x)
            v.co.y *= sq
            if v.co.y < 0:
                v.co.y -= ridge * max(0., math.sin(a)) ** 14
        return o
    shell([(.66, 0), (.70, .03), (.68, .12), (.80, .45), (.97, .85), (1.02, 1.15), (.96, 1.45), (.74, 1.70), (.46, 1.84), (.42, 1.86)], .62)
    shell([(.44, 0), (.50, .02), (.47, .10), (.41, .24), (.44, .28), (.42, .30)], 2.44, .8, ridge=.03)
    for k in range(4):              # the skirt
        shell([(.86 + k * .075, 0), (.88 + k * .075, .03), (.76 + k * .06, .27), (.70 + k * .06, .29)], .48 - k * .20, .68, ridge=.05)
    ring = lambda rr, h, sq, t: tube([(x + math.cos(math.tau * i / 60) * rr, y + math.sin(math.tau * i / 60) * rr * sq, z + h) for i in range(60)], t, BRONZE, closed=True)
    ring(.70, .68, .68, .055)
    ring(.47, 2.52, .8, .03)
    for sg in (-1, 1):
        # a raised bead across the chest, and rivets
        tube(smooth_path([(x + sg * .06, y - .80, z + .95), (x + sg * .35, y - .72, z + 1.10), (x + sg * .62, y - .56, z + 1.42), (x + sg * .66, y - .44, z + 1.80)]), .035, BRONZE)
        for k in range(4):
            o = lathe([(.50, -.20), (.535, -.17), (.50, .02), (.39, .17), (.20, .27), (.001, .30)], (x + sg * (.98 + k * .115), y - .05, z + 2.02 - k * .20), PEWTER, 40, 1.02 - k * .055)
            o.rotation_euler = (0, sg * math.radians(20 + k * 9), 0)
            bevel(o, .012)
            ball((x + sg * (1.12 + k * .13), y - .56 + k * .03, z + 1.98 - k * .21), .04, BRONZE)


def goods():
    f = FLOOR
    # the armour on its stand
    sx, sy = CX - .05, 1.15
    lathe([(.09, f), (.09, f + 4.2)], (sx, sy + .1, 0), WOOD, 16)
    box((sx, sy + .1, f + 3.42), (1.9, .14, .14), WOOD, .03)
    for a in (0, 90):
        box((sx, sy + .1, f + .1), (1.6, .2, .18), WOOD, .03, (0, 0, math.radians(a + 45)))
    armour(sx, sy, f + 1.55)
    ball((sx, sy, f + 4.52), .30, WOOD, (.9, .9, 1.25))
    prop('helm', (sx, sy - .05, f + 4.50), 2.7, 0, (7, 0), m=PEWTER)
    # barrels
    prop('barrel', (CX - 1.2, -.15, f), 2.05, 20)
    prop('barrel', (CX + 1.75, .55, f), 2.65, 75)
    top = f + 1.05 * 2.05
    for x, y, r_, h in ((CX - 1.2, -.15, .70, 2.0), (CX + 1.75, .55, .92, 2.6), (CX - 2.25, 1.05, .48, 1.35)):
        lathe([(r_, .1), (r_ * 1.08, h / 2), (r_, h - .1), (.001, h - .1)], (x, y, f), MORTAR)
    lathe([(.60, 0), (.001, .002)], (CX - 1.2, -.15, top + .012), MORTAR)
    # swords point down in the barrel, hilts up: (name, across, back, lean, height of the pommel, size)
    for name, dx, dy, ty, up, size in (('great_sword', -.30, .15, -13, 1.75, 2.2), ('steel_sword', .02, -.12, -3, 1.30, 2.5),
                                       ('bronze_sword', .34, .10, 9, 1.48, 2.4), ('iron_sword', .52, -.10, 21, 1.02, 2.4)):
        prop(name, (CX - 1.2 + dx * 1.7, -.15 + dy, top + up), size, 14, (180, ty))
    prop('mace', (CX - 1.5, -.05, top - .75), 2.1, 0, (0, -20))
    prop('spear', (CX - 2.72, .55, f), 2.55, 12, (-6, 5))
    prop('kite_shield', (CX + 1.0, -.55, f), 2.3, -14, (-14, 0))
    prop('barrel_small', (CX - 2.25, 1.05, f), 2.3, 0)
    prop('jugs', (CX + 1.65, .5, f + 1.05 * 2.65), 1.9, 10)
    prop('coin_chest', (CX - 2.35, -.35, f), 1.9, 24, m=WOOD)
    # candles on the floor and on the chest
    for x, y, z, h in ((CX + 2.35, -.75, f, .42), (CX + 2.12, -.95, f, .26), (CX - 1.95, -.98, f, .3)):
        lathe([(.001, 0), (.10, 0), (.085, .05), (.08, h), (.001, h)], (x, y, z), CLAY, 20)
        ball((x, y, z + h + .10), .045, FLAME, (1, 1, 2.2))
        light((x, y - .1, z + h + .2), 9, (1., .55, .22), .08)


def scales_icon():
    """The merchant's scales, for the weight."""
    lathe([(.001, -1.3), (.62, -1.3), (.62, -1.2), (.35, -1.1), (.12, -.98), (.07, -.7), (.11, -.3), (.06, .1), (.09, .7), (.14, .78), (.06, .9), (.1, 1.0), (.03, 1.2), (.001, 1.3)], (0, 0, 0), BRONZE)
    tube(smooth_path([(-1.3, 0, .52), (-.9, 0, .74), (-.4, 0, .66), (0, 0, .80), (.4, 0, .74), (.9, 0, .90), (1.3, 0, .74)]), .065, BRONZE)
    for x, z in ((-1.3, .52), (1.3, .74)):
        for dx in (-.45, 0, .45):
            tube([(x, 0, z), (x + dx, -.05, z - 1.0)], .022, BRONZE)
        lathe([(.001, -.22), (.25, -.18), (.45, -.08), (.52, 0), (.48, 0), (.3, -.1), (.001, -.14)], (x, 0, z - 1.0), BRONZE)
        ball((x, 0, z), .08, BRONZE)


def area(c, target, power, color, size):
    l = bpy.data.lights.new('a', 'AREA')
    l.energy, l.color, l.size = power, color, size
    o = bpy.data.objects.new('a', l)
    o.location = c
    o.rotation_euler = (Vector(target) - Vector(c)).to_track_quat('-Z', 'Y').to_euler()
    col.objects.link(o)


cam = bpy.data.cameras.new('cam')
co = bpy.data.objects.new('cam', cam)
col.objects.link(co)
sc.camera = co
co.rotation_euler = (math.pi / 2, 0, 0)
w = bpy.data.worlds.new('w')
sc.world = w
w.use_nodes = True
bg = w.node_tree.nodes['Background']
if ONLY_SCALES:
    scales_icon()
    cam.type, cam.ortho_scale = 'ORTHO', 3.9
    co.location = (0, -8, 0)
    bg.inputs[0].default_value = (.5, .45, .35, 1)
    area((-3, -6, 5), (0, 0, 0), 900, (1, .9, .7), 2)
    sc.render.film_transparent = True
    sc.render.resolution_x = sc.render.resolution_y = 256
else:
    left_side()
    alcove()
    D, EX, EZ = 15., CX, -.9
    cam.lens = D * 36 / 19.2
    cam.shift_x, cam.shift_y = -EX / 19.2, -EZ / 19.2
    co.location = (EX, -D, EZ)
    bg.inputs[0].default_value = (.10, .105, .075, 1)
    bg.inputs[1].default_value = .55
    # a dim window up on the left, and a softer one for the alcove
    area((-9, -7, 9), (-4, 0, 0), 780, (1., .93, .74), 4.)
    area((CX - 3.2, -7.5, 6.5), (CX, .5, -.4), 520, (1., .90, .68), 2.2)
    area((CX - .6, -5, 1.2), (CX, 1.1, -2.6), 120, (1., .84, .58), .9)
    area((CX + 5, -6, -2), (CX, 1, -2.5), 90, (.62, .85, .80), 3.)
    sc.render.resolution_x, sc.render.resolution_y = 1920, 1080

sc.render.resolution_percentage = PERCENT
sc.render.engine = 'CYCLES'
try:
    pr = bpy.context.preferences.addons['cycles'].preferences
    for kind in ('OPTIX', 'CUDA'):
        try:
            pr.compute_device_type = kind
            pr.get_devices()
            if any(d.type == kind for d in pr.devices):
                for d in pr.devices:
                    d.use = d.type == kind
                sc.cycles.device = 'GPU'
                break
        except TypeError:
            pass
except Exception as e:
    print('GPU:', e)
print('DEVICE', sc.cycles.device)
sc.cycles.samples = SAMPLES
sc.cycles.use_denoising = True
sc.cycles.max_bounces = 5
sc.view_settings.view_transform = 'Standard'
sc.render.image_settings.file_format = 'PNG'
sc.render.filepath = OUT
bpy.ops.render.render(write_still=True)
print('DONE', OUT)
