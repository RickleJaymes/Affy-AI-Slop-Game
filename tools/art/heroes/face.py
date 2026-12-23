"""Heads: skull, eyes, nose, lips and ears from a handful of numbers per person, and the paint on them.
Head space: origin at the neck joint, facing -Z, chin at y = .018, mouth .066, eyes .129, crown .257."""
import numpy as np

from anatomy import bump, loft, step
from sdf import *

from .paint import fbm, mix, noise, ramp, rgb

EYE = (.0315, .1285)


class Face:
    def __init__(self, **o):
        d = dict(skin="#d9a17c", blush="#c46a52", lip="#b56a5c", iris="#5b7486", brow="#3a281d", stubble=0.0, stubble_color="#4a3a30",
                 jaw=1.0, chin=1.0, chin_len=0.0, cheeks=0.3, cheekbone=1.0, brow_ridge=1.0, nose=1.0, nose_len=0.0, nose_tip=1.0, bridge=1.0, lips=1.0, mouth=1.0, smile=0.0,
                 grin=0.0, eye=1.1, open_up=.0052, open_low=.0042, tilt=.04, hood=0.0, folds=0.5, soft=0.0, freckles=0.0, bags=0.3, ears=1.0, lashes=0.4,
                 brow_y=0.0, brow_in=0.0, brow_out=0.0, brow_thick=1.0, worry=0.0, long=1.0, wide=1.0, lipstick=0.0, moles=(), stain=0.0)
        d.update(o)
        self.__dict__.update(d)

    # ------------------------------------------------------------ shape

    def warp(self, h):
        return h / v(self.wide, self.long, 1)

    def mouth_line(self, x):
        t = np.clip(np.abs(x) / (.0245 * self.mouth), 0, 1.6)
        return .0655 + self.smile * .0058 * t ** 2 - .0011 * np.exp(-(t / .16) ** 2) + .0006 * np.exp(-((t - .42) / .2) ** 2)

    def lid(self, m):
        """Signed distance to the eye opening in the face plane (negative = open), and height above its middle."""
        e = self.eye
        x, y = m[:, 0] - EYE[0], m[:, 1] - EYE[1]
        y = y - x * self.tilt
        t = np.clip(np.abs(x + .0008) / (.0152 * (.5 + .5 * e)), 0, 1.3)
        up = self.open_up * (1 - t ** 2.4) - .0004
        low = -self.open_low * (1 - t ** 2.0) + .0002
        return np.maximum(y - up, low - y) * .85, y, up

    def shape(self, h):
        """Skin, eyeballs and teeth."""
        s = self
        h = s.warp(h)
        m = h.copy()
        m[:, 0] = np.abs(m[:, 0])
        x, y, z = h[:, 0], h[:, 1], h[:, 2]
        d = ellipsoid(h, (0, .1605, .0175), (.0755, .0965, .0975))
        j, c, dy = s.jaw, s.chin, -s.chin_len
        jaw = loft(y, x, z, [(.0085 + dy, .003, .003, 0, -.062), (.0125 + dy, .0125 * c, .0125, 0, -.0625), (.0175 + dy, .02 * c, .0205, 0, -.0605), (.027 + dy, .0275 * c, .029, 0, -.0535), (.045 + dy * .5, .0425 * j, .0455, 0, -.0375), (.066, .0525 * j, .0585, 0, -.0255),
                             (.09, .0585 * (.5 + .5 * j), .0665, 0, -.0185), (.12, .0635, .0715, 0, -.0125), (.15, .0665, .0755, 0, -.0085), (.185, .0655, .0775, 0, -.002), (.213, .055, .0655, 0, .004), (.235, .034, .043, 0, .01), (.246, .008, .012, 0, .014)], 2.45)
        d = smin(d, jaw, .018)
        d = smin(d, ellipsoid(m, (.0475 * j, .056 + dy * .4, -.006), (.0125, .031, .027)), .022)                      # corner of the jaw
        d = smin(d, ellipsoid(m, (.0455, .109, -.0515), (.0205 * s.cheekbone, .0165, .0235 * s.cheekbone)), .026)
        if s.cheeks:
            d = smin(d, ellipsoid(m, (.036 * (.6 + .4 * j), .079, -.0535 - .003 * s.cheeks), (.0225, .026, .0225 * (.72 + .28 * s.cheeks))), .02)
        k = s.brow_ridge
        by = .1485 + s.brow_y * .5
        d = smin(d, cone(m, (.0085, by - .001, -.0815 - .0012 * k), (.0465, by + .0005, -.0655), .0070 * k + .0008, .0062), .015)
        d = smax(d, -ellipsoid(m, (.0785, .160, -.040), (.012, .03, .03)), .03)                                      # temples
        d = smax(d, -ellipsoid(m, (EYE[0] - .001, .128, -.0965), (.0195, .0125 + .002 * (s.eye - 1), .0165)), .013)    # sockets
        # --- eyes
        r = .0126 * s.eye
        eye = v(EYE[0], EYE[1], -.0815 + r)
        ball = length(m - eye) - r
        gap, ly, up = s.lid(m)
        lids = np.maximum(length(m - eye) - r - .0021, z - eye[2] + .002)
        lids = smin(lids, np.maximum(ellipsoid(m, (EYE[0] + .001, EYE[1] + up.max() + .0062, -.0755), (.0175, .0058 + .003 * s.hood, .0095 + .002 * s.hood)), 0 - 1), .004)
        d = smin(d, lids, .0065)
        d = d + np.exp(-((ly - up - .0046 + .002 * s.hood) / .0011) ** 2) * .0011 * step(-np.abs(x) + .0, -.0475, -.044) * (z < -.05) * step(np.abs(x), .0165, .021)  # crease of the lid
        d = d + np.exp(-((ly + s.open_low + .0058) / .0016) ** 2) * .0007 * s.bags * (z < -.05) * ramp(np.abs(x), .016, .022) * ramp(-np.abs(x), -.048, -.04)
        d = smax(d, -np.maximum(gap, z + .05), .0011)
        ball = np.maximum(ball, z + .06)
        # --- nose
        nl, nw, nt = s.nose_len, s.nose, s.nose_tip
        tip = v(0, .1015 - nl, -.1045 - .002 * (nt - 1))
        n = cone(h, (0, .141, -.0815), (0, tip[1] + .0045, tip[2] + .003), .0052 * s.bridge, .0068 * (.6 + .4 * nw))
        n = smin(n, cone(m, (.004, .127, -.0765), (.0085 * nw, .102 - nl, -.0855), .0062 * s.bridge, .0082), .009)
        n = smin(n, ellipsoid(h, tip, (.0088 * nt * (.6 + .4 * nw), .0078 * nt, .0082)), .006)
        n = smin(n, ellipsoid(m, (.0122 * nw, .0955 - nl, -.0935), (.0064 * (.5 + .5 * nw), .0064, .0092)), .0052)
        n = smin(n, cone(h, (0, .0935 - nl, -.1025), (0, .0885 - nl, -.0925), .0036, .0042), .003)
        d = smin(d, n, .0085)
        d = d + np.exp(-(length((m - v(.0162 * nw + .0012, .0985 - nl, -.0905)) * v(1.6, .7, 1)) / .0042) ** 2) * .0011   # behind the wing
        d = smax(d, -ellipsoid(m, (.0066 * nw, .0885 - nl, -.0985), (.0038 * (.4 + .6 * nw), .0036, .0056)), .0018)
        # --- mouth
        d = smin(d, ellipsoid(h, (0, .0705, -.0655), (.0315, .0265, .0226)), .016)
        w, lp = .0245 * s.mouth, s.lips
        ml = y - s.mouth_line(x)
        zb = z + (x / .03) ** 2 * .0105
        open_ = s.grin * .0052 * np.clip(1 - (x / (w * .92)) ** 2, 0, 1)
        q = np.stack([x, ml, zb], 1)
        ph = np.exp(-(x / .0042) ** 2)
        upper = ellipsoid(q - np.stack([x * 0, open_, x * 0], 1), (0, .0034 * lp, -.0862), (w, .0046 * lp, .0066)) + ph * np.exp(-((ml - open_ - .0075 * lp) / .0022) ** 2) * .0011
        lower = ellipsoid(q + np.stack([x * 0, open_ * 1.15, x * 0], 1), (0, -.0047 * lp, -.0855), (w * .88, .0056 * lp, .0068 + .0008 * lp))
        d = smin(d, upper, .0042)
        d = smin(d, lower, .0042)
        d = d + ph * np.exp(-((y - .0805) / .0065) ** 2) * ramp(-z, .06, .075) * .0012                                        # philtrum
        slit = np.hypot(ml * .9, np.maximum(np.abs(x) - w * .9, 0)) - .0004 - open_
        d = smax(d, -np.maximum(slit, np.maximum(zb + .078, np.abs(x) - w * 1.06)), .0016)
        d = d + np.exp(-(length((m - v(w * 1.06, .0655 + s.smile * .006, -.0815)) * v(1, .8, .7)) / .0045) ** 2) * .0016       # corners
        teeth = np.full(len(h), 9.0, f32)
        if s.grin:
            arch = np.abs(zb + .0835) - .0022
            each = np.abs(np.mod(x / .0072 + .5, 1) - .5) * .0072
            teeth = np.maximum(np.maximum(arch, np.abs(ml - .0006) - .0085), np.abs(x) - w) + .00035 * (each > .0033)
        # --- chin and folds
        d = smin(d, ellipsoid(h, (0, .0315 + dy, -.0695), (.0195 * c, .0135, .0145)), .014)
        d = smin(d, ellipsoid(m, (.0095 * c, .029 + dy, -.0725), (.0085, .0085, .0088)), .01)
        if s.folds:
            fold = cone(m, (.0185 * nw, .0935 - nl, -.0885), (.0335 * (.5 + .5 * s.mouth) + .002 * s.smile, .067, -.074), .0016, .0016)
            d = smax(d, -fold, .0085 * s.folds + .001)
        # --- ears
        e = (m - v(.0752, .1235, .0155)) @ rot("y", .42) @ rot("x", -.16)
        e = e / s.ears
        out = np.hypot(e[:, 1] / 1.62, e[:, 2]) * 1.0
        outline = out - .0178 - .0016 * np.sin(np.arctan2(e[:, 1], e[:, 2]) * 2 + .4) * ramp(out, .002, .012)
        ear = smax(np.abs(e[:, 0] - .001 - out * .16) - .0017, outline, .0016)
        ear = smin(ear, np.hypot(outline + .0012, e[:, 0] - .0058) - .0027 + .004 * ramp(-e[:, 1], .013, .021), .0022)                       # rim
        ear = smin(ear, np.hypot(out - .0098, e[:, 0] - .0036) - .0021 + .006 * ramp(-e[:, 2], -.002, .004), .003)                       # inner fold
        ear = smin(ear, ellipsoid(e, (.0025, -.0245, -.004), (.0036, .0085, .0078)), .004)                                              # lobe
        ear = smin(ear, ellipsoid(e, (.0035, -.004, -.0145), (.0038, .0058, .0042)), .003)                                               # tragus
        ear = smax(ear, -ellipsoid(e, (.0035, -.0045, -.0045), (.0046, .0095, .0072)), .0025)
        d = smin(d, np.where(z > -.035, ear * s.ears, 9), .0055)
        return d * min(s.wide, 1.0) * .96, ball, teeth

    # ------------------------------------------------------------ paint

    def paint_skin(self, look, h=None):
        """Skin of the whole person; the features of the face where there is a face."""
        s = self
        h = look.head if h is None else h
        p = look.p
        base = rgb(s.skin)
        tone = fbm(p, 38, 1) - .5
        col = base * (1 + tone[:, None] * .14)
        col = mix(col, col * v(1.07, .93, .88), ramp(fbm(p, 85, 4), .45, .75) * .6)
        q = s.warp(h)
        face = ramp(q[:, 1], -.03, .02) * ramp(-q[:, 2], -.01, .03)
        x, y, z = np.abs(q[:, 0]), q[:, 1], q[:, 2]
        m = np.stack([x, y, z], 1)
        blush = rgb(s.blush)
        spot = lambda c, r: np.exp(-(((m - v(*c)) / v(*r)) ** 2).sum(1))
        red = .42 * spot((.043, .094, -.066), (.021, .019, .03)) + .5 * spot((0, .099 - s.nose_len, -.106), (.017, .014, .02)) + .22 * spot((0, .029, -.085), (.02, .013, .03))
        red = red + .5 * ramp(x, .071, .082) * ramp(y, .07, .09) * ramp(-y, -.17, -.155)                          # ears
        col = mix(col, blush, np.clip(red, 0, 1) * .62)
        # shadows of the sockets, nostrils and the line of the lips
        gap, ly, up = s.lid(m)
        near = np.exp(-(length((m - v(EYE[0], .127, -.078)) * v(.8, 1.15, .8)) / .0165) ** 2)
        col = mix(col, col * v(.66, .52, .5), near * (.45 + .35 * s.bags) * face)
        under = np.exp(-((ly + s.open_low + .0065) / .0035) ** 2) * np.exp(-((x - EYE[0]) / .013) ** 2) * (z < -.05)
        col = mix(col, col * v(.72, .55, .56), under * s.bags)
        col = mix(col, v(.16, .07, .05), .85 * np.exp(-(length((m - v(.0066 * s.nose, .0885 - s.nose_len, -.0985)) * v(1, 1.1, .7)) / .0042) ** 2))
        # lashes and the wet rim
        rim = (z < -.06) * face
        col = mix(col, blush * .8, rim * np.exp(-(gap / .0013) ** 2) * .5)
        lash = np.exp(-((ly - up - .0005) / .00095) ** 2) * ramp(-np.abs(x - EYE[0]), -.0185, -.0135) * rim
        col = mix(col, v(.035, .022, .018), lash * (.62 + .38 * s.lashes))
        col = mix(col, v(.06, .035, .03), s.lashes * .45 * rim * np.exp(-((ly + s.open_low * (1 - np.clip(np.abs(x - EYE[0]) / .0152, 0, 1) ** 2) + .0006) / .0007) ** 2) * ramp(-np.abs(x - EYE[0]), -.0165, -.012))
        # lips
        ml = y - s.mouth_line(q[:, 0])
        w = .0245 * s.mouth
        edge = np.clip(1 - (x / w) ** 2, 0, 1)
        cupid = 1 - .16 * np.exp(-(x / .0042) ** 2)
        lipmask = ramp((.0080 * s.lips * edge ** .7 * cupid + s.grin * .0052 * edge) - ml, -.0008, .0008) * ramp(ml + .0102 * s.lips * edge ** .6 + s.grin * .006 * edge, -.0008, .0008) * ramp(w * 1.03 - x, 0, .002) * ramp(-z, .06, .066)
        lipc = rgb(s.lip) * (1 + .16 * (noise(q, (900, 120, 120), 3) - .5)[:, None])
        lipc = mix(lipc, lipc * .72, ramp(ml, .0, .003) * .5)
        col = mix(col, lipc, lipmask * (.78 + .22 * s.lipstick))
        seam = np.exp(-(ml / .0011) ** 2) * ramp(w * 1.12 - x, 0, .003) * ramp(-z, .06, .066) * (1 - min(s.grin, 1.0))
        col = mix(col, rgb(s.lip) * v(.28, .2, .2), seam * .85)
        # stubble: thousands of short dots, denser on the chin and lip
        if s.stubble:
            zone = s.beard_zone(q)
            dots = ramp(noise(p, 900, 8), .42, .72)
            shade = zone * s.stubble
            col = mix(col, col * .5 + rgb(s.stubble_color) * .5, np.clip(shade * (.42 + .5 * dots), 0, 1))
        if s.freckles:
            where = np.exp(-((y - .104) / .026) ** 2) * ramp(-z, .02, .06) + .22
            f = ramp(noise(p, 640, 11), .74, .82) * ramp(noise(p, 60, 12), .3, .6)
            col = mix(col, col * v(.55, .42, .38), np.clip(f * where * s.freckles, 0, 1))
        for mx, my, r in s.moles:
            col = mix(col, v(.17, .09, .06), ramp(r - np.hypot(q[:, 0] - mx, y - my), 0, r * .4) * (z < -.03) * .9)
        # eyebrows, hair by hair
        b = s.brows(q)
        col = mix(col, rgb(s.brow), b * face)
        # hands and arms: knuckles, veins and dirt under the nails
        rough = .56 + .34 * b * face - .12 * lipmask * (.6 + s.lipstick) - .07 * np.clip(red, 0, 1)
        return col, rough, 0.0

    def brows(self, q):
        s = self
        x, y, z = np.abs(q[:, 0]), q[:, 1], q[:, 2]
        t = np.clip((x - .0095) / .0405, 0, 1)                                                       # 0 inner end, 1 outer end
        arch = .1474 + s.brow_y + s.brow_in * (1 - t) ** 2 + s.brow_out * t ** 2 - .0012 + .0030 * t + .0030 * np.sin(np.clip(t * 1.1, 0, 1) * np.pi) - .0040 * t ** 4
        half = .0052 * s.brow_thick * (1 - .72 * t ** 1.8) * ramp(x, .0055, .0135)
        a = (y - arch) / np.maximum(half, 1e-4)
        hairs = noise(np.stack([x * 1000 + (y - arch) * 520 * np.sign(.35 - t), y * 160, z * 0], 1), 1.0, 21)
        soft = ramp(1.12 - np.abs(a) - .55 * (hairs - .5), 0, .5) * ramp(.0525 - x, 0, .003) * ramp(x, .006, .011)
        return soft * (.86 + .14 * ramp(hairs, .25, .5)) * (z < -.03)

    def beard_zone(self, q):
        """0..1 where a beard grows: jaw, chin and upper lip."""
        x, y, z = np.abs(q[:, 0]), q[:, 1], q[:, 2]
        top = .0665 + ramp(x, .043, .069) * .066                                                        # up to the sideburns
        zone = ramp(top - y, -.004, .01) * ramp(y, -.012, .02) * ramp(-z, -.022, -.002)
        lip = np.exp(-((y - .0815) / .0085) ** 2) * ramp(.036 - x, 0, .012) * (z < -.05)
        return np.clip(np.maximum(zone, lip), 0, 1)

    def paint_eye(self, look):
        q = self.warp(look.head)
        dx, dy = np.abs(q[:, 0]) - EYE[0] + .0004, q[:, 1] - EYE[1] - .0002
        r = np.hypot(dx, dy)
        ri = .0062
        ang = np.arctan2(dy, dx)
        white = v(.86, .82, .78) * (1 - .35 * ramp(np.abs(dx), .006, .0145))[:, None]
        veins = ramp(noise(np.stack([ang * 9, r * 260, q[:, 2] * 0], 1), 1.0, 5), .72, .82) * ramp(r, .0075, .011)
        white = mix(white, v(.72, .3, .26), veins * .35)
        fibre = noise(np.stack([ang * 14, r * 180, r * 0], 1), 1.0, 9)
        iris = rgb(self.iris) * (.62 + .75 * fibre)[:, None]
        iris = mix(iris * 1.25, iris * .32, ramp(r, .0044, ri))
        iris = mix(v(.01, .008, .008), iris, ramp(r, .0021, .0027))
        col = mix(iris, white, ramp(r, ri - .0004, ri + .0005))
        glint = np.exp(-(np.hypot(q[:, 0] - np.sign(q[:, 0]) * EYE[0] + .002, dy - .0026) / .0011) ** 2)
        col = mix(col, v(1, 1, 1), glint * .85)
        gap, ly, up = self.lid(np.stack([np.abs(q[:, 0]), q[:, 1], q[:, 2]], 1))
        col = col * (1 - .62 * ramp(ly - up, -.0034, .0002))[:, None]                                    # shadow of the upper lid
        return col, .16, 0.0

    def paint_teeth(self, look):
        x = look.head[:, 0]
        each = np.abs(np.mod(x / .0072 + .5, 1) - .5)
        col = v(.86, .83, .76) * (1 - .45 * ramp(each, .42, .5))[:, None] * (1 - .55 * ramp(np.abs(x), .012, .024))[:, None]
        return col, .3, 0.0
