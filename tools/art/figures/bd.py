"""BD: scared stiff in an oversize hoodie."""
import numpy as np

from heroes.paint import fbm, mix, noise, rgb

from . import geo, hair, shapes
from .dresser import hairline
from .geo import step
from .paint import cloth, plain
from .shapes import FRONT, UP, Part, Surface, curve, fix, grid, join, laid, lathe, patch, tube, unit
from .shoes import Shoe, rubber


def head(D):
    h = D.h
    line = hairline([(-.115, .190), (-.085, .188), (-.066, .180), (-.052, .164), (-.040, .134), (-.030, .110), (-.014, .108), (.0, .112), (.02, .092), (.05, .050), (.09, .035)])
    D.flesh("bd", "#c98f63", "#6b4326", warm="#ad5a3c", brow="#17110e", hairs=.4, freckles=.1, sock=("#211e20", .13), eye=dict(wide=.40, white="#d8d0c8"),
            holes=[[(1338, 86), (1380, 86), (1380, 130), (1354, 143), (1339, 139), (1339, 121)], [(1222, 188), (1250, 178), (1268, 161), (1280, 153), (1302, 149), (1304, 136), (1336, 129), (1346, 116), (1262, 120), (1222, 165)], [(1429, 122), (1447, 122), (1447, 149), (1429, 149)]])
    rng = np.random.default_rng(12)
    p, n, q = hair.scalp(h, lambda q: line(q) + (fbm(q.astype(np.float32), 70, 8) - .5) * .018, 640, seed=2)
    L = hair.Locks()
    for i in range(len(p)):
        t = step(q[i:i + 1, 1], .13, .23)[0]
        front = step(-q[i:i + 1, 2], .015, .085)[0]
        side = np.sign(q[i, 0]) * step(np.abs(q[i:i + 1, 0]), .01, .06)[0]
        lean = np.array([side * .7 + rng.normal(0, .55), -.55 + .55 * t - .5 * front + rng.normal(0, .35), rng.normal(0, .45) + .6 * (1 - front) - 1.0 * front * t])
        long = (.030 + .034 * t + .012 * front * t) * rng.uniform(.7, 1.3)
        if q[i, 2] < -.008 and q[i, 1] < .145:
            long = .016
        L.add(*hair.coil(p[i] - n[i] * .002, n[i], long, lean, rng.uniform(.0055, .0100), rng.uniform(.6, 1.25), rng.uniform(.0030, .0042), rng, steps=28, droop=.30, round_=True))
    base = hair.head_shape(h, lambda q: line(q) - .008, lambda q: .007 + .012 * step(q[:, 1], .13, .23))
    D.add(hair.melt("hair", L, h, "#14100f", tip="#2e221d", tris=9500, voxel=.0025, base=base, gloss=.6, strands=6))


def hood(D, line, on, paint):
    """The hood lying on back and shoulders: rises from the neck, rolls over and hangs down to a point."""
    n, m = 72, 30
    a = np.linspace(.10, 2 * np.pi - .10, n)
    k = (1 - np.cos(a)) / 2                                     # 0 front .. 1 back
    way = np.stack([np.sin(a), 0 * a, -np.cos(a)], 1)
    base = way * (.082, 0, .074) + np.stack([0 * a, line(a) - .012, 0 * a + .002], 1)
    front = step(-k, -.35, -.02)[:, None]
    high = np.interp(k, [0, .15, .4, .7, 1], [.012, .040, .052, .050, .046])
    wide = np.interp(k, [0, .15, .4, .7, 1], [.018, .046, .062, .066, .064])
    drop = np.interp(k, [0, .1, .3, .6, .8, .93, 1], [.055, .080, .095, .120, .155, .205, .225])
    out = np.interp(k, [0, .15, .4, .7, 1], [.012, .035, .060, .066, .060])
    up = np.array([0, 1., 0])
    P = [base - up * .02, base + up * (high * .55)[:, None] - way * .004, base + up * high[:, None] + way * (wide * .35)[:, None], base + up * (high * .75)[:, None] + way * wide[:, None],
         base - up * (drop * .45)[:, None] + way * (wide + out * .35)[:, None], base - up * drop[:, None] + way * (wide * .55 + out * .8)[:, None]]
    P = np.stack(P, 1)
    t = np.linspace(0, 1, P.shape[1])
    from scipy.interpolate import PchipInterpolator
    g = PchipInterpolator(t, P, axis=1)(np.linspace(0, 1, m))
    v = g.reshape(-1, 3)
    u = np.repeat(np.linspace(0, 1, m), 1)
    U = np.tile(u, n)
    f = fix(np.repeat(way, m, 0) * np.where(U < .25, -1, 1)[:, None] + up * (np.abs(U - .4) < .2)[:, None], grid(n, m))
    # soft folds that run around
    K = np.repeat(a, m)
    nn = geo.normals(v, geo.tri(f))
    puff = (fbm(np.stack([np.cos(K) * 1.2, np.sin(K) * 1.2, U * 5.5 + .8 * np.sin(K * 1.0)], 1).astype(np.float32), 1.5, 4, 3) - .5) * .040 * step(U, .12, .4) * (1 - .7 * step(U, .85, 1))
    v = v + nn * puff[:, None]
    low = U > .30
    v[low] = on.above(v[low], .010)
    e = geo.edges(f)
    for _ in range(3):
        v = v * .5 + geo.spread(v, e, len(v)) * .5
    v[low] = on.above(v[low], .015)                          # smoothing must not sink it into the shoulders
    rest = np.stack([K * .11, U * .30, 0 * U], 1)
    edge = np.minimum(np.minimum((1 - U) * .30, 9), np.minimum(K - a[0], a[-1] - K) * .08)
    v, f2 = geo_sub(v, f)
    ex, _ = geo_sub(np.stack([edge, U, K], 1), f, False)
    rest, _ = geo_sub(rest, f, False)
    p = Part("hood", v, f2, paint=paint, rest=rest, edge=ex[:, 0], uv=ex[:, 1:], tris=2400, skin=(("spine", 1.0),))
    return shapes.thicken(p, .006, .03)


def geo_sub(v, f, smooth=True):
    from . import cloth as c
    return c.subdivide(v, f, 1, smooth=smooth)


def ribs(color, **o):
    """Knitted cuff."""
    inner = cloth(color, **o)

    def paint(L):
        col, r, m, h = inner(L)
        s = np.sin(L.uv[:, 0] * 1500)
        return mix(col, col * .55, step(-s, .1, .8) * .6), r, m, h + s * .0006
    return paint


def dress(D):
    h, y = D.h, D.y
    head(D)
    soft = dict(rough=.92, shade=.55, tint=(.50, .54, .56), ink=.85, light=.14, sketch=.5, deep=.005)
    TEAL = "#3c4f50"
    TH = "#a9a48c"

    def wash(L, col):
        k = fbm(L.rest, 16, 6, 3)
        return mix(col * .92, col * np.array([1.25, 1.2, 1.18]), step(k, .45, .7) * .6)
    sh = h.sh[0]

    def armseam(L):                                    # dropped shoulders
        return np.where(L.arm > .3, L.a[:, 1] + .085 + .25 * np.abs(L.a[:, 2]), 9)

    def side(L):
        return np.where((np.abs(L.rest[:, 0]) > .10) & (L.arm < .5), L.rest[:, 2] - .010, 9)
    knit = cloth(TEAL, pattern=wash, seams=(armseam, (side, .5)), stitch=TH, **soft)
    plainknit = cloth(TEAL, pattern=wash, stitch=TH, stitch_at=.007, **soft)
    # canvas shoes
    toe = lambda th, u, L: -L.rest[:, 2] - .178 - .02 * (1 - np.abs(th)).clip(-1)
    CREAM = "#cbbfa4"

    def zones(th, u, L, col, r):
        z = -L.rest[:, 2]
        cap = step(z - (.185 - .10 * u), -.001, .001)
        col = mix(col, rgb(CREAM) * (.9 + .15 * fbm(L.p, 90, 4))[:, None], cap)
        return col, np.where(cap > .5, .5, r)
    from .shoes import polish
    side_line = lambda th, u, L: np.where(np.abs(th) > .5, (np.abs(th) - 1.15 - .8 * (1 - u).clip(0)) * .05, 9)
    dirt = lambda L, col, r: (mix(col, col * np.array([.70, .60, .46]), step(fbm(L.p, 45, 3), .5, .66) * .6), r)
    s = Shoe(h, length=.300, width=1.02, sole=.030, top=.098, throat=(.038, .060), toe=.064)
    D.add(s.upper(polish("#2a282b", (side_line,), rough=.85, shine=.10, zones=zones, dirt=dirt), 760), sides=2)
    D.add(s.bottom(rubber(CREAM, rough=.75, line=[(.0265, "#6a6052", .0016), (.0085, "#8d826c", .0012)], dirt=dirt), out=.005, tris=230), sides=2)
    D.add(s.lace(plain("#cfc4aa", .8), count=5, start=.50, end=.96, half=.020, r=.0025, tris=360), sides=2)
    D.shoes = [(p.v, p.f) for p in D.parts if p.name in ("shoe", "sole")]
    D.solid += D.shoes

    # cargo trousers
    dark = dict(rough=.88, shade=.5, tint=(.50, .50, .54), ink=.85, light=.16, sketch=.55, deep=.005)
    def out_seam(L):
        return np.where((np.abs(L.rest[:, 0]) > h.th[0]) & (L.rest[:, 1] < 1.0), L.rest[:, 2] - .012, 9)
    def fly(L):
        return np.where((L.rest[:, 2] < 0) & (L.rest[:, 1] > .84), L.rest[:, 0], 9)
    pants = cloth("#413b3e", seams=(out_seam, (fly, .8)), stitch="#75696a", **dark)
    trousers = D.add(D.trousers(pants, waist=1.04, hem=.066, rise=.016, stack=1.0, ease=(.022, .038, .030), stiff=8, bend=.9, grow=.13, tris=4600, wrinkle=.007, frames=28))
    on = laid(trousers)
    for part in D.pouch(on, 0, .70, (.150, .190), .012, cloth("#413b3e", stitch="#75696a", **dark), out=(1, 0, -.12), flap=.060, tris=150, z=.0, origin=(.19, y(.70), .0), back=.15):
        D.add(part, sides=2)

    # hoodie
    D.solid = D.thicker([(.60, .040), (.80, .030), (.95, .026), (1.05, .022), (1.2, .012), (1.6, .012)]) + D.solid[1:1]
    line = D.neckline(y(1.505), y(1.555), .002)
    HEM = .845
    hoodie = D.add(D.top("hoodie", knit, lambda q: np.interp(q, [.845, .875, .92, 1.0, 1.2, 1.4], [.006, .016, .040, .046, .040, .026]), y(HEM), -h.wrist - .012, D.below(line, .004), pad=.012, hang=0, frames=26, grow=.07, bend=3.2, stiff=9, mass=.4, tris=6000, wrinkle=.008, gather=1, sleeve_ease=lambda q: np.interp(q, [h.wrist, h.wrist + .03, h.wrist + .10, h.wrist + .25, 0], [-.030, -.018, .010, .016, .008]),
                           extra=()))
    body = Surface((hoodie.v, hoodie.f))
    # knitted bands at hem and wrists
    knitc = ribs("#33454a", **{**soft, "sketch": 0})
    ang = np.radians(np.linspace(0, 360, 48, endpoint=False))
    way = np.stack([np.sin(ang), 0 * ang, -np.cos(ang)], 1)
    low = hoodie.v[:, 1].min()
    under = Surface(D.solid[0])
    c, n, hit = under.cast(way * .6 + (0, y(HEM) + .012, .01), -way, .6)
    band = shapes.strap("hem", Surface(D.solid[0]), c + way * .012, .060, closed=True, n=110, thick=.006, lift=.010, paint=knitc, tris=520)
    band.uv = band.uv[:, ::-1].copy()
    D.add(band)
    D.add(D.roll(Surface((h.verts, D.faces)), -h.wrist - .018, knitc, width=.055, thick=.012, folds=1, name="wristband", tris=300), sides=2)
    # pocket
    poly = [(-.092, 1.135), (.092, 1.135), (.150, .985), (.150, .905), (-.150, .905), (-.150, .985)]
    D.add(patch("pocket", laid(hoodie), poly, (0, h.hip - .95, 0), FRONT, UP, lift=.003, thick=.006, puff=.010, step=.009, back=.32, paint=plainknit, tris=420, smooth=5))
    hd = D.add(hood(D, line, body, plainknit))
    # what lies under the hood makes room for it
    c, n, hit = Surface((hd.v, hd.f)).cast(hoodie.v - (nrm := geo.normals(hoodie.v, geo.tri(hoodie.f))) * .012, nrm, .05)
    near = np.where(hit, 1.0, 0.0)
    e = geo.edges(hoodie.f)
    for _ in range(3):
        near = np.minimum(near, geo.spread(near[:, None], e, len(near))[:, 0]) if _ == 0 else near * .5 + geo.spread(near[:, None], e, len(near))[:, 0] * .5
    hoodie.v = hoodie.v - nrm * (near * .014)[:, None]
    # crossing at the throat, strings
    lay = Surface((hoodie.v, hoodie.f), (hd.v, hd.f))
    cream = cloth("#c9bb97", rough=.9, shade=.4, line=0)
    for s_, long in ((1, .235), (-1, .205)):
        top = np.array([s_ * .040, y(1.462), 0])
        pts = np.stack([top + (s_ * .004 * np.sin(t * 5), -long * t, 0) for t in np.linspace(0, 1, 14)])
        c, n, hit = lay.cast(pts + (0, 0, -.5), (0, 0, 1), .7)
        q = c + n * .006
        q[0] = c[0] - n[0] * .004
        for _ in range(4):
            q[1:-1] = q[1:-1] * .5 + (q[:-2] + q[2:]) * .25
        v, f, uv = tube(curve(q, 40), .0034, 7)
        e = q[-1]
        kn = shapes.lathe([(0, .010), (.0055, .007), (.0065, .001), (.0045, -.005), (.0060, -.012), (.0070, -.020), (0, -.021)], e, (0, 1, 0), 10)
        D.add(join("string", [Part("s", v, f), Part("k", *kn)], paint=cream, tris=210, density=1.3, skin=(("spine", 1.0),)))
    # headphones around the neck
    black = plain("#262528", .35, shade=.5, light=.25, line=.0012)
    pad = plain("#1a191b", .7, shade=.4)
    lay = Surface((hd.v, hd.f), (h.verts, D.faces), (hoodie.v, hoodie.f))
    parts, pads = [], []
    for s_ in (1, -1):
        c0 = np.array([s_ * .074, y(1.488), -.140])
        ax = unit(np.array([s_ * .62, -.06, -.78]))
        parts.append(Part("cup", *lathe([(q * 1.14, w) for q, w in [(0, .021), (.030, .021), (.034, .018), (.036, .012), (.0400, .011), (.0425, .006), (.0425, -.004), (.030, -.006)]], c0, ax, 28)))
        pads.append(Part("pad", *lathe([(q * 1.14, w) for q, w in [(.026, -.020), (.034, -.021), (.0405, -.016), (.0425, -.010), (.0405, -.004), (.030, -.003)]], c0, ax, 24)))
    pts = [(.080, 1.530, -.128), (.096, 1.565, -.070), (.100, 1.585, -.005), (.078, 1.600, .055), (.0, 1.604, .082), (-.078, 1.600, .055), (-.100, 1.585, -.005), (-.096, 1.565, -.070), (-.080, 1.530, -.128)]
    pts = np.array([(a, y(b), c) for a, b, c in pts])
    v, f, uv = tube(curve(pts, 50), .010, 10, flat=.45, up=(0, 1, 0))
    parts.append(Part("band", v, f))
    D.add(join("headphones", parts, paint=black, tris=900, density=1.4, skin=(("spine", 1.0),)))
    D.add(join("pads", pads, paint=pad, tris=300, density=1.2, skin=(("spine", 1.0),)))
