"""One human body: the CC0 base mesh, shaped by its body and face targets, then posed so that its joints sit
where the game's skeleton has them (arms out, legs a little apart). Metres, Y up, facing -Z, right side +X."""
import json
import pathlib

import numpy as np

from . import geo

DATA = np.load(pathlib.Path(__file__).with_name("human.npz"))
NAMES = json.loads(DATA["names"].tobytes())
BASE = DATA["verts"].astype(np.float64)
GROUP = np.array(NAMES["groups"])[DATA["groups"]]
SKIN = GROUP == "body"
ARM_OUT, LEG_OUT, FOREARM = 0.85, 0.05, 0.265
# z, knuckle, two bones, radius of the fingers and the joints of the thumb: the same as every hand in the game (anatomy.py)
FINGERS = [(-.0325, .092, .043, .029), (-.0115, .097, .047, .032), (.0095, .094, .044, .03), (.029, .085, .035, .025)]
THUMB = [(-.004, -.026, -.028), (-.014, -.062, -.052), (-.02, -.093, -.06)]


def target(name):
    k = NAMES["targets"].index(name)
    a, b = DATA["t_start"][k], DATA["t_start"][k + 1]
    return DATA["t_index"][a:b], DATA["t_delta"][a:b].astype(np.float64)


def blend(verts, weights):
    for name, w in weights.items():
        if abs(w) < 1e-5:
            continue
        i, d = target(name)
        np.add.at(verts, i, d * w)
    return verts


def macro(gender=1.0, age=0.0, muscle=.5, weight=.5, height=0.0, african=0.0, asian=0.0, ideal=0.0):
    """Weights of the big targets. gender 0 = woman, age 0 = young, 1 = old; muscle and weight 0..1 (may go beyond)."""
    out = {}
    sexes = {"female": 1 - gender, "male": gender}
    ages = {"young": 1 - age, "old": age}
    tri = lambda x, lo, hi: {"min" + lo: max(1 - 2 * x, 0), "average" + lo: 1 - abs(2 * x - 1) if 0 <= x <= 1 else (0 if x > 1 else 0), "max" + lo: max(2 * x - 1, 0)}
    races = {"african": african, "asian": asian, "caucasian": 1 - african - asian}
    for s, a in sexes.items():
        for g, b in ages.items():
            for r, c in races.items():
                out[f"{r}-{s}-{g}"] = a * b * c
            for m, c in tri(muscle, "muscle", 0).items():
                for w, d in tri(weight, "weight", 0).items():
                    out[f"universal-{s}-{g}-{m}-{w}"] = a * b * c * d
                    if height:
                        out[f"{s}-{g}-{m}-{w}-{'max' if height > 0 else 'min'}height"] = a * b * c * d * abs(height)
                    if ideal:
                        out[f"{s}-{g}-{m}-{w}-{'ideal' if ideal > 0 else 'uncommon'}proportions"] = a * b * c * d * abs(ideal)
    return {k: v for k, v in out.items() if abs(v) > 1e-5 and k in NAMES["targets"]}


def details(d):
    """{'nose-hump': .3} -> the incr/decr (up/down ...) target that is meant."""
    pairs = (("decr", "incr"), ("in", "out"), ("down", "up"), ("backward", "forward"), ("concave", "convex"), ("compress", "uncompress"), ("pointed", "triangle"), ("square", "round"))
    out = {}
    for name, w in d.items():
        if name in NAMES["targets"]:
            out[name] = w
            continue
        for lo, hi in pairs:
            if f"{name}-{lo}" in NAMES["targets"]:
                out[f"{name}-{hi if w > 0 else lo}"] = abs(w)
                break
        else:
            raise KeyError(name)
    return out


def rot_z(a):
    c, s = np.cos(a), np.sin(a)
    return np.array([[c, -s, 0], [s, c, 0], [0, 0, 1.]])


def turn(a, b):
    """Smallest rotation from direction a to direction b."""
    a, b = a / np.linalg.norm(a), b / np.linalg.norm(b)
    k, c = np.cross(a, b), a @ b
    K = np.array([[0, -k[2], k[1]], [k[2], 0, -k[0]], [-k[1], k[0], 0]])
    return np.eye(3) + K + K @ K / (1 + c)


def about(axis, angle):
    k = axis / np.linalg.norm(axis)
    K = np.array([[0, -k[2], k[1]], [k[2], 0, -k[0]], [-k[1], k[0], 0]])
    return np.eye(3) + np.sin(angle) * K + (1 - np.cos(angle)) * K @ K


class Human:
    """`joints`: hip, shoulder (x, y above the spine), upper, thigh_at, neck, hands as in characters.Body."""

    def __init__(self, body, face, hip=.95, spine=.08, neck=.572, shoulder=(.19, .445), upper=.3, thigh_at=(.1, -.05), thigh=.44, hands=1.0, head=1.0, size=1.86, sole=.02, girth=1.0, arm=1.0, leg=1.0):
        self.hip, self.spine, self.neck, self.shoulder, self.upper, self.thigh_at, self.thigh, self.hands, self.head_size = hip, spine, neck, shoulder, upper, thigh_at, thigh, hands, head
        self.sh = np.array([shoulder[0], hip + spine + shoulder[1], 0])
        self.th = np.array([thigh_at[0], hip + thigh_at[1], 0])
        self.head_y, self.wrist = hip + spine + neck, -upper - FOREARM
        self.body, self.face, self.girth, self.arm, self.leg, self.size, self.sole = body, face, girth, arm, leg, size, sole
        self.raw = self.shaped(face)
        self.verts = self.pose(self.raw)

    def shaped(self, face):
        plain = blend(BASE.copy(), {**macro(**self.body.get("macro", {})), **details({k: w for k, w in self.body.items() if k != "macro"})})
        move = blend(np.zeros_like(plain), details(face))
        soft = move.copy()                      # stacked targets leave kinks on cheeks and jaw: only the features keep them sharp
        for _ in range(26):
            soft = soft * .4 + geo.spread(soft, EDGES, len(BASE)) * .6
        keep = FEATURES[:, None]
        return (plain + move * keep + soft * (1 - keep)) * (-.1, .1, -.1)

    def joint(self, v, bone, end=0):
        return v[NAMES["joints"][bone][end]].mean(0)

    def joints(self):
        """Offsets of the joints from their parents, as the game wants them (right side)."""
        k = self.hands
        z, kn, l1, _ = FINGERS[0]
        _, kg, lg, _ = FINGERS[1]
        return {"hips": [0, self.hip, 0], "spine": [0, self.spine, 0], "head": [0, self.neck, 0], "arm": [*self.shoulder, 0], "forearm": [0, -self.upper, 0], "thigh": [*self.thigh_at, 0],
                "shin": [0, -self.thigh, 0], "hand": [0, -FOREARM, 0], "index_a": [0, -kn * k, z * k], "index_b": [-.0045 * k, -l1 * k, 0], "grip_a": [0, (-kg + .003) * k, .009 * k],
                "grip_b": [-.0045 * k, (-lg + .002) * k, 0], "thumb": [q * k for q in THUMB[0]]}

    # ------------------------------------------------------------ pose

    def arm_point(self, q, side=1):
        """Arm space (hanging down from the shoulder) -> bind pose."""
        p = np.asarray(q, float) @ rot_z(ARM_OUT).T + self.sh
        return p * (side, 1, 1)

    def leg_point(self, q, side=1):
        p = np.asarray(q, float) @ rot_z(LEG_OUT).T + self.th
        return p * (side, 1, 1)

    def pose(self, v):
        J = lambda b, e=0: self.joint(v, b, e)
        skin = SKIN_VERTS
        tall = v[skin, 1].max() - v[skin, 1].min()
        s = self.scale = self.size / tall
        g = s * self.girth
        maps = {}
        # Torso: heights between the leg and the shoulder joints are stretched to the game's, width and depth keep their proportions.
        hipj, shj, neckj = J("upperleg01.L"), J("shoulder01.L", 1), J("head")
        self.mh = dict(hip=hipj * s, shoulder=shj * s, neck=neckj * s, knee=J("lowerleg01.L") * s, ankle=J("foot.L") * s, elbow=J("lowerarm01.L") * s, wrist=J("wrist.L") * s)
        tall_k = (self.sh[1] - self.th[1]) / (shj[1] - hipj[1])
        z0 = self.z0 = (shj[2] * .5 + hipj[2] * .5)
        torso = lambda p: np.stack([p[:, 0] * g, (p[:, 1] - hipj[1]) * tall_k + self.th[1], (p[:, 2] - z0) * g], 1)
        for b in "root pelvis.L pelvis.R spine05 spine04 spine03 spine02 spine01 breast.L breast.R".split():
            maps[b] = torso
        # Head: its own size, eyes where the aiming eye of the game is.
        hs = s * self.head_size
        eye = (J("eye.L") + J("eye.R")) / 2
        at = np.array([0, self.head_y + .1285 * self.head_size, -.0665 * self.head_size])
        head = self.head_map = lambda p: (p - eye) * hs + at
        for b in NAMES["bones"]:
            if b not in maps and not any(q in b for q in ("arm", "leg", "wrist", "finger", "meta", "foot", "toe", "clav", "shoulder", "neck")):
                maps[b] = head
        for b, t in (("neck01", .25), ("neck02", .6), ("neck03", .85)):
            maps[b] = lambda p, t=t: torso(p) * (1 - t) + head(p) * t
        for side, x in ((".L", -1), (".R", 1)):
            M = np.array([x, 1, 1])
            sh, th = self.sh * M, self.th * M
            push = sh - torso(J("shoulder01" + side, 1)[None])[0]
            push[2] = 0
            maps["clavicle" + side] = lambda p, d=push: torso(p) + d * .55
            maps["shoulder01" + side] = lambda p, d=push: torso(p) + d
            arm = lambda q, x=x: self.arm_point(q, x)
            A = [J("upperarm01" + side), J("lowerarm01" + side), J("wrist" + side)]
            down = arm(np.array([0, -1., 0])) - arm(np.zeros(3))
            B = [sh, arm(np.array([0, -self.upper, 0])), arm(np.array([0, self.wrist, 0]))]
            # The whole hand: along the middle finger, thumb forward, palm to the body.
            mid, idx, pin = J("finger3-1" + side), J("finger2-1" + side), J("finger5-1" + side)
            f1, w1 = mid - A[2], pin - idx
            w1 = w1 - f1 * (w1 @ f1) / (f1 @ f1)
            f2, w2 = down, np.array([0, 0, 1.])
            frame = lambda f, w: np.stack([f / np.linalg.norm(f), w / np.linalg.norm(w), np.cross(f, w) / np.linalg.norm(np.cross(f, w))], 1)
            Rh = frame(f2, w2) @ frame(f1, w1).T
            Ru, Rf = turn(A[1] - A[0], down), turn(A[2] - A[1], down)
            rel = Rh @ Rf.T                                      # what is left over is a twist along the forearm (and a bend of the wrist)
            twist = np.arctan2(np.trace(rel @ np.array([[0, -down[2], down[1]], [down[2], 0, -down[0]], [-down[1], down[0], 0]]).T) / 2, (np.trace(rel) - 1) / 2)
            self.twist = twist

            def limb(a, b, c, d, R, thick):
                u = (b - a) / np.linalg.norm(b - a)
                k = np.linalg.norm(d - c) / np.linalg.norm(b - a)
                return lambda p: c + ((p - a) * thick + np.outer((p - a) @ u, u) * (k - thick)) @ R.T
            ga, gl = g * self.arm, g * self.leg
            maps["upperarm01" + side] = maps["upperarm02" + side] = limb(A[0], A[1], B[0], B[1], Ru, ga)
            maps["lowerarm01" + side] = limb(A[1], A[2], B[1], B[2], about(down, twist * .3) @ Rf, ga)
            maps["lowerarm02" + side] = limb(A[1], A[2], B[1], B[2], about(down, twist * .75) @ Rf, ga)
            h = self.hands
            wide = h * .0615 / np.linalg.norm(pin - idx)
            wrist = maps["wrist" + side] = lambda p, a=A[2], c=B[2], R=Rh, f=f1 / np.linalg.norm(f1), t=wide, n=np.linalg.norm(f1): c + ((p - a) * t + np.outer((p - a) @ f, f) * (h * .097 / n - t)) @ R.T
            Rarm = rot_z(ARM_OUT) if x > 0 else np.diag([-1., 1, 1]) @ rot_z(ARM_OUT) @ np.diag([-1., 1, 1])
            for i, (z, kn, l1, l2) in enumerate(FINGERS):
                n = i + 2
                T = [np.array(q) * h for q in ((0, -kn, z), (-.0045, -kn - l1, z * 1.04), (-.0085, -kn - l1 - l2 * .52, z * 1.045), (-.013, -kn - l1 - l2, z * 1.05))]
                T = [arm(q + (0, self.wrist, 0)) for q in T]
                S = [J(f"finger{n}-1{side}"), J(f"finger{n}-2{side}"), J(f"finger{n}-3{side}"), J(f"finger{n}-3{side}", 1)]
                for j in range(3):
                    a, b, c, d = S[j], S[j + 1], T[j], T[j + 1]
                    maps[f"finger{n}-{j + 1}{side}"] = limb(a, b, c, d, turn(Rh @ (b - a), d - c) @ Rh, wide * .97)
                maps[f"metacarpal{i + 1}{side}"] = lambda p, w=wrist, d=T[0] - wrist(S[0][None])[0]: w(p) + d * .5
            T = [arm(np.array(q) * h + (0, self.wrist, 0)) for q in THUMB]
            T = [T[0], T[1], T[1] * .45 + T[2] * .55, T[2]]
            S = [J("finger1-1" + side), J("finger1-2" + side), J("finger1-3" + side), J("finger1-3" + side, 1)]
            for j in range(3):
                a, b, c, d = S[j], S[j + 1], T[j], T[j + 1]
                maps[f"finger1-{j + 1}{side}"] = limb(a, b, c, d, turn(Rh @ (b - a), d - c) @ Rh, wide)
            # Legs
            leg = lambda q, x=x: self.leg_point(q, x)
            A = [J("upperleg01" + side), J("lowerleg01" + side), J("foot" + side)]
            ankle = (A[2][1] - v[skin, 1].min()) * s + self.sole
            knee = leg(np.array([0, -self.thigh, 0]))
            dn = leg(np.array([0, -1., 0])) - leg(np.zeros(3))
            foot = knee + dn * (knee[1] - ankle) / -dn[1]
            R1, R2 = turn(A[1] - A[0], dn), turn(A[2] - A[1], dn)
            maps["upperleg01" + side] = maps["upperleg02" + side] = limb(A[0], A[1], th, knee, R1, gl)
            maps["lowerleg01" + side] = maps["lowerleg02" + side] = limb(A[1], A[2], knee, foot, R2, gl)
            fd = J("foot" + side, 1) - A[2]
            yaw = np.arctan2(fd[0], -fd[2]) - x * .13
            Ry = about(np.array([0, 1., 0]), yaw)
            fm = lambda p, a=A[2], c=foot, R=Ry: (p - a) * s @ R.T + c
            for b in NAMES["bones"]:
                if b.endswith(side) and (b.startswith("toe") or b.startswith("foot")):
                    maps[b] = fm
            setattr(self, "foot" + side[1], foot)
        out, total = np.zeros_like(v), np.zeros(len(v))
        for k, b in enumerate(NAMES["bones"]):
            m = DATA["w_bone"] == k
            i, w = DATA["w_vert"][m].astype(int), DATA["w_value"][m].astype(float)
            np.add.at(out, i, maps[b](v[i]) * w[:, None])
            np.add.at(total, i, w)
        return np.where(total[:, None] > 1e-6, out / np.maximum(total, 1e-9)[:, None], v * s)


SKIN_VERTS = np.unique(DATA["faces"][SKIN])
EDGES = geo.edges(DATA["faces"][SKIN])


def _features():
    """1 around eyes, nose, mouth and ears, 0 on the rest of the face."""
    out = np.zeros(len(BASE))
    for spots, r in (([4854, 6768, 6757, 41], .30), ([5054, 318, 343], .26), ([426, 474, 455, 496], .28), ([5768, 5413], .30)):
        for i in spots:
            for side in (1, -1):
                d = np.linalg.norm(BASE - BASE[i] * (side, 1, 1), axis=1)
                out = np.maximum(out, np.clip((r - d) / (r * .55), 0, 1))
    out[~np.isin(np.arange(len(BASE)), SKIN_VERTS)] = 1
    return out


FEATURES = _features()
