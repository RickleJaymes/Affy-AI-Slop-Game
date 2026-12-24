"""The drawings of the character sheets, laid onto the sculpts. Every point of a sculpt finds its place in the
picture through landmarks: eyes on eyes, belt on belt, knee on knee."""
import pathlib
from functools import lru_cache

import numpy as np
from PIL import Image, ImageDraw
from scipy.ndimage import binary_opening, distance_transform_edt, gaussian_filter1d, label, map_coordinates, spline_filter

from sdf import *

from .face import EYE
from .paint import mix, ramp, rgb
from .marks import FACES, FIGURES, KEYS, OUTLINES

HERE = pathlib.Path(__file__).resolve().parent / "sheets"


@lru_cache(None)
def picture(name):
    """Colours 0..1, ready for smooth sampling."""
    a = np.asarray(Image.open(HERE / f"{name}.webp").convert("RGB"), f32) / 255
    return [spline_filter(a[..., k], 2, output=f32) for k in range(3)]


def sample(name, uv):
    at = np.stack([uv[:, 1] - .5, uv[:, 0] - .5])
    return np.clip(np.stack([map_coordinates(c, at, order=2, prefilter=False, mode="nearest") for c in picture(name)], 1), 0, 1).astype(f32)


@lru_cache(None)
def skin_mask(name):
    """1 on the drawn face, fading to 0 at its outline."""
    im = Image.new("L", Image.open(HERE / f"{name}.webp").size)
    ImageDraw.Draw(im).polygon(OUTLINES[name], fill=1)
    return ramp(distance_transform_edt(np.asarray(im)), 1, 14).astype(f32)


@lru_cache(None)
def figure_mask(name):
    """1 on the drawn figures, 0 on the paper around them."""
    a = np.asarray(Image.open(HERE / f"{name}.webp").convert("RGB"), f32) / 255
    paper = np.median(a[40:-10, 2:9].reshape(-1, 3), 0)
    near = np.abs(a - paper).max(2) < (.05 if paper.min() > .97 else .13 if name == "affy" else .07)
    if name in ("moist", "rick"):                      # white clothes: only paper that reaches the edge of the sheet
        spots, _ = label(near)
        rim = np.unique(np.concatenate([spots[0], spots[-1], spots[:, 0], spots[:, -1]]))
        near = np.isin(spots, rim[rim > 0])
    else:
        near = binary_opening(near, iterations=2)
    return ramp(distance_transform_edt(~near), 2.5, 6).astype(f32)


# ---------------------------------------------------------------- faces

def landmarks(s):
    """The same features on the sculpt, in head space."""
    e, ez = s.eye, -.0785
    half = .0152 * (.5 + .5 * e)
    x0, y0 = EYE
    ml = float(s.mouth_line(np.array([s.mouth * .0245]))[0])
    seam = float(s.mouth_line(np.array([0.0]))[0])
    brow = lambda t: (.0095 + .0405 * t, .1462 + s.brow_y + s.brow_in * (1 - t) ** 2 + s.brow_out * t ** 2 + .0030 * t + .0030 * np.sin(min(t * 1.1, 1) * np.pi) - .0040 * t ** 4)
    side = dict(out=(x0 + half, y0 + s.tilt * half, None), top=(x0, y0 + s.open_up, None), low=(x0, y0 - s.open_low, None),
                wing=(.0182 * s.nose, .0965 - s.nose_len, None), mouth=(.0245 * s.mouth, ml, None), jaw=(.0555 * s.jaw, .043, -.012), lobe=(.0785, .0935, .008), ear=(.083, .152, .02))
    side["in"] = (x0 - half, y0 - s.tilt * half, None)
    for n, t in (("b_in", .06), ("b_mid", .52), ("b_out", 1.0)):
        side[n] = (*brow(t), None)
    mid = dict(tip=(0, .1015 - s.nose_len, None), base=(0, .0885 - s.nose_len, None), seam=(0, seam, None), lip_top=(0, seam + .0078 * s.lips, None), lip_low=(0, seam - .0102 * s.lips, None),
               chin=(0, .0125 - s.chin_len, -.066), hair=(0, .200, None))
    out = {}
    for k, q in side.items():
        for w, sign in (("r", 1), ("l", -1)):
            out["b" + w + k[1:] if k[:2] == "b_" else w + "_" + k] = (q[0] * sign, *q[1:])
    out.update(mid)
    # from the front onto the face
    ask = np.array([[a[0], a[1], -.14] for a in out.values()], f32)
    for _ in range(90):
        d = np.minimum(*s.shape(ask * v(s.wide, s.long, 1))[:2])
        ask[:, 2] += np.maximum(d, 0) * .8
    return {k: v(a[0], a[1], z if a[2] is None else a[2]) for (k, a), z in zip(out.items(), ask[:, 2])}


class Portrait:
    """The camera that drew the big portrait, plus a gentle bend that puts every feature exactly in place."""

    def __init__(self, hero):
        self.name = hero.id
        at = landmarks(hero.face)
        pairs = [(at[k], uv) for k, uv in zip(KEYS, FACES[hero.id]) if uv]
        self.q, uv = np.array([p for p, _ in pairs], np.float64), np.array([w for _, w in pairs], np.float64)
        one = np.concatenate([self.q, np.ones((len(self.q), 1))], 1)
        self.cam = np.linalg.lstsq(one, uv, rcond=None)[0]
        rest = uv - one @ self.cam
        r = np.linalg.norm(self.q[:, None] - self.q[None], axis=2)
        self.bend = np.linalg.solve(r + np.eye(len(r)) * -.0004, rest)
        a, b = self.cam[:3, 0], self.cam[:3, 1]
        eye = np.cross(a, b)
        self.eye = (eye / np.linalg.norm(eye) * (1 if eye[2] < 0 else -1)).astype(f32)
        self.off = float(np.abs(rest).mean())

    def place(self, q):
        r = np.linalg.norm(q[:, None] - self.q[None], axis=2)
        return np.concatenate([q, np.ones((len(q), 1))], 1) @ self.cam + r @ self.bend

    def lay(self, q, n):
        """Colour and how much to trust it. The side the drawing turns away from borrows from the other."""
        flip = v(-1, 1, 1)
        sure = [ramp(m @ self.eye, .12, .42) for m in (n, n * flip)]
        out, total = np.zeros((len(q), 3), f32), np.zeros(len(q), f32)
        for pt, w in ((q, sure[0]), (q * flip, sure[1])):
            uv = self.place(pt)
            w = w * map_coordinates(skin_mask(self.name), uv[:, ::-1].T - .5, order=1) * (1 - total)
            some = w > .001
            out[some] += sample(self.name, uv[some]) * w[some, None]
            total += w
        return out / np.maximum(total, 1e-6)[:, None], np.clip(total * 1.4, 0, 1)


# ---------------------------------------------------------------- clothes

def table(rows):
    """Cuts through a drawn body part -> functions from height to the left and right pixel."""
    r = sorted((a[0], *((a[2], a[1], a[3], a[1]) if len(a) == 4 else (*a[1], *a[2]))) for a in rows)
    return np.array(r, np.float64)


class Cut:
    """How wide a part of the sculpt is at every height."""
    STEP = .02

    def __init__(self, t, x, lo, hi):
        self.lo = lo
        n = int((hi - lo) / self.STEP) + 1
        b = np.clip(((t - lo) / self.STEP).astype(int), 0, n - 1)
        a, z = np.full(n, np.nan), np.full(n, np.nan)
        for i in range(n):
            k = x[b == i]
            if len(k) > 3:
                a[i], z[i] = np.percentile(k, 1), np.percentile(k, 99)
        ok = np.nonzero(~np.isnan(a))[0]
        at = np.arange(n)
        self.a, self.z = (gaussian_filter1d(np.interp(at, ok, e[ok]), 1.2, mode="nearest") for e in (a, z))

    def __call__(self, t):
        q = (t - self.lo) / self.STEP - .5
        at = np.arange(len(self.a))
        return np.interp(q, at, self.a), np.interp(q, at, self.z)


class Wardrobe:
    """Finds the place on the drawn figure for points of the clothes."""

    def __init__(self, hero):
        self.name, self.hero, self.cuts = hero.id, hero, {}
        self.rows = {side: {k: table(r) for k, r in parts.items()} for side, parts in FIGURES[hero.id].items()}
        f = lambda q: np.min(np.stack([l.d for l in hero.layers(q, "body")]), 0)
        reach = hero.sh[0] + .52
        p, _, _ = mesh(f, v(-reach, -.02, -.32), v(reach, hero.head_y + .02, .32), .0125)
        layers = hero.layers(p, "body")
        owner = np.argmin(np.stack([l.d for l in layers]), 0)
        art = np.array([l.art or "" for l in layers])[owner]
        from .cloth import Fit
        g = Fit(hero, p)
        arm = g.arm < g.chest
        for k in np.unique(art):
            if k in ("", "face"):
                continue
            body = (art == k) & (~arm | (g.y < .9))
            if k in ("top", "suit", "coat", "apron", "shirt"):
                for side, s in (("front", g.z < 0), ("back", g.z > 0)):
                    b = body & s
                    if b.sum() > 200:
                        self.cuts[k, side] = Cut(g.y[b], g.ax[b], .5, 1.7)
            if k in ("legs", "suit"):
                self.cuts[k, "leg"] = Cut(g.y[body], g.ax[body], 0, 1.1)
            b = (art == k) & arm & (g.a[:, 1] < .02)
            if b.sum() > 200:
                self.cuts[k, "arm"] = Cut(-g.a[b, 1], g.a[b, 0], -.02, .6)

    def lay(self, art, look):
        g, s = look.fit, self.hero
        n = len(look.p)
        out, total = np.zeros((n, 3), f32), np.zeros(n, f32)

        def add(side, key, t, x, span, w):
            """x runs over the picture from left to right between the two ends of `span`."""
            r = self.rows[side].get(key)
            if r is None:
                return
            w = w * ramp(t, r[0, 0] - .02, r[0, 0]) * ramp(-t, -r[-1, 0] - .03, -r[-1, 0])
            some = w > .002
            if not some.any():
                return
            t, a, z = t[some], span[0][some], span[1][some]
            k = (x[some] - a) / np.where(np.abs(z - a) < .01, .01, z - a)
            good = w[some] * ramp(-np.abs(k - .5), -.62, -.5)
            k = .05 + .9 * np.clip(np.where(k > .5, 1 - np.abs(k - 1), np.abs(k)), 0, 1)[:, None]      # inside the drawn contour; turns back at the edge
            c = np.stack([np.interp(t, r[:, 0], r[:, i]) for i in range(1, 5)], 1)
            uv = c[:, :2] * (1 - k) + c[:, 2:] * k
            good = good * map_coordinates(figure_mask(self.name), uv[:, ::-1].T - .5, order=1)
            out[some] += sample(self.name, uv) * good[:, None]
            total[some] += good

        arm = ramp(g.chest - g.arm, -.012, .012) * (g.a[:, 1] < .03) if (art, "arm") in self.cuts else np.zeros(n, f32)
        low = art == "legs" or (art == "suit") * ramp(-g.y, -1.035, -1.02)
        up = (1 - low) * (1 - arm)
        if art in ("top", "suit") and s.id != "moist":             # there the drawing shows his neck
            up = up * (1 - ramp(g.y, 1.43, 1.47) * ramp(-g.ax, -.135, -.105) * (g.z < 0))
        for side, sign in (("front", 1), ("back", -1)):
            to = lambda ang: ramp(np.cos(ang) * sign, .12, .5)               # seen well enough from this side
            left = 1 if sign > 0 else -1                                        # the person's side on the left of the picture
            if np.any(low):
                a, z = self.cuts[art, "leg"](g.y)
                a = np.where(g.y > .84, 0, a)
                for key, who in (("leg_r", 1), ("leg_l", -1)):
                    mine = low * (g.side == who) * to(np.where(g.y > .84, g.ang * .5 + g.gang * .5, g.gang))
                    ends = (z, a) if who == left else (a, z)
                    add(side, key, g.y, g.ax, ends, mine)
            if (art, "arm") in self.cuts:
                a, z = self.cuts[art, "arm"](-g.a[:, 1])
                for key, who in (("arm_r", 1), ("arm_l", -1)):
                    add(side, key, -g.a[:, 1], g.a[:, 0], (z, a) if who == left else (a, z), arm * (g.side == who) * to(g.aang))
            cut = self.cuts.get((art, side))
            if cut and art != "legs":
                a, z = cut(g.y)
                flat = np.arctan2(g.x * .62, -g.z)
                if art == "coat" and side == "front":
                    for key, who in (("coat_r", 1), ("coat_l", -1)):
                        add(side, key, g.y, g.ax, (z, a) if who == left else (a, z), up * (g.side == who) * to(flat))
                else:
                    add(side, "top" if art == "suit" else art, g.y, g.x * -left, (-z, z), up * to(flat))
        return out / np.maximum(total, 1e-6)[:, None], np.clip(total * 1.3, 0, 1)


# ---------------------------------------------------------------- everything together

class Art:
    """What the painter asks: lays the drawings over the painted colours and tunes the paint to match them."""

    def __init__(self, hero):
        self.hero, self.gain, self._portrait, self._clothes = hero, {}, None, None

    @property
    def portrait(self):
        if self._portrait is None:
            self._portrait = Portrait(self.hero)
        return self._portrait

    def lay(self, art, look):
        """Colour and trust for the points of `look`."""
        if art != "face":
            if self._clothes is None:
                self._clothes = Wardrobe(self.hero)
            return self._clothes.lay(art, look)
        h = look.head
        q = self.hero.face.warp(h)
        c, w = self.portrait.lay(q, look.n)
        return c, w * ramp(q[:, 1], -.004, .016) * ramp(-q[:, 2], -.045, -.015)

    def key(self, i, l):
        return l.name if l.name == "skin" else (l.art or "", i)

    def prime(self, hero, p, n, part):
        """Learns from a cloud of points how far the painted colours are from the drawn ones."""
        from .paint import Look, paint
        layers, look = hero.layers(p, part), Look(hero, p, n)
        hero.art = None
        color, _, _, owner = paint(layers, look)
        hero.art = self
        for i, l in enumerate(layers):
            k = owner == i
            if l.art and k.sum() > 60:
                c, w = self.lay(l.art, look.pick(k))
                if (w > .8).sum() > 40:
                    a, b = np.median(c[w > .8], 0), np.median(color[k][w > .8], 0)
                    self.gain[self.key(i, l)] = np.clip(a / np.maximum(b, .02), .3, 2.2 if l.art != "face" or l.name == "skin" else 1.0).astype(f32)

    def over(self, layers, owner, look, color):
        color = color.copy()
        for i in np.unique(owner):
            l, k = layers[i], owner == i
            g = self.gain.get(self.key(i, l))
            if g is not None and l.name != "eye":
                color[k] = np.clip(color[k] * g, 0, 1)
            if l.art:
                c, w = self.lay(l.art, look.pick(k))
                color[k] = mix(color[k], c, w)
        return color
