"""Clothes: how garments are cut, fold and get dirty. Everything is a layer around the body (see paint.Layer)."""
import numpy as np

import anatomy
from anatomy import bump, loft
from sdf import *

from .paint import Layer, fbm, mix, noise, ramp, rgb


class Fit:
    """The bare body around some points, in every space the clothes need. y is height for a .95 m hip."""

    def __init__(self, s, p):
        self.s, self.p = s, p
        self.m = p.copy()
        self.m[:, 0] = np.abs(p[:, 0])
        self.side = np.sign(p[:, 0])                  # + is the right hand side
        self.y0 = s.hip - .95
        self.x, self.y, self.z, self.ax = p[:, 0], p[:, 1] - self.y0, p[:, 2], self.m[:, 0]
        self.a, self.g = s.arm_local(self.m), s.leg_local(self.m)
        self.chest = anatomy.torso(s, p, self.m, self.y0)
        # shoulders slope: the upper arm starts slim, or it stands up like a pad when the arm hangs
        self.arm = anatomy.arm(s, self.a) + .016 * s.limb * ramp(self.a[:, 1], -.13, -.01)
        # the slope of the shoulders and the front of the armpit follow how broad somebody is
        k = .5 + .5 * s.fat * s.chest
        self.chest = smin(self.chest, cone(self.m, (.05, 1.512 + self.y0, .014), (s.sh[0] - .018, s.sh[1] - .006, .002), .044 * k, .048 * k), .045)
        self.chest = smin(self.chest, cone(self.m, (.09, 1.40 + self.y0, -.045 * k), (s.sh[0] - .025, s.sh[1] - .045, -.012), .048 * k, .046 * k), .05)
        self.chest = smin(self.chest, cone(self.m, (.09, 1.385 + self.y0, .05), (s.sh[0] - .025, s.sh[1] - .05, .018), .046 * k, .044 * k), .05)
        self.hand, self.nails = anatomy.hand(self.a - v(0, s.wrist, 0), s.hands)
        self.leg = anatomy.leg(s, self.g)
        self.ang = np.arctan2(p[:, 0], -p[:, 2])
        self.aang = np.arctan2(self.a[:, 0], -self.a[:, 2])
        self.gang = np.arctan2(self.g[:, 0], -self.g[:, 2])
        self.t = s.thigh
        # angles for fold patterns: no jump at the back
        self.fang, self.faang, self.fgang = (1.8 * np.sin(q + .6) for q in (self.ang, self.aang, self.gang))
        self.round = np.abs(self.ang) + .5 * np.sin(self.ang)


def ridge(u, w, seed=0, sharp=1.7):
    """Rounded folds running along w, 0..1."""
    n = noise(np.stack([u, w, u * 0 + seed * 3.1], 1).astype(f32), 1.0, seed)
    return (1 - np.abs(2 * n - 1)) ** sharp


def shell(d, inner, outer):
    return np.maximum(d - outer, inner - d)


# ---------------------------------------------------------------- flat pieces laid on a surface

class Patch:
    """A piece of cloth or leather cut to a 2D outline and laid on a surface. `space`: front, back, thigh (its
    outer side), arm (outer side)."""

    def __init__(self, pts, space="front", side=0, corner=.004):
        self.pts, self.space, self.side, self.corner = pts, space, side, corner

    def flat(self, f):
        """Distance to the outline, negative inside."""
        if self.space in ("front", "back"):
            x = f.ax if self.side == 0 else f.x * self.side
            d = polygon(x, f.y, self.pts)
            wrong = f.z - .03 if self.space == "front" else -.03 - f.z
        elif self.space == "thigh":
            d = polygon(f.g[:, 2], f.g[:, 1] + f.t, self.pts)
            wrong = -f.g[:, 0] + .005
        elif self.space == "shin":
            d = polygon(f.g[:, 0], f.g[:, 1] + f.t, self.pts)
            wrong = f.g[:, 2] - .0
        else:
            d = polygon(f.a[:, 2], f.a[:, 1], self.pts)
            wrong = -f.a[:, 0] + .005
        d = np.maximum(d, wrong)
        if self.side and self.space not in ("front", "back"):
            d = np.where(f.side == self.side, d, 9)
        return d

    def on(self, f, surface, thick=.005, sink=.004, puff=0.0):
        flat = self.flat(f)
        top = thick + puff * np.clip(-flat / .02, 0, 1) ** .6 if puff else thick
        return smax(np.maximum(surface - top, -sink - surface), flat, self.corner)


def rect(x0, x1, y0, y1):
    return [(x0, y0), (x1, y0), (x1, y1), (x0, y1)]


def strap(f, surface, center, half, thick=.0045, sink=.003):
    """`center`: signed distance to the strap's middle line."""
    return smax(np.maximum(surface - thick, -sink - surface), np.abs(center) - half, .002)


def buckle(q, half=(.021, .015), wire=.0032, depth=.003, prong=True):
    """Rectangular frame lying in the xy plane of q."""
    frame = np.abs(np.maximum(np.abs(q[:, 0]) - half[0], np.abs(q[:, 1]) - half[1])) - wire
    d = smax(frame, np.abs(q[:, 2]) - depth, .0015)
    if prong:
        d = np.minimum(d, cone(q, (-half[0], 0, -depth), (half[0], 0, -depth), .0018, .0018))
    return d


def button(p, at, r=.0075, thick=.0028, holes=True):
    q = p - v(*at)
    d = cylinder(p, at, 2, r, thick, .0012)
    if holes:
        d = np.maximum(d, -(np.hypot(np.abs(q[:, 0]) - r * .28, np.abs(q[:, 1]) - r * .28) - r * .13))
    return d


# ---------------------------------------------------------------- garments

def torso_folds(f, k=1.0):
    y, mx, ang = f.y, f.ax, f.fang
    d = .0085 * ridge(y * 24 + np.cos(f.ang * 2) * .8, ang * 1.1, 1) * bump(y, 1.05, .075)
    d = d + .0065 * ridge((y * .75 + mx * 1.1) * 27, (y - mx) * 5 + f.side, 2) * bump(y, 1.32, .1) * ramp(mx, .03, .13)
    d = d + .0045 * ridge(f.x * 17 + y * 7, y * 5 + 3, 3) * ramp(-y, -1.4, -1.1)
    return d * k


def sleeve_folds(f, k=1.0):
    ay, an, u = f.a[:, 1], f.faang, f.s.upper
    d = .0085 * ridge(ay * 40 + np.cos(f.aang) * .9 + f.side, an * .9, 4) * bump(ay, -u, .08)
    d = d + .0065 * ridge(ay * 27 + an * .7, an * .8 + f.side * 2, 5) * bump(ay, -.12, .1)
    d = d + .0065 * ridge(ay * 44 + an * .4, an * .9 + f.side * 3, 6) * bump(ay, -u - .19, .07)
    return d * k


def pants_folds(f, k=1.0, stack=1.0):
    gy, an, t = f.g[:, 1], f.fgang, f.t
    d = .0085 * ridge(gy * 33 + np.cos(f.gang) * 1.0 + f.side, an * .9, 7) * bump(gy, -t, .1)
    d = d + .0135 * stack * ridge(gy * 31 + np.sin(f.gang) * .8 + f.side * 2, an * .8, 8) * bump(gy, -t - .33, .085)
    d = d + .0065 * ridge(an * 1.6 + gy * 6 + f.side, gy * 7, 9) * bump(gy, -t * .45, .17)
    d = d + .0050 * ridge((f.ax * .9 + f.y) * 30, f.ax * 9, 10) * bump(f.y, .87, .06) * (f.z < .05)
    return d * k


def tube(f, widths, square=2.2):
    """Trouser leg: (depth factor, thigh, knee, calf, hem) radii."""
    t, l = f.t, 1.0
    th, kn, ca, he = widths
    rows = [(.05, th * 1.0, th * 1.12, 0, .004), (-.06, th * 1.03, th * 1.13, 0, .003), (-t * .5, (th + kn) * .5, (th + kn) * .54, 0, 0), (-t + .02, kn, kn * 1.08, 0, -.003), (-t - .16, ca, ca * 1.1, 0, .008),
            (-t - .3, he, he * 1.08, 0, .006), (-t - .44, he, he * 1.1, 0, .004)]
    return loft(f.g[:, 1], f.g[:, 0], f.g[:, 2], rows, square)


def seat(f, w=.166, dpt=.12, rear=1.0, top=1.06):
    s = f.s
    d = loft(f.y, f.x, f.z, [(.85, w * .8, dpt * .88, 0, .004), (.94, w, dpt, 0, .006), (1.0, w * .97, dpt * .95, 0, .004), (top, w * .9, dpt * .88, 0, .002)], 2.5)
    return smin(d, ellipsoid(f.m, (.076 * w / .166, .93, .07 * dpt / .12), (.077 * w / .166, .085 * rear, .066 * rear)), .035)


def trousers(f, widths, w=.166, depth=.12, rear=1.0, folds=1.0, stack=1.0, hem=.05, top=1.03):
    legs = np.maximum(tube(f, widths), f.g[:, 1] - .03)
    d = smin(seat(f, w, depth, rear), legs, .035) - pants_folds(f, folds, stack)
    fly = np.maximum(np.abs(f.x - .004) - .0165 + np.clip(.93 - f.y, 0, 1) * .3, np.maximum(f.z, .885 - f.y))
    d = np.minimum(d, smax(shell(d, -.004, .0022), fly, .001))
    d = d + np.exp(-(np.abs(np.abs(f.gang) - np.pi / 2) * .07 / .0022) ** 2) * .0012 * (f.g[:, 1] < -.05)      # side seam
    d = smax(d, -(f.g[:, 1] + f.t + .44 - hem), .004)
    return smax(d, f.y - top, .004)


def sleeve(f, cuff, ease=.012, folds=1.0, body=None):
    """Sleeve down to `cuff` metres from the shoulder, joined to the shirt."""
    d = f.arm - ease - sleeve_folds(f, folds)
    return smax(np.maximum(d, f.a[:, 1] - .03), -(f.a[:, 1] + cuff), .004)


def shirt_body(f, ease=.012, folds=1.0, loose=.014, low=.9):
    d = f.chest - ease - loose * ramp(-f.y, -1.26, -1.0) - torso_folds(f, folds)
    return smax(d, low - f.y, .004)


def cuff(f, at, half=.013, out=.016, folds=0.0):
    d = smax(shell(f.arm, .001, out), np.abs(f.a[:, 1] + at) - half, .004)
    return d - folds * ridge(f.a[:, 1] * 90, f.faang * 1.4, 12) * .006


def neck_hole(f, r=.082, drop=0.0, lift=0.0):
    """Negative inside the collar opening."""
    s = f.s
    return length((f.p - v(0, s.head_y - .03 + lift, -.02)) * v(1, .8, 1)) - r


def standing_collar(f, height=.036, r=.075, lean=.3, gap=.02, thick=.0035, y=-.052, flare=.35, closed=False):
    """Ring around the neck. An open one ends at the sides, where the flaps in front take over."""
    c = (f.p - v(0, f.s.head_y + y + .02, .010)) @ rot("x", lean)
    d = np.abs(np.hypot(c[:, 0], c[:, 2]) - r - c[:, 1] * flare) - thick
    d = smax(d, np.abs(c[:, 1]) - height * .5, .003)
    return smax(d, gap - np.abs(c[:, 0]) - np.where(c[:, 2] > 0, 9, 0) if closed else -.012 - c[:, 2], .003)


# ---------------------------------------------------------------- feet

def shoe(f, kind):
    """(upper, sole, laces, toe) distances of a boot or shoe. Heel at the back (+z)."""
    s = f.s
    q = f.g - v(0, -s.thigh - .41, 0)
    x, y, z = q[:, 0], q[:, 1], q[:, 2]
    k = {"work": 1.1, "combat": 1.04, "clog": 1.1, "derby": 1.06, "loafer": 1.0, "sneaker": 1.03}[kind]
    foot = loft(-z, x, y, [(-.078, .02 * k, .026, 0, .036), (-.055, .036 * k, .042, 0, .046), (0, .04 * k, .049, 0, .052), (.06, .043 * k, .042, .001, .045), (.115, .049 * k, .031, .004, .035),
                           (.165, .046 * k, .026, .005, .03), (.2, .026 * k, .017, .003, .027), (.208, .006, .005, .002, .026)], 2.35)
    tall = {"work": .17, "combat": .25, "clog": .1, "derby": .085, "loafer": .072, "sneaker": .085}[kind]
    if tall > .12:
        w = .056 if kind == "work" else .057
        shaft = loft(y, x, z, [(.03, .043, .054, 0, .012), (.08, .046, .056, 0, .01), (tall * .7, w * .96, w * 1.08, 0, .008), (tall, w, w * 1.1, 0, .007)], 2.3)
        d = smin(foot, shaft, .03)
        d = smin(d, np.abs(np.hypot(x, z - .008) - w) - .003 + np.maximum(np.abs(y - tall + .005) - .006, 0), .008)
    else:
        d = smin(foot, loft(y, x, z, [(.03, .04, .055, 0, .01), (tall, .043, .056, 0, .012)], 2.3), .02)
        d = smax(d, y - tall - np.clip(z, -.03, 1) * .22, .004)
        d = smax(d, -loft(y, x, z, [(.05, .033, .046, 0, .012), (tall + .05, .038, .05, 0, .012)], 2.3), .003) if kind != "clog" else d
    sole = extrude(polygon(x / k, z, [(-.028, .084), (.028, .084), (.038, .06), (.037, .0), (.036, -.05), (.05, -.1), (.051, -.155), (.036, -.2), (.012, -.215), (-.016, -.21), (-.038, -.175), (-.043, -.1), (-.034, -.04), (-.037, .02), (-.037, .06)]),
                   y - .0145, .0145 if kind not in ("loafer", "derby") else .012, .004)
    grip = {"work": 1, "combat": 1, "clog": .5}.get(kind, 0)
    if grip:
        sole = sole + np.maximum(0, np.cos(z * 300)) * .003 * grip * (y < .012)
    if kind in ("derby", "loafer", "work"):                                              # the heel is a block of its own
        sole = smax(sole, -box(q, (0, .0, -.0), (.08, .007, .026), .003), .002)
    d = smax(d, .012 - y, .002)
    laces = np.full(len(q), 9.0, f32)
    if kind in ("work", "combat", "sneaker", "derby"):
        lo, hi, n = {"work": (.075, .165, 5), "combat": (.07, .235, 8), "sneaker": (.062, .092, 4), "derby": (.066, .086, 2.5)}[kind]
        up = y + (z + .118) * (1.0 if tall > .12 else .55)                   # runs up the instep and the shaft
        s0, s1 = lo + (.0 if tall > .12 else -.004), hi + (.07 if tall > .12 else .032)
        phase = (up - s0) / (s1 - s0) * n
        zig = np.abs(np.mod(phase, 1) * 2 - 1) * 2 - 1                          # -1..1 zigzag, twice, crosswise
        cross = np.minimum(np.abs(x - .0165 * zig), np.abs(x + .0165 * zig)) * .75 - .0023
        laces = np.maximum(np.maximum(cross, np.abs(x) - .0175), np.maximum(np.maximum(s0 - up, up - s1), np.maximum(shell(d, -.001, .0042), z + .008)))
        tongue = np.maximum(np.abs(x) - .022, np.maximum(lo - .02 - y, z + .012))
        d = d + .003 * ramp(-tongue, -.001, .002) - .002 * ramp(.006 - np.abs(tongue - .004), 0, .003)
    toe = np.maximum(shell(d, -.002, .0022), z + .152 + np.abs(x) * .4 - .01)
    return d, sole, laces, toe, q


def feet(f, kind, upper, sole="#17130f", laces="#d8c9a5", toe=None, dirt=.5, shine=.5):
    d, so, la, to, q = shoe(f, kind)
    leather = scuffed(upper, dirt, shine)
    out = [Layer(d, leather, bind="shin"), Layer(so, scuffed(sole, dirt, .85), bind="shin"), Layer(la, rgb(laces), .8, bind="shin")]
    if kind in ("work", "sneaker") or toe:
        out.append(Layer(to, scuffed(toe or upper, dirt * 1.2, shine * .9), bind="shin"))
    return out, d, q


# ---------------------------------------------------------------- paint

def scuffed(color, dirt=.5, rough=.5, mud="#5a4632"):
    base = rgb(color)

    def f(look):
        n, b = fbm(look.p, 60, 3), fbm(look.p, 14, 6)
        col = base * (.78 + .44 * n)[:, None]
        worn = ramp(noise(look.p, 220, 9), .66, .8) * dirt
        col = mix(col, np.clip(base * 1.55 + .06, 0, 1), worn * .55)
        low = ramp(.12 - look.p[:, 1], 0, .1)
        col = mix(col, rgb(mud), np.clip(ramp(b + low * .3, .52, .75) * dirt, 0, 1) * .7)
        if look.ao is not None:
            col = col * (.6 + .4 * look.ao)[:, None]
        return col, np.clip(rough + .25 * (n - .5) + worn * .15, .15, 1), 0.0
    return f


def fabric(color, weave=0.0, fade=.12, grime=0.0, grime_color="#3b2a1b", stains=(), pattern=None, lines=None, ink=.5, rough=.88, thread=1400):
    """Cloth. stains = [(colour, amount, size, seed)]; pattern(look, colour) repaints; lines(look) = distance to the nearest
    seam, drawn as a dark line with stitches next to it."""
    base = rgb(color)

    def f(look):
        p = look.p
        col = np.broadcast_to(base, (len(p), 3)).astype(f32)
        if pattern:
            col = pattern(look, col)
        big, small = fbm(p, 9, 2), fbm(p, 55, 4)
        col = col * (1 + fade * 2 * (.6 * big + .4 * small - .5))[:, None]
        if weave:
            tw = np.sin((p[:, 0] + p[:, 2]) * thread + p[:, 1] * thread) * .5 + (noise(p, (900, 260, 900), 5) - .5) * 1.6
            col = col * (1 + weave * tw)[:, None]
        if look.ao is not None:                                                                # worn pale on the ridges, dark in the folds
            col = mix(col, np.clip(col * 1.22 + .02, 0, 1), ramp(look.ao, .86, 1.0) * fade * 2.2)
            col = col * (1 - ink * (1 - look.ao) ** 1.0)[:, None]
        for c, amount, size, seed in stains:
            blot = ramp(fbm(p, size, seed, 4) + .12 * (noise(p, size * 9, seed + 1) - .5), 1 - .52 * amount - .05, 1 - .52 * amount + .035)
            drops = ramp(noise(p, size * 7, seed + 2), 1 - .22 * amount, 1.03 - .22 * amount) * ramp(noise(p, size * .8, seed + 4), .35, .6)
            col = mix(col, col * .35 + rgb(c) * .65, np.clip(blot * .75 + drops * .9, 0, 1))
        if grime:
            low = ramp(.55 - p[:, 1], 0, .5) * .22
            g = ramp(fbm(p, 7, 31, 4) + low, .5, .78) * grime
            col = mix(col, rgb(grime_color), np.clip(g, 0, 1) * .75)
        if lines:
            d = lines(look)
            col = col * (1 - .55 * np.exp(-(d / .0016) ** 2))[:, None]
            along = np.sin((p[:, 0] * .7 + p[:, 1] + p[:, 2] * .7) * 900)
            col = mix(col, np.clip(col * 1.5 + .06, 0, 1), np.exp(-((d - .0052) / .0011) ** 2) * (along > -.2) * .6)
        return col, rough, 0.0
    return f


def metal(color="#c9a13c", rough=.32, tarnish=.4):
    base = rgb(color)

    def f(look):
        n = fbm(look.p, 90, 3)
        col = base * (.75 + .4 * n)[:, None]
        col = mix(col, base * .3, ramp(n, .55, .75) * tarnish)
        return col, np.clip(rough + .3 * (n - .4), .12, 1), .85
    return f
