# Carved backing behind the scanned crag (rock_scans.py): the walls of the opening and the fill of the gap in the old cliff.
# Mouth metres (+x right, y up, +z out).
# python tools/keep/keep.py py tools/gullet_mouth/rock.py [core_door core_gap]
import os, sys, math, numpy as np, torch
sys.path.insert(0, "F:/Kingdom-GulletMouth/tools/keep")
from sculpt import *
from sculpt import _h, _reduce, T, D
R = "res://assets/quarry_mouth/rock/"
ROOT = "F:/Kingdom-GulletMouth/"

def interp(x, pts):
    xs = T([a for a, _ in pts]); ys = T([b for _, b in pts])
    i = torch.searchsorted(xs, x.contiguous()).clamp(1, len(pts) - 1)
    t = ((x - xs[i - 1]) / (xs[i] - xs[i - 1])).clamp(0, 1)
    return ys[i - 1] + (ys[i] - ys[i - 1]) * t

def cells3(p, size, seed):
    """Jointed blocks: which block (3 randoms), distance from its joint in metres, place inside it."""
    s = T(size); q = p / s; i = torch.floor(q).long()
    f1 = torch.full((len(p),), 1e9, device=D); f2 = f1.clone(); site = torch.zeros_like(q); cid = torch.zeros_like(i)
    for k in range(27):
        o = torch.tensor([k % 3 - 1, k // 3 % 3 - 1, k // 9 - 1], device=D); c = i + o
        j = torch.stack([_h(c + seed), _h(c + seed + 17), _h(c + seed + 41)], -1)
        st = c + .15 + .7 * j
        d = ln((q - st) * s)
        m = d < f1
        f2 = torch.where(m, f1, torch.minimum(f2, d))
        f1 = torch.where(m, d, f1); site = torch.where(m[:, None], st, site); cid = torch.where(m[:, None], c, cid)
    rel = (q - site) * s
    return [_h(cid + seed + 71), _h(cid + seed + 97), _h(cid + seed + 131)], (f2 - f1) * .5, rel

def warp3(p, amp, freq):
    return p + amp * torch.stack([noise(p * freq) - .5, noise(p * freq + 31.7) - .5, noise(p * freq + 77.1) - .5], -1) * 2

def blocks(p, size, seed, amp, tilt, joint):
    h, edge, rel = cells3(p, size, seed)
    fade = (edge / joint).clamp(0, 1); fade = fade * (2 - fade)
    off = amp * (h[0] - .5) + tilt * ((h[1] - .5) * rel[:, 0] + (h[2] - .5) * rel[:, 1] * .7)
    return off * fade - (1 - fade) * amp * .12

def fracture(p):
    """How far the face stands out (+) or is cut back (-): big jointed blocks, smaller ones, beds, joints."""
    w = warp3(p, .45, .55); w2 = warp3(w, .14, 2.1)
    lean = w2.clone(); lean[:, 0] = w2[:, 0] + w2[:, 1] * .16          # joints lean a little
    o = blocks(lean, (1.7, 3.1, 1.9), 5, .85, .55, .13)
    o = o + blocks(lean, (.72, 1.05, .8), 23, .34, .50, .07)
    o = o + blocks(warp3(w2, .08, 5.0), (.30, .34, .32), 57, .09, .40, .04)
    # beds: thin recessed partings, some strong, some missing
    y = w[:, 1] + w[:, 0] * .05
    k = torch.floor(y / .95); f = (y / .95 - k - .5) * .95
    on = _h(torch.stack([k.long(), k.long() * 3 + 1, k.long() * 7 + 2], -1))
    o = o - .16 * on * torch.exp(-(f / .055) ** 2) + .10 * (_h(torch.stack([k.long() + 9, k.long(), k.long()], -1)) - .5)
    # a few deep vertical fractures
    u = w[:, 0] + w[:, 1] * .12 + (noise(p * 1.3) - .5) * .5
    k = torch.floor(u / 2.6); c = _h(torch.stack([k.long(), k.long() + 5, k.long() * 11], -1))
    g = (u / 2.6 - k - .2 - .6 * c) * 2.6
    o = o - .38 * torch.exp(-(g / .085) ** 2) * (noise(p * T([.3, .5, .3]) + 11) * 2 - .4).clamp(0, 1)
    return o

def fine(p):
    return .07 * (fbm(p * 2.3, 3) - .5) * 2 + .024 * (fbm(p * 9.0, 3) - .5) * 2 + .05 * (fbm(p * 5.0, 3) - .55).clamp_min(0) * 2

def crown(p, ytop):
    """A broken top: blocks of different height."""
    q = p.clone(); q[:, 1] = 0
    h, edge, rel = cells3(warp3(q, .35, .8), (1.25, 1.0, 1.0), 201)
    return ytop + (h[0] - .5) * 1.1 + (h[1] - .5) * rel[:, 0] * .5 + (h[2] - .65) * rel[:, 2] * .6 - (1 - (edge / .09).clamp(0, 1)) * .22

def collision(name, tris=2500, clear=True):
    import pymeshlab
    v = []; f = []
    for l in open(ROOT + "assets/quarry_mouth/rock/" + name + ".obj"):
        if l.startswith("v "): v.append([float(a) for a in l.split()[1:4]])
        elif l.startswith("f "): f.append([int(a.split("/")[0]) - 1 for a in l.split()[1:4]])
    m = pymeshlab.MeshSet(); m.add_mesh(pymeshlab.Mesh(np.array(v), np.array(f, np.int32)))
    m.meshing_merge_close_vertices(); m.meshing_decimation_quadric_edge_collapse(targetfacenum=tris, preservenormal=True, planarquadric=True)
    c = m.current_mesh(); v = c.vertex_matrix().copy(); f = c.face_matrix()
    if clear:
        inside = (np.abs(v[:, 0]) < 1.72) & (v[:, 1] < 3.6) & (v[:, 2] < 3.0)
        side = 1.72 - np.abs(v[:, 0]); up = 3.6 - v[:, 1]
        sx = inside & (side <= up); sy = inside & (side > up)
        v[sx, 0] = np.where(v[sx, 0] < 0, -1.72, 1.72); v[sy, 1] = 3.6
    with open(ROOT + "assets/quarry_mouth/rock/" + name + "_col.obj", "w", newline="\n") as o:
        o.write("o col\n" + "".join("v %.3f %.3f %.3f\n" % tuple(x) for x in v) + "".join("f %d %d %d\n" % tuple(x + 1) for x in f))

def unused_maps(name):   # the backing wears rock_face_03 by world position: the sculptor's maps are not used
    for k in "nm":
        for e in ("", ".import"):
            p = ROOT + "assets/quarry_mouth/rock/%s_%s.png%s" % (name, k, e)
            if os.path.exists(p): os.remove(p)

# ---- the backing ----------------------------------------------------------------------------
def core_door(p):
    x, y, z = p[:, 0], p[:, 1], p[:, 2]
    o = fracture(p); n = fine(p)
    zf = .02 - (y - 4.6).clamp_min(0) * .3
    d = torch.maximum(z - zf - o * .35, y - crown(p, T(5.7)) * 1.0) + n
    d = torch.maximum(d, z - .12)
    d = torch.maximum(d, torch.maximum(-3.9 - z, -.55 - y))
    d = torch.maximum(d, x.abs() - 4.4 + o * .5)
    hole = torch.maximum(torch.maximum(x.abs() - 1.74, y - 3.64), -9.2 - z)
    return torch.maximum(d, -hole + (fbm(p * 6.0, 2) - .5) * .03 * (hole > -.02))

def core_gap(p):
    x, y, z = p[:, 0], p[:, 1], p[:, 2]
    o = fracture(p); n = fine(p)
    front = z - torch.minimum(.0 + o.clamp_min(0) * .2, T(.08))
    d = torch.maximum(front, y - crown(p * .8, T(11.6)) / .8) + n
    recess = box(p, (6.5, 8.3, 1.25), (1.6, 1.4, 1.5), .05)   # back of the boarded opening at z -.25
    d = torch.maximum(d, -recess)
    back = torch.where(x.abs() < 2.8, T(-4.3), T(-1.3))
    d = torch.maximum(d, torch.maximum(back - z, 4.55 - y))
    return torch.maximum(d, torch.maximum(-3.4 - x + (y - 7).clamp_min(0) * .12, x - torch.where((y > 6.0) & (y < 10.2), T(8.6), 3.4 - (y - 10).clamp_min(0) * .1)) + o * .5)

for name in (sys.argv[1:] or ["core_door", "core_gap"]):
    if name == "core_door":
        sculpt(R + name, core_door, (-5.2, -.7, -4.0), (5.2, 7.0, .4), res=220, geo=220, tris=12000, tex=1024)
        collision(name, 1200)
        unused_maps(name)
    else:
        sculpt(R + name, core_gap, (-6.2, 4.45, -4.4), (9.4, 14.0, .8), res=240, geo=240, tris=11000, tex=1024)
        collision(name, 700, False)
        unused_maps(name)
