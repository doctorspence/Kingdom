# Fits the Poly Haven scans (assets/quarry_mouth/polyhaven, CC0) to the Gullet's mouth.
#  shelf: namaqualand_cliff_02 mirrored into the mouth's metres, leaned a little forward, pressed back round the door frame and
#         cut open where the way goes in.  mountain: mountainside made lighter, to be placed several times by cliff.gd.
import os, numpy as np, pymeshlab
P = "F:/Kingdom-GulletMouth/assets/quarry_mouth/polyhaven/"
R = "F:/Kingdom-GulletMouth/assets/quarry_mouth/rock/"

def load(path):
    v, t, f = [], [], []
    for l in open(path):
        if l.startswith("v "): v.append([float(a) for a in l.split()[1:4]])
        elif l.startswith("vt "): t.append([float(a) for a in l.split()[1:3]])
        elif l.startswith("f "):
            c = [s.split("/") for s in l.split()[1:4]]
            f.append([[int(k[0]) - 1, int(k[1]) - 1 if len(k) > 1 and k[1] else 0] for k in c])
    return np.array(v), np.array(t) if t else np.zeros((1, 2)), np.array(f)

def smooth(a, b, x):
    u = np.clip((x - a) / (b - a), 0, 1); return u * u * (3 - 2 * u)

# The shelf is refitted column by column: every half metre of it is made to reach from the ground to the height wanted there,
# with its face standing out as far as wanted there; the scan's own broken detail rides on that. Three lengths of it overlap,
# from x -14 to +16, falling away to the right.
TOP = ([-14.5, -12, -9.6, -8, -6.6, -4.8, -3.2, -2, 0, 1.8, 3.4, 4.6, 8.6, 10, 11.4, 13, 14.6, 16.5], [4.4, 6.9, 6.1, 7.0, 5.9, 6.6, 5.6, 6.1, 5.5, 6.2, 5.4, 6.7, 6.6, 5.0, 5.9, 4.6, 5.0, 2.8])
FRONT = ([-14.5, -13, -11, -9.4, -7.8, -6, -4.6, -3.4, -2.5, 2.5, 3.4, 4.8, 6.2, 7.6, 9.2, 10.6, 12.4, 14, 16.5], [1.5, 3.0, 3.6, 2.6, 3.5, 2.7, 3.2, 2.9, 1.6, 1.6, 2.9, 3.3, 2.5, 2.6, 3.4, 3.9, 4.0, 3.4, 1.8])

def smooth(a, b, x):
    u = np.clip((x - a) / (b - a), 0, 1); return u * u * (3 - 2 * u)

# The shelf is refitted column by column: every half metre of it is made to reach from the ground to the height wanted there,
# with its face standing out as far as wanted there; the scan's own broken detail rides on that. Three lengths of it overlap,
# from x -14 to +16, falling away to the right.
TOP = ([-14.5, -12, -9.6, -8, -6.6, -4.8, -3.2, -2, 0, 1.8, 3.4, 4.6, 8.6, 10, 11.4, 13, 14.6, 16.5], [4.4, 6.9, 6.1, 7.0, 5.9, 6.6, 5.6, 6.1, 5.5, 6.2, 5.4, 6.7, 6.6, 5.0, 5.9, 4.6, 5.0, 2.8])
FRONT = ([-14.5, -13, -11, -9.4, -7.8, -6, -4.6, -3.4, -2.5, 2.5, 3.4, 4.8, 6.2, 7.6, 9.2, 10.6, 12.4, 14, 16.5], [.9, 2.3, 2.9, 2.0, 2.9, 2.1, 2.6, 2.3, 1.2, 1.2, 2.3, 2.7, 1.9, 2.0, 2.9, 3.4, 3.5, 2.9, 1.2])

def smooth(a, b, x):
    u = np.clip((x - a) / (b - a), 0, 1); return u * u * (3 - 2 * u)

def fit(v, xb):
    from scipy.ndimage import gaussian_filter1d
    q = []
    for x in xb:
        m = v[np.abs(v[:, 0] - x) < .45]
        q.append([np.percentile(m[:, 1], 98), np.percentile(m[:, 1], 2), np.percentile(m[:, 2], 95)] if len(m) > 20 else [np.nan] * 3)
    q = np.array(q)
    for k in range(3):
        ok = ~np.isnan(q[:, k]); q[:, k] = np.interp(xb, xb[ok], q[ok, k])
    return gaussian_filter1d(q, 1.6, axis=0, mode="nearest")

def placer(full, x0, x1, mirror, sink):
    """A function that puts the scan (or its collision mesh) between x0 and x1, fitted to the profiles above."""
    lo, hi = full[:, 0].min(), full[:, 0].max()
    def lay(v):
        v = v.copy(); u = (v[:, 0] - lo) / (hi - lo); v[:, 0] = x0 + (1 - u if mirror else u) * (x1 - x0); return v
    xb = np.arange(x0, x1 + .5, .5); q = fit(lay(full), xb)
    def place(v):
        v = lay(v); x = v[:, 0]
        top, bot, zf = (np.interp(x, xb, q[:, k]) for k in range(3))
        yr = (v[:, 1] - bot) / np.maximum(top - bot, 1.0)
        v[:, 1] = yr * (np.interp(x, *TOP) + .6) - .6
        v[:, 2] += np.interp(x, *FRONT) - zf + (.5 - np.clip(yr, 0, 1)) * .5 - sink
        w = smooth(3.6, 2.3, np.abs(x)) * smooth(6.8, 4.8, v[:, 1])   # round the door the face stays behind the lintels
        limit = .85 + .6 * smooth(3.8, 4.8, v[:, 1])
        v[:, 2] -= w * np.maximum(v[:, 2] - limit, 0) * .75
        return v
    return place

def cut(v, f):
    """Take the way in out of it: triangles wholly inside go, the rest are pulled to the edge of the hole."""
    hx, hy = 1.76, 3.66
    inside = (np.abs(v[:, 0]) < hx) & (v[:, 1] < hy)
    keep = ~inside[f].all(1)
    side = hx - np.abs(v[:, 0]); up = hy - v[:, 1]
    a = inside & (side <= up); b = inside & (side > up)
    v = v.copy(); v[a, 0] = np.where(v[a, 0] < 0, -hx, hx); v[b, 1] = hy
    return v, keep

def save(path, v, t, fv, ft):
    n = np.zeros_like(v); fn = np.cross(v[fv[:, 1]] - v[fv[:, 0]], v[fv[:, 2]] - v[fv[:, 0]])
    for k in range(3): np.add.at(n, fv[:, k], fn)
    n /= np.linalg.norm(n, axis=1)[:, None] + 1e-12
    with open(path, "w", newline="\n") as o:
        o.write("o piece\n" + "".join("v %.4f %.4f %.4f\n" % tuple(x) for x in v) + "".join("vt %.5f %.5f\n" % tuple(x) for x in t) + "".join("vn %.3f %.3f %.3f\n" % tuple(x) for x in n))
        o.write("".join("f " + " ".join("%d/%d/%d" % (a + 1, b + 1, a + 1) for a, b in zip(i, j)) + "\n" for i, j in zip(fv, ft)))

def lighter(src, out, tris):
    ms = pymeshlab.MeshSet(); ms.load_new_mesh(src)
    ms.meshing_decimation_quadric_edge_collapse_with_texture(targetfacenum=tris, preservenormal=True, planarquadric=True)
    ms.save_current_mesh(R + out + ".obj", save_textures=False, save_wedge_texcoord=True, save_vertex_color=False)
    lines = [l for l in open(R + out + ".obj") if not l.startswith(("mtllib", "usemtl"))]
    open(R + out + ".obj", "w", newline="\n").write("".join(lines))

CLIFF = P + "namaqualand_cliff_02/namaqualand_cliff_02"
lighter(CLIFF + ".obj", "_wing", 15000)
full = load(CLIFF + ".obj")[0]
#        x from, x to, mirrored, set back, mesh, collision mesh
PARTS = [(-10.3, 12.0, True, 0.0, CLIFF + ".obj", CLIFF + "_col.obj"),
         (-14.6, -6.4, False, .25, R + "_wing.obj", CLIFF + "_col.obj"),
         (8.2, 16.6, False, .2, R + "_wing.obj", CLIFF + "_col.obj")]
for out, col in (("shelf_scan", False), ("shelf_scan_col", True)):
    V, Tx, FV, FT = [], [], [], []
    nv = nt = 0
    for x0, x1, mirror, sink, mesh, cmesh in PARTS:
        v, t, f = load(cmesh if col else mesh)
        fv = f[:, :, 0]; ft = f[:, :, 1]
        if mirror:
            fv = fv[:, ::-1]; ft = ft[:, ::-1]
        v, keep = cut(placer(full, x0, x1, mirror, sink)(v), fv)
        fv, ft = fv[keep], ft[keep]
        if col:
            ft = np.zeros_like(fv); t = np.zeros((1, 2))
        V.append(v); Tx.append(t); FV.append(fv + nv); FT.append(ft + nt); nv += len(v); nt += len(t)
    v, t, fv, ft = (np.concatenate(a) for a in (V, Tx, FV, FT))
    save(R + out + ".obj", v, t, fv, ft)
    print(out, len(fv), v.min(0).round(2), v.max(0).round(2))
os.remove(R + "_wing.obj")

# The crag: the scan is deeply hollowed, so most of a copy would sit behind the old quarry face. Its large curve is taken out
# (the layered detail stays), which leaves a rocky panel that covers what is behind it.
def panel(out, tris):
    from scipy.ndimage import gaussian_filter, distance_transform_edt, map_coordinates
    lighter(P + "mountainside/mountainside.obj", out, tris)
    big = load(P + "mountainside/mountainside.obj")[0]
    h = .25; lo = big[:, :2].min(0) - .5; n = np.ceil((big[:, :2].max(0) - lo + .5) / h).astype(int) + 1
    front = np.full(n, -1e9); i = ((big[:, :2] - lo) / h).round().astype(int); np.maximum.at(front, (i[:, 0], i[:, 1]), big[:, 2])
    empty = front < -1e8; j = distance_transform_edt(empty, return_distances=False, return_indices=True); front = gaussian_filter(front[j[0], j[1]], .9 / h)
    lines = open(R + out + ".obj").read().split("\n")
    for k, l in enumerate(lines):
        if l.startswith("v "):
            x, y, z = (float(a) for a in l.split()[1:4])
            d = z - map_coordinates(front, [[(x - lo[0]) / h], [(y - lo[1]) / h]], order=1, mode="nearest")[0]
            d = d if d > 0 else -.55 * (1 - np.exp(d / .55))
            lines[k] = "v %.4f %.4f %.4f" % (x, y, d)
    open(R + out + ".obj", "w", newline="\n").write("\n".join(l for l in lines if not l.startswith("vn ")) )
    v, t, f = load(R + out + ".obj"); save(R + out + ".obj", v, t, f[:, :, 0], f[:, :, 1])
    print(out, len(f), v.min(0).round(2), v.max(0).round(2))
    return v

panel("crag_panel", 18000)
panel("crag_panel_lo", 9000)
