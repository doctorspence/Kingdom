"""The Great Keep's sculptor: carve a solid as a formula on the graphics card, get a light game mesh with all the detail in its maps.
Run a script that uses it with:   python tools/keep/keep.py py <your script.py> [args]
    import sys; sys.path.insert(0, "F:/Kingdom-Keep/tools/keep")
    from sculpt import *
    def f(p):                                  # p: (N,3) points in metres, y up. Return the distance to the surface, negative inside.
        body = ellipsoid(p, (0,.5,0), (.3,.4,.3)); leg = capsule(p, (.1,.2,0), (.1,0,0), .06, .05)
        return su(body, leg, .05)               # su = smooth union, ss = smooth subtract(a, b, k), si = smooth intersect
    sculpt("res://assets/castle/keep/k4/lion", f, lo=(-.5,-.05,-.5), hi=(.5,1,.5), res=320, tris=9000, tex=1024,
           paint_a=lambda p: ..., paint_b=..., gilt=lambda p: (0..1 per point))
Makes <name>.obj (Godot loads it as a Mesh, LODs included), <name>_n.png (object-space normals + ambient occlusion in alpha) and
<name>_m.png (R edges that wear, G paint A, B paint B, A gilt). In the game: KeepRoom.carved("res://.../lion", transform, {...}).
Sizes: res up to ~420 on the longest side; small repeated pieces 1500-4000 triangles and tex 512, hero pieces 6000-15000 and 1024 (2048 for the one masterpiece)."""
import os, time, math, numpy as np, torch
from PIL import Image
R = os.path.abspath(os.path.dirname(__file__) + "/../..").replace("\\", "/") + "/"
D = "cuda"
torch.set_grad_enabled(False)
T = lambda v: torch.as_tensor(v, dtype=torch.float32, device=D)

# --- solids -----------------------------------------------------------------------------------
def ln(v): return torch.sqrt((v * v).sum(-1) + 1e-12)
def sphere(p, c, r): return ln(p - T(c)) - r
def ellipsoid(p, c, r):
    q = p - T(c); r = T(r); k0 = ln(q / r); k1 = ln(q / (r * r)); return k0 * (k0 - 1) / k1.clamp_min(1e-6)
def box(p, c, half, rnd=0.0):
    q = (p - T(c)).abs() - T(half) + rnd; return ln(q.clamp_min(0)) + q.max(-1).values.clamp_max(0) - rnd
def capsule(p, a, b, ra, rb=None):
    rb = ra if rb is None else rb; a, b = T(a), T(b); ba = b - a; h = (((p - a) * ba).sum(-1) / (ba * ba).sum()).clamp(0, 1)
    return ln(p - a - ba * h[:, None]) - (ra + (rb - ra) * h)
def path(p, pts, radii, k=0.0):   # a limb, tail, vine or rope through points; radii one per point
    d = None
    for i in range(len(pts) - 1):
        e = capsule(p, pts[i], pts[i + 1], radii[i], radii[i + 1]); d = e if d is None else (su(d, e, k) if k else torch.minimum(d, e))
    return d
def cyl(p, c, r, half, axis=1, rnd=0.0):   # c its middle
    q = p - T(c); o = [i for i in range(3) if i != axis]
    a = torch.sqrt(q[:, o[0]]**2 + q[:, o[1]]**2 + 1e-12) - r + rnd; b = q[:, axis].abs() - half + rnd
    return torch.sqrt(a.clamp_min(0)**2 + b.clamp_min(0)**2) + torch.maximum(a, b).clamp_max(0) - rnd
def torus(p, c, R_, r, axis=1):
    q = p - T(c); o = [i for i in range(3) if i != axis]
    a = torch.sqrt(q[:, o[0]]**2 + q[:, o[1]]**2 + 1e-12) - R_; return torch.sqrt(a * a + q[:, axis]**2) - r
def plane(p, n, d): n = T(n); return (p * n / n.norm()).sum(-1) - d   # solid on the side n points away from
def poly2(x, y, pts):   # signed distance to a closed 2D outline [(x, y), ...]
    d = torch.full_like(x, 1e9); s = torch.ones_like(x); n = len(pts)
    for i in range(n):
        ax, ay = pts[i]; bx, by = pts[i - 1]; ex, ey = bx - ax, by - ay; wx, wy = x - ax, y - ay
        t = ((wx * ex + wy * ey) / (ex * ex + ey * ey + 1e-12)).clamp(0, 1); d = torch.minimum(d, (wx - ex * t)**2 + (wy - ey * t)**2)
        c1, c2, c3 = y >= ay, y < by, ex * wy > ey * wx; f = (c1 & c2 & c3) | (~c1 & ~c2 & ~c3); s = torch.where(f, -s, s)
    return s * torch.sqrt(d)
def extrude(d2, z, half, rnd=0.0):   # a 2D distance made `half` thick each way along z
    a, b = d2 + rnd, z.abs() - half + rnd; return torch.sqrt(a.clamp_min(0)**2 + b.clamp_min(0)**2) + torch.maximum(a, b).clamp_max(0) - rnd
def lathe(p, pts, c=(0, 0, 0)):   # a turned solid: its outline [(radius, y), ...] closed along the axis
    q = p - T(c); return poly2(torch.sqrt(q[:, 0]**2 + q[:, 2]**2 + 1e-12), q[:, 1], pts)
def pattee(x, y, s, waist=0.16, flare=0.30):   # the Order's cross, half-size s
    a, b = x.abs(), y.abs(); l, m = torch.maximum(a, b), torch.minimum(a, b); return torch.maximum(m - waist * s - flare * l, l - s)
# --- joining ----------------------------------------------------------------------------------
def su(a, b, k=0.02): h = (k - (a - b).abs()).clamp_min(0) / k; return torch.minimum(a, b) - h * h * k * 0.25
def ss(a, b, k=0.02): return -su(-a, b, k)   # a with b cut out
def si(a, b, k=0.02): return -su(-a, -b, k)
def un(*d): 
    r = d[0]
    for e in d[1:]: r = torch.minimum(r, e)
    return r
# --- placing ----------------------------------------------------------------------------------
def rot(p, c, deg, axis=1):   # work in a frame turned by deg round axis through c
    a = math.radians(-deg); q = p - T(c); i, j = [(1, 2), (2, 0), (0, 1)][axis]; o = q.clone()
    o[:, i] = q[:, i] * math.cos(a) - q[:, j] * math.sin(a); o[:, j] = q[:, i] * math.sin(a) + q[:, j] * math.cos(a); return o + T(c)
def mirror(p, axis=0): q = p.clone(); q[:, axis] = q[:, axis].abs(); return q
def polar(p, n, off=0.0):   # n copies round the y axis: carve one round +z
    a = torch.atan2(p[:, 0], p[:, 2]) + off; s = 2 * math.pi / n; k = torch.round(a / s); a = a - k * s; r = torch.sqrt(p[:, 0]**2 + p[:, 2]**2)
    return torch.stack([torch.sin(a) * r, p[:, 1], torch.cos(a) * r], -1)
def twist(p, turns_per_m): a = p[:, 1] * turns_per_m * 2 * math.pi; c, s = torch.cos(a), torch.sin(a); return torch.stack([p[:, 0] * c - p[:, 2] * s, p[:, 1], p[:, 0] * s + p[:, 2] * c], -1)
# --- surface life -----------------------------------------------------------------------------
def _h(i): 
    n = (i[:, 0] * 374761393 + i[:, 1] * 668265263 + i[:, 2] * 1274126177) & 0x7fffffff; n = ((n ^ (n >> 13)) * 1103515245 + 12345) & 0x7fffffff; return ((n ^ (n >> 16)) & 0xffff).float() / 65535.0
def noise(p):   # smooth, 0..1, about one bump per metre: noise(p * 30) is 3 cm bumps
    i = torch.floor(p); f = p - i; f = f * f * (3 - 2 * f); i = i.long(); r = 0
    for k in range(8):
        o = torch.tensor([k & 1, k >> 1 & 1, k >> 2], device=D); w = torch.where(o.bool(), f, 1 - f).prod(-1); r = r + w * _h(i + o)
    return r
def fbm(p, n=4): 
    r = 0; a = 0.5
    for k in range(n): r = r + a * noise(p); p = p * 2.03 + 7.7; a *= 0.5
    return r / (1 - 0.5**n)
def weather(f, chips=0.012, rough=0.0015, tool=0.0008, scale=1.0):   # rubbed and knocked edges, a stone surface, chisel strokes
    def g(p):
        d = f(p); q = p / scale
        d = d + chips * (fbm(q * 9.0, 3) - 0.42).clamp_min(0) * 1.6 + rough * (fbm(q * 45.0, 3) - 0.5) * 2
        return d + tool * torch.sin(q @ T([310.0, 190.0, 120.0]) + 5 * noise(q * 14)) * noise(q * 5 + 3)
    return g

# --- to a game piece --------------------------------------------------------------------------
def _ev(f, p, n=3_000_000): return torch.cat([f(p[i:i + n]) for i in range(0, len(p), n)])
def grad(f, p, e): 
    k = T([[1, -1, -1], [-1, -1, 1], [-1, 1, -1], [1, 1, 1]]); g = 0
    for i in range(4): g = g + k[i] * _ev(f, p + k[i] * e)[:, None]
    return g / (4 * e)
def mesh(f, lo, hi, res):
    from skimage.measure import marching_cubes
    lo, hi = np.array(lo, float), np.array(hi, float); h = (hi - lo).max() / res; n = np.ceil((hi - lo) / h).astype(int) + 1
    ax = [torch.arange(k, device=D) * h + lo[i] for i, k in enumerate(n)]; v = np.empty(n, np.float32); s = max(1, int(3e6 // (n[1] * n[2])))
    yz = torch.stack(torch.meshgrid(ax[1], ax[2], indexing="ij"), -1).reshape(-1, 2).float()
    for i in range(0, n[0], s):
        x = ax[0][i:i + s].float(); p = torch.cat([x.repeat_interleave(len(yz))[:, None], yz.repeat(len(x), 1)], -1); v[i:i + s] = f(p).reshape(len(x), n[1], n[2]).cpu().numpy()
    v[0], v[-1], v[:, 0], v[:, -1], v[:, :, 0], v[:, :, -1] = (np.maximum(a, h * .5) for a in (v[0], v[-1], v[:, 0], v[:, -1], v[:, :, 0], v[:, :, -1]))   # closed at the edges
    a, b, _, _ = marching_cubes(v, 0.0, spacing=(h, h, h)); return a + lo, b[:, ::-1].astype(np.int32), h
def _reduce(v, t, n):
    import pymeshlab
    m = pymeshlab.MeshSet(); m.add_mesh(pymeshlab.Mesh(v, t)); m.meshing_remove_connected_component_by_face_number(mincomponentsize=60)
    if m.current_mesh().face_number() > n: m.meshing_decimation_quadric_edge_collapse(targetfacenum=n, preservenormal=True, qualitythr=0.35, planarquadric=True, planarweight=0.0008)
    c = m.current_mesh(); return c.vertex_matrix().astype(np.float32), c.face_matrix().astype(np.uint32)
_raster = None
def _texels(uv, pos, idx, w):
    global _raster
    if _raster is None:
        from numba import njit
        @njit(cache=True)
        def go(uv, pos, idx, w, out, hit):
            for t in range(len(idx)):
                a, b, c = uv[idx[t, 0]] * w - .5, uv[idx[t, 1]] * w - .5, uv[idx[t, 2]] * w - .5
                A, B, C = pos[idx[t, 0]], pos[idx[t, 1]], pos[idx[t, 2]]
                d = (b[0] - a[0]) * (c[1] - a[1]) - (c[0] - a[0]) * (b[1] - a[1])
                if abs(d) < 1e-9: continue
                for y in range(max(0, int(min(a[1], b[1], c[1])) - 1), min(w - 1, int(max(a[1], b[1], c[1])) + 2) + 1):
                    for x in range(max(0, int(min(a[0], b[0], c[0])) - 1), min(w - 1, int(max(a[0], b[0], c[0])) + 2) + 1):
                        u = ((x - a[0]) * (c[1] - a[1]) - (c[0] - a[0]) * (y - a[1])) / d; v = ((b[0] - a[0]) * (y - a[1]) - (x - a[0]) * (b[1] - a[1])) / d; m = min(u, v, 1 - u - v)
                        if m > -0.08 and m > hit[y, x]:
                            hit[y, x] = m if m < 0 else 1.0; out[y, x] = A * (1 - u - v) + B * u + C * v
        _raster = go
    out = np.zeros((w, w, 3), np.float32); hit = np.full((w, w), -9.0, np.float32); _raster(uv.astype(np.float32), pos.astype(np.float32), idx.astype(np.int64), w, out, hit); return out, hit > -1
IMPORT = '[remap]\n\nimporter="texture"\ntype="CompressedTexture2D"\n\n[deps]\n\nsource_file="%s"\n\n[params]\n\ncompress/mode=2\ncompress/high_quality=true\ncompress/normal_map=%d\nmipmaps/generate=true\nprocess/fix_alpha_border=false\ndetect_3d/compress_to=0\n'
def save_png(res, a, normal=False):   # res://...png from a 0..1 or uint8 array, set to load small in video memory
    a = np.asarray(a); a = a if a.dtype == np.uint8 else (np.clip(a, 0, 1) * 255 + .5).astype(np.uint8); p = res.replace("res://", R); os.makedirs(os.path.dirname(p), exist_ok=True)
    Image.fromarray(a).save(p, optimize=False, compress_level=6)
    if not os.path.exists(p + ".import"): open(p + ".import", "w", newline="\n").write(IMPORT % (res, 1 if normal else 2))
def sculpt(name, f, lo, hi, res=256, tris=6000, tex=1024, paint_a=None, paint_b=None, gilt=None, ao=1.0, geo=170):   # geo: grid for the shape itself (raise it for thin parts, up to 300); the maps use res
    import xatlas; from scipy.ndimage import distance_transform_edt
    t0 = time.time(); v, t, h = mesh(f, lo, hi, min(res, geo)); hv = len(t); v, t = _reduce(v, t, tris); V = T(v); h *= min(res, geo) / res; t1 = time.time()
    n = torch.nn.functional.normalize(grad(f, V, h), dim=-1).cpu().numpy()
    at = xatlas.Atlas(); at.add_mesh(v, t, n); po = xatlas.PackOptions(); po.padding = 4; po.bilinear = True; at.generate(pack_options=po); vm, idx, uv = at[0]
    pos, hit = _texels(uv, v[vm], idx, tex); p = T(pos[hit]); size = float(max(np.array(hi) - np.array(lo)))
    for _ in range(4): g = grad(f, p, h * .5); p = p - (_ev(f, p)[:, None] * g / (g * g).sum(-1, keepdim=True).clamp_min(.05)).clamp(-3 * h, 3 * h)
    g = torch.nn.functional.normalize(grad(f, p, h * .35), dim=-1); occ = 0; w = 0
    for k, r in enumerate((.012, .03, .07, .15, .3)): s = .7**k; occ = occ + s * (1 - _ev(f, p + g * r * size) / (r * size)).clamp(0, 1); w += s
    a = torch.randn_like(g); a = torch.nn.functional.normalize(a - g * (a * g).sum(-1, keepdim=True), dim=-1); b = torch.cross(g, a, dim=-1); e = .012 * size
    conv = sum(_ev(f, p + q * e) for q in (a, -a, b, -b)) / (4 * e)
    fill = distance_transform_edt(~hit, return_distances=False, return_indices=True) if (~hit).any() else None
    def img(cols):
        o = np.zeros((tex, tex, len(cols)), np.float32)
        for i, c in enumerate(cols): o[..., i][hit] = c.float().cpu().numpy() if torch.is_tensor(c) else c
        return o[fill[0], fill[1]] if fill is not None else o
    col = lambda m: m(p).float().clamp(0, 1) if m else 0.0
    save_png(name + "_n.png", img([g[:, 0] * .5 + .5, g[:, 1] * .5 + .5, g[:, 2] * .5 + .5, (1 - ao * .95 * occ / w).clamp(0, 1)]))
    save_png(name + "_m.png", img([(conv * 1.6 + .5).clamp(0, 1), col(paint_a), col(paint_b), col(gilt)]))
    P = v[vm]; fn = np.cross(P[idx[:, 1]] - P[idx[:, 0]], P[idx[:, 2]] - P[idx[:, 0]])
    if (fn * n[vm][idx[:, 0]]).sum() < 0: idx = idx[:, ::-1]   # outside is the counter-clockwise side
    with open((name + ".obj").replace("res://", R), "w", newline="\n") as o:
        o.write("o piece\n" + "".join("v %.5f %.5f %.5f\n" % tuple(x) for x in v[vm]) + "".join("vt %.5f %.5f\n" % (x[0], 1 - x[1]) for x in uv) + "".join("vn %.3f %.3f %.3f\n" % tuple(x) for x in n[vm]))
        o.write("".join("f " + " ".join(f"{i+1}/{i+1}/{i+1}" for i in q) + "\n" for q in idx))
    print(f"{name}: carved {hv} triangles, game mesh {len(idx)}, maps {tex}, {time.time() - t0:.1f} s (shape {t1 - t0:.1f})", flush=True)
