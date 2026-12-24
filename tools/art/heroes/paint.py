"""Layers of a sculpt and the paint on them. A layer is a distance plus how its surface looks: a colour
(or a function that paints every point), roughness, metal and the bone it is fixed to."""
import numpy as np

from sdf import *

_rng = np.random.default_rng(7)
_TABLE = _rng.random((32, 32, 32), f32)


def noise(p, scale=1.0, seed=0):
    """Smooth 3D value noise, 0..1. `scale` = cells per metre (one number or three)."""
    q = p * np.asarray(scale, f32) + f32(seed * 13.37 + 100.0)
    i = np.floor(q).astype(np.int32)
    t = q - i
    t = t * t * (3 - 2 * t)
    a, b = i & 31, (i + 1) & 31
    x, y, z = t[:, 0], t[:, 1], t[:, 2]
    T = _TABLE
    c00 = T[a[:, 0], a[:, 1], a[:, 2]] * (1 - x) + T[b[:, 0], a[:, 1], a[:, 2]] * x
    c10 = T[a[:, 0], b[:, 1], a[:, 2]] * (1 - x) + T[b[:, 0], b[:, 1], a[:, 2]] * x
    c01 = T[a[:, 0], a[:, 1], b[:, 2]] * (1 - x) + T[b[:, 0], a[:, 1], b[:, 2]] * x
    c11 = T[a[:, 0], b[:, 1], b[:, 2]] * (1 - x) + T[b[:, 0], b[:, 1], b[:, 2]] * x
    return (c00 * (1 - y) + c10 * y) * (1 - z) + (c01 * (1 - y) + c11 * y) * z


def fbm(p, scale=1.0, seed=0, octaves=3):
    total, amp, norm = 0.0, 1.0, 0.0
    for o in range(octaves):
        total = total + noise(p, np.asarray(scale, f32) * 2.03 ** o, seed + o) * amp
        norm += amp
        amp *= 0.5
    return total / norm


def rgb(code):
    """'#a1b2c3' -> colour as painted (sRGB)."""
    return v(*(int(code[i:i + 2], 16) / 255 for i in (1, 3, 5)))


def mix(a, b, t):
    t = np.asarray(t, f32)
    return a + (b - a) * (t[:, None] if t.ndim == 1 and (np.ndim(a) == 2 or np.ndim(b) == 2 or np.ndim(a) == 1) else t)


def ramp(x, a, b):
    t = np.clip((x - a) / (b - a), 0, 1)
    return t * t * (3 - 2 * t)


class Layer:
    """`art` says which drawing of the character sheet covers it: "face", "cloth" or none."""
    __slots__ = ("d", "color", "rough", "metal", "bind", "name", "art")

    def __init__(self, d, color, rough=0.8, metal=0.0, bind=None, name="", art=None):
        self.d, self.color, self.rough, self.metal, self.bind, self.name, self.art = d, color, rough, metal, bind, name, art


class Look:
    """Everything a paint function may want to know about the points it colours."""

    def __init__(self, hero, p, n, ao=None):
        self.hero, self.p, self.n, self.ao = hero, p, n, ao
        self._memo = {}

    def __getattr__(self, key):
        memo = self.__dict__["_memo"]
        if key not in memo:
            memo[key] = getattr(self.hero, "at_" + key)(self.p)
        return memo[key]

    def pick(self, keep):
        return Look(self.hero, self.p[keep], self.n[keep], None if self.ao is None else self.ao[keep])


def paint(layers, look):
    """Colour, roughness and metal at every point of `look`. The nearest layer wins."""
    owner = np.argmin(np.stack([l.d for l in layers]), 0)
    n = len(owner)
    color, rough, metal = np.zeros((n, 3), f32), np.zeros(n, f32), np.zeros(n, f32)
    for i in np.unique(owner):
        keep = owner == i
        l = layers[i]
        sub = look.pick(keep)
        c = l.color(sub) if callable(l.color) else np.broadcast_to(l.color, (keep.sum(), 3))
        r, m = l.rough, l.metal
        if isinstance(c, tuple):                # painters may also set roughness and metal
            c, r, m = c
        color[keep], rough[keep], metal[keep] = np.clip(c, 0, 1), r, m
    art = getattr(look.hero, "art", None)
    if art:
        color = art.over(layers, owner, look, color)
    return color, rough, metal, owner
