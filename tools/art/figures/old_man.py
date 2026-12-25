"""This Old Man: no drawing to go by. Bald crown, white beard, round glasses, a cardigan his wife knitted."""
import numpy as np

from heroes.paint import fbm, mix, noise, rgb

from . import geo, hair, shapes
from .bd import ribs
from .dresser import hairline
from .geo import step
from .paint import blot, cloth, leather, metal, plain
from .rick import belt, collar_leaf, open_collar
from .shapes import FRONT, UP, Part, Surface, curve, join, laid, lathe, patch, tube, unit
from .shoes import Shoe, polish, rubber


def head(D):
    h = D.h
    k = h.head_size
    D.flesh(None, "#cf9d80", "#6f8a94", warm="#b0584a", brow="#d8d2c8", hairs=.5, freckles=.5, old=1.0, sock=("#4a443c", .17), eye=dict(white="#c9bdae", wide=.52))
    rng = np.random.default_rng(21)
    # a wreath of white hair around the bald crown
    low = hairline([(-.115, .30), (-.030, .30), (-.022, .108), (.0, .10), (.02, .090), (.05, .050), (.09, .035)])
    wreath = lambda q: np.minimum(low(q), np.interp(q[:, 2], [-.03, .02, .06, .11], [.168, .176, .178, .170]) - q[:, 1])
    p, n, q = hair.scalp(h, wreath, 520, seed=2)
    L = hair.Locks()
    for i in range(len(p)):
        lean = np.array([np.sign(q[i, 0]) * .5, -1.0, .75]) + rng.normal(0, .32, 3)
        L.add(*hair.coil(p[i] - n[i] * .002, n[i], rng.uniform(.020, .036), lean * 2.2, rng.uniform(.0020, .0045), rng.uniform(.6, 1.2), rng.uniform(.0024, .0034), rng, steps=22, round_=True, droop=.3))
    base = hair.head_shape(h, lambda q: wreath(q) - .004, lambda q: .009 + 0 * q[:, 1])
    D.add(hair.melt("hair", L, h, "#dcd6ca", tip="#f3eee4", tris=5200, voxel=.0027, base=base, gloss=.35, strands=7, shade=.22, line_ink=.35))
    # brows
    brow = lambda q: np.minimum(np.minimum(np.abs(q[:, 0]) - .012, .056 - np.abs(q[:, 0])), .0065 - np.abs(q[:, 1] - .1475 + .10 * (np.abs(q[:, 0]) - .034).clip(0))) - 9 * (q[:, 2] > -.05)
    p, n, q = hair.scalp(h, brow, 420, seed=3)
    L = hair.Locks()
    for i in range(len(p)):
        s = np.sign(q[i, 0])
        lean = np.array([s * 1.3, .35 - 9 * (abs(q[i, 0]) - .03) * .6, -.5]) + rng.normal(0, .3, 3)
        L.add(*hair.coil(p[i] - n[i] * .001, n[i], rng.uniform(.010, .017), lean * 2.5, .0008, .5, rng.uniform(.0015, .0021), rng, steps=14, taper=.4))
    D.add(hair.melt("brows", L, h, "#d2ccc0", tip="#f0ece3", tris=1100, voxel=.0014, gloss=.3, strands=3, shade=0, density=1.9, line_ink=.4, base=hair.head_shape(h, brow, lambda q: .0022 + 0 * q[:, 1])))
    # beard: from the ears down to the chest, moustache over the mouth
    cheek = lambda z: np.interp(z, [-.115, -.095, -.085, -.07, -.05, -.03, -.012, .004], [.042, .046, .058, .062, .072, .090, .115, .125])

    def area(q):
        x, yy, z = np.abs(q[:, 0]), q[:, 1], q[:, 2]
        side = np.minimum(cheek(z) - yy, np.minimum(yy + .030 - .55 * (z + .05).clip(0), .008 - z))
        lips = np.hypot(x / .026, (yy - .0585) / .0105) - 1
        lip = np.minimum(np.minimum(np.minimum(.084 - .35 * x - yy, yy - .066 + .4 * x), .040 - x), -.05 - z)
        return np.maximum(np.minimum(side, lips * .012), lip)
    p, n, q = hair.scalp(h, area, 820, seed=5)
    L = hair.Locks()
    for i in range(len(p)):
        x, yy, z = q[i]
        lip = yy > .062 and abs(x) < .042 and z < -.06
        front = step(-q[i:i + 1, 2], .02, .085)[0]
        chin = step(-q[i:i + 1, 1], -.045, .0)[0]
        long = .020 if lip else .016 + (.050 + .055 * chin) * front
        lean = np.array([np.sign(x) * 1.2 - x * 4, -1.3, -.25]) if lip else np.array([-x * (3.0 * front), -1.9, -.35 * front])
        lean = lean * 2.0 + rng.normal(0, .30, 3)
        L.add(*hair.coil(p[i] - n[i] * .001, n[i], long * rng.uniform(.8, 1.15), lean, rng.uniform(.0014, .0042), rng.uniform(.8, 1.5), rng.uniform(.0022, .0034), rng, steps=26, taper=.35, droop=.35))
    base = hair.head_shape(h, area, lambda q: .005 + .016 * step(-q[:, 1], -.05, -.0) * step(-q[:, 2], .02, .07))
    D.add(hair.melt("beard", L, h, "#d6d0c4", tip="#f3eee4", tris=7000, voxel=.0024, base=base, gloss=.35, strands=6, shade=.20, line_ink=.38, density=1.5))
    spectacles(D, "#4a3a28", .0021)


def spectacles(D, color, wire, size=(.0235, .0225), apart=.0345, low=.002, bow=.006, pads=False):
    """Round glasses that rest on the nose and the ears. wire: thickness, size: half width and height of a lens, bow: rise of the bridge."""
    h, k = D.h, D.h.head_size
    e = [h.verts[np.unique(human_eye(s))].mean(0) for s in (1, -1)]
    nose = h.verts[np.abs(h.verts[:, 0]) < .004]
    bridge = nose[np.argmin(np.where(np.abs(nose[:, 1] - e[0][1] - .000) < .004, nose[:, 2], 9))]
    zf = min(e[0][2] - .030, bridge[2] - .004)
    parts, t = [], np.linspace(0, 2 * np.pi, 33)
    inner = apart * k - size[0]
    for s, c in zip((1, -1), e):
        c = np.array([s * apart * k, c[1] - low, zf])
        ring = c + np.stack([np.cos(t) * size[0], np.sin(t) * size[1], .004 * np.cos(t) * s], 1)
        parts.append(Part("g", *tube(ring, wire, 7, caps=False)[:2]))
        ear = np.array([s * .083 * k, h.head_y + .140 * k, .008])
        parts.append(Part("g", *tube(curve([c + (s * size[0], .004, .004), (s * .074 * k, c[1] + .008, zf + .030), (s * .083 * k, h.head_y + .142 * k, -.02), ear, ear + (s * .001, -.016, .016)], 24), wire * .86, 6)[:2]))
        if pads:
            parts.append(Part("g", *tube(curve([(s * (inner + .001), c[1] - .004, zf + .001), (s * (inner - .002), c[1] - .007, zf + .006), (s * (inner - .0015), c[1] - .012, zf + .008)], 7), wire * 1.1, 6)[:2]))
    parts.append(Part("g", *tube(curve([(inner, e[0][1] + .002, zf + .002), (0, e[0][1] + bow, zf - .002), (-inner, e[0][1] + .002, zf + .002)], 9), wire * .95, 7)[:2]))
    D.add(join("glasses", parts, paint=metal(color, rough=.3), tris=900, density=1.5, skin=(("head", 1.0),)))


def human_eye(side):
    from . import human
    return human.DATA["faces"][human.GROUP == ("helper-r-eye" if side > 0 else "helper-l-eye")]


def dress(D):
    h, y = D.h, D.y
    head(D)

    def tweed(L, col):
        a = np.sin(L.rest[:, 0] * 900 + np.sign(np.sin(L.rest[:, 1] * 420)) * L.rest[:, 1] * 900)
        return mix(col, col * 1.35, step(a, .1, .6) * .35)
    look = dict(rough=.9, shade=.5, tint=(.56, .52, .52), ink=.85, light=.14, sketch=.45, deep=.0045)
    s = Shoe(h, length=.300, width=1.05, sole=.024, heel=.012, top=.090, throat=(.039, .060), toe=.066)
    cap = lambda th, u, L: np.where(np.abs(th) < 1.0, -L.rest[:, 2] - .135, 9)
    dirt = lambda L, col, r: (mix(col, rgb("#8a7a64"), step(fbm(L.p, 40, 5) + (.05 - L.p[:, 1]) * 2, .50, .64) * .5), r)
    D.add(s.upper(polish("#4a2f20", (cap,), rough=.45, shine=.25, dirt=dirt), 700), sides=2)
    D.add(s.bottom(rubber("#231a14", tread=False, dirt=dirt), tris=210), sides=2)
    D.add(s.lace(plain("#2a1c12", .8), count=4, start=.58, end=.95, half=.017, r=.002, tris=300), sides=2)
    D.shoes = [(p.v, p.f) for p in D.parts if p.name in ("shoe", "sole")]
    D.solid += D.shoes
    crease = lambda L: np.where(L.rest[:, 1] < .9, np.abs(L.rest[:, 0]) - h.th[0] - (h.th[1] - L.rest[:, 1]) * np.tan(.05), 9)
    trousers = D.add(D.trousers(cloth("#5a5247", pattern=tweed, seams=((crease, .5),), **look), waist=1.085, hem=.070, rise=.014, ease=(.012, .027, .022), stiff=9, bend=1.0, grow=.08, tris=4000, wrinkle=.006))
    line = D.neckline(y(1.505), y(1.556), .003)
    low = D.below(line)
    vee = lambda q: np.interp(q, [1.46, 1.49, 1.53], [.0, .010, .030])
    neck = lambda q: np.where((q[:, 2] < 0) & (q[:, 1] > y(1.46)), np.minimum(np.abs(q[:, 0]) - vee(q[:, 1] - h.hip + .95), low(q)), low(q))

    def check(L, col):
        a = np.abs(np.mod(L.rest[:, 0], .030) - .015) < .0013
        b = np.abs(np.mod(L.rest[:, 1], .030) - .015) < .0013
        return mix(col, rgb("#6d7f8c"), np.maximum(a, b) * .7)
    shirtc = cloth("#c2bca9", pattern=check, rough=.85, shade=.45, tint=(.70, .69, .72), sketch=.3)
    shirt = D.add(D.top("shirt", shirtc, lambda q: np.interp(q, [1.08, 1.14], [.004, .0085]), y(1.075), .12, neck, tuck=y(1.078), hang=0, frames=18, grow=.04, bend=.3, stiff=8, tris=1700, wrinkle=.003))
    sh = laid(shirt)
    D.add(patch("placket", sh, [(-.015, .06), (.015, .06), (.015, .445), (-.015, .445)], (0, y(1.02), 0), FRONT, UP, lift=.001, thick=.0025, step=.007, back=.25, paint=shirtc, tris=110, smooth=2))
    for yy in (1.13, 1.20, 1.27, 1.34, 1.41):
        c, n, hit = sh.cast(np.array([[0, y(yy), -.5]]), (0, 0, 1), .7)
        D.add(Part("button", *lathe([(0, .0022), (.0045, .0026), (.0055, .0015), (.0055, -.002)], c[0] + n[0] * .0035, n[0], 10), paint=plain("#e6e0d0", .3), tris=24, density=1.4))
    belt(D, Surface((trousers.v, trousers.f), (shirt.v, shirt.f)), 1.066, leather("#3b2417", rough=.45, wear=.3), metal("#b89a5a"), loops=None)
    D.solid = D.thicker([(.70, .022), (.95, .018), (1.05, .017), (1.13, .010), (1.6, .010)])
    # cardigan: open, knitted, patched at the elbows
    wool = dict(rough=.95, shade=.5, tint=(.55, .48, .48), ink=.85, light=.16, sketch=.4, deep=.005)

    def cables(L, col):
        x = np.where(L.arm > .5, L.a[:, 2], L.rest[:, 0])
        w = np.where(L.arm > .5, L.a[:, 1], L.rest[:, 1])
        u = np.mod(x + .5, .052) - .026
        tw = .0055 * np.sin(w * 190)
        rope = np.minimum(np.abs(u - tw), np.abs(u + tw))
        col = mix(col, col * .55, (1 - step(np.abs(rope - .0035), .0004, .0016)) * .6)
        col = mix(col, col * .62, (1 - step(np.abs(np.abs(u) - .014), .0004, .0014)) * .6)
        st = np.sin(x * 1500 + np.abs(np.mod(w * 260, 2) - 1) * 3)
        return mix(col, col * .8, step(st, .2, .9) * .5)
    knit = cloth("#7a4030", pattern=cables, **wool)
    edge = lambda q: np.interp(q, [.8, .95, 1.1, 1.25, 1.36, 1.5, 1.6], [.105, .098, .088, .080, .074, .066, .064])
    nk = D.neckline(y(1.50), y(1.552))
    card = D.add(D.top("cardigan", knit, .020, y(.90), -h.wrist - .02, D.below(nk, .010), opening=edge, hang=.012, sleeve_ease=.008, bend=1.8, stiff=9, mass=.4, tris=5200, frames=26, grow=.07, wrinkle=.006, pad=.004))
    on = laid(card)
    body = Surface((card.v, card.f))
    rib = ribs("#6b3628", **{**wool, "sketch": 0})
    # ribbed bands: front edges in one with the neck, hem, wrists
    fronts = []
    for s_ in (1, -1):                                          # each side falls in its own way
        lap = np.array([(s_ * (edge(q) + .017), y(q), -.3) for q in np.linspace(.915, 1.47, 12)])
        c, n, hit = on.cast(lap, (0, 0, 1), .6)
        c = c[hit]
        for _ in range(4):
            c[1:-1] = c[1:-1] * .5 + (c[:-2] + c[2:]) * .25
        fronts.append(c)
    base, way = D.base_line(nk, gap=.066, out=.026)
    top, _, ok = body.cast(base + way * .02 + (0, .08, 0), (0, -1, 0), .2)
    ring = np.concatenate([fronts[0], np.where(ok[:, None], top, base)[2:-2], fronts[1][::-1]])
    band = shapes.strap("band", body, ring, .030, n=150, thick=.005, lift=.003, paint=rib, tris=620)
    band.uv = band.uv[:, ::-1].copy()
    D.add(band)
    D.add(D.roll(Surface((card.v, card.f)), -h.wrist - .032, rib, width=.045, thick=.004, folds=1, name="wristband", tris=260), sides=2)
    for yy in (1.02, 1.13, 1.24):
        q, m, ok = Surface((band.v, band.f)).cast(np.array([[edge(yy) + .010, y(yy), -.6]]), (0, 0, 1), .8)
        if ok[0]:
            D.add(Part("button", *lathe([(0, .0040), (.0070, .0038), (.0105, .0045), (.0115, .0022), (.0115, -.002)], q[0], m[0], 14), paint=plain("#3a2417", .35), tris=40, density=1.5))
    D.add(*D.pouch(on, .165, 1.00, (.105, .115), .004, knit, out=(.55, 0, -.83), tris=90, round_=.0015), *D.pouch(on, -.165, 1.00, (.105, .115), .004, knit, out=(-.55, 0, -.83), tris=90, round_=.0015))
    p0 = h.arm_point(np.array([[0, -h.upper - .01, 0.]]))[0]
    d = lambda q: unit((h.arm_point(np.array([q], float)) - h.arm_point(np.zeros((1, 3))))[0])
    out, up = d([.45, 0, .9]), d([0, 1., 0])
    egg = [(np.cos(t) * .040, np.sin(t) * .058) for t in np.linspace(0, 2 * np.pi, 18, endpoint=False)]
    D.add(patch("elbow", body, egg, p0, np.cross(up, out), up, lift=.0008, thick=.003, step=.008, back=.12, paint=leather("#5b3f28", stitch="#b58f5f"), tris=70, smooth=5), sides=2)
    D.add(open_collar(D, D.body, .060, line, shirtc, leaf=.040, stand=.030, spread=.62, tilt=.0))
    lay = Surface(*[(q.v, q.f) for q in D.parts if q.name in ("cardigan", "band", "shirt", "skin")])
    D.add(collar_leaf(D, lay, [(.026, 1.502), (.044, 1.545), (.066, 1.590), (.094, 1.590), (.104, 1.545), (.082, 1.455), (.060, 1.470)], shirtc), sides=2)
