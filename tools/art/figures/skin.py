"""Skin: the face comes from the portrait on the sheet, laid on the features it was fitted to; everything else is painted to match."""
import json
import pathlib

import numpy as np
from PIL import Image

from heroes.marks import FACES, KEYS, OUTLINES
from heroes.paint import fbm, mix, noise, rgb

from . import human
from .geo import step
from .paint import drawn, hatch

HERE = pathlib.Path(__file__).parent


def blur(im, r):
    from scipy.ndimage import gaussian_filter
    return np.stack([gaussian_filter(im[..., k], r) for k in range(im.shape[-1])], -1) if im.ndim == 3 else gaussian_filter(im, r)


class Portrait:
    """The big face of a sheet, ready to be looked up by points of the head. holes: not skin, painted over; mend: thin things
    drawn across the face (glasses), filled from both sides."""

    def __init__(self, name, h, tone, side=None, holes=(), once=(), mend=()):
        self.once = np.array(once, float).reshape(-1, 2)
        from .likeness import KEY_OF, LEFT, MIDDLE, MIRROR, SPOTS, view
        from scipy.interpolate import RBFInterpolator
        self.h, self.view = h, view
        fit = json.loads((HERE / f"faces/{name}.json").read_text())
        self.cam = fit["camera"]
        self.eye = np.array([0, h.head_y + .1285 * h.head_size, -.0665 * h.head_size])
        marks = dict(zip(KEYS, FACES[name]))
        src, dst = [], []
        for table, flip in ((KEY_OF, False), (LEFT, True), ({k: k for k in MIDDLE}, False)):
            for key, spot in table.items():
                if marks.get(key) and spot not in ("lobe", "ear", "bin", "bmid", "bout", "hair"):
                    i = np.array(SPOTS[spot])
                    src.append(self.project(h.verts[MIRROR[i] if flip else i]).mean(0))
                    dst.append(marks[key])
        src, dst = np.array(src), np.array(dst, float)
        o = np.array(OUTLINES[name], float)
        mid = o.mean(0)
        far = mid + (o - mid) * 1.25
        self.warp = RBFInterpolator(np.concatenate([src, far]), np.concatenate([dst - src, far * 0]), kernel="thin_plate_spline", smoothing=2.0)
        im = np.asarray(Image.open(HERE.parent / f"heroes/sheets/{name}.webp").convert("RGB"), np.float32) / 255
        # Only skin may be used: hair, ears and collar around it are replaced by what is next to them.
        from PIL import ImageDraw
        m = Image.new("L", (im.shape[1], im.shape[0]))
        d = ImageDraw.Draw(m)
        d.polygon([tuple(q) for q in o], fill=255)
        for e in ("r", "l"):                                     # the eyes themselves are modelled
            a, b, t, l = (np.array(marks[f"{e}_{k}"], float) for k in ("out", "in", "top", "low"))
            c = (a + b) / 2
            ring = [a, (a + t) / 2 + (0, -1), t, (b + t) / 2 + (0, -1), b, (b + l) / 2 + (0, 1), l, (a + l) / 2 + (0, 1)]
            ring = [tuple(c + (np.array(q) - c) * (.93, .86)) for q in ring]
            d.polygon(ring, fill=0)
        for hole in (*holes, *mend):
            d.polygon([tuple(q) for q in hole], fill=0)
        ok = np.asarray(m, np.float32) / 255
        ok = (blur(ok, 1.2) > .93).astype(np.float32)
        lo, hi = (o.min(0) - 90).astype(int).clip(0), (o.max(0) + 90).astype(int)
        self.lo = lo
        im, ok = im[lo[1]:hi[1], lo[0]:hi[0]], ok[lo[1]:hi[1], lo[0]:hi[0]]
        fill, w = im * ok[..., None], ok.copy()
        out = fill.copy()
        have = ok > 0
        for r in (2, 4, 8, 16, 32, 64):
            bw = blur(ok, r)
            bi = blur(im * ok[..., None], r) / np.maximum(bw, 1e-6)[..., None]
            new = ~have & (bw > .02)
            out[new] = bi[new]
            have |= new
        out[~have] = rgb(tone)
        self.im, self.ok = out, blur(ok, 1.0)
        # how trustworthy: fades near the outline
        m2 = Image.new("L", (1, 1))
        from scipy.ndimage import distance_transform_edt
        full = Image.new("L", (hi[0] - lo[0], hi[1] - lo[1]))
        ImageDraw.Draw(full).polygon([tuple(q - lo) for q in o], fill=255)
        for hole in holes:
            ImageDraw.Draw(full).polygon([tuple(np.array(q) - lo) for q in hole], fill=0)
        self.depth = distance_transform_edt(np.asarray(full) > 0)
        yaw = self.cam[0]
        self.side = side or 0          # +1: only the right half of the drawing is used, on both sides

    def project(self, p):
        q = (np.asarray(p, float) - self.eye) / self.h.head_size
        return self.view(q, self.cam)[0]

    def facing(self, p, n):
        yaw, pitch = self.cam[0], self.cam[1]
        q = np.asarray(n, float)
        z = -q[:, 0] * np.sin(yaw) + q[:, 2] * np.cos(yaw)
        return -(q[:, 1] * np.sin(pitch) + z * np.cos(pitch))

    def sample(self, uv, im):
        from scipy.ndimage import map_coordinates
        x, y = uv[:, 0] - self.lo[0], uv[:, 1] - self.lo[1]
        if im.ndim == 2:
            return map_coordinates(im, [y, x], order=1, mode="nearest")
        return np.stack([map_coordinates(im[..., k], [y, x], order=1, mode="nearest") for k in range(3)], 1)

    def look(self, p, n):
        """Colour and how much of it to use for points of the head."""
        def one(p, n, copy=False):
            uv = self.project(p)
            near = np.all((uv > self.lo - 60) & (uv < self.lo + np.array(self.depth.shape[::-1]) + 60), 1)
            w = np.zeros(len(p))
            col = np.zeros((len(p), 3), np.float32)
            if near.any():
                q = uv[near]
                q = q + self.warp(q)
                col[near] = self.sample(q, self.im)
                w[near] = step(self.sample(q, self.depth.astype(np.float32)), 5.0, 22.0) * step(self.facing(p[near], n[near]), .12, .38)
                if copy:                              # moles are not mirrored
                    for m in self.once:
                        w[near] *= step(np.linalg.norm(q - m, axis=1), 7, 12)
            return col, w
        flip = np.array([-1, 1, 1])
        c1, w1 = one(p, n)
        c2, w2 = one(p * flip, n * flip, True)
        if self.side:
            use = step(p[:, 0] * self.side, -.006, .006)
            w1, w2 = w1 * use, w2 * (1 - use)
        else:
            w2 = w2 * (1 - w1)
        t = np.maximum(w1 + w2, 1e-6)
        return (c1 * w1[:, None] + c2 * w2[:, None]) / t[:, None], np.clip(w1 + w2, 0, 1)


class Blank:
    """No drawing: the whole face is painted."""

    def __init__(self, h, lips="#9a5a4c", brow=None):
        self.h, self.lips = h, rgb(lips)

    def look(self, p, n):
        from .likeness import SPOTS
        h = self.h
        q = (p - (0, h.head_y, 0)) / h.head_size
        at = {k: ((h.verts[np.array(SPOTS[k])].mean(0) - (0, h.head_y, 0)) / h.head_size) for k in ("mouth", "seam", "lip_top", "lip_low")}
        w = at["mouth"][0]
        x = np.clip(np.abs(q[:, 0]) / w, 0, 1.2)
        mid = at["seam"][1] * (1 - x ** 2) + at["mouth"][1] * x ** 2
        up, lo = (at["lip_top"][1] - at["seam"][1]) * (1 - x ** 2), (at["seam"][1] - at["lip_low"][1]) * (1 - x ** 2) * 1.1
        lip = step(up - (q[:, 1] - mid), -.0012, .0016) * step(lo + (q[:, 1] - mid), -.0012, .0016) * (x < 1) * (q[:, 2] < -.07)
        col = np.broadcast_to(self.lips, (len(p), 3)) * (.9 + .2 * noise(p.astype(np.float32), 500, 5))[:, None]
        seam = (1 - step(np.abs(q[:, 1] - mid), .0006, .0022)) * (x < 1) * (q[:, 2] < -.07)
        return mix(col, rgb("#2a1210"), seam), np.maximum(lip * .75, seam)


def skin(portrait, tone, warm="#b0563c", brow="#1a120e", hairs=0.0, freckles=.25, stubble=None, chest=0.0, lashes=1.0, nail=1.0, sock=None, scalp=None, old=0.0):
    """Painter for bare skin. stubble: function(L) -> 0..1 where the beard shadow continues beyond the drawing."""
    h = portrait.h
    tone, warm, brow = rgb(tone), rgb(warm), rgb(brow)
    from scipy.spatial import cKDTree
    from .likeness import MIRROR
    lids = np.array([6757, 6756, 6755, 6762, 6761, 6760, 6759, 6775, 6773, 6768, 6769, 6764, 6765, 6766, 6771, 6772, 6774, 6776, 6777, 6778, 6770, 6779, 6758])
    lids = lids[lids < len(h.verts)]
    top = cKDTree(np.concatenate([h.verts[lids], h.verts[MIRROR[lids]]]))
    knuckle = [h.arm_point(np.array([.012, h.wrist - k * h.hands, z * h.hands])) for z, k, _, _ in human.FINGERS]
    finger = [(np.array([-.0045, -k - l1, z]) * h.hands + (0, h.wrist, 0)) for z, k, l1, _ in human.FINGERS]

    def paint(L):
        base = np.broadcast_to(tone, (len(L), 3)).astype(np.float32)
        mott = fbm(L.p, 55, 1)
        base = mix(base, warm, np.clip(mott - .45, 0, 1) * .35)
        base = base * (.95 + .1 * noise(L.p, 700, 2))[:, None]
        # arms and hands
        on = L.arm
        a = L.a - (0, h.wrist, 0)
        red = np.zeros(len(L))
        for z, k, l1, l2 in human.FINGERS:
            for yy, r in ((-k, .011), (-k - l1, .008)):
                d = np.sqrt((a[:, 1] / h.hands - yy) ** 2 + (a[:, 2] / h.hands - z) ** 2) / r
                red = np.maximum(red, np.exp(-d ** 2) * (L.n @ np.array([.7, .6, 0]) * np.sign(1) > -9))
        base = mix(base, warm, red * on * .35)
        if hairs:
            hh = step(noise(L.a, (900, 110, 600), 6), .64, .80) * step(-L.a[:, 1], h.upper + .02, h.upper + .1) * step(L.a[:, 1], h.wrist - .03, h.wrist + .02)
            base = mix(base, brow, hh * hairs * on * .55)
        if chest:
            y = L.p[:, 1] - h.sh[1]
            m = np.exp(-(L.p[:, 0] / .07) ** 2) * step(-y, -.02, .06) * step(y, -.34, -.12) * (L.p[:, 2] < -.02) * (1 - on)
            c = step(fbm(L.p, (260, 140, 260), 11, 2), .50, .60) * step(noise(L.p, 800, 3), .25, .5)
            base = mix(base, brow, c * m * chest)
        if stubble is not None:
            s = stubble(L)
            dots = step(noise(L.p, 1500, 7), .45, .75)
            base = mix(base, mix(base, brow, .8), np.clip(s * (.45 + .5 * dots), 0, 1))
        # the drawing's light: under the chin, behind the ears
        down = -L.n[:, 1] * .7 + np.clip((.8 - L.ao) * 1.6, 0, 1) - .15
        sh = step(down + (fbm(L.p, 80, 5) - .5) * .5, .1, .75)
        base = mix(base, base * np.array([.66, .55, .52]), sh * .55)
        base = hatch(L, base, .45, 900, (.6, 1, .3), 3, step(down, .15, .6) * (1 - on))
        base = mix(base, base * .3, step(-L.fine / .0007, .8, 1.6) * .45)
        if freckles:
            base = mix(base, base * .55, step(noise(L.p, 480, 12), .86, .93) * freckles)
        hgt = (noise(L.p, 900, 4) - .5) * .00010
        if old:
            q = (L.p - (0, h.head_y, 0)) / h.head_size
            wob = (fbm(L.p, 30, 41, 2) - .5) * .02
            fore = step(q[:, 1], .160, .170) * step(-q[:, 1], -.212, -.200) * step(-q[:, 2], .03, .06)
            rows = np.abs(np.mod(q[:, 1] + wob * .5 - .5 * q[:, 0] ** 2, .0095) - .00475)
            crow = np.exp(-((np.abs(q[:, 0]) - .062) / .010) ** 2 - ((q[:, 1] - .128) / .014) ** 2)
            fan = np.abs(np.mod(np.arctan2(q[:, 1] - .128, np.abs(q[:, 0]) - .045) + wob * 4, .30) - .15) * .03
            bag = np.exp(-((np.abs(q[:, 0]) - .035) / .018) ** 2) * (1 - step(np.abs(q[:, 1] - .112 - 6 * (np.abs(q[:, 0]) - .035) ** 2), .0003, .0016)) * (q[:, 2] < -.05)
            lines = np.maximum.reduce([(1 - step(rows, .0002, .0012)) * fore * step(noise(L.p, 24, 43), .25, .5), (1 - step(fan, .0002, .0014)) * crow, bag])
            base = mix(base, base * np.array([.50, .38, .35]), lines * old * .8)
            hgt = hgt - lines * .0006
            spots = step(noise(L.p, 95, 44), .80, .86) * step(q[:, 1], .15, .19)
            base = mix(base, base * np.array([.70, .58, .50]), spots * .45 * old)
        col, w = portrait.look(L.p, L.n)
        w = w * (1 - on)
        col = mix(base, col, w)
        if scalp:                                   # what shows between short hair
            col = mix(col, rgb(scalp[0]) * (.7 + .6 * noise(L.p, (1400, 420, 1400), 31))[:, None], np.clip(scalp[1](L), 0, 1))
        if sock:
            s = step(-L.p[:, 1], -sock[1], -sock[1] + .004) * (1 - on)
            col = mix(col, drawn(L, rgb(sock[0]), line=0), s)
        d = top.query(L.p)[0]                       # lash line
        col = mix(col, rgb("#140c0a"), (1 - step(d, .0007, .0019)) * .9 * lashes)
        # nails
        rough = .52 + .15 * mott
        nails = nail_mask(L.a - (0, h.wrist, 0), h.hands, L.n) * on
        col = mix(col, tone * .35 + np.array([.62, .48, .44]) * .8, nails * .8)
        return np.clip(col, 0, 1), rough - nails * .2, 0.0, hgt
    return paint


def nail_mask(q, size, n):
    q = q / size
    out = np.zeros(len(q))
    for z, k, l1, l2 in human.FINGERS:
        y = -k - l1 - l2 + .003
        d = np.maximum(np.abs(q[:, 1] - y) / .0062, np.abs(q[:, 2] - z * 1.05) / .0045)
        out = np.maximum(out, (1 - step(d, .8, 1.05)) * (q[:, 0] > -.009))
    return out


def eye_ball(h, side, iris="#4a2f1e", white="#c4b9b0", open_=1.0, look=(0, 0), size=1.0, pupil=.40, wide=.50):
    """Eyeball part: a sphere that sits where the lids expect it. side +1 = right."""
    from .shapes import Part, grid, fix, weld
    g = human.GROUP == ("helper-r-eye" if side > 0 else "helper-l-eye")
    v = h.verts[np.unique(human.DATA["faces"][g])]
    lo, hi = v.min(0), v.max(0)
    c, r = (lo + hi) / 2, (hi - lo).max() / 2 * size
    a = np.linspace(0, np.pi, 17)
    b = np.linspace(0, 2 * np.pi, 24, endpoint=False)
    way = np.array([look[0], look[1], -1.0])
    way /= np.linalg.norm(way)
    x = np.cross((0, 1, 0), way)
    x /= np.linalg.norm(x)
    y = np.cross(way, x)
    p = np.cos(a)[:, None, None] * way + np.sin(a)[:, None, None] * (np.cos(b)[None, :, None] * x + np.sin(b)[None, :, None] * y)
    ang = np.repeat(a, 24)
    q = grid(17, 24, closed_v=True)
    pts = c + p.reshape(-1, 3) * r
    ir, wh = rgb(iris), rgb(white)
    ri = wide

    def paint(L):
        d = (L.p - c) / r
        d = d / np.maximum(np.linalg.norm(d, axis=1, keepdims=True), 1e-9)
        t = np.arccos(np.clip(d @ way, -1, 1))
        ph = np.arctan2(d @ y, d @ x)
        col = np.broadcast_to(wh, (len(L), 3)) * (1 - .5 * step(d @ y, .05, .50))[:, None]          # shadow of the upper lid
        col = mix(col, np.array([.75, .35, .3]), step(t, .85, 1.5) * .35)
        fib = .75 + .5 * noise(np.stack([np.cos(ph) * 6, np.sin(ph) * 6, t * 2], 1), 1.6, 3)
        disk = ir * fib[:, None] * (.75 + .7 * step(-(d @ y), -.1, .35))[:, None]
        disk = mix(disk, ir * .22, step(t, ri * .78, ri * .98))
        disk = mix(disk, np.array([.015, .012, .012]), 1 - step(t, ri * pupil * .9, ri * pupil * 1.1))
        col = mix(col, disk, 1 - step(t, ri * .97, ri * 1.05))
        glint = np.exp(-(((d @ x) * 1 + .13) ** 2 + ((d @ y) - .16) ** 2) / .0022)
        col = mix(col, np.array([1., 1, 1]), np.clip(glint * 1.4, 0, 1))
        return np.clip(col, 0, 1), .12, 0.0, 0.0
    return Part("eye", pts, fix(pts - c, q), paint=paint, skin=(("head", 1.0),), tris=260, density=2.4)
