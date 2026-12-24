"""From layers to a game model: mesh in pieces, simplify, unwrap, then bake colour, normals and surface into textures.
Usage (from tools/art): python3 -m heroes.build [name,...] [texture size]     Needs numpy, scipy, meshoptimizer, xatlas, numba, Pillow."""
import os
import pathlib
import sys
import time

os.environ.setdefault("OMP_NUM_THREADS", "1")

import numba
import numpy as np
import xatlas
from PIL import Image
from scipy.ndimage import distance_transform_edt

import export
from characters import ARM_OUT, BONES, LEG_OUT, TOP
from sdf import *

from .cloth import Fit
from .paint import Look, paint, ramp

TEXTURES = pathlib.Path(__file__).resolve().parents[3] / "assets/textures/characters"


def field(hero, part):
    return lambda p: np.min(np.stack([l.d for l in hero.layers(p, part)]), 0)


def pieces(hero):
    """(name, layers part, box, cell, triangles, texture density). A point belongs to the first box that holds it."""
    y, w = hero.head_y, ARM_OUT
    c = rot("z", w) @ v(0, hero.wrist - .1 * hero.hands, 0) + hero.sh
    r = .125 * hero.hands
    bunny = hero.female
    reach = hero.sh[0] + np.sin(w) * (hero.upper + .47) * 1.02 + .04
    out = [("hand", "hand", c - v(r, r, r * .8), c + v(r, r, r * .8), .0024 * hero.hands, 1700, 1.35),
           ("head", "head", v(-.17, y - .028, -.15), v(.19 if bunny else .17, y + (.50 if bunny else .325), .225), .0033, 14000 if bunny else 10500, 2.0)]
    if bunny:
        out.append(("locks", "body", v(-.25, y - .68, .012), v(.25, y - .028, .32), .0046, 11000, .95))
    out.append(("body", "body", v(-reach, -.02, -.34), v(reach, y + .02, .34), .0060, 15000, 1.0))
    return out


def inside(p, lo, hi):
    return np.max(np.concatenate([lo - p, p - hi], 1), 1)


def sculpt(hero):
    """Simplified meshes of all pieces without what nobody can ever see."""
    boxes, parts = [], []
    for name, part, lo, hi, cell, target, density in pieces(hero):
        f = field(hero, part)
        before = list(boxes)

        def g(p):
            d = np.maximum(f(p), inside(p, lo, hi))
            for a, b, both in before:
                q = np.concatenate([np.abs(p[:, :1]), p[:, 1:]], 1) if both else p
                d = np.maximum(d, -inside(q, a, b) - .007)
            return d
        verts, tris, _ = mesh(g, lo - cell * 2, hi + cell * 2, cell)
        on = np.abs(f(verts)) < cell * .35                                         # drop the walls of the box
        tris = tris[on[tris].any(1)]
        verts, tris = compact(verts, tris)
        attrs = np.concatenate([gradient(f, verts, cell * .6) * .5], 1)
        tris = export.simplify(verts, tris, attrs, [.22] * 3, target * 2.5, .02)
        verts, tris = compact(verts, tris)
        tris = tris[seen(f, verts, tris)]
        verts, tris = compact(verts, tris)
        tris = export.simplify(verts, tris, gradient(f, verts, cell * .6) * .5, [.22] * 3, target, .03)
        verts, tris = compact(verts, tris)
        parts.append((name, part, verts, tris, density))
        boxes.append((lo, hi, name == "hand"))
    return parts


def compact(verts, tris):
    keep, inv = np.unique(tris.ravel(), return_inverse=True)
    return verts[keep], inv.reshape(-1, 3)


def seen(f, verts, tris):
    """Which triangles can be reached by light from outside."""
    mid = verts[tris].mean(1)
    n = np.cross(verts[tris[:, 1]] - verts[tris[:, 0]], verts[tris[:, 2]] - verts[tris[:, 0]])
    n /= np.maximum(length(n)[:, None], 1e-12)
    free = np.zeros(len(mid), bool)
    rng = np.random.default_rng(1)
    for i in range(20):
        todo = np.nonzero(~free)[0]
        if not len(todo):
            break
        way = n[todo] + (0 if i == 0 else 1) * (lambda q: q / length(q)[:, None])(rng.normal(size=(len(todo), 3)).astype(f32)) * .92
        way /= length(way)[:, None]
        p, t = mid[todo] + n[todo] * .0022, np.zeros(len(todo), f32)
        for _ in range(26):
            d = f((p + way * t[:, None]).astype(f32))
            t += np.where(d > .0004, np.maximum(d, .001), 0)
        free[todo[(t > .10)]] = True
    # Neighbours stay too: a hole in a crevice is worse than a hidden triangle.
    for _ in range(3):
        corner = np.zeros(len(verts), bool)
        corner[tris[free]] = True
        free = corner[tris].any(1)
    return free


def smooth_normals(verts, tris):
    fn = np.cross(verts[tris[:, 1]] - verts[tris[:, 0]], verts[tris[:, 2]] - verts[tris[:, 0]])
    n = np.zeros_like(verts)
    for k in range(3):
        np.add.at(n, tris[:, k], fn)
    return (n / np.maximum(length(n)[:, None], 1e-12)).astype(f32)


def unwrap(parts, size):
    """One atlas for all pieces. Returns per piece: source vertex of each new vertex, triangles, uvs (0..1)."""
    scale = 1.0
    while True:
        atlas = xatlas.Atlas()
        for name, part, verts, tris, density in parts:
            atlas.add_mesh((verts * density).astype(np.float32), tris.astype(np.uint32), smooth_normals(verts, tris))
        c, k = xatlas.ChartOptions(), xatlas.PackOptions()
        c.max_cost, c.max_iterations, c.normal_seam_weight, c.normal_deviation_weight = 3.2, 1, 1.0, 1.2
        k.resolution, k.padding, k.bilinear, k.create_image, k.bruteForce = size, max(size // 512, 2), True, False, False
        k.texels_per_unit = size * .485 * scale
        atlas.generate(c, k)
        if atlas.atlas_count == 1 and atlas.width <= size and atlas.height <= size:
            break
        scale *= .955
    fill = np.array([atlas.width, atlas.height], f32) / size
    out = []
    for i in range(len(parts)):
        source, tris, uv = atlas[i]
        out.append((source, tris.astype(np.int64), (uv * fill).astype(f32)))
    return out


def tangents(verts, normals, tris, uv):
    e1, e2 = verts[tris[:, 1]] - verts[tris[:, 0]], verts[tris[:, 2]] - verts[tris[:, 0]]
    d1, d2 = uv[tris[:, 1]] - uv[tris[:, 0]], uv[tris[:, 2]] - uv[tris[:, 0]]
    det = d1[:, 0] * d2[:, 1] - d2[:, 0] * d1[:, 1]
    det = np.where(np.abs(det) < 1e-14, 1e-14, det)[:, None]
    tu, tv = (e1 * d2[:, 1:] - e2 * d1[:, 1:]) / det, (e2 * d1[:, :1] - e1 * d2[:, :1]) / det
    area = length(np.cross(e1, e2))[:, None]
    tu, tv = tu / np.maximum(length(tu)[:, None], 1e-9) * area, tv / np.maximum(length(tv)[:, None], 1e-9) * area
    t, b = np.zeros_like(verts), np.zeros_like(verts)
    for k in range(3):
        np.add.at(t, tris[:, k], tu)
        np.add.at(b, tris[:, k], tv)
    t = t - normals * (t * normals).sum(1)[:, None]
    t /= np.maximum(length(t)[:, None], 1e-9)
    sign = np.where((np.cross(normals, t) * b).sum(1) < 0, -1.0, 1.0)
    return np.concatenate([t, sign[:, None]], 1).astype(f32)


@numba.njit(cache=True)
def raster(uv, tris, size, owner, bary):
    """Which triangle covers each texel centre, a little beyond its edges."""
    for i in range(len(tris)):
        a, b, c = uv[tris[i, 0]] * size, uv[tris[i, 1]] * size, uv[tris[i, 2]] * size
        det = (b[0] - a[0]) * (c[1] - a[1]) - (c[0] - a[0]) * (b[1] - a[1])
        if abs(det) < 1e-9:
            continue
        x0, x1 = max(int(min(a[0], b[0], c[0]) - 1), 0), min(int(max(a[0], b[0], c[0]) + 2), size)
        y0, y1 = max(int(min(a[1], b[1], c[1]) - 1), 0), min(int(max(a[1], b[1], c[1]) + 2), size)
        for y in range(y0, y1):
            for x in range(x0, x1):
                px, py = x + .5 - a[0], y + .5 - a[1]
                u = (px * (c[1] - a[1]) - (c[0] - a[0]) * py) / det
                w = ((b[0] - a[0]) * py - px * (b[1] - a[1])) / det
                low = min(u, w, 1 - u - w)
                if low >= -1e-4 or (owner[y, x] < 0 and low * abs(det) ** .5 > -.9):
                    owner[y, x] = i
                    bary[y, x, 0], bary[y, x, 1] = u, w


TETRA = np.array([[1, 1, 1], [1, -1, -1], [-1, 1, -1], [-1, -1, 1]], f32)


def probe(f, p, e):
    """Distance and direction to the surface from four samples."""
    d = [f(p + q * e) for q in TETRA]
    g = sum(q * di[:, None] for q, di in zip(TETRA, d))
    return sum(d) * .25, g / np.maximum(length(g)[:, None], 1e-9)


def bake(hero, parts, sheets, size, log):
    albedo, normal, surface = (np.zeros((size, size, 3), f32) for _ in range(3))
    # First the paint learns the colours of the drawings: head before hands, they share the skin.
    for name, part, verts, tris0, _ in sorted(parts, key=lambda q: q[0] != "head"):
        n = smooth_normals(verts, tris0)
        some = np.random.default_rng(2).permutation(len(verts))[:9000]
        hero.art.prime(hero, verts[some], n[some], part)
    done = np.zeros((size, size), bool)
    for (name, part, verts, tris0, _), (source, tris, uv) in zip(parts, sheets):
        f = field(hero, part)
        p0, n0 = verts[source], smooth_normals(verts, tris0)[source]
        t0 = tangents(p0, n0, tris, uv)
        owner, bary = np.full((size, size), -1, np.int64), np.zeros((size, size, 2), f32)
        raster(uv, tris, size, owner, bary)
        owner[done] = -1
        ys, xs = np.nonzero(owner >= 0)
        # Neighbouring texels are neighbours in space too, so blocks of them stay in the processor's cache.
        for i in range(0, len(ys), 60000):
            y, x = ys[i:i + 60000], xs[i:i + 60000]
            tri, b = tris[owner[y, x]], bary[y, x]
            b = np.clip(np.stack([1 - b[:, 0] - b[:, 1], b[:, 0], b[:, 1]], 1), 0, 1)
            b /= b.sum(1, keepdims=True)
            at = lambda a: (a[tri] * b[:, :, None]).sum(1)
            p, n, t = at(p0), at(n0), at(t0[:, :3])
            bt = at(np.cross(n0, t0[:, :3]) * t0[:, 3:])
            d, g = probe(f, p, .0012)
            p1 = p - g * np.clip(d, -.006, .006)[:, None]
            d, g = probe(f, p1, .00045)
            p1 = (p1 - g * np.clip(d, -.002, .002)[:, None]).astype(f32)
            layers = hero.layers(p1, part)
            ao = occlusion(f, p1, g, .06)
            color, rough, met, _ = paint(layers, Look(hero, p1, g.astype(f32), ao))
            g = np.where(((g * n).sum(1) < .05)[:, None], n, g)
            m = np.stack([t, bt, n], 2)                                              # columns; solve for the tangent space normal
            local = np.linalg.solve(m + np.eye(3) * 1e-6, g[:, :, None])[:, :, 0]
            local /= np.maximum(length(local)[:, None], 1e-9)
            albedo[y, x], normal[y, x] = color, local * .5 + .5
            surface[y, x] = np.stack([ao, rough, met], 1)
            done[y, x] = True
        log(f"baked {name}: {len(ys)} texels")
    _, (iy, ix) = distance_transform_edt(~done, return_indices=True)
    TEXTURES.mkdir(parents=True, exist_ok=True)
    save = lambda a, kind, s: Image.fromarray((np.clip(a[iy, ix], 0, 1) * 255 + .5).astype(np.uint8)).resize((s, s), Image.BOX).save(TEXTURES / f"{hero.id}_{kind}.jpg", quality=94, subsampling=0)
    save(albedo, "albedo", size)
    save(normal, "normal", size)
    save(surface, "surface", size // 2)


def weights(hero, p, part):
    """Bones for every vertex: by distance, then corrected by what the layer is fixed to."""
    layers = hero.layers(p, part)
    owner = np.argmin(np.stack([l.d for l in layers]), 0)
    bones, w = hero.skin(p, np.full(len(p), TOP), .011 if part == "hand" else .075)
    full = np.zeros((len(p), len(BONES)), f32)
    np.put_along_axis(full, bones, w, 1)
    B = {b: i for i, b in enumerate(BONES)}
    y, right = p[:, 1] - hero.hip + .95, p[:, 0] > 0
    one = lambda b: np.eye(len(BONES), dtype=f32)[B[b]]
    side = lambda b: np.where(right[:, None], one(b + "_r"), one(b + "_l"))
    hem = ramp(y, .60, 1.0)[:, None]
    lean = ramp(p[:, 0], -.1, .1)[:, None]
    skirt = one("hips") * (.30 + .70 * hem) + (one("thigh_r") * lean + one("thigh_l") * (1 - lean)) * .70 * (1 - hem)
    up = ramp(p[:, 1], hero.head_y - .16, hero.head_y + .05)[:, None]
    rigid = {"head": lambda: one("head")[None], "spine": lambda: one("spine")[None], "hips": lambda: one("hips")[None], "thigh": lambda: side("thigh"), "shin": lambda: side("shin"),
             "knee": lambda: side("shin") * .55 + side("thigh") * .45, "arm": lambda: side("arm"), "apron": lambda: skirt, "locks": lambda: one("head") * up + one("spine") * (1 - up)}
    for i in np.unique(owner):
        l, k = layers[i], owner == i
        if l.bind:
            full[k] = np.broadcast_to(rigid[l.bind](), full.shape)[k]
        elif l.name == "cloth":                              # collars and hoods stay on the shoulders
            high = k & (y > 1.40) & (np.abs(p[:, 0]) < hero.sh[0])
            full[high, B["spine"]] += full[high, B["head"]]
            full[high, B["head"]] = 0
    order = np.argsort(-full, 1)[:, :4]
    top = np.take_along_axis(full, order, 1)
    return order.astype(np.int32), (top / top.sum(1, keepdims=True)).astype(f32)


def build(job):
    from . import cast
    name, size = job
    hero, began = cast.HEROES[name], time.time()
    log = lambda text: print(f"{name} {time.time() - began:5.0f}s  {text}", flush=True)
    parts = sculpt(hero)
    log("sculpted " + ", ".join(f"{p[0]} {len(p[3])}" for p in parts))
    sheets = unwrap(parts, size)
    log("unwrapped")
    surfaces = []
    for (part_name, part, verts, tris0, _), (source, tris, uv) in zip(parts, sheets):
        n = smooth_normals(verts, tris0)[source]
        bones, w = weights(hero, verts, part)
        for flip in (1, -1) if part_name == "hand" else (1,):
            k = v(flip, 1, 1)
            p, m, t = verts[source] * k, n * k, tris if flip > 0 else tris[:, ::-1]
            b = bones[source]
            if flip < 0:
                b = np.array([BONES.index(q[:-2] + "_l" if q.endswith("_r") else q) for q in BONES], np.int32)[b]
            tan = tangents(p, m, t, uv)
            s = {"name": part_name, "verts": p.astype(f32), "normals": m, "tangents": tan, "uvs": uv, "bones": b, "weights": w[source], "indices": t, "lods": [], "colors": None, "custom": None}
            attrs = np.concatenate([m * .5, uv * 2], 1)
            for keep in (.45, .15):
                s["lods"].append(export.simplify(s["verts"], t, attrs, [.3] * 3 + [.3] * 2, len(t) * keep, .2))
            surfaces.append(s)
    export.write(hero.name, [export.merge("body", surfaces)], {"joints": hero.joints(), "arm_out": ARM_OUT, "leg_out": LEG_OUT, "bones": BONES, "textures": hero.id})
    bake(hero, parts, sheets, size, log)
    log("done")


if __name__ == "__main__":
    from multiprocessing import Pool
    from . import cast
    names = sys.argv[1].split(",") if len(sys.argv) > 1 and sys.argv[1] != "all" else list(cast.HEROES)
    size = int(sys.argv[2]) if len(sys.argv) > 2 else 2048
    with Pool(4) as pool:
        list(pool.imap_unordered(build, [(n, size) for n in names], chunksize=1))
