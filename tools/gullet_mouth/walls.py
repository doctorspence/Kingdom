# Lighter copies of the Poly Haven rock scans (CC0, assets/CREDITS.md) for the quarry's walls (game/world/mouth/walls.gd): a mesh to
# draw many times over, plus a mirrored twin of the long cliff so two stretches never read as the same rock. Textures stay where they are.
import os, numpy as np, pymeshlab
P = "F:/Kingdom-GulletMouth/assets/quarry_mouth/polyhaven/"
O = "F:/Kingdom-GulletMouth/assets/quarry_mouth/walls/"
T = "F:/Kingdom-GulletMouth-user/walls/"

def write(path, v, t, n, f, ft):
    with open(path, "w", newline="\n") as o:
        o.write("o piece\n" + "".join("v %.3f %.3f %.3f\n" % tuple(x) for x in v) + "".join("vt %.5f %.5f\n" % tuple(x) for x in t)
                + "".join("vn %.3f %.3f %.3f\n" % tuple(x) for x in n))
        o.write("".join("f " + " ".join("%d/%d/%d" % (a + 1, b + 1, a + 1) for a, b in zip(i, j)) + "\n" for i, j in zip(f, ft)))

def make(name, tris, out, mirror=False):
    os.makedirs(T + out, exist_ok=True)
    lines = [l for l in open(P + name + "/" + name + ".obj") if not l.startswith(("mtllib", "usemtl"))]
    from PIL import Image
    Image.new("RGB", (8, 8)).save(T + out + "/t.png"); open(T + out + "/m.mtl", "w").write("newmtl a\nmap_Kd t.png\n")
    open(T + out + "/m.obj", "w").write("mtllib m.mtl\nusemtl a\n" + "".join(lines))
    ms = pymeshlab.MeshSet(); ms.load_new_mesh(T + out + "/m.obj")
    ms.meshing_merge_close_vertices(threshold=pymeshlab.PercentageValue(0.001))
    ms.meshing_decimation_quadric_edge_collapse_with_texture(targetfacenum=tris, qualitythr=0.3, preserveboundary=True, boundaryweight=1.0,
                                                             extratcoordw=0.5, preservenormal=True, planarquadric=True)
    ms.compute_normal_per_vertex()
    c = ms.current_mesh()
    v = c.vertex_matrix().copy(); n = c.vertex_normal_matrix().copy(); f = c.face_matrix().copy(); w = c.wedge_tex_coord_matrix()
    n /= np.linalg.norm(n, axis=1, keepdims=True) + 1e-9
    key = np.column_stack([f.reshape(-1), np.round(w * 32768).astype(int)])
    k, first, ix = np.unique(key, axis=0, return_index=True, return_inverse=True)
    v, n, t, ft = v[k[:, 0]], n[k[:, 0]], w[first], np.asarray(ix).reshape(-1, 3)
    f = ft.copy()
    if mirror:
        v[:, 0] *= -1; n[:, 0] *= -1; f = f[:, ::-1]
    write(O + out + ".obj", v, t, n, f, f)
    print(out, len(f), "size", np.ptp(v, axis=0).round(2), v.min(0).round(2))

make("namaqualand_cliff_02", 6500, "cliff_a")
make("namaqualand_cliff_02", 6500, "cliff_b", True)
make("mountainside", 5000, "mount")
make("namaqualand_boulder_03", 800, "block_a")
make("namaqualand_boulder_02", 800, "block_b")
make("namaqualand_boulder_05", 140, "stone")
