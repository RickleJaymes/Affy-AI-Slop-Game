"""Shoes: a sole with a proper outline, an upper that is pulled over it, laces and trim. Right foot; the left one is its mirror image."""
import numpy as np

from heroes.paint import fbm, mix, noise, rgb

from . import geo
from .geo import step
from .paint import drawn
from .shapes import Part, Surface, box, curve, fix, grid, join, strap, tube, unit

# plan of a right shoe: (outward, forward), heel at 0, toe tip at 1; the big toe is on the inner (-) side
PLAN = [(0, 0), (.115, .015), (.185, .10), (.19, .25), (.175, .42), (.225, .58), (.26, .70), (.225, .84), (.12, .95), (-.02, 1.0), (-.14, .95), (-.205, .84), (-.215, .68), (-.17, .50), (-.135, .36), (-.165, .2), (-.165, .08), (-.105, .012)]
ROUND = [(q[0], q[1]) for q in PLAN]
SHARP = [(0, 0), (.11, .015), (.175, .10), (.18, .25), (.165, .42), (.205, .58), (.228, .70), (.185, .85), (.09, .96), (-.02, 1.0), (-.12, .955), (-.175, .85), (-.19, .68), (-.155, .50), (-.125, .36), (-.155, .2), (-.155, .08), (-.10, .012)]


class Shoe:
    def __init__(self, h, plan=ROUND, length=.30, width=1.0, sole=.026, heel=.0, top=.105, throat=(.036, .058), toe=.066, shaft=0.0, shaft_r=(.05, .058), back=.072, yaw=.13, lip=.004, n=72, m=22):
        from scipy.interpolate import CubicSpline
        self.h = h
        self.foot = np.array([abs(h.footR[0]), 0, h.footR[2]])
        self.c, self.s = np.cos(yaw), np.sin(yaw)
        p = np.array(plan + plan[:1]) * (length * width, length)
        t = np.r_[0, np.cumsum(np.linalg.norm(np.diff(p, axis=0), axis=1))]
        self.t = np.linspace(0, 1, n, endpoint=False)
        o = CubicSpline(t / t[-1], p, bc_type="periodic")(self.t)              # outward, forward from the heel
        self.o = np.stack([o[:, 0], back - o[:, 1]], 1)                          # x, z in the shoe's own frame
        self.length, self.sole, self.heel, self.top, self.n = length, sole, heel, top, n
        ang = np.arctan2(self.o[:, 0] / .05, -(self.o[:, 1] + .0) / .15)         # 0 = toe
        # columns end at the opening, evenly around the ankle
        a2 = np.unwrap(np.arctan2(self.o[:, 0], np.where(self.o[:, 1] < 0, -self.o[:, 1] * .35, -self.o[:, 1])))
        end = np.stack([np.sin(a2) * throat[0], np.full(n, top), -np.cos(a2) * throat[1] + .006], 1)
        front = step(-self.o[:, 1], -.02, .20)
        P0 = np.stack([self.o[:, 0], np.full(n, sole), self.o[:, 1]], 1)
        out = unit(np.stack([self.o[:, 0], 0 * self.o[:, 0], (self.o[:, 1] + .06) * .5], 1))
        end[:, 1] += -.012 * np.exp(-(np.abs(a2) / 2 - np.pi / 4) ** 2 / .3) + .004 * (np.cos(a2) < -.5)
        C1 = P0 + np.array([0, 1, 0]) * ((toe - sole) * (.95 - .15 * front))[:, None] + out * .005
        mid = P0 * .42 + end * .58
        C2 = np.stack([end[:, 0] * 1.12 + P0[:, 0] * .10 * front, end[:, 1] * (1 - .16 * front) - .006, end[:, 2] * .72 + P0[:, 2] * .28 * front + end[:, 2] * .28 * (1 - front)], 1)
        u = np.linspace(0, 1, m) ** .9
        b = np.stack([(1 - u) ** 3, 3 * u * (1 - u) ** 2, 3 * u ** 2 * (1 - u), u ** 3])
        rows = np.einsum("ku,kn...->nu...", b, np.stack([P0, C1, C2, end]))
        uu = [np.broadcast_to(u, (n, m))]
        if shaft:
            k = max(int(shaft / .008), 3)
            extra = []
            for i in range(1, k + 1):
                a = i / k
                r = (shaft_r[0] * a + throat[0] * (1 - a), shaft_r[1] * a + throat[1] * (1 - a))
                extra.append(np.stack([np.sin(a2) * r[0], end[:, 1] * (1 - a) + (top + shaft) * a, -np.cos(a2) * r[1] + .006 + a * .004], 1))
            rows = np.concatenate([rows, np.stack(extra, 1)], 1)
            uu.append(np.broadcast_to(1 + np.arange(1, k + 1) / k, (n, k)))
        self.rows, self.u = rows, np.concatenate(uu, 1)
        self.a2 = a2

    def place(self, p):
        q = p.copy()
        # turned outward: the toe (-z) goes to +x
        q[:, 0] = p[:, 0] * self.c - p[:, 2] * self.s
        q[:, 2] = p[:, 0] * self.s + p[:, 2] * self.c
        return q + self.foot

    def part(self, name, v, f, uv, paint, tris, **o):
        return Part(name, self.place(v), f, uv=uv, paint=paint, skin=(("shin_r", 1.0),), tris=tris, rest=v, **o)

    def upper(self, paint, tris=900):
        n, m = self.rows.shape[:2]
        v = self.rows.reshape(-1, 3)
        f = fix(v - v.mean(0), grid(n, m, closed_u=True))
        uv = np.stack([np.repeat(self.a2, m), self.u.ravel()], 1)
        p = self.part("shoe", v, f, uv, paint, tris)
        return p

    def surface(self):
        """In the shoe's own frame."""
        n, m = self.rows.shape[:2]
        v = self.rows.reshape(-1, 3)
        return Surface((v, fix(v - v.mean(0), grid(n, m, closed_u=True))))

    def bottom(self, paint, out=.004, tris=300, heel_from=.62, lift=0.0, edge=.002):
        """Sole: outline pushed out, straight walls with round edges, an arch in front of the heel."""
        n = self.n
        o = self.o
        d = unit(np.roll(o, -1, 0) - np.roll(o, 1, 0))
        nor = np.stack([d[:, 1], -d[:, 0]], 1)
        if (nor * (o - o.mean(0))).sum() < 0:
            nor = -nor
        z = (o[:, 1] - o[:, 1].min()) / self.length                       # 0 toe .. 1 heel
        spring = .006 * step(-z, -.22, 0.0)                              # toe lifts off the ground a little
        arch = self.heel * step(z, .34, .5) * (1 - step(z, heel_from - .03, heel_from + .0))
        rows = []
        for y, w in ((0, -.004), (edge, 0), (.5, .0), (1, 0), (1, -.003), (1, -.016)):
            h = (y * self.sole if y in (0, .5, 1) else y)
            h = h * np.ones(n) + (0 if y == 1 else 0) + spring * (1 - y * .7) * (y < 1)
            if y in (0, edge):
                h = h + np.minimum(arch, self.sole * .7)
            q = o + nor * (out + w)
            rows.append(np.stack([q[:, 0], h + (.0015 if w == -.003 else 0), q[:, 1]], 1))
        g = np.stack(rows, 1)
        m = g.shape[1]
        v = np.concatenate([g.reshape(-1, 3), [g[:, 0].mean(0)]])
        f = grid(n, m, closed_u=True)
        i = np.arange(n) * m
        cap = np.stack([np.full(n, n * m), i, np.roll(i, -1), np.roll(i, -1)], 1)
        f = np.concatenate([f, cap])
        k = v - v.mean(0)
        t = geo.tri(f[:-n])
        fn = np.cross(v[t[:, 1]] - v[t[:, 0]], v[t[:, 2]] - v[t[:, 0]])
        from .shapes import flip
        if (fn[:, [0, 2]] * k[t[:, 0]][:, [0, 2]]).sum() < 0:
            f = np.concatenate([flip(f[:-n]), cap])
        c = f[-n:]
        fn = np.cross(v[c[:, 1]] - v[c[:, 0]], v[c[:, 2]] - v[c[:, 0]])
        if fn[:, 1].sum() > 0:
            f = np.concatenate([f[:-n], flip(c)])
        uv = np.stack([np.r_[np.repeat(self.a2, m), 0], np.r_[np.tile(np.arange(m), n), 0]], 1)
        return self.part("sole", v, f, uv, paint, tris)

    def lace(self, paint, count=5, start=.52, end=.97, half=.021, r=.0022, shaft=0, bow=True, tris=320):
        """Laces across the instep with a bow. start/end along the front column."""
        n, m = self.rows.shape[:2]
        front = int(np.argmin(np.abs((self.a2 + np.pi) % (2 * np.pi) - np.pi)))
        line = self.rows[front]
        u = self.u[front]
        on = self.surface()
        marks = np.concatenate([np.linspace(start, end, count), 1 + np.linspace(.15, .9, shaft) if shaft else []])
        c = np.stack([np.interp(marks, u, line[:, k]) for k in range(3)], 1)
        out = []
        def across(a, b, sag=.0):
            p = a + (b - a) * np.linspace(0, 1, 9)[:, None]
            q, nn = on.near(p)
            q = q + nn * (r * .9 + sag * np.sin(np.linspace(0, np.pi, 9))[:, None])
            v, f, uv = tube(q, r, 6, flat=.6)
            out.append(self.part("lace", v, f, uv, paint, 40))
        H = np.array([half, 0, 0])
        for i in range(len(c)):
            across(c[i] - H, c[i] + H)
            if i + 1 < len(c):
                across(c[i] - H, c[i + 1] + H, .001), across(c[i] + H, c[i + 1] - H, .0018)
        if bow:
            k = c[-1]
            q, nn = on.near(k[None])
            q = q[0] + nn[0] * .005
            for s in (-1, 1):
                loop = curve([q, q + (s * .018, .012, -.010), q + (s * .036, .002, -.012), q + (s * .030, -.010, -.010), q + (s * .010, -.003, -.004), q], 18)
                v, f, uv = tube(loop, r * .95, 6, flat=.7)
                out.append(self.part("lace", v, f, uv, paint, 60))
                v, f, uv = tube(curve([q, q + (s * .012, -.010, -.012), q + (s * .022, -.026, -.018)], 9), r * .95, 6, flat=.7)
                out.append(self.part("lace", v, f, uv, paint, 24))
        return join("laces", out, paint=paint, tris=tris, density=1.2)


def polish(color, seams=(), rough=.22, sole="#1b1614", shine=.55, wear=0.0, zones=None, dirt=None):
    """Upper leather. seams: functions(theta, u, L) -> metres-ish distance. zones(theta, u, L, col) -> col."""
    color = rgb(color)

    def paint(L):
        th, u = L.uv[:, 0], L.uv[:, 1]
        th = (th + np.pi) % (2 * np.pi) - np.pi
        col = np.broadcast_to(color, (len(L), 3)).astype(np.float32) * (.95 + .1 * fbm(L.p, 60, 3))[:, None]
        r = np.full(len(L), rough, np.float32)
        if zones:
            col, r = zones(th, u, L, col, r)
        col = drawn(L, col, shade=.5, line=0)
        up = step(L.n[:, 1] + (fbm(L.p, (40, 40, 160), 5) - .5) * .5, .62, .86)
        col = mix(col, 1 - (1 - col) * (1 - shine), up * .7)
        h = np.zeros(len(L))
        for s in seams:
            d = np.abs(s(th, u, L))
            col = mix(col, col * .2, (1 - step(d, .0006, .0016)) * .85)
            h -= np.exp(-(d / .0015) ** 2) * .0008
        col = mix(col, col * .25, (1 - step(u, .02, .07)) * .7)                   # where it meets the sole
        if dirt:
            col, r = dirt(L, col, r)
        return col, r, 0.0, h
    return paint


def rubber(color="#1b1614", rough=.6, line=None, tread=True, dirt=None):
    color = rgb(color)

    def paint(L):
        col = np.broadcast_to(color, (len(L), 3)).astype(np.float32) * (.9 + .2 * fbm(L.p, 70, 2))[:, None]
        col = drawn(L, col, shade=.5, line=0)
        y = L.rest[:, 1]
        if line:
            for at, c, w in line:
                col = mix(col, rgb(c), 1 - step(np.abs(y - at), w * .5, w * .5 + .0006))
        h = np.zeros(len(L))
        if tread:
            t = np.sin((L.rest[:, 0] + L.rest[:, 2]) * 420) > .2
            h = np.where(y < .006, t * .0012, 0)
            col = mix(col, col * .4, (y < .006) * (~t) * .8)
        r = np.full(len(L), rough, np.float32)
        if dirt:
            col, r = dirt(L, col, r)
        return col, r, 0.0, h
    return paint
