# Bakes the Poly Haven scans (assets/quarry_mouth/polyhaven, CC0) into the Gullet mouth's crag, in the mouth's own metres:
#   shelf.obj    the low blocky wall the door is cut through (namaqualand_cliff_02, three lengths)
#   crag.obj     the upright blocky face set back behind it (the same scan, two lengths)
#   crag_far.obj the dark layered rock high above (mountainside)
#   rock_col.obj what you bump into
# Every length is refitted column by column to the heights and depths given below, and the doorway and the boarded opening
# are clipped out of the triangles themselves.
import numpy as np, pymeshlab
from scipy.ndimage import gaussian_filter, gaussian_filter1d, distance_transform_edt, map_coordinates
P = "F:/Kingdom-GulletMouth/assets/quarry_mouth/polyhaven/"
R = "F:/Kingdom-GulletMouth/assets/quarry_mouth/rock/"
CLIFF = P + "namaqualand_cliff_02/namaqualand_cliff_02"
MOUNT = P + "mountainside/mountainside"
# nothing of the rock may be in these (x from, x to, y from, y to, z from, z to)
HOLES = [(-1.92, 1.92, -2.0, 4.2, -5.0, 3.0), (5.0, 8.0, 7.05, 9.55, -.3, 5.0)]

def smooth(a, b, x):
    u = np.clip((x - a) / (b - a), 0, 1); return u * u * (3 - 2 * u)

def load(path):
    v, t, f = [], [], []
    for l in open(path):
        if l.startswith("v "): v.append([float(a) for a in l.split()[1:4]])
        elif l.startswith("vt "): t.append([float(a) for a in l.split()[1:3]])
        elif l.startswith("f "):
            c = [s.split("/") for s in l.split()[1:4]]
            f.append([[int(k[0]) - 1, int(k[1]) - 1 if len(k) > 1 and k[1] else 0] for k in c])
    v, f = np.array(v), np.array(f)
    return v, (np.array(t) if t else np.zeros((1, 2))), f

def lighter(src, tris):
    if tris is None: return load(src)
    ms = pymeshlab.MeshSet(); ms.load_new_mesh(src)
    ms.meshing_decimation_quadric_edge_collapse_with_texture(targetfacenum=tris, preservenormal=True, planarquadric=True)
    ms.save_current_mesh(R + "_tmp.obj", save_textures=False, save_wedge_texcoord=True, save_vertex_color=False)
    return load(R + "_tmp.obj")

def corners(v, t, f, mirror=False):
    """Triangles as (n, 3, 5): place and picture coordinates of each corner."""
    q = np.concatenate([v[f[:, :, 0]], t[f[:, :, 1] if len(t) > 1 else np.zeros_like(f[:, :, 0])]], -1)
    return q[:, ::-1] if mirror else q

def split(poly, ax, limit, sign):
    """The part of a polygon on each side of a plane: (beyond the plane, this side of it)."""
    out, inn = [], []
    for i in range(len(poly)):
        a, b = poly[i], poly[(i + 1) % len(poly)]
        da, db = (a[ax] - limit) * sign, (b[ax] - limit) * sign
        (out if da >= 0 else inn).append(a)
        if (da >= 0) != (db >= 0):
            m = a + (b - a) * (da / (da - db)); out.append(m); inn.append(m)
    return out, inn

def clip(q, box):
    x0, x1, y0, y1, z0, z1 = box
    lo = q[:, :, :3].min(1); hi = q[:, :, :3].max(1)
    hit = (hi[:, 0] > x0) & (lo[:, 0] < x1) & (hi[:, 1] > y0) & (lo[:, 1] < y1) & (hi[:, 2] > z0) & (lo[:, 2] < z1)
    keep = [q[~hit]]
    extra = []
    for tri in q[hit]:
        rest = list(tri)
        for ax, limit, sign in ((0, x0, -1), (0, x1, 1), (1, y0, -1), (1, y1, 1), (2, z0, -1), (2, z1, 1)):
            out, rest = split(rest, ax, limit, sign)
            for i in range(1, len(out) - 1):
                c = np.array([out[0], out[i], out[i + 1]])
                if np.linalg.norm(np.cross(c[1, :3] - c[0, :3], c[2, :3] - c[0, :3])) > 2e-4: extra.append(c)
            if len(rest) < 3: break
    if extra: keep.append(np.array(extra))
    return np.concatenate(keep)

def save(name, q, uv=True):
    for h in HOLES: q = clip(q, h)
    p = q[:, :, :3].reshape(-1, 3)
    u, inv = np.unique(np.round(p, 4), axis=0, return_inverse=True); fv = inv.reshape(-1, 3)
    good = (fv[:, 0] != fv[:, 1]) & (fv[:, 1] != fv[:, 2]) & (fv[:, 0] != fv[:, 2]); fv = fv[good]; q = q[good]
    n = np.zeros_like(u); fn = np.cross(u[fv[:, 1]] - u[fv[:, 0]], u[fv[:, 2]] - u[fv[:, 0]])
    for k in range(3): np.add.at(n, fv[:, k], fn)
    n /= np.linalg.norm(n, axis=1)[:, None] + 1e-12
    t = q[:, :, 3:5].reshape(-1, 2) if uv else np.zeros((1, 2))
    ut, it = np.unique(np.round(t, 5), axis=0, return_inverse=True); ft = it.reshape(-1, 3) if uv else np.zeros_like(fv)
    with open(R + name + ".obj", "w", newline="\n") as o:
        o.write("o piece\n" + "".join("v %.4f %.4f %.4f\n" % tuple(x) for x in u) + "".join("vt %.5f %.5f\n" % tuple(x) for x in ut) + "".join("vn %.3f %.3f %.3f\n" % tuple(x) for x in n))
        o.write("".join("f " + " ".join("%d/%d/%d" % (a + 1, b + 1, a + 1) for a, b in zip(i, j)) + "\n" for i, j in zip(fv, ft)))
    print(name, len(fv), u.min(0).round(2), u.max(0).round(2))

class Source:
    """A scan measured: the large curve of its front (taken out, so its depth can be set), and each column's foot and top."""
    def __init__(self, path):
        v = load(path + ".obj")[0]; h = .25
        self.lo = v[:, :2].min(0) - .5; n = np.ceil((v[:, :2].max(0) - self.lo + .5) / h).astype(int) + 1
        front = np.full(n, -1e9); i = ((v[:, :2] - self.lo) / h).round().astype(int); np.maximum.at(front, (i[:, 0], i[:, 1]), v[:, 2])
        j = distance_transform_edt(front < -1e8, return_distances=False, return_indices=True)
        self.front = gaussian_filter(front[j[0], j[1]], .9 / h); self.h = h; self.x = (v[:, 0].min(), v[:, 0].max())
        self.xb = np.arange(self.x[0], self.x[1] + .4, .4); q = []
        for x in self.xb:
            m = v[np.abs(v[:, 0] - x) < .4]
            q.append([np.percentile(m[:, 1], 2), np.percentile(m[:, 1], 98)] if len(m) > 20 else [np.nan] * 2)
        q = np.array(q)
        for k in range(2):
            ok = ~np.isnan(q[:, k]); q[:, k] = np.interp(self.xb, self.xb[ok], q[ok, k])
        self.col = gaussian_filter1d(q, 1.5, axis=0, mode="nearest")

    def depth(self, v):
        d = v[:, 2] - map_coordinates(self.front, [(v[:, 0] - self.lo[0]) / self.h, (v[:, 1] - self.lo[1]) / self.h], order=1, mode="nearest")
        return np.where(d > 0, d, -.55 * (1 - np.exp(np.minimum(d, 0) / .55)))

def cropped(v, f, a, b):
    """The faces wholly inside the scan's own x from a to b."""
    return f[((v[f[:, :, 0], 0] >= a) & (v[f[:, :, 0], 0] <= b)).all(1)]

def timbers(q):
    """Press the face back where the leaning baulks (left) and the long prop (right) stand, so both are free to the ground."""
    x, y, z = q[:, 0], q[:, 1], q[:, 2].copy()
    for x0, x1, at0, per_m in ((-7.0, -3.5, 2.05, .29), (2.3, 4.4, 1.55, .23)):
        w = smooth(x0 - .7, x0, x) * smooth(x1 + .7, x1, x) * smooth(7.0, 6.0, y)
        z -= w * np.maximum(z - (at0 - per_m * np.maximum(y, 0)), 0) * .92
    q[:, 2] = z
    return q

def fitted(src, v, x0, x1, mirror, bottom, top, front, lean, crown, crop=None, deep=9.0):
    """The scan between x0 and x1: from `bottom` to `top`, its face at `front`, leaning back by `lean` a metre above 2 m and
    rounding back by `crown` metres at its top, with its own broken detail standing on that."""
    d = src.depth(v)
    a, b = crop or src.x
    d = np.clip(d, -deep, deep)
    u = (v[:, 0] - a) / (b - a); x = x0 + (1 - u if mirror else u) * (x1 - x0)
    foot, head = (np.interp(v[:, 0], src.xb, src.col[:, k]) for k in (0, 1))
    yr = (v[:, 1] - foot) / np.maximum(head - foot, 1.5)
    y = np.interp(x, *bottom) + yr * (np.interp(x, *top) - np.interp(x, *bottom))
    z = np.interp(x, *front) + d - lean * np.maximum(y - 2.0, 0) - crown * np.clip((yr - .8) / .2, 0, 1.3) ** 2
    return np.stack([x, y, z], -1)

SHELF_TOP = ([-15.5, -13, -11, -9.6, -8.4, -6.6, -5.4, -3.8, -2.6, -1.6, 0, 2, 3.4, 4.6, 8.6, 10, 11.4, 13, 14.6, 16.6], [4.6, 5.5, 5.2, 6.0, 5.8, 6.1, 5.7, 6.0, 5.6, 5.8, 5.5, 6.2, 5.6, 6.95, 6.95, 5.6, 5.0, 4.8, 4.6, 3.2])
SHELF_FRONT = ([-15.5, -13, -11, -9.4, -7.8, -6, -4.6, -3.4, -2.6, 2.6, 3.4, 4.8, 6.2, 8, 9.2, 10.6, 12.4, 14, 16.6], [1.6, 2.8, 3.1, 2.5, 2.8, 2.3, 2.0, 1.6, .9, .9, 1.4, 2.3, 1.7, 2.0, 3.0, 4.0, 4.1, 3.9, 2.8])
FOOT = ([-20, 20], [-.7, -.7])
# the piece of the scan used (its own x), x from, x to, mirrored, set back, triangles of the whole scan it is cut from
SHELF = [((-10.1, .4), -1.9, 12.0, True, 0.0, 44000),     # right of the door: its broken blocks
         ((-5.4, 3.6), -11.2, -1.3, False, -.05, 44000),  # left of the door: the upright, squarely jointed middle
         ((-8.0, 1.0), -15.6, -9.6, True, .3, 24000),
         ((-10.1, -1.0), 8.2, 16.8, False, -.1, 24000)]   # the broken end over the old quarry's bench
# the face behind it: x from, x to, mirrored, triangles, top, face
CRAG = [(-15.5, 4.0, False, 32000, ([-16, -13, -10.5, -8, -5.5, -3, 0, 4], [9.5, 13.5, 11.8, 14.0, 12.0, 13.2, 11.6, 12.6]),
            ([-16, -12, -9, -6, -3, 0, 4], [.1, .8, .35, .7, .2, .35, .3])),
        (-.5, 17.5, True, 32000, ([-1, 2, 4.5, 6.5, 9, 11.5, 14, 17.5], [12.0, 13.0, 11.4, 12.4, 13.6, 11.2, 12.2, 8.5]),
            ([-.5, 2.5, 4.2, 9, 10.5, 13, 17.5], [.35, .5, .95, .95, .5, .8, .2]))]
CRAG_FOOT = ([-20, 20], [4.0, 4.0])

cliff = Source(CLIFF)
shelf, col = [], []
cv, ct, cf = load(CLIFF + "_col.obj")
for crop, x0, x1, mirror, sink, tris in SHELF:
    fr = (SHELF_FRONT[0], [a - sink for a in SHELF_FRONT[1]])
    args = (x0, x1, mirror, FOOT, SHELF_TOP, fr, .16, .7, crop, .75)
    v, t, f = lighter(CLIFF + ".obj", tris); shelf.append(corners(timbers(fitted(cliff, v, *args)), t, cropped(v, f, *crop), mirror))
    col.append(corners(timbers(fitted(cliff, cv, *args)), ct, cropped(cv, cf, *crop), mirror))
save("shelf", np.concatenate(shelf))
crag = []
for x0, x1, mirror, tris, top, front in CRAG:
    args = (x0, x1, mirror, CRAG_FOOT, top, front, .02, .7)
    v, t, f = lighter(CLIFF + ".obj", tris); crag.append(corners(fitted(cliff, v, *args), t, f, mirror))
    col.append(corners(fitted(cliff, cv, *args), ct, cf, mirror))
save("crag", np.concatenate(crag))

# the dark rock above: x, height of its middle, face z, width, height, mirrored, yaw, roll
FAR = [(-11.5, 14.0, .0, 1.05, .95, False, 6, -12), (-2.5, 15.0, -.05, 1.0, .9, True, -3, 9), (6.5, 14.6, .0, 1.05, .9, False, 2, -8), (14.5, 12.5, -.05, .9, 1.0, True, -12, 12)]
mount = Source(MOUNT)
mv, mt, mf = lighter(MOUNT + ".obj", 8000)
kv, kt, kf = load(MOUNT + "_col.obj")
far = []
for x, y, z, sx, sy, mirror, yaw, roll in FAR:
    def lay(v):
        q = np.stack([v[:, 0] * (-sx if mirror else sx), (v[:, 1] - 5.26) * sy, mount.depth(v) * 1.3], -1)
        for ang, i, j in ((roll, 0, 1), (yaw, 2, 0)):
            c, s = np.cos(np.radians(ang)), np.sin(np.radians(ang)); a, b = q[:, i].copy(), q[:, j].copy(); q[:, i] = a * c - b * s; q[:, j] = a * s + b * c
        return q + np.array([x, y, z])
    far.append(corners(lay(mv), mt, mf, mirror)); col.append(corners(lay(kv), kt, kf, mirror))
save("crag_far", np.concatenate(far))
save("rock_col", np.concatenate(col), uv=False)
tri = load(R + "rock_col.obj"); w = tri[0][tri[2][:, :, 0]].reshape(-1, 3)
x, y, z = w[:, 0], w[:, 1], w[:, 2]
print("collision points: in the doorway %d, in the way out %d, in the hounds' ring %d, under the baulks' feet %d" % (
    ((abs(x) < 1.9) & (y < 4.18) & (z > -3.9)).sum(), ((abs(x) < 2.6) & (z > 1.2)).sum(), ((np.hypot(x - 8, z - 6) < 2.6) & (y < 2.5)).sum(), ((x > -6.5) & (x < -4) & (y < 1) & (z > 2.3)).sum()))
import os
for e in ("_tmp.obj", "_tmp.obj.mtl"):
    if os.path.exists(R + e): os.remove(R + e)
