"""Paints the Tithelands' own dirt, road, cliff and boulder art from Poly Haven scans (CC0; assets/CREDITS.md).

Scans go in with the grain of a photo and come out as gritty hand-painted ones (DESIGN.md 12.1): flat brush patches with
crisp edges, light on the upper-left edges, dark in the cracks, our own muted colours. The boulders are also slimmed down.
Run:  blender -b --factory-startup -P tools/tithe_ground/build.py -- <scan folder> [names...]
<scan folder>/<poly haven id>/<id>.gltf + textures/ (2K). Writes assets/textures_painted/tithe_* and assets/nature/tithe_boulders.
"""
import bpy, numpy as np, os, sys

A = sys.argv[sys.argv.index("--") + 1:]
SRC, ONLY = A[0], A[1:]
ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", ".."))

# name: (scan, dark, middle, light colour (sRGB), how much of the scan's own colour stays, contrast)
GROUND = {
    "tithe_mud": ("brown_mud_03", (.115, .090, .068), (.300, .240, .185), (.500, .425, .340), .25, 1.0),
    "tithe_dirt": ("brown_mud_dry", (.135, .100, .070), (.360, .275, .195), (.600, .490, .365), .35, 1.0),
    "tithe_path": ("rocky_trail", (.130, .100, .074), (.335, .268, .204), (.530, .465, .385), .40, 1.1),
    "tithe_rock_top": ("rock_face_03", (.150, .152, .148), (.390, .395, .380), (.640, .630, .590), .08, 1.0),
    "tithe_rock": ("cliff_side", (.130, .135, .135), (.390, .395, .380), (.680, .665, .615), .10, 1.1),
}
# scan: triangles kept
BOULDERS = {"namaqualand_boulder_03": 2600, "namaqualand_boulder_04": 2600, "namaqualand_boulder_05": 2000,
            "namaqualand_boulder_06": 2200, "boulder_01": 2800}
ROCK_RAMP = ((.120, .124, .124), (.400, .400, .380), (.700, .680, .620), .08, 1.1)


def load(path, size):
    im = bpy.data.images.load(path)
    im.colorspace_settings.name = "Non-Color"
    w, h = im.size
    a = np.empty(w * h * 4, np.float32)
    im.pixels.foreach_get(a)
    a = a.reshape(h, w, 4)[..., :3]
    bpy.data.images.remove(im)
    k = w // size
    return a.reshape(size, k, size, k, 3).mean((1, 3)) if k > 1 else a


def save(path, a, jpg=False):
    h, w = a.shape[:2]
    im = bpy.data.images.new("out", w, h, alpha=False)
    im.colorspace_settings.name = "Non-Color"
    im.pixels.foreach_set(np.dstack([np.clip(a, 0, 1), np.ones((h, w))]).astype(np.float32).ravel())
    im.file_format = "PNG"
    im.filepath_raw = path
    os.makedirs(os.path.dirname(path), exist_ok=True)
    im.save()
    bpy.data.images.remove(im)


def blur(a, s):  # wraps round, so tiles stay tiles
    n = a.shape[0]
    f = np.exp(-2 * (np.pi * s * np.fft.fftfreq(n)) ** 2)
    g = f[:, None] * f[None, :]
    if a.ndim == 3:
        return np.dstack([blur(a[..., i], s) for i in range(a.shape[2])])
    return np.fft.ifft2(np.fft.fft2(a) * g).real.astype(np.float32)


def brush(a, r):  # Kuwahara: each point takes the evenest neighbouring square
    def box(x):
        c = np.cumsum(np.pad(x, [(r + 1, r), (r + 1, r)] + [(0, 0)] * (x.ndim - 2), mode="wrap"), 0, dtype=np.float64)
        c = np.cumsum(c, 1)
        k = r + 1
        return ((c[k:, k:] - c[:-k, k:] - c[k:, :-k] + c[:-k, :-k]) / (k * k)).astype(np.float32)
    lum = a @ np.array([.3, .59, .11], np.float32)
    m, l, l2 = box(a), box(lum), box(lum * lum)
    v = l2 - l * l
    n = a.shape[0]
    best, out = np.full((n, n), 1e9, np.float32), np.zeros_like(a)
    for dy in (0, r):
        for dx in (0, r):
            vv = v[dy:dy + n, dx:dx + n]
            t = vv < best
            best = np.where(t, vv, best)
            out = np.where(t[..., None], m[dy:dy + n, dx:dx + n], out)
    return out


def paint(col, nrm, ao, ramp, tile):
    dark, mid, light, own, contrast = ramp
    dark, mid, light = (np.array(c, np.float32) for c in (dark, mid, light))
    soft = brush(brush(col, 5), 3)
    soft = soft * .8 + col * .2                       # a trace of the grain, as brush texture
    n = nrm * 2 - 1
    n /= np.linalg.norm(n, axis=2, keepdims=True) + 1e-6
    lum = soft @ np.array([.3, .59, .11], np.float32)
    wide = blur(lum, 90)
    lum = lum / np.maximum(wide, .02) * wide.mean() if tile else lum   # no big light or dark spot that shows the tile
    lum = (lum - lum.mean()) / (lum.std() + 1e-6)
    b = np.dstack([blur(n[..., 0], 1.6), blur(n[..., 1], 1.6)])
    lit = -.55 * b[..., 0] + .65 * b[..., 1]          # painted light from the upper left
    edge = np.gradient(b[..., 0], axis=1) + np.gradient(b[..., 1], axis=0)   # + on ridges, - in cracks
    edge = np.clip(blur(edge, 1.0) / (edge.std() * 2.2 + 1e-6), -1, 1)
    t = .5 + contrast * (.13 * lum + .42 * lit + .13 * edge)
    t = np.clip(t - .55 * (1 - ao) * 1.0, 0, 1)
    if tile:
        t = np.clip(t + .5 - blur(t, 120), 0, 1)
    t = t[..., None]
    c = np.where(t < .5, dark + (mid - dark) * t * 2, mid + (light - mid) * (t * 2 - 1))
    # The scan's own hue (a red stone, a pale clod), without its brightness.
    hue = soft / np.maximum(soft @ np.array([.3, .59, .11], np.float32), .03)[..., None]
    hue = hue / hue.mean((0, 1))
    c = c * (1 + (np.clip(hue, .6, 1.6) - 1) * own)
    out_n = np.dstack([blur(n[..., i], .9) for i in range(3)])
    out_n[..., :2] *= .85
    out_n /= np.linalg.norm(out_n, axis=2, keepdims=True)
    return np.clip(c, 0, 1), out_n * .5 + .5


def maps(scan, size):
    d = os.path.join(SRC, scan, "textures", scan + "_")
    has_ao = os.path.exists(d + "arm_2k.jpg")  # some scans come without the shadow map
    return load(d + "diff_2k.jpg", size), load(d + "nor_gl_2k.jpg", size), load(d + "arm_2k.jpg", size)[..., 0] if has_ao else np.ones((size, size), np.float32)


for name, (scan, *ramp) in GROUND.items():
    if ONLY and name not in ONLY:
        continue
    c, n = paint(*maps(scan, 1024), ramp, True)
    d = os.path.join(ROOT, "assets", "textures_painted", name)
    save(d + "/color.png", c)
    save(d + "/normal.png", n)
    print("painted", name, c.mean((0, 1)).round(3))

OUT = os.path.join(ROOT, "assets", "nature", "tithe_boulders")
if not ONLY or "boulders" in ONLY:
    bpy.ops.wm.read_factory_settings(use_empty=True)
    keep = []
    for i, (scan, tris) in enumerate(BOULDERS.items()):
        before = set(bpy.data.objects)
        bpy.ops.import_scene.gltf(filepath=os.path.join(SRC, scan, scan + ".gltf"))
        new = [o for o in bpy.data.objects if o not in before]
        me = [o for o in new if o.type == "MESH"]
        bpy.ops.object.select_all(action="DESELECT")
        for o in me:
            o.select_set(True)
        bpy.context.view_layer.objects.active = me[0]
        bpy.ops.object.parent_clear(type="CLEAR_KEEP_TRANSFORM")
        if len(me) > 1:
            bpy.ops.object.join()
        o = bpy.context.view_layer.objects.active
        bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)
        had = sum(len(p.vertices) - 2 for p in o.data.polygons)
        bpy.ops.object.mode_set(mode="EDIT")
        bpy.ops.mesh.select_all(action="SELECT")
        bpy.ops.mesh.remove_doubles(threshold=1e-5)
        bpy.ops.object.mode_set(mode="OBJECT")
        m = o.modifiers.new("d", "DECIMATE")
        m.ratio = min(1.0, tris / had)
        bpy.ops.object.modifier_apply(modifier="d")
        bpy.ops.object.shade_smooth()
        # 1 m across, standing on its base, centred.
        v = np.array([p.co for p in o.data.vertices])
        lo, hi = v.min(0), v.max(0)
        s = 1.0 / max(hi[0] - lo[0], hi[1] - lo[1])
        for p, q in zip(o.data.vertices, (v - np.array([(lo[0] + hi[0]) / 2, (lo[1] + hi[1]) / 2, lo[2]])) * s):
            p.co = q
        o.name = o.data.name = "boulder_%d" % i
        o.data.materials.clear()
        keep.append(o)
        rim = sum(1 for e in __import__("collections").Counter(k for p in o.data.polygons for k in p.edge_keys).values() if e == 1)
        print("boulder_%d %s: %d -> %d triangles, size %s, open edges %d" % (i, scan, had, len(o.data.polygons), ((hi - lo) * s).round(2), rim))
        c, n = paint(*maps(scan, 1024), ROCK_RAMP, False)
        save(OUT + "/boulder_%d_color.png" % i, c)
        save(OUT + "/boulder_%d_normal.png" % i, n)
    bpy.ops.object.select_all(action="DESELECT")
    for o in keep:
        o.select_set(True)
    bpy.ops.export_scene.gltf(filepath=OUT + "/tithe_boulders.glb", use_selection=True, export_materials="NONE", export_tangents=False)
