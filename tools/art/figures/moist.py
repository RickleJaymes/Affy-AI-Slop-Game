"""Big Moist: chef's coat, apron, gingham trousers."""
import numpy as np

from heroes.paint import fbm, mix, noise, rgb

from . import geo, hair, shapes
from .dresser import hairline
from .geo import step
from .paint import blot, cloth, plain, speckle
from .shapes import FRONT, UP, Part, Surface, curve, join, laid, lathe, patch, strap, tube
from .shoes import Shoe, polish, rubber


def head(D):
    h = D.h
    line = hairline([(-.115, .190), (-.085, .190), (-.066, .184), (-.052, .168), (-.040, .128), (-.030, .092), (-.014, .088), (.0, .10), (.02, .082), (.05, .035), (.09, .020)])
    D.flesh(feet=False, name="moist", tone="#d29a78", iris="#2e1d14", warm="#b85a48", brow="#1b1310", hairs=.8, freckles=.25)
    rng = np.random.default_rng(9)
    p, n, q = hair.scalp(h, lambda q: line(q) + (fbm(q.astype(np.float32), 70, 8) - .5) * .018, 760, seed=2)
    L = hair.Locks()
    for i in range(len(p)):
        t = step(q[i:i + 1, 1], .12, .23)[0]
        front = step(-q[i:i + 1, 2], .02, .09)[0]
        burn = q[i, 2] < -.008 and q[i, 1] < .13
        lean = np.array([rng.normal(0, .45), (-1.4 if burn else -.5 + .3 * t) + rng.normal(0, .3), rng.normal(0, .4) + .5 * (1 - t) - .5 * front * t])
        long = .012 if burn else (.020 + .014 * t) * rng.uniform(.75, 1.25)
        L.add(*hair.coil(p[i] - n[i] * .002, n[i], long, lean, .0015 if burn else rng.uniform(.0035, .0070), rng.uniform(.7, 1.3), rng.uniform(.0028, .0042), rng, steps=24, taper=.4))
    base = hair.head_shape(h, lambda q: line(q) - .007, lambda q: .005 + .008 * step(q[:, 1], .12, .23))
    D.add(hair.melt("hair", L, h, "#17100d", tip="#33231a", tris=8500, voxel=.0027, base=base, gloss=.5, strands=5))


def stains(much=.5, blood=.0, seed=0, low=-9):
    def paint(L, col, r):
        w = 1.0
        a = blot(L, 9, seed, much * .75) * .38 * w
        col = mix(col, col * np.array([.93, .80, .56]), a)
        b = blot(L, 26, seed + 7, much * .42) * (.35 + .65 * step(fbm(L.rest, 60, seed + 2, 3), .40, .62))
        col = mix(col, col * np.array([.80, .58, .38]), b * .62)
        col = mix(col, col * np.array([.72, .48, .28]), speckle(L, 110, seed + 3, .16 * much) * .7)
        if blood:
            c = blot(L, 15, seed + 21, blood * .55) * (.30 + .70 * step(fbm(L.rest, 50, seed + 4, 3), .38, .62))
            col = mix(col, col * np.array([.62, .28, .20]), c * .80)
            col = mix(col, col * np.array([.55, .22, .16]), speckle(L, 60, seed + 9, .10 * blood) * .9)
        return col, r
    return paint


def gingham(h, size=.0125):
    """Woven checks that go around each leg."""
    def pattern(L, col):
        c = np.where(L.rest[:, 0] > 0, 1, -1) * h.th[0]
        u = np.arctan2(L.rest[:, 0] - c, -(L.rest[:, 2] - .01)) * .098
        a, b = np.mod(u / size, 2) < 1, np.mod(L.rest[:, 1] / size, 2) < 1
        k = a.astype(float) + b
        dark, mid = rgb("#1b1a1c"), rgb("#6d6a68")
        out = mix(np.broadcast_to(col, (len(L), 3)), mid, k == 1)
        return mix(out, dark, k == 2)
    return pattern


def dress(D):
    h, y = D.h, D.y
    head(D)
    white = dict(rough=.85, shade=.45, tint=(.72, .70, .70), sketch=.45, deep=.004)
    WHITE = "#cfc6b2"
    coatc = cloth(WHITE, dirt=stains(.55, .0, 1), **white)
    roll = cloth(WHITE, dirt=stains(.35, .0, 5), **white)
    s = Shoe(h, length=.312, width=1.16, sole=.034, heel=.012, top=.105, throat=(.047, .066), toe=.078, shaft=.07, shaft_r=(.054, .066))
    cap = lambda th, u, L: np.where(np.abs(th) < 1.15, -L.rest[:, 2] - .125, 9)
    welt = lambda th, u, L: np.where(np.abs(th) > .6, (np.abs(th) - 1.35 - .6 * (1 - u).clip(0)) * .05, 9)
    D.add(s.upper(polish("#1b1a1c", (cap, welt), rough=.2, shine=.4), 760), sides=2)
    D.add(s.bottom(rubber("#121113"), out=.007, tris=230), sides=2)
    D.shoes = [(p.v, p.f) for p in D.parts if p.name in ("shoe", "sole")]
    D.solid += D.shoes
    trousers = D.add(D.trousers(cloth("#d8d3c6", pattern=gingham(h), rough=.85, shade=.4, ink=.8, deep=.004), waist=1.06, hem=.080, rise=.012, stack=1.0, ease=(.012, .026, .022), ankle=(.062, .076), stiff=9, bend=1.0, grow=.09, tris=4000, wrinkle=.006))

    line = D.neckline(y(1.512), y(1.560), .002)
    coat = D.add(D.top("coat", coatc, lambda q: np.interp(q, [.95, 1.05, 1.2], [.022, .018, .016]), y(.93), .235, D.below(line, .004), hang=.010, frames=24, grow=.055, bend=1.0, stiff=10, tris=5200, wrinkle=.006, sleeve_ease=.012))
    body = Surface((coat.v, coat.f))
    on = laid(coat)
    D.add(D.roll(body, .228, roll, width=.062, thick=.009, folds=2), sides=2)
    # the overlap: buttoned to the wearer's right
    flap = [(-.075, 1.02), (.105, 1.02), (.108, 1.30), (.098, 1.44), (.062, 1.500), (.0, 1.505), (-.03, 1.45), (-.055, 1.3)]
    D.add(patch("overlap", on, shapes.front(flap), (0, h.hip - .95, 0), FRONT, UP, lift=.0015, thick=.0045, step=.008, back=.30, paint=coatc, tris=420, smooth=3))
    lay = Surface((coat.v, coat.f), (D.parts[-1].v, D.parts[-1].f))
    b = []
    for yy in (1.425, 1.325, 1.225, 1.125):
        for x in (.082, -.072):
            c, n, hit = lay.cast(np.array([[x, y(yy), -.6]]), (0, 0, 1), .7)
            v, f = lathe([(0, .0052), (.0060, .0050), (.0092, .0042), (.0105, .0022), (.0105, -.002)], c[0] + n[0] * .001, n[0], 14)
            D.add(Part("button", v, f, paint=plain("#171518", .3), tris=44, density=1.5))
    # stand collar with an open throat
    base, way = D.base_line(line, gap=.030, out=.022)
    D.add(shapes.collar("collar", base, lambda q: .040 - .008 * abs(q) ** 3, lambda q: .006, lambda q: .15, on=None, paint=roll, tris=460, thick=.0035))
    # pockets: chest (left) and sleeve (left) with pens
    D.add(*D.pouch(on, -.125, 1.375, (.092, .105), .0025, coatc, tris=60, round_=.001))
    p0 = h.arm_point(np.array([[0, -.135, 0]]))[0] * (-1, 1, 1)
    out = shapes.unit((h.arm_point(np.array([[1., 0, -.25]])) - h.arm_point(np.zeros((1, 3))))[0] * (-1, 1, 1))
    up = shapes.unit((h.arm_point(np.array([[0, 1., 0]])) - h.arm_point(np.zeros((1, 3))))[0] * (-1, 1, 1))
    right = np.cross(up, out)
    D.add(patch("sleeve pocket", body, [(-.034, -.045), (.034, -.045), (.034, .040), (-.034, .040)], p0, right, up, lift=.001, thick=.003, step=.007, back=.12, paint=coatc, tris=60, smooth=5))
    for k in (-.018, .0, .017):
        a = p0 + right * k + up * .018
        c, n, hit = body.cast((a + out * .12)[None], -out, .2)
        q = c[0] + n[0] * .006
        v, f, _ = tube(np.stack([q - up * .02, q + up * .034, q + up * .040]), [.0036, .0036, .0028], 8)
        D.add(Part("pen", v, f, paint=plain("#1a1a20", .35), tris=40))

    # apron over coat and trousers
    D.solid = D.thicker([(.50, .040), (.70, .034), (.95, .028), (1.03, .023), (1.2, .03), (1.6, .02)])
    thick = Surface(D.solid[0])
    for part in D.parts:                                        # the band ties the coat in
        if part.name in ("coat", "overlap"):
            c, n = D.body.near(part.v)
            d = ((part.v - c) * n).sum(1)
            w = np.exp(-((part.v[:, 1] - y(1.035)) / .040) ** 2) * (part.arm < .5 if part.arm is not None else 1)
            part.v = part.v - n * (w * (d - .017).clip(0))[:, None]
    ang = np.radians(np.linspace(118, -118, 34))
    way = np.stack([np.sin(ang), 0 * ang, -np.cos(ang)], 1)
    c, n, hit = thick.cast(way * .5 + (0, y(1.035), .01), -way, .5)
    apc = cloth(WHITE, dirt=stains(.8, .55, 12), **white)
    apron = D.add(D.hang("apron", c + way * .006, np.interp(np.linspace(-1, 1, 9), [-1, -.8, .8, 1], [.44, .475, .475, .44]), apc, folds=.010, waves=7, n=60, m=32, tris=2200, out=.03, frames=22, grow=.03))
    apron.skin = lap(D)
    # band, bow, towel
    ang = np.radians(np.linspace(0, 360, 40, endpoint=False))
    way = np.stack([np.sin(ang), 0 * ang, -np.cos(ang)], 1)
    c, n, hit = Surface(D.solid[0], (apron.v, apron.f), (coat.v, coat.f)).cast(way * .5 + (0, y(1.035), .01), -way, .5)
    over = Surface(D.solid[0])
    band = D.add(strap("band", over, c, .046, closed=True, n=90, thick=.005, lift=.007, paint=roll, tris=420))
    bs = Surface((band.v, band.f))
    c, n, _ = bs.cast(np.array([[0, y(1.035), .6]]), (0, 0, -1), .7)
    k = c[0] + (0, 0, .010)
    bow = []
    for sx in (-1, 1):
        loop = curve([k, k + (sx * .035, .030, .012), k + (sx * .070, .012, .012), k + (sx * .060, -.022, .008), k + (sx * .020, -.008, .004), k], 26)
        bow.append((loop, .013))
        bow.append((curve([k, k + (sx * .012, -.06, .012), k + (sx * .030, -.15, .010), k + (sx * (.022 + .01 * sx), -.235 - .02 * sx, .016)], 26), .017))
    parts = [Part("b", *tube(p, r, 8, flat=.22, up=(0, 0, 1))[:2]) for p, r in bow] + [Part("b", *shapes.box(k + (0, 0, .004), (.028, .030, .020), .006))]
    D.add(join("bow", parts, paint=roll, tris=520, skin=(("hips", .75), ("spine", .25))))
    a = np.radians(np.linspace(64, 24, 9))
    w = np.stack([np.sin(a), 0 * a, -np.cos(a)], 1)
    c, n, _ = Surface((band.v, band.f), (apron.v, apron.f), D.solid[0]).cast(w * .6 + (0, y(1.030), .01), -w, .7)
    towel = D.add(D.hang("towel", c + w * .010, np.linspace(.30, .36, 9), cloth(WHITE, dirt=stains(.6, .0, 31), **white), folds=.012, waves=3, n=26, m=26, tris=700, still=True, out=.02, thick=.004))
    towel.v = Surface((apron.v, apron.f), D.solid[0]).above(towel.v, .010)
    towel.skin = lap(D)


def lap(D):
    """Cloth in front of the legs follows both thighs a little and mostly the hips."""
    from . import rig
    h = D.h

    def at(p, skin):
        w = np.zeros((len(p), len(rig.BONES)))
        t = step(h.th[1] + .06 - p[:, 1], 0, .42) * .62
        r = step(p[:, 0], -.09, .09)
        w[:, rig.B["hips"]] = 1 - t
        w[:, rig.B["thigh_r"]], w[:, rig.B["thigh_l"]] = t * r, t * (1 - r)
        return w
    return at
