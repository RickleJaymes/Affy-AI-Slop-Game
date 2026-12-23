"""Simplifies sculpted meshes, makes LODs and writes them for tools/bake_models.gd."""
import json
import pathlib

import meshoptimizer as mo
import numpy as np

OUT = pathlib.Path(__file__).resolve().parent / "out"


def _bind():
    """The Python wrapper leaves argument types undeclared, so call the library directly."""
    import ctypes as c
    from meshoptimizer._loader import lib
    f = lib.meshopt_simplifyWithAttributes
    p, z = c.c_void_p, c.c_size_t
    f.argtypes, f.restype = [p, p, z, p, z, z, p, z, p, z, p, z, c.c_float, c.c_uint, p], z
    return f


def simplify(verts, tris, attrs, weights, target_tris, error=0.05):
    idx = np.ascontiguousarray(tris, np.uint32).ravel()
    dst, w = np.zeros(len(idx), np.uint32), np.array(weights, np.float32)
    pos, at = np.ascontiguousarray(verts, np.float32), np.ascontiguousarray(attrs, np.float32)
    n = _bind()(dst.ctypes.data, idx.ctypes.data, len(idx), pos.ctypes.data, len(pos), 12, at.ctypes.data, at.shape[1] * 4,
                w.ctypes.data, len(w), None, int(target_tris) * 3, error, 0, None)
    return dst[:n].reshape(-1, 3)


def surface(name, verts, tris, normals, target, colors=None, custom=None, bones=None, weights=None, uvs=None, lods=(0.4, 0.12)):
    """Builds one surface dict at `target` triangles with index-only LODs."""
    n = len(verts)
    colors = np.ones((n, 4), np.float32) if colors is None else colors
    custom = np.ones((n, 4), np.float32) if custom is None else custom
    attrs = np.concatenate([normals * 0.5, colors, custom[:, 1:3]], 1)
    w = [0.35] * 3 + [0.6] * 4 + [0.6] * 2
    if target and target < len(tris):
        tris = simplify(verts, tris, attrs, w, target)
    keep, inv = np.unique(tris.ravel(), return_inverse=True)
    pick = lambda a: None if a is None else a[keep]
    s = {"name": name, "verts": verts[keep], "normals": normals[keep], "colors": colors[keep], "custom": custom[keep],
         "bones": pick(bones), "weights": pick(weights), "uvs": pick(uvs), "indices": inv.reshape(-1, 3), "lods": []}
    for k in lods:
        low = simplify(s["verts"], s["indices"], attrs[keep], w, len(tris) * k, 0.2)
        if len(low) < len(s["indices"]) * 0.9:
            s["lods"].append(low)
    return s


def merge(name, parts):
    """Joins surfaces that were simplified on their own into one, LOD by LOD."""
    base = [0] + list(np.cumsum([len(p["verts"]) for p in parts]))
    s = {k: None if parts[0].get(k) is None else np.concatenate([p[k] for p in parts]) for k in ("verts", "normals", "tangents", "uvs", "colors", "custom", "bones", "weights")}
    s |= {"name": name, "indices": np.concatenate([p["indices"] + b for p, b in zip(parts, base)])}
    level = lambda p, i: p["lods"][min(i, len(p["lods"]) - 1)] if p["lods"] else p["indices"]
    s["lods"] = [np.concatenate([level(p, i).astype(np.int64) + b for p, b in zip(parts, base)]) for i in range(max(len(p["lods"]) for p in parts))]
    return s


def write(name, surfaces, meta=None):
    OUT.mkdir(exist_ok=True)
    blob, head = bytearray(), {"meta": meta or {}, "surfaces": []}

    def put(a, dtype):
        a = np.ascontiguousarray(a, dtype)
        at = {"offset": len(blob), "bytes": a.nbytes}
        blob.extend(a.tobytes())
        return at

    for s in surfaces:
        e = {"name": s["name"], "count": len(s["verts"]), "tris": len(s["indices"])}
        for key in ("verts", "normals", "tangents", "colors", "custom", "weights", "uvs"):
            if s.get(key) is not None:
                e[key] = put(s[key], np.float32)
        if s["bones"] is not None:
            e["bones"] = put(s["bones"], np.int32)
        # Godot winds front faces clockwise.
        e["indices"] = put(s["indices"][:, ::-1], np.int32)
        e["lods"] = [put(l[:, ::-1], np.int32) for l in s["lods"]]
        head["surfaces"].append(e)
    text = json.dumps(head).encode()
    (OUT / f"{name}.mesh").write_bytes(len(text).to_bytes(4, "little") + text + bytes(blob))
    print(f"{name}: " + ", ".join(f"{e['name']} {e['count']} verts {e['tris']} tris" for e in head["surfaces"]), flush=True)
