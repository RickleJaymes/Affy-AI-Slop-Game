"""Hair, beards and hats of each person. Every function prepares the strands once and returns layers(f, h, skull)."""
import numpy as np

from sdf import *

from .cloth import fabric, metal, scuffed, shell
from .hair import *
from .paint import Layer, fbm, mix, noise, ramp, rgb


def cap_of(h, grow, line, lump=0.0, seed=0):
    """Closed shell of short hair on the skull above a hairline."""
    d = ellipsoid(h, (0, .1605, .0175), (.0755 + grow, .0965 + grow, .0975 + grow))
    if lump:
        d = d - lump * noise(h, 70, seed)
    return smax(d, -line * .8, .005)


def on_face(s, skull, h, thick, zone, strand=.002, scale=(420, 60, 420), seed=4):
    """Beard: the face pushed out where `zone` is high."""
    n = noise(h + (noise(h, 45, 8)[:, None] - .5) * .01, scale, seed) + .5 * noise(h, np.array(scale) * .45, seed + 1)
    thick = thick * (1 - .72 * ramp(h[:, 1], .066, .095))                    # trimmed short toward the ears
    return skull * s.head - thick * zone + .004 * (zone < .12) + strand * (1.0 - n) * (zone > .1)


def tufts(roots, tips, n, radius, seed=0, sag=.004, spread=.0025, thin=.35):
    """Strands from random points along one line to the matching points of another (moustaches, fringes)."""
    rng = np.random.default_rng(seed)
    out = []
    roots, tips = np.asarray(roots, float), np.asarray(tips, float)
    along = lambda q, t: np.array([np.interp(t, np.linspace(0, 1, len(q)), q[:, i]) for i in range(3)])
    for i in range(n):
        t = np.clip((i + rng.uniform(0, 1)) / n, 0, 1)
        a, b = along(roots, t) + rng.normal(0, spread * .5, 3), along(tips, t) + rng.normal(0, spread, 3)
        mid = (a + b) / 2 + np.array([0, sag * .4, -sag])
        out.append(path([a, mid, b], radius * rng.uniform(.75, 1.2), .4, (1, thin)))
    return out


def mirrored(paths):
    return paths + [(p * (-1, 1, 1), r) for p, r in paths]


def affy(s):
    line = lambda p: hairline(p, 0.199, .118, .03)
    front = lambda p: np.where((p[:, 2] < .01) & (p[:, 1] > .16) | (p[:, 1] < .15) & (p[:, 2] > -.02), 1, -1) * np.where(line(p) > 0, 1, -1)
    back = lambda p: np.array([-.55, .25, 1.0]) if p[1] > .17 else np.array([0, -.8, .6])
    top = Locks(waves(1500, lambda p: np.minimum(line(p), np.where((p[:, 2] < -.052) & (p[:, 1] > .175), 1, -1)), back, .046, .0026, .017, .0025, 1, .5, .16, .3, lambda p: 1.0))
    low = Locks(waves(900, lambda p: np.minimum(line(p), np.where((p[:, 1] < .205), 1, -1)), back, .03, .0028, .005, .002, 2, .5, .2, .3))
    st = Locks(mirrored(tufts([(.0005, .0835, -.0965), (.012, .0815, -.094), (.024, .078, -.0865)], [(.010, .0705, -.1005), (.026, .066, -.093), (.0385, .0605, -.079)], 95, .0021, 3, .0045, .0016)))
    skin = paint_locks(top, "#5b3d28", "#8a6242", .5)
    short, tash = paint_locks(low, "#553823", "#7d5637", .6), paint_locks(st, "#6b4426", "#b98350", .55)
    panels = [rgb("#cdbb9f"), rgb("#6d2d27"), rgb("#c6b295"), rgb("#702f28"), rgb("#5f2722"), rgb("#4c211d")]

    def dome(h):
        q = h @ rot("x", .0)
        return ellipsoid(q, (0, .166, .024), (.0850, .1010, .1050))

    def caplines(h):
        a = np.mod(np.arctan2(h[:, 0], h[:, 2] - .024) + np.pi / 6, np.pi / 3) - np.pi / 6
        r = np.hypot(h[:, 0], h[:, 2] - .024)
        return np.abs(a - np.pi / 6 * np.sign(a)) * r

    def patchwork(look):
        h = look.head
        i = np.floor((np.arctan2(h[:, 0], h[:, 2] - .024) + np.pi) / (np.pi / 3) + .0).astype(int) % 6
        col = np.stack(panels)[i]
        brim = h[:, 1] < .19 - h[:, 2] * .62 + .002
        col = np.where((brim & (h[:, 2] > .1))[:, None], rgb("#5a2520"), col)
        base = fabric("#ffffff", .1, .22, .0, ink=.55, stains=(("#2a1a14", .85, 24, 5), ("#6d3a22", .6, 30, 9)))(look)[0]
        col = col * base
        d = caplines(h)
        col = col * (1 - .6 * np.exp(-(d / .0014) ** 2))[:, None]
        col = mix(col, np.clip(col * 1.5 + .05, 0, 1), np.exp(-((d - .005) / .001) ** 2) * (np.sin(h[:, 1] * 900) > -.2) * .6)
        return col, .85, 0.0

    def layers(f, h, skull):
        H = s.head
        t, _ = top.nearest(h)
        l, _ = low.nearest(h)
        edge = h[:, 1] - (.192 - h[:, 2] * .62)
        out_ = dome(h)
        hat = smax(np.maximum(out_, -(out_ + .0045)), -edge, .002) + .0012 * np.exp(-(caplines(h) / .0025) ** 2)
        band = smax(np.abs(out_ + .0005) - .0035, np.abs(edge - .008) - .008, .002)
        q = h - v(0, .128, .118)
        q = q @ rot("x", -.62)
        bill = np.maximum(np.abs(q[:, 1] + q[:, 0] ** 2 * 4.2) - .0028, np.maximum(np.hypot(q[:, 0] * .92, np.maximum(q[:, 2], 0) * .92) - .078, -q[:, 2] - .02))
        knob = ellipsoid(h, (0, .271, .026), (.009, .0045, .009))
        L = [Layer(np.min(np.stack([hat, band, bill, knob]), 0) * H, patchwork, bind="head")]
        L.append(Layer(t * H, skin, bind="head"))
        L.append(Layer(np.minimum(l, cap_of(h, .0015, line(h))) * H, short, bind="head"))
        if skull is not None:
            L.append(Layer(st.nearest(h)[0] * H, tash, bind="head"))
        return L
    return layers


def curly(s, color, tip, n, coil, tube, lift, line, seed=0, puff=lambda p: 1.0, gloss=.42, turns=1.7):
    locks = Locks(curls(n, line, coil, tube, lift, turns, seed, puff))
    return locks, paint_locks(locks, color, tip, gloss)


def beard(s, skull, h, thick, zone, color, tip, scale=(520, 70, 520)):
    d = on_face(s, skull, h, thick, zone, .0022, scale)
    ragged = noise(h, np.array(scale) * 1.3, 9) * .55 + noise(h, np.array(scale) * .4, 10) * .45
    return Layer(smax(d, (.08 + .62 * ragged - zone) * .012, .0004), paint_strands(color, tip, (0, 1, 0), 620, .6), bind="head")


def lip_gap(h):
    return ramp(ellipsoid(h, (0, .0650, -.09), (.0262, .0098, .03)), -.0005, .0035)


def rick(s):
    line = lambda p: hairline(p, 0.200, .112, .035)
    locks, tint = curly(s, "#17110f", "#5e4537", 760, .0074, .0029, .019, line, 4, lambda p: 1.0 + .4 * ramp(p[1:2], .16, .24)[0] - .55 * ramp(-p[1:2], -.13, -.06)[0])
    st = Locks(mirrored(tufts([(.002, .0815, -.0962), (.012, .0805, -.093), (.024, .078, -.0855)], [(.008, .0755, -.0985), (.022, .0735, -.092), (.037, .064, -.0755)], 60, .0013, 3, .001, .0015)))
    tash = paint_locks(st, "#1b1310", "#3f2c22", .6)

    def layers(f, h, skull):
        d, _ = locks.nearest(h)
        L = [Layer(np.minimum(d, cap_of(h, .006, line(h) + .002, .006, 3)) * s.head, tint, bind="head")]
        if skull is not None:
            q = s.face.warp(h)
            zone = s.face.beard_zone(q) * lip_gap(q)
            L.append(beard(s, skull, h, .0019, zone, "#1a120f", "#4b3527", (700, 120, 700)))
            L.append(Layer(st.nearest(h)[0] * s.head, tash, bind="head"))
        return L
    return layers


def tdog(s):
    line = lambda p: hairline(p, 0.201, .118, .035)
    locks, tint = curly(s, "#38210f", "#8a5630", 560, .0086, .0036, .021, line, 9, lambda p: 1.0 + .4 * ramp(p[1:2], .16, .24)[0] - .5 * ramp(-p[1:2], -.13, -.06)[0], .5, 1.6)
    st = Locks(mirrored(tufts([(.001, .083, -.0965), (.012, .0815, -.094), (.025, .078, -.0865)], [(.009, .0735, -.1), (.025, .069, -.0925), (.041, .058, -.0765)], 85, .0017, 5, .0025, .0017)))
    tash = paint_locks(st, "#96602f", "#ecbc7a", .55)
    # the beard has a coat of short wavy locks
    rng = np.random.default_rng(3)
    strands = []
    F = s.face
    for i in range(1100):
        a, b = rng.uniform(-1.28, 1.28), rng.uniform(0, 1)
        x = np.sin(a) * .064
        y = (.018 + b * (.052 + .062 * (abs(x) / .064) ** 2.0))
        z = -.0225 - np.cos(a) * .068 + (1 - b) * .008
        if abs(x) < .027 and y > .056 or y > .0665 + .066 * float(ramp(np.array([abs(x)]), .043, .069)[0]) - .004:
            continue
        strands.append((x, y, z))
    pts = np.array(strands, f32)
    for _ in range(5):                                              # onto the face
        e = .0006
        sk = lambda q: F.shape(q.astype(f32))[0]
        g = np.stack([sk(pts + v(*(e * np.eye(3)[i]))) - sk(pts - v(*(e * np.eye(3)[i]))) for i in range(3)], -1)
        g /= np.maximum(np.linalg.norm(g, axis=1)[:, None], 1e-6)
        pts = pts - g * sk(pts)[:, None] * .9
    coat = []
    for p, m in zip(pts, g):
        down = np.array([p[0] * 2.2, -1.0, -.25 if p[1] < .05 else .05]) + rng.normal(0, .28, 3)
        down -= m * (down @ m) * .8
        down /= np.linalg.norm(down)
        l = (.012 + .007 * ramp(np.array([.06 - p[1]]), 0, .04)[0]) * rng.uniform(.8, 1.25)
        side = np.cross(m, down)
        ph = rng.uniform(0, 6)
        q = [p + m * (.0015 + .0048 * np.sin(t * 2.4)) + down * l * t + side * .0022 * np.sin(ph + t * 7) for t in np.linspace(0, 1, 6)]
        coat.append(path(q, .0017 * rng.uniform(.8, 1.2), .5, (1, .4)))
    fur = Locks(coat)
    furc = paint_locks(fur, "#96582b", "#eab06a", .55)

    def layers(f, h, skull):
        d, _ = locks.nearest(h)
        L = [Layer(np.minimum(d, cap_of(h, .007, line(h) + .002, .006, 3)) * s.head, tint, bind="head")]
        if skull is not None:
            q = s.face.warp(h)
            zone = s.face.beard_zone(q) * lip_gap(q)
            L.append(beard(s, skull, h, .0068, zone, "#8a5128", "#dc9c5a", (560, 90, 560)))
            L.append(Layer(fur.nearest(h)[0] * s.head, furc, bind="head"))
            L.append(Layer(st.nearest(h)[0] * s.head, tash, bind="head"))
        return L
    return layers


def moist(s):
    line = lambda p: hairline(p, 0.197, .092, .03)
    flow = lambda p: np.array([p[0] * 9 + .25, -.1, -1.0]) if p[2] < .03 and p[1] > .19 else np.array([p[0] * 5, -1.0, .35 if p[2] > 0 else -.1])
    locks = Locks(waves(1700, line, flow, .036, .0027, .0125, .0050, 11, 1.1, .5, .28, lambda p: .28 + .9 * ramp(p[1:2], .13, .21)[0]))
    tint = paint_locks(locks, "#1a120e", "#54382a", .45)

    def layers(f, h, skull):
        d, _ = locks.nearest(h)
        return [Layer(np.minimum(d, cap_of(h, .0045, line(h) + .001, .004, 3)) * s.head, tint, bind="head")]
    return layers


def bd(s):
    line = lambda p: hairline(p, 0.196, .108, .03)
    flow = lambda p: np.array([p[0] * 10 - .75, .15, -.75]) if p[2] < .035 and p[1] > .185 else np.array([p[0] * 7, -1.0, .45 if p[2] > 0 else .0])
    locks = Locks(waves(1700, line, flow, .050, .0029, .023, .0095, 21, 1.2, .6, .25, lambda p: .28 + 1.05 * ramp(p[1:2], .13, .215)[0]))
    tint = paint_locks(locks, "#110d0c", "#473229", .4)
    st = Locks(mirrored(tufts([(.004, .082, -.0962), (.014, .0805, -.0925), (.024, .077, -.0855)], [(.009, .0765, -.098), (.021, .0735, -.0925), (.031, .0665, -.081)], 26, .0009, 3, .0008, .0014)))
    tash = paint_locks(st, "#1b1310", "#3a2a20", .6)

    def layers(f, h, skull):
        d, _ = locks.nearest(h)
        L = [Layer(np.minimum(d, cap_of(h, .0085, line(h) + .001, .004, 3)) * s.head, tint, bind="head")]
        if skull is not None:
            L.append(Layer(st.nearest(h)[0] * s.head, tash, bind="head"))
        return L
    return layers


def bunny(s):
    line = lambda p: hairline(p, .206, .125, .05)
    rng = np.random.default_rng(5)
    paths, beads = [], []
    for layer, count, length_ in ((0, 24, .50), (1, 21, .58), (2, 17, .56)):
        for i in range(count):
            u = (i + .5 * (layer % 2) + .25) / count * 2 - 1                     # -1..1 around the head, 0 = back
            jig = rng.normal(0, 1, 4)
            az = np.pi - u * (np.pi - .72 - .1 * layer)                         # 0 = nose
            sx, cz = np.sin(az) * (1 if u >= 0 else 1), -np.cos(az)
            front = abs(u) > .74
            part = -.012
            r = .092 + layer * .0105
            root = np.array([part + sx * .026, .258 - layer * .004, .012 + cz * .035])
            crown = np.array([part * .4 + sx * r * .74, .247 + layer * .006, .017 + cz * r * .82])
            edge = np.array([sx * (r + .006), .175 + jig[0] * .004, .02 + cz * (r + .014)])
            ear = np.array([sx * (r + .020), .07, .03 + cz * (r + .024)])
            end = -length_ + .035 * jig[1] + (.12 if front else 0)
            if front:
                fall = np.array([sx * (.118 + .02 * layer), -.09, .0 + .012 * jig[2]])
                chest = np.array([sx * (.142 + .02 * layer) + .006 * jig[3], -.22, .02 + .012 * jig[2]])
                tip = np.array([sx * (.150 + .02 * layer) + .01 * jig[0], end + .04, .03 + .015 * jig[1]])
            else:
                back = .115 + .017 * layer
                fall = np.array([sx * (.130 + .012 * layer), -.08, max(.03 + cz * .11, .02) + .035 + .017 * layer])
                chest = np.array([sx * .150 + .008 * jig[3], -.25, back + .012 - .045 * abs(sx) + .010 * jig[2]])
                tip = np.array([sx * .135 + .012 * jig[0], end, back + .002 - .03 * abs(sx) + .012 * jig[1]])
            mids = (chest + tip) / 2 + rng.normal(0, .007, 3)
            paths.append(path([root, crown, edge, ear, fall, chest, mids, tip], .0088 * rng.uniform(.82, 1.15), .4, (1.0, .72)))
            if (i * 7 + layer * 3) % 9 in (0, 4):
                p, rr = paths[-1]
                j = int(len(p) * rng.uniform(.45, .88))
                beads.append((p[j - 1], p[min(j + 1, len(p) - 1)], rr[j]))
    for i in range(19):                                                             # from the hairline up and over to the sides
        u = (i + .5) / 19 * 2 - 1
        sg, az = np.sign(u), abs(u) * 1.45
        sx, cz = np.sin(az) * sg, -np.cos(az)
        j = rng.normal(0, 1, 3)
        root = np.array([sx * .0765, .207 - .055 * max(az - .45, 0), .0175 + cz * .090])
        up_ = np.array([sx * .074 + sg * .030, .232 - .05 * max(az - .4, 0), .008 + cz * .070])
        over = np.array([sg * (.098 + .004 * j[0]), .19 - .02 * (1 - az / 1.45), -.012 + .030 * (az / 1.45) + .004 * j[1]])
        down = np.array([sg * (.116 + .005 * j[2]), .06, .004 + .02 * (az / 1.45)])
        paths.append(path([root, up_, over, down, (sg * (.128 + .006 * j[0]), -.10, .004 + .01 * j[1]), (sg * (.140 + .008 * j[1]), -.26 + .03 * j[2], .012 + .01 * j[0]), (sg * (.146 + .01 * j[2]), -.40 + .04 * j[0], .02)], .0074, .4, (.9, .72)))
    for sg in (1, -1):                                                              # two thin ones escape in front of the face
        paths.append(path([(-.008, .246, -.05), (sg * .044, .222, -.078), (sg * .069, .165, -.066), (sg * .0745, .10, -.058), (sg * .071, .03, -.064), (sg * .078, -.03, -.07)], .0046, .4, (1, .6)))
    locks = Locks(paths)
    dread = paint_locks(locks, "#1b120f", "#54392b", .62)
    lock_d = locks.nearest
    fluff = lambda look: _fluff(look)

    def _fluff(look):
        h = look.head
        n = fbm(h, 170, 3)
        inner = ramp(-ear_inner(h), -.0005, .002)
        col = mix(rgb("#d98c9f"), rgb("#f2bcc6"), ramp(n, .3, .7))
        col = mix(col, mix(rgb("#b5476a"), rgb("#d8708c"), ramp(n, .3, .7)), inner)
        if look.ao is not None:
            col = col * (.55 + .45 * look.ao)[:, None]
        return col, .95, 0.0

    X = v(1, 1, 1)
    # her left ear stands up, the right one folds over
    up = [(-.040, .258, .004), (-.054, .325, .012), (-.066, .392, .016), (-.074, .438, .010)]
    bent = [(.040, .258, .004), (.062, .322, .008), (.098, .337, -.002), (.128, .296, -.012), (.140, .247, -.014)]
    flat = (v(0, 0, 1), .42)

    def chain(h, pts, radii, sq=flat):
        d = np.full(len(h), 9.0, f32)
        for k in range(len(pts) - 1):
            d = smin(d, cone(h, pts[k], pts[k + 1], radii[k], radii[k + 1], sq), .004)
        return d

    def ear_inner(h):
        off = v(0, 0, -.016)
        a = chain(h - off, up, (.006, .0125, .0125, .004), None)
        b = chain(h - v(.0, .004, -.016), bent[1:], (.008, .0125, .0125, .005), None)
        return np.minimum(a, b)

    def layers(f, h, skull):
        H = s.head
        d, _ = lock_d(h)
        d = d + .0009 * np.sin(h[:, 1] * 520 + h[:, 0] * 260 + h[:, 2] * 260) * (d < .01)
        L = [Layer(np.minimum(d, cap_of(h, .003, line(h) + .002, .003, 3)) * H, dread, bind="locks", name="hair")]
        rings = np.full(len(h), 9.0, f32)
        for a, b, r in beads:
            m = (a + b) / 2
            w = (b - a) / np.linalg.norm(b - a)
            q = h - m.astype(f32)
            t = q @ w.astype(f32)
            rad = length(q - t[:, None] * w.astype(f32))
            rings = np.minimum(rings, np.maximum(np.abs(rad - r * 1.05) - .0024 - .0006 * np.cos(t * 1500), np.abs(t) - .0085))
        if skull is not None or f.part is None:
            hoop = torus(np.stack([np.abs(h[:, 0]), h[:, 1], h[:, 2]], 1), (.0835, .066, .010), 0, .0215, .0026)
            stud = length(np.stack([np.abs(h[:, 0]), h[:, 1], h[:, 2]], 1) - v(.0855, .148, .004)) - .003
            rings = np.minimum(rings, np.minimum(hoop, stud))
        L.append(Layer(rings * H, metal("#e0ae3e", .25, .15), bind="locks", name="metal"))
        if f.part != "body":
            fuzz = .0022 * noise(h, 380, 5) + .0016 * noise(h, 170, 6)
            ears = np.minimum(chain(h, up, (.0165, .0265, .0235, .0095)), chain(h, bent, (.0165, .0245, .0255, .0265, .0125)))
            ears = smax(ears, -(ear_inner(h) - .001), .006) - fuzz
            skl = ellipsoid(h, (0, .1625, .0175), (.0955, .1175, .1155))
            hb = np.abs(h[:, 2] - .004 + (h[:, 1] - .2) * .1)
            band = smax(np.abs(skl) - .0062, np.maximum(hb - .0115, .205 - h[:, 1]), .004) - fuzz * .8
            L.append(Layer(np.minimum(ears, band) * H, fluff, bind="head"))
            low = smax(np.abs(skl + .001) - .0035, np.maximum(hb - .0085, np.maximum(h[:, 1] - .212, .135 - h[:, 1])), .002)
            L.append(Layer(low * H, fabric("#4a2f55", .2, .2), bind="head"))
            q = np.stack([hb - .0, h[:, 1] - .212, skl], 1)
            bk = np.maximum(np.abs(np.maximum(q[:, 0] - .0125, np.abs(q[:, 1]) - .0125)) - .003, np.abs(skl - .004) - .005) + 9 * (h[:, 0] > 0)
            L.append(Layer(bk * H, metal("#e0ae3e", .25, .15), bind="head"))
        return L
    return layers
