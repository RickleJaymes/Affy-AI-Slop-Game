"""Clothes that really hang: cut out around the body, then dropped on it with Blender's cloth simulation."""
import hashlib
import os
import pathlib

import bpy
import numpy as np

from . import geo


def to_blender(name, verts, faces):
    m = bpy.data.meshes.new(name)
    m.from_pydata(np.asarray(verts, float).tolist(), [], [list(dict.fromkeys(f)) for f in np.asarray(faces).tolist()])
    m.update()
    o = bpy.data.objects.new(name, m)
    bpy.context.collection.objects.link(o)
    return o


def from_blender(o, evaluated=True):
    dg = bpy.context.evaluated_depsgraph_get()
    e = o.evaluated_get(dg) if evaluated else o
    m = e.to_mesh()
    v = np.empty(len(m.vertices) * 3)
    m.vertices.foreach_get("co", v)
    m.calc_loop_triangles()
    quads = np.array([list(p.vertices) + [p.vertices[-1]] * (4 - len(p.vertices)) for p in m.polygons], int) if len(m.polygons) else np.zeros((0, 4), int)
    e.to_mesh_clear()
    return v.reshape(-1, 3), quads


def subdivide(verts, faces, levels, smooth=True):
    o = to_blender("sub", verts, faces)
    s = o.modifiers.new("s", "SUBSURF")
    s.levels, s.subdivision_type, s.boundary_smooth = levels, "CATMULL_CLARK" if smooth else "SIMPLE", "PRESERVE_CORNERS"
    v, q = from_blender(o)
    bpy.data.objects.remove(o, do_unlink=True)
    return v, q


COUNT = 0
CACHE = pathlib.Path(__file__).resolve().parents[1] / "out/cloth"


def drape(verts, faces, bodies, pin, **o):
    """Remembers what it has already dropped."""
    # only what the cloth can touch
    lo, hi, near = verts.min(0) - .06, verts.max(0) + .06, []
    for v, f in bodies:
        k = np.all((v > lo) & (v < hi), 1)
        q = f[k[f].any(1)]
        if len(q):
            near.append(geo.compact(v, q))
    bodies = near
    h = hashlib.sha1(repr(sorted((k, v) for k, v in o.items() if k != "log")).encode())
    for a in [verts, faces, pin] + [x for b in bodies for x in b]:
        h.update(np.ascontiguousarray(np.round(np.asarray(a, float), 6)).tobytes())
    file = CACHE / (h.hexdigest()[:20] + ".npz")
    global COUNT
    COUNT += 1
    only = os.environ.get("SEW")                    # several processes can each drop one garment (sew.py)
    if file.exists():
        d = np.load(file)
        return d["v"], d["f"]
    if only and int(only) != COUNT:
        return verts, faces
    v, f = _drape(verts, faces, bodies, pin, **o)
    CACHE.mkdir(parents=True, exist_ok=True)
    np.savez(file, v=v, f=f)
    if only:
        os._exit(0)
    return v, f


def _drape(verts, faces, bodies, pin, frames=40, grow=0.0, stiff=8.0, bend=.3, mass=.25, gap=.004, gravity=1.0, self_hit=False, friction=8.0, pressure=0.0, quality=5, air=2.0, log=None):
    """`bodies`: [(verts, faces)] to fall on. `pin`: weight per vertex, 1 = stays. `grow`: how much larger the cloth is cut than it is laid out."""
    sc = bpy.context.scene
    sc.gravity = (0, -9.81 * gravity, 0)
    sc.frame_start, sc.frame_end = 1, frames
    hard = []
    for i, (v, f) in enumerate(bodies):
        o = to_blender(f"solid{i}", v, f)
        c = o.modifiers.new("c", "COLLISION")
        o.collision.thickness_outer, o.collision.thickness_inner, o.collision.cloth_friction, o.collision.damping = gap, .02, friction, .5
        hard.append(o)
    o = to_blender("cloth", verts, faces)
    g = o.vertex_groups.new(name="pin")
    pin = np.clip(np.asarray(pin, float), 0, 1)
    for w in np.unique(np.round(pin, 2)):
        if w > 0:
            g.add(np.nonzero(np.round(pin, 2) == w)[0].tolist(), float(w), "REPLACE")
    m = o.modifiers.new("cloth", "CLOTH")
    s = m.settings
    s.quality, s.mass, s.air_damping = quality, mass, air
    s.tension_stiffness = s.compression_stiffness = s.shear_stiffness = stiff
    s.bending_model, s.bending_stiffness = "ANGULAR", bend
    s.tension_damping = s.compression_damping = s.shear_damping = 5
    s.bending_damping = .5
    s.vertex_group_mass = "pin"
    s.pin_stiffness = 1
    s.shrink_min = -grow
    if pressure:
        s.use_pressure, s.uniform_pressure_force = True, pressure
    c = m.collision_settings
    c.collision_quality, c.distance_min, c.use_self_collision = 2, gap, self_hit
    if self_hit:
        c.self_distance_min, c.self_friction = .003, 3
    m.point_cache.frame_start, m.point_cache.frame_end = 1, frames
    for k in range(1, frames + 1):
        sc.frame_set(k)
    v, q = from_blender(o)
    for h in hard + [o]:
        bpy.data.objects.remove(h, do_unlink=True)
    sc.frame_set(1)
    return v, q


# ---------------------------------------------------------------- cutting out

def cut(verts, faces, f, *more):
    """Keeps what has f > 0. Corners next to the line move onto it, so the edge is clean and no slivers appear."""
    f = np.asarray(f, float)
    span = np.median(np.linalg.norm(verts[faces[:, 0]] - verts[faces[:, 1]], axis=1))
    e = geo.edges(faces)
    a, b = e[:, 0], e[:, 1]
    cross = (f[a] > 0) != (f[b] > 0)
    a, b = a[cross], b[cross]
    t = f[a] / (f[a] - f[b])
    who, to, share = np.where(t < .5, a, b), np.where(t < .5, b, a), np.where(t < .5, t, 1 - t)
    order = np.argsort(-share)                      # the nearest crossing wins
    s, g = np.zeros(len(verts)), np.arange(len(verts))
    s[who[order]], g[who[order]] = share[order], to[order]
    snap = np.zeros(len(verts), bool)
    snap[who] = True
    out = verts + (verts[g] - verts) * s[:, None]
    more = [m + (m[g] - m) * s.reshape(-1, *[1] * (m.ndim - 1)) for m in more]
    ok = snap | (f > 0)
    tris, quads = [], []
    good = ok[faces]
    full = good.all(1)
    quads = faces[full]
    for miss in range(4):
        q = faces[(~good[:, miss]) & (good.sum(1) == 3) & (faces[:, 2] != faces[:, 3])]
        k = [(miss + i) % 4 for i in (1, 2, 3)]
        tris.append(np.stack([q[:, k[0]], q[:, k[1]], q[:, k[2]], q[:, k[2]]], 1))
    faces = np.concatenate([quads] + tris)
    faces = faces[~(snap[faces].all(1))] if len(faces) else faces      # nothing but line: a sliver
    return geo.compact(out, faces, *more)


class Wearer:
    """The body as a tailor sees it."""

    def __init__(self, human_, faces, bones):
        self.h, self.faces = human_, faces
        self.v = human_.verts
        self.n = geo.normals(self.v, geo.tri(faces))
        self.w = bones                                # weights of the game's bones per vertex
        from .rig import BONES
        self.arm = sum(bones[:, BONES.index(b)] for b in BONES if any(q in b for q in ("arm", "hand", "index", "grip", "thumb")))
        side = np.where(self.v[:, 0] < 0, -1.0, 1.0)
        from .human import rot_z, ARM_OUT, LEG_OUT
        m = self.v * np.stack([side, side * 0 + 1, side * 0 + 1], 1)
        self.a = (m - human_.sh) @ rot_z(ARM_OUT)       # arm space: y runs down from the shoulder
        self.g = (m - human_.th) @ rot_z(LEG_OUT)
        self.skin = geo.compact(self.v, faces)

    def shell(self, keep, ease, smooth=6, levels=2, hold=None):
        """Body surface where keep(vertex) is true, pushed out by ease and smoothed. Returns verts, faces, and body fields: rest position, arm share, arm space."""
        ok = keep
        f = self.faces[ok[self.faces].all(1)]
        off = self.v + self.n * np.broadcast_to(ease, len(self.v))[:, None]
        q, f, arm, a, src = geo.compact(off, f, self.arm, self.a, self.v)
        e = geo.edges(f)
        edge = geo.border(f, len(q))
        for _ in range(smooth):
            m = geo.spread(q, e, len(q))
            q = np.where(edge[:, None], q, q * .5 + m * .5)
        out, faces = subdivide(q, f, levels)
        extra, _ = subdivide(np.stack([arm, arm, arm], 1), f, levels)
        alocal, _ = subdivide(a, f, levels)
        return out, faces, extra[:, 0], alocal
