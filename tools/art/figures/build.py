"""From a dressed figure to a game model: hide what nobody sees, simplify, unwrap, bake colour, normals and surface.
Usage (from tools/art, with a Python that has bpy): python -m figures.build name[,...] [texture size]"""
import os
import pathlib
import sys
import time

import numpy as np
from PIL import Image

import export
from heroes.build import raster, tangents

from . import geo, human, rig
from .paint import Look
from .shapes import unit

f32 = np.float32
TEXTURES = pathlib.Path(__file__).resolve().parents[3] / "assets/textures/characters"


def triangles(part):
    t = geo.tri(part.f)
    a = np.linalg.norm(np.cross(part.v[t[:, 1]] - part.v[t[:, 0]], part.v[t[:, 2]] - part.v[t[:, 0]]), axis=1)
    return t[a > 1e-13]


def seen(verts, tris, tree, rays=22, far=.30):
    """Which triangles light can reach from outside."""
    from mathutils import Vector
    mid = verts[tris].mean(1)
    n = unit(np.cross(verts[tris[:, 1]] - verts[tris[:, 0]], verts[tris[:, 2]] - verts[tris[:, 0]]))
    rng = np.random.default_rng(1)
    way = unit(rng.normal(size=(rays, 3)))
    free = np.zeros(len(tris), bool)
    for i in range(len(tris)):
        o = Vector(mid[i] + n[i] * .0012)
        for k in range(rays):
            w = n[i] + (way[k] * .97 if k else 0) + 1e-9
            if tree.ray_cast(o, Vector(w / np.linalg.norm(w)), far)[0] is None:
                free[i] = True
                break
    return free


def slim(verts, tris, target, normal_weight=.25, error=.02):
    n = geo.normals(verts, tris).astype(f32)
    return export.simplify(verts, tris, n * .5, [normal_weight] * 3, target, error)


def sculpt(parts, log):
    """[(part, verts, tris)] at game resolution."""
    from mathutils.bvhtree import BVHTree
    mid = []
    for p in parts:
        t = triangles(p)
        t = slim(p.v, t, p.tris * 2.2, error=.012) if len(t) > p.tris * 2.2 else t
        mid.append(geo.compact(p.v, t))
    v = np.concatenate([m[0] for m in mid])
    at = np.r_[0, np.cumsum([len(m[0]) for m in mid])]
    tree = BVHTree.FromPolygons(v.tolist(), np.concatenate([m[1] + a for m, a in zip(mid, at)]).tolist())
    out = []
    for p, (a, t) in zip(parts, mid):
        free = seen(a, t, tree)
        if p.keep is not None:
            free |= p.keep(a[t].mean(1))
        for _ in range(2):
            corner = np.zeros(len(a), bool)
            corner[t[free]] = True
            free = corner[t].any(1)
        if not free.any():
            log(f"nothing to see of {p.name}")
            continue
        want = p.tris * max(free.mean(), .3)
        a, t = geo.compact(a, t[free])
        t = slim(a, t, want, error=.02) if len(t) > want else t
        a, t = geo.compact(a, t)
        out.append((p, a.astype(f32), t))
    return out


def unwrap(low, size):
    import xatlas
    area = sum(np.linalg.norm(np.cross(a[t[:, 1]] - a[t[:, 0]], a[t[:, 2]] - a[t[:, 0]]), axis=1).sum() / 2 * p.density ** 2 for p, a, t in low)
    scale = np.sqrt(.80 / area) * 2                                  # most that could ever fit
    while True:
        atlas = xatlas.Atlas()
        for p, a, t in low:
            atlas.add_mesh((a * p.density).astype(f32), t.astype(np.uint32), geo.normals(a, t).astype(f32))
        c, k = xatlas.ChartOptions(), xatlas.PackOptions()
        c.max_cost, c.max_iterations, c.normal_seam_weight, c.normal_deviation_weight = 3.5, 1, 1.0, 1.0
        k.resolution, k.padding, k.bilinear, k.create_image, k.bruteForce = size, max(size // 512, 2), True, False, False
        k.texels_per_unit = size * .5 * scale
        atlas.generate(c, k)
        if atlas.atlas_count == 1 and atlas.width <= size and atlas.height <= size:
            break
        scale *= .97 if atlas.atlas_count == 1 else .95
    fill = np.array([atlas.width, atlas.height], f32) / size
    return [(lambda s, t, uv: (s, t.astype(np.int64), (uv * fill).astype(f32)))(*atlas[i]) for i in range(len(low))], size * .5 * scale


def occlusion(low, sheets, size, samples=32, reach=.09):
    """Ambient occlusion of the whole figure, baked with Cycles."""
    import bpy
    v, t, uv, at = [], [], [], 0
    for (p, a, _), (s, tri, u) in zip(low, sheets):
        v.append(a[s]), t.append(tri + at), uv.append(u)
        at += len(s)
    v, t, uv = np.concatenate(v), np.concatenate(t), np.concatenate(uv)
    m = bpy.data.meshes.new("low")
    m.from_pydata(v.tolist(), [], t.tolist())
    m.polygons.foreach_set("use_smooth", np.ones(len(m.polygons), bool))
    layer = m.uv_layers.new(name="uv")
    loops = np.empty(len(m.loops), int)
    m.loops.foreach_get("vertex_index", loops)
    layer.data.foreach_set("uv", uv[loops].astype(f32).ravel())
    o = bpy.data.objects.new("low", m)
    bpy.context.collection.objects.link(o)
    mat = bpy.data.materials.new("bake")
    mat.use_nodes = True
    node = mat.node_tree.nodes.new("ShaderNodeTexImage")
    im = node.image = bpy.data.images.new("ao", size, size, float_buffer=True)
    mat.node_tree.nodes.active = node
    m.materials.append(mat)
    sc = bpy.context.scene
    sc.render.engine, sc.cycles.samples = "CYCLES", samples
    if sc.world is None:
        sc.world = bpy.data.worlds.new("w")
    sc.world.light_settings.distance = reach
    for q in bpy.context.selected_objects:
        q.select_set(False)
    o.select_set(True)
    bpy.context.view_layer.objects.active = o
    bpy.ops.object.bake(type="AO", margin=4)
    px = np.empty(size * size * 4, f32)
    im.pixels.foreach_get(px)
    bpy.data.objects.remove(o, do_unlink=True)
    return px.reshape(size, size, 4)[:, :, 0]                      # row 0 = v 0


def relief(v, f, n, turns):
    """How far a point sticks out of its smoothed surroundings."""
    e = geo.edges(f)
    q = v
    for _ in range(turns):
        q = geo.spread(q, e, len(q))
    return ((v - q) * n).sum(1)


def fine(part):
    """Dense samples of a part with everything painters want to know."""
    from . import cloth
    v, f = part.v, part.f
    span = np.median(np.linalg.norm(v[f[:, 0]] - v[f[:, 1]], axis=1))
    n = geo.normals(v, geo.tri(f))
    wide = relief(v, f, n, int(np.clip((.02 / max(span, 1e-5)) ** 2, 1, 45)))
    extra = np.concatenate([part.rest, part.a, part.arm[:, None], part.uv, np.minimum(part.edge, 1)[:, None], wide[:, None], 0 * wide[:, None]], 1)
    levels = int(np.clip(np.ceil(np.log2(span * part.density / .0044)), 0, 3))
    while len(v) * 4 ** levels > 900000 and levels:
        levels -= 1
    if levels:
        q, g = cloth.subdivide(v, f, levels, smooth=len(v) > 40)
        ex = np.concatenate([cloth.subdivide(extra[:, i:i + 3], f, levels, smooth=False)[0] for i in range(0, 12, 3)], 1)
        v, f, extra = q, g, ex
    n = geo.normals(v, geo.tri(f))
    s = np.median(np.linalg.norm(v[f[:, 0]] - v[f[:, 1]], axis=1))
    k = lambda r: int(np.clip((r / max(s, 1e-5)) ** 2, 1, 16))
    return dict(v=v, n=n, rest=extra[:, :3], a=extra[:, 3:6], arm=extra[:, 6], uv=extra[:, 7:9], edge=extra[:, 9], fine=relief(v, f, n, k(.007)), wide=extra[:, 10])


def bake(name, low, sheets, texel, size, log):
    from scipy.ndimage import distance_transform_edt, gaussian_filter
    from scipy.spatial import cKDTree
    ao_size = min(size, 1024)
    ao = occlusion(low, sheets, ao_size)
    ao = gaussian_filter(ao, .6)
    log("light baked")
    albedo, normal, surface, height = np.zeros((size, size, 3), f32), np.zeros((size, size, 3), f32), np.zeros((size, size, 3), f32), np.zeros((size, size), f32)
    done, owner_of = np.zeros((size, size), bool), np.full((size, size), -1)
    tang = {}
    for k, ((part, verts, tris0), (source, tris, uv)) in enumerate(zip(low, sheets)):
        hi = fine(part)
        n0 = geo.normals(verts, tris0)[source].astype(f32)
        p0 = verts[source].astype(f32)
        t0 = tangents(p0, n0, tris, uv)
        own, bary = np.full((size, size), -1, np.int64), np.zeros((size, size, 2), f32)
        raster(uv, tris, size, own, bary)
        own[done] = -1
        ys, xs = np.nonzero(own >= 0)
        tree = cKDTree(hi["v"])
        for i in range(0, len(ys), 400000):
            y, x = ys[i:i + 400000], xs[i:i + 400000]
            tri, b = tris[own[y, x]], bary[y, x]
            b = np.clip(np.stack([1 - b[:, 0] - b[:, 1], b[:, 0], b[:, 1]], 1), 0, 1)
            b /= b.sum(1, keepdims=True)
            at = lambda a: (a[tri] * b[:, :, None]).sum(1)
            p, n, t = at(p0), at(n0), at(t0[:, :3])
            bt = at(np.cross(n0, t0[:, :3]) * t0[:, 3:])
            d, j = tree.query(p, k=8, workers=4)
            d = d + np.where(np.einsum("nki,ni->nk", hi["n"][j], n) < .15, .02, 0)           # not the other side of the cloth
            s = np.partition(d, 3, 1)[:, 3:4] * .7 + 1e-6
            w = np.exp(-(d / s) ** 2)
            w = np.where(d > d.min(1, keepdims=True) + .012, 0, w)
            w /= w.sum(1, keepdims=True)
            get = lambda key: np.einsum("nk,nk...->n...", w, hi[key][j])
            g = unit(get("n"))
            g = np.where(((g * n).sum(1) < .1)[:, None], n, g)
            m = np.stack([t, bt, n], 2) + np.eye(3) * 1e-6
            local = np.linalg.solve(m, g[:, :, None])[:, :, 0]
            local = unit(local)
            light = ao[np.minimum(y * ao_size // size, ao_size - 1), np.minimum(x * ao_size // size, ao_size - 1)]
            L = Look(p=get("v").astype(f32), n=g.astype(f32), ao=light, part=part, **{q: get(q).astype(f32) for q in ("rest", "a", "arm", "uv", "edge", "fine", "wide")})
            col, rough, met, h = part.paint(L)
            albedo[y, x], normal[y, x], height[y, x] = np.clip(col, 0, 1), local, h
            surface[y, x] = np.stack([light, np.broadcast_to(rough, len(y)), np.broadcast_to(met, len(y))], 1)
            done[y, x], owner_of[y, x] = True, k
        log(f"painted {part.name}: {len(ys)} pixels")
    # small relief: slope of the painted height in texture space
    gx = np.zeros_like(height)
    gy = np.zeros_like(height)
    same = (owner_of[:, 1:-1] == owner_of[:, :-2]) & (owner_of[:, 1:-1] == owner_of[:, 2:])
    gx[:, 1:-1] = np.where(same, (height[:, 2:] - height[:, :-2]) / 2, 0)
    same = (owner_of[1:-1] == owner_of[:-2]) & (owner_of[1:-1] == owner_of[2:])
    gy[1:-1] = np.where(same, (height[2:] - height[:-2]) / 2, 0)
    dens = np.array([p.density for p, _, _ in low] + [1.0], f32)[owner_of] * texel
    normal[..., 0] -= np.clip(gx * dens, -.7, .7)
    normal[..., 1] -= np.clip(gy * dens, -.7, .7)
    normal /= np.maximum(np.linalg.norm(normal, axis=2, keepdims=True), 1e-6)
    _, (iy, ix) = distance_transform_edt(~done, return_indices=True)
    TEXTURES.mkdir(parents=True, exist_ok=True)
    def save(a, kind, s):
        Image.fromarray((np.clip(a[iy, ix], 0, 1) * 255 + .5).astype(np.uint8)).resize((s, s), Image.BOX).save(TEXTURES / f"{name}_{kind}.jpg", quality=95, subsampling=0)
    save(albedo, "albedo", size)
    save(normal * .5 + .5, "normal", size)
    save(surface, "surface", size // 2)


def weights(part, verts, skin):
    if isinstance(part.skin, tuple):
        return rig.rigid(verts, *part.skin)
    if callable(part.skin):
        return part.skin(verts, skin)
    return skin.at(verts)


def build(name, size=2048, only=None):
    from . import cast
    from .look import reset
    began = time.time()
    log = lambda text: print(f"{name} {time.time() - began:5.0f}s  {text}", flush=True)
    reset()
    h, parts = cast.dress(name, log)
    log("dressed: " + ", ".join(f"{p.name} {len(p.f)}" for p in parts))
    low = sculpt(parts, log)
    total = sum(len(t) for _, _, t in low)
    log(f"{total} triangles: " + ", ".join(f"{p.name} {len(t)}" for p, _, t in low))
    sheets, texel = unwrap(low, size)
    log(f"unwrapped, {texel:.0f} pixels per metre")
    skin = rig.Skin(h)
    surfaces = []
    for (part, verts, tris0), (source, tris, uv) in zip(low, sheets):
        n = geo.normals(verts, tris0)[source].astype(f32)
        bones, w = rig.top4(weights(part, verts, skin))
        p = verts[source]
        s = {"name": part.name, "verts": p, "normals": n, "tangents": tangents(p, n, tris, uv), "uvs": uv, "bones": bones[source], "weights": w[source], "indices": tris, "lods": [], "colors": None, "custom": None}
        attrs = np.concatenate([n * .5, uv * 2], 1)
        for keep in (.45, .15):
            s["lods"].append(export.simplify(p, tris, attrs, [.3] * 5, max(len(tris) * keep, 12), .25))
        surfaces.append(s)
    export.write("npc_" + name, [export.merge("body", surfaces)], {"joints": h.joints(), "arm_out": human.ARM_OUT, "leg_out": human.LEG_OUT, "bones": rig.BONES, "textures": name})
    bake(name, low, sheets, texel, size, log)
    log("done")


if __name__ == "__main__":
    for n in sys.argv[1].split(","):
        build(n, int(sys.argv[2]) if len(sys.argv) > 2 else 2048)
