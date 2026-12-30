"""Reads a BVH motion file (Carnegie Mellon library, cgspeed conversion): bone positions and turns in metres."""
import numpy as np

UNIT = 2.54 / 0.45 / 100.0  # the library's length unit, in metres


def _rot(axis, deg):
    a = np.radians(deg)
    c, s, o, i = np.cos(a), np.sin(a), np.zeros_like(a), np.ones_like(a)
    m = {"X": [i, o, o, o, c, -s, o, s, c], "Y": [c, o, s, o, i, o, -s, o, c], "Z": [c, -s, o, s, c, o, o, o, i]}[axis]
    return np.stack(m, -1).reshape(a.shape + (3, 3))


class Bvh:
    def __init__(self, path):
        names, parents, offsets, chans, stack, cur = [], [], [], [], [], -1
        lines = open(path).read().split("\n")
        i, end = 0, False
        while not lines[i].startswith("MOTION"):
            w = lines[i].split()
            if w and w[0] in ("ROOT", "JOINT"):
                names.append(w[1]); parents.append(stack[-1] if stack else -1); offsets.append(None); chans.append([])
                cur = len(names) - 1
            elif w and w[0] == "End":
                end = True
            elif w and w[0] == "{":
                stack.append(cur)
            elif w and w[0] == "}":
                stack.pop(); end = False
            elif w and w[0] == "OFFSET" and not end:
                offsets[cur] = [float(x) for x in w[1:4]]
            elif w and w[0] == "CHANNELS":
                chans[cur] = w[2:]
            i += 1
        n = int(lines[i + 1].split()[1])
        self.fps = round(1.0 / float(lines[i + 2].split()[2]))
        data = np.array([[float(x) for x in l.split()] for l in lines[i + 3:i + 3 + n]])
        self.names, self.parents = names, parents
        self.rot, self.pos = np.zeros((n, len(names), 3, 3)), np.zeros((n, len(names), 3))
        k = 0
        for b, ch in enumerate(chans):
            local, move = np.broadcast_to(np.eye(3), (n, 3, 3)), np.tile(offsets[b], (n, 1))
            for c in ch:
                if c.endswith("position"):
                    move[:, "XYZ".index(c[0])] = data[:, k]
                else:
                    local = local @ _rot(c[0], data[:, k])
                k += 1
            p = parents[b]
            if p < 0:
                self.rot[:, b], self.pos[:, b] = local, move
            else:
                self.rot[:, b] = self.rot[:, p] @ local
                self.pos[:, b] = self.pos[:, p] + np.einsum("nij,nj->ni", self.rot[:, p], move)
        self.pos *= UNIT

    def at(self, name):
        return self.pos[:, self.names.index(name)]
