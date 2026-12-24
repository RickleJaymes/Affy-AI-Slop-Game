"""Affy: backwards cap, moustache, oily coveralls, leather suspenders, tools."""
import numpy as np

from heroes.paint import fbm, mix, noise, rgb

from . import cloth as sewing, geo, hair, shapes
from .dresser import hairline
from .geo import step
from .paint import blot, cloth, drawn, leather, metal, plain, speckle
from .rick import collar_leaf, frame, open_collar
from .shapes import FRONT, UP, Part, Surface, curve, join, laid, lathe, patch, strap, tube, unit
from .shoes import Shoe, polish, rubber


def oil(L, col, r):
    """Years under cars."""
    a = blot(L, 10, 3, .62)
    col = mix(col, mix(col, rgb("#4a3a2c"), .75), a * .85)
    b = blot(L, 17, 9, .42)
    col = mix(col, col * .32, b * .8)
    s = speckle(L, 70, 5, .13)
    col = mix(col, rgb("#8a5c38"), s * .75)
    line = 1 - step(np.abs(fbm(L.rest, 22, 15, 3) - .5), .0015, .005)
    col = mix(col, rgb("#8d6440"), line * step(fbm(L.rest, 6, 16), .5, .6) * .6)
    return mix(col, col * .25, speckle(L, 95, 25, .08) * .8), r - b * .3


def camo(L, col):
    k, j = fbm(L.rest, 30, 3, 3), fbm(L.rest, 26, 14, 3)
    col = mix(col, rgb("#5a4b3b"), step(k, .52, .535))
    col = mix(col, rgb("#25211f"), step(j, .54, .555))
    return mix(col, rgb("#7a5a3c"), speckle(L, 150, 6, .16) * .8)


def head(D):
    h = D.h
    line = hairline([(-.115, .186), (-.085, .184), (-.066, .176), (-.052, .160), (-.040, .130), (-.030, .094), (-.014, .092), (.0, .10), (.02, .080), (.05, .030), (.09, .012)])
    at = lambda p: (p - (0, h.head_y, 0)) / h.head_size

    def beard(L):
        q = at(L.p)
        x, y, z = np.abs(q[:, 0]), q[:, 1] + (fbm(L.p, 90, 21) - .5) * .02, q[:, 2]
        top = np.interp(z, [-.10, -.08, -.05, -.02, .0], [.045, .050, .065, .090, .10])
        return step(top - y, -.004, .010) * step(y, -.03, .0) * step(-z, -.012, .01) * .55
    D.flesh(feet=False, name="affy", tone="#cf8f72", iris="#7d8c94", warm="#b54e3c", brow="#4a3020", hairs=.9, stubble=beard, freckles=.5, sock=("#6b6152", .16))
    rng = np.random.default_rng(14)
    # hair that the cap lets out
    p, n, q = hair.scalp(h, line, 620, seed=2)
    L = hair.Locks()
    for i in range(len(p)):
        x, y, z = q[i]
        if y > rim(z) - .010 and not (z < -.03 and abs(x) < .034 and y > .200):
            continue
        front = z < -.03 and y > .19
        lean = np.array([np.sign(x) * .25 + rng.normal(0, .3), .1 if front else -1.3, (.9 if front else .55)]) + rng.normal(0, .25, 3)
        long = .016 if front else (.016 if z < -.008 else rng.uniform(.026, .046))
        L.add(*hair.coil(p[i] - n[i] * .002, n[i], long, lean, rng.uniform(.0015, .004), rng.uniform(.4, .9), rng.uniform(.0026, .0040), rng, steps=22, taper=.2))
    base = hair.head_shape(h, lambda q: line(q) - .006, lambda q: .005 + 0 * q[:, 1])
    D.add(hair.melt("hair", L, h, "#3f2616", tip="#7a4c2c", tris=5200, voxel=.0027, base=base, gloss=.6, strands=6))
    # moustache
    lip = lambda q: np.minimum(np.minimum(np.minimum(.084 - .45 * np.abs(q[:, 0]) - q[:, 1], q[:, 1] - .064 + .55 * np.abs(q[:, 0])), .041 - np.abs(q[:, 0])), -.05 - q[:, 2])
    p, n, q = hair.scalp(h, lip, 210, seed=3)
    L = hair.Locks()
    for i in range(len(p)):
        lean = np.array([np.sign(q[i, 0]) * 1.3, -1.2, -.05]) + rng.normal(0, .22, 3)
        L.add(*hair.coil(p[i], n[i] * .6 + np.array([0, .1, -.2]), .013 * rng.uniform(.8, 1.2), lean, .0008, .7, rng.uniform(.0016, .0022), rng, steps=14, taper=.4))
    base = hair.head_shape(h, lip, lambda q: .0045 + 0 * q[:, 1])
    D.add(hair.melt("moustache", L, h, "#4a2c18", tip="#94623a", tris=900, voxel=.0017, base=base, gloss=.5, strands=4, shade=.3, density=2.0))
    cap(D)


def rim(z):
    """Lower edge of the cap by depth (head space)."""
    return np.interp(z, [-.10, -.06, -.02, .03, .07, .11], [.180, .176, .170, .150, .128, .112])


def cap(D):
    h = D.h
    W = D.wear
    k = h.head_size
    hs = lambda p: (p - (0, h.head_y, 0)) / k
    q = hs(W.v)
    keep = (q[:, 1] > .085) & (W.arm < .5) & hair.not_ear(h, W.v)
    keep &= ~((q[:, 1] < .150) & (np.abs(q[:, 0]) > .055) & (q[:, 2] < .05))
    ease = .014 + .013 * step(q[:, 1], .17, .24)
    v, f, _, _ = W.shell(keep, ease * k, 12, 2)
    for _ in range(2):
        v = D.body.above(v, .0125 * k)
        e_ = geo.edges(f)
        v = v * .6 + geo.spread(v, e_, len(v)) * .4
    v = D.body.above(v, .0125 * k)
    v, f = sewing.cut(v, f, hs(v)[:, 1] - rim(hs(v)[:, 2]))
    e = lambda p: np.hypot(p[:, 0] / .044, (p[:, 1] - rim(p[:, 2]) - .010) / .052) - 1               # the opening
    v2, f2 = sewing.cut(v, f, np.where(hs(v)[:, 2] < -.02, e(hs(v)) * .04, 1))
    cloth_ = cloth("#3b342e", rough=.9, pattern=camo, stitch="#6d6152", stitch_at=.005, shade=.5, sketch=0,
                   seams=(lambda L: np.abs(np.sin(np.arctan2(L.p[:, 0], L.p[:, 2] - .01) * 3 + np.pi / 2)) * .03 + (1 - step(L.p[:, 1], h.head_y + .15 * k, h.head_y + .16 * k)) * 9,))
    D.add(shapes.thicken(Part("cap", v2, f2, paint=cloth_, tris=1500, density=1.3, skin=(("head", 1.0),)), .003, .02))
    full = Surface((v, f))
    # adjusting strap across the opening
    a = np.linspace(-.062, .062, 15)
    pts = np.stack([a, .186 + 0 * a, -.4 + 0 * a], 1) * k + (0, h.head_y, 0)
    c, n, hit = full.cast(pts, (0, 0, 1), .6)
    D.add(strap("cap strap", full, c, .017, n=40, thick=.003, lift=.001, paint=leather("#2c2624", rough=.6, stitch="#6d6152"), tris=150, density=1.3, skin=(("head", 1.0),)))
    for x in (-.03, -.015, 0, .015, .03):
        s = Surface((D.parts[-1].v, D.parts[-1].f)) if x == -.03 else s
        c, n, hit = s.cast(np.array([[x * k, h.head_y + .186 * k, -.4]]), (0, 0, 1), .6)
        if hit[0]:
            D.add(Part("rivet", *lathe([(0, .001), (.0022, .0008), (.0026, -.001)], c[0], n[0], 8), paint=metal("#8d8478"), tris=14, skin=(("head", 1.0),)))
    # brim over the neck
    u = np.linspace(-1, 1, 31)
    ang = u * 1.12
    o = np.stack([np.sin(ang) * .3, 0 * ang, np.cos(ang) * .3], 1) * k
    z = np.cos(ang) * .10
    c, n, hit = full.cast(o + (0, h.head_y, 0) + np.stack([0 * z, (rim(z) + .004) * k, 0 * z], 1), -unit(o), .4)
    near = full.near(np.stack([np.sin(ang) * .08, 0 * ang + h.head_y / k + rim(z), np.cos(ang) * .10], 1) * k)[0]
    c = np.where(hit[:, None], c, near)
    w = np.linspace(0, 1, 13)
    way = unit(np.stack([np.sin(ang) * .45, -.62 + 0 * ang, .80 * np.cos(ang * .6)], 1))
    long = .078 * (1 - np.abs(u) ** 3.2) ** .6 + .002
    g = c[:, None] + way[:, None] * (long[:, None] * w)[:, :, None] * k + np.array([0, -1, 0]) * (np.abs(u)[:, None] ** 2 * w[None] * .014 * k)[:, :, None] - unit(o)[:, None] * .004
    v = g.reshape(-1, 3)
    f = shapes.grid(31, 13)
    fn = np.cross(v[f[:, 1]] - v[f[:, 0]], v[f[:, 3]] - v[f[:, 0]])
    f = shapes.flip(f) if fn[:, 1].sum() < 0 else f
    edge = (1 - np.tile(w, 31)) * np.repeat(long, 13)
    rows = lambda L: np.abs(np.mod(L.edge, .009) - .0045) + (L.edge > .05) * 9
    D.add(shapes.thicken(Part("brim", v, f, edge=edge, paint=cloth("#3b342e", rough=.9, pattern=camo, seams=((rows, .5),)), tris=420, density=1.3, skin=(("head", 1.0),)), .004, .08))
    c, n, hit = full.cast(np.array([[0, h.head_y + .186 * k, .5]]), (0, 0, -1), .6)
    D.add(patch("badge", full, [(0, .021), (-.022, .010), (-.022, -.010), (0, -.021), (.022, -.010), (.022, .010)], c[0], (1, 0, 0), UP, lift=.0005, thick=.0025, step=.005, paint=leather("#4b4036", stitch="#8d7a5e"), tris=40, density=1.5, skin=(("head", 1.0),)))


def tool(D, p, up, kind, tint="#8f9398"):
    """A wrench or screwdriver sticking out of a pocket: p = where it leaves the pocket."""
    up = unit(np.asarray(up, float))
    if kind == "wrench":
        v, f, _ = tube(np.stack([p - up * .03, p + up * .035]), .0045, 8, flat=.45)
        a = [Part("t", v, f)]
        ring = [p + up * .045 + unit(np.cross(up, (0, 0, 1))) * np.cos(t) * .009 + up * np.sin(t) * .009 for t in np.linspace(-.9, 4.0, 14)]
        a.append(Part("t", *tube(np.array(ring), .0036, 6)[:2]))
        return D.add(join("tool", a, paint=metal(tint, rough=.35), tris=120, density=1.2, skin=D.stick))
    v, f, _ = tube(np.stack([p - up * .03, p, p + up * .008, p + up * .034, p + up * .040]), [.0065, .0065, .0085, .0085, .005], 8)
    return D.add(Part("tool", v, f, paint=plain(tint, .4), tris=60, skin=D.stick))


def dress(D):
    h, y = D.h, D.y
    head(D)
    NAVY = "#36425a"
    look = dict(rough=.88, shade=.55, tint=(.50, .50, .56), ink=.9, light=.14, sketch=.55, deep=.0045)
    TH = "#8f8067"

    def side(L):
        return np.where((np.abs(L.rest[:, 0]) > h.th[0]) & (L.arm < .5) & (L.rest[:, 1] < 1.0), L.rest[:, 2] - .012, 9)

    def middle(L):
        return np.where((L.rest[:, 2] < 0) & (L.arm < .5) & (L.rest[:, 1] > .80), L.rest[:, 0] + .014, 9)

    def yoke(L):
        return np.where((L.rest[:, 2] > 0) & (L.arm < .3), L.rest[:, 1] - y(1.43), 9)

    def armhole(L):
        return np.where((L.arm > .2) & (L.arm < .98), L.a[:, 1] + .015, 9)

    def knee(L):
        return np.where((L.rest[:, 1] < .6) & (L.rest[:, 2] < .02), np.minimum(np.abs(L.rest[:, 1] - .56), np.abs(L.rest[:, 1] - .36)), 9)
    work = cloth(NAVY, stitch=TH, seams=(side, middle, yoke, armhole, (knee, .7)), dirt=oil, **look)
    bare = cloth(NAVY, stitch=TH, dirt=oil, **look)

    # boots
    def mud(L, col, r):
        k = step(fbm(L.p, 38, 5) + (.10 - L.p[:, 1]) * 1.6, .48, .62)
        return mix(col, rgb("#6b5641") * (.8 + .4 * fbm(L.p, 120, 6))[:, None], k * .65), np.where(k > .5, .9, r)
    s = Shoe(h, length=.315, width=1.14, sole=.036, heel=.014, top=.108, throat=(.045, .062), toe=.080, shaft=.075, shaft_r=(.052, .062))
    capline = lambda th, u, L: np.where(np.abs(th) < 1.2, -L.rest[:, 2] - .150 - .02 * np.cos(th * 1.3), 9)
    quarter = lambda th, u, L: np.where(np.abs(th) > .45, (np.abs(th) - 1.0 - .9 * (1 - u).clip(0)) * .05, 9)
    D.add(s.upper(polish("#5b4029", (capline, quarter), rough=.55, shine=.22, dirt=mud), 820), sides=2)
    D.add(s.bottom(rubber("#33271d", dirt=mud, line=[(.030, "#7a6246", .002)]), out=.008, tris=230), sides=2)
    D.add(s.lace(plain("#3a2a1b", .8), count=5, start=.55, end=.97, half=.022, r=.0026, shaft=0, bow=False, tris=300), sides=2)
    D.shoes = [(p.v, p.f) for p in D.parts if p.name in ("shoe", "sole")]
    D.solid += D.shoes

    pants = D.add(D.trousers(work, waist=1.065, hem=.092, rise=.012, stack=1.0, ease=(.020, .034, .026), ankle=(.062, .074), stiff=9, bend=1.0, grow=.11, tris=4700, wrinkle=.007, frames=26))
    line = D.neckline(y(1.505), y(1.556), .003)
    tee_line = D.neckline(y(1.488), y(1.546), -.004)
    tee = D.add(D.top("tee", cloth("#b09a72", rough=.9, dirt=oil, shade=.45), .0045, y(1.30), None, D.below(tee_line), still=True, tris=700, wrinkle=.001, extra=(lambda q, arm, a: np.where(arm > .1, -1, 1),)))
    vee = lambda q: np.interp(q, [1.38, 1.44, 1.52], [.0, .026, .058])
    low = D.below(line)
    neck = lambda q: np.where((q[:, 2] < 0) & (q[:, 1] > y(1.38)), np.minimum(np.abs(q[:, 0] + .008) - vee(q[:, 1] - h.hip + .95), low(q)), low(q))
    shirt = D.add(D.top("shirt", work, lambda q: np.interp(q, [1.05, 1.12, 1.3], [.012, .026, .020]), y(1.045), .230, neck, tuck=y(1.055), hang=0, frames=24, grow=.085, bend=1.0, stiff=9, tris=5200, wrinkle=.007, sleeve_ease=.014, pad=.006))
    body = Surface((shirt.v, shirt.f))
    on = laid(shirt)
    D.add(D.roll(body, .222, bare, width=.062, thick=.010, folds=2), sides=2)
    # waistband
    ang = np.radians(np.linspace(0, 360, 48, endpoint=False))
    way = np.stack([np.sin(ang), 0 * ang, -np.cos(ang)], 1)
    both = Surface((pants.v, pants.f), (shirt.v, shirt.f))
    c, n, hit = both.cast(way * .5 + (0, y(1.052), .01), -way, .5)
    band = D.add(strap("waistband", Surface(D.thicker([(.9, .018), (1.2, .018)])[0]), c, .046, closed=True, n=110, thick=.004, lift=.010, paint=bare, tris=520))
    bs = Surface((band.v, band.f))
    # collar: open, laid down
    D.add(open_collar(D, D.body, .066, line, bare, leaf=.046, stand=.028, spread=.7, tilt=0))
    lay = Surface((shirt.v, shirt.f), (tee.v, tee.f), D.solid[0])
    D.add(collar_leaf(D, lay, [(.050, 1.470), (.062, 1.53), (.070, 1.588), (.104, 1.590), (.122, 1.535), (.116, 1.440), (.086, 1.448)], bare, lift=.006), sides=2)
    # chest pockets
    for side_ in (1, -1):
        D.add(*D.pouch(on, side_ * .098, 1.315, (.100, .118), .004, bare, flap=.040, tris=90, round_=.001))
    c, n, hit = body.cast(np.array([[-.120, y(1.245), -.6]]), (0, 0, 1), .7)

    def label(L):
        u, w = L.uv[:, 0], L.uv[:, 1]
        col = mix(np.broadcast_to(rgb("#cfc6b4"), (len(L), 3)), rgb("#9a2f28"), step(w, .003, .0035))
        ink = (np.abs(np.mod(w + .012, .006) - .003) < .0010) & (np.abs(u) < .010) & (np.modf(u * 260)[0] % 1 < .75)
        col = mix(col, rgb("#1d1a1a"), ink * .9)
        return oil(L, drawn(L, col), .8)[0], .8, 0.0, 0.0
    D.add(patch("label", Surface((shirt.v, shirt.f), *[(q.v, q.f) for q in D.parts if q.name.startswith("pouch")]), [(-.014, -.019), (.014, -.019), (.014, .019), (-.014, .019)], (-.120, y(1.285), 0), FRONT, UP, lift=.0005, thick=.0015, step=.004, back=.3, paint=label, tris=24, density=2.0))
    D.stick = (("spine", 1.0),)
    pk = Surface((shirt.v, shirt.f), *[(q.v, q.f) for q in D.parts if q.name.startswith("pouch")])
    for x, tint in ((-.075, "#a03328"), (-.090, "#23242a"), (-.103, "#23242a")):
        c, n, hit = pk.cast(np.array([[x, y(1.378), -.6]]), (0, 0, 1), .7)
        v, f, _ = tube(np.stack([c[0] + (0, -.03, -.001), c[0] + (0, .012, -.004), c[0] + (0, .017, -.004)]), [.0038, .0038, .003], 8)
        D.add(Part("pen", v, f, paint=plain(tint, .35), tris=36, skin=D.stick))
    # suspenders: over the shoulders, Y at the back
    hide = leather("#4a3222", rough=.5, wear=.35, stitch="#a07a4c")
    over = Surface((shirt.v, shirt.f), *[(q.v, q.f) for q in D.parts if q.name.startswith(("pouch", "shirt collar", "waistband"))])
    pts = np.array([(.092, 1.040, -.17), (.094, 1.14, -.19), (.096, 1.25, -.19), (.098, 1.36, -.18), (.104, 1.46, -.13), (.110, 1.53, -.06), (.108, 1.555, .01), (.096, 1.52, .08), (.074, 1.44, .13), (.045, 1.34, .15), (.012, 1.245, .15)])
    pts[:, 1] += h.hip - .95
    sus = strap("suspender", over, D.path(over, pts), .034, n=90, thick=.004, lift=.003, paint=hide, tris=330)
    D.add(sus, sides=2)
    steel = metal("#a9a59c", rough=.35)
    pts = np.array([(0, 1.262, .2), (0, 1.18, .2), (0, 1.10, .2), (0, 1.045, .2)]) + (0, h.hip - .95, 0)
    D.add(strap("suspender", over, pts, .036, n=30, thick=.0045, lift=.004, paint=hide, tris=110))
    c, n, hit = Surface((D.parts[-1].v, D.parts[-1].f), (sus.v, sus.f)).cast(np.array([[0, y(1.248), .6]]), (0, 0, -1), .7)
    D.add(patch("yoke", Surface((D.parts[-1].v, D.parts[-1].f), (sus.v, sus.f), (shirt.v, shirt.f)), [(-.032, .030), (.032, .030), (.018, -.034), (-.018, -.034)], c[0], (1, 0, 0), UP, lift=.001, thick=.004, step=.006, paint=hide, tris=60))
    ss = Surface((sus.v, sus.f))
    for yy, size in ((1.335, (.040, .030)), (1.085, (.022, .026))):
        c, n, hit = ss.cast(np.array([[.096, y(yy), -.6]]), (0, 0, 1), .7)
        D.add(join("buckle", [Part("b", v, f) for v, f in frame(c[0] + n[0] * .002, n[0], UP, size)], paint=steel, tris=170, density=1.5), sides=2)
    c, n, hit = bs.cast(np.array([[.093, y(1.045), -.6]]), (0, 0, 1), .7)
    D.add(Part("button", *lathe([(0, .004), (.007, .0036), (.009, .002), (.009, -.002)], c[0] + n[0] * .003, n[0], 12), paint=metal("#b08d4a"), tris=36), sides=2)

    # back pockets, rag, tools
    legs = laid(pants)
    fall = Surface((pants.v, pants.f))
    out = unit(np.array([.42, 0, .91]))
    for side_ in (1, -1):
        o = out * (side_, 1, 1)
        D.add(*D.pouch(legs, 0, 0, (.115, .135), .004, bare, out=o, tris=90, round_=.001, origin=np.array([side_ * .072, y(.905), 0]) + o * .06, back=.25))
    for side_, off, kind, tint in ((1, -.030, "wrench", "#8f9398"), (1, -.012, "driver", "#9a3128"), (-1, .0, "wrench", "#8f9398"), (-1, .020, "driver", "#b0752e"), (-1, -.022, "wrench", "#7f8388")):
        o = out * (side_, 1, 1)
        D.stick = (("hips", 1.0),)
        r = np.cross(UP, o)
        c, n, hit = fall.cast((np.array([side_ * .072, y(.972), 0]) + r * off + o * .5)[None], -o, .7)
        tool(D, c[0] + n[0] * .008, UP + r * .12, kind, tint)
    o = unit(np.array([.75, 0, .66]))
    r = np.cross(UP, o)
    c, n, hit = fall.cast(np.stack([np.array([.090, y(.978), 0]) + r * t + o * .5 for t in np.linspace(-.024, .024, 7)]), -o, .7)
    rag = D.add(D.hang("rag", c + n * .012, [.16, .20, .255, .22, .19], cloth("#8c2f34", rough=.9, dirt=oil, shade=.5, sketch=.4), folds=.014, waves=2.5, n=20, m=24, tris=620, still=True, out=.012, thick=.003))
    rag.v = fall.above(rag.v, .006)
    rag.skin = (("hips", .65), ("thigh_r", .35))
    # tool pouch on the left thigh
    o = unit(np.array([-.985, 0, .17]))
    tan = leather("#6a4b30", rough=.6, stitch="#b08a58", wear=.4)
    D.add(*D.pouch(legs, 0, 0, (.105, .165), .016, tan, out=o, tris=160, origin=np.array([-.20, y(.755), .02]), back=.15))
    D.stick = (("thigh_l", 1.0),)
    r = np.cross(UP, o)
    for off, kind, tint in ((-.026, "wrench", "#8f9398"), (.0, "driver", "#9a3128"), (.022, "wrench", "#9b9ea2")):
        c, n, hit = fall.cast((np.array([0, y(.838), .02]) + r * off + o * .5)[None], -o, .7)
        tool(D, c[0] + n[0] * .012, UP, kind, tint)
