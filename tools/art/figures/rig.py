"""Bones of the game and which one moves what."""
import numpy as np

from . import geo, human

HAND_BONES = ["hand", "index_a", "index_b", "grip_a", "grip_b", "thumb"]
BONES = ["hips", "spine", "head", "arm_l", "forearm_l", "thigh_l", "shin_l", "arm_r", "forearm_r", "thigh_r", "shin_r"] + [b + s for s in ("_l", "_r") for b in HAND_BONES]
B = {b: i for i, b in enumerate(BONES)}


def share(bone):
    """Bone of the base mesh -> [(bone of the game, share)]"""
    side = {".L": "_l", ".R": "_r"}.get(bone[-2:], "")
    n = bone[:-2] if side else bone
    if n.startswith(("root", "pelvis", "spine", "breast")):
        return [("torso", 1)]
    for start, to in (("upperleg", "thigh"), ("lowerleg", "shin"), ("foot", "shin"), ("toe", "shin"), ("upperarm", "arm"), ("lowerarm", "forearm"), ("wrist", "hand"), ("metacarpal", "hand"),
                      ("finger1", "thumb"), ("finger2-1", "index_a"), ("finger2", "index_b")):
        if n.startswith(start):
            return [(to + side, 1)]
    if n.startswith("finger"):
        return [(("grip_a" if n.endswith("-1") else "grip_b") + side, 1)]
    return {"clavicle": [("spine", .85), ("arm" + side, .15)], "shoulder01": [("spine", .55), ("arm" + side, .45)], "neck01": [("spine", 1)], "neck02": [("spine", .6), ("head", .4)], "neck03": [("spine", .2), ("head", .8)]}.get(n, [("head", 1)])


def body_weights(h):
    """(vertices, bones) for the whole base mesh in its pose."""
    d, w = human.DATA, np.zeros((len(human.BASE), len(BONES)))
    lift = geo.step(h.verts[:, 1], h.hip - .01, h.hip + .2)
    for k, b in enumerate(human.NAMES["bones"]):
        m = d["w_bone"] == k
        i, x = d["w_vert"][m].astype(int), d["w_value"][m].astype(float)
        for to, s in share(b):
            if to == "torso":
                np.add.at(w[:, B["hips"]], i, x * (1 - lift[i]))
                np.add.at(w[:, B["spine"]], i, x * lift[i])
            else:
                np.add.at(w[:, B[to]], i, x * s)
    return w / np.maximum(w.sum(1, keepdims=True), 1e-9)


class Skin:
    """Weights for anything near the body."""

    def __init__(self, h):
        from scipy.spatial import cKDTree
        self.ids = human.SKIN_VERTS
        self.w = body_weights(h)
        self.tree = cKDTree(h.verts[self.ids])

    def at(self, p, k=12, blur=.012, without=()):
        d, i = self.tree.query(p, k=k)
        s = 1 / (d ** 2 + blur ** 2)
        w = (self.w[self.ids[i]] * s[:, :, None]).sum(1)
        for b in without:
            w[:, B[b]] = 0
        return w / np.maximum(w.sum(1, keepdims=True), 1e-9)


def rigid(p, *shares):
    w = np.zeros((len(p), len(BONES)))
    for b, s in shares:
        w[:, B[b]] += s
    return w


def top4(w):
    order = np.argsort(-w, 1)[:, :4]
    t = np.take_along_axis(w, order, 1)
    return order.astype(np.int32), (t / t.sum(1, keepdims=True)).astype(np.float32)
