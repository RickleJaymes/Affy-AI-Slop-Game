"""Shapes the human face after the big portrait on a character sheet: finds the camera of the drawing and the face
targets that put eyes, nose, mouth, jaw and ears where the artist has them.
Usage (from tools/art): python3 -m figures.likeness [name,...]   writes figures/faces/<name>.json"""
import json
import pathlib
import sys

import numpy as np
from scipy.optimize import least_squares

from heroes.marks import FACES, KEYS, OUTLINES

from . import geo, human

HERE = pathlib.Path(__file__).parent
SPOTS = {"out": [4854], "in": [6768], "top": [6757, 4848], "low": [6776, 41], "bin": [208, 233], "bmid": [204, 222], "bout": [207, 225], "tip": [5054], "wing": [318], "base": [343],
         "mouth": [426], "seam": [474], "lip_top": [455], "lip_low": [496], "chin": [5225], "lobe": [5768], "ear": [5413], "hair": [716]}
KEY_OF = {"r_out": "out", "r_in": "in", "r_top": "top", "r_low": "low", "br_in": "bin", "br_mid": "bmid", "br_out": "bout", "r_wing": "wing", "r_mouth": "mouth", "r_lobe": "lobe", "r_ear": "ear"}
LEFT = {k.replace("r_", "l_", 1) if k[:2] == "r_" else k.replace("br_", "bl_"): v for k, v in KEY_OF.items()}
MIDDLE = ["tip", "base", "seam", "lip_top", "lip_low", "chin"]
TRUST = {"chin": .7, "lobe": .2, "ear": .15, "base": .7, "lip_low": .7, "wing": .8, "bin": .7, "bmid": .6, "bout": .6}
TILT = {"lapper": .04, "bd": .12, "bunny": .1, "tdog": .06, "moist": .03}       # chin up, radians
KNOBS = """head-fat head-oval+ head-round+ head-rectangular+ head-square+ head-triangular+ head-invertedtriangular+ head-diamond+ head-angle
 forehead-scale-vert forehead-temple eyebrows-angle eyebrows-trans-v nose-trans-v nose-scale-vert nose-scale-horiz nose-scale-depth nose-nostrils-width nose-point-width nose-base nose-width1 nose-width2 nose-width3
 nose-point nose-hump nose-volume nose-flaring mouth-scale-horiz mouth-scale-vert mouth-trans-v mouth-lowerlip-height mouth-upperlip-height mouth-angles mouth-cupidsbow mouth-lowerlip-volume mouth-upperlip-volume
 chin-width chin-height chin-bones chin-prominent chin-jaw-drop cheek-volume cheek-bones cheek-inner eye-height1 eye-height2 eye-height3 eye-trans-h eye-trans-v eye-scale eye-corner1 eye-corner2 eye-eyefold eye-push1 eye-push2 ear-scale ear-trans-v ear-wing""".split()


def mirror_index():
    from scipy.spatial import cKDTree
    t = cKDTree(human.BASE)
    return t.query(human.BASE * (-1, 1, 1))[1]


MIRROR = mirror_index()


def knob_targets(name):
    """-> (target when positive, target when negative or None)"""
    if name.endswith("+"):
        return name[:-1], None
    n, pairs = name, (("incr", "decr"), ("up", "down"), ("in", "out"), ("convex", "concave"))
    if name.endswith("-v"):
        n, pairs = name[:-2], (("up", "down"),)
    if name.endswith("-h"):
        n, pairs = name[:-2], (("in", "out"),)
    for a, b in pairs:
        if f"{n}-{a}" in human.NAMES["targets"]:
            return f"{n}-{a}", f"{n}-{b}"
    raise KeyError(name)


def view(p, cam):
    """Head space (metres, facing -Z) -> pixels of the portrait. cam: yaw, pitch, roll, scale, x, y."""
    yaw, pitch, roll, scale, tx, ty = cam
    cy, sy, cp, sp, cr, sr = np.cos(yaw), np.sin(yaw), np.cos(pitch), np.sin(pitch), np.cos(roll), np.sin(roll)
    x, y, z = p[..., 0] * cy + p[..., 2] * sy, p[..., 1], -p[..., 0] * sy + p[..., 2] * cy
    y, z = y * cp - z * sp, y * sp + z * cp
    x, y = x * cr - y * sr, x * sr + y * cr
    w = 1.3 / (1.3 + z)                              # the artist stands 1.3 m away
    return np.stack([tx - x * w * scale * 1000, ty - y * w * scale * 1000], -1), z


def fit(name, body, start=None, free=.3, log=True):
    marks = dict(zip(KEYS, FACES[name]))
    rows = []                                       # (vertices, pixel, trust)
    for table, flip in ((KEY_OF, False), (LEFT, True)):
        for key, spot in table.items():
            if marks.get(key):
                i = np.array(SPOTS[spot])
                rows.append((MIRROR[i] if flip else i, marks[key], TRUST.get(spot, 1.0)))
    # In the picture the person's right side is on the left: that is +X here.
    rows = [(i, q, t) for i, q, t in rows] + [(np.array(SPOTS[k]), marks[k], TRUST.get(k, 1.0)) for k in MIDDLE if marks.get(k)]
    base = human.blend(human.BASE.copy(), {**human.macro(**body.get("macro", {})), **human.details({k: w for k, w in body.items() if k != "macro"})})
    J = human.NAMES["joints"]
    headv = np.nonzero(base[:, 1] > base[J["eye.L"][0]].mean(0)[1] - 1.9)[0]
    headv = headv[np.isin(headv, human.SKIN_VERTS)]
    where = np.full(len(base), -1)
    where[headv] = np.arange(len(headv))
    origin = (base[J["eye.L"][0]].mean(0) + base[J["eye.R"][0]].mean(0)) / 2
    M = np.array([-.1, .1, -.1])
    p0 = (base[headv] - origin) * M
    pos, neg = np.zeros((len(KNOBS), len(headv), 3)), np.zeros((len(KNOBS), len(headv), 3))
    for k, n in enumerate(KNOBS):
        for arr, t in zip((pos, neg), knob_targets(n)):
            if t:
                i, d = human.target(t)
                ok = where[i] >= 0
                np.add.at(arr[k], where[i[ok]], d[ok] * M)
    tris = geo.tri(human.DATA["faces"][human.SKIN])
    tris = where[tris[(where[tris] >= 0).all(1)]]
    shape = lambda w: p0 + np.tensordot(np.maximum(w, 0), pos, 1) + np.tensordot(np.maximum(-w, 0), neg, 1)
    outline = np.array(OUTLINES[name], float)
    # only the jaw line: below the ears
    low = outline[outline[:, 1] > np.mean([marks["r_mouth"][1], marks["tip"][1]]) - 5]
    c = outline.mean(0)
    idx = [where[i] for i, _, _ in rows]
    goal, trust = np.array([q for _, q, _ in rows], float), np.array([t for _, _, t in rows])
    k = len(KNOBS)
    x = np.zeros(6 + k)
    eyes = goal[[i for i, r in enumerate(rows) if len(r[0]) == 1 and r[0][0] in (6768, MIRROR[6768])]]
    x[:6] = [0, 0, 0, 2.4, *eyes.mean(0)]
    if start is not None:
        x = np.array(start)
    lo = np.concatenate([[-.8, -.5, -.6, .8, 0, 0], [0 if n.endswith("+") else -.8 for n in KNOBS]])
    hi = np.concatenate([[.8, .5, .6, 6, 2000, 1200], np.full(k, .8)])
    x = np.clip(x, lo + 1e-6, hi - 1e-6)
    size = np.array([1, 1, 1, 1, 100, 100] + [1] * k, float)
    sigma = 2.2 * np.linalg.norm(outline.max(0) - outline.min(0)) / 400

    tilt = TILT.get(name, 0.0)

    def residual(x, edge):
        p = shape(x[6:])
        uv, _ = view(p, x[:6])
        q = np.stack([uv[i].mean(0) for i in idx])
        r = [((q - goal) * trust[:, None] / sigma).ravel(), x[6:] / free, [(x[1] - tilt) / .02]]
        if edge is not None:
            v, n, t = edge
            r.append(((uv[v] - t) * n).sum(1) / sigma * .4)
        return np.concatenate(r)
    edge = None
    for turn_ in range(3):
        s = least_squares(residual, x, bounds=(lo, hi), x_scale=size, args=(edge,), max_nfev=9)
        x = s.x
        p = shape(x[6:])
        uv, z = view(p, x[:6])
        # silhouette of the jaw: for every outline point the outermost skin in that direction from the middle of the face
        face = z < np.quantile(z, .75)
        vs, ns = [], []
        for a in low:
            d = (a - c) / np.linalg.norm(a - c)
            side = np.abs((uv - c) @ np.array([-d[1], d[0]])) < 9
            neck = uv[:, 1] < uv[where[5225], 1] + 6
            ear = np.zeros(len(uv), bool)
            for e in (5768, 5413):
                for m in (e, MIRROR[e]):
                    ear |= np.linalg.norm(uv - uv[where[m]], axis=1) < 26 * x[3] / 2.4
            ok = np.nonzero(side & neck & (p[:, 2] < p[where[5768], 2] - .004) & ~ear)[0]
            if len(ok):
                j = ok[np.argmax((uv[ok] - c) @ d)]
                vs.append(j), ns.append(d)
            else:
                vs.append(0), ns.append(d * 0)
        edge = (np.array(vs), np.array(ns), low)
    r = residual(x, edge)[:2 * len(goal)].reshape(-1, 2) * sigma / trust[:, None]
    if log:
        print(name, "camera", np.round(x[:6], 3), "off by px", np.round(np.linalg.norm(r, axis=1).mean(), 1), "worst", np.round(np.linalg.norm(r, axis=1).max(), 1))
    face = {}
    for n, w in zip(KNOBS, x[6:]):
        t = knob_targets(n)[0 if w > 0 else 1]
        if t and abs(w) > .02:
            face[t] = round(float(abs(w)), 3)
    return {"camera": [float(q) for q in x[:6]], "face": face}


if __name__ == "__main__":
    from .cast import CAST
    (HERE / "faces").mkdir(exist_ok=True)
    for name in sys.argv[1].split(",") if len(sys.argv) > 1 else FACES:
        (HERE / f"faces/{name}.json").write_text(json.dumps(fit(name, CAST[name].body), indent=1))
