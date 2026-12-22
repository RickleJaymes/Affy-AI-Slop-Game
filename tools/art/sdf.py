"""Small signed-distance sculpting kit: shapes are functions of (N, 3) points, meshed with surface nets.
Offline art tool. Used by sculpt.py."""
import numpy as np

f32 = np.float32


def v(*a):
    return np.array(a, f32)


def length(a):
    return np.sqrt(np.einsum("...i,...i->...", a, a))


def smin(a, b, k):
    if k <= 0:
        return np.minimum(a, b)
    h = np.maximum(k - np.abs(a - b), 0) / k
    return np.minimum(a, b) - h * h * k * 0.25


def smax(a, b, k):
    return -smin(-a, -b, k)


# ---------------------------------------------------------------- shapes

def length3(x, y, z):
    return np.sqrt(x * x + y * y + z * z)


def ellipsoid(p, c, r):
    x, y, z = ((p[..., i] - f32(c[i])) / f32(r[i]) for i in range(3))
    k0, k1 = length3(x, y, z), length3(x / f32(r[0]), y / f32(r[1]), z / f32(r[2]))
    return k0 * (k0 - 1) / np.maximum(k1, 1e-6)


def cone(p, a, b, ra, rb, squash=None):
    """Capsule from a to b whose radius goes from ra to rb. `squash` scales it across an axis."""
    a, b = v(*a), v(*b)
    pa, ba = p - a, b - a
    if squash is not None:
        axis, amount = squash
        ax = v(*axis)
        pa = pa + ax * ((pa @ ax) * (1 / amount - 1))[..., None]
    h = np.clip((pa @ ba) / (ba @ ba), 0, 1)
    return length(pa - ba * h[..., None]) - (ra + (rb - ra) * h)


def box(p, c, half, r=0.0, rot=None):
    q = p - v(*c)
    if rot is not None:
        q = q @ rot
    q = np.abs(q) - v(*half) + r
    return length(np.maximum(q, 0)) + np.minimum(np.maximum(np.maximum(q[..., 0], q[..., 1]), q[..., 2]), 0) - r


def cylinder(p, c, axis, radius, half, r=0.0):
    q = p - v(*c)
    along = np.abs(q[..., axis]) - half + r
    other = [i for i in range(3) if i != axis]
    d = np.hypot(q[..., other[0]], q[..., other[1]]) - radius + r
    return np.minimum(np.maximum(d, along), 0) + np.hypot(np.maximum(d, 0), np.maximum(along, 0)) - r


def torus(p, c, axis, radius, tube):
    q = p - v(*c)
    other = [i for i in range(3) if i != axis]
    return np.hypot(np.hypot(q[..., other[0]], q[..., other[1]]) - radius, q[..., axis]) - tube


def polygon(x, y, pts):
    """2D polygon distance, negative inside."""
    pts = np.array(pts, f32)
    d = (x - pts[0, 0]) ** 2 + (y - pts[0, 1]) ** 2
    s = np.ones_like(x)
    j = len(pts) - 1
    for i in range(len(pts)):
        ex, ey = pts[j] - pts[i]
        wx, wy = x - pts[i, 0], y - pts[i, 1]
        t = np.clip((wx * ex + wy * ey) / (ex * ex + ey * ey), 0, 1)
        d = np.minimum(d, (wx - ex * t) ** 2 + (wy - ey * t) ** 2)
        c1, c2, c3 = y >= pts[i, 1], y < pts[j, 1], ex * wy > ey * wx
        s = np.where((c1 & c2 & c3) | (~c1 & ~c2 & ~c3), -s, s)
        j = i
    return s * np.sqrt(d)


def extrude(d2, along, half, r=0.0):
    a, b = d2 + r, np.abs(along) - half + r
    return np.minimum(np.maximum(a, b), 0) + np.hypot(np.maximum(a, 0), np.maximum(b, 0)) - r


def rot(axis, angle):
    c, s = np.cos(angle), np.sin(angle)
    m = {"x": [[1, 0, 0], [0, c, -s], [0, s, c]], "y": [[c, 0, s], [0, 1, 0], [-s, 0, c]], "z": [[c, -s, 0], [s, c, 0], [0, 0, 1]]}
    return np.array(m[axis], f32)


def wobble(p, scale, seed=0):
    """Cheap smooth 3D noise, about -1..1."""
    q = p * scale + seed * 7.31
    x, y, z = q[..., 0], q[..., 1], q[..., 2]
    return (np.sin(x + 1.7 * np.sin(y * 0.9 + z)) + np.sin(y * 1.1 + 1.3 * np.sin(z * 1.2 + x)) + np.sin(z * 0.9 + 1.5 * np.sin(x * 1.1 + y))) / 3


# ---------------------------------------------------------------- meshing

def mesh(f, lo, hi, cell, chunk=400_000):
    """Surface nets. Returns vertices, triangles, normals. Vertices are pulled onto the surface."""
    lo, hi = v(*lo), v(*hi)
    dims = np.ceil((hi - lo) / cell).astype(int) + 1
    axes = [lo[i] + np.arange(dims[i], dtype=f32) * cell for i in range(3)]
    d = sample(f, axes, dims, cell, chunk)
    inside = d < 0
    nx, ny, nz = dims - 1
    total, count = np.zeros((nx, ny, nz, 3), f32), np.zeros((nx, ny, nz), np.int32)
    corners = [(i, j, k) for i in (0, 1) for j in (0, 1) for k in (0, 1)]
    for a in corners:
        for ax in range(3):
            if a[ax]:
                continue
            b = list(a)
            b[ax] = 1
            da = d[a[0]:a[0] + nx, a[1]:a[1] + ny, a[2]:a[2] + nz]
            db = d[b[0]:b[0] + nx, b[1]:b[1] + ny, b[2]:b[2] + nz]
            cross = (da < 0) != (db < 0)
            t = np.where(cross, da / np.where(cross, da - db, 1), 0)
            for i in range(3):
                total[..., i] += np.where(cross, a[i] + (t if i == ax else 0), 0)
            count += cross
    used = count > 0
    index = np.full(used.shape, -1, np.int64)
    index[used] = np.arange(used.sum())
    base = np.argwhere(used).astype(f32)
    verts = lo + (base + total[used] / count[used][:, None]) * cell
    tris = []
    for ax in range(3):
        u, w = (ax + 1) % 3, (ax + 2) % 3
        sl = [slice(1, dims[i] - 1) for i in range(3)]
        sl[ax] = slice(0, dims[ax] - 1)
        a = inside[tuple(sl)]
        sl2 = list(sl)
        sl2[ax] = slice(1, dims[ax])
        b = inside[tuple(sl2)]
        for flip, m in ((False, a & ~b), (True, ~a & b)):
            at = np.argwhere(m)
            for i in range(3):
                at[:, i] += 0 if i == ax else 1
            quad = []
            for du, dw in ((-1, -1), (0, -1), (0, 0), (-1, 0)):
                c = at.copy()
                c[:, u] += du
                c[:, w] += dw
                quad.append(index[c[:, 0], c[:, 1], c[:, 2]])
            q = np.stack(quad, 1)
            if flip:
                q = q[:, ::-1]
            tris += [q[:, [0, 1, 2]], q[:, [0, 2, 3]]]
    tris = np.concatenate(tris)
    normals = gradient(f, verts, cell * 0.3)
    for _ in range(2):
        verts = verts - normals * np.clip(f(verts), -cell * 0.6, cell * 0.6)[:, None]
    return verts.astype(f32), tris, gradient(f, verts, cell * 0.35)


def sample(f, axes, dims, cell, chunk, block=4):
    """The field on the whole grid. Blocks that lie well clear of the surface keep the value of their middle."""
    at = lambda grid: np.concatenate([f(grid[i:i + chunk]) for i in range(0, len(grid), chunk)])
    middles = [np.array([a[i:i + block].mean() for i in range(0, len(a), block)], f32) for a in axes]
    coarse = at(np.stack(np.meshgrid(*middles, indexing="ij"), -1).reshape(-1, 3)).reshape([len(m) for m in middles])
    where = [np.arange(n) // block for n in dims]
    d = coarse[np.ix_(*where)]
    near = (np.abs(coarse) < cell * block * 0.87 * 1.9 + 0.003)[np.ix_(*where)]
    i, j, k = np.nonzero(near)
    d[near] = at(np.stack([axes[0][i], axes[1][j], axes[2][k]], -1))
    return d


def gradient(f, p, e):
    g = np.stack([f(p + v(*(e * np.eye(3)[i]))) - f(p - v(*(e * np.eye(3)[i]))) for i in range(3)], -1)
    return (g / np.maximum(length(g)[:, None], 1e-9)).astype(f32)


def occlusion(f, p, n, reach=0.12):
    """Baked ambient occlusion per vertex, 0..1."""
    total, weight = 0.0, 0.0
    for i in range(1, 6):
        h = reach * i / 5
        w = 1.0 / i
        total = total + np.clip(h - f(p + n * h), 0, h) / h * w
        weight += w
    return np.clip(1 - 1.25 * total / weight, 0.12, 1).astype(f32)
