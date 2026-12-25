"""Lapper: tweed blazer, open cream shirt, round wire glasses, swept sandy hair, three days of beard, work shoes."""
import numpy as np

from heroes.paint import fbm, mix, noise, rgb

from . import geo, hair
from .dresser import hairline
from .geo import step
from .old_man import spectacles
from .paint import cloth, leather, metal, plain, speckle
from .rick import belt, collar_leaf, open_collar, suit_jacket, suit_seams
from .shapes import FRONT, UP, Part, Surface, laid, lathe, patch, thicken, tube, unit
from .shoes import Shoe, polish, rubber


def rims():
    """The glasses as drawn on the portrait: they are modelled, so the skin must not have them."""
    out = []
    line = lambda a, b, w: [(a[0], a[1] - w), (b[0], b[1] - w), (b[0], b[1] + w), (a[0], a[1] + w)]
    for (x, y), (rx, ry) in (((1228, 258), (40, 37.5)), ((1346, 244.5), (44.5, 38))):
        t = np.linspace(0, 2 * np.pi, 41)
        o, i = [np.stack([x + np.cos(t) * (rx + d), y + np.sin(t) * (ry + d)], 1) for d in (5, -5)]
        out += [[*o[k:k + 2], *i[k:k + 2][::-1]] for k in range(40)]
    return out + [line((1262, 242), (1285, 237), 5), line((1285, 237), (1306, 238), 5), [(1260, 244), (1275, 244), (1275, 264), (1260, 264)], [(1298, 240), (1318, 244), (1316, 262), (1298, 256)],
                  [(1385, 220), (1410, 218), (1452, 196), (1456, 204), (1412, 230), (1385, 236)], line((1174, 254), (1192, 256), 9)]


def swept(h, p, n, way, length, lift, radius, steps=20):
    """A brushed lock: rises off the skin by `lift` and then follows the head."""
    c = np.array([0, h.head_y + .14 * h.head_size, .01])
    path, at = [], p.astype(float)
    for t in np.linspace(0, 1, steps):
        path.append(at)
        out = unit(at - c)
        flat = unit(way - out * (way @ out))
        at = at + unit(flat + (n * .3 + out * .7) * lift * (1.25 - 1.15 * t)) * length / (steps - 1)
    t = np.linspace(0, 1, steps)
    return np.array(path), radius * step(t, -.15, .15) * (1 - .68 * step(t, .45, 1.0))


def head(D):
    h = D.h
    line = hairline([(-.115, .200), (-.085, .198), (-.066, .192), (-.052, .172), (-.040, .134), (-.030, .098), (-.014, .092), (.0, .102), (.02, .084), (.05, .045), (.09, .030)])

    def beard(L):                                        # carries on where the drawing turns away: jaw and sideburns
        q = (L.p - (0, h.head_y, 0)) / h.head_size
        x, y, z = np.abs(q[:, 0]), q[:, 1] + (fbm(L.p, 90, 21) - .5) * .02, q[:, 2]
        top = np.interp(z, [-.10, -.08, -.05, -.02, .0], [.046, .052, .070, .100, .125])
        return step(top - y, -.004, .012) * step(y, -.030, .004) * step(-z, -.012, .008) * .5
    D.flesh("lapper", "#dfa07a", "#46647f", mend=rims(), warm="#c2705a", brow="#6d4526", hairs=.5, stubble=beard, sock=("#3a322d", .17), chest=.10, freckles=.35, eye=dict(white="#cfc6be", wide=.47))
    rng = np.random.default_rng(31)
    p, n, q = hair.scalp(h, lambda q: line(q) + (fbm(q.astype(np.float32), 75, 8) - .5) * .014, 760, seed=4)
    L = hair.Locks()
    drift = fbm((q * (1, 1, 1)).astype(np.float32), 16, 12) - .5         # neighbours go the same way
    for i in range(len(p)):
        t = step(q[i:i + 1, 1], .150, .215)[0]
        front = step(-q[i:i + 1, 2], .015, .075)[0]
        burn = q[i, 2] < -.008 and q[i, 1] < .13
        # brushed back and over to his left, up at the hairline; short and close at the sides
        top = np.array([-.55 - .5 * drift[i], .05 + .62 * front, 1.0 - .45 * front])
        side = np.array([0, -1.5 if burn else -.75, .35 if burn else 1.0])
        way = side * (1 - t) + top * t + rng.normal(0, .10 + .06 * t, 3)
        long = .010 if burn else (.017 + (.024 + .012 * front) * t) * rng.uniform(.8, 1.2)
        L.add(*swept(h, p[i] - n[i] * .002, n[i], way, long, .22 + (.26 + .50 * front) * t, rng.uniform(.0032, .0044) * (.62 + .72 * t)))
    base = hair.head_shape(h, lambda q: line(q) - .006, lambda q: .005 + .009 * step(q[:, 1], .15, .225))
    D.add(hair.melt("hair", L, h, "#74492a", tip="#d9a263", tris=9500, voxel=.0024, base=base, gloss=.55, strands=7, shade=.55))
    spectacles(D, "#3b2c20", .00155, size=(.0240, .0212), apart=.0350, low=.0035, bow=.005, pads=True)


def dress(D):
    h, y = D.h, D.y
    head(D)

    def tweed(L, col):                                     # threads of three colours, denser in some places
        a = np.sin(L.rest[:, 0] * 780 + np.sign(np.sin(L.rest[:, 1] * 380)) * L.rest[:, 1] * 780)
        col = mix(col, col * 1.35, step(a, .1, .7) * .30)
        fleck = speckle(L, 330, 41, .22) * step(fbm(L.rest, 14, 42, 2), .38, .62)
        return mix(col, rgb("#8a6c58"), fleck * .42)

    def knees(L, col, r):                                  # he has been under a desk or two
        q = L.rest
        at = np.exp(-((q[:, 1] - (h.th[1] - h.thigh) - .01) / .062) ** 2 - ((np.abs(q[:, 0]) - h.footR[0]) / .05) ** 2) * step(-q[:, 2], -.01, .03)
        k = step(at + (fbm(q, 45, 51, 3) - .5) * .9, .42, .72)
        col = mix(col, rgb("#8d6b4c"), k * .62)
        low = step(-q[:, 1], -.24, -.08) * step(fbm(q, 38, 52, 3), .50, .62)
        return mix(col, rgb("#806650"), low * .35), r

    look = dict(rough=.88, shade=.50, tint=(.46, .43, .46), ink=.9, light=.14, sketch=.45, deep=.0042)
    coat = cloth("#302a29", pattern=tweed, **look)
    legs = cloth("#2a2524", pattern=lambda L, col: mix(col, rgb("#93725c"), speckle(L, 240, 44, .10) * .35), seams=suit_seams(h, 0), dirt=knees, **look)
    cream = cloth("#c2af90", rough=.80, shade=.45, tint=(.72, .66, .62), ink=.75, sketch=.42, deep=.0036)

    # work shoes: capped toe, open lacing, deep tread
    mud = lambda L, col, r: (mix(col, rgb("#7c6048"), step(fbm(L.p, 42, 5) + (.045 - L.p[:, 1]) * 3, .52, .68) * .45), r)
    s = Shoe(h, length=.312, width=1.10, sole=.036, heel=.012, top=.104, throat=(.043, .062), toe=.082)
    cap = lambda th, u, L: np.where(np.abs(th) < 1.1, -L.rest[:, 2] - .128, 9)
    quarter = lambda th, u, L: np.where(np.abs(th) > .35, (np.abs(th) - .80 - .9 * (1 - u).clip(0) ** 1.5) * .05, 9)
    heel = lambda th, u, L: np.where(np.abs(th) > 1.6, L.rest[:, 2] - .035, 9)
    D.add(s.upper(polish("#3f2616", (cap, quarter, heel), rough=.48, shine=.04, dirt=mud), 820), sides=2)
    D.add(s.bottom(rubber("#4a3529", dirt=mud), out=.007, tris=260), sides=2)
    D.add(s.lace(plain("#3a2517", .8), count=5, start=.56, end=.96, half=.018, r=.0021, tris=340), sides=2)
    D.shoes = [(p.v, p.f) for p in D.parts if p.name in ("shoe", "sole")]
    D.solid += D.shoes
    trousers = D.add(D.trousers(legs, waist=1.088, hem=.078, rise=.010, stack=.6, ease=(.010, .026, .024), ankle=(.056, .066), stiff=9, bend=1.0, grow=.09, tris=4200, wrinkle=.006))

    # shirt: tucked in, two buttons open
    line = D.neckline(y(1.502), y(1.560), .004)
    low = D.below(line)
    vee = lambda q: np.interp(q, [1.405, 1.43, 1.47, 1.53], [.0, .010, .026, .047])
    neck = lambda q: np.where((q[:, 2] < 0) & (q[:, 1] > y(1.405)), np.minimum(np.abs(q[:, 0]) - vee(q[:, 1] - h.hip + .95), low(q)), low(q))
    shirt = D.add(D.top("shirt", cream, lambda q: np.interp(q, [1.08, 1.14], [.004, .0095]), y(1.082), .12, neck, tuck=y(1.085), hang=0, frames=18, grow=.05, bend=.3, stiff=8, tris=2100, wrinkle=.004))
    sh = laid(shirt)
    D.add(patch("placket", sh, [(-.015, .06), (.015, .06), (.015, .395), (-.015, .395)], (0, y(1.02), 0), FRONT, UP, lift=.001, thick=.0025, step=.007, back=.25, paint=cream, tris=110, smooth=2))
    for yy in (1.12, 1.19, 1.26, 1.33, 1.392):
        c, n, hit = sh.cast(np.array([[0, y(yy), -.5]]), (0, 0, 1), .7)
        v, f = lathe([(0, .0022), (.0048, .0026), (.0060, .0015), (.0060, -.002)], c[0] + n[0] * .0035, n[0], 10)
        D.add(Part("button", v, f, paint=plain("#8f7d66", .4), tris=24, density=1.5))
    belt(D, Surface((trousers.v, trousers.f), (shirt.v, shirt.f)), 1.072, leather("#40281b", rough=.45, wear=.35), metal("#a9824c", rough=.35), width=.037, loops=legs, size=(.050, .044))
    D.solid = D.thicker([(.70, .022), (.95, .018), (1.05, .017), (1.13, .011), (1.6, .011)])

    edge = lambda q: np.interp(q, [.8, .86, .95, 1.08, 1.2, 1.36, 1.5, 1.6], [.132, .116, .096, .080, .074, .074, .076, .074])
    suit_jacket(D, coat, edge, hem=.868, ease=.021, pad=.013, buttons=plain("#4a2f1a", .4), fastens=(1.20, 1.105), sleeve=-h.wrist - .020)
    D.add(open_collar(D, D.body, .066, line, cream, leaf=.040, stand=.032, spread=.62, tilt=.0))
    lay = Surface(*[(q.v, q.f) for q in D.parts if q.name in ("lapel", "jacket collar", "jacket", "shirt", "skin")])
    D.add(collar_leaf(D, lay, [(.040, 1.488), (.052, 1.535), (.068, 1.590), (.100, 1.590), (.116, 1.545), (.108, 1.452), (.084, 1.430)], cream), sides=2)
    # shirt cuffs
    p = np.stack([np.zeros(8), -np.linspace(-h.wrist - .035, -h.wrist + .012, 8), np.zeros(8)], 1)
    v, f, uv = tube(p, .037, 22, flat=1.12, caps=False, up=(0, 0, 1))
    D.add(thicken(Part("cuff", h.arm_point(v), f, paint=cream, skin=(("forearm_r", 1.0),), tris=110, a=v, arm=np.ones(len(v))), .002, .02), sides=2)

