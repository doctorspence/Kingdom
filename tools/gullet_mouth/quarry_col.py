"""The quarry rock's collision, one closed skin (assets/quarry_mouth/walls/quarry_col.obj, world metres).
The drawn rock is hundreds of open scans pushed into each other: used as collision they leave slots a jumping player drops into
and never leaves. Here a ball a good deal fatter than the player is rolled everywhere it can get to from the quarry floor; whatever
it cannot reach is rock. RUN AGAIN whenever cliff.gd or walls.gd move solid rock:
  F:/AssetStudio/.venv/Scripts/python.exe -I tools/gullet_mouth/quarry_col.py <folder with faces.bin and heights.bin>
(those come from: run.gd -- bake_quarry_col rawcol)"""
import sys, os, numpy as np, pymeshlab
from scipy import ndimage as nd
from skimage.measure import marching_cubes
from skimage.morphology import reconstruction
D = sys.argv[1]; S = 0.15; R = float(sys.argv[2]) if len(sys.argv) > 2 else 0.45
X0, Z0, Y0, Y1 = -173.0, -119.0, 10.0, 36.0
nx, nz, ny = int(47 / S), int(58 / S), int((Y1 - Y0) / S)
H = np.fromfile(D + '/heights.bin', np.float32).reshape(nx, nz)
T = np.fromfile(D + '/faces.bin', np.float32).reshape(-1, 3, 3)
gx, gz, gy = X0 + np.arange(nx) * S, Z0 + np.arange(nz) * S, Y0 + np.arange(ny) * S
# the ground is solid below its height; in the doorway's holes the tunnel's own shape stands in
solid = gy[None, None, :] <= H[:, :, None]
LX, LZ, LY = -98.0 - gz, gx + 169.0, gy - 12.0
door = (LZ[:, None] < 0.4) & (np.abs(LX)[None, :] < 2.4)
deep = (LZ < -0.6)[:, None, None]
tun = (LY <= -0.05)[None, None, :] | (deep & ((np.abs(LX) > 1.65)[None, :, None] | (LY > 3.6)[None, None, :]))
solid = np.where(door[:, :, None], tun, solid)
# the rock's faces, as points closer together than a cell
e = np.linalg.norm(np.stack([T[:, 1] - T[:, 0], T[:, 2] - T[:, 1], T[:, 0] - T[:, 2]]), axis=2).max(0)
for n in np.unique(np.ceil(e / (S * 0.6)).astype(int)):
    t = T[np.ceil(e / (S * 0.6)).astype(int) == n]; n = max(n, 1)
    i, j = np.meshgrid(np.arange(n + 1), np.arange(n + 1)); k = i + j <= n; a, b = i[k] / n, j[k] / n
    for c in range(0, len(t), 4000):
        u = t[c:c + 4000]
        p = (u[:, None, 0] * (1 - a - b)[None, :, None] + u[:, None, 1] * a[None, :, None] + u[:, None, 2] * b[None, :, None]).reshape(-1, 3)
        q = np.round((p - [X0, Y0, Z0]) / S).astype(int); ok = ((q >= 0) & (q < [nx, ny, nz])).all(1); q = q[ok]
        solid[q[:, 0], q[:, 2], q[:, 1]] = True
def reach(solid):
    room = nd.distance_transform_edt(~solid, sampling=S).astype(np.float32) > R
    lab, _ = nd.label(room)
    seed = lab[int((-150 - X0) / S), int((-97 - Z0) / S), int((14 - Y0) / S)]; assert seed > 0
    return nd.distance_transform_edt(lab != seed, sampling=S).astype(np.float32)
d = reach(solid)
# bowls in the rock with no way out but up: filled level with the lowest place of their rim
for turn in range(3):
    rock = d > R + 0.1
    top = Y0 + S * (ny - 1 - np.argmax(rock[:, :, ::-1], axis=2)).astype(np.float32)
    start = top.copy(); start[1:-1, 1:-1] = top.max(); full = reconstruction(start, top, method='erosion')
    lab, n = nd.label(full - top > 0.3); done = 0
    for i, w in enumerate(nd.find_objects(lab), 1):
        m = lab[w] == i; deep = (full[w] - top[w])[m].max(); wild = (top[w] - H[w])[m].max() > 0.3
        if m.sum() * S * S < 14 and wild:
            solid[w] |= (m & ~door[w])[:, :, None] & (gy[None, None, :] <= full[w][:, :, None]); done += 1
    print('bowls filled:', done)
    if not done: break
    d = reach(solid)
d = nd.gaussian_filter(d, 0.7)
def height(p):
    return nd.map_coordinates(H, [(p[:, 0] - X0) / S, (p[:, 2] - Z0) / S], order=1, mode='nearest')
def skin(level):
    v, f, _, _ = marching_cubes(d, level, spacing=(S, S, S))
    return np.column_stack([v[:, 0] + X0, v[:, 2] + Y0, v[:, 1] + Z0]), f
v, f = skin(R)
flat = (np.abs(v[:, 0] + 150) < 6) & (np.abs(v[:, 2] + 97) < 4)   # the open floor: there the skin must lie on the ground
lift = np.median(v[flat, 1] - height(v[flat])); v, f = skin(R + lift)
print('lifted by %.3f, now %.3f' % (lift, np.median((v[:, 1] - height(v))[(np.abs(v[:, 0] + 150) < 6) & (np.abs(v[:, 2] + 97) < 4)])))
# where the skin is only the ground itself the ground's own shape does the work
gzx = np.gradient(H, S); steep = 1 / np.sqrt(1 + gzx[0] ** 2 + gzx[1] ** 2)
near = (v[:, 1] - height(v)) * nd.map_coordinates(steep, [(v[:, 0] - X0) / S, (v[:, 2] - Z0) / S], order=1, mode='nearest')
indoor = (np.abs(-98 - v[:, 2]) < 2.4) & (v[:, 0] + 169 < 0.5)
keep = (near > 0.14) & ~(indoor & (v[:, 1] < 12.1)) & ~(indoor & (v[:, 0] + 169 < -0.7))
f = f[keep[f].any(1)]
ms = pymeshlab.MeshSet(); ms.add_mesh(pymeshlab.Mesh(v, f)); ms.meshing_remove_unreferenced_vertices()
ms.meshing_remove_connected_component_by_face_number(mincomponentsize=250)
ms.meshing_decimation_quadric_edge_collapse(targetfacenum=36000, preserveboundary=True, preservenormal=True, qualitythr=0.4)
m = ms.current_mesh(); v, f = m.vertex_matrix(), m.face_matrix()
# a skirt down into the ground along the open edges, so nothing can be squeezed in under the skin
g = np.concatenate([f[:, [0, 1]], f[:, [1, 2]], f[:, [2, 0]]]); _, i, n = np.unique(np.sort(g, 1), axis=0, return_index=True, return_counts=True)
b = g[i[n == 1]]; k = len(v); v = np.vstack([v, v - [0, 0.9, 0]])
f = np.vstack([f, np.column_stack([b[:, 1], b[:, 0], b[:, 0] + k]), np.column_stack([b[:, 1], b[:, 0] + k, b[:, 1] + k])])
c = v[f]; up = np.cross(c[:, 1] - c[:, 0], c[:, 2] - c[:, 0]); print('faces up/down', (up[:, 1] > 0).sum(), (up[:, 1] < 0).sum())
o = os.path.join(os.path.dirname(os.path.abspath(__file__)), '../../assets/quarry_mouth/walls/quarry_col.obj')
with open(o, 'w', newline='\n') as h:
    h.write('o quarry_col\n' + ''.join('v %.3f %.3f %.3f\n' % tuple(p) for p in v) + ''.join('f %d %d %d\n' % tuple(t + 1) for t in f))
print(len(T), 'raw ->', len(f), 'triangles, ball', R)
