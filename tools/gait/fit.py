"""Fits an ordinary person's recorded jog to the game's skeleton and makes looping clips from it.

  python fit.py <folder with the .bvh files> <rest.json> <out.json>      (needs numpy; Blender's own python has it)

rest.json comes from build_gait.gd (step 1), out.json goes back into it (step 2). See README.md here.

One stride = 1.0, starting as the left foot lands. While a foot is down its ball stays on one spot of the
ground: in the clip it moves straight back exactly as fast as the body goes forward.
"""
import json, os, sys
import numpy as np
from bvh import Bvh

N = 60  # poses in one stride
# speed m/s the clip is made for; stride: metres in one stride; down: share of it each foot is on the ground;
# drop: hips carried lower (m); bounce: share of his up and down kept; lean: tipped further forward (deg);
# ahead: how far in front of the hips the ball lands (m)
CLIPS = {
    "Jog": dict(file="16_35", cycle=(0, 98), speed=3.2, stride=2.35, down=0.32, drop=0.035, bounce=0.62, lean=6.0, ahead=0.36),
    "Run": dict(file="16_35", cycle=(0, 98), speed=6.3, stride=3.80, down=0.23, drop=0.055, bounce=0.70, lean=13.0, ahead=0.40),
    "Sprint": dict(file="16_45", cycle=(12, 97), speed=8.6, stride=4.45, down=0.20, drop=0.065, bounce=0.85, lean=23.0, ahead=0.40),
}
# A weapon in the right hand, a shield or nothing in the left: the arms swing less than an empty-handed man's.
ARM_SWING = {"l": 0.50, "r": 0.45}
ELBOW_OPEN = {"l": 12.0, "r": 40.0}  # degrees the elbow hangs straighter
CARRY_OUT = {"l": 10.0, "r": 12.0}
ARM_OUT = {"l": 12.0, "r": -14.0}  # degrees the arm turns out to its side, so weapon and shield keep clear of each other

MAP = {"pelvis": "Hips", "spine_01": "LowerBack", "spine_02": "Spine", "spine_03": "Spine1", "neck_01": "Neck1", "Head": "Head"}
for s, S in (("l", "Left"), ("r", "Right")):
    MAP.update({"clavicle_" + s: S + "Shoulder", "upperarm_" + s: S + "Arm", "lowerarm_" + s: S + "ForeArm", "hand_" + s: S + "Hand",
                "thigh_" + s: S + "UpLeg", "calf_" + s: S + "Leg", "foot_" + s: S + "Foot", "ball_" + s: S + "ToeBase"})


# --- turns -------------------------------------------------------------------
def quat(m):
    """Rotation matrices (n,3,3) -> quaternions (w,x,y,z) that never flip sign from one pose to the next."""
    m = np.asarray(m)
    K = np.zeros(m.shape[:-2] + (4, 4))
    a = lambda i, j: m[..., i, j]
    K[..., 0, 0] = a(0, 0) + a(1, 1) + a(2, 2)
    for i, (j, k) in enumerate(((1, 2), (2, 0), (0, 1))):
        K[..., 0, i + 1] = K[..., i + 1, 0] = a(k, j) - a(j, k)
        K[..., i + 1, i + 1] = a(i, i) - a(j, j) - a(k, k)
        o = (i + 1) % 3
        K[..., i + 1, o + 1] = K[..., o + 1, i + 1] = a(i, o) + a(o, i)
    q = np.linalg.eigh(K)[1][..., -1]
    for i in range(1, len(q)):
        if q[i] @ q[i - 1] < 0:
            q[i] = -q[i]
    return q


def mat(q):
    q = q / np.linalg.norm(q, axis=-1, keepdims=True)
    w, x, y, z = np.moveaxis(q, -1, 0)
    return np.stack([1 - 2 * (y * y + z * z), 2 * (x * y - w * z), 2 * (x * z + w * y), 2 * (x * y + w * z), 1 - 2 * (x * x + z * z),
                     2 * (y * z - w * x), 2 * (x * z - w * y), 2 * (y * z + w * x), 1 - 2 * (x * x + y * y)], -1).reshape(q.shape[:-1] + (3, 3))


def about(axis, rad):
    axis = np.asarray(axis, float) / np.linalg.norm(axis)
    return mat(np.concatenate([[np.cos(rad / 2)], np.sin(rad / 2) * axis]))


def between(a, b):
    a, b = a / np.linalg.norm(a), b / np.linalg.norm(b)
    return mat(np.concatenate([[1 + a @ b], np.cross(a, b)]))


def loop(x, harmonics=7):
    """One stride (last pose = first pose of the next) -> N poses that join up smoothly."""
    x = np.asarray(x, float)
    n = len(x) - 1
    x = x[:-1] - (x[-1] - x[0]) * (np.arange(n) / n - 0.5).reshape((-1,) + (1,) * (x.ndim - 1))
    f = np.fft.rfft(x, axis=0) / n
    p = np.arange(N) / N
    out = np.zeros((N,) + x.shape[1:]) + f[0].real
    for h in range(1, harmonics + 1):
        w = np.exp(2j * np.pi * h * p).reshape((-1,) + (1,) * (x.ndim - 1))
        out += 2 * (f[h] * w).real
    return out


def at(x, p):
    """Read a looped curve at any point of the stride."""
    p = np.asarray(p) % 1.0 * N
    i = np.floor(p).astype(int)
    f = (p - i).reshape((-1,) + (1,) * (x.ndim - 1))
    return x[i % N] * (1 - f) + x[(i + 1) % N] * f


PAST = 0.55  # see make(): how much of his trailing and reaching is kept


def soft_past(x, r=0.05):
    """x where it is above 0, else 0, with a rounded corner."""
    return 0.5 * (x + np.sqrt(x * x + r * r))


other = lambda n: n[:-2] + {"_l": "_r", "_r": "_l"}[n[-2:]] if n[-2:] in ("_l", "_r") else n


# --- one clip ----------------------------------------------------------------
def stance_of(toe, fps):
    v = np.linalg.norm(np.gradient(toe, axis=0)[:, [0, 2]], axis=1) * fps
    return (toe[:, 1] < np.percentile(toe[:, 1], 4) + 0.05) & (v < 1.8)


def make(name, c, folder, rest):
    b = Bvh(os.path.join(folder, c["file"] + ".bvh"))
    a, e = c["cycle"][0] + 1, c["cycle"][1] + 1  # pose 0 is the T-pose
    hips = b.at("Hips")
    go = hips[e] - hips[a]
    yaw = about([0, 1, 0], -np.arctan2(go[0], go[2]))  # he runs toward +z
    size = rest["pelvis"]["pos"][1] / hips[0][1]
    # how far each bone has turned from the T-pose, over one stride
    turn = {}
    for bone, src in MAP.items():
        k = b.names.index(src)
        turn[bone] = quat(yaw @ b.rot[a:e + 1, k] @ b.rot[0, k].T)
        if turn[bone][-1] @ turn[bone][0] < 0:
            raise SystemExit("half turn in " + bone)
        turn[bone] = loop(turn[bone])
    way = (yaw @ (hips[a:e + 1] - hips[a]).T).T * size
    way = loop(way - np.outer(np.linspace(0, 1, len(way)), way[-1] * [1, 0, 1]))
    way -= way.mean(0)
    # Which part of the stride the left foot is down, and when the right one lands
    n = e - a
    down = {}
    for s, S in (("l", "Left"), ("r", "Right")):
        st = stance_of(b.at(S + "ToeBase")[1:], b.fps)
        st = np.array([st[min(a - 1 + (i % n), len(st) - 1)] for i in range(2 * n)])
        edges = np.where(np.diff(st.astype(int)) == 1)[0] + 1
        s0 = next((x for x in edges if x < n), 0) if s == "r" or not st[0] else 0
        s1 = s0
        while st[s1]:
            s1 += 1
        down[s] = (s0 / n, s1 / n)
    # He is a little uneven, and one stride is a small sample: average each step with the mirrored other one.
    # The legs fully (the loop must be clean), the upper body less, so it stays a person.
    shift = down["r"][0] - down["l"][0]
    if not 0.4 < shift < 0.6:
        shift = 0.5
    p = np.arange(N) / N
    even = {}
    for bone in MAP:
        flip = at(turn[other(bone)], p + 0.5) * [1, 1, -1, -1]
        flip *= np.sign(np.sum(flip * turn[bone], 1))[:, None]
        w = 0.5 if bone[:-2] in ("thigh", "calf", "foot", "ball") or bone == "pelvis" else 0.3
        q = turn[bone] * (1 - w) + flip * w
        even[bone] = q / np.linalg.norm(q, axis=1)[:, None]
    way = way * 0.5 + at(way, p + 0.5) * [-1, 1, 1] * 0.5
    src_down = np.mean([x[1] - x[0] for x in down.values()])

    # The clip's own timing: a foot is down for c["down"] of the stride. Read his stride faster or slower to
    # fit, the same for both feet (so the left foot's landing is 0 and the right one's 0.5).
    d = c["down"]
    def his(q):  # our place in the half stride -> his
        q = q % 1.0
        h, r = (0.0, q) if q < 0.5 else (0.5, q - 0.5)
        k = src_down / d
        return h + (r * k if r < d else src_down + (r - d) * (0.5 - src_down) / (0.5 - d))
    # soften the corner where the pace changes
    fine = np.array([his(x) for x in np.arange(600) / 600]) - np.arange(600) / 600
    kern = np.hanning(61); kern /= kern.sum()
    fine = np.convolve(np.concatenate([fine[-30:], fine, fine[:30]]), kern, "valid")
    ph = (p + down["l"][0] + fine[(p * 600).astype(int)]) % 1.0

    R = {bone: mat(at(even[bone], ph)) @ np.array(rest[bone]["rot"]) for bone in MAP}
    move = at(way, ph)

    # --- arms carrying something ---
    base = {}
    for s in "lr":
        for part in ("upperarm_", "lowerarm_", "hand_"):
            bone = part + s
            rel = quat(np.transpose(R["spine_03"], (0, 2, 1)) @ R[bone])
            mean = rel.mean(0) / np.linalg.norm(rel.mean(0))
            rel = mean + (rel - mean) * ARM_SWING[s]
            R[bone] = R["spine_03"] @ mat(rel)
        # the elbow hangs straighter: forearm and hand turn back toward the upper arm's line
        for i in range(N):
            up, low = R["upperarm_" + s][i][:, 1], R["lowerarm_" + s][i][:, 1]
            ax = np.cross(low, up)
            t = about(ax, np.radians(ELBOW_OPEN[s]))
            R["lowerarm_" + s][i] = t @ R["lowerarm_" + s][i]
        for part in ("upperarm_", "lowerarm_"):
            R[part + s] = about([0, 1, 0], np.radians(ARM_OUT[s])) @ R[part + s]
        # What the hand holds points along the hand's z: roll the forearm until, on average, it leans
        # CARRY_OUT to that side instead of across the body (a mace into the shield, a bow into the hood)
        side = 1.0 if s == "l" else -1.0
        hand = np.array(rest["lowerarm_" + s]["rot"]).T @ np.array(rest["hand_" + s]["rot"])
        def lean_out(roll):
            t = [(about(R["lowerarm_" + s][i][:, 1], np.radians(roll)) @ R["lowerarm_" + s][i] @ hand)[:, 2] for i in range(N)]
            return np.degrees(np.arcsin(np.array(t)[:, 0] * side))
        rolls = np.arange(-90, 91, 3.0)
        best = min(rolls, key=lambda r: abs(lean_out(r).mean() - CARRY_OUT[s]) + abs(r) * 0.01)
        print("   ", name, s, "leaned %.0f to %.0f deg out, rolled %.0f -> %.0f to %.0f" % (lean_out(0).min(), lean_out(0).max(), best, lean_out(best).min(), lean_out(best).max()))
        for i in range(N):
            R["lowerarm_" + s][i] = about(R["lowerarm_" + s][i][:, 1], np.radians(best)) @ R["lowerarm_" + s][i]
        # straight wrist: the hand is the forearm's own line
        wrist = np.array(rest["lowerarm_" + s]["rot"]).T @ np.array(rest["hand_" + s]["rot"])
        R["hand_" + s] = R["lowerarm_" + s] @ wrist

    # --- lean: the whole trunk tips from the hips, the head looks ahead ---
    tip = np.radians(c["lean"])
    for bone, share in (("pelvis", 0.55), ("spine_01", 0.75), ("spine_02", 0.9), ("spine_03", 1.0), ("neck_01", 0.6), ("Head", 0.15)):
        nod = np.radians(6.0) if bone == "Head" else 0.0  # eyes on the way ahead, not above it
        R[bone] = about([1, 0, 0], tip * share + nod) @ R[bone]
    for s in "lr":
        R["clavicle_" + s] = about([1, 0, 0], tip) @ R["clavicle_" + s]
        for part in ("upperarm_", "lowerarm_", "hand_"):  # arms keep hanging
            R[part + s] = about([1, 0, 0], tip * 0.35) @ R[part + s]

    # --- hips ---
    pelvis = np.array(rest["pelvis"]["pos"]) + move * [1.0, c["bounce"], 0.6] - [0, c["drop"], 0]
    off = lambda bone, par: np.array(rest[par]["rot"]).T @ (np.array(rest[bone]["pos"]) - np.array(rest[par]["pos"]))

    # --- legs: the ball of the foot follows the ground, then the leg is bent to reach it ---
    floor = rest["ball_l"]["pos"][1] + 0.004
    worst = 0.0
    balls = {}
    for s, first in (("l", 0.0), ("r", 0.5)):
        thigh, calf, foot, ball = ("%s_%s" % (x, s) for x in ("thigh", "calf", "foot", "ball"))
        hip = pelvis + R["pelvis"] @ off(thigh, "pelvis")
        knee0 = hip + R[thigh] @ off(calf, thigh)
        ankle0 = knee0 + R[calf] @ off(foot, calf)
        ball0 = ankle0 + R[foot] @ off(ball, foot)
        q = (p - first) % 1.0
        order = np.argsort(q)
        path = ball0.copy()
        sweep = c["stride"] * d
        # his swing, stretched so it starts where the foot lifts and ends where it lands
        land, lift = at(ball0, [first])[0], at(ball0, [first + d])[0]
        x_down = 0.5 * (land[0] + lift[0])
        for i in range(N):
            if q[i] <= d:
                path[i] = [x_down, floor, c["ahead"] - c["stride"] * q[i]]
            else:
                u = (q[i] - d) / (1 - d)
                k = u * u * (3 - 2 * u)
                stretch = sweep / (land[2] - lift[2])
                # only the way between lifting and landing is stretched; what goes past it (the foot
                # trailing behind, the reach before landing) keeps to about his own size or less
                f = (ball0[i][2] - lift[2]) / (land[2] - lift[2])
                past = soft_past(-f) - soft_past(f - 1.0)
                z = c["ahead"] - sweep + (f + past * (1 - PAST / stretch)) * sweep
                y = ball0[i][1] - (lift[1] * (1 - k) + land[1] * k) + floor
                x = ball0[i][0] - (lift[0] * (1 - k) + land[0] * k) + x_down
                path[i] = [x, max(y, floor), z]
        # The foot must leave and meet the ground at the ground's own speed: ease the ends of the swing.
        for i in range(N):
            if q[i] > d:
                since, until = q[i] - d, 1.0 - q[i]
                ease = 0.05
                if since < ease:
                    g = c["ahead"] - sweep - c["stride"] * since
                    w = (1 - since / ease) ** 2
                    path[i][2] = path[i][2] * (1 - w) + g * w
                if until < ease:
                    g = c["ahead"] + c["stride"] * until
                    w = (1 - until / ease) ** 2
                    path[i][2] = path[i][2] * (1 - w) + g * w
        heel = off(foot, foot) + np.array(rest[foot]["rot"]).T @ np.array([0, -rest[foot]["pos"][1] + 0.012, -0.055])
        flat = np.array(rest[ball]["rot"])
        # Where the leg would be too short, the heel lifts more, as a real foot does at the end of a step
        lift_by = np.zeros(N)
        full = np.linalg.norm(off(calf, thigh)) + np.linalg.norm(off(foot, calf))
        for i in range(N):
            while lift_by[i] < 25:
                a_ = path[i] - about([1, 0, 0], np.radians(lift_by[i])) @ R[foot][i] @ off(ball, foot)
                if np.linalg.norm(a_ - hip[i]) < 0.975 * full:
                    break
                lift_by[i] += 1.0
        wide = np.max([np.roll(lift_by, k) for k in range(-2, 3)], 0)
        soft = np.convolve(np.concatenate([wide[-3:], wide, wide[:3]]), [0.05, 0.12, 0.2, 0.26, 0.2, 0.12, 0.05], "valid")
        for i in range(N):
            R[foot][i] = about([1, 0, 0], np.radians(soft[i])) @ R[foot][i]
        for i in range(N):
            # toes flat while they carry him
            w = np.clip(min((q[i] + 0.02) / 0.05, (d + 0.05 - q[i]) / 0.05), 0, 1) if q[i] < 0.5 else np.clip((q[i] - 0.98) / 0.05, 0, 1)
            tq = quat(np.stack([R[ball][i], flat]))
            R[ball][i] = mat(tq[0] * (1 - w) + tq[1] * w)
            ankle = path[i] - R[foot][i] @ off(ball, foot)
            low = (ankle + R[foot][i] @ heel)[1]
            if low < 0.0:  # heel first: the ball comes down after it
                ankle[1] -= low; path[i][1] -= low
            L1, L2 = np.linalg.norm(off(calf, thigh)), np.linalg.norm(off(foot, calf))
            to = ankle - hip[i]
            D = np.linalg.norm(to)
            worst = max(worst, D / (L1 + L2))
            D = min(D, 0.998 * (L1 + L2))
            u = to / np.linalg.norm(to)
            hinge = knee0[i] - hip[i]
            bend = hinge - u * (hinge @ u)
            bend = bend + 0.25 * np.linalg.norm(hinge) * (np.array([0, 0, 1.0]) - u * u[2])  # never sideways or back
            bend /= np.linalg.norm(bend)
            ca = (L1 * L1 + D * D - L2 * L2) / (2 * L1 * D)
            knee = hip[i] + L1 * (u * ca + bend * np.sqrt(max(0, 1 - ca * ca)))
            R[thigh][i] = between(R[thigh][i] @ off(calf, thigh), knee - hip[i]) @ R[thigh][i]
            R[calf][i] = between(R[calf][i] @ off(foot, calf), hip[i] + u * D - knee) @ R[calf][i]
        balls[s] = path

    slide = [np.abs(np.diff(balls[s][[i for i in np.argsort((p - f) % 1.0) if (p[i] - f) % 1.0 <= d], 2]) + c["stride"] / N).max() for s, f in (("l", 0), ("r", 0.5))]
    print("%-7s his foot down %.0f%% -> %.0f%%, step lands %.2f, hips %.3f-%.3f (%.1f cm), %d steps/min at %.1f m/s, leg stretched to %.3f, slide %.4f, foot up to %.2f, extra heel %.0f"
          % (name, src_down * 100, d * 100, shift, pelvis[:, 1].min(), pelvis[:, 1].max(), np.ptp(pelvis[:, 1]) * 100, 120 * c["speed"] / c["stride"], c["speed"], worst, max(slide), balls["l"][:, 1].max(), soft.max()))
    # back to turns against the parent bone
    out = {}
    for bone in MAP:
        par = rest[bone]["parent"]
        pr = R[par] if par in R else np.tile(np.array(rest[par]["rot"]), (N, 1, 1))
        out[bone] = quat(np.transpose(pr, (0, 2, 1)) @ R[bone])[:, [1, 2, 3, 0]].round(6).tolist()  # x y z w
    root = rest["root"]
    pel = (np.array(root["rot"]).T @ (pelvis - np.array(root["pos"])).T).T
    return dict(length=c["stride"] / c["speed"], speed=c["speed"], stride=c["stride"], down=[0.0, d, 0.5, 0.5 + d], turns=out, pelvis=pel.round(6).tolist())


if __name__ == "__main__":
    folder, rest, out = sys.argv[1:4]
    rest = json.load(open(rest))
    json.dump({k: make(k, v, folder, rest) for k, v in CLIPS.items()}, open(out, "w"))
