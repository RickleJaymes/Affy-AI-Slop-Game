"""Puts clothes on a body: the parts every outfit is made of."""
import numpy as np

from . import cloth, geo, human, rig, shapes
from .geo import step
from .shapes import Part, Surface, thicken


class Dresser:
    def __init__(self, h, log=print):
        self.h, self.log, self.parts, self.shoes = h, log, [], []
        self.faces = human.DATA["faces"][human.SKIN]
        self.w = rig.body_weights(h)
        self.wear = cloth.Wearer(h, self.faces, self.w)
        self.solid = [geo.compact(h.verts, self.faces)]            # what cloth falls on
        self.body = Surface(self.solid[0])

    def add(self, *parts, sides=1):
        for p in parts:
            self.parts.append(p)
            if sides == 2:
                self.parts.append(shapes.mirrored(p))
        return parts[0]

    def y(self, v):
        return self.h.hip - .95 + v

    def near_body(self, q, gap):
        """Nothing starts inside the body."""
        near = np.nonzero(np.ones(len(q), bool))[0]
        q[near] = self.body.above(q[near], gap)
        return q

    def thicker(self, rows):
        """The body with other clothes on, as one closed solid: rows = [(height, how much thicker)]."""
        h = self.h
        y = self.wear.v[:, 1] - h.hip + .95
        r = np.array(rows, float)
        add = np.interp(y, r[:, 0], r[:, 1])
        add = np.where(self.wear.arm > .5, r[-1, 1], add)
        v = h.verts + self.wear.n * add[:, None]
        return [geo.compact(v, self.faces)]

    # ------------------------------------------------------------ cloth

    def garment(self, name, keep, ease, cuts, pin, paint, smooth=8, levels=2, tris=3000, density=1.0, wrinkle=.0025, lip=.035, thick=.0025, over=None, before=None, seed=0, room=.005, **sim):
        """keep(W) -> body vertices, ease(W) -> metres, cuts: functions(q, arm, a) that are positive where the cloth is, pin(q, arm, a) -> 0..1."""
        W = self.wear
        q, f, arm, a = W.shell(keep(W), ease(W), smooth, levels)
        for c in cuts:
            q, f, arm, a = cloth.cut(q, f, c(q, arm, a), arm, a)
        rest = q.copy()
        if wrinkle:
            from heroes.paint import fbm
            n = geo.normals(q, geo.tri(f))
            q = q + n * ((fbm(q.astype(np.float32), 22, seed, 2) - .45) * 2 * wrinkle)[:, None]
        if before is not None:
            q = before(q, arm, a)
        q = self.near_body(q, room)
        if sim.pop("still", False):
            out = q
        else:
            out, f = cloth.drape(q, f, (over or self.solid), pin(q, arm, a), **sim)
        p = Part(name, out, f, rest=rest, arm=arm, a=a, paint=paint, tris=tris, density=density)
        self.log(f"{name}: {len(q)} points")
        return thicken(p, thick, lip)

    def trousers(self, paint, waist=1.075, hem=.045, ease=(.010, .024, .030), name="trousers", tris=3600, grow=.05, frames=26, bend=1.0, flare=0.0, rise=.018, ankle=(.052, .060), stack=0.0, **o):
        """ease at hip, knee and hem."""
        h = self.h
        y = lambda W: W.v[:, 1] - h.hip + .95
        def keep(W):
            return (y(W) > .03) & (y(W) < waist + .06) & (W.arm < .3)
        def eased(W):
            q = y(W)
            return np.interp(q, [hem, .3, .5, .8, 1.0], [ease[2], (ease[1] + ease[2]) / 2, ease[1], ease[0] * 1.4, ease[0]]) + flare * step(-q, -.3, -.05)
        cuts = [lambda q, arm, a: self.y(waist) - q[:, 1], lambda q, arm, a: q[:, 1] - hem - rise * step(-(q[:, 2] - h.footR[2]), -.03, .06)]
        def before(q, arm, a):
            q = self.round_feet(q, hem, ease[2], ankle)
            low = np.nonzero(q[:, 1] < .16)[0]
            if self.shoes:
                on = Surface(*self.shoes)
                for _ in range(3):
                    q[low] = on.above(q[low], .007)
            return q
        return self.garment(name, keep, eased, cuts, lambda q, arm, a: np.maximum(step(q[:, 1], self.y(waist - .06), self.y(waist - .02)), stack * step(-q[:, 1], -hem - rise - .012, -hem - rise)), paint, tris=tris, grow=grow, frames=frames, bend=bend, before=before, smooth=14, **o)

    def round_feet(self, q, hem, ease, ankle):
        """The body has feet where a trouser leg is a tube: rings below the calf get the outline of the ankle."""
        h, out = self.h, q.copy()
        for side in (1, -1):
            m = (q[:, 0] * side > 0) & (q[:, 1] < .32)
            c = np.array([h.footR[0] * side, h.footR[2] + .012])
            d = q[m][:, [0, 2]] - c
            r = np.linalg.norm(d, axis=1, keepdims=True)
            want = np.array(ankle) + ease
            t = step(-q[m, 1], -.32, -.16)[:, None]
            ang = d / np.maximum(r, 1e-6)
            e = 1 / np.sqrt((ang[:, :1] / want[0]) ** 2 + (ang[:, 1:] / want[1]) ** 2)
            out[np.nonzero(m)[0][:, None], [[0, 2]]] = c + ang * (r * (1 - t) + e * t)
        return out

    def top(self, name, paint, ease, hem, sleeve, neck, opening=None, armhole=0.0, pad=0.0, tris=3600, pin=None, tuck=0, gather=0, extra=(), hang=0.0, frames=24, grow=.03, sleeve_ease=.004, **o):
        """Anything with sleeves. ease: torso. hem: height or function(q). sleeve: length down the arm, or None. neck: function(q) > 0 = cloth.
        opening(y) -> half width of an open front."""
        h = self.h
        head = rig.B["head"]
        def keep(W):
            y = W.v[:, 1]
            low = hem - .05 if np.isscalar(hem) else .7
            k = (y > low) & (W.w[:, head] < .75) & ~((W.arm < .5) & (y > h.head_y + .02))
            reach = (sleeve if sleeve else .10) + .035
            return k & ~((W.arm > .5) & (W.a[:, 1] < -min(reach, -h.wrist + .06))) & ~((W.arm < .5) & (y < h.th[1]) & (np.abs(W.v[:, 0]) < .0))
        def eased(W):
            y = W.v[:, 1] - h.hip + .95
            e = np.full(len(y), float(ease)) if np.isscalar(ease) else ease(y)
            e = e + hang * step(-y, -1.15, -.95) + (sleeve_ease(W.a[:, 1]) if callable(sleeve_ease) else sleeve_ease) * W.arm
            if pad:
                e = e + pad * step(-W.a[:, 1], -.03, .02) * step(W.a[:, 1], -.13, -.03) * step(W.n[:, 1], .15, .7)
            return e
        cuts = [lambda q, arm, a: np.where(arm > .5, 1, q[:, 1] - hem if np.isscalar(hem) else hem(q))]
        if sleeve:
            cuts.append(lambda q, arm, a: np.where(arm > .5, a[:, 1] + sleeve, 1))
        else:
            cuts.append(lambda q, arm, a: np.where(arm > .1, a[:, 1] + armhole + .9 * np.maximum(-a[:, 0], 0) * 0 + .0, 1))
        cuts.append(lambda q, arm, a: np.where((arm > .5) & (q[:, 1] < h.sh[1] + .02), 1, neck(q)))
        if opening:
            cuts.append(lambda q, arm, a: np.where((arm < .5) & (q[:, 2] < .0), np.abs(q[:, 0]) - opening(q[:, 1] - h.hip + .95), 1))
        cuts += list(extra)
        hold = pin or (lambda q, arm, a: np.maximum(step(q[:, 1], h.sh[1] + .015, h.sh[1] + .05) * (1 - step(np.abs(q[:, 0]), h.sh[0] - .03, h.sh[0] + .02)), step(-q[:, 1], -tuck - .03, -tuck) if tuck else (np.maximum(np.where(arm < .5, step(-q[:, 1], -hem - .035, -hem - .015), 0), np.where(arm > .5, step(-a[:, 1], sleeve - .035, sleeve - .015), 0)) if gather else 0)))
        return self.garment(name, keep, eased, cuts, hold, paint, tris=tris, frames=frames, grow=grow, **o)

    def trunk(self, part):
        """A garment without its sleeves, for things that go around the chest."""
        return geo.compact(part.v, part.f[(part.arm[part.f] < .35).all(1)])

    def path(self, on, points, n=70, smooth=5):
        """Line of points drawn roughly (x, height, z): laid on a surface by looking at it from outside."""
        p = shapes.curve(np.asarray(points, float), n)
        way = shapes.unit(np.stack([p[:, 0] * .25, np.maximum(p[:, 1] - self.y(1.42), 0) * 2.2, p[:, 2]], 1))
        c, nor, hit = on.cast(p + way * .30, -way, .55)
        c = np.where(hit[:, None], c, on.near(p)[0])
        for _ in range(smooth):
            c[1:-1] = c[1:-1] * .5 + (c[:-2] + c[2:]) * .25
        q, nor, hit = on.cast(c + way * .10, -way, .2)
        return np.where(hit[:, None], q + nor * .004, c)             # a little outside, so that the outer side of the cloth is found

    def roll(self, on, at, paint, width=.045, thick=.007, folds=2, tris=420, slope=.0, name="cuff", n=40, grow=1.0):
        """Rolled-up sleeve: a thick band around the arm at `at` metres below the shoulder joint, on a garment."""
        h = self.h
        ang = np.linspace(0, 2 * np.pi, n, endpoint=False)
        way = np.stack([np.cos(ang), 0 * ang, np.sin(ang)], 1)
        origin = h.arm_point(np.zeros((1, 3)))
        turn = lambda q: h.arm_point(q) - origin
        rows, dist = [], []
        prof = []
        k = 5
        prof.append((-width * .5, -.006))
        for f in range(folds):                               # each fold a soft bulge, the lower ones wider
            for i in range(k):
                a = i / (k - 1)
                prof.append((-width * .5 + width * (f + a) / folds, thick * (.55 + .45 * np.sin(np.pi * min(max(a, .06), .94))) * (1.0 - .16 * f)))
        prof.append((width * .5, -.006))
        r = []
        for yy in np.linspace(-width * .5, width * .5, 7):
            p, _, hit = on.cast(h.arm_point(way * .16 + (0, -at + yy, 0)), turn(-way), .16)
            r.append(np.where(hit, np.linalg.norm(p - h.arm_point(np.tile([[0, -at + yy, 0]], (n, 1))), axis=1), np.nan))
        r = np.array(r)
        r = np.where(np.isnan(r), np.nanmedian(r), r)
        base = r.max(0)
        for _ in range(3):
            base = base * .5 + (np.roll(base, 1) + np.roll(base, -1)) * .25
        from heroes.paint import noise
        for y_, t in prof:
            wob = (noise(np.stack([np.cos(ang) * 2, np.sin(ang) * 2, 0 * ang + y_ * 60], 1).astype(np.float32), 1.3, 5) - .5) * .006
            rows.append(way * ((base + t) * grow + (wob if t > 0 else 0))[:, None] + np.array([0, -at + y_, 0]) + np.stack([0 * ang, slope * np.cos(ang) + wob * .6, 0 * ang], 1))
            dist.append(np.full(n, y_ + width * .5))
        g = np.stack(rows, 1)
        m = g.shape[1]
        v = g.reshape(-1, 3)
        f = shapes.fix(v * (1, 0, 1), shapes.grid(n, m, closed_u=True))
        uv = np.stack([np.repeat(ang * .05, m), np.stack(dist, 1).ravel()], 1)
        e = np.minimum(uv[:, 1], width - uv[:, 1])
        return Part(name, h.arm_point(v), f, paint=paint, skin="cloth", uv=uv, rest=h.arm_point(v), a=v, arm=np.ones(len(v)), edge=np.maximum(e, 0), tris=tris)

    def hang(self, name, points, length, paint, folds=0.0, waves=4, m=26, n=30, thick=.0025, tris=500, slant=None, over=None, pin_rows=1, still=False, out=.0, **o):
        """A cloth fixed along a line of points (seen from outside from left to right), falling down."""
        top = shapes.curve(np.asarray(points, float), n)
        s = np.linspace(0, 1, n)
        w = np.linspace(0, 1, m)
        long = np.broadcast_to(length, n) if np.ndim(length) == 0 else np.interp(s, np.linspace(0, 1, len(length)), length)
        t = shapes.unit(np.gradient(top, axis=0))
        side = shapes.unit(np.cross(t, (0, 1, 0)))
        if (side * (top - (0, 0, 0)) * (1, 0, 1)).sum() < 0:
            side = -side
        v = top[:, None] - np.array([0, 1, 0]) * (long[:, None] * w)[:, :, None] + side[:, None] * (folds * np.sin(s * waves * 2 * np.pi)[:, None] * np.sqrt(w)[None] + out * w[None])[:, :, None]
        v = v.reshape(-1, 3)
        f = shapes.grid(n, m)
        fn = np.cross(v[f[:, 1]] - v[f[:, 0]], v[f[:, 3]] - v[f[:, 0]])
        if (fn * np.repeat(side, m, 0)[f[:, 0]]).sum() < 0:
            f = shapes.flip(f)
        along = np.r_[0, np.cumsum(np.linalg.norm(np.diff(top, axis=0), axis=1))]
        rest = np.stack([np.repeat(along, m) - along[-1] / 2, -(long[:, None] * w).ravel(), 0 * v[:, 0]], 1)
        q, f = cloth.subdivide(v, f, 1)
        rest, _ = cloth.subdivide(rest, shapes.grid(n, m), 1)
        pin = step(rest[:, 1], -.012 * pin_rows, -.004)
        if not still:
            q, f = cloth.drape(q, f, over or self.solid, pin, **{"frames": 24, "grow": .02, "bend": .8, "stiff": 8, **o})
        p = Part(name, q, f, paint=paint, rest=rest, uv=rest[:, :2], tris=tris)
        self.log(f"{name}: {len(q)} points")
        return thicken(p, thick, .02)

    def pouch(self, on, x, y, size, depth, paint, out=(0, 0, -1), flap=None, flap_paint=None, tris=90, lift=.001, back=.25, name="pouch", z=0.0, buckle=None, round_=.004, origin=None, **o):
        """A bag sewn on a surface: x to the wearer's right, y up from the floor (at the origin). flap = its length."""
        w, h_ = size[0] / 2, size[1] / 2
        out = shapes.unit(np.asarray(out, float))
        right = np.cross(shapes.UP, out)
        c = np.array([x, self.y(y), z]) if origin is None else np.asarray(origin, float)
        c = c - out * (c @ out) if origin is None else c
        k = .008
        poly = [(-w + k, h_), (w - k, h_), (w, h_ - k), (w, -h_ + k), (w - k, -h_), (-w + k, -h_), (-w, -h_ + k), (-w, h_ - k)]
        parts = [shapes.patch(name, on, poly, c, right, shapes.UP, lift=lift, thick=depth, puff=depth * .22, step=.008, back=back, round_=round_, paint=paint, tris=tris, smooth=8, **o)]
        if flap:
            lay = Surface((parts[0].v, parts[0].f), *on.meshes)
            fp = [(-w - .003, h_ + .004), (w + .003, h_ + .004), (w + .003, h_ - flap + .006), (w - .006, h_ - flap), (-w + .006, h_ - flap), (-w - .003, h_ - flap + .006)]
            parts.append(shapes.patch(name + " flap", lay, fp, c, right, shapes.UP, lift=.001, thick=.004, step=.008, back=back, paint=flap_paint or paint, tris=max(tris // 2, 40), smooth=2, **o))
        return parts

    def neckline(self, front, back, up=0.0):
        """Height of a collar seam around the neck by direction (0 = front, pi = back); at the sides it lies where the neck grows out of the shoulders."""
        if not hasattr(self, "side"):
            p, _, hit = self.body.cast(np.array([[.085, self.h.head_y + .02, .02]]), (0, -1, 0), .3)
            self.side = p[0, 1] if hit[0] else self.h.head_y - .012
        top = self.side + up
        def y(ang):
            c = np.cos(ang)
            return np.where(c > 0, top + (front - top) * np.abs(c) ** 1.3, top + (back - top) * np.abs(c) ** 1.6)
        return y

    def below(self, line, add=0.0, z=-.004):
        """Cut for cloth that ends at a neckline."""
        return lambda q: line(np.arctan2(q[:, 0], -(q[:, 2] - z))) + add - q[:, 1]

    def base_line(self, line, gap=.06, n=44, out=.004, z=-.004, on=None):
        """The collar seam itself: from the right front around the back to the left front. gap: half opening in front (metres)."""
        a0 = np.arcsin(np.clip(gap / .078, 0, 1))
        ang = np.linspace(a0, 2 * np.pi - a0, n)
        way = np.stack([np.sin(ang), 0 * ang, -np.cos(ang)], 1)
        p = way * (.080, 0, .068) + np.stack([0 * ang, line(ang), 0 * ang + z], 1)
        on = on or self.body
        for _ in range(3):
            p, nor = on.near(p)
            p[:, 1] = line(np.arctan2(p[:, 0], -(p[:, 2] - z)))
        for _ in range(6):
            p[1:-1] = p[1:-1] * .5 + (p[:-2] + p[2:]) * .25
        return p + way * out, way

    # ------------------------------------------------------------ the person

    def flesh(self, name, tone, iris, tris=9500, density=1.7, side=None, holes=(), once=(), mend=(), eye={}, feet=True, **o):
        """Skin with the face of the sheet, and the eyes."""
        from .skin import Blank, Portrait, eye_ball, skin
        W = self.wear
        faces = self.faces if feet else self.faces[self.h.verts[self.faces][:, :, 1].min(1) > .27]        # boots need no feet
        p = Part("skin", self.h.verts, faces, a=W.a, arm=W.arm, paint=skin(Portrait(name, self.h, tone, side, holes, once, mend) if name else Blank(self.h), tone, **o), tris=tris, density=density)
        self.add(p)
        for s in (1, -1):
            self.add(eye_ball(self.h, s, iris, **eye))
        return p


def hairline(rows):
    """rows: (forward position z, lowest height of the hair) in head space -> function that is positive where hair grows."""
    r = np.array(rows, float)
    return lambda q: q[:, 1] - np.interp(q[:, 2], r[:, 0], r[:, 1])
