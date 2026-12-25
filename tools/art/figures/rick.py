"""Rick: white suit, pink shirt, gold, curls."""
import numpy as np

from heroes.paint import fbm, mix, noise, rgb

from . import geo, shapes
from .dresser import Dresser, hairline
from .geo import step
from .paint import cloth, drawn, leather, metal, plain
from .shapes import FRONT, UP, Part, Surface, box, collar, curve, front, join, laid, lathe, patch, strap, thicken, tube
from .shoes import SHARP, Shoe, polish, rubber

WHITE = "#d3cbb8"


def suit_seams(h, hem, trousers=False):
    def crease(L):                                        # pressed crease in front and at the back
        a = np.abs(L.rest[:, 0]) - h.th[0] - (h.th[1] - L.rest[:, 1]) * np.tan(.05)
        return np.where(L.rest[:, 1] < .92, a, 9)
    def side(L):
        return np.where(np.abs(L.rest[:, 0]) > h.th[0], L.rest[:, 2] - .012, 9)
    def fly(L):
        return np.where((L.rest[:, 2] < 0) & (L.rest[:, 1] > .86), L.rest[:, 0] - .002, 9)
    def pocket(L):
        x, y = np.abs(L.rest[:, 0]), L.rest[:, 1]
        return np.where((L.rest[:, 2] < .02) & (y > .90) & (y < 1.045), (x - .125 - (1.045 - y) * .28) * .95, 9)
    return ((crease, .45), (side, .5), (fly, .8), pocket)


def suit_jacket(D, paint, edge, lapel_paint=None, hem=.875, ease=.024, pad=.028, sleeve=None, button="#8a6a2e", lapel=1.2, buttons=None, fastens=(1.145,), **o):
    """Tailored jacket, open in front. edge(y) = half gap."""
    h = D.h
    sleeve = sleeve or -h.wrist - .012
    line = D.neckline(D.y(1.50), D.y(1.548))
    neck = D.below(line, .012)
    jacket = D.add(D.top("jacket", paint, ease, D.y(hem), sleeve, neck, opening=edge, pad=pad, hang=.014, sleeve_ease=.004, bend=3.5, stiff=12, mass=.3, tris=5600, frames=26, grow=.05, wrinkle=.006, **o))
    on = laid(jacket)
    lp = lapel_paint or paint
    y = D.y
    e = edge
    k = lapel
    ys = np.linspace(1.165, 1.505, 9)
    outer = [(e(1.505) + .012, 1.512), (e(1.48) + .036 * k, 1.482), (e(1.48) + .060 * k, 1.494), (e(1.45) + .076 * k, 1.452), (e(1.36) + .056 * k, 1.34), (e(1.25) + .024 * k, 1.23)]
    poly = [(e(q) + .001, q) for q in ys] + outer
    D.add(patch("lapel", on, front(poly), (0, h.hip - .95, 0), FRONT, UP, lift=.0045, thick=.0055, step=.007, back=.25, paint=lp, tris=170, smooth=5), sides=2)
    base, way = D.base_line(line, gap=.0755, out=.030)
    flat = Surface((jacket.v, jacket.f))
    D.add(collar("jacket collar", base, lambda s: .020 - .004 * abs(s), lambda s: .040 + .012 * abs(s) ** 3, lambda s: .30 + .55 * abs(s) ** 2, on=flat, paint=lp, tris=420, lift=.0055, thick=.003, drop=lambda s: -.25 * abs(s) ** 4))
    sides = Surface((jacket.v, jacket.f), *[(q.v, q.f) for q in D.parts if q.name == "lapel"])
    top = D.side - D.h.hip + .95
    D.add(patch("jacket collar", sides, front([(e(1.5) + .014, 1.512), (.074, 1.56), (.078, top - .004), (.112, top - .006), (.128, 1.545), (e(1.48) + .060 * k, 1.505), (e(1.48) + .034 * k, 1.490)]), (0, h.hip - .95, 0), FRONT, UP, lift=.005, thick=.0045, step=.007, back=.25, paint=lp, tris=90, smooth=4), sides=2)
    # hip pockets with flaps, chest pocket
    out = np.array([.96, 0, -.28])
    c, n, hit = Surface((jacket.rest, jacket.f)).cast(np.array([[0, y(1.03), .0]]) + out * .23, -out, .3)
    D.add(patch("pocket flap", on, [(-.068, .012), (.068, .012), (.070, -.034), (.062, -.042), (-.062, -.042), (-.070, -.034)], c[0], np.cross(UP, out), UP, lift=.002, thick=.0035, step=.007, paint=lp, tris=60, smooth=6), sides=2)
    D.add(patch("breast pocket", on, [(.105, 1.330), (.195, 1.342), (.195, 1.362), (.105, 1.350)], (0, h.hip - .95, 0), FRONT, UP, lift=.0015, thick=.003, step=.006, back=.25, paint=lp, tris=40, smooth=5))
    # buttons: front and cuffs
    gold = buttons or metal(button)
    def knob(p, n, r=.0095):
        v, f = lathe([(0, .0042), (r * .55, .0040), (r * .9, .0050), (r, .0036), (r, -.002)], p, n, 14)
        return Part("button", v, f, paint=gold, tris=40, density=1.6)
    for yy in fastens:
        c, n, hit = on.cast(np.array([[e(yy) + .020, y(yy), -.5]]), (0, 0, 1), .6)
        D.add(knob(c[0] + n[0] * .002, n[0], .0115))
    for i in range(4):
        o = h.arm_point(np.array([[.02, -sleeve + .030 + i * .017, .30]]))
        w = h.arm_point(np.array([[.02, 0, 0]])) - h.arm_point(np.array([[.02, 0, .3]]))
        w = w / np.linalg.norm(w)
        c, n, hit = on.cast(o, w[0], .5)
        if hit[0]:
            D.add(knob(c[0] + n[0] * .001, n[0], .0075), sides=2)
    return jacket, on


def open_collar(D, on, front, line, paint, leaf=.075, stand=.030, spread=.75, tris=620, lift=.006, tilt=.5, back=.045):
    base, way = D.base_line(line, gap=front, out=.007)
    return collar("shirt collar", base, lambda s: stand * (1 - .35 * abs(s) ** 3), lambda s: back + (leaf - back) * abs(s) ** 2.2, lambda s: .32 + spread * abs(s) ** 2, on=on, paint=paint, tris=tris, lift=lift,
                  drop=lambda s: tilt * abs(s) ** 5, density=1.1)


def collar_leaf(D, on, outline, paint, lift=.005, tris=110):
    """Front half of a turned-down collar, lying on whatever is there."""
    return patch("shirt collar", on, front(outline), (0, D.h.hip - .95, 0), FRONT, UP, lift=lift, thick=.004, step=.006, back=.25, paint=paint, tris=tris, smooth=5, density=1.1)


def belt(D, on, y, paint, buckle, width=.034, loops=None, tris=330, lean=0.0, size=(.052, .042)):
    h = D.h
    ang = np.linspace(0, 2 * np.pi, 40, endpoint=False)
    way = np.stack([np.sin(ang), 0 * ang, -np.cos(ang)], 1)
    o = np.stack([0 * ang, D.y(y) + lean * np.cos(ang), np.full(40, .01)], 1) + way * .45
    p, n, hit = on.cast(o, -way, .45)
    p = p[hit]
    b = strap("belt", on, p, width, closed=True, n=90, thick=.004, lift=.002, paint=paint, tris=tris)
    D.add(b)
    s = Surface((b.v, b.f))
    c, n, hit = s.cast(np.array([[0, D.y(y) + lean, -.6]]), (0, 0, 1), .7)
    w, hh = size
    c = c[0] + (0, 0, -.003)
    ring = curve([(-w / 2, -hh / 2, 0), (-w / 2, hh / 2, 0), (w / 2, hh / 2, 0), (w / 2, -hh / 2, 0)], 4)
    bars = [box(c + (sx * w / 2, 0, 0), (.007, hh + .007, .006), .002) for sx in (-1, 1)] + [box(c + (0, sy * hh / 2, 0), (w + .007, .007, .006), .002) for sy in (-1, 1)] + [box(c + (.006, 0, -.002), (w * .8, .0045, .004), .0015)]
    D.add(join("buckle", [Part("buckle", v, f, paint=buckle) for v, f in bars], paint=buckle, tris=230, density=1.6, skin=(("hips", .8), ("spine", .2))))
    if loops:
        for a in (.45, 1.25, 2.3, 3.14159, -2.3, -1.25, -.45):
            w_ = np.array([np.sin(a), 0, -np.cos(a)])
            c, n, hit = s.cast(np.array([[0, D.y(y), .01]]) + w_ * .5, -w_, .6)
            if hit[0]:
                D.add(patch("loop", s, [(-.006, -.026), (.006, -.026), (.006, .026), (-.006, .026)], c[0], np.cross(UP, w_), UP, lift=.0015, thick=.003, step=.006, paint=loops, tris=24, smooth=1))
    return b


def head(D):
    from . import hair
    h = D.h
    line = hairline([(-.115, .186), (-.085, .184), (-.066, .178), (-.050, .160), (-.040, .128), (-.030, .098), (-.012, .096), (.0, .10), (.02, .086), (.05, .050), (.09, .040)])

    def beard(L):                                        # continues over the jaw to the sideburns where the drawing ends
        q = (L.p - (0, h.head_y, 0)) / h.head_size
        wob = (fbm(L.p, 90, 21) - .5) * .02
        x, y, z = np.abs(q[:, 0]), q[:, 1] + wob, q[:, 2]
        jaw = step(-y, -np.interp(z, [-.09, -.05, -.03, -.012, .005], [.045, .055, .085, .125, .13]) - .004, -np.interp(z, [-.09, -.05, -.03, -.012, .005], [.045, .055, .085, .125, .13]) + .008)
        return jaw * step(y, -.020 + .5 * (z + .05).clip(0), .006 + .5 * (z + .05).clip(0)) * step(-z, -.006, .006)
    D.flesh("rick", "#c08457", "#4a2a18", once=[(1499, 296)], warm="#9c4f34", hairs=.8, sock=("#b9b1a2", .17), chest=.85, stubble=beard, freckles=.15)
    rng = np.random.default_rng(4)
    p, n, q = hair.scalp(h, lambda q: line(q) + (fbm((q * 1.0).astype(np.float32), 60, 8) - .5) * .020, 640, seed=1)
    L = hair.Locks()
    for i in range(len(p)):
        top = step(q[i:i + 1, 1], .13, .24)[0]
        long = (.030 + .018 * top) * rng.uniform(.75, 1.25)
        lean = np.array([rng.normal(0, .5), .25 + rng.normal(0, .3), rng.normal(0, .5) - .15 * top])
        L.add(*hair.coil(p[i] - n[i] * .002, n[i], long, lean, rng.uniform(.0070, .0105), rng.uniform(1.2, 1.9), rng.uniform(.0030, .0042), rng, steps=30, taper=.6))
    base = hair.head_shape(h, lambda q: line(q) - .009, lambda q: .012 + .008 * step(q[:, 1], .13, .24))
    D.add(hair.melt("hair", L, h, "#17110f", tip="#33241c", tris=9500, voxel=.0027, base=base, gloss=.55, strands=5))


def dress(D):
    h = D.h
    head(D)
    y = D.y
    white = dict(rough=.82, sketch=.6, shade=.42, tint=(.70, .69, .72), ink=.7, deep=.004)
    suit = cloth(WHITE, seams=(), **white)
    pink_ = rgb("#d43a78")

    def marks(L, col):                                     # washed silk: lighter clouds with sharp edges
        k = fbm(L.rest, (38, 24, 38), 4, 3)
        col = mix(col, col * np.array([1.16, 1.35, 1.2]), step(k, .52, .56) * .6)
        return mix(col, col * .72, (1 - step(np.abs(k - .47), .004, .012)) * .5)
    pink = cloth("#cf3672", rough=.55, shade=.5, tint=(.62, .5, .62), pattern=marks, deep=.0032)

    # shoes
    s = Shoe(h, SHARP, length=.315, width=.96, sole=.020, heel=.012, top=.085, throat=(.037, .060), toe=.058)
    apron = lambda th, u, L: np.where((np.abs(th) < 2.0), (u - .42 - .05 * np.cos(th * 1.2)) * .09, 9)
    D.add(s.upper(polish(WHITE, (apron,), rough=.25, shine=.6), 760), sides=2)
    D.add(s.bottom(rubber("#17120f", tread=False), tris=230), sides=2)
    sf = s.surface()
    saddle = strap("saddle", sf, [(.052, .030, -.045), (.040, .062, -.060), (0, .085, -.066), (-.040, .062, -.060), (-.050, .030, -.045)], .028, thick=.003, lift=.0005, n=26, paint=leather(WHITE, rough=.3, wear=0), tris=70, skin=(("shin_r", 1.0),))
    saddle.v = s.place(saddle.v)
    D.add(saddle, sides=2)
    D.shoes = [(p.v, p.f) for p in D.parts if p.name in ("shoe", "sole")]
    D.solid += D.shoes

    trousers = D.add(D.trousers(cloth(WHITE, seams=suit_seams(h, 0), **white), waist=1.092, hem=.074, rise=.012, ease=(.009, .024, .019), stiff=10, bend=1.1, grow=.07, tris=4400, wrinkle=.005))
    on = Surface((trousers.v, trousers.f))

    # shirt: tucked in, open down to the breastbone
    vee = lambda q: np.interp(q, [1.25, 1.30, 1.40, 1.50, 1.60], [.0, .008, .030, .052, .062])
    line = D.neckline(y(1.50), y(1.556), .003)
    low = D.below(line)
    neck = lambda q: np.where((q[:, 2] < 0) & (q[:, 1] > y(1.25)), np.minimum(np.abs(q[:, 0]) - vee(q[:, 1] - h.hip + .95), low(q)), low(q))
    shirt = D.add(D.top("shirt", pink, lambda q: np.interp(q, [1.08, 1.14], [.004, .0085]), y(1.082), .12, neck, tuck=y(1.085), hang=0, frames=18, grow=.04, bend=.3, stiff=8, tris=1700, wrinkle=.003))
    sh = laid(shirt)
    D.add(patch("placket", sh, [(-.014, .06), (.014, .06), (.014, .235), (-.014, .235)], (0, y(1.02), 0), FRONT, UP, lift=.001, thick=.0025, step=.007, back=.25, paint=pink, tris=90, smooth=2))
    for yy in (1.10, 1.165, 1.23):
        c, n, hit = sh.cast(np.array([[0, y(yy), -.5]]), (0, 0, 1), .7)
        v, f = lathe([(0, .0022), (.0045, .0026), (.0055, .0015), (.0055, -.002)], c[0] + n[0] * .0035, n[0], 10)
        D.add(Part("button", v, f, paint=plain("#e9b9c9", .35), tris=24, density=1.4))

    belt(D, Surface((trousers.v, trousers.f), (shirt.v, shirt.f)), 1.074, leather("#2b1a12", rough=.4, wear=.15), metal("#d6a03a"), loops=suit)
    D.solid = D.thicker([(.70, .022), (.95, .018), (1.05, .017), (1.13, .010), (1.6, .010)])

    edge = lambda q: np.interp(q, [.8, .86, .95, 1.08, 1.2, 1.36, 1.5, 1.6], [.160, .154, .144, .126, .110, .090, .076, .072])
    jacket, jon = suit_jacket(D, suit, edge)
    both = Surface((jacket.v, jacket.f), (shirt.v, shirt.f), *[(p.v, p.f) for p in D.parts if p.name in ("lapel", "jacket collar")], (h.verts, D.faces))
    D.add(open_collar(D, D.body, .074, line, pink, leaf=.040, stand=.030, spread=.62, tilt=.0))
    lay = Surface(*[(q.v, q.f) for q in D.parts if q.name in ("lapel", "jacket collar", "jacket", "shirt", "skin")])
    D.add(collar_leaf(D, lay, [(.052, 1.500), (.060, 1.53), (.066, 1.585), (.098, 1.588), (.128, 1.540), (.142, 1.425), (.120, 1.440)], pink), sides=2)
    # shirt cuffs
    for r, L0, L1 in ((.036, -h.wrist - .035, -h.wrist + .006),):
        p = np.stack([np.zeros(8), -np.linspace(L0, L1, 8), np.full(8, .0)], 1)
        v, f, uv = tube(p, .034, 22, flat=1.12, caps=False, up=(0, 0, 1))
        cuff = thicken(Part("cuff", h.arm_point(v), f, paint=pink, skin=(("forearm_r", 1.0),), tris=110, a=v, arm=np.ones(len(v))), .002, .02)
        D.add(cuff, sides=2)
    # chain and pendant
    gold = metal("#d8a136", rough=.25)
    top = Surface((h.verts, D.faces))
    ang = np.linspace(-2.6, 2.6, 13)
    pts = np.stack([np.sin(ang) * .064, y(1.415) + (1 - np.cos(ang)) * .075, .01 - np.cos(ang) * .07], 1)
    pts[:, 1] = np.minimum(pts[:, 1], y(1.53))
    q, n = top.near(pts)
    line = curve(q + n * .003, 120)
    q, n = top.near(line)
    line = q + n * .003
    v, f, uv = tube(line, .0026 + .0009 * np.sin(np.arange(120) * 2.1), 6)
    D.add(Part("chain", v, f, paint=gold, uv=uv, tris=420, density=1.5, skin=(("spine", 1.0),)))
    c = line[60]
    v, f = lathe([(0, .003), (.007, .0035), (.0095, .002), (.0095, -.001)], c + (0, -.014, -.002), (0, 0, -1), 16)
    D.add(Part("pendant", v, f, paint=gold, tris=60, density=1.6, skin=(("spine", 1.0),)))
    # watch on the left wrist
    p = np.stack([np.sin(np.linspace(0, 2 * np.pi, 25)[:-1]) * .031, np.full(24, h.wrist + .004), np.cos(np.linspace(0, 2 * np.pi, 25)[:-1]) * .035], 1)
    v, f, uv = tube(np.concatenate([p, p[:1]]), .0055, 6, caps=False, up=(0, 1, 0))
    w = [(v, f)]
    w.append(lathe([(0, .006), (.013, .006), (.0165, .003), (.0165, -.003)], (.033, h.wrist + .004, 0), (1, 0, 0), 18))
    watch = join("watch", [Part("watch", h.arm_point(a), b, paint=gold) for a, b in w], paint=gold, tris=200, density=1.4, skin=(("forearm_r", 1.0),))
    D.add(shapes.mirrored(watch))


def frame(c, n, up, size, bar=.005, thick=.004, tongue=True):
    """Buckle frame in any direction -> [(verts, quads)]"""
    n = n / np.linalg.norm(n)
    r = np.cross(up, n)
    r = r / np.linalg.norm(r)
    u = np.cross(n, r)
    axes = np.stack([r, u, n])
    w, h = size
    at = lambda x, y, z=0: c + r * x + u * y + n * z
    out = [box(at(s * w / 2, 0), (bar, h + bar, thick), .0014, axes) for s in (-1, 1)] + [box(at(0, s * h / 2), (w + bar, bar, thick), .0014, axes) for s in (-1, 1)]
    if tongue:
        out.append(box(at(0, 0, .001), (bar * .7, h, thick * .7), .001, axes))
    return out
