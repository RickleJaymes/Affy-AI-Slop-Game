"""Grows trees and bushes from tapered tubes and leaf cards (atlas: assets/textures/leaves.png).
Vertex colour: R = sway (0 at the root), G = flutter, B = shading, A = random per card."""
import numpy as np

import export

f32 = np.float32


class Plant:
    def __init__(self, seed):
        self.rng = np.random.default_rng(seed)
        self.wood, self.leaf = [], []          # tuples of verts, normals, uvs, colors, tris

    def tube(self, pts, radii, sides=7, height=10.0, bend=1.0):
        pts, n = np.array(pts, f32), len(pts)
        ang = np.linspace(0, 2 * np.pi, sides + 1)
        verts, normals, uvs, cols, tris = [], [], [], [], []
        run = 0.0
        for i in range(n):
            t = pts[min(i + 1, n - 1)] - pts[max(i - 1, 0)]
            t = t / np.linalg.norm(t)
            a = np.cross(t, [0, 0, 1] if abs(t[2]) < 0.8 else [1, 0, 0])
            a /= np.linalg.norm(a)
            b = np.cross(t, a)
            if i:
                run += np.linalg.norm(pts[i] - pts[i - 1])
            for k, g in enumerate(ang):
                d = a * np.cos(g) + b * np.sin(g)
                verts.append(pts[i] + d * radii[i])
                normals.append(d)
                uvs.append((k / sides * max(1, round(radii[0] * 6)), run * 0.6))
                cols.append((min(max(pts[i][1], 0) / height, 1) ** 1.6 * bend, 0, 0.55 + 0.45 * min(1, pts[i][1] / 1.2), 0))
        s = sides + 1
        for i in range(n - 1):
            for k in range(sides):
                q = i * s + k
                tris += [(q, q + 1, q + s), (q + 1, q + s + 1, q + s)]
        self.wood.append((verts, normals, uvs, cols, tris))

    def card(self, root, along, up, length, width, cell, center, height, droop=0.0, segs=2, shade=1.0):
        """A bent quad. `cell` 0 = conifer branch (root at the bottom of the picture), 1 = leaf cluster."""
        root, along, up = np.array(root, f32), np.array(along, f32), np.array(up, f32)
        along /= np.linalg.norm(along)
        side = np.cross(along, up)
        side /= np.linalg.norm(side)
        up = np.cross(side, along)
        phase = self.rng.random()
        verts, normals, uvs, cols, tris = [], [], [], [], []
        for i in range(segs + 1):
            t = i / segs
            p = root + along * length * t - np.array([0, 1, 0]) * droop * t * t * length
            for sx in (-0.5, 0.5):
                q = p + side * width * sx
                verts.append(q)
                n = (q - center) * (1, 0.8, 1) + np.array([0, 0.35, 0])
                normals.append(n / np.linalg.norm(n))
                uvs.append((cell * 0.5 + 0.005 + (sx + 0.5) * 0.49, 1 - t * 0.985 - 0.005))
                depth = np.linalg.norm((q - center) * (1, 0, 1)) / max(length, 0.1)
                cols.append((min(max(q[1], 0) / height, 1) ** 1.6, 0.25 + 0.75 * t, shade * (0.5 + 0.5 * min(1, depth)), phase))
        for i in range(segs):
            q = i * 2
            tris += [(q, q + 1, q + 2), (q + 1, q + 3, q + 2)]
        self.leaf.append((verts, normals, uvs, cols, tris))

    def write(self, name, meta):
        surfaces = []
        for label, parts in (("wood", self.wood), ("leaves", self.leaf)):
            if not parts:
                continue
            base, tris = 0, []
            for q in parts:
                tris.append(np.array(q[4]) + base)
                base += len(q[0])
            cat = lambda i: np.concatenate([np.array(q[i], f32) for q in parts])
            surfaces.append({"name": label, "verts": cat(0), "normals": cat(1), "uvs": cat(2), "colors": cat(3), "custom": np.ones((base, 4), f32),
                             "bones": None, "weights": None, "indices": np.concatenate(tris), "lods": []})
        export.write(name, surfaces, meta)


def pine(seed, h=10.5, spread=2.3, bare=0.16):
    p = Plant(seed)
    r = p.rng
    lean = r.normal(0, 0.25, 2)
    trunk = [(lean[0] * t * t, h * t, lean[1] * t * t) for t in np.linspace(0, 1, 7)]
    p.tube([(trunk[0][0], -0.3, trunk[0][2])] + trunk, [0.3, 0.24] + [0.2 * (1 - t) + 0.02 for t in np.linspace(0.12, 1, 6)], 8, h)
    rows = 13
    for i in range(rows):
        t = i / (rows - 1)
        y = h * (bare + (0.97 - bare) * t)
        reach = spread * (1 - t) ** 0.8 * r.uniform(0.85, 1.1) + 0.35
        n = max(4, int(8.2 - t * 4.4))
        c = np.array([lean[0] * (y / h) ** 2, y - reach * 0.25, lean[1] * (y / h) ** 2])
        for k in range(n):               # boughs of uneven length, each rolled a little so none is seen edge-on
            a = (k + r.uniform(-0.28, 0.28)) / n * 2 * np.pi + i * 1.3
            d = np.array([np.cos(a), r.uniform(-0.02, 0.2) + 0.5 * t, np.sin(a)])
            tilt = r.uniform(0.25, 0.65) * (1 if (k + i) % 2 else -1)
            long = reach * r.uniform(0.78, 1.18)
            p.card((c[0], y + r.uniform(-0.18, 0.18), c[2]), d, (-np.sin(a) * tilt, 1, np.cos(a) * tilt), long, long * 0.96 + 0.12, 0, c, h, droop=0.42 * (1 - t) + 0.06, shade=0.76 + 0.18 * t)
    for k in range(3):
        a = k * np.pi / 3
        p.card((lean[0] * 0.92, h * 0.93, lean[1] * 0.92), (0.01, 1, 0), (np.cos(a), 0, np.sin(a)), 1.1, 0.75, 0, np.array([lean[0], h * 0.9, lean[1]]), h, segs=1, shade=0.8)
    return p


def broadleaf(seed, h=7.5, crown=2.9, leaves=True):
    p = Plant(seed)
    r = p.rng
    fork = h * 0.34
    p.tube([(0, -0.3, 0), (0, 0, 0), (0.05, fork * 0.5, 0.03), (0.08, fork, -0.02)], [0.42, 0.29, 0.22, 0.2], 9, h, 0.6)
    tips = []
    for k in range(6):
        a = k / 6 * 2 * np.pi + r.uniform(-0.3, 0.3)
        out, top = crown * r.uniform(0.45, 0.8), h * r.uniform(0.66, 0.9)
        mid = (np.cos(a) * out * 0.45, fork + (top - fork) * 0.5, np.sin(a) * out * 0.45)
        end = (np.cos(a) * out, top, np.sin(a) * out)
        p.tube([(0.08, fork - 0.1, -0.02), mid, end], [0.15, 0.09, 0.03], 6, h)
        tips += [end, mid]
        for j in range(2 if leaves else 4):
            b = a + r.uniform(-1.1, 1.1)
            s = np.array(mid) + (np.array(end) - np.array(mid)) * r.uniform(0.1, 0.9)
            e = s + np.array([np.cos(b), r.uniform(0.2, 0.9), np.sin(b)]) * r.uniform(0.7, 1.5)
            p.tube([s, (s + e) / 2 + r.normal(0, 0.08, 3), e], [0.055, 0.035, 0.012], 4, h)
            tips.append(tuple(e))
    if leaves:
        c = np.array([0, h * 0.68, 0])
        for i in range(74):
            v = r.normal(size=3)
            v /= np.linalg.norm(v)
            q = c + v * (crown, h * 0.31, crown) * r.uniform(0.55, 1.0) ** 0.6
            d = r.normal(size=3)
            size = r.uniform(1.25, 1.95)
            d /= np.linalg.norm(d)
            p.card(q - d * size / 2, d, v + (0.01, 0.02, 0), size, size, 1, c, h, segs=1, shade=0.62 + 0.42 * (v[1] * 0.5 + 0.5))
    return p


def bush(seed):
    p = Plant(seed)
    r = p.rng
    c = np.array([0, 0.35, 0])
    for i in range(20):
        v = r.normal(size=3)
        v[1] = abs(v[1]) * 0.8
        v /= np.linalg.norm(v)
        q = c + v * (0.62, 0.55, 0.62) * r.uniform(0.35, 1)
        d = r.normal(size=3) + (0, 0.8, 0)
        d /= np.linalg.norm(d)
        size = r.uniform(0.65, 1.0)
        p.card(q - d * size / 2, d, v + (0.01, 0.02, 0), size, size, 1, c, 2.2, segs=1, shade=0.6 + 0.45 * v[1])
    return p


PLANTS = {
    "pine_a": lambda: pine(3), "pine_b": lambda: pine(8, 13.0, 2.6, 0.24), "pine_c": lambda: pine(11, 6.5, 1.8, 0.08),
    "oak_a": lambda: broadleaf(4), "oak_b": lambda: broadleaf(9, 9.0, 3.4), "dead_tree": lambda: broadleaf(21, 8.0, 2.8, False), "bush": lambda: bush(5),
}


def build(name):
    PLANTS[name]().write(name, {"plant": True})
