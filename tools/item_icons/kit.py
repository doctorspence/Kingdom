"""Shapes, materials and camera for the item icons (see README.md).
Every icon is modelled in cells: an item of 1 x 3 cells has 1 x 3 units, middle at (0, 0),
x to the right, z up, y away from the viewer."""
import bpy, math, random, json, sys
import numpy as np
from mathutils import Vector, Matrix, noise

TAU = math.tau
PX = 160            # pixels per cell in the finished sheet
GAP = .3
SHEET_W = 21.       # cells across

bpy.ops.wm.read_factory_settings(use_empty=True)
sc = bpy.context.scene
col = sc.collection
_rects, _pen, _row_h = {}, [GAP, GAP], [0.]


class item:
    """with item('item_x', 1, 3): everything made inside belongs to that icon."""
    def __init__(s, name, w, h, tilt=0., spin=0., pitch=0., scale=1.):
        s.a = (name, w, h, tilt, spin, pitch, scale)

    def __enter__(s):
        s.before = set(bpy.data.objects)
        random.seed(s.a[0])

    def __exit__(s, *e):
        name, w, h, tilt, spin, pitch, scale = s.a
        if _pen[0] + w + GAP > SHEET_W:
            _pen[0], _pen[1], _row_h[0] = GAP, _pen[1] + _row_h[0] + GAP, 0.
        x, y = _pen
        _pen[0] += w + GAP
        _row_h[0] = max(_row_h[0], h)
        _rects[name] = (x, y, w, h)
        r = bpy.data.objects.new(name, None)
        col.objects.link(r)
        for o in set(bpy.data.objects) - s.before - {r}:
            if o.parent is None:
                o.parent = r
        r.rotation_euler = (Matrix.Rotation(math.radians(tilt), 3, 'Y') @ Matrix.Rotation(math.radians(pitch), 3, 'X') @ Matrix.Rotation(math.radians(spin), 3, 'Z')).to_euler()
        r.scale = (scale,) * 3
        r.location = (x + w / 2, 0, -(y + h / 2))


# --- materials -------------------------------------------------------------------------
def mat(name, dark, light, rough=.6, metal=0., wear=None, wear_at=.53, grime=.6, noise_size=6., bump=.25, grain=None,
        rust=0., rust_col=(.13, .045, .015), scratch=0., pattern=None, emit=0., clear=0., sheen=0., fine_=1.):
    """dark..light: mottled base. wear: bright rubbed edges. grime: dirt in the hollows.
    grain: (x, y, z) stretch for wood. rust: 0..1 patches. pattern: 'mail' or 'weave' (uses UVs)."""
    m = bpy.data.materials.new(name)
    m.use_nodes = True
    nt = m.node_tree
    N, L = nt.nodes, nt.links
    b = N['Principled BSDF']
    new = lambda t, **k: _node(N, t, k)
    geo = new('ShaderNodeNewGeometry')
    co = geo.outputs['Position']
    if grain:
        mp = new('ShaderNodeMapping')
        mp.inputs['Scale'].default_value = grain
        L.new(new('ShaderNodeTexCoord').outputs['Object'], mp.inputs['Vector'])
        co = mp.outputs['Vector']

    def nz(size, detail=8, rough_=.62, src=co):
        n = new('ShaderNodeTexNoise')
        n.inputs['Scale'].default_value = size
        n.inputs['Detail'].default_value = detail
        n.inputs['Roughness'].default_value = rough_
        L.new(src, n.inputs['Vector'])
        return n.outputs['Fac']

    def ramp(src, a, z, ca=(0, 0, 0), cz=(1, 1, 1)):
        r = new('ShaderNodeValToRGB')
        r.color_ramp.elements[0].position, r.color_ramp.elements[1].position = a, z
        r.color_ramp.elements[0].color, r.color_ramp.elements[1].color = (*ca, 1), (*cz, 1)
        L.new(src, r.inputs['Fac'])
        return r.outputs['Color']

    def mix(f, a, c, k=1., mode='MIX'):
        x = new('ShaderNodeMix')
        x.data_type, x.blend_type = 'RGBA', mode
        if k != 1.:
            q = new('ShaderNodeMath')
            q.operation = 'MULTIPLY'
            q.inputs[1].default_value = k
            L.new(f, q.inputs[0])
            f = q.outputs[0]
        L.new(f, x.inputs['Factor'])
        for v, i in ((a, 6), (c, 7)):
            if isinstance(v, tuple):
                x.inputs[i].default_value = (*v, 1)
            else:
                L.new(v, x.inputs[i])
        return x.outputs[2]

    fine = nz(noise_size)
    c = ramp(fine, .34, .68, dark, light)
    height = fine
    if pattern:
        t = new('ShaderNodeTexImage')
        t.image = _pattern(pattern)
        mu = new('ShaderNodeMapping')
        mu.inputs['Scale'].default_value = (round(fine_), round(fine_), 1)
        L.new(new('ShaderNodeUVMap').outputs['UV'], mu.inputs['Vector'])
        L.new(mu.outputs['Vector'], t.inputs['Vector'])
        c = mix(t.outputs['Color'], tuple(v * .22 for v in dark), c)
        height = t.outputs['Color']
    if scratch:
        mp2 = new('ShaderNodeMapping')
        mp2.inputs['Scale'].default_value = (40, 40, 2.2)
        mp2.inputs['Rotation'].default_value = (0, .5, 0)
        L.new(geo.outputs['Position'], mp2.inputs['Vector'])
        c = mix(ramp(nz(1.6, 4, .5, mp2.outputs['Vector']), .60, .70), c, tuple(min(1, v * 1.9) for v in light), scratch)
    if wear:
        c = mix(ramp(geo.outputs['Pointiness'], wear_at, wear_at + .09), c, wear, .85)
    ro = None
    if rust:
        f = ramp(nz(3.2, 10, .7, geo.outputs['Position']), .66 - rust * .32, .74 - rust * .25)
        c = mix(f, c, mix(nz(18.), rust_col, tuple(v * 2.3 for v in rust_col)))
        ro = mix(f, (rough,) * 3, (.95,) * 3)
        mm = mix(f, (metal,) * 3, (0., 0., 0.))
        L.new(mm, b.inputs['Metallic'])
    if grime:
        ao = new('ShaderNodeAmbientOcclusion')
        ao.inputs['Distance'].default_value = .16
        ao.samples = 6
        c = mix(ramp(ao.outputs['AO'], .15, .85, (1, 1, 1), (0, 0, 0)), c, (.012, .009, .005), grime)
    L.new(c, b.inputs['Base Color'])
    if ro:
        L.new(ro, b.inputs['Roughness'])
    else:
        L.new(ramp(nz(noise_size * .6, 6), .3, .7, (max(rough - .13, .04),) * 3, (min(rough + .13, 1),) * 3), b.inputs['Roughness'])
    if not rust:
        b.inputs['Metallic'].default_value = metal
    bm = new('ShaderNodeBump')
    bm.inputs['Strength'].default_value = bump
    bm.inputs['Distance'].default_value = .03
    L.new(height, bm.inputs['Height'])
    L.new(bm.outputs['Normal'], b.inputs['Normal'])
    if emit:
        L.new(c, b.inputs['Emission Color'])
        b.inputs['Emission Strength'].default_value = emit
    if clear:
        b.inputs['Coat Weight'].default_value = clear
        b.inputs['Coat Roughness'].default_value = .12
    if sheen:
        b.inputs['Sheen Weight'].default_value = sheen
    return m


def _node(N, t, k):
    n = N.new(t)
    for a, v in k.items():
        setattr(n, a, v)
    return n


_pat = {}


def _pattern(kind):
    """Small tiling pictures: linked rings, woven cloth."""
    if kind in _pat:
        return _pat[kind]
    s = 128
    y, x = np.mgrid[0:s, 0:s] / s
    if kind == 'mail':
        v = np.zeros((s, s))
        for cx, cy, side in ((.25, .25, 1), (.75, .25, 1), (.5, .75, -1), (0, .75, -1), (1, .75, -1), (.25, 1.25, 1), (.75, 1.25, 1), (.5, -.25, -1), (0, -.25, -1), (1, -.25, -1)):
            d = np.hypot(x - cx, (y - cy) * .95)
            ring = np.clip(1 - np.abs(d - .27) / .085, 0, 1) ** .6
            v = np.maximum(v, ring * (.72 + .28 * side * (x - cx) / .3))
    else:
        v = .55 + .25 * np.sin(x * TAU * 8) * np.sign(np.sin(y * TAU * 4)) + .2 * np.sin(y * TAU * 8)
    im = bpy.data.images.new(kind, s, s)
    im.pixels = np.dstack([v, v, v, np.ones_like(v)]).astype(np.float32).ravel()
    im.pack()
    _pat[kind] = im
    return im


# --- shapes ------------------------------------------------------------------------------
def mesh(v, f, m, smooth=True, uv=None):
    me = bpy.data.meshes.new('m')
    me.from_pydata([tuple(p) for p in v], [], f)
    if uv:
        l = me.uv_layers.new()
        for i, lp in enumerate(me.loops):
            l.data[i].uv = uv[i] if len(uv) == len(me.loops) else uv[lp.vertex_index]
    if m:
        me.materials.append(m)
    for p in me.polygons:
        p.use_smooth = smooth
    o = bpy.data.objects.new('m', me)
    col.objects.link(o)
    return o


def path(P, n=10):
    P = [Vector(p if len(p) == 3 else (p[0], 0, p[1])) for p in P]
    Q = [P[0] * 2 - P[1]] + P + [P[-1] * 2 - P[-2]]
    out = []
    for i in range(1, len(Q) - 2):
        a, b, c, d = Q[i - 1:i + 3]
        for k in range(n):
            t = k / n
            out.append(.5 * (2 * b + (c - a) * t + (2 * a - 5 * b + 4 * c - d) * t * t + (3 * b - a - 3 * c + d) * t ** 3))
    return out + [P[-1]]


def curve(vals, t):
    """Smooth value along 0..1 through evenly spaced numbers, or through (t, value) pairs."""
    if not isinstance(vals, (list, tuple)):
        return vals
    if not isinstance(vals[0], (list, tuple)):
        vals = [(i / max(len(vals) - 1, 1), v) for i, v in enumerate(vals)]
    if t <= vals[0][0]:
        return vals[0][1]
    for (a, x), (b, y) in zip(vals, vals[1:]):
        if t <= b:
            k = (t - a) / max(b - a, 1e-6)
            k = k * k * (3 - 2 * k)
            return x + (y - x) * k
    return vals[-1][1]


def loft(P, rx, ry, m, seg=40, mod=None, cap=True, uv=(6, 6), smooth=True, n=10, sharp=False, flat=None):
    """A tube through points, rx wide in the picture and ry deep. mod(a, t) scales the radius:
    folds, wrapping, dents. The way to make limbs, sleeves, grips, hats, bones."""
    P = path(P, n) if not sharp else [Vector(p if len(p) == 3 else (p[0], 0, p[1])) for p in P]
    v, f, uvs, run = [], [], [], 0.
    N = len(P)
    Y = Vector((0, 1, 0))
    for i, p in enumerate(P):
        t = i / (N - 1)
        d = (P[min(i + 1, N - 1)] - P[max(i - 1, 0)])
        d = d.normalized() if d.length > 1e-9 else Vector((0, 0, 1))
        s = d.cross(Y)
        s = s.normalized() if s.length > 1e-4 else Vector((1, 0, 0))
        q = s.cross(d).normalized()
        if flat:
            s, q = Vector((1, 0, 0)), Y
        if i:
            run += (p - P[i - 1]).length
        a_, b_ = curve(rx, t), curve(ry, t)
        for k in range(seg):
            a = TAU * k / seg
            r = mod(a, t) if mod else 1.
            v.append(p + s * math.cos(a) * a_ * r + q * -math.sin(a) * b_ * r)
    for i in range(N - 1):
        for k in range(seg):
            j = (k + 1) % seg
            f.append((i * seg + k, i * seg + j, (i + 1) * seg + j, (i + 1) * seg + k))
            rr = [sum((P[z + 1] - P[z]).length for z in range(0))]
    runs = [0.]
    for i in range(1, N):
        runs.append(runs[-1] + (P[i] - P[i - 1]).length)
    for i in range(N - 1):
        for k in range(seg):
            u0, u1 = k / seg * uv[0], (k + 1) / seg * uv[0]
            uvs += [(u0, runs[i] * uv[1]), (u1, runs[i] * uv[1]), (u1, runs[i + 1] * uv[1]), (u0, runs[i + 1] * uv[1])]
    if cap:
        f.append(tuple(range(seg)))
        f.append(tuple(range((N - 1) * seg, N * seg)))
        uvs += [(0, 0)] * (2 * seg)
    return mesh(v, f, m, smooth, uvs)


def lathe(prof, m, seg=48, at=(0, 0, 0), rot=None, sq=1., mod=None, smooth=True, uv=(6, 6)):
    """[(radius, height)] turned round the z axis."""
    o = loft([(0, 0, h) for r, h in prof], 1, 1, m, seg, None, False, uv, smooth, sharp=True, flat=True)
    for i, vv in enumerate(o.data.vertices):
        r, h = prof[i // seg]
        a = TAU * (i % seg) / seg
        k = r * (mod(a, h) if mod else 1.)
        vv.co = (math.cos(a) * k, -math.sin(a) * k * sq, h)
    o.location = at
    if rot:
        o.rotation_euler = [math.radians(q) for q in rot]
    return o


def ball(c, r, m, sq=(1, 1, 1), lump=0., f=3.):
    n = 18
    o = lathe([(max(math.sin(math.pi * i / n), .002) * r, -math.cos(math.pi * i / n) * r) for i in range(n + 1)], m, 28, c)
    o.scale = sq
    if lump:
        rough(o, lump, f)
    return o


def rough(o, amount, f=3., octaves=3):
    """Push the surface about: hammer marks, lumps, chips."""
    me = o.data
    me.update()
    seed = Vector((random.random() * 50, random.random() * 50, 0))
    ns = [v.normal.copy() for v in me.vertices]
    for v, n in zip(me.vertices, ns):
        v.co += n * amount * noise.fractal(v.co * f + seed, 1., 2., octaves)
    return o


def plate(outline, m, thick=.05, dome=0., center=None, rings=14, prof=None, y=0., smooth=True, edge=.3, uv=4., n=8, sharp=False):
    """A flat or domed piece cut to an outline [(x, z)]. prof(s, x, z) gives extra height at s
    (0 middle, 1 rim). The way to make shields, axe heads, hides, papers."""
    pts = [Vector((x, 0, z)) for x, z in outline]
    if not sharp:
        pts = path([*outline, outline[0]], n)[:-1]
    c = Vector((center[0], 0, center[1])) if center else sum(pts, Vector()) / len(pts)
    k = len(pts)
    v, f = [], []
    S = [i / rings for i in range(1, rings + 1)]
    for s in S:
        for p in pts:
            q = c + (p - c) * s
            h = thick * (1 - max(0, (s - (1 - edge * .25)) / (edge * .25)) ** 2 * .75) + dome * (1 - s * s)
            if prof:
                h += prof(s, q.x, q.z)
            v.append((q.x, y - h, q.z))
    v.append((c.x, y - thick - dome - (prof(0, c.x, c.z) if prof else 0), c.z))
    top = len(v) - 1
    for j in range(k):
        f.append((top, (j + 1) % k, j))
    for i in range(rings - 1):
        for j in range(k):
            a, b = i * k + j, i * k + (j + 1) % k
            f.append((a, b, b + k, a + k))
    base = len(v)
    last = (rings - 1) * k
    for p in pts:
        v.append((p.x, y, p.z))
    for j in range(k):
        f.append((last + j, last + (j + 1) % k, base + (j + 1) % k, base + j))
    f.append(tuple(base + j for j in range(k)))
    o = mesh(v, f, m, smooth, [(p[0] * uv, p[2] * uv) for p in v])
    fix(o)
    return o


def fix(o):
    import bmesh
    bm = bmesh.new()
    bm.from_mesh(o.data)
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    bm.to_mesh(o.data)
    bm.free()
    return o


def box(c, s, m, bev=.02, rot=(0, 0, 0), chip=0., cuts=0):
    v = [(x * s[0] / 2, y * s[1] / 2, z * s[2] / 2) for x in (-1, 1) for y in (-1, 1) for z in (-1, 1)]
    o = mesh(v, [(0, 1, 3, 2), (4, 6, 7, 5), (0, 4, 5, 1), (2, 3, 7, 6), (0, 2, 6, 4), (1, 5, 7, 3)], m, False)
    if bev:
        b = o.modifiers.new('b', 'BEVEL')
        b.width, b.segments = bev, 3
    if chip:
        bake(o, 4)
        rough(o, chip, 5)
    o.location, o.rotation_euler = c, [math.radians(q) for q in rot]
    return o


def bake(o, sub=0):
    """Apply an object's modifiers (after `sub` rounds of simple subdivision)."""
    if sub:
        q = o.modifiers.new('s', 'SUBSURF')
        q.subdivision_type, q.levels, q.render_levels = 'SIMPLE', sub, sub
    dg = bpy.context.evaluated_depsgraph_get()
    dg.update()
    me = bpy.data.meshes.new_from_object(o.evaluated_get(dg))
    o.modifiers.clear()
    o.data = me
    return o


def fuse(objs, m, voxel=.018, soft=6):
    """Melt several shapes into one skin: gloves, boots, meat."""
    bpy.context.view_layer.update()
    v, f = [], []
    for o in objs:
        b = len(v)
        v += [o.matrix_world @ q.co for q in o.data.vertices]
        f += [tuple(b + i for i in p.vertices) for p in o.data.polygons]
        bpy.data.objects.remove(o)
    o = fix(mesh(v, f, m))
    r = o.modifiers.new('r', 'REMESH')
    r.mode, r.voxel_size, r.use_smooth_shade = 'VOXEL', voxel, True
    if soft:
        s = o.modifiers.new('s', 'SMOOTH')
        s.factor, s.iterations = .5, soft
    bake(o)
    if not o.data.materials:
        o.data.materials.append(m)
    return o


def rod(P, r, m, taper=None, res=12, n=8, sharp=False, mod=None):
    rr = r if not taper else [r * q for q in taper]
    return loft(P, rr, rr, m, res, mod, True, (2, 6), n=n, sharp=sharp)


def rope(P, r, m, strands=3, twist=9., n=10):
    """Twisted cord."""
    Q = path(P, n)
    L_ = [0.]
    for a, b in zip(Q, Q[1:]):
        L_.append(L_[-1] + (b - a).length)
    for s in range(strands):
        pts = []
        for i, p in enumerate(Q):
            d = (Q[min(i + 1, len(Q) - 1)] - Q[max(i - 1, 0)]).normalized()
            u = d.cross(Vector((0, 1, 0)))
            u = u.normalized() if u.length > 1e-3 else Vector((1, 0, 0))
            w = u.cross(d)
            a = TAU * s / strands + L_[i] * twist
            pts.append(p + (u * math.cos(a) + w * math.sin(a)) * r * .55)
        loft(pts, r * .62, r * .62, m, 8, None, True, sharp=True)


def rivet(x, y, z, r, m):
    return ball((x, y, z), r, m, (1, .6, 1))


def outline_rim(pts, r, m, y, n=8, closed=True, bumpy=0.):
    P = path([(x, y, z) for x, z in (pts + [pts[0]] if closed else pts)], n)
    return loft(P, r, r, m, 10, (lambda a, t: 1 + bumpy * math.sin(t * 300)) if bumpy else None, False, sharp=True)


# --- the picture ---------------------------------------------------------------------------
def shoot(out, samples=40, percent=100):
    W, H = SHEET_W, _pen[1] + _row_h[0] + GAP
    cam = bpy.data.cameras.new('c')
    cam.type, cam.ortho_scale, cam.clip_end = 'ORTHO', max(W, H), 100
    co = bpy.data.objects.new('c', cam)
    col.objects.link(co)
    co.location, co.rotation_euler = (W / 2, -20, -H / 2), (math.pi / 2, 0, 0)
    sc.camera = co

    def sun(d, e, c, ang):
        l = bpy.data.lights.new('s', 'SUN')
        l.energy, l.color, l.angle = e, c, math.radians(ang)
        o = bpy.data.objects.new('s', l)
        o.rotation_euler = Vector(d).to_track_quat('-Z', 'Y').to_euler()
        col.objects.link(o)
    sun((.62, .62, -.75), 3.3, (1., .95, .84), 9)
    sun((-.9, .35, .25), .55, (.62, .78, .80), 20)
    w = bpy.data.worlds.new('w')
    sc.world = w
    w.use_nodes = True
    nt = w.node_tree
    tc, se, r = nt.nodes.new('ShaderNodeTexCoord'), nt.nodes.new('ShaderNodeSeparateXYZ'), nt.nodes.new('ShaderNodeValToRGB')
    ad = nt.nodes.new('ShaderNodeMath')
    ad.operation, ad.inputs[1].default_value = 'MULTIPLY_ADD', .5
    ad.inputs[2].default_value = .5
    nt.links.new(tc.outputs['Generated'], se.inputs[0])
    nt.links.new(se.outputs['Z'], ad.inputs[0])
    nt.links.new(ad.outputs[0], r.inputs['Fac'])
    e = r.color_ramp.elements
    e[0].position, e[0].color = .18, (.012, .010, .007, 1)
    e[1].position, e[1].color = .95, (.10, .10, .085, 1)
    for p, c in ((.46, (.045, .040, .030)), (.60, (.42, .40, .33)), (.72, (.60, .58, .48)), (.82, (.16, .155, .13))):
        e.new(p).color = (*c, 1)
    nt.links.new(r.outputs[0], nt.nodes['Background'].inputs[0])
    sc.render.film_transparent = True
    sc.render.resolution_x, sc.render.resolution_y = round(W * PX), round(H * PX)
    sc.render.resolution_percentage = percent
    sc.render.engine = 'CYCLES'
    pr = bpy.context.preferences.addons['cycles'].preferences
    pr.compute_device_type = 'CUDA'
    pr.get_devices()
    for d in pr.devices:
        d.use = d.type == 'CUDA'
    if any(d.type == 'CUDA' for d in pr.devices):
        sc.cycles.device = 'GPU'
    sc.cycles.samples, sc.cycles.use_denoising, sc.cycles.max_bounces = samples, True, 4
    sc.view_settings.view_transform = 'Standard'
    sc.render.image_settings.file_format, sc.render.image_settings.color_mode = 'PNG', 'RGBA'
    sc.render.filepath = out
    json.dump({'px': PX, 'size': [W, H], 'items': _rects}, open(out[:-4] + '.json', 'w'))
    bpy.ops.render.render(write_still=True)
    print('DONE', out, len(_rects))


def run(make):
    a = sys.argv[sys.argv.index('--') + 1:]
    make()
    shoot(a[0], int(a[1]) if len(a) > 1 else 40, int(a[2]) if len(a) > 2 else 100)


# --- the shared stuff things are made of -------------------------------------------------------
STEEL = mat('steel', (.21, .215, .21), (.42, .42, .40), .33, .9, (.80, .79, .72), scratch=.5, rust=.12, bump=.12)
IRON = mat('iron', (.085, .085, .080), (.21, .205, .19), .48, .8, (.50, .48, .42), scratch=.4, rust=.30, bump=.3)
BLACK_IRON = mat('black_iron', (.030, .029, .028), (.085, .080, .075), .5, .7, (.27, .25, .22), rust=.2, bump=.4)
RUSTY = mat('rusty', (.09, .075, .06), (.20, .17, .135), .6, .6, (.40, .34, .26), rust=.62, bump=.5)
BRONZE = mat('bronze', (.17, .095, .032), (.40, .245, .085), .40, .85, (.78, .56, .26), scratch=.35, rust=.16, rust_col=(.035, .065, .045), bump=.2)
BRASS = mat('brass', (.16, .11, .04), (.36, .27, .11), .42, .8, (.70, .57, .28), bump=.2)
WOOD = mat('wood', (.060, .030, .013), (.19, .105, .048), .72, 0, (.34, .22, .11), grain=(7, 7, .9), bump=.6)
PALE_WOOD = mat('pale_wood', (.14, .085, .038), (.32, .215, .105), .72, 0, (.46, .33, .18), grain=(7, 7, .9), bump=.6)
DARK_WOOD = mat('dark_wood', (.028, .016, .009), (.095, .056, .029), .7, 0, (.21, .135, .072), grain=(7, 7, .9), bump=.6)
LEATHER = mat('leather', (.055, .025, .010), (.145, .074, .032), .60, 0, (.31, .185, .092), bump=.45, noise_size=9)
DARK_LEATHER = mat('dark_leather', (.022, .012, .007), (.068, .038, .020), .58, 0, (.17, .105, .058), bump=.45, noise_size=9)
CORD = mat('cord', (.17, .12, .065), (.34, .26, .155), .9, bump=.5, noise_size=20)
BONE = mat('bone', (.27, .215, .13), (.52, .45, .31), .55, 0, (.66, .59, .44), bump=.35, noise_size=5)


def grip(x, z0, z1, r, m=None, turns=9, y=0.):
    """A handle wound with leather."""
    k = turns * TAU
    return loft([(x, y, z0 + (z1 - z0) * i / 60) for i in range(61)], [r * .88, r * 1.05, r * .86], [r * .8, r * .95, r * .78], m or LEATHER, 24,
                lambda a, t: 1 + .13 * abs(math.sin((k * t + a) / 2)) - .06, sharp=True)
