"""Compares running recordings: python survey.py folder  (speed, stride, time on the ground, hips, lean)"""
import sys, glob, os
import numpy as np
from bvh import Bvh


def smooth(x, w=7):
    k = np.ones(w) / w
    return np.stack([np.convolve(np.pad(x[:, i], w // 2, mode="edge"), k, "valid") for i in range(x.shape[1])], 1)


def contacts(b, side, fwd):
    """Frames where the ball of the foot is down: low, and nearly still."""
    toe = smooth(b.at(side + "ToeBase")[1:])
    v = np.gradient(toe, axis=0) * b.fps
    low = np.percentile(toe[:, 1], 3)
    return (toe[:, 1] < low + 0.05) & (np.linalg.norm(v[:, [0, 2]], axis=1) < 1.8)


def spans(m):
    d = np.diff(np.concatenate([[0], m.astype(int), [0]]))
    return [(a, e) for a, e in zip(np.where(d == 1)[0], np.where(d == -1)[0]) if e - a >= 4]


if __name__ == "__main__":
    print("file   sec  m/s  (min-max)  strideM  steps/min down%  flight%  hipRange  lean  cycles")
    for f in sorted(glob.glob(os.path.join(sys.argv[1], "*.bvh"))):
        b = Bvh(f)
        hip = b.at("Hips")[1:]
        t = len(hip) / b.fps
        path = hip[-1] - hip[0]; path[1] = 0
        fwd = path / np.linalg.norm(path)
        v = np.gradient(smooth(hip, 25) @ fwd) * b.fps
        L, R = contacts(b, "Left", fwd), contacts(b, "Right", fwd)
        sl, sr = spans(L), spans(R)
        full = [(s[i][0], s[i + 1][0]) for s in (sl, sr) for i in range(len(s) - 1)]
        if not full:
            print(os.path.basename(f), "%.2f %.2f no full stride" % (t, v.mean()), sl, sr); continue
        a, e = min(x[0] for x in full), max(x[1] for x in full)
        T = np.mean([(y - x) / b.fps for x, y in full])
        dist = np.mean([(hip[y] - hip[x]) @ fwd for x, y in full])
        down = np.mean([(y - x) for x, y in sl[:-1] + sr[:-1]]) / b.fps / T
        fl = np.mean(~(L | R)[a:e])
        chest = b.at("Neck")[1:] - hip
        lean = np.degrees(np.arctan2(chest @ fwd, chest[:, 1]))[a:e].mean()
        print("%s %.2f %5.2f (%.2f-%.2f)  %.2f   %3.0f   %4.1f   %4.1f   %.3f-%.3f (%.3f) %4.1f  %s" % (os.path.basename(f)[:5], t, dist / T, v[a:e].min(), v[a:e].max(),
              dist, 120 / T, down * 100, fl * 100, hip[a:e, 1].min(), hip[a:e, 1].max(), np.ptp(hip[a:e, 1]), lean, full))
