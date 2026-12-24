"""Hair from real locks: curves with body, grown out of the scalp, melted together into one light mesh that keeps their relief."""
import os

import numpy as np

from heroes.paint import fbm, mix, noise, rgb

from . import cloth, geo, human
from .geo import step
from .shapes import Part, curve, grid, unit


def scalp(h, line, count, seed=0, gap=.0):
    """Even points on the head where line(q) > 0; q = head space (metres from the neck joint, 1 = head size). Returns points, normals, q."""
    rng = np.random.default_rng(seed)
    f = human.DATA["faces"][human.SKIN]
    q = (h.verts - (0, h.head_y, 0)) / h.head_size
    k = (q[f][:, :, 1].min(1) > -.10) & (np.abs(q[f][:, :, 0]).max(1) < .12)
    t = geo.tri(f[k])
    n = geo.normals(h.verts, geo.tri(f))
    a = np.linalg.norm(np.cross(h.verts[t[:, 1]] - h.verts[t[:, 0]], h.verts[t[:, 2]] - h.verts[t[:, 0]]), axis=1)
    many = count * 14
    i = rng.choice(len(t), many, p=a / a.sum())
    u, w = rng.random(many), rng.random(many)
    s = u + w > 1
    u[s], w[s] = 1 - u[s], 1 - w[s]
    b = np.stack([1 - u - w, u, w], 1)[:, :, None]
    p, nn = (h.verts[t[i]] * b).sum(1), unit((n[t[i]] * b).sum(1))
    qq = (p - (0, h.head_y, 0)) / h.head_size
    ok = (line(qq) > 0) & (nn @ np.array([0, 0, 0]) == 0) & not_ear(h, p)
    p, nn, qq = p[ok], nn[ok], qq[ok]
    # thin out to even spacing
    from scipy.spatial import cKDTree
    area = a.sum() / 2 * ok.mean()
    r = np.sqrt(area / max(count, 1)) * .80
    tree, keep = cKDTree(p), np.ones(len(p), bool)
    for j in range(len(p)):
        if keep[j]:
            for m in tree.query_ball_point(p[j], r):
                if m > j:
                    keep[m] = False
    return p[keep], nn[keep], qq[keep]


def not_ear(h, p):
    from .likeness import MIRROR
    out = np.ones(len(p), bool)
    ear = h.verts[[5413, 5768]].mean(0)
    size = np.linalg.norm(h.verts[5413] - h.verts[5768]) * .62
    for s in (1, -1):
        out &= np.linalg.norm((p - ear * (s, 1, 1)) * (.55, 1, 1.25), axis=1) > size
    return out


class Locks:
    """Collects strands as beads: centre, radius, position along, number of the lock, side vector for the fine hairs."""

    def __init__(self):
        self.c, self.r, self.t, self.id, self.way, self.n = [], [], [], [], [], 0

    def add(self, path, radius):
        n = len(path)
        self.c.append(path), self.r.append(np.broadcast_to(radius, n)), self.t.append(np.linspace(0, 1, n)), self.id.append(np.full(n, self.n))
        self.way.append(unit(np.gradient(path, axis=0)))
        self.n += 1

    def done(self):
        self.c, self.r, self.t, self.id, self.way = (np.concatenate(x) for x in (self.c, self.r, self.t, self.id, self.way))
        return self


def coil(p, n, length, lean, curl, turns, radius, rng, steps=26, start=0.0, flat=.0, taper=.55, droop=0.0, out=None, round_=False):
    """One curly lock: leaves the skin along n, leans over to `lean` and winds with radius curl."""
    t = np.linspace(0, 1, steps)
    way = unit(n * 1.0 + 0)
    end = unit(n * .55 + lean)
    axis = unit(way * (1 - t)[:, None] + end * t[:, None])
    ds = length / (steps - 1)
    mid = p + np.concatenate([[np.zeros(3)], np.cumsum(axis[1:] * ds, 0)])
    mid[:, 1] -= droop * t ** 2 * length
    a = unit(np.cross(axis, rng.normal(size=3)))
    b = np.cross(axis, a)
    ph = rng.random() * 6.28 + t * turns * 6.28 * (1 if rng.random() < .5 else -1)
    w = curl * geo.step(t, 0, .35)
    path = mid + a * (np.cos(ph) * w)[:, None] + b * (np.sin(ph) * w)[:, None]
    r = radius * (geo.step(t, -.1, .12)) * (1 - (1 - taper) * geo.step(t, .55, 1.0))
    if round_:                                      # the tip curls in and stays thick
        r = radius * geo.step(t, -.1, .12) * (1 - .30 * geo.step(t, .5, 1.0)) * (1 - .55 * geo.step(t, .93, 1.0))
    return path, r


def melt(name, locks, h, color, tris=9000, voxel=.0032, strands=9, tip=None, inner=None, density=1.6, gloss=.5, shade=.7, base=None, blend=.0022, fuzz=0.0, skin=(("head", 1.0),), line_ink=.8):
    """Turns locks into one closed mesh (marching cubes over their distance field) with colour that follows every hair."""
    from scipy.spatial import cKDTree
    from sdf import mesh
    if os.environ.get("SEW"):
        return Part(name, h.verts[:3], np.array([[0, 1, 2, 2]]))
    L = locks.done()
    tree = cKDTree(L.c)
    lo, hi = L.c.min(0) - .012, L.c.max(0) + .012
    solid = cKDTree(h.verts[human.SKIN_VERTS])
    sn = geo.normals(h.verts, geo.tri(human.DATA["faces"][human.SKIN]))[human.SKIN_VERTS]

    def look(p, k=6, reach=.02):
        d, i = tree.query(p, k=k, distance_upper_bound=reach, workers=4)
        miss = ~np.isfinite(d)
        i = np.where(miss, 0, i)
        off = p[:, None] - L.c[i]
        along = np.einsum("nkj,nkj->nk", off, L.way[i])
        axis = np.sqrt(np.maximum((off ** 2).sum(-1) - np.clip(np.abs(along), 0, L.r[i] * 1.1) ** 2, 0)) - L.r[i]
        return np.where(miss, .012, axis), i

    def field(p):
        p = np.asarray(p, float)
        d, i = look(p)
        near = np.sort(d, 1)
        out = near[:, 0] - np.maximum(blend - (near[:, 1] - near[:, 0]), 0) ** 2 / (4 * blend)
        if base is not None:
            out = np.minimum(out, base(p))
        return out.astype(np.float32)
    v, t, _ = mesh(field, lo.astype(np.float32), hi.astype(np.float32), voxel)
    v, t = v.astype(float), t.astype(int)
    # nothing deep under the skin
    d, i = solid.query(v)
    under = ((v - h.verts[human.SKIN_VERTS][i]) * sn[i]).sum(1) < -.006
    t = t[~under[t].all(1)]
    v, t = geo.compact(v, t)
    f = np.concatenate([t, t[:, 2:]], 1)
    n = geo.normals(v, t)
    if (n * (v - v.mean(0))).sum() < 0:
        f = np.stack([f[:, 2], f[:, 1], f[:, 0], f[:, 0]], 1)
    col, tp = rgb(color), rgb(tip or color)
    # how deep inside the head of hair: distance to the outermost locks
    c0 = np.array([0, h.head_y + .15 * h.head_size, .01])
    dr = unit(L.c - c0)
    rad = np.linalg.norm(L.c - c0, axis=1) + L.r
    shell = cKDTree(dr)
    few = np.random.default_rng(0).permutation(len(dr))[:6000]
    hull = np.array([np.quantile(rad[j], .93) if j else 0 for j in shell.query_ball_point(dr[few], .16)])
    hulltree = cKDTree(dr[few])

    def paint(K):
        p = K.p.astype(float)
        d, i = look(p, 3)
        rows = np.arange(len(p))
        j = i[rows, d.argmin(1)]
        w = L.way[j]
        o = p - L.c[j]
        o = o - w * (o * w).sum(1)[:, None]
        ref = unit(np.cross(w, unit(np.stack([np.sin(L.id[j] * 1.7), np.cos(L.id[j] * 2.3), np.sin(L.id[j] * .9)], 1))))
        ang = np.arctan2((o * np.cross(w, ref)).sum(1), (o * ref).sum(1))
        rnd = np.modf(np.sin(L.id[j] * 12.9898) * 43758.5)[0]
        s = np.sin(ang * strands + L.t[j] * 5 + rnd * 9) * .6 + .4 * np.sin(ang * strands * 2.3 + rnd * 30)
        cc = mix(np.broadcast_to(col, (len(p), 3)), tp, np.clip(L.t[j] * .9 - .15 + rnd * .25, 0, 1))
        cc = cc * (1 + .22 * rnd)[:, None]
        depth = (hulltree.query(unit(p - c0), k=1, workers=4)[1])
        deep = step(hull[depth] - np.linalg.norm(p - c0, axis=1), .002, .020)
        cc = mix(cc, cc * .30, deep * shade)
        cc = mix(cc, cc * .42, step(s, .15, .75) * .55)
        # light catches the crests that look up
        lit = step(K.n[:, 1] * .75 - K.n[:, 2] * .25 + .25 * s + (rnd - .1) * .35, .35, .85) * (1 - deep)
        cc = mix(cc, 1 - (1 - cc) * (1 - gloss * .42), lit)
        gapd = np.sort(d, 1)
        cc = mix(cc, cc * .18, (1 - step(np.abs(gapd[:, 1] - gapd[:, 0]), .0003, .0011)) * line_ink * .6)
        cc = mix(cc, cc * .2, step(-K.fine / .0012, .35, 1.0) * line_ink)
        cc = mix(cc, cc * .5, np.clip((.55 - K.ao) * 1.5, 0, 1))
        return cc, .55 - .15 * lit, 0.0, s * .00022
    return Part(name, v, f, paint=paint, skin=skin, tris=tris, density=density)


def head_shape(h, line, thick, res=.0055):
    """Distance function: a cap over the scalp of varying thickness, so that no skin shows between the locks. thick(q)."""
    from scipy.spatial import cKDTree
    f = human.DATA["faces"][human.SKIN]
    q = (h.verts - (0, h.head_y, 0)) / h.head_size
    k = (q[f][:, :, 1].min(1) > -.10) & (np.abs(q[f][:, :, 0]).max(1) < .12)
    v, g, = geo.compact(h.verts, f[k])
    v, g = cloth.subdivide(v, g, 2)
    n = geo.normals(v, geo.tri(g))
    qq = (v - (0, h.head_y, 0)) / h.head_size
    L = np.where(not_ear(h, v), np.clip(line(qq) / .010, -1, 1), -1)
    T = np.where(L > 0, thick(qq) * np.sqrt(np.clip(L, 0, 1)), -.004)
    tree = cKDTree(v)

    def dist(p):
        d, i = tree.query(p, k=3, distance_upper_bound=.04, workers=4)
        miss = ~np.isfinite(d[:, 0])
        i = np.where(np.isfinite(d), i, 0)
        w = np.where(np.isfinite(d), 1 / (d + 1e-4) ** 2, 0)
        w /= np.maximum(w.sum(1, keepdims=True), 1e-9)
        s = (((p[:, None] - v[i]) * n[i]).sum(-1) * w).sum(1)
        side = np.linalg.norm(p[:, None] - v[i], axis=-1).min(1)
        out = np.where(s > 0, np.maximum(s, side * .9), s) - (T[i] * w).sum(1)
        return np.where(miss, .03, out)
    return dist
