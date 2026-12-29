"""Game meshes for the ground before the Gullet:
 - rubble_a..e: broken angular stones, cut from two Poly Haven boulders (CC0, assets/CREDITS.md): thinned to a few
   faces and knocked into shape; the game lights them face by face and lays the rock texture round them;
 - scan_c: a light copy of the boulder with its own maps, for the bedrock slabs and the half-buried boulders;
  python tools/keep/keep.py py tools/gullet_mouth/ground_stones.py"""
import os
from sculpt import R
import numpy as np
import pymeshlab

D = "res://assets/quarry_mouth/ground/"
PH = R + "assets/quarry_mouth/polyhaven/"
TMP = "F:/Kingdom-GulletMouth-user/scripts/tmp_ground"
os.makedirs(TMP, exist_ok=True)


def light(v, uv, f, tris, name, wide):
    """Weld by place (keeping each triangle's texture corners), thin it out, centre it and make it `wide` across."""
    q, inv = np.unique(np.round(v, 5), axis=0, return_inverse=True)
    F = inv.reshape(-1)[f]
    ok = (F[:, 0] != F[:, 1]) & (F[:, 1] != F[:, 2]) & (F[:, 0] != F[:, 2])
    from PIL import Image
    Image.new('RGB', (8, 8)).save(TMP + '/t.png')
    open(TMP + '/m.mtl', 'w').write('newmtl a\nmap_Kd t.png\n')
    with open(TMP + '/m.obj', 'w', newline='\n') as o:
        o.write('mtllib m.mtl\n' + ''.join('v %.6f %.6f %.6f\n' % tuple(x) for x in q) + ''.join('vt %.6f %.6f\n' % tuple(x) for x in uv) + 'usemtl a\n')
        o.write(''.join('f ' + ' '.join(f'{x+1}/{y+1}' for x, y in zip(g, h)) + '\n' for g, h in zip(F[ok], f[ok])))
    ms = pymeshlab.MeshSet()
    ms.load_new_mesh(TMP + '/m.obj')
    ms.apply_filter('meshing_decimation_quadric_edge_collapse_with_texture', targetfacenum=tris, qualitythr=0.3, preserveboundary=True, boundaryweight=1.0, extratcoordw=1.0, preservenormal=True)
    ms.compute_normal_per_vertex()
    c = ms.current_mesh()
    V = c.vertex_matrix().copy()
    N = c.vertex_normal_matrix().copy()
    N /= np.linalg.norm(N, axis=1, keepdims=True) + 1e-9
    T = c.face_matrix()
    W = c.wedge_tex_coord_matrix()
    lo, hi = V.min(0), V.max(0)
    V = (V - (lo + hi) / 2) * (wide / max(hi[0] - lo[0], hi[2] - lo[2]))
    key = np.column_stack([T.reshape(-1), np.round(W * 32768).astype(int)])
    k, first, ix = np.unique(key, axis=0, return_index=True, return_inverse=True)
    V, N, uvs, ix = V[k[:, 0]], N[k[:, 0]], W[first], ix.reshape(-1, 3)
    with open((D + name + ".obj").replace("res://", R), 'w', newline='\n') as o:
        o.write('o piece\n' + ''.join('v %.4f %.4f %.4f\n' % tuple(x) for x in V) + ''.join('vt %.5f %.5f\n' % tuple(x) for x in uvs) + ''.join('vn %.3f %.3f %.3f\n' % tuple(x) for x in N))
        o.write(''.join('f ' + ' '.join(f'{i+1}/{i+1}/{i+1}' for i in t) + '\n' for t in ix))
    print(name, len(f), '->', len(ix), 'size', np.ptp(V, axis=0).round(2), flush=True)


def read_obj(p):
    v, uv, f = [], [], []
    for l in open(p):
        s = l.split()
        if not s:
            continue
        if s[0] == 'v':
            v.append(s[1:4])
        elif s[0] == 'vt':
            uv.append(s[1:3])
        elif s[0] == 'f':
            f.append([int(x.split('/')[0]) - 1 for x in s[1:4]])
    return np.array(v, float), np.array(uv, float), np.array(f)




def rubble(src, name, tris, seed, squash, cuts):
    """A boulder thinned to a few faces and broken off along flat planes, 1 m wide."""
    v, uv, f = read_obj(PH + f"{src}/{src}.obj")
    q, inv = np.unique(np.round(v, 5), axis=0, return_inverse=True)
    lo, hi = q.min(0), q.max(0)
    q = (q - (lo + hi) / 2) / (hi - lo) * np.array(squash)
    r = np.random.default_rng(seed)
    for i in range(cuts):   # whatever stands past a plane is pushed back onto it: a broken face
        n = r.normal(size=3)
        n /= np.linalg.norm(n)
        d = np.quantile(q @ n, r.uniform(.66, .86))
        q = q - n * np.maximum(q @ n - d, 0)[:, None]
    ms = pymeshlab.MeshSet()
    ms.add_mesh(pymeshlab.Mesh(q, inv.reshape(-1)[f]))
    ms.meshing_decimation_quadric_edge_collapse(targetfacenum=tris, qualitythr=0.3)
    ms.meshing_remove_unreferenced_vertices()
    c = ms.current_mesh()
    V, T = c.vertex_matrix(), c.face_matrix()
    V = V / max(np.ptp(V[:, 0]), np.ptp(V[:, 2]))
    A = np.cross(V[T[:, 1]] - V[T[:, 0]], V[T[:, 2]] - V[T[:, 0]])
    N = np.zeros_like(V)
    for i in range(3):
        np.add.at(N, T[:, i], A)
    N /= np.linalg.norm(N, axis=1, keepdims=True) + 1e-12
    with open((D + name + ".obj").replace("res://", R), "w", newline="\n") as o:
        o.write("o piece\n" + "".join("v %.4f %.4f %.4f\n" % tuple(x) for x in V) + "".join("vn %.3f %.3f %.3f\n" % tuple(x) for x in N))
        o.write("".join("f " + " ".join(f"{i+1}//{i+1}" for i in t) + "\n" for t in T))
    print(name, len(T), np.ptp(V, axis=0).round(2), flush=True)


B5, B1 = "namaqualand_boulder_05", "boulder_01"
rubble(B5, "rubble_a", 22, 3, (1.0, .62, .8), 7)
rubble(B1, "rubble_b", 24, 8, (1.0, .5, .65), 6)
rubble(B1, "rubble_c", 40, 15, (1.0, .7, .85), 8)
rubble(B5, "rubble_d", 44, 21, (1.0, .42, .75), 7)
rubble(B1, "rubble_e", 110, 34, (1.0, .68, .8), 9)

v, uv, f = read_obj(PH + "boulder_01/boulder_01.obj")
light(v, uv, f, 420, "scan_c", 1.0)



def roots(tris):
    """The raised roots of the pine_roots scan without its mat of soil: the mat's own height (the scan opened by a filter wider
    than a root) is taken away, what still stands proud is kept, thinned, and made 3.6 m long and thick."""
    import json
    P = PH + "pine_roots/"
    g = json.load(open(P + "pine_roots.gltf"))
    data = open(P + "pine_roots.bin", "rb").read()

    def acc(i):
        a = g["accessors"][i]
        kind = {5126: "<f4", 5123: "<u2", 5125: "<u4"}[a["componentType"]]
        n = {"SCALAR": 1, "VEC2": 2, "VEC3": 3}[a["type"]]
        at = g["bufferViews"][a["bufferView"]].get("byteOffset", 0) + a.get("byteOffset", 0)
        return np.frombuffer(data, kind, a["count"] * n, at).reshape(-1, n)

    pr = g["meshes"][0]["primitives"][0]
    v = acc(pr["attributes"]["POSITION"]).astype(float).copy()
    uv = acc(pr["attributes"]["TEXCOORD_0"]).astype(float).copy()
    uv[:, 1] = 1.0 - uv[:, 1]   # OBJ counts v from the bottom
    f = acc(pr["indices"]).reshape(-1, 3).astype(np.int64)
    cell = 0.008
    ij = ((v[:, [0, 2]] - v[:, [0, 2]].min(0)) / cell).astype(int)
    h = np.full(ij.max(0) + 1, -np.inf)
    np.maximum.at(h, (ij[:, 0], ij[:, 1]), v[:, 1])
    view = np.lib.stride_tricks.sliding_window_view

    def filt(a, k, fn):
        return fn(view(np.pad(a, k // 2, mode="edge"), (k, k)), axis=(2, 3))

    for _ in range(4):   # fill the cells no vertex fell in
        h = np.where(np.isfinite(h), h, filt(h, 3, np.max))
    h = np.where(np.isfinite(h), h, v[:, 1].min())
    base = filt(filt(h, 11, np.min), 11, np.max)
    base = filt(base, 5, np.mean)
    v[:, 1] -= base[ij[:, 0], ij[:, 1]]
    keep = f[(v[f, 1].mean(1) > 0.008)]
    # the big joined pieces only
    q, inv = np.unique(np.round(v, 5), axis=0, return_inverse=True)
    w = inv.reshape(-1)[keep]
    lab = np.arange(len(q))
    while True:
        new = lab.copy()
        low = new[w].min(1)
        for k in range(3):
            np.minimum.at(new, w[:, k], low)
        new = new[new]
        if np.array_equal(new, lab):
            break
        lab = new
    part = lab[w[:, 0]]
    ids, count = np.unique(part, return_counts=True)
    keep = keep[np.isin(part, ids[count > count.max() * 0.08])]
    used, keep = np.unique(keep, return_inverse=True)
    keep = keep.reshape(-1, 3)
    v, uv = v[used], uv[used]
    v[:, 1] = np.maximum(v[:, 1], 0.0) * 2.8 - 0.012   # thick; its rim a little under the ground
    wide = max(np.ptp(v[:, 0]), np.ptp(v[:, 2]))
    light(v, uv, keep, tris, "root", wide)   # light() centres it and keeps its size
    p = (D + "root.obj").replace("res://", R)
    rows = open(p).read().split("\n")
    low = min(float(r.split()[2]) for r in rows if r.startswith("v "))
    k = 3.6 / wide
    for i, r in enumerate(rows):
        if r.startswith("v "):   # 3.6 m long, the rim back at y -0.025
            x, y, z = (float(n) for n in r.split()[1:4])
            rows[i] = "v %.4f %.4f %.4f" % (x * k, (y - low) * 1.2 - 0.025, z * k)
    open(p, "w", newline="\n").write("\n".join(rows))
    print("root tallest", max(float(r.split()[2]) for r in rows if r.startswith("v ")))


roots(2600)
