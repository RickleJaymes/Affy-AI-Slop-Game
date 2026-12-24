"""Things to wear that don't hang: bands, collars, pockets, buttons, shoes. Every function returns a Part or (verts, quads)."""
from dataclasses import dataclass, field
from typing import Any

import numpy as np
import bpy  # noqa: F401  (brings mathutils)
from mathutils import Vector
from mathutils.bvhtree import BVHTree

from . import geo


@dataclass
class Part:
    name: str
    v: Any                         # vertices
    f: Any                         # quads, triangles repeat their last corner
    paint: Any = None              # painter, see paint.py
    skin: Any = "cloth"            # "cloth" = like the body below; ((bone, share), ...) = stiff; or a function(points) -> weights
    rest: Any = None               # where a point was before it fell: patterns and seams follow the cloth
    a: Any = None                  # arm space
    arm: Any = None                # 0..1, on a sleeve
    uv: Any = None                 # free coordinates for the painter
    edge: Any = None               # metres to the nearest open edge
    tris: int = 800                # budget
    density: float = 1.0           # texture pixels per metre compared to the rest
    keep: Any = field(default=None)       # function(points) -> bool, triangles to keep even if hidden
    grow: float = 0.0

    def __post_init__(self):
        self.v, self.f = np.asarray(self.v, float), np.asarray(self.f, int)
        n = len(self.v)
        for k, size in (("rest", 3), ("a", 3), ("uv", 2)):
            if getattr(self, k) is None:
                setattr(self, k, self.v.copy() if k == "rest" else np.zeros((n, size)))
        for k in ("arm", "edge"):
            if getattr(self, k) is None:
                setattr(self, k, np.zeros(n) if k == "arm" else np.full(n, 9.0))

    def moved(self, fn):
        self.v = fn(self.v)
        return self


def join(name, parts, **o):
    """One part from several with the same painter."""
    at, v, f = 0, [], []
    for p in parts:
        v.append(p.v), f.append(p.f + at)
        at += len(p.v)
    get = lambda k: np.concatenate([getattr(p, k) for p in parts])
    return Part(name, np.concatenate(v), np.concatenate(f), rest=get("rest"), a=get("a"), arm=get("arm"), uv=get("uv"), edge=get("edge"), **{"paint": parts[0].paint, "skin": parts[0].skin, **o})


def grid(nu, nv, closed_u=False, closed_v=False):
    """Quads of a sheet of nu x nv points (index = i * nv + j)."""
    i, j = np.meshgrid(np.arange(nu if closed_u else nu - 1), np.arange(nv if closed_v else nv - 1), indexing="ij")
    i, j = i.ravel(), j.ravel()
    k = lambda a, b: (a % nu) * nv + b % nv
    return np.stack([k(i, j), k(i + 1, j), k(i + 1, j + 1), k(i, j + 1)], 1)


def unit(a):
    return a / np.maximum(np.linalg.norm(a, axis=-1, keepdims=True), 1e-12)


def curve(points, n):
    """Smooth line through points, n samples evenly spread."""
    from scipy.interpolate import CubicSpline
    p = np.asarray(points, float)
    if len(p) == 2:
        return p[0] + (p[1] - p[0]) * np.linspace(0, 1, n)[:, None]
    t = np.r_[0, np.cumsum(np.linalg.norm(np.diff(p, axis=0), axis=1) ** .5 + 1e-9)]
    fine = CubicSpline(t, p)(np.linspace(0, t[-1], n * 8))
    s = np.r_[0, np.cumsum(np.linalg.norm(np.diff(fine, axis=0), axis=1))]
    q = np.linspace(0, s[-1], n)
    return np.stack([np.interp(q, s, fine[:, k]) for k in range(p.shape[1])], 1)


def frames(path, up=(0, 1, 0)):
    """Tangent, side and up along a path, turning as little as possible."""
    t = unit(np.gradient(path, axis=0))
    u = np.zeros_like(path)
    a = np.asarray(up, float)
    if abs(t[0] @ a) > .95:
        a = np.array([1., 0, 0])
    a = a - t[0] * (a @ t[0])
    for i in range(len(path)):
        a = a - t[i] * (a @ t[i])
        a /= max(np.linalg.norm(a), 1e-9)
        u[i] = a
    return t, np.cross(t, u), u


def tube(path, radius, sides=10, flat=1.0, caps=True, up=(0, 1, 0), twist=None):
    """Round (or flattened) tube along a path. radius: number or per point. uv = (around 0..1, along in metres)."""
    path = np.asarray(path, float)
    n = len(path)
    r = np.broadcast_to(np.asarray(radius, float), n)
    t, s, u = frames(path, up)
    ang = np.linspace(0, 2 * np.pi, sides, endpoint=False)[None] + (0 if twist is None else np.broadcast_to(twist, n)[:, None])
    v = path[:, None] + (np.cos(ang)[..., None] * s[:, None] + np.sin(ang)[..., None] * u[:, None] * flat) * r[:, None, None]
    q = grid(n, sides, closed_v=True)
    v = v.reshape(-1, 3)
    along = np.r_[0, np.cumsum(np.linalg.norm(np.diff(path, axis=0), axis=1))]
    uv = np.stack([np.tile(np.arange(sides) / sides, n), np.repeat(along, sides)], 1)
    if caps:
        k = len(v)
        v = np.concatenate([v, path[:1] - t[:1] * r[0] * .5, path[-1:] + t[-1:] * r[-1] * .5])
        uv = np.concatenate([uv, [[.5, 0], [.5, along[-1]]]])
        a = np.arange(sides)
        b = (a + 1) % sides
        e = (n - 1) * sides
        q = np.concatenate([q, np.stack([np.full(sides, k), a, b, b], 1), np.stack([np.full(sides, k + 1), e + b, e + a, e + a], 1)])
    return v, fix(v, q), uv


def fix(v, q):
    """Turns all faces of a closed shape outward."""
    t = geo.tri(q)
    vol = np.einsum("ij,ij->i", v[t[:, 0]], np.cross(v[t[:, 1]], v[t[:, 2]])).sum()
    return q if vol > 0 else flip(q)


def flip(q):
    out = q[:, ::-1].copy()
    tri = q[:, 2] == q[:, 3]
    out[tri] = np.stack([q[tri, 2], q[tri, 1], q[tri, 0], q[tri, 0]], 1)
    return out


def box(center, size, bevel=.002, axes=None, n=2):
    """Box with round edges. axes: rows = its x, y, z directions."""
    h = np.asarray(size, float) / 2
    b = min(bevel, h.min() * .999)
    # a cube of (n+1)*2 lines per axis, pushed onto a rounded box
    line = [np.r_[-h[k], -h[k] + b * (1 - np.cos(np.linspace(0, np.pi / 2, n + 1)))[1:], h[k] - b * (1 - np.cos(np.linspace(0, np.pi / 2, n + 1)))[::-1][:-1], h[k]] for k in range(3)]
    line = [np.unique(np.round(l, 7)) for l in line]
    V, Q, at = [], [], 0
    for k in range(3):
        i, j = (k + 1) % 3, (k + 2) % 3
        A, C = np.meshgrid(line[i], line[j], indexing="ij")
        for s in (-1, 1):
            p = np.zeros((A.size, 3))
            p[:, i], p[:, j], p[:, k] = A.ravel(), C.ravel(), s * h[k]
            q = grid(len(line[i]), len(line[j]))
            V.append(p), Q.append((q if s > 0 else flip(q)) + at)
            at += len(p)
    p, q = weld(np.concatenate(V), np.concatenate(Q))
    core = np.clip(p, -(h - b), h - b)
    p = core + unit(p - core) * b
    if axes is not None:
        p = p @ np.asarray(axes, float)
    return p + np.asarray(center, float), q


def weld(v, q, eps=1e-6):
    _, first, inv = np.unique(np.round(v / eps).astype(np.int64), axis=0, return_index=True, return_inverse=True)
    return v[first], inv.ravel()[q]


def lathe(profile, center, axis=(0, 0, -1), sides=20):
    """Turned shape: profile = [(radius, height)] along axis."""
    p = np.asarray(profile, float)
    w = unit(np.asarray(axis, float))
    a = unit(np.cross(w, (0, 1, 0) if abs(w[1]) < .9 else (1, 0, 0)))
    b = np.cross(w, a)
    ang = np.linspace(0, 2 * np.pi, sides, endpoint=False)
    v = np.asarray(center) + p[:, None, 1:] * w + p[:, None, :1] * (np.cos(ang)[None, :, None] * a + np.sin(ang)[None, :, None] * b)
    q = grid(len(p), sides, closed_v=True)
    v, q = weld(v.reshape(-1, 3), q)
    q = q[np.array([len(set(r)) > 2 for r in q])]
    q = np.array([(lambda u: u + [u[-1]] * (4 - len(u)))(list(dict.fromkeys(r))) for r in q.tolist()])
    return v, fix(v - np.asarray(center), q)


class Surface:
    """Something to put other things on."""

    def __init__(self, *meshes, to=None):
        """to: where the vertices are now. Rays and distances work on the cloth as it was cut, answers come from where it fell."""
        self.meshes = meshes
        v, t, at = [], [], 0
        for a, q in meshes:
            v.append(a), t.append(geo.tri(np.asarray(q)) + at)
            at += len(a)
        self.v, self.t = np.concatenate(v), np.concatenate(t)
        self.to = self.v if to is None else to
        self.n = geo.normals(self.to, self.t)
        self.tree = BVHTree.FromPolygons(self.v.tolist(), self.t.tolist())

    def near(self, p, reach=.5):
        out, nor = np.array(p, float), np.zeros((len(p), 3))
        for i, q in enumerate(np.asarray(p, float)):
            c, n, k, d = self.tree.find_nearest(Vector(q), reach)
            if c is not None:
                out[i], nor[i] = self.smooth(k, c)
        return out, unit(nor)

    def cast(self, p, way, reach=1.0):
        """Rays from p along way. Returns points, normals, hit."""
        out, nor, hit = np.array(p, float), np.zeros((len(p), 3)), np.zeros(len(p), bool)
        way = np.broadcast_to(np.asarray(way, float), (len(p), 3))
        for i, (q, w) in enumerate(zip(np.asarray(p, float), way)):
            c, n, k, d = self.tree.ray_cast(Vector(q), Vector(w), reach)
            if c is not None:
                (out[i], nor[i]), hit[i] = self.smooth(k, c), True
        return out, unit(nor), hit

    def smooth(self, k, c):
        a, b, d = self.v[self.t[k]]
        c = np.asarray(c)
        n = np.cross(b - a, d - a)
        s = n @ n + 1e-20
        u, v = np.cross(c - a, d - a) @ n / s, np.cross(b - a, c - a) @ n / s
        w = np.array([1 - u - v, u, v])
        return w @ self.to[self.t[k]], w @ self.n[self.t[k]]

    def above(self, p, gap):
        """Pushes points out until they are at least gap over the surface."""
        c, n = self.near(p)
        d = ((p - c) * n).sum(1)
        return p + n * np.maximum(gap - d, 0)[:, None]


def outline_grid(poly, step):
    """Fills a 2D outline with a mesh whose edge follows it exactly. Returns points, triangles as quads, on the edge, distance to the edge."""
    from scipy.spatial import Delaunay
    poly = np.asarray(poly, float)
    ring = []
    for a, b in zip(poly, np.roll(poly, -1, 0)):
        k = max(int(np.ceil(np.linalg.norm(b - a) / step)), 1)
        ring.append(a + (b - a) * (np.arange(k) / k)[:, None])
    ring = np.concatenate(ring)
    lo, hi = poly.min(0), poly.max(0)
    X, Y = np.meshgrid(np.arange(lo[0], hi[0] + step, step), np.arange(lo[1], hi[1] + step, step * .87))
    X[::2] += step / 2
    p = np.stack([X.ravel(), Y.ravel()], 1)
    d = edge_distance(p, poly)
    p = p[inside(p, poly) & (d > step * .5)]
    pts = np.concatenate([ring, p])
    t = Delaunay(pts).simplices
    t = t[inside(pts[t].mean(1), poly)]
    a, b, c = pts[t[:, 0]], pts[t[:, 1]], pts[t[:, 2]]
    area = (b[:, 0] - a[:, 0]) * (c[:, 1] - a[:, 1]) - (c[:, 0] - a[:, 0]) * (b[:, 1] - a[:, 1])
    t = t[np.abs(area) > 1e-10]
    t = np.where((area[np.abs(area) > 1e-10] < 0)[:, None], t[:, ::-1], t)
    return pts, np.concatenate([t, t[:, 2:]], 1), np.arange(len(pts)) < len(ring), np.r_[np.zeros(len(ring)), edge_distance(pts[len(ring):], poly)]


def inside(p, poly):
    out = np.zeros(len(p), bool)
    for a, b in zip(poly, np.roll(poly, -1, 0)):
        k = (a[1] > p[:, 1]) != (b[1] > p[:, 1])
        x = (b[0] - a[0]) * (p[:, 1] - a[1]) / (b[1] - a[1] if b[1] != a[1] else 1e-12) + a[0]
        out ^= k & (p[:, 0] < x)
    return out


def edge_distance(p, poly):
    out = np.full(len(p), 9.0)
    for a, b in zip(poly, np.roll(poly, -1, 0)):
        t = np.clip(((p - a) @ (b - a)) / max((b - a) @ (b - a), 1e-12), 0, 1)
        out = np.minimum(out, np.linalg.norm(p - a - t[:, None] * (b - a), axis=1))
    return out


def patch(name, on, poly, origin, right, up, lift=.003, thick=.004, puff=0.0, step=.005, back=.09, fade=None, paint=None, skin="cloth", tris=200, round_=.0015, smooth=2, **o):
    """Lays a flat piece with outline `poly` (metres, in the plane origin + x*right + y*up) on a surface, looking at it from outside.
    lift = gap to the surface, thick = height of its edge, puff = how much the middle bulges."""
    right, up = np.asarray(right, float), np.asarray(up, float)
    out = unit(np.cross(right, up))
    pts, q, rim, d = outline_grid(poly, step)
    p = np.asarray(origin, float) + pts[:, :1] * right + pts[:, 1:] * up
    c, n, hit = on.cast(p + out * back, -out, back + .30)
    if hit.any() and not hit.all():                 # over the edge of what it lies on: carry on flat from the nearest point that does
        from scipy.spatial import cKDTree
        i = cKDTree(p[hit]).query(p[~hit])[1]
        c[~hit] = c[hit][i] + (p[~hit] - p[hit][i]) - (((p[~hit] - p[hit][i]) * n[hit][i]).sum(1))[:, None] * n[hit][i]
        n[~hit] = n[hit][i]
    e = geo.edges(q)
    for _ in range(smooth):                         # stiffer than what it lies on
        c = c * .5 + geo.spread(c, e, len(c)) * .5
        n = unit(n * .5 + geo.spread(n, e, len(n)) * .5)
    h = lift + (thick if fade is None else thick * fade(pts))
    dome = geo.step(d, 0, max(d.max(), 1e-6)) * puff
    soft = np.where(rim, round_, 0) if fade is None else 0
    top = c + n * (h + dome - soft)[:, None]
    low = c + n * (np.minimum(lift, h) * np.ones(len(c)) - .004)[:, None]
    k = len(pts)
    ring = np.nonzero(rim)[0]
    m = len(ring)
    side = np.stack([ring, k + np.arange(m), k + (np.arange(m) + 1) % m, np.roll(ring, -1)], 1)
    v = np.concatenate([top, low[ring]])
    f = np.concatenate([q, side])
    # outward?
    fn = np.cross(v[q[:, 1]] - v[q[:, 0]], v[q[:, 2]] - v[q[:, 0]])
    if (fn * n[q[:, 0]]).sum() < 0:
        f = flip(f)
    uv = np.concatenate([pts, pts[ring]])
    return Part(name, v, f, paint=paint, skin=skin, uv=uv, edge=np.concatenate([d, np.zeros(m)]), tris=tris, **o)


def strap(name, on, points, width, thick=.003, lift=.002, n=60, closed=False, across=7, paint=None, skin="cloth", tris=300, snap=True, normal=None, **o):
    """Band along a line of points laid on a surface. uv = (across in metres from the middle, along in metres)."""
    p = np.asarray(points, float)
    if closed:
        p = curve(np.concatenate([p[-2:], p, p[:3]]), n * 3)
        # the part between the first repeat of the first point
        a = np.argmin(np.linalg.norm(p - points[0], axis=1) + (np.arange(len(p)) > len(p) / 2) * 9)
        b = np.argmin(np.linalg.norm(p - points[0], axis=1) + (np.arange(len(p)) < len(p) / 2) * 9)
        p = curve(p[a:b + 1], n + 1)[:-1]
    else:
        p = curve(p, n)
    wide = np.broadcast_to(np.asarray(width, float), n) if np.ndim(width) == 0 else np.interp(np.linspace(0, 1, n), np.linspace(0, 1, len(width)), width)
    if snap:
        c, nor = on.near(p)
    else:
        c, nor = p, np.asarray(normal(p), float)
    t = unit(np.roll(c, -1, 0) - np.roll(c, 1, 0)) if closed else unit(np.gradient(c, axis=0))
    side = unit(np.cross(nor, t))
    s = np.linspace(-.5, .5, across)
    v = c[:, None] + side[:, None] * (s[None, :, None] * wide[:, None, None])
    flat = v.reshape(-1, 3)
    if snap:
        c2, n2 = on.near(flat)
        nn = unit(n2 + np.repeat(nor, across, 0))
        high = np.maximum(((c2 - flat) * nn).sum(1), 0)
        # stiff across: bridges hollows
        flat = flat + nn * high[:, None]
        nn = np.repeat(nor, across, 0) * .5 + nn * .5
    else:
        nn = np.repeat(nor, across, 0)
    nn = unit(nn)
    top = flat + nn * (lift + thick)
    edge = (np.tile(np.abs(s), n) > .49)
    top = top - nn * np.where(edge, min(thick * .5, .0012), 0)[:, None]
    low = flat + nn * (lift - .004)
    tv, lv = top.reshape(n, across, 3), low.reshape(n, across, 3)
    ring = np.concatenate([lv[:, :1], tv, lv[:, -1:]], 1)
    k = across + 2
    f = grid(n, k, closed_u=closed)
    v = ring.reshape(-1, 3)
    fn = np.cross(v[f[:, 1]] - v[f[:, 0]], v[f[:, 3]] - v[f[:, 0]])
    if (fn * np.repeat(nor, k, 0)[f[:, 0]]).sum() < 0:
        f = flip(f)
    along = np.r_[0, np.cumsum(np.linalg.norm(np.diff(c, axis=0), axis=1))]
    ss = np.r_[-.5, s, .5]
    uv = np.stack([(ss[None] * wide[:, None]).ravel(), np.repeat(along, k)], 1)
    part = Part(name, v, f, paint=paint, skin=skin, uv=uv, tris=tris, edge=((.5 - np.abs(ss))[None] * wide[:, None]).ravel(), **o)
    part.line, part.normal, part.way = c, nor, t
    return part


def thicken(part, thick=.0025, lip=.03):
    """Gives a cloth an edge and an inside as far as one can look into it."""
    v, f = part.v, part.f
    n = geo.normals(v, geo.tri(f))
    rim = geo.border(f, len(v))
    from scipy.spatial import cKDTree
    if not rim.any():
        return part
    d = cKDTree(v[rim]).query(v)[0]
    part.edge = np.minimum(part.edge, d)
    near = (d[f] < lip).any(1)
    ids = np.unique(f[near])
    at = np.full(len(v), -1)
    at[ids] = np.arange(len(ids)) + len(v)
    inner = flip(at[f[near]])
    # walls
    e = np.concatenate([np.stack([f[:, i], f[:, (i + 1) % 4]], 1) for i in range(4)])
    e = e[e[:, 0] != e[:, 1]]
    key = np.sort(e, 1)
    _, back, count = np.unique(key, axis=0, return_inverse=True, return_counts=True)
    e = e[count[back.ravel()] == 1]
    walls = np.stack([e[:, 1], e[:, 0], at[e[:, 0]], at[e[:, 1]]], 1)
    grow = lambda a: np.concatenate([a, a[ids]])
    out = Part(part.name, np.concatenate([v, v[ids] - n[ids] * thick]), np.concatenate([f, inner, walls]), paint=part.paint, skin=part.skin, rest=grow(part.rest), a=grow(part.a), arm=grow(part.arm),
               uv=grow(part.uv), edge=grow(part.edge), tris=part.tris, density=part.density, keep=part.keep)
    out.outer = len(f)
    return out


def laid(part):
    """Surface of a cloth to sew things on: positions are given on the pattern (rest), the answer is where that place hangs now."""
    f = part.f[:part.outer]
    return Surface((part.rest, f), to=part.v)


def front(poly):
    """Outline drawn on the wearer's right half as seen on the body (x outward) -> as seen by who stands in front."""
    return [(-x, y) for x, y in poly]


FRONT = np.array([-1.0, 0, 0])
UP = np.array([0, 1.0, 0])


def mirrored(part):
    """The same on the left side."""
    m = np.array([-1, 1, 1])
    p = Part(part.name, part.v * m, flip(part.f), paint=part.paint, skin=part.skin, rest=part.rest * m, a=part.a, arm=part.arm, uv=part.uv, edge=part.edge, tris=part.tris, density=part.density)
    if isinstance(p.skin, tuple):
        p.skin = tuple((b[:-2] + "_l" if b.endswith("_r") else b, s) for b, s in p.skin)
    return p


def collar(name, base, stand, leaf, spread, n=48, m=9, thick=.0022, drop=None, on=None, paint=None, tris=500, open_=0.0, skin=(("spine", 1.0),), lift=.004, **o):
    """Shirt or jacket collar. base: closed-ish line around the neck from the right front over the back to the left front (points).
    stand(s), leaf(s), spread(s): height of the band, length of the turned-down part and how far it leans out, s = -1..1 along the line (0 = back)."""
    c = curve(base, n)
    s = np.linspace(-1, 1, n)
    mid = c.mean(0)
    t = unit(np.gradient(c, axis=0))
    up = np.array([0, 1., 0])
    out = unit(np.cross(t, up))
    if (out * (c - mid)).sum() < 0:
        out = -out
    st, le, sp = (np.array([g(x) for x in s]) for g in (stand, leaf, spread))
    rows, dist = [], []
    k1 = 4
    for i in range(k1):                              # the band, leaning to the neck
        h = i / (k1 - 1)
        rows.append(c + up * (st * h)[:, None] - out * (.004 * h)), dist.append(st * h)
    top = rows[-1]
    r = .0035
    for a in (.35, .7, 1.0):                           # the fold
        g = a * np.pi
        rows.append(top + up * (np.sin(g) * r) + out * ((1 - np.cos(g)) * r)), dist.append(st + a * r * 3)
    fold = rows[-1]
    ext = np.array([drop(x) if drop else 0 for x in s])
    for i in range(1, m):
        h = i / (m - 1)
        way = unit(-up * np.cos(sp)[:, None] + out * np.sin(sp)[:, None] + t * ext[:, None] * np.sign(s)[:, None] * 1.0)
        rows.append(fold + way * (le * h)[:, None]), dist.append(st + r * 3 + le * h)
    g = np.stack(rows, 1)                            # n x rows
    k = g.shape[1]
    if on is not None:
        flat = g[:, k1 + 2:].reshape(-1, 3)
        g[:, k1 + 2:] = on.above(flat, lift).reshape(n, -1, 3)
        # the leaf stays smooth
        for _ in range(3):
            g[1:-1, k1 + 3:-1] = g[1:-1, k1 + 3:-1] * .5 + (g[:-2, k1 + 3:-1] + g[2:, k1 + 3:-1]) * .25
    v = g.reshape(-1, 3)
    f = grid(n, k)
    nrm = geo.normals(v, geo.tri(f))
    probe = nrm.reshape(n, k, 3)[:, -2]
    if (probe * out).sum() < 0:
        f = flip(f)
    d = np.stack(dist, 1)
    leafd = np.minimum(np.where(d > st[:, None], st[:, None] + r * 3 + le[:, None] - d, 9), np.minimum(np.arange(n), np.arange(n)[::-1])[:, None] * np.linalg.norm(np.diff(c, axis=0), axis=1).mean())
    p = Part(name, v, f, paint=paint, skin=skin, uv=np.stack([np.repeat(s, k), d.ravel()], 1), edge=np.maximum(leafd.ravel(), 0), tris=tris, **o)
    return thicken(p, thick, 1.0)
