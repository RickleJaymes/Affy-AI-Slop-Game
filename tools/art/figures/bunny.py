"""Big Bunny Bar: ears, dreadlocks, pink plate carrier, pads and boots."""
import numpy as np

from heroes.paint import fbm, mix, noise, rgb

from . import geo, hair, shapes
from .dresser import hairline
from .geo import step
from .paint import cloth, drawn, leather, metal, plain, speckle
from .rick import belt, collar_leaf, frame, open_collar
from .shapes import FRONT, UP, Part, Surface, curve, fix, grid, join, laid, lathe, patch, strap, tube, unit
from .shoes import Shoe, polish, rubber

PINK, PLUM, WINE, GOLD = "#c77d8f", "#4b3550", "#7a2f55", "#d9a23a"


def worn(tint="#b98a72", much=.10):
    def dirt(L, col, r):
        col = mix(col, rgb(tint), speckle(L, 75, 4, much) * .5)
        return mix(col, col * .35, speckle(L, 60, 14, much * .8) * .6), r
    return dirt


def dread(points, radius, n=22, sides=6):
    """One lock: a thin rope, uneven, tapering."""
    p = curve(points, n)
    t = np.linspace(0, 1, n)
    k = noise(np.stack([t * 9, 0 * t + points[0][0] * 90, 0 * t + points[0][2] * 70], 1).astype(np.float32), 1.0, 3)
    r = radius * (1 - .35 * t ** 2.5) * (.82 + .36 * k)
    r[-1] *= .35
    v, f, uv = tube(p, r, sides)
    return v, f, uv


def head(D):
    h = D.h
    k = h.head_size
    line = hairline([(-.115, .178), (-.085, .176), (-.066, .168), (-.052, .150), (-.040, .128), (-.030, .108), (-.014, .108), (.0, .110), (.02, .080), (.05, .040), (.09, .022)])

    def under(L):
        q = (L.p - (0, h.head_y, 0)) / k
        return step(line(q) + (fbm(L.p, 200, 3) - .5) * .01, -.002, .008) * hair.not_ear(h, L.p) * .95
    D.flesh("bunny", "#9a5c3a", "#2c1810", feet=False, warm="#8a3a28", brow="#17100e", hairs=.1, freckles=.5, scalp=("#1c1310", under), eye=dict(wide=.52))
    rng = np.random.default_rng(5)
    rows = []
    body = D.thicker([(.8, .030), (1.1, .040), (1.35, .045), (1.6, .012)])[0]
    solid = Surface(body)
    p, n, q = hair.scalp(h, lambda q: line(q) - .002, 138, seed=4)
    golds = []
    for i in range(len(p)):
        x, yy, z = q[i]
        s = np.sign(x) if abs(x) > .006 else rng.choice([-1, 1])
        back = step(q[i:i + 1, 2], -.05, .05)[0]
        front = 1 - back
        # falls away from the parting, over ears and shoulders, then straight down
        start = p[i]
        skull = np.array([s * (.092 + .020 * rng.random()), .10, np.clip(z + .035 + .03 * rng.random(), -.012, .105)]) * k + (0, h.head_y, 0)
        if back > .6 and abs(x) < .06:
            skull = np.array([x * 1.5, .11, .112 + .016 * rng.random()]) * k + (0, h.head_y, 0)
        long = rng.uniform(.40, .60) if back > .35 else rng.uniform(.26, .42)
        side = skull[0] * rng.uniform(1.25, 2.15) + rng.normal(0, .018)
        deep = skull[2] + (.045 if back > .35 else .030) + rng.random() * .035
        if back < .35 and rng.random() < .42:                         # over the front of the shoulder
            deep = -.075 - rng.random() * .03
            side = s * rng.uniform(.105, .150)
        end = np.array([side * rng.uniform(.95, 1.2), skull[1] - long, deep + rng.normal(0, .012)])
        mid = np.array([side, skull[1] - .15, deep * .9])
        crown = start + n[i] * (.016 + .010 * rng.random()) + np.array([s * .012 * (abs(x) < .05), .004, .010])
        over = (crown + skull) / 2 + unit((crown + skull) / 2 - np.array([0, h.head_y + .13 * k, .01])) * .022
        low = (mid + end) / 2 + rng.normal(0, .012, 3) * (1, 0, 1)
        path = curve(np.array([start - n[i] * .003, start + n[i] * .008, crown, over, skull, mid, low, end]), 30)
        w = np.linspace(0, 1, 30)
        ph = rng.random(2) * 6
        path[:, 0] += np.sin(w * 15 + ph[0]) * .011 * w
        path[:, 2] += np.sin(w * 13 + ph[1]) * .010 * w
        path[4:] = solid.above(path[4:], .010 + .012 * rng.random())
        for _ in range(2):
            path[1:-1] = path[1:-1] * .5 + (path[:-2] + path[2:]) * .25
        rad = rng.uniform(.0088, .0116)
        rows.append((path, rad, i))
        if rng.random() < .15:
            golds.append((path, rad, rng.integers(13, 25)))
    # two thin ones framing the face
    for s, a in ((-1, .036), (1, .044)):
        st = np.array([s * .030, .176, -.070]) * k + (0, h.head_y, 0)
        pts = [st, st + (s * .014, .004, -.014), st + (s * .036, -.04, -.012), st + (s * a, -.10, .004), st + (s * a, -.17, .004), st + (s * (a - .006), -.225, -.002)]
        rows.append((np.array(pts), .0052, 500 + s))
    V, F, U, S, at = [], [], [], [], 0
    for path, rad, i in rows:
        v, f, uv = dread(path, rad)
        V.append(v), F.append(f + at), U.append(np.stack([uv[:, 0], uv[:, 1] + i], 1))
        at += len(v)
    v, f, uv = np.concatenate(V), np.concatenate(F), np.concatenate(U)

    def rope(L):
        a, i = L.uv[:, 0], np.floor(L.uv[:, 1])
        rnd = np.modf(np.abs(np.sin(i * 12.9898)) * 43758.5)[0]
        q = L.p
        t = q[:, 1] * 330 + rnd * 40 + np.arctan2(L.n[:, 0], L.n[:, 2]) * 1.0
        twist = np.sin(t)
        col = np.broadcast_to(rgb("#2a1c18"), (len(L), 3)) * (.8 + .5 * rnd)[:, None]
        col = mix(col, rgb("#6b4a38"), step(twist + (noise(q, 160, 3) - .5) * 1.2, .35, .95) * step(L.n[:, 1] * .3 - L.n[:, 2] * .5 + np.abs(L.n[:, 0]) * .3, -.4, .5) * .75)
        col = mix(col, col * .25, step(-twist + (noise(q, 160, 5) - .5), .45, 1.0) * .85)
        col = mix(col, col * .4, np.clip((.6 - L.ao) * 1.6, 0, 1))
        return col, .75, 0.0, twist * .0011

    def sway(pts, skin):
        """The upper ends belong to the head, the ends rest on the back."""
        from . import rig
        w = np.zeros((len(pts), len(rig.BONES)))
        t = step(h.head_y + .09 * k - pts[:, 1], 0, .26)
        w[:, rig.B["head"]], w[:, rig.B["spine"]] = 1 - t, t
        return w
    D.add(Part("dreads", v, f, uv=uv, paint=rope, tris=13500, density=.62, skin=sway, keep=lambda c: np.zeros(len(c), bool)))
    gold = metal(GOLD, rough=.28)
    cuffs = []
    for path, rad, j in golds:
        c = curve(path, 60)
        j = int(j * 2)
        seg = c[j:j + 3]
        cuffs.append(Part("g", *tube(np.stack([seg[0], seg[0] + (seg[2] - seg[0]) * .5, seg[0] + unit(seg[2] - seg[0]) * .017]), rad * 1.30, 8)[:2]))
    D.add(join("cuffs", cuffs, paint=gold, tris=44 * len(cuffs), density=1.0, skin=sway))
    # headband and ears
    a = np.radians(np.linspace(-100, 100, 25))
    q = np.stack([np.sin(a) * .098, .120 + np.cos(a) * .148, -.012 + 0 * a], 1) * k + (0, h.head_y, 0)
    v, f, uv = tube(q, .0095, 8, flat=1.0, up=(0, 0, 1))
    fur = cloth(PINK, rough=.95, shade=.5, tint=(.70, .55, .62), dirt=worn(), sketch=0, light=.3)
    H = (("head", 1.0),)

    def fluff(L):
        col, r, m, hh = fur(L)
        s = noise(L.p, (520, 160, 520), 8)
        inner = step(L.uv[:, 1], .5, .51)
        col = mix(col, rgb("#b04a68") * (.85 + .3 * s)[:, None], inner * .9)
        col = mix(col, col * .55, step(s, .55, .8) * .45)
        return mix(col, 1 - (1 - col) * .7, step(-s, -.38, -.2) * .4), r, m, hh + (s - .5) * .0012
    D.add(Part("headband", v, f, paint=fluff, uv=np.zeros((len(v), 2)), tris=300, skin=H))
    c = q[19]
    D.add(join("band buckle", [Part("b", x, y_) for x, y_ in frame(c + unit(c - np.array([0, h.head_y + .12, -.012])) * .009, unit(c - np.array([0, h.head_y + .12, -.012])), (0, 0, 1), (.026, .030), bar=.005)], paint=gold, tris=170, density=1.4, skin=H))
    for path, wide in (([(-.046, .262, -.012), (-.062, .315, -.008), (-.082, .375, .000), (-.104, .440, .006)], 1.0),
                       ([(.046, .262, -.012), (.070, .312, -.012), (.108, .338, -.018), (.150, .318, -.030), (.176, .262, -.036)], 1.05)):
        c = curve(np.array(path) * k + (0, h.head_y, 0), 26)
        t = np.linspace(0, 1, 26)
        w = .034 * wide * np.sin(np.pi * np.clip(t * .90 + .10, 0, 1)) ** .62 * (.72 + .5 * t * (1.25 - t)) + .002
        T, side, nor = shapes.frames(c, up=(0, 0, 1))
        front = nor if (nor[:, 2].mean() < 0) else -nor
        side = np.cross(T, front)
        m = 20
        ph = np.linspace(0, 2 * np.pi, m, endpoint=False)
        x, z = np.cos(ph), np.sin(ph)
        depth = np.where(z > 0, .20 - .62 * np.exp(-(x / .55) ** 2) * 1.0, .52)                    # hollow in front
        g = c[:, None] + side[:, None] * (x[None] * w[:, None])[:, :, None] + front[:, None] * (z * depth * w[:, None] * .75 + np.where(z > 0, .010 * np.exp(-(x / .55) ** 2), 0))[:, :, None]
        v = g.reshape(-1, 3)
        f = grid(26, m, closed_v=True)
        nn = geo.normals(v, geo.tri(f))                             # the back of the ear has to look backwards
        if (nn * -np.repeat(front, m, 0))[np.tile(z < -.5, 26)].sum() < 0:
            f = shapes.flip(f)
        inn = ((z > .05) & (np.abs(x) < .80)).astype(float)
        uv = np.stack([np.repeat(t, m), np.tile(inn, 26) * np.repeat((t > .06) & (t < .95), m)], 1)
        D.add(Part("ear", v, f, uv=uv, paint=fluff, tris=520, density=1.2, skin=H))
    # hoops
    from .likeness import MIRROR
    e = h.verts[5413]
    for s in (1, -1):
        c = np.array([s * (abs(e[0]) + .016), e[1] - .008, e[2] - .012])
        t = np.linspace(0, 2 * np.pi, 25)
        ring = c + np.stack([s * .004 * (1 - np.cos(t)), -.031 + .031 * np.cos(t), .029 * np.sin(t)], 1)
        D.add(Part("hoop", *tube(ring, .0032, 7, caps=False)[:2], paint=gold, tris=200, density=1.4, skin=H))


def dress(D):
    h, y = D.h, D.y
    head(D)
    look = dict(rough=.86, shade=.55, tint=(.52, .46, .58), ink=.85, light=.16, sketch=.5, deep=.0045)
    gold = metal(GOLD, rough=.28)
    TH = "#8d6a86"

    def camo(L, col):
        k, j = fbm(L.rest, 26, 3, 3), fbm(L.rest, 24, 13, 3)
        col = mix(col, rgb("#5f4461"), step(k, .52, .54))
        return mix(col, rgb("#392a40"), step(j, .55, .57))

    def side(L):
        return np.where((np.abs(L.rest[:, 0]) > h.th[0]) & (L.rest[:, 1] < 1.0), L.rest[:, 2] - .012, 9)
    cargo = cloth(PLUM, pattern=camo, seams=(side, (lambda L: np.where((L.rest[:, 2] < 0) & (L.rest[:, 1] > .84), L.rest[:, 0], 9), .8)), stitch=TH, dirt=worn(), **look)
    bag = cloth(PLUM, stitch=TH, dirt=worn(much=.13), **{**look, "sketch": .2})
    pinkc = cloth(PINK, stitch="#7d4458", rough=.8, shade=.5, tint=(.66, .48, .58), dirt=worn(much=.13), light=.2)
    wine = cloth(WINE, stitch="#a2607f", rough=.85, shade=.55, tint=(.52, .40, .52), ink=.85, light=.16, sketch=.5, dirt=worn(much=.06), seams=(lambda L: np.where((L.arm > .2) & (L.arm < .98), L.a[:, 1] + .010, 9),))
    webbing = cloth("#3a2940", stitch=TH, rough=.7, shade=.4)

    # boots
    s = Shoe(h, length=.285, width=1.10, sole=.036, heel=.012, top=.100, throat=(.041, .058), toe=.074, shaft=.150, shaft_r=(.054, .064))

    def zones(th, u, L, col, r):
        plum = step(u, 1.0, 1.02) * step(np.abs(th), 1.05, 1.08) + step(np.abs(np.abs(th) - .62), .0, .14) * 0
        return mix(col, rgb("#5a3a55"), np.clip((np.abs(th) < .55) * step(u, .5, .52), 0, 1) * .85), r
    capline = lambda th, u, L: np.where(np.abs(th) < 1.2, -L.rest[:, 2] - .132 - .02 * np.cos(th * 1.3), 9)
    quarter = lambda th, u, L: np.where(np.abs(th) > .3, (np.abs(th) - .62) * .05, 9)
    D.add(s.upper(polish("#b76a7c", (capline, quarter), rough=.5, shine=.25, zones=zones, dirt=worn(much=.16)), 860), sides=2)
    D.add(s.bottom(rubber("#4a2f45", line=[(.031, "#7d5270", .002)], dirt=worn()), out=.008, tris=230), sides=2)
    D.add(s.lace(plain("#3b2436", .8), count=4, start=.58, end=.97, half=.020, r=.0025, shaft=4, bow=False, tris=400), sides=2)
    sf = s.surface()
    a = np.radians(np.linspace(0, 360, 26, endpoint=False))
    w = np.stack([np.sin(a), 0 * a, -np.cos(a)], 1)
    c, n, hit = sf.cast(w * .3 + (0, .182, .008), -w, .3)
    st = strap("ankle strap", sf, c, .024, closed=True, n=50, thick=.0035, lift=.002, paint=leather("#5a3a55", stitch="#a2788f"), tris=190, skin=(("shin_r", 1.0),))
    st.v = s.place(st.v)
    D.add(st, sides=2)
    c, n, hit = Surface((st.v, st.f)).cast(s.foot[None] * (1, 0, 1) + (.30, .182, -.030), (-1, 0, 0), .4)
    D.add(join("strap buckle", [Part("b", v, f) for v, f in frame(c[0] + n[0] * .002, n[0], UP, (.026, .026), bar=.0055)], paint=gold, tris=170, density=1.4, skin=(("shin_r", 1.0),)), sides=2)
    D.shoes = [(p.v, p.f) for p in D.parts if p.name in ("shoe", "sole")]
    D.solid += D.shoes

    pants = D.add(D.trousers(cargo, waist=1.046, hem=.222, rise=.0, stack=1.0, ease=(.010, .024, .014), ankle=(.056, .066), stiff=9, bend=1.0, grow=.11, tris=4400, wrinkle=.007))
    legs = laid(pants)
    fall = Surface((pants.v, pants.f))
    line = D.neckline(y(1.495), y(1.552), .003)
    vee = lambda q: np.interp(q, [1.40, 1.45, 1.52], [.0, .024, .050])
    low = D.below(line)
    neck = lambda q: np.where((q[:, 2] < 0) & (q[:, 1] > y(1.40)), np.minimum(np.abs(q[:, 0]) - vee(q[:, 1] - h.hip + .95), low(q)), low(q))
    shirt = D.add(D.top("shirt", wine, lambda q: np.interp(q, [1.05, 1.12], [.005, .010]), y(1.045), .285, neck, tuck=y(1.05), hang=0, frames=20, grow=.055, bend=.8, stiff=9, tris=3600, wrinkle=.005, sleeve_ease=.011))
    body = Surface((shirt.v, shirt.f))
    D.add(D.roll(body, .275, pinkc, width=.066, thick=.009, folds=2), sides=2)
    D.add(open_collar(D, D.body, .066, line, wine, leaf=.042, stand=.030, spread=.6, tilt=0))
    lay = Surface((shirt.v, shirt.f), D.solid[0])
    D.add(collar_leaf(D, lay, [(.036, 1.468), (.052, 1.525), (.062, 1.572), (.092, 1.575), (.106, 1.525), (.090, 1.440)], wine), sides=2)

    # belt with buckle, hip pouches, carabiner
    belt(D, Surface((pants.v, pants.f), (shirt.v, shirt.f)), 1.035, leather("#4a3044", stitch="#8d6a86", rough=.55), gold, width=.044, size=(.040, .036), loops=bag)
    bel = Surface(*[(p.v, p.f) for p in D.parts if p.name in ("belt",)], (pants.v, pants.f))
    for s_ in (1, -1):
        o = unit(np.array([s_ * .84, 0, .54]))
        D.add(*D.pouch(bel, 0, 0, (.092, .105), .034, pinkc, out=o, flap=.045, tris=170, origin=np.array([s_ * .08, y(.985), .02]), back=.25, name="hip pouch"))
        hp = Surface(*[(p.v, p.f) for p in D.parts[-2:]])
        c, n, hit = hp.cast((np.array([s_ * .08, y(.992), .02]) + o * .5)[None], -o, .6)
        D.add(join("snap", [Part("b", v, f) for v, f in frame(c[0] + n[0] * .001, n[0], UP, (.014, .020), bar=.004)], paint=gold, tris=120, density=1.3))
    c, n, hit = bel.cast(np.array([[.088, y(1.02), -.5]]), (0, 0, 1), .6)
    t = np.linspace(0, 2 * np.pi, 21)
    ring = c[0] + n[0] * .009 + np.stack([.013 * np.sin(t), -.030 + .030 * np.cos(t), -.004 * np.sin(t)], 1)
    ring2 = c[0] + n[0] * .010 + np.stack([.011 * np.sin(t), -.082 + .024 * np.cos(t), .003 * np.sin(t)], 1)
    D.add(join("carabiner", [Part("g", *tube(r, .0036, 7, caps=False)[:2]) for r in (ring, ring2)], paint=gold, tris=300, density=1.3, skin=(("hips", .8), ("thigh_r", .2))))

    # pockets on thighs and calves
    out = (1, 0, -.18)
    for part in D.pouch(legs, 0, 0, (.135, .165), .014, bag, out=out, flap=.055, tris=150, origin=(.17, y(.745), .0), back=.15):
        D.add(part, sides=2)
    for part in D.pouch(legs, 0, 0, (.085, .115), .010, bag, out=(1, 0, .05), flap=.042, tris=110, origin=(.17, y(.350), .0), back=.15):
        D.add(part, sides=2)
    # thigh strap on the right, knee pads
    knee = np.array([h.th[0] + (h.th[1] - .505) * np.tan(.05), .505, 0])
    full = Surface((pants.v, pants.f), *[(p.v, p.f) for p in D.parts if p.name.startswith("pouch")])
    a = np.radians(np.linspace(0, 360, 26, endpoint=False))
    w = np.stack([np.sin(a), 0 * a, -np.cos(a)], 1)
    right = Surface(tuple(geo.compact(pants.v, pants.f[(pants.v[pants.f][:, :, 0] > .004).all(1)])))
    lg = np.array([h.th[0] + .012, y(.70), .0])
    c, n, hit = right.cast(w * .35 + lg, -w, .35)
    D.add(strap("thigh strap", Surface(right.meshes[0], *[(p.v, p.f) for p in D.parts if p.name.startswith("pouch") and p.v[:, 0].mean() > 0]), c[hit], .026, closed=True, n=60, thick=.003, lift=.002, paint=webbing, tris=200))
    for dy in (.052, -.052):
        c, n, hit = right.cast(w * .35 + knee + (0, dy, 0), -w, .35)
        D.add(strap("knee strap", right, c[hit], .024, closed=True, n=60, thick=.003, lift=.002, paint=webbing, tris=170), sides=2)
    e = np.linspace(0, 2 * np.pi, 20, endpoint=False)
    egg = [(np.sign(np.cos(t)) * abs(np.cos(t)) ** .75 * (.058 - .006 * (np.sin(t) < 0)), np.sign(np.sin(t)) * abs(np.sin(t)) ** .75 * .088) for t in e]
    kp = Surface(right.meshes[0], *[(p.v, p.f) for p in D.parts if p.name == "knee strap"][:1])
    D.add(patch("knee pad", kp, egg, knee, FRONT, UP, lift=.006, thick=.010, puff=.014, step=.009, back=.25, round_=.004, paint=polish_pad(), tris=260, smooth=14), sides=2)
    shell = Surface(*[(p.v, p.f) for p in D.parts if p.name == "knee pad"][:1])
    for x, dy in ((.034, .058), (-.034, .058), (.030, -.058), (-.030, -.058)):
        c, n, hit = shell.cast(np.array([[knee[0] + x, knee[1] + dy, -.5]]), (0, 0, 1), .6)
        if hit[0]:
            D.add(Part("rivet", *lathe([(0, .003), (.0045, .0022), (.0058, -.001)], c[0], n[0], 10), paint=metal("#8c6a72"), tris=24), sides=2)

    # plate carrier
    carrier(D, shirt, body, pinkc, bag, webbing, gold)
    gloves(D, bag, pinkc)


def polish_pad():
    def paint(L):
        col = np.broadcast_to(rgb("#c98494"), (len(L), 3)) * (.92 + .16 * fbm(L.p, 60, 3))[:, None]
        col = drawn(L, col, shade=.5, line=.0022, ink=.8)
        col = mix(col, col * .5, (1 - step(np.abs(L.edge - .012), .0005, .0016)) * .7)
        col = mix(col, rgb("#8a4a58"), step(noise(L.p, (320, 90, 320), 6), .74, .84) * .8)
        return mix(col, 1 - (1 - col) * .7, step(L.n[:, 1], .15, .5) * .4), .45, 0.0, 0.0
    return paint


def carrier(D, shirt, body, pinkc, bag, webbing, gold):
    h, y = D.h, D.y
    on = Surface((shirt.v, shirt.f), D.body.meshes[0])
    o0 = (0, h.hip - .95, 0)
    cut = [(-.098, 1.430), (.098, 1.430), (.110, 1.40), (.134, 1.30), (.142, 1.24), (.142, 1.100), (.120, 1.070), (-.120, 1.070), (-.142, 1.100), (-.142, 1.24), (-.134, 1.30), (-.110, 1.40)]

    def molle(L):
        yy = L.uv[:, 1]
        return np.where((yy < 1.30) & (np.abs(L.uv[:, 0]) < .13), np.abs(np.mod(yy, .034) - .017) , 9)
    hide = cloth(PINK, stitch="#7d4458", rough=.8, shade=.5, tint=(.66, .48, .58), dirt=worn(much=.15), light=.2, seams=((molle, .7), (lambda L: np.where(L.uv[:, 1] < 1.30, np.abs(np.mod(L.uv[:, 0], .060) - .030), 9), .35)))
    fr = D.add(patch("front plate", on, cut, o0, FRONT, UP, lift=.006, thick=.018, puff=.010, step=.010, back=.30, round_=.005, paint=hide, tris=620, smooth=16))
    bk = D.add(patch("back plate", on, cut, o0, (1, 0, 0), UP, lift=.006, thick=.016, puff=.008, step=.011, back=.30, round_=.005, paint=hide, tris=420, smooth=16))
    plates = Surface((fr.v, fr.f), (bk.v, bk.f), D.trunk(shirt))
    # upper panel with the bunny
    D.add(patch("panel", plates, [(-.082, 1.412), (.082, 1.412), (.090, 1.315), (-.090, 1.315)], o0, FRONT, UP, lift=.001, thick=.004, step=.008, back=.35, paint=cloth("#cf8a9b", stitch="#7d4458", rough=.8, shade=.45, tint=(.66, .48, .58), dirt=worn(much=.1)), tris=90, smooth=3))
    panel = Surface((D.parts[-1].v, D.parts[-1].f))

    def bunny(L):
        x, w = L.uv[:, 0] / .034, L.uv[:, 1] / .034
        col = np.broadcast_to(rgb("#b8687e"), (len(L), 3)).astype(np.float32)
        ell = lambda cx, cy, rx, ry, a=0: np.hypot(((x - cx) * np.cos(a) + (w - cy) * np.sin(a)) / rx, (-(x - cx) * np.sin(a) + (w - cy) * np.cos(a)) / ry) - 1
        face = np.minimum.reduce([ell(0, -.42, .66, .50), ell(-.27, .50, .19, .52, .14), ell(.27, .50, .19, .52, -.14)])
        col = mix(col, rgb("#1e1416"), 1 - step(face, .10, .16))
        col = mix(col, rgb("#ead9cc"), 1 - step(face, -.01, .04))
        col = mix(col, rgb("#cf8494"), 1 - step(np.minimum(ell(-.27, .50, .09, .36, .14), ell(.27, .50, .09, .36, -.14)), -.05, .1))
        eyes = np.minimum(ell(-.25, -.36, .075, .085), ell(.25, -.36, .075, .085))
        mouth = np.minimum(np.abs(np.hypot(x - .08, w + .56) - .08) + (w > -.56) * 9, np.abs(np.hypot(x + .08, w + .56) - .08) + (w > -.56) * 9)
        whisk = np.minimum(np.abs(w + .50 + .12 * np.abs(x)), np.abs(w + .62 - .02 * np.abs(x))) + ((np.abs(x) < .42) | (np.abs(x) > .85)) * 9
        ink = np.minimum(np.minimum(eyes * .2, ell(0, -.50, .055, .04) * .2), np.minimum(mouth, whisk) - .022)
        col = mix(col, rgb("#1e1416"), 1 - step(ink, .0, .02))
        return drawn(L, col, shade=.3), .8, 0.0, 0.0
    D.add(patch("bunny patch", panel, [(-.040, -.036), (.040, -.036), (.040, .038), (-.040, .038)], (0, y(1.366), 0), FRONT, UP, lift=.0005, thick=.0028, step=.006, back=.35, paint=bunny, tris=40, density=2.2, smooth=2))
    # shoulder straps, padded, with gold buckles
    pts = np.array([(.072, 1.405, -.20), (.082, 1.46, -.15), (.092, 1.520, -.07), (.094, 1.55, .0), (.088, 1.52, .07), (.078, 1.44, .15), (.074, 1.38, .19)]) + (0, h.hip - .95, 0)
    D.add(strap("web", plates, D.path(plates, pts), .030, n=60, thick=.003, lift=.003, paint=webbing, tris=180), sides=2)
    web = Surface(*[(p.v, p.f) for p in D.parts[-2:]], (shirt.v, shirt.f))
    D.add(strap("shoulder pad", web, D.path(web, pts)[12:58], .056, n=50, thick=.010, lift=.003, paint=pinkc, tris=240), sides=2)
    c, n, hit = web.cast(np.array([[.074, y(1.425), -.6]]), (0, 0, 1), .7)
    D.add(join("strap buckle", [Part("b", v, f) for v, f in frame(c[0] + n[0] * .004, n[0], UP, (.040, .034), bar=.0065, thick=.006)], paint=gold, tris=200, density=1.4), sides=2)
    # cummerbund: two bands around the waist
    a = np.radians(np.linspace(0, 360, 44, endpoint=False))
    w = np.stack([np.sin(a), 0 * a, -np.cos(a)], 1)
    for yy in (1.205, 1.135):
        c, n, hit = plates.cast(w * .5 + (0, y(yy), .01), -w, .5)
        D.add(strap("cummerbund", plates, c[hit], .046, closed=True, n=100, thick=.006, lift=.002, paint=pinkc, tris=360))
    bands = Surface((fr.v, fr.f), *[(p.v, p.f) for p in D.parts if p.name == "cummerbund"])
    for x, paint, tall in ((.108, pinkc, .098), (.038, bag, .112), (-.034, bag, .112), (-.104, pinkc, .098)):
        ps = D.pouch(bands, 0, 0, (.062, tall), .026, paint, out=unit(np.array([x * 2.2, 0, -1.])), flap=.040, tris=150, origin=np.array([x, y(1.155), 0]), back=.35, name="mag pouch")
        D.add(*ps)
        mp = Surface(*[(p.v, p.f) for p in ps])
        o = unit(np.array([x * 2.2, 0, -1.]))
        c, n, hit = mp.cast((np.array([x, y(1.170), 0]) + o * .5)[None], -o, .7)
        if hit[0]:
            D.add(Part("snap", *lathe([(0, .003), (.005, .0026), (.0065, -.001)], c[0], n[0], 10), paint=gold, tris=28, density=1.3))


def gloves(D, bag, pinkc):
    """Fingerless gloves with a padded back and a wrist strap."""
    from . import cloth as sewing, human
    h = D.h
    W = D.wear
    wr = h.wrist
    keep = (W.arm > .9) & (W.a[:, 1] < wr + .055) & (W.v[:, 0] > 0)
    v, f, arm, a = W.shell(keep, .0022, 1, 2)
    end = lambda a: a[:, 1] - (wr - np.where(a[:, 2] < -.045 * h.hands, .070, .118) * h.hands)
    v, f, arm, a = sewing.cut(v, f, end(a), arm, a)
    v, f, arm, a = sewing.cut(v, f, wr + .035 - a[:, 1], arm, a)
    D.add(shapes.thicken(Part("glove", v, f, a=a, arm=arm, paint=bag, tris=1100, density=1.4, rest=v.copy()), .0012, .01), sides=2)
    g = Surface((D.parts[-2].v, D.parts[-2].f))
    p0 = h.arm_point(np.array([[0, wr - .060 * h.hands, 0]]))[0]
    d = lambda q: unit((h.arm_point(np.array([q], float)) - h.arm_point(np.zeros((1, 3))))[0])
    out, up = d([1., 0, 0]), d([0, 1., 0])
    r = np.cross(up, out)
    D.add(patch("glove pad", g, [(-.028, -.026), (.028, -.026), (.026, .022), (-.026, .022)], p0, r, up, lift=.0005, thick=.004, puff=.002, step=.006, back=.08, paint=pinkc, tris=60, density=1.4, smooth=4), sides=2)
    D.add(D.roll(Surface((h.verts, D.faces)), -wr - .012, bag, width=.034, thick=.006, folds=1, name="wrist strap", tris=170), sides=2)
