"""TDOG: black suit, navy shirt, ginger curls and beard."""
import numpy as np

from heroes.paint import fbm, mix, noise, rgb

from . import geo, hair
from .dresser import hairline
from .geo import step
from .paint import cloth, leather, metal, plain
from .rick import belt, collar_leaf, open_collar, suit_jacket, suit_seams
from .shapes import FRONT, UP, Part, Surface, laid, lathe, patch
from .shoes import SHARP, Shoe, polish, rubber


def head(D):
    h = D.h
    top = hairline([(-.115, .188), (-.085, .186), (-.066, .182), (-.050, .176), (-.03, .172), (.0, .172), (.04, .160), (.07, .150), (.10, .140)])
    fade = hairline([(-.070, .176), (-.050, .160), (-.038, .130), (-.026, .100), (-.010, .100), (.0, .10), (.02, .09), (.05, .045), (.09, .035)])
    cheek = lambda z: np.interp(z, [-.115, -.095, -.085, -.07, -.05, -.03, -.012, .004], [.0475, .049, .052, .056, .070, .095, .125, .135])

    def beard_(q):
        x, y, z = np.abs(q[:, 0]), q[:, 1], q[:, 2]
        side = np.minimum(cheek(z) - y, np.minimum(y + .030 - .55 * (z + .05).clip(0), .012 - z))
        lips = np.hypot(x / .031, (y - .060) / .0165) - 1
        return np.minimum(side, lips * .016)

    def tash(q):
        x, y, z = np.abs(q[:, 0]), q[:, 1], q[:, 2]
        return np.minimum(np.minimum(np.minimum(.082 - .10 * x - y, y - .0665 + .30 * (x - .018).clip(0)), .036 - x), -.05 - z) * .9

    def beard(L):
        q = (L.p - (0, h.head_y, 0)) / h.head_size
        return np.maximum(step(beard_(q), -.003, .004), step(tash(q), -.001, .004) * .8)

    def short(L):
        q = (L.p - (0, h.head_y, 0)) / h.head_size
        return step(fade(q) + (fbm(L.p, 200, 3) - .5) * .02, .0, .014) * hair.not_ear(h, L.p) * (.75 + .25 * step(q[:, 1], .1, .17))
    D.flesh("tdog", "#dc9d76", "#6d8896", warm="#c4604a", brow="#8a4a1e", hairs=.5, stubble=beard, scalp=("#5e3216", short), sock=("#15151a", .17), freckles=.1)
    rng = np.random.default_rng(7)
    p, n, q = hair.scalp(h, lambda q: top(q) + (fbm(q.astype(np.float32), 60, 8) - .5) * .02, 620, seed=2)
    L = hair.Locks()
    for i in range(len(p)):
        t = step(q[i:i + 1, 1], .17, .24)[0]
        front = step(-q[i:i + 1, 2], .02, .09)[0]
        lean = np.array([rng.normal(0, .5) + .25, .15 + rng.normal(0, .3) - .3 * front, rng.normal(0, .4) - .55 * front])
        L.add(*hair.coil(p[i] - n[i] * .002, n[i], (.034 + .014 * t) * rng.uniform(.75, 1.2), lean * 1.25, rng.uniform(.0050, .0085), rng.uniform(1.1, 1.9), rng.uniform(.0028, .0040), rng, steps=32, round_=True))
    base = hair.head_shape(h, lambda q: top(q) - .008, lambda q: .009 + .013 * step(q[:, 1], .17, .24))
    D.add(hair.melt("hair", L, h, "#8a4b20", tip="#cf8a45", tris=9500, voxel=.0024, base=base, gloss=.7, strands=6, shade=.7))
    p, n, q = hair.scalp(h, beard_, 760, seed=3)
    L = hair.Locks()
    for i in range(len(p)):
        low = step(-q[i:i + 1, 1], -.05, .0)[0]
        long = .008 + .005 * low
        lean = np.array([np.sign(q[i, 0]) * .1, -1.1, -.1]) + rng.normal(0, .35, 3)
        L.add(*hair.coil(p[i] - n[i] * .001, n[i], long * rng.uniform(.8, 1.2) * h.head_size, lean, rng.uniform(.0012, .0026), rng.uniform(.6, 1.3), rng.uniform(.0016, .0023), rng, steps=12, taper=.5))
    base = hair.head_shape(h, beard_, lambda q: .0018 + .0035 * step(-q[:, 1], -.06, -.01))
    D.add(hair.melt("beard", L, h, "#a55c22", tip="#dd9444", tris=4200, voxel=.0020, base=base, gloss=.55, strands=4, shade=.45, density=1.9))


def dress(D):
    h = D.h
    y = D.y
    head(D)
    look = dict(rough=.72, shade=.55, tint=(.42, .42, .50), ink=.9, light=.22, sketch=.45, deep=.004)
    black = "#24252d"
    suit = cloth(black, **look)
    shirtc = cloth("#2f3148", rough=.7, shade=.5, tint=(.50, .50, .60), light=.16, sketch=.35)

    s = Shoe(h, SHARP, length=.318, width=1.04, sole=.022, heel=.014, top=.088, throat=(.040, .062), toe=.062)
    cap = lambda th, u, L: np.where(np.abs(th) < 1.0, -L.rest[:, 2] - .145, 9)
    quarter = lambda th, u, L: np.where(np.abs(th) > .35, (np.abs(th) - .75 - .9 * (1 - u).clip(0) ** 1.5) * .05, 9)
    D.add(s.upper(polish("#16161a", (cap, quarter), rough=.12, shine=.42), 760), sides=2)
    D.add(s.bottom(rubber("#0e0d0e", tread=False), tris=230), sides=2)
    D.add(s.lace(plain("#0f0f12", .6), count=4, start=.60, end=.95, half=.016, r=.0018, bow=True, tris=300), sides=2)
    D.shoes = [(p.v, p.f) for p in D.parts if p.name in ("shoe", "sole")]
    D.solid += D.shoes
    trousers = D.add(D.trousers(cloth(black, seams=suit_seams(h, 0), **look), waist=1.092, hem=.074, rise=.012, ease=(.009, .024, .021), stiff=10, bend=1.1, grow=.07, tris=4200, wrinkle=.005))

    line = D.neckline(y(1.505), y(1.560), .004)
    low = D.below(line)
    vee = lambda q: np.interp(q, [1.43, 1.47, 1.52], [.0, .014, .036])
    neck = lambda q: np.where((q[:, 2] < 0) & (q[:, 1] > y(1.43)), np.minimum(np.abs(q[:, 0]) - vee(q[:, 1] - h.hip + .95), low(q)), low(q))
    shirt = D.add(D.top("shirt", shirtc, lambda q: np.interp(q, [1.08, 1.14], [.004, .0085]), y(1.082), .12, neck, tuck=y(1.085), hang=0, frames=18, grow=.04, bend=.3, stiff=8, tris=1900, wrinkle=.003))
    sh = laid(shirt)
    D.add(patch("placket", sh, [(-.015, .06), (.015, .06), (.015, .415), (-.015, .415)], (0, y(1.02), 0), FRONT, UP, lift=.001, thick=.0025, step=.007, back=.25, paint=shirtc, tris=110, smooth=2))
    for yy in (1.13, 1.20, 1.27, 1.34, 1.405):
        c, n, hit = sh.cast(np.array([[0, y(yy), -.5]]), (0, 0, 1), .7)
        v, f = lathe([(0, .0022), (.0045, .0026), (.0055, .0015), (.0055, -.002)], c[0] + n[0] * .0035, n[0], 10)
        D.add(Part("button", v, f, paint=plain("#1c1d2c", .3), tris=24, density=1.4))
    belt(D, Surface((trousers.v, trousers.f), (shirt.v, shirt.f)), 1.074, leather("#141214", rough=.35, wear=.12), metal("#b9b9bd", rough=.28), loops=suit)
    D.solid = D.thicker([(.70, .022), (.95, .018), (1.05, .017), (1.13, .010), (1.6, .010)])
    edge = lambda q: np.interp(q, [.8, .86, .95, 1.08, 1.2, 1.36, 1.5, 1.6], [.150, .144, .132, .112, .098, .086, .078, .074])
    suit_jacket(D, suit, edge, ease=.022, pad=.012, button="#3a3a40", buttons=plain("#2c2c33", .3))
    D.add(open_collar(D, D.body, .060, line, shirtc, leaf=.040, stand=.032, spread=.62, tilt=.0))
    lay = Surface(*[(q.v, q.f) for q in D.parts if q.name in ("lapel", "jacket collar", "jacket", "shirt", "skin")])
    D.add(collar_leaf(D, lay, [(.030, 1.505), (.046, 1.545), (.070, 1.590), (.100, 1.590), (.112, 1.545), (.098, 1.450), (.074, 1.462)], shirtc), sides=2)
