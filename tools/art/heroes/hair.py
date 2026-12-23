"""Hair and beards built from locks: thousands of little capsules along curved strands, looked up with a tree."""
import numpy as np
from scipy.spatial import cKDTree

from sdf import *

from .paint import fbm, mix, noise, ramp, rgb


class Locks:
    """Strands in head space. `paths`: list of (points (n, 3), radii (n,)) already sampled densely."""

    def __init__(self, paths, streak=.10):
        self.streak = streak
        self.c = np.concatenate([p for p, _ in paths]).astype(f32)
        self.r = np.concatenate([r for _, r in paths]).astype(f32)
        self.id = np.concatenate([np.full(len(p), i) for i, (p, _) in enumerate(paths)])
        self.t = np.concatenate([np.linspace(0, 1, len(p)) for p, _ in paths]).astype(f32)
        way = [np.gradient(p, axis=0) for p, _ in paths]
        self.way = np.concatenate([w / np.maximum(length(w)[:, None], 1e-6) for w in way]).astype(f32)
        self.tree = cKDTree(self.c)
        self.lo, self.hi = self.c.min(0) - .02, self.c.max(0) + .02

    def nearest(self, h, k=5):
        """Distance to the closest lock and the sample it belongs to. Far away only a rough distance."""
        out = np.maximum(np.maximum(self.lo - h, h - self.hi).max(1), .012).astype(f32)
        who = np.zeros(len(h), np.int64)
        inside = np.all((h > self.lo) & (h < self.hi), 1)
        if inside.any():
            q = h[inside]
            dist, i = self.tree.query(q, k=k, distance_upper_bound=.03)
            miss = ~np.isfinite(dist)
            i = np.where(miss, 0, i)
            d = np.where(miss, .03, dist.astype(f32) - self.r[i])
            # distance to the axis instead of the bead makes smooth ropes
            off = q[:, None] - self.c[i]
            along = np.einsum("nkj,nkj->nk", off, self.way[i])
            axis = np.sqrt(np.maximum((off ** 2).sum(-1) - np.clip(np.abs(along), 0, self.r[i] * .9) ** 2, 0)) - self.r[i]
            d = np.where(miss, .012, axis)
            best = d.argmin(1)
            rows = np.arange(len(q))
            who[inside] = i[rows, best]
            fine = 0.0
            if self.streak:                 # single hairs along the lock
                j = who[inside]
                o, w = q - self.c[j], self.way[j]
                a = o - w * (o * w).sum(1)[:, None]
                fine = self.streak * self.r[j] * np.sin(np.arctan2(a[:, 0] + a[:, 2] * .6, a[:, 1] + a[:, 2] * .4) * 9 + self.id[j])
            out[inside] = d[rows, best] + fine
        return out, who


def scalp(n, line, seed=0, top=.262):
    """Even points on the skull where hair grows, with outward normals. `line(p)` > 0 keeps a point."""
    rng = np.random.default_rng(seed)
    k = np.arange(n * 3) + .5
    phi, th = np.arccos(1 - 2 * k / (n * 3)), np.pi * (1 + 5 ** .5) * k
    d = np.stack([np.cos(th) * np.sin(phi), np.cos(phi), np.sin(th) * np.sin(phi)], 1)
    d += rng.normal(0, .02, d.shape)
    d /= np.linalg.norm(d, axis=1)[:, None]
    p = np.array([0, .1605, .0175]) + d * (.0765, .0975, .0985)
    normal = d / (.0765, .0975, .0985)
    normal /= np.linalg.norm(normal, axis=1)[:, None]
    keep = line(p) > 0
    return p[keep], normal[keep], rng


def hairline(p, front=.205, side=.125, back=.045, ear=.012):
    """> 0 where hair grows. Heights of the line at the forehead, before the ear and in the neck."""
    x, y, z = np.abs(p[:, 0]), p[:, 1], p[:, 2]
    a = np.arctan2(x, -z)                                               # 0 front, pi back
    f = np.interp(a, [0, .45, .8, 1.0, 1.25, 1.55, 1.85, 2.2, np.pi], [front, front, front - .004, front - .03, side, side - .012, .1, back + .03, back])
    return y - f


def path(points, radius, spacing=.35, taper=(1, 1)):
    """Smooth strand through a few points (Catmull-Rom), radius from taper[0] to taper[1]."""
    q = np.asarray(points, np.float64)
    q = np.concatenate([[2 * q[0] - q[1]], q, [2 * q[-1] - q[-2]]])
    seg = np.linalg.norm(np.diff(q[1:-1], axis=0), axis=1)
    out = []
    for i in range(len(seg)):
        n = max(2, int(np.ceil(seg[i] / (radius * spacing))))
        t = np.linspace(0, 1, n, endpoint=i == len(seg) - 1)[:, None]
        a, b, c, d = q[i], q[i + 1], q[i + 2], q[i + 3]
        out.append(.5 * (2 * b + (c - a) * t + (2 * a - 5 * b + 4 * c - d) * t ** 2 + (3 * b - a - 3 * c + d) * t ** 3))
    p = np.concatenate(out)
    t = np.linspace(0, 1, len(p))
    return p, radius * (taper[0] + (taper[1] - taper[0]) * t)


def frame(n):
    a = np.cross(n, [0, 1, 0]) if abs(n[1]) < .9 else np.cross(n, [1, 0, 0])
    a /= np.linalg.norm(a)
    return a, np.cross(n, a)


def curls(n, line, coil=.0062, tube=.0026, lift=.012, turns=1.6, seed=0, puff=lambda p: 1.0):
    """A head full of tight corkscrews standing off the scalp."""
    pts, nor, rng = scalp(n, line, seed)
    out = []
    for p, m in zip(pts, nor):
        a, b = frame(m)
        tip = rng.normal(0, .55, 2)
        way = m + (a * tip[0] + b * tip[1]) * .6
        way /= np.linalg.norm(way)
        u, w = frame(way)
        k = float(puff(p))
        steps = int(16 * turns)
        t = np.linspace(0, 1, steps)
        ph = rng.uniform(0, 6.28) + t * turns * 6.283 * rng.choice([-1, 1])
        c = coil * rng.uniform(.75, 1.2) * (.75 + .35 * t)
        q = p - m * .003 + way * (t * lift * k * rng.uniform(.75, 1.25))[:, None] + (u * np.cos(ph)[:, None] + w * np.sin(ph)[:, None]) * c[:, None]
        q, r = path(q[::2], tube * rng.uniform(.85, 1.15), .5, (1.05, .8))
        out.append((q, r))
    return out


def waves(n, line, flow, long=.05, tube=.0055, lift=.012, wave=.006, seed=0, freq=1.3, jitter=.25, thin=.35, rise=lambda p: 1.0, clump=11):
    """Locks that lie along `flow(p)` in loose waves."""
    pts, nor, rng = scalp(n, line, seed)
    out = []
    # Neighbours share a direction and a wave, so the hair falls in clumps.
    mids = pts[rng.choice(len(pts), max(len(pts) // clump, 1), replace=False)]
    home = cKDTree(mids).query(pts)[1]
    bias, phase, turn, size = rng.normal(0, jitter, (len(mids), 3)), rng.uniform(0, 6.28, len(mids)), rng.choice([-1, 1], len(mids)), rng.uniform(.75, 1.25, len(mids))
    for p, m, c_ in zip(pts, nor, home):
        way = flow(p) + bias[c_] + rng.normal(0, .07, 3) + (mids[c_] - p) * 14
        way -= m * (way @ m)
        way /= np.linalg.norm(way) + 1e-9
        side = np.cross(m, way)
        l = long * size[c_] * rng.uniform(.85, 1.15)
        k = float(rise(p)) * size[c_]
        ph, sgn = phase[c_] + rng.normal(0, .25), turn[c_]
        q, pos, d = [], p - m * .002, way.copy()
        for i in range(8):
            t = i / 7
            c = np.array([0, .1605, .0175])
            o = (pos - c) / (.0765, .0975, .0985)
            up = o / np.array([.0765, .0975, .0985])
            up /= np.linalg.norm(up)
            q.append(pos + up * lift * k * np.sin(min(t * 1.5, 1) * np.pi * .62) * rng.uniform(.9, 1.1) + side * sgn * wave * np.sin(ph + t * 6.28 * freq) * (.4 + t))
            d = d - up * (d @ up) * .9 + np.array([0, -.12, 0]) * t
            d /= np.linalg.norm(d)
            pos = pos + d * l / 7
            o = (pos - c) / (.0765, .0975, .0985)
            if np.linalg.norm(o) < 1:                                       # never into the skull
                pos = c + o / np.linalg.norm(o) * (.0765, .0975, .0985)
        out.append(path(q, tube * rng.uniform(.75, 1.2), .4, (1.0, thin)))
    return out


def paint_locks(locks, color, tip=None, gloss=.5, streak=700, seed=3):
    """Strands running along every lock, darker toward the roots and between the locks."""
    dark, light = rgb(color) * .45, rgb(tip or color)

    def f(look):
        h = look.head
        d, who = locks.nearest(h)
        flat = ramp(d, .0015, .004)                                    # scalp between the locks
        way = locks.way[who]
        off = h - locks.c[who]
        a = off - way * (off * way).sum(1)[:, None]
        ang = np.arctan2(a[:, 0] + a[:, 2] * .6, a[:, 1] + a[:, 2] * .4)
        t = locks.t[who]
        fine = noise(np.stack([ang * 3.2 + locks.id[who] * 3.7, t * 5, locks.id[who] * 1.9], 1), 1.0, seed)
        tone = np.clip(.18 + .55 * t + .75 * (fine - .5), 0, 1)
        col = mix(dark, light, tone)
        var = noise(np.stack([locks.id[who] * .73, locks.id[who] * 1.31, t * 0], 1), 1.0, 2)
        col = col * (.72 + .56 * var)[:, None]
        comb = noise(h, (620, 90, 420), seed)
        col = mix(col, mix(dark, light, .1 + .6 * comb), flat)
        if look.ao is not None:
            col = col * (.45 + .55 * look.ao)[:, None]
        return col, gloss + .12 * (1 - tone), 0.0
    return f


def paint_strands(color, tip=None, direction=(0, 1, 0), fine=520, gloss=.55, seed=5):
    """Short hair lying flat: streaks across `direction`."""
    dark, light = rgb(color) * .5, rgb(tip or color)
    scale = np.where(np.abs(np.array(direction)) > .5, 60, fine)

    def f(look):
        h = look.head
        n = noise(h + (noise(h, 40, 8)[:, None] - .5) * .006, scale, seed)
        n2 = noise(h, np.where(np.abs(np.array(direction)) > .5, 25, 170), seed + 1)
        col = mix(dark, light, np.clip(.62 * n + .5 * n2 - .1, 0, 1))
        return col, gloss, 0.0
    return f
