"""How surfaces look. A painter gets a Look (what is known about each texture pixel) and returns colour, roughness, metal and height (metres)."""
import numpy as np

from heroes.paint import fbm, mix, noise, rgb

from .geo import step


class Look:
    """p position, n normal, rest where the cloth was before it fell, a arm space, arm 0..1, uv, edge metres to the rim,
    fine / wide how much a point sticks out (+) or lies in a fold (-), ao."""

    def __init__(self, **o):
        self.__dict__.update(o)

    def __len__(self):
        return len(self.p)


def dashes(along, across, at, length=.0042, gap=.0022, width=.0006):
    """Stitches: 1 on the thread."""
    return (np.abs(across - at) < width) * (np.mod(along, length + gap) < length)


def cel(x, a, b, soft=.35):
    """Two-step shading as in the drawings: a soft ramp with a sharper edge in the middle."""
    t = np.clip((x - a) / (b - a), 0, 1)
    return t * soft + (1 - soft) * step(t, .42, .58)


def drawn(L, col, shade=.55, tint=(.60, .62, .72), ink=.75, light=.10, sketch=0.0, line=.0019, folds=1.4, seed=0, deep=.0035):
    """Colour with the drawings' own light: grey patches in the folds, ink in the creases and along edges."""
    col = np.broadcast_to(np.asarray(col, np.float32), (len(L), 3)).astype(np.float32)
    wob = (fbm(L.p, 60, seed) - .5) * .9
    down = -L.n[:, 1] * .55 - .12                                   # what looks down is darker
    calm = step(L.edge, .004, .045)                                    # at an open rim the surroundings say nothing about folds
    lie = -L.wide / deep * folds * calm
    s = cel(lie + down + wob * .5, .05, 1.15)
    col = mix(col, col * np.asarray(tint, np.float32), s * shade)
    col = mix(col, 1 - (1 - col) * .8, np.clip(L.wide / deep * folds * calm - .25 + wob * .3, 0, 1) * light * 2)
    if sketch:
        # folds as the drawings show them: bundles of long slanting wedges with an inked edge
        # (only one direction may be busy, or the strokes turn into scribbles on anything round)
        on = L.arm > .5
        q = np.where(on[:, None], L.a, L.rest).astype(np.float32)
        lean = np.where(L.p[:, 0] > 0, 1.0, -1.0)
        body = np.stack([(q[:, 0] + q[:, 1] * lean * .55) * 34, q[:, 1] * 6.0, q[:, 2] * 7], 1)
        arm = np.stack([(q[:, 1] + q[:, 0] * lean * .7 + q[:, 2] * .45) * 30, q[:, 0] * 7, q[:, 2] * 7], 1)
        k = fbm(np.where(on[:, None], arm, body).astype(np.float32), 1.0, seed + 11, 1)
        where = step(fbm(q, 7.5, seed + 12, 2), .46, .62)
        g = step(k, .60, .625) * (1 - .55 * step(k, .64, .84)) * where
        col = mix(col, col * np.asarray(tint, np.float32), g * sketch)
    crease = step(-L.fine / .0011 * folds + wob * .4, .75, 1.35)
    dark = col * .16
    col = mix(col, dark, crease * ink)
    if line:
        width = line * (.75 + noise(L.p, 90, seed + 3) * .7)
        col = mix(col, dark, (1 - step(L.edge, width * .7, width * 1.3)) * ink)
    ao = np.clip((.62 - L.ao) / .5, 0, 1)
    return mix(col, col * .42, ao * .6)


def hatch(L, col, amount=.3, scale=420, way=(1, 1, 0), seed=0, where=1.0):
    """Fine pen strokes."""
    w = np.asarray(way, np.float32) / np.linalg.norm(way)
    x = L.p @ w * scale + noise(L.p, 40, seed) * 5
    line = step(np.sin(x) + (noise(L.p, 130, seed + 1) - .5) * 1.6, .55, .95)
    return mix(col, col * .45, line * amount * where)


def cloth(color, rough=.85, weave=1500, bump=.00012, stitch=None, stitch_at=.0065, thread=None, dirt=None, seams=(), pattern=None, **o):
    """Woven fabric. seams: functions(L) -> distance in metres; drawn as ink lines with a little dent. pattern(L, col) -> col."""
    color = rgb(color) if isinstance(color, str) else color

    def paint(L):
        col = np.broadcast_to(color, (len(L), 3)).astype(np.float32)
        col = col * (.965 + .07 * fbm(L.rest, 35, 2))[:, None]
        if pattern:
            col = pattern(L, col)
        col = drawn(L, col, **o)
        h = (np.sin(L.rest[:, 0] * weave) * np.sin(L.rest[:, 1] * weave)) * bump
        for s in seams:
            s, much = s if isinstance(s, tuple) else (s, 1.0)
            d = np.abs(s(L))
            w = .0010 * (.7 + noise(L.p, 120, 9) * .7)
            col = mix(col, col * .25, (1 - step(d, w * .6, w * 1.5)) * .75 * much)
            h = h - np.exp(-(d / .0018) ** 2) * .0011 * much
            if stitch:
                th = dashes(L.rest[:, 1] + L.rest[:, 0] * .6, d, .0042)
                col = mix(col, rgb(thread or stitch), th * .7)
        if stitch:
            th = dashes(L.p[:, 1] + L.p[:, 0] * .7 + L.p[:, 2] * .4, L.edge, stitch_at)
            col = mix(col, rgb(stitch), th * .8)
            h = h + th * .0003
        r = np.full(len(L), rough)
        if dirt:
            col, r = dirt(L, col, r)
        return col, r, 0.0, h
    return paint


def leather(color, rough=.5, wear=.25, stitch=None, **o):
    color = rgb(color)

    def paint(L):
        grain = fbm(L.p, 420, 4, 2)
        col = drawn(L, color * (.86 + .28 * grain)[:, None], **{"shade": .5, "ink": .8, **o})
        worn = step(L.fine / .0008 + (fbm(L.p, 90, 6) - .5) * 1.4, .35, 1.1)
        col = mix(col, 1 - (1 - col) * .72, worn * wear)
        h = (grain - .5) * .0003
        if stitch:
            th = dashes(L.p[:, 1] + L.p[:, 0] * .7 + L.p[:, 2] * .4, L.edge, .0035)
            col = mix(col, rgb(stitch), th * .8)
        return col, np.clip(rough + (grain - .5) * .25 - worn * .08, .1, 1), 0.0, h
    return paint


def metal(color="#d9a441", rough=.3, scratches=.3):
    color = rgb(color)

    def paint(L):
        col = drawn(L, color, shade=.45, tint=(.55, .42, .30), ink=.7, light=.25, line=0, deep=.0012)
        up = step(L.n[:, 1], .1, .75)
        col = mix(col, 1 - (1 - col) * .45, up * .5)
        s = fbm(L.p, (900, 90, 400), 8, 2)
        return mix(col, col * .7, step(s, .6, .75) * scratches), rough + s * .15, .55, 0.0
    return paint


def plain(color, rough=.6, met=0.0, **o):
    color = rgb(color)
    return lambda L: (drawn(L, color, **o), rough, met, 0.0)


# ---------------------------------------------------------------- dirt

def blot(L, scale, seed, amount):
    """Irregular stains: 1 inside. amount 0..1 = how much of the surface."""
    q = fbm(L.rest, scale, seed, 4) + (fbm(L.rest, scale * 5, seed + 5, 2) - .5) * .28
    return step(q, .72 - amount * .32, .755 - amount * .32)


def speckle(L, scale, seed, amount):
    return step(noise(L.rest, scale, seed), 1 - amount, 1 - amount * .6)
