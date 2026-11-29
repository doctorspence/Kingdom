# Builds the rigged, animated Forest Wolf from the raw TRELLIS mesh.
# Run with Blender (not system Python):
#   blender -b --python tools/wolf/build_forest_wolf.py -- <project_root> [--shots <dir>]
# In:  assets/characters/wolf/forest_wolf_raw.glb   (TRELLIS, image-to-3D of docs/concept/wolf/)
# Out: assets/characters/wolf/forest_wolf.glb       (skinned mesh + quadruped skeleton + clips)
#
# Skeleton (own quadruped rig, not UAL1): Root, Pelvis, Spine1, Spine2, Chest, Neck, Head,
# Jaw, Ear_L/R, Tail1-4, Scapula/UpperArm/Forearm/FrontFoot/FrontPaw _L/_R,
# Thigh/Shin/RearFoot/RearPaw _L/_R.
# Clips (all made here in code, legs placed with 2-bone IK so planted paws stay put):
# idle, walk, trot, run, sprint (loops), bite, lunge, claw, hit, stagger, death, howl.
# The wolf faces +Z in Godot (-Y in Blender), stands on y = 0, about 1.6 m nose to tail.
import bpy, sys, math, os
from mathutils import Vector, Matrix, Quaternion, Euler

argv = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
ROOT = argv[0] if argv else os.getcwd()
SHOTS = argv[argv.index("--shots") + 1] if "--shots" in argv else ""
SRC = os.path.join(ROOT, "assets/characters/wolf/forest_wolf_raw.glb")
OUT = os.path.join(ROOT, "assets/characters/wolf/forest_wolf.glb")
FPS = 30
K = 1.6  # raw TRELLIS units -> metres
OFS = Vector((0.0, 0.06, 0.275))  # raw: paws centred on y, ground at z = -0.275


def T(x, y, z):
    return (Vector((x, y, z)) + OFS) * K


# --- Landmarks (raw TRELLIS units, measured from the mesh; L = +x) ---------------
SPINE = {
    "Root": ((0, 0.0, -0.275), (0, -0.10, -0.275), None),
    "Pelvis": ((0, 0.10, 0.085), (0, 0.20, 0.10), "Root"),
    "Spine1": ((0, 0.10, 0.085), (0, -0.02, 0.10), "Pelvis"),
    "Spine2": ((0, -0.02, 0.10), (0, -0.14, 0.115), "Spine1"),
    "Chest": ((0, -0.14, 0.115), (0, -0.25, 0.13), "Spine2"),
    "Neck": ((0, -0.25, 0.13), (0, -0.33, 0.17), "Chest"),
    "Head": ((0, -0.33, 0.17), (0, -0.48, 0.085), "Neck"),
    "Jaw": ((0, -0.38, 0.06), (0, -0.48, 0.025), "Head"),
    "Tail1": ((0, 0.20, 0.10), (0, 0.28, 0.01), "Pelvis"),
    "Tail2": ((0, 0.28, 0.01), (0, 0.35, -0.035), "Tail1"),
    "Tail3": ((0, 0.35, -0.035), (0, 0.42, -0.075), "Tail2"),
    "Tail4": ((0, 0.42, -0.075), (0, 0.49, -0.17), "Tail3"),
}
SIDED = {
    "Ear": [(0.045, -0.345, 0.205), (0.065, -0.36, 0.27), "Head"],
    "Scapula": [(0.055, -0.17, 0.18), (0.085, -0.235, 0.04), "Chest"],
    "UpperArm": [(0.085, -0.235, 0.04), (0.09, -0.15, -0.07), "Scapula"],
    "Forearm": [(0.09, -0.15, -0.07), (0.10, -0.20, -0.20), "UpperArm"],
    "FrontFoot": [(0.10, -0.20, -0.20), (0.122, -0.275, -0.255), "Forearm"],
    "FrontPaw": [(0.122, -0.275, -0.255), (0.13, -0.335, -0.268), "FrontFoot"],
    "Thigh": [(0.085, 0.15, 0.07), (0.095, 0.10, -0.07), "Pelvis"],
    "Shin": [(0.095, 0.10, -0.07), (0.10, 0.215, -0.17), "Thigh"],
    "RearFoot": [(0.10, 0.215, -0.17), (0.125, 0.17, -0.255), "Shin"],
    "RearPaw": [(0.125, 0.17, -0.255), (0.13, 0.125, -0.27), "RearFoot"],
}
LEGS = {  # leg: (upper, lower, foot, paw)
    "F_L": ("UpperArm_L", "Forearm_L", "FrontFoot_L", "FrontPaw_L"),
    "F_R": ("UpperArm_R", "Forearm_R", "FrontFoot_R", "FrontPaw_R"),
    "R_L": ("Thigh_L", "Shin_L", "RearFoot_L", "RearPaw_L"),
    "R_R": ("Thigh_R", "Shin_R", "RearFoot_R", "RearPaw_R"),
}


def bone_defs():
    out = {}
    for n, (h, t, p) in SPINE.items():
        out[n] = (T(*h), T(*t), p)
    for base, (h, t, p) in SIDED.items():
        for side, s in (("L", 1), ("R", -1)):
            par = p if p in SPINE else f"{p}_{side}"
            out[f"{base}_{side}"] = (T(h[0] * s, h[1], h[2]), T(t[0] * s, t[1], t[2]), par)
    return out


# --- Scene -----------------------------------------------------------------------
bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.context.preferences.edit.keyframe_new_interpolation_type = 'LINEAR'
bpy.context.scene.render.fps = FPS  # clips are timed at 30 fps (Blender's default is 24)
bpy.context.scene.render.fps_base = 1.0
bpy.ops.import_scene.gltf(filepath=SRC)
mesh = [o for o in bpy.context.scene.objects if o.type == 'MESH'][0]
mesh.name = "ForestWolf"
mesh.data.name = "ForestWolf"
# Bake the import transform + our scale/offset into the vertices.
mw = mesh.matrix_world.copy()
for o in list(bpy.context.scene.objects):
    if o != mesh:
        bpy.data.objects.remove(o)
mesh.parent = None
mesh.matrix_world = Matrix.Identity(4)
xf = Matrix.Diagonal((K, K, K, 1.0)) @ Matrix.Translation(OFS) @ mw
mesh.data.transform(xf)
mesh.data.update()
for mat in mesh.data.materials:  # painted look: no metal, no gloss
    if mat and mat.use_nodes:
        for n in mat.node_tree.nodes:
            if n.type == 'BSDF_PRINCIPLED':
                n.inputs["Metallic"].default_value = 0.0
                n.inputs["Roughness"].default_value = 0.95
                for link in list(mat.node_tree.links):
                    if link.to_node == n and link.to_socket.name in ("Metallic", "Roughness"):
                        mat.node_tree.links.remove(link)
    mat.name = "ForestWolf_Fur"

# --- Armature --------------------------------------------------------------------
DEFS = bone_defs()
arm_data = bpy.data.armatures.new("WolfRig")
arm = bpy.data.objects.new("WolfRig", arm_data)
bpy.context.scene.collection.objects.link(arm)
bpy.context.view_layer.objects.active = arm
bpy.ops.object.mode_set(mode='EDIT')
X = Vector((1, 0, 0))
for n, (h, t, p) in DEFS.items():
    eb = arm_data.edit_bones.new(n)
    eb.head, eb.tail = h, t
    d = (t - h).normalized()
    eb.align_roll(X.cross(d))  # local X = world X: pitch is always a rotation about X
for n, (h, t, p) in DEFS.items():
    if p:
        eb = arm_data.edit_bones[n]
        eb.parent = arm_data.edit_bones[p]
        eb.use_connect = (eb.parent.tail - eb.head).length < 1e-4
bpy.ops.object.mode_set(mode='OBJECT')

REST = {b.name: b.matrix_local.copy() for b in arm_data.bones}
PARENT = {b.name: (b.parent.name if b.parent else None) for b in arm_data.bones}
LENGTH = {b.name: b.length for b in arm_data.bones}
ORDER = [b.name for b in arm_data.bones]  # parents come before children


def seg_dist(p, a, b):
    ab = b - a
    t = max(0.0, min(1.0, (p - a).dot(ab) / ab.length_squared))
    return (p - (a + ab * t)).length


# --- Skin weights ----------------------------------------------------------------
# Nearest-bone weights with region rules (legs never take the other side or the
# middle, the tail owns the hanging brush, the jaw owns the lower muzzle, ears the tips).
def R(x, y, z):  # raw -> final
    return T(x, y, z)


def raw(v):
    return v / K - OFS


# The mouth line: per 1 cm slice along the muzzle and per band out from the middle,
# the middle of the biggest gap between upper and lower lips (raw units).
_MOUTH_X = (0.0, 0.02, 0.045, 0.07)
_mouth = {}
_raw_verts = [raw(v.co) for v in mesh.data.vertices]
for yb in range(-52, -38):
    for xi in range(3):
        zs = sorted(p.z for p in _raw_verts if yb / 100 <= p.y < yb / 100 + 0.01
                    and _MOUTH_X[xi] <= abs(p.x) < _MOUTH_X[xi + 1] and 0.0 < p.z < 0.1)
        best = max(((zs[i + 1] - zs[i], (zs[i + 1] + zs[i]) / 2) for i in range(len(zs) - 1)), default=(0, 0))
        if best[0] >= 0.012:
            _mouth[(yb, xi)] = best[1]


def mouth_split(y, ax):
    """z of the mouth line at (y, |x|); falls back to the nearest measured slice."""
    yb = math.floor(y * 100)
    xi = 0 if ax < 0.02 else (1 if ax < 0.045 else 2)
    if y < -0.485:
        return 0.03  # the nose tip: only the lower lip under it belongs to the jaw
    for d in (0, 1, -1, 2, -2, 3, -3):
        for xj in (xi, max(0, xi - 1), min(2, xi + 1)):
            if (yb + d, xj) in _mouth:
                return _mouth[(yb + d, xj)]
    return 0.045


deform = [n for n in DEFS if n != "Root"]
groups = {n: mesh.vertex_groups.new(name=n) for n in deform}
leg_bones = {n for n in deform if any(n.startswith(b) for b in ("Scapula", "UpperArm", "Forearm", "FrontFoot", "FrontPaw", "Thigh", "Shin", "RearFoot", "RearPaw"))}
tail_bones = {"Tail1", "Tail2", "Tail3", "Tail4"}
for v in mesh.data.vertices:
    p = v.co
    r = raw(p)
    side = "L" if r.x > 0 else "R"
    other = "R" if side == "L" else "L"
    # Jaw: the lower muzzle, cut along the modelled (slightly open) mouth, so the
    # nose and upper teeth stay on the head. Blended over a few mm at the lips.
    if r.y < -0.385 and -0.06 < r.z < 0.1 and abs(r.x) < 0.07:
        split = mouth_split(r.y, abs(r.x))
        jw = max(0.0, min(1.0, (split + 0.004 - r.z) / 0.008))
        if jw > 0.0:
            groups["Jaw"].add([v.index], jw, 'REPLACE')
            if jw < 1.0:
                groups["Head"].add([v.index], 1.0 - jw, 'REPLACE')
            continue
    # Ears: tips above the skull, behind the eyes, in front of the neck ruff.
    if r.z > 0.205 and -0.40 < r.y < -0.315 and abs(r.x) > 0.015:
        w = min(1.0, (r.z - 0.205) / 0.025)
        groups[f"Ear_{side}"].add([v.index], w, 'REPLACE')
        if w < 1.0:
            groups["Head"].add([v.index], 1.0 - w, 'REPLACE')
        continue
    tail_zone = r.y > 0.235 and abs(r.x) < 0.075 or r.y > 0.30
    cands = []
    for n in deform:
        if n in ("Jaw",) or n.startswith("Ear"):
            continue
        if n in leg_bones:
            if n.endswith(other) or abs(r.x) < 0.035 or tail_zone:
                continue
            if n.startswith("Scapula") and r.z < 0.0:
                continue
        if n in tail_bones and not (r.y > 0.17 and abs(r.x) < 0.09):
            continue
        if tail_zone and n not in tail_bones and n != "Pelvis":
            continue
        h, t, _ = DEFS[n]
        d = seg_dist(p, h, t)
        if n in ("Spine1", "Spine2", "Chest", "Pelvis"):
            d *= 0.85  # the torso is wide; let it win over limb roots
        cands.append((d, n))
    cands.sort()
    top = cands[:3]
    ws = [(1.0 / (d + 0.012) ** 4, n) for d, n in top]
    s = sum(w for w, _ in ws)
    for w, n in ws:
        if w / s > 0.02:
            groups[n].add([v.index], w / s, 'REPLACE')

# Smooth along the surface (seam twins count as neighbours), keep the 4 strongest.
nv = len(mesh.data.vertices)
gname = {g.index: g.name for g in mesh.vertex_groups}
W = [{gname[e.group]: e.weight for e in v.groups} for v in mesh.data.vertices]
nbr = [set() for _ in range(nv)]
for e in mesh.data.edges:
    a, b = e.vertices
    nbr[a].add(b)
    nbr[b].add(a)
twins = {}
for v in mesh.data.vertices:
    twins.setdefault(tuple(round(c, 4) for c in v.co), []).append(v.index)
for ids in twins.values():
    for i in ids:
        nbr[i].update(j for j in ids if j != i)
locked = [any(k == "Jaw" or k.startswith("Ear") for k in w) for w in W]
for _ in range(3):
    NW = []
    for i in range(nv):
        if locked[i] or not nbr[i]:
            NW.append(W[i])
            continue
        acc = {k: 0.5 * x for k, x in W[i].items()}
        share = 0.5 / len(nbr[i])
        for j in nbr[i]:
            for k, x in W[j].items():
                acc[k] = acc.get(k, 0.0) + share * x
        NW.append(acc)
    W = NW
# Seam twins (same spot, split for UVs) must move together or the skin cracks open.
for ids in twins.values():
    if len(ids) > 1:
        avg = {}
        for i in ids:
            for k, x in W[i].items():
                avg[k] = avg.get(k, 0.0) + x / len(ids)
        for i in ids:
            W[i] = avg
for i, w in enumerate(W):
    top = sorted(w.items(), key=lambda kv: -kv[1])[:4]
    s = sum(x for _, x in top) or 1.0
    for g in list(mesh.data.vertices[i].groups):
        mesh.vertex_groups[g.group].remove([i])
    for k, x in top:
        if x / s > 0.01:
            groups[k].add([i], x / s, 'REPLACE')
mesh.parent = arm
mod = mesh.modifiers.new("Armature", 'ARMATURE')
mod.object = arm


# --- Pose maths ------------------------------------------------------------------
class Pose:
    """Local rotations/locations per bone; world (armature-space) FK on demand."""

    def __init__(self):
        self.rot = {n: Quaternion() for n in ORDER}
        self.loc = {n: Vector() for n in ORDER}

    def fk(self):
        M = {}
        for n in ORDER:
            basis = Matrix.Translation(self.loc[n]) @ self.rot[n].to_matrix().to_4x4()
            p = PARENT[n]
            if p is None:
                M[n] = REST[n] @ basis
            else:
                M[n] = M[p] @ (REST[p].inverted() @ REST[n]) @ basis
        return M

    def euler(self, n, x=0.0, y=0.0, z=0.0):
        self.rot[n] = self.rot[n] @ Euler((x, y, z), 'XYZ').to_quaternion()

    def aim(self, n, M, direction):
        """Turn bone n (parents already posed in M) so its length points along direction."""
        p = PARENT[n]
        M0 = M[p] @ (REST[p].inverted() @ REST[n])
        local = (M0.to_3x3().inverted() @ direction).normalized()
        self.rot[n] = Vector((0, 1, 0)).rotation_difference(local)


def head_of(M, n):
    return M[n].translation.copy()


def tail_of(M, n):
    return M[n] @ Vector((0, LENGTH[n], 0))


REST_POSE = Pose().fk()
REST_BALL = {leg: head_of(REST_POSE, b[3]) for leg, b in LEGS.items()}
REST_FOOT_DIR = {leg: (head_of(REST_POSE, b[3]) - head_of(REST_POSE, b[2])).normalized() for leg, b in LEGS.items()}
REST_PAW_DIR = {leg: (tail_of(REST_POSE, b[3]) - head_of(REST_POSE, b[3])).normalized() for leg, b in LEGS.items()}
REST_POLE = {}
for leg, (u, l, f, pw) in LEGS.items():
    S, E, W = head_of(REST_POSE, u), head_of(REST_POSE, l), head_of(REST_POSE, f)
    axis = (W - S).normalized()
    pole = (E - S) - axis * (E - S).dot(axis)
    REST_POLE[leg] = pole.normalized()
LEG_BASE = {"F": "Chest", "R": "Pelvis"}


def rot_x(v, a):
    return Matrix.Rotation(a, 3, 'X') @ v


def solve_leg(pose, leg, ball, flex=0.0, paw_flex=0.0):
    """Place the paw's ball at `ball` (armature space). flex bends the wrist/hock
    (+ = paw folds back, like a lifted foot), paw_flex curls the toes."""
    u, l, f, pw = LEGS[leg]
    M = pose.fk()
    base = LEG_BASE[leg[0]]
    body_rot = (M[base].to_3x3() @ REST[base].to_3x3().inverted())
    front = leg[0] == "F"
    fdir = rot_x(REST_FOOT_DIR[leg], flex if front else -flex)
    W = ball - fdir * LENGTH[f]
    S = head_of(M, u)
    L1, L2 = LENGTH[u], LENGTH[l]
    d = W - S
    dist = max(1e-4, min(d.length, (L1 + L2) * 0.999))
    axis = d.normalized()
    pole = body_rot @ REST_POLE[leg]
    pole = (pole - axis * pole.dot(axis)).normalized()
    cos_a = (L1 * L1 + dist * dist - L2 * L2) / (2 * L1 * dist)
    a = math.acos(max(-1.0, min(1.0, cos_a)))
    u1 = axis * math.cos(a) + pole * math.sin(a)
    E = S + u1 * L1
    W = S + axis * dist
    pose.aim(u, M, u1)
    M = pose.fk()
    pose.aim(l, M, (W - E).normalized())
    M = pose.fk()
    pose.aim(f, M, fdir)
    M = pose.fk()
    pdir = rot_x(REST_PAW_DIR[leg], (flex * 0.6 + paw_flex) if front else -(flex * 0.3) + paw_flex)
    pose.aim(pw, M, pdir)


def body_ball(pose_M, leg, offset=Vector()):
    """Where the ball would be if it rode with the body (for leaping, lying...)."""
    base = LEG_BASE[leg[0]]
    rel = REST[base].inverted() @ REST_BALL[leg]
    return pose_M[base] @ rel + offset


# --- Clips -----------------------------------------------------------------------
def ease(x):
    x = max(0.0, min(1.0, x))
    return x * x * (3 - 2 * x)


def pulse(u, a, b):
    """0 -> 1 -> 0 over [a, b], smooth."""
    if u <= a or u >= b:
        return 0.0
    return math.sin(math.pi * (u - a) / (b - a))


def ramp(u, a, b):
    return ease((u - a) / (b - a))


D = math.radians
FWD = Vector((0, -1, 0))  # the wolf looks down -Y here
UP = Vector((0, 0, 1))

GAITS = {
    # T: cycle s; duty: stance share; sweep: paw travel m; lift: m; offsets per leg
    "walk": dict(T=1.0, duty=0.64, sweep=0.42, lift=0.09, off={"R_L": 0.0, "F_L": 0.25, "R_R": 0.5, "F_R": 0.75}, bob=0.012, pitch=0.0, flexs=0.0, head=0.05, tail=0.12, tail_lift=0.0),
    "trot": dict(T=0.56, duty=0.46, sweep=0.55, lift=0.12, off={"F_L": 0.0, "R_R": 0.0, "F_R": 0.5, "R_L": 0.5}, bob=0.022, pitch=0.0, flexs=0.0, head=0.04, tail=0.10, tail_lift=0.15),
    "run": dict(T=0.48, duty=0.34, sweep=0.62, lift=0.16, off={"R_L": 0.0, "R_R": 0.09, "F_L": 0.42, "F_R": 0.52}, bob=0.04, pitch=D(6), flexs=D(7), head=0.06, tail=0.08, tail_lift=0.35),
    "sprint": dict(T=0.40, duty=0.28, sweep=0.70, lift=0.18, off={"R_L": 0.0, "R_R": 0.07, "F_L": 0.40, "F_R": 0.48}, bob=0.055, pitch=D(9), flexs=D(11), head=0.08, tail=0.06, tail_lift=0.5),
}
SPEEDS = {}


def gait_pose(name, t):
    g = GAITS[name]
    ph = t / g["T"]
    P = Pose()
    gallop = name in ("run", "sprint")
    if gallop:
        # Body rocks (nose up as the hinds push, down as the fores land); the back
        # flexes when the hinds come under and stretches in flight.
        bob = g["bob"] * (0.5 + 0.5 * math.cos(2 * math.pi * (ph - 0.25)))
        P.loc["Pelvis"] = Vector((0, 0, bob))
        P.euler("Pelvis", x=g["pitch"] * math.sin(2 * math.pi * ph))
        flexv = g["flexs"] * math.cos(2 * math.pi * (ph - 0.9))
        P.euler("Spine1", x=flexv * 0.6)
        P.euler("Spine2", x=-flexv * 0.4)
        P.euler("Chest", x=-flexv * 0.4 - g["pitch"] * 0.3 * math.sin(2 * math.pi * ph))
        P.euler("Neck", x=D(-6) - g["pitch"] * 0.5 * math.sin(2 * math.pi * ph))
        P.euler("Head", x=D(8) + g["head"] * math.sin(2 * math.pi * (ph + 0.2)))
        P.euler("Jaw", x=D(6) + D(3) * math.sin(2 * math.pi * ph))
    else:
        steps = 2.0
        P.loc["Pelvis"] = Vector((0, 0, -g["bob"] * math.cos(2 * math.pi * steps * ph)))
        P.euler("Pelvis", z=D(2.5) * math.sin(2 * math.pi * ph))
        P.euler("Spine1", z=-D(2.0) * math.sin(2 * math.pi * ph))
        P.euler("Chest", z=-D(2.0) * math.sin(2 * math.pi * ph), x=D(1) * math.sin(2 * math.pi * steps * ph))
        P.euler("Neck", x=D(-3) if name == "walk" else D(-6))
        P.euler("Head", x=D(6) + g["head"] * math.sin(2 * math.pi * steps * ph + 1.0), z=D(2) * math.sin(2 * math.pi * ph))
    # Tail: streams out behind at speed, sways at a walk.
    for i, n in enumerate(("Tail1", "Tail2", "Tail3", "Tail4")):
        lag = i * 0.12
        P.euler(n, x=g["tail_lift"] * (1.0 if i == 0 else 0.4) + D(4) * math.sin(2 * math.pi * (ph - lag)) * (i + 1) * 0.5,
                z=g["tail"] * math.sin(2 * math.pi * (ph - lag)) * (0.6 + 0.4 * i))
    P.euler("Ear_L", x=D(-10) if gallop else 0.0)
    P.euler("Ear_R", x=D(-10) if gallop else 0.0)
    M = P.fk()
    for leg in ("F_L", "F_R", "R_L", "R_R"):
        p = (ph - g["off"][leg]) % 1.0
        sweep = g["sweep"] * (0.9 if leg[0] == "R" else 1.0)
        base = REST_BALL[leg].copy()
        if p < g["duty"]:
            s = p / g["duty"]
            y = -sweep * (0.5 - s)
            h, fl = 0.0, 0.0
        else:
            s = (p - g["duty"]) / (1 - g["duty"])
            y = sweep * (0.5 - ease(s))
            h = g["lift"] * math.sin(math.pi * s) ** 0.8
            fl = D(70 if leg[0] == "F" else 35) * math.sin(math.pi * min(1.0, s * 1.15))
        ball = base + Vector((0, y, h))
        # Scapula swings with the arm for a longer, more natural reach.
        if leg[0] == "F":
            P.rot[f"Scapula_{leg[2]}"] = Euler((y * 0.9, 0, 0), 'XYZ').to_quaternion()
        solve_leg(P, leg, ball, flex=fl, paw_flex=fl * 0.3)
    SPEEDS[name] = g["sweep"] / (g["duty"] * g["T"])
    return P


def stand_pose(P, crouch=0.0, legs_offset=None):
    """Solve all legs with paws planted at rest (+ optional per-leg offsets)."""
    for leg in ("F_L", "F_R", "R_L", "R_R"):
        off = (legs_offset or {}).get(leg, Vector())
        solve_leg(P, leg, REST_BALL[leg] + off)
    return P


def idle_pose(t):
    L = 3.0
    ph = t / L
    P = Pose()
    br = math.sin(2 * math.pi * ph * 2)  # two breaths per loop
    P.loc["Pelvis"] = Vector((0, 0, -0.006 + 0.004 * br))
    P.euler("Spine2", x=D(1.0) * br)
    P.euler("Chest", x=-D(1.4) * br)
    look = math.sin(2 * math.pi * ph) * 0.7 + math.sin(2 * math.pi * ph * 3) * 0.3
    P.euler("Neck", x=D(-2) + D(2) * math.sin(2 * math.pi * ph * 2 + 1), z=D(6) * look)
    P.euler("Head", x=D(4) + D(3) * math.sin(2 * math.pi * ph * 2), z=D(5) * look, y=D(3) * look)
    P.euler("Jaw", x=D(2) + D(2) * pulse(ph, 0.55, 0.75))
    tw = pulse(ph, 0.3, 0.36) - pulse(ph, 0.36, 0.42)
    P.euler("Ear_L", x=D(14) * tw, z=D(8) * tw)
    P.euler("Ear_R", x=D(8) * pulse(ph, 0.78, 0.86))
    for i, n in enumerate(("Tail1", "Tail2", "Tail3", "Tail4")):
        P.euler(n, z=D(5 + 2 * i) * math.sin(2 * math.pi * (ph - i * 0.08)), x=D(1.5) * math.sin(2 * math.pi * (2 * ph - i * 0.1)))
    return stand_pose(P)


def bite_pose(t):
    L = 0.75
    u = t / L
    P = Pose()
    wind = ramp(u, 0.0, 0.25) * (1 - ramp(u, 0.25, 0.36))
    strike = ramp(u, 0.24, 0.36) * (1 - ramp(u, 0.5, 0.95))
    P.loc["Pelvis"] = Vector((0, 0.06 * wind - 0.16 * strike, -0.05 * wind + 0.02 * strike))
    P.euler("Pelvis", x=D(-5) * wind + D(4) * strike)
    P.euler("Spine2", x=D(4) * wind)
    P.euler("Chest", x=D(6) * wind - D(4) * strike)
    P.euler("Neck", x=D(10) * wind - D(18) * strike)
    P.euler("Head", x=D(14) * wind - D(4) * strike)
    jaw = D(20) * ramp(u, 0.12, 0.3) * (1 - ramp(u, 0.36, 0.44))
    P.euler("Jaw", x=D(3) + jaw)
    for side in "LR":
        P.euler(f"Ear_{side}", x=D(-20) * (wind + strike))
    for i, n in enumerate(("Tail1", "Tail2", "Tail3", "Tail4")):
        P.euler(n, x=D(10) * strike + D(-6) * wind)
    step = Vector((0, -0.12, 0)) * ramp(u, 0.25, 0.4) * (1 - ramp(u, 0.6, 1.0))
    lift = Vector((0, 0, 0.05)) * pulse(u, 0.25, 0.42)
    return stand_pose(P, legs_offset={"F_L": step + lift, "F_R": step * 0.6})


def lunge_pose(t):
    L = 1.0
    u = t / L
    P = Pose()
    crouch = ramp(u, 0.0, 0.2) * (1 - ramp(u, 0.2, 0.28))
    air = pulse(u, 0.22, 0.58)
    land = pulse(u, 0.55, 0.8)
    P.loc["Pelvis"] = Vector((0, 0.04 * crouch - 0.1 * air, -0.045 * crouch + 0.28 * air - 0.05 * land))
    P.euler("Pelvis", x=D(-8) * crouch - D(12) * air * (1 - u) + D(8) * land)
    P.euler("Spine1", x=D(6) * crouch - D(5) * air)
    P.euler("Chest", x=D(8) * crouch - D(6) * air + D(-5) * land)
    P.euler("Neck", x=D(12) * crouch - D(14) * air)
    P.euler("Head", x=D(10) * crouch + D(6) * air)
    P.euler("Jaw", x=D(3) + D(22) * ramp(u, 0.2, 0.38) * (1 - ramp(u, 0.52, 0.62)))
    for side in "LR":
        P.euler(f"Ear_{side}", x=D(-25) * min(1.0, crouch + air))
    for i, n in enumerate(("Tail1", "Tail2", "Tail3", "Tail4")):
        P.euler(n, x=D(14) * air + D(6) * crouch)
    M = P.fk()
    off = {}
    for leg in ("F_L", "F_R", "R_L", "R_R"):
        planted = REST_BALL[leg]
        if leg[0] == "F":
            reach = body_ball(M, leg, Vector((0, -0.28, 0.12)))
            w = ramp(u, 0.2, 0.32) * (1 - ramp(u, 0.55, 0.62))
            ball = planted.lerp(reach, w)
            fl = D(40) * w
        else:
            push = body_ball(M, leg, Vector((0, 0.3, -0.05)))
            w = ramp(u, 0.26, 0.36) * (1 - ramp(u, 0.6, 0.75))
            ball = planted.lerp(push, w)
            fl = -D(30) * w
        solve_leg(P, leg, ball, flex=fl)
    return P


def claw_pose(t):
    """Rears up on the hind legs and rakes the right forepaw down and across."""
    L = 0.9
    u = t / L
    P = Pose()
    rise = ramp(u, 0.0, 0.3) * (1 - ramp(u, 0.55, 0.85))
    P.loc["Pelvis"] = Vector((0, 0.05 * rise, 0.05 * rise))
    P.euler("Pelvis", x=-D(16) * rise, z=D(6) * rise)
    P.euler("Spine1", x=-D(6) * rise)
    P.euler("Chest", x=-D(6) * rise + D(10) * pulse(u, 0.35, 0.6), z=D(6) * rise)
    P.euler("Neck", x=D(14) * rise)
    P.euler("Head", x=D(10) * rise, z=-D(8) * rise)
    P.euler("Jaw", x=D(3) + D(12) * pulse(u, 0.25, 0.6))
    for side in "LR":
        P.euler(f"Ear_{side}", x=D(-20) * rise)
    M = P.fk()
    for leg in ("R_L", "R_R"):
        solve_leg(P, leg, REST_BALL[leg] + Vector((0, -0.04 * rise, 0)))
    M = P.fk()
    # Left fore: stays under the chest, light on the ground.
    sup = REST_BALL["F_L"].lerp(body_ball(M, "F_L", Vector((0, 0.0, 0.0))), rise * 0.6)
    sup.z = max(REST_BALL["F_L"].z, sup.z - 0.0)
    solve_leg(P, "F_L", sup, flex=D(25) * rise)
    # Right fore: wind up high and out, then rake down and inward across the front.
    up = body_ball(M, "F_R", Vector((-0.12, -0.12, 0.34)))
    down = REST_BALL["F_R"] + Vector((0.08, -0.22, 0.02))
    swing = ramp(u, 0.36, 0.52)
    back = ramp(u, 0.62, 0.9)
    ball = REST_BALL["F_R"].lerp(up, ramp(u, 0.05, 0.32) * (1 - swing)).lerp(down, swing * (1 - back))
    if back > 0:
        ball = ball.lerp(REST_BALL["F_R"], back)
    curl = D(60) * ramp(u, 0.05, 0.3) * (1 - swing) + D(10) * swing * (1 - back)
    solve_leg(P, "F_R", ball, flex=curl, paw_flex=-D(25) * pulse(u, 0.3, 0.55))
    return P


def hit_pose(t):
    L = 0.4
    u = t / L
    P = Pose()
    k = ramp(u, 0.0, 0.12) * (1 - ramp(u, 0.2, 1.0))
    P.loc["Pelvis"] = Vector((0.025 * k, 0.05 * k, -0.03 * k))
    P.euler("Pelvis", y=D(5) * k)
    P.euler("Chest", y=-D(6) * k, x=D(5) * k)
    P.euler("Neck", x=-D(16) * k, z=D(14) * k)
    P.euler("Head", x=-D(10) * k, z=D(8) * k)
    P.euler("Jaw", x=D(3) + D(14) * k)
    for side in "LR":
        P.euler(f"Ear_{side}", x=D(-30) * k)
    for i, n in enumerate(("Tail1", "Tail2", "Tail3", "Tail4")):
        P.euler(n, x=-D(8) * k, z=D(10) * k * (i + 1) * 0.4)
    return stand_pose(P)


def stagger_pose(t):
    L = 0.8
    u = t / L
    P = Pose()
    k = ramp(u, 0.0, 0.15) * (1 - ramp(u, 0.55, 1.0))
    wob = math.sin(u * math.pi * 3.0) * k
    P.loc["Pelvis"] = Vector((0.04 * wob, 0.08 * k, -0.06 * k))
    P.euler("Pelvis", y=D(10) * wob, z=D(6) * wob)
    P.euler("Chest", y=-D(12) * wob, x=D(8) * k)
    P.euler("Neck", x=D(16) * k, z=-D(18) * wob)
    P.euler("Head", x=D(12) * k, z=D(12) * math.sin(u * math.pi * 5) * k, y=D(10) * wob)
    P.euler("Jaw", x=D(3) + D(10) * k)
    for side in "LR":
        P.euler(f"Ear_{side}", x=D(-25) * k)
    for i, n in enumerate(("Tail1", "Tail2", "Tail3", "Tail4")):
        P.euler(n, x=-D(14) * k, z=D(12) * wob)
    # A foreleg buckles and catches the weight; a hind steps out to the side.
    return stand_pose(P, legs_offset={
        "F_L": Vector((0.03, -0.05, 0.06)) * pulse(u, 0.1, 0.45),
        "R_R": Vector((-0.06, 0.04, 0.05)) * pulse(u, 0.2, 0.55),
    })


def death_pose(t):
    L = 1.4
    u = t / L
    P = Pose()
    buckle = ramp(u, 0.0, 0.35)
    fall = ramp(u, 0.3, 0.75)
    settle = ramp(u, 0.7, 1.0)
    # Hinds go first, then the body tips over onto its right side.
    P.loc["Root"] = Vector((0, 0, 0))
    P.loc["Pelvis"] = Vector((-0.05 * fall, 0.03 * buckle, -0.09 * buckle - 0.16 * fall))
    P.euler("Pelvis", x=D(10) * buckle * (1 - fall), y=D(-92) * fall)
    P.euler("Spine1", y=D(4) * fall)
    P.euler("Chest", x=-D(6) * buckle, y=D(4) * fall)
    P.euler("Neck", x=D(14) * buckle - D(10) * fall, z=D(8) * fall)
    P.euler("Head", x=D(16) * buckle - D(8) * settle, z=D(10) * fall, y=D(-10) * fall)
    P.euler("Jaw", x=D(3) + D(14) * pulse(u, 0.05, 0.5) + D(10) * settle)
    for side in "LR":
        P.euler(f"Ear_{side}", x=D(-35) * fall)
    for i, n in enumerate(("Tail1", "Tail2", "Tail3", "Tail4")):
        P.euler(n, x=-D(12) * buckle, z=D(10) * fall * (i + 1) * 0.3)
    # Legs: paws slide out from under it (kept above the ground) as it tips over,
    # then go limp and ride with the body, loosely folded, as it lies on its side.
    M = P.fk()
    for leg in ("F_L", "F_R", "R_L", "R_R"):
        out = body_ball(M, leg)
        ball = REST_BALL[leg].lerp(out, ramp(u, 0.25, 0.7))
        ball.z = max(ball.z, REST_BALL[leg].z)
        solve_leg(P, leg, ball, flex=D(20) * fall)
        w = ramp(u, 0.6, 0.95)
        sgn = 1 if leg[0] == "F" else -1
        abd = D(-28) if leg[2] == "R" else 0.0  # the leg underneath lifts off the ground
        limp = {LEGS[leg][0]: Euler((-D(20) * sgn, 0, abd)), LEGS[leg][1]: Euler((D(30) * sgn, 0, 0)),
                LEGS[leg][2]: Euler((D(25) * sgn, 0, 0)), LEGS[leg][3]: Euler((D(10) * sgn, 0, 0))}
        for n, e in limp.items():
            P.rot[n] = P.rot[n].slerp(e.to_quaternion(), w)
    return P


def howl_pose(t):
    L = 1.2
    u = t / L
    P = Pose()
    k = ramp(u, 0.0, 0.3) * (1 - ramp(u, 0.8, 1.0))
    P.loc["Pelvis"] = Vector((0, 0.03 * k, -0.025 * k))
    P.euler("Pelvis", x=-D(6) * k)
    P.euler("Chest", x=-D(10) * k)
    P.euler("Neck", x=-D(30) * k)
    P.euler("Head", x=-D(40) * k)
    P.euler("Jaw", x=D(3) + D(15) * ramp(u, 0.25, 0.4) * (1 - ramp(u, 0.75, 0.9)))
    for side in "LR":
        P.euler(f"Ear_{side}", x=D(-15) * k)
    for i, n in enumerate(("Tail1", "Tail2", "Tail3", "Tail4")):
        P.euler(n, x=D(5) * k)
    return stand_pose(P)


CLIPS = [  # name, length s, pose fn, loops
    ("idle", 3.0, idle_pose, True),
    ("walk", GAITS["walk"]["T"], lambda t: gait_pose("walk", t), True),
    ("trot", GAITS["trot"]["T"], lambda t: gait_pose("trot", t), True),
    ("run", GAITS["run"]["T"], lambda t: gait_pose("run", t), True),
    ("sprint", GAITS["sprint"]["T"], lambda t: gait_pose("sprint", t), True),
    ("bite", 0.75, bite_pose, False),
    ("lunge", 1.0, lunge_pose, False),
    ("claw", 0.9, claw_pose, False),
    ("hit", 0.4, hit_pose, False),
    ("stagger", 0.8, stagger_pose, False),
    ("death", 1.4, death_pose, False),
    ("howl", 1.2, howl_pose, False),
]

arm.animation_data_create()
for pb in arm.pose.bones:
    pb.rotation_mode = 'QUATERNION'
actions = {}
for name, length, fn, loops in CLIPS:
    act = bpy.data.actions.new(name)
    act.use_fake_user = True
    arm.animation_data.action = act
    frames = int(round(length * FPS))
    last = {}
    rng = range(frames + 1)  # loops: last frame equals the first
    for f in rng:
        t = (f % frames) * (length / frames) if loops else min(length, f / FPS)
        P = fn(t)
        for pb in arm.pose.bones:
            q = P.rot[pb.name].copy()
            if pb.name in last:
                q.make_compatible(last[pb.name])
            last[pb.name] = q
            pb.rotation_quaternion = q
            pb.location = P.loc[pb.name]
            pb.keyframe_insert("rotation_quaternion", frame=f + 1)
            if pb.name in ("Root", "Pelvis"):
                pb.keyframe_insert("location", frame=f + 1)
    act.frame_range = (1, frames + 1)
    actions[name] = act
    print(f"clip {name}: {length:.2f}s {frames} frames loop={loops}")

for n, v in SPEEDS.items():
    print(f"speed {n}: {v:.2f} m/s")

# --- Optional check renders --------------------------------------------------------
if SHOTS:
    import numpy as np
    sc = bpy.context.scene
    eng = [e.identifier for e in bpy.types.RenderSettings.bl_rna.properties['engine'].enum_items]
    sc.render.engine = 'BLENDER_EEVEE' if 'BLENDER_EEVEE' in eng else eng[0]
    sc.render.resolution_x, sc.render.resolution_y = 360, 270
    sc.render.film_transparent = False
    w = bpy.data.worlds.new("w")
    sc.world = w
    w.use_nodes = True
    w.node_tree.nodes["Background"].inputs[0].default_value = (0.3, 0.3, 0.33, 1)
    w.node_tree.nodes["Background"].inputs[1].default_value = 1.6
    cam = bpy.data.objects.new("cam", bpy.data.cameras.new("cam"))
    sc.collection.objects.link(cam)
    sc.camera = cam
    cam.data.type = 'ORTHO'
    cam.data.ortho_scale = 2.3
    sun = bpy.data.objects.new("sun", bpy.data.lights.new("sun", 'SUN'))
    sun.data.energy = 3
    sc.collection.objects.link(sun)
    sun.rotation_euler = (0.7, 0.2, 0.9)
    bpy.ops.mesh.primitive_plane_add(size=6, location=(0, 0, 0))
    ground = bpy.context.active_object
    gm = bpy.data.materials.new("g")
    gm.diffuse_color = (0.18, 0.2, 0.16, 1)
    ground.data.materials.append(gm)
    views = {"side": (Vector((3.0, 0, 0.45)), Vector((0, 0, 0.45))), "front34": (Vector((1.8, -2.2, 0.9)), Vector((0, 0, 0.4)))}
    os.makedirs(SHOTS, exist_ok=True)
    sheets = []
    picks = [(n, l) for n, l, _, _ in CLIPS]
    for vname, (cpos, look) in views.items():
        cam.location = cpos
        cam.rotation_euler = (look - cpos).to_track_quat('-Z', 'Y').to_euler()
        rows = []
        for name, length in picks:
            arm.animation_data.action = actions[name]
            frames = int(round(length * FPS))
            row = []
            for i in range(5):
                f = 1 + round(i * frames / 4) if i < 4 else frames + 1
                if name in ("walk", "trot", "run", "sprint", "idle"):
                    f = 1 + round(i * frames / 5)
                sc.frame_set(f)
                path = os.path.join(SHOTS, f"_{vname}_{name}_{i}.png")
                sc.render.filepath = path
                bpy.ops.render.render(write_still=True)
                img = bpy.data.images.load(path)
                a = np.array(img.pixels[:], dtype=np.float32).reshape(img.size[1], img.size[0], 4)
                bpy.data.images.remove(img)
                row.append(a)
            rows.append(np.concatenate(row, axis=1))
        sheet = np.concatenate(rows[::-1], axis=0)  # pixels are bottom-up
        h, wd = sheet.shape[:2]
        out = bpy.data.images.new(f"sheet_{vname}", wd, h)
        out.pixels = sheet.ravel()
        out.filepath_raw = os.path.join(SHOTS, f"wolf_clips_{vname}.png")
        out.file_format = 'PNG'
        out.save()
        print("sheet", out.filepath_raw)
    bpy.data.objects.remove(ground)
    arm.animation_data.action = None

# --- Export ------------------------------------------------------------------------
arm.animation_data.action = None
for pb in arm.pose.bones:
    pb.rotation_quaternion = Quaternion()
    pb.location = Vector()
for o in bpy.context.selected_objects:
    o.select_set(False)
arm.select_set(True)
mesh.select_set(True)
bpy.context.view_layer.objects.active = arm
bpy.ops.export_scene.gltf(
    filepath=OUT, export_format='GLB', use_selection=True,
    export_animations=True, export_animation_mode='ACTIONS', export_force_sampling=True,
    export_def_bones=False, export_yup=True, export_skins=True, export_apply=False,
)
print("wrote", OUT)
