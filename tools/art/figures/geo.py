"""Small mesh toolbox: triangles in numpy arrays."""
import numpy as np


def tri(quads):
    t = np.concatenate([quads[:, [0, 1, 2]], quads[:, [0, 2, 3]]])
    return t[(t[:, 0] != t[:, 1]) & (t[:, 1] != t[:, 2]) & (t[:, 0] != t[:, 2])]


def compact(verts, faces, *more):
    keep, inv = np.unique(faces.ravel(), return_inverse=True)
    return (verts[keep], inv.reshape(faces.shape), *[m[keep] for m in more])


def normals(verts, tris):
    fn = np.cross(verts[tris[:, 1]] - verts[tris[:, 0]], verts[tris[:, 2]] - verts[tris[:, 0]])
    n = np.zeros_like(verts)
    for k in range(3):
        np.add.at(n, tris[:, k], fn)
    return n / np.maximum(np.linalg.norm(n, axis=1, keepdims=True), 1e-12)


def edges(quads):
    e = np.concatenate([quads[:, [0, 1]], quads[:, [1, 2]], quads[:, [2, 3]], quads[:, [3, 0]]]) if quads.shape[1] == 4 else np.concatenate([quads[:, [0, 1]], quads[:, [1, 2]], quads[:, [2, 0]]])
    e = np.sort(e, 1)
    return np.unique(e[e[:, 0] != e[:, 1]], axis=0)


def spread(values, e, n):
    """Mean of the neighbours of every vertex."""
    from scipy.sparse import coo_matrix
    a = coo_matrix((np.ones(len(e) * 2), (np.r_[e[:, 0], e[:, 1]], np.r_[e[:, 1], e[:, 0]])), shape=(n, n)).tocsr()
    k = np.asarray(a.sum(1)).ravel()
    return np.where(k[:, None] > 0, a @ values / np.maximum(k, 1)[:, None], values)


def border(faces, n):
    """Vertices on an open edge."""
    e = np.concatenate([faces[:, [0, 1]], faces[:, [1, 2]], faces[:, [2, 3]], faces[:, [3, 0]]])
    e = np.sort(e[e[:, 0] != e[:, 1]], 1)
    u, c = np.unique(e, axis=0, return_counts=True)
    out = np.zeros(n, bool)
    out[u[c == 1]] = True
    return out


def step(x, a, b):
    t = np.clip((x - a) / (b - a), 0, 1)
    return t * t * (3 - 2 * t)
