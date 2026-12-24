"""Sculpts vehicles, furniture and street props (weapons: guns.py). Vertex colour = surface colour, alpha = metalness.
Custom data = ambient occlusion, roughness, glow, how much the per-instance tint applies."""
import numpy as np

import export
from sdf import *

STEEL, DARK, POLY, RUBBER = (.23, .235, .245), (.05, .052, .056), (.075, .078, .08), (.035, .035, .036)
WOOD, WOOD2, GLASS, CHROME = (.23, .12, .055), (.33, .2, .1), (.018, .022, .026), (.55, .56, .57)


class Part:
    def __init__(self, d, color, metal=0.0, rough=0.7, tint=0.0, glow=0.0):
        self.d, self.look = d, (*color, metal, rough, glow, tint)


class Prop:
    def __init__(self, name, parts, lo, hi, cell, tris, meta=None, reach=0.2, lods=(0.4, 0.12)):
        self.name, self.parts, self.lo, self.hi, self.cell, self.tris = name, parts, lo, hi, cell, tris
        self.meta, self.reach, self.lods = meta, reach, lods

    def field(self, p):
        return np.min(np.stack([q.d for q in self.parts(p)]), 0)

    def build(self):
        verts, tris, normals = mesh(self.field, self.lo, self.hi, self.cell)
        parts = self.parts(verts)
        d = np.stack([q.d for q in parts], 1)
        looks = np.array([q.look for q in parts], f32)
        w = np.exp(-(d - d.min(1, keepdims=True)) / (self.cell * 0.12))
        look = (w / w.sum(1, keepdims=True)) @ looks
        ao = occlusion(self.field, verts, normals, self.reach)
        custom = np.stack([ao, look[:, 4], look[:, 5], look[:, 6]], 1).astype(f32)
        export.write(self.name, [export.surface("body", verts, tris, normals, self.tris, look[:, :4].astype(f32), custom, lods=self.lods)], self.meta)


def mirror(p):
    m = p.copy()
    m[:, 0] = np.abs(m[:, 0])
    return m


# ---------------------------------------------------------------- vehicles (front toward -Z, origin on the ground)

class Car:
    def __init__(self, length_=4.4, width=1.82, axle=1.32, wheel=0.33, side=(), cabin=(), windows=(), pillar=0.09, taper=0.16, **o):
        self.L, self.W, self.axle, self.wheel, self.side, self.cabin, self.windows = length_, width, axle, wheel, side, cabin, windows
        self.pillar, self.taper, self.bed, self.bar, self.stripe = pillar, taper, o.get("bed"), o.get("bar"), o.get("stripe")
        self.o = dict(length_=length_, width=width, axle=axle, wheel=wheel, side=side, cabin=cabin, windows=windows, pillar=pillar, taper=taper, **o)
        self.on_wheels = o.get("on_wheels", True)

    def driven(self):
        """The same car for driving: its wheels are models of their own (see wheel)."""
        return Car(**{**self.o, "on_wheels": False})

    def __call__(self, p):
        W, L = self.W / 2, self.L / 2
        m = mirror(p)
        x, y, z = m[:, 0], p[:, 1], p[:, 2]
        # Body side: slight barrel shape, pinched at both ends, crease under the windows.
        bulge = 0.05 * ((y - 0.62) / 0.4) ** 2 + 0.16 * np.clip(np.abs(z) - L + 0.75, 0, 1) ** 2 * 1.5 + np.exp(-((y - 0.78) / 0.02) ** 2) * 0.006
        body = extrude(polygon(z, y, self.side), x + bulge, W, 0.05)
        lean = np.clip(y - 0.95, 0, 1) * self.taper * 2.2
        shell = extrude(polygon(z, y, self.cabin), x + lean, W - 0.09, 0.07)
        # Glass: the cabin shape, showing where the shell is cut away.
        side_cut = np.min(np.stack([polygon(z, y, w) for w in self.windows["side"]]), 0)
        side_cut = np.maximum(side_cut, -(x - 0.45))
        f = self.windows["screen"]
        screens = np.maximum(np.maximum(x + lean - (W - 0.09 - self.pillar), np.abs(y - f[0]) - f[1]), np.minimum(z - f[2], f[3] - z))
        cut = np.minimum(side_cut, screens)
        glass = shell + 0.018
        shell = smax(shell, -cut, 0.012)
        arches = np.min(np.stack([np.hypot(z - a, y - self.wheel) - self.wheel - 0.075 for a in (-self.axle, self.axle)]), 0)
        arches = np.maximum(arches, -(x - 0.55))
        painted = smin(body, shell, 0.03)
        if self.bed:
            z0, z1, h = self.bed
            painted = smax(painted, -box(p, (0, h + 0.5, (z0 + z1) / 2), (W - 0.13, 0.5, (z1 - z0) / 2), 0.03), 0.02)
        painted = smax(painted, -arches, 0.015)
        seams = [np.maximum(np.abs(z - s) - 0.006, np.maximum(-(y - 0.32), y - 1.0)) for s in self.windows["doors"]]
        seams.append(np.maximum(np.maximum(np.abs(z - self.windows["hood"]) - 0.007, x - W + 0.12), -(y - 0.7)))
        painted = smax(painted, -np.maximum(np.min(np.stack(seams), 0), -(painted + 0.014)), 0.003)
        parts = [Part(painted, (.62, .62, .62), 0.25, 0.34, 1.0), Part(glass, GLASS, 0.3, 0.07)]
        under = smax(body + 0.03, -arches, 0.01)
        parts.append(Part(np.maximum(under, y - 0.34), DARK, 0.0, 0.9))
        # Wheels.
        tyre, rim = 9.0, 9.0
        for a in (-self.axle, self.axle):
            c = (W - 0.13, self.wheel, a)
            r = np.hypot(y - self.wheel, z - a)
            t = smax(cylinder(m, c, 0, self.wheel, 0.115, 0.04), -cylinder(m, (W, self.wheel, a), 0, self.wheel * 0.62, 0.06, 0.01), 0.01)
            t = t - np.sin(np.arctan2(y - self.wheel, z - a) * 40) * 0.004 * (r > self.wheel * 0.93)
            tyre = np.minimum(tyre, t)
            disc = cylinder(m, (W - 0.075, self.wheel, a), 0, self.wheel * 0.6, 0.025, 0.012)
            spokes = np.maximum(np.abs(((np.arctan2(y - self.wheel, z - a) / (2 * np.pi) * 6) % 1) - 0.5) * r - r * 0.12, np.abs(r - self.wheel * 0.36) - self.wheel * 0.13)
            rim = np.minimum(rim, smin(smax(disc, -np.maximum(spokes, -(x - W + 0.085)), 0.008), cylinder(m, (W - 0.05, self.wheel, a), 0, 0.045, 0.025, 0.015), 0.01))
        if self.on_wheels:
            parts += [Part(tyre, RUBBER, 0, 0.92), Part(rim, (.32, .32, .33), 0.8, 0.45)]
        # Trim, lights, mirrors, handles.
        fy, ry = self.windows["lights"]
        bumper = np.minimum(box(p, (0, 0.43, -L + 0.045), (W - 0.1, 0.085, 0.09), 0.05), box(p, (0, 0.45, L - 0.045), (W - 0.1, 0.085, 0.09), 0.05))
        grille = box(p, (0, fy - 0.01, -L + 0.045), (W * 0.5, 0.06, 0.06), 0.012) - np.sin(y * 170) * 0.004
        sill = box(m, (W - 0.05, 0.3, 0), (0.05, 0.035, self.axle - self.wheel - 0.1), 0.02)
        plate = np.minimum(box(p, (0, 0.46, L + 0.045), (0.17, 0.05, 0.008), 0.003), box(p, (0, 0.44, -L - 0.045), (0.17, 0.05, 0.008), 0.003))
        head = box(m, (W * 0.72, fy, -L + 0.075), (W * 0.19, 0.062, 0.07), 0.025, rot("y", 0.16))
        tail = box(m, (W * 0.8, ry, L - 0.06), (W * 0.13, 0.085, 0.055), 0.02, rot("y", -0.16))
        mz, my = self.windows["mirror"]
        mirror_ = smin(box(m, (W + 0.05, my, mz), (0.075, 0.05, 0.035), 0.025), cone(m, (W - 0.12, my - 0.05, mz), (W + 0.02, my - 0.02, mz), 0.018, 0.018), 0.02)
        handles = np.min(np.stack([box(m, (W + 0.008, 0.82, s), (0.012, 0.012, 0.06), 0.008) for s in self.windows["handles"]]), 0)
        wipers = (cone(p, (-0.5, self.windows["wiper"][0], self.windows["wiper"][1]), (0.05, self.windows["wiper"][0] + 0.03, self.windows["wiper"][1] - 0.01), 0.01, 0.007))
        parts += [Part(np.min(np.stack([bumper, grille, sill, handles, wipers]), 0), DARK, 0.1, 0.6), Part(mirror_, (.5, .5, .5), 0.2, 0.4, 1.0),
                  Part(plate, (.55, .53, .42), 0.1, 0.5), Part(head, (.62, .62, .56), 0.2, 0.12, 0, 0.35), Part(tail, (.3, .012, .01), 0.1, 0.2, 0, 0.12)]
        if self.bar:
            bz = self.bar
            top = self.windows["roof"]
            parts += [Part(box(p, (0, top + 0.02, bz), (0.55, 0.02, 0.11), 0.015), DARK, 0.2, 0.5), Part(box(p, (-0.3, top + 0.085, bz), (0.22, 0.05, 0.1), 0.03), (.35, .01, .01), 0, 0.15, 0, 0.3),
                      Part(box(p, (0.3, top + 0.085, bz), (0.22, 0.05, 0.1), 0.03), (.01, .04, .4), 0, 0.15, 0, 0.3)]
        return parts


sedan = Car(4.5, 1.8, 1.36, 0.325,
            side=[(-2.25, .36), (-2.25, .72), (-2.1, .8), (-1.0, .95), (-.6, .98), (1.35, 1.0), (2.1, .98), (2.24, .86), (2.25, .4), (2.05, .27), (-2.05, .25)],
            cabin=[(-1.02, .9), (-.32, 1.4), (-.05, 1.455), (.85, 1.45), (1.12, 1.38), (1.72, .94)],
            windows={"side": [[(-.72, .99), (-.24, 1.33), (.27, 1.355), (.27, 1.01)], [(.36, 1.01), (.36, 1.355), (.86, 1.345), (1.08, 1.27), (1.33, 1.03)]],
                     "screen": (1.18, .19, -.1, 1.02), "doors": (-.82, .31, 1.2), "hood": -.98, "lights": (.68, .82), "mirror": (-.62, 1.02), "handles": (.16, 1.02), "wiper": (.99, -.86), "roof": 1.45})
police = Car(4.5, 1.8, 1.36, 0.325, side=sedan.side, cabin=sedan.cabin, windows=sedan.windows, bar=0.25)
pickup = Car(5.0, 1.9, 1.6, 0.38,
             side=[(-2.5, .42), (-2.5, .88), (-2.38, .98), (-1.2, 1.08), (-.8, 1.1), (2.48, 1.12), (2.5, .5), (2.3, .36), (-2.3, .34)],
             cabin=[(-1.12, 1.0), (-.52, 1.68), (-.3, 1.75), (.45, 1.75), (.62, 1.68), (.7, 1.0)],
             windows={"side": [[(-.82, 1.13), (-.4, 1.62), (.42, 1.64), (.5, 1.13)]], "screen": (1.39, .24, -.28, .6), "doors": (-.9, .64), "hood": -1.1,
                      "lights": (.82, .9), "mirror": (-.74, 1.16), "handles": (.42,), "wiper": (1.13, -.96), "roof": 1.75}, bed=(0.82, 2.4, 0.62), taper=0.12)
van = Car(5.1, 1.98, 1.62, 0.36,
          side=[(-2.55, .4), (-2.55, .92), (-2.4, 1.05), (-1.75, 1.2), (2.52, 1.2), (2.55, .45), (2.35, .32), (-2.35, .32)],
          cabin=[(-1.98, 1.05), (-1.28, 2.0), (-1.05, 2.12), (2.4, 2.14), (2.5, 2.05), (2.52, 1.1)],
          windows={"side": [[(-1.66, 1.26), (-1.18, 1.92), (-.52, 1.95), (-.52, 1.26)]], "screen": (1.6, .33, -1.0, 2.42), "doors": (-1.72, -.42, 1.1), "hood": -1.92,
                   "lights": (.86, .95), "mirror": (-1.56, 1.32), "handles": (-.6, .95), "wiper": (1.2, -1.85), "roof": 2.13}, taper=0.06)


def wheel(p):
    """Around the origin, radius 0.33, the outside toward +X."""
    R = 0.33
    x, r, a = p[:, 0], np.hypot(p[:, 1], p[:, 2]), np.arctan2(p[:, 1], p[:, 2])
    tyre = smax(cylinder(p, (0, 0, 0), 0, R, 0.115, 0.04), -cylinder(p, (0.13, 0, 0), 0, R * 0.64, 0.07, 0.01), 0.01)
    tyre = tyre - np.sin(a * 40) * 0.004 * (r > R * 0.93)
    disc = cylinder(p, (0.05, 0, 0), 0, R * 0.62, 0.025, 0.012)
    holes = np.maximum(np.abs(((a / (2 * np.pi) * 6) % 1) - 0.5) * r - r * 0.12, np.abs(r - R * 0.38) - R * 0.13)
    rim = smin(smax(disc, -np.maximum(holes, -(x - 0.045)), 0.008), cylinder(p, (0.08, 0, 0), 0, 0.045, 0.025, 0.015), 0.01)
    nuts = np.min(np.stack([cylinder(p, (0.08, np.cos(k) * 0.075, np.sin(k) * 0.075), 0, 0.011, 0.012, 0.004) for k in np.arange(5) * 2 * np.pi / 5]), 0)
    return [Part(tyre, RUBBER, 0, 0.92), Part(np.minimum(rim, nuts), (.42, .42, .43), 0.8, 0.4)]


# ---------------------------------------------------------------- furniture and street props

def soft(p, s=1.0):
    return wobble(p, 14, 3) * 0.006 * s + wobble(p, 34, 5) * 0.0025 * s


def sofa(p):
    m = mirror(p)
    base = box(p, (0, 0.24, 0), (0.98, 0.14, 0.42), 0.05)
    back = box(p, (0, 0.58, 0.33), (0.96, 0.3, 0.13), 0.09, rot("x", 0.12))
    arm = smin(box(m, (0.95, 0.4, 0), (0.11, 0.25, 0.43), 0.07), cylinder(m, (0.96, 0.62, 0), 2, 0.115, 0.42, 0.05), 0.04)
    seat = np.minimum(box(p, (-0.42, 0.45, -0.06), (0.41, 0.1, 0.35), 0.075), box(p, (0.42, 0.44, -0.05), (0.41, 0.095, 0.35), 0.075, rot("z", 0.03)))
    cushions = np.minimum(box(p, (-0.42, 0.68, 0.18), (0.38, 0.2, 0.09), 0.08, rot("x", 0.2)), box(p, (0.4, 0.66, 0.17), (0.38, 0.2, 0.09), 0.08, rot("x", 0.25)))
    legs = cylinder(mirror(np.stack([p[:, 0], p[:, 1], np.abs(p[:, 2])], 1)), (0.85, 0.05, 0.33), 1, 0.03, 0.06)
    n = soft(p)
    return [Part(np.min(np.stack([base, back, arm]), 0) - n, (.5, .5, .5), 0, 0.95, 1), Part(np.minimum(seat, cushions) - n, (.62, .62, .62), 0, 0.95, 1), Part(legs, WOOD, 0, 0.6)]


def bed(p):
    m = mirror(p)
    frame = np.min(np.stack([box(m, (0.72, 0.24, 0), (0.035, 0.09, 1.0), 0.01), box(p, (0, 0.5, 1.02), (0.77, 0.46, 0.035), 0.015), box(p, (0, 0.3, -1.02), (0.77, 0.26, 0.035), 0.015),
                             box(np.stack([m[:, 0], p[:, 1], np.abs(p[:, 2])], 1), (0.73, 0.2, 1.02), (0.04, 0.2, 0.04), 0.01)]), 0)
    mattress = box(p, (0, 0.38, 0), (0.7, 0.12, 0.98), 0.06) - soft(p)
    drape = wobble(p, 9, 2) * 0.016 + wobble(p, 22, 4) * 0.007
    blanket = np.maximum(box(p, (0.03, 0.37, -0.3), (0.76, 0.165, 0.68), 0.07) - drape, -(p[:, 1] - 0.17 - drape * 3))
    pillow = np.minimum(ellipsoid(p, (-0.34, 0.55, 0.72), (0.31, 0.09, 0.19)), ellipsoid(p, (0.35, 0.54, 0.7), (0.3, 0.085, 0.2))) - soft(p)
    return [Part(frame, WOOD, 0, 0.6), Part(np.minimum(mattress, pillow), (.46, .43, .36), 0, 0.95), Part(blanket, (.55, .55, .55), 0, 0.97, 1)]


def chair(p):
    q = np.stack([np.abs(p[:, 0]), p[:, 1], p[:, 2]], 1)
    legs = np.minimum(cone(q, (0.19, 0, -0.19), (0.18, 0.45, -0.18), 0.017, 0.02), cone(q, (0.19, 0, 0.21), (0.18, 0.93, 0.21), 0.017, 0.017))
    seat = box(p, (0, 0.455, 0), (0.215, 0.018, 0.215), 0.015)
    slats = np.min(np.stack([box(p, (0, y, 0.21), (0.18, 0.03, 0.009), 0.006) for y in (.62, .74, .86)]), 0)
    rungs = box(q, (0.185, 0.2, 0), (0.01, 0.012, 0.19), 0.005)
    return [Part(np.min(np.stack([legs, seat, slats, rungs]), 0), WOOD2, 0, 0.6, 0.6)]


def trash_bags(p):
    d = 9.0
    for i, (x, z, r, h) in enumerate(((-0.3, 0.05, 0.33, .5), (0.3, 0.1, 0.36, .56), (0.02, -0.32, 0.3, .42))):
        q = p - v(x, 0, z)
        pleat = np.sin(np.arctan2(q[:, 0], q[:, 2]) * 13 + i) * 0.018 * np.clip(q[:, 1] / h, 0, 1) ** 2
        b = smin(ellipsoid(q, (0, h * 0.42, 0), (r, h * 0.48, r)), cone(q, (0, h * 0.8, 0), (0.02, h * 1.12, 0), 0.05, 0.075), 0.12) - pleat - wobble(q, 16, i) * 0.02 - wobble(q, 40, i) * 0.006
        d = np.minimum(d, np.maximum(b, -p[:, 1]))
    return [Part(d, (.022, .023, .025), 0, 0.32)]


def bunny(p, lop=False):
    """Sitting rabbit, nose toward -Z. The fur takes the tint."""
    m = mirror(p)
    fur = wobble(p, 95) * .0022 + wobble(p, 38, 2) * .002
    d = smin(ellipsoid(p, (0, .098, .045), (.074, .088, .112)), ellipsoid(p, (0, .095, -.055), (.052, .07, .06)), .04)
    d = smin(d, ellipsoid(m, (.052, .064, .072), (.034, .056, .068)), .014)
    head = smin(ellipsoid(p, (0, .188, -.105), (.041, .044, .054)), ellipsoid(m, (.013, .171, -.148), (.02, .019, .021)), .018)
    d = smin(d, head, .025) - fur
    d = np.minimum(d, cone(m, (.026, .07, -.085), (.026, .012, -.108), .016, .0145))
    d = np.minimum(d, cone(m, (.058, .013, .06), (.058, .013, -.03), .0165, .0145))
    if lop:
        ear = np.minimum(cone(m, (.028, .224, -.092), (.058, .2, -.09), .013, .019), cone(m, (.058, .2, -.09), (.064, .112, -.1), .021, .017, (v(1, 0, 0), .4)))
        inner = np.full(len(p), 9.0)
    else:
        ear = np.minimum(cone(m, (.017, .222, -.088), (.027, .29, -.068), .012, .021, (v(0, 0, 1), .55)), cone(m, (.027, .29, -.068), (.034, .352, -.05), .021, .009, (v(0, 0, 1), .55)))
        inner = np.maximum(ear - .0012, cone(m, (.02, .245, -.098), (.031, .325, -.074), .0095, .0105))
    d = smin(d, ear, .006)
    d = np.maximum(d, -p[:, 1])
    tail = ellipsoid(p, (0, .085, .165), (.03, .031, .027)) - fur * 1.4
    belly = np.maximum(d - .0012, np.maximum(p[:, 1] - .125, p[:, 2] + .035))
    eye = length(m - v(.0355, .197, -.124)) - .0092
    nose = ellipsoid(p, (0, .182, -.167), (.0075, .0055, .0055))
    return [Part(d, (.78, .76, .73), 0, .95, 1.0), Part(np.minimum(tail, belly), (.8, .78, .75), 0, .95), Part(eye, (.012, .008, .007), 0, .12), Part(np.minimum(nose, inner), (.62, .3, .3), 0, .7)]


def bunny_lop(p):
    return bunny(p, True)


def rock(p, seed=0):
    d = ellipsoid(p, (0, 0.28, 0), (0.75, 0.52, 0.58)) - wobble(p, 3.2, seed) * 0.12 - wobble(p, 9, seed + 1) * 0.035
    for i in range(6):
        a = i * 1.1 + seed
        n = v(np.cos(a), 0.35 + 0.3 * np.sin(i * 2.3), np.sin(a))
        d = smax(d, p @ (n / np.linalg.norm(n)) - 0.52 - 0.06 * np.sin(i * 5.0), 0.05)
    return [Part(np.maximum(d, -p[:, 1] - 0.1), (.27, .26, .24), 0, 0.95)]


def rock_b(p):
    return rock(p * v(1, 1.25, 1), 4)


def tyres(p):
    d = 9.0
    for i, (x, y, z, a) in enumerate(((0, .11, 0, 0), (.03, .32, .02, 0), (-.03, .53, -.02, 0), (.62, .3, .1, 1))):
        q = p - v(x, y, z)
        if a:
            q = q @ rot("z", 1.25)
        r = np.hypot(q[:, 0], q[:, 2])
        t = np.hypot(np.maximum(np.abs(r - 0.25) - 0.05, 0), np.maximum(np.abs(q[:, 1]) - 0.05, 0)) - 0.05
        d = np.minimum(d, t - np.sin(np.arctan2(q[:, 0], q[:, 2]) * 36) * 0.005 * (r > 0.32))
    return [Part(d, RUBBER, 0, 0.9)]


def sandbags(p):
    d = 9.0
    rng = np.random.default_rng(5)
    for row in range(4):
        for i in range(5 - (row % 2)):
            x = (i - 2 + (row % 2) * 0.5) * 0.44 + rng.uniform(-.02, .02)
            q = (p - v(x, 0.1 + row * 0.185, rng.uniform(-.03, .03))) @ rot("y", rng.uniform(-.12, .12))
            b = box(q, (0, 0, 0), (0.225, 0.1, 0.17), 0.09) - wobble(q, 13, row * 5 + i) * 0.014
            d = np.minimum(d, smin(b, box(q, (0.225, -0.01, 0), (0.03, 0.03, 0.09), 0.02), 0.03))
    return [Part(d, (.33, .275, .18), 0, 0.97)]


def hydrant(p):
    q = np.stack([np.abs(p[:, 0]), p[:, 1], p[:, 2]], 1)
    d = smin(cylinder(p, (0, 0.32, 0), 1, 0.11, 0.3, 0.02), ellipsoid(p, (0, 0.63, 0), (0.12, 0.11, 0.12)), 0.03)
    d = np.min(np.stack([d, cylinder(p, (0, 0.03, 0), 1, 0.16, 0.03, 0.01), cylinder(p, (0, 0.58, 0), 1, 0.14, 0.02, 0.01), cylinder(q, (0.13, 0.45, 0), 0, 0.055, 0.06, 0.01),
                         cylinder(p, (0, 0.42, -0.13), 2, 0.07, 0.07, 0.01), cylinder(p, (0, 0.76, 0), 1, 0.03, 0.03, 0.005)]), 0)
    return [Part(d, (.36, .06, .035), 0.2, 0.55)]


def pump(p):
    m = mirror(p)
    body = box(p, (0, 0.85, 0), (0.33, 0.72, 0.24), 0.05)
    base = box(p, (0, 0.07, 0), (0.42, 0.08, 0.32), 0.03)
    crown = box(p, (0, 1.72, 0), (0.36, 0.14, 0.2), 0.04)
    post = box(m, (0.27, 1.55, 0), (0.03, 0.12, 0.08), 0.01)
    screen = box(np.stack([p[:, 0], p[:, 1], -np.abs(p[:, 2])], 1), (0, 1.3, -0.235), (0.23, 0.13, 0.014), 0.008)
    hose = torus(m, (0.37, 0.72, 0), 0, 0.27, 0.017)
    nozzle = np.minimum(box(m, (0.37, 1.03, -0.02), (0.03, 0.075, 0.04), 0.015), cone(m, (0.37, 1.08, -0.03), (0.38, 1.0, -0.14), 0.014, 0.011))
    return [Part(body, (.45, .45, .44), 0.2, 0.45, 1), Part(np.minimum(base, post), (.3, .3, .29), 0.1, 0.8), Part(crown, (.5, .5, .48), 0.1, 0.4, 1),
            Part(screen, GLASS, 0.1, 0.12), Part(np.minimum(hose, nozzle), RUBBER, 0, 0.7)]


def dumpster(p):
    m = mirror(p)
    x, y, z = p[:, 0], p[:, 1], p[:, 2]
    prof = polygon(z, y, [(-.62, .22), (.62, .22), (.68, 1.3), (-.68, 1.08)])
    d = extrude(prof, x, 0.95, 0.03) - 0.012 * (np.abs(((x / 0.38) % 1) - 0.5) < 0.12)
    lid = box(m, (0.475, 1.21, -0.01), (0.46, 0.025, 0.7), 0.015, rot("x", -0.162))
    arms = box(m, (1.0, 0.75, 0), (0.05, 0.06, 0.4), 0.015)
    wheels = cylinder(np.stack([m[:, 0], y, np.abs(z)], 1), (0.75, 0.1, 0.5), 0, 0.1, 0.03, 0.01)
    return [Part(np.minimum(d, arms), (.42, .42, .42), 0.3, 0.6, 1), Part(np.minimum(lid, wheels), (.05, .05, .052), 0, 0.6)]


def body_bag(p):      # someone who didn't make it, under a sheet
    d = smin(ellipsoid(p, (0, 0.12, 0.72), (0.13, 0.14, 0.15)), ellipsoid(p, (0, 0.13, 0.3), (0.26, 0.14, 0.35)), 0.15)
    d = smin(d, cone(p, (0.09, 0.1, 0), (0.12, 0.07, -0.75), 0.1, 0.07), 0.12)
    d = smin(d, cone(p, (-0.09, 0.1, 0), (-0.16, 0.07, -0.72), 0.1, 0.07), 0.12)
    d = smin(d, box(p, (0, 0.0, 0), (0.42, 0.012, 0.98), 0.01), 0.16) - wobble(p, 17, 2) * 0.008 - wobble(p, 38, 3) * 0.003
    red = ellipsoid(p, (0.06, 0.2, 0.4), (0.17, 0.2, 0.2)) + wobble(p, 25) * 0.03
    return [Part(np.where(red < 0, d + 0.004, d), (.42, .4, .36), 0, 0.95), Part(np.where(red < 0, d, d + 0.004), (.13, .012, .01), 0, 0.7)]



def helicopter(p):
    m = mirror(p)
    x, y, z = m[:, 0], p[:, 1], p[:, 2]
    hull = smin(ellipsoid(p, (0, 1.62, -0.55), (1.12, 1.02, 2.35)), box(p, (0, 1.6, 0.35), (0.95, 0.85, 1.35), 0.4), 0.35)
    engine = smin(box(p, (0, 2.72, 0.7), (0.5, 0.32, 1.25), 0.25), cylinder(m, (0.42, 2.75, 1.55), 2, 0.2, 0.55, 0.05), 0.12)
    boom = cone(p, (0, 2.05, 1.6), (0, 2.45, 7.1), 0.56, 0.17)
    fin = box(p, (0, 3.15, 7.15), (0.05, 0.85, 0.34), 0.05, rot("x", 0.42))
    wing = box(p, (0, 2.36, 5.7), (1.15, 0.035, 0.26), 0.03)
    body = np.minimum(smin(smin(smin(hull, engine, 0.25), boom, 0.4), fin, 0.12), wing)
    body = body + 0.006 * np.exp(-((y - 1.3) / 0.012) ** 2) + 0.006 * np.exp(-((np.abs(z - 1.35)) / 0.012) ** 2)
    door = box(m, (1.0, 1.72, 0.45), (0.5, 0.68, 0.72), 0.1)
    nose = np.maximum(np.maximum(1.62 - y + (z + 2.2) * 0.12, z + 1.02), y - 2.32)
    nose = smax(nose, -(np.abs(x) - 0.035), 0.01)
    cut = np.minimum(smax(nose, np.abs(z + 1.75) * -1 + 0.03, 0.01), 9)
    shell = smax(smax(body, -(door), 0.02), -np.maximum(cut, -(hull + 0.05)), 0.01)
    glass = np.maximum(hull + 0.02, nose - 0.03)
    inside = np.maximum(hull + 0.35, -door - 0.4)
    skids = np.minimum(cylinder(m, (1.12, 0.07, -0.1), 2, 0.055, 1.9, 0.03), cone(m, (1.12, 0.07, -2.0), (1.12, 0.32, -2.35), 0.055, 0.05))
    for q in (-1.15, 0.95):
        skids = np.minimum(skids, cone(m, (1.12, 0.07, q), (0.55, 0.85, q), 0.045, 0.05))
    mast = cylinder(p, (0, 3.1, 0.35), 1, 0.11, 0.3, 0.03)
    lamp = ellipsoid(p, (0, 0.66, -2.05), (0.13, 0.13, 0.13))
    band = np.maximum(boom - 0.006, np.abs(z - 4.6) - 0.16)
    return [Part(shell, (.5, .5, .5), 0.25, 0.55, 1), Part(glass, GLASS, 0.1, 0.1), Part(np.minimum(inside, np.minimum(skids, mast)), (.05, .052, .055), 0.4, 0.6),
            Part(lamp, (.8, .8, .75), 0.2, 0.2), Part(band, (.72, .7, .62), 0.1, 0.6)]


PROPS = [
    Prop("sedan", sedan, (-1.06, 0, -2.36), (1.06, 1.52, 2.36), 0.021, 9000, {"size": [1.8, 1.45, 4.5]}, 0.35),
    Prop("police", police, (-1.06, 0, -2.36), (1.06, 1.66, 2.36), 0.021, 9500, {"size": [1.8, 1.45, 4.5]}, 0.35),
    Prop("pickup", pickup, (-1.12, 0, -2.62), (1.12, 1.82, 2.62), 0.0235, 9000, {"size": [1.9, 1.75, 5.0]}, 0.35),
    Prop("van", van, (-1.15, 0, -2.67), (1.15, 2.2, 2.67), 0.0245, 9000, {"size": [1.98, 2.13, 5.1]}, 0.35),
    Prop("drive_sedan", sedan.driven(), (-1.06, 0, -2.36), (1.06, 1.52, 2.36), 0.021, 9000, {"size": [1.8, 1.45, 4.5], "axle": 1.36, "wheel": 0.325}, 0.35),
    Prop("drive_police", police.driven(), (-1.06, 0, -2.36), (1.06, 1.66, 2.36), 0.021, 9500, {"size": [1.8, 1.45, 4.5], "axle": 1.36, "wheel": 0.325}, 0.35),
    Prop("drive_pickup", pickup.driven(), (-1.12, 0, -2.62), (1.12, 1.82, 2.62), 0.0235, 9000, {"size": [1.9, 1.75, 5.0], "axle": 1.6, "wheel": 0.38}, 0.35),
    Prop("drive_van", van.driven(), (-1.15, 0, -2.67), (1.15, 2.2, 2.67), 0.0245, 9000, {"size": [1.98, 2.13, 5.1], "axle": 1.62, "wheel": 0.36}, 0.35),
    Prop("wheel", wheel, (-0.16, -0.36, -0.36), (0.16, 0.36, 0.36), 0.009, 1500, None, 0.1),
    Prop("helicopter", helicopter, (-1.35, 0, -2.95), (1.35, 4.15, 7.75), 0.042, 12000, {"size": [2.4, 3.2, 10.0]}, 0.4),
    Prop("sofa", sofa, (-1.12, 0, -0.5), (1.12, 0.96, 0.56), 0.02, 3000),
    Prop("bed", bed, (-0.9, 0, -1.12), (0.9, 1.0, 1.12), 0.021, 3600),
    Prop("chair", chair, (-0.26, 0, -0.26), (0.26, 0.98, 0.26), 0.0085, 1500, None, 0.08),
    Prop("trash_bags", trash_bags, (-0.75, 0, -0.72), (0.78, 0.76, 0.56), 0.017, 2200),
    Prop("bunny", bunny, (-.11, 0, -.19), (.11, .37, .21), .0052, 2200, None, .05, (.35, .1)),
    Prop("bunny_lop", bunny_lop, (-.11, 0, -.19), (.11, .25, .21), .0052, 2200, None, .05, (.35, .1)),
    Prop("rock_a", rock, (-1, -0.12, -0.9), (1, 0.95, 0.9), 0.035, 1100, None, 0.3),
    Prop("rock_b", rock_b, (-1, -0.12, -0.9), (1, 0.95, 0.9), 0.035, 1100, None, 0.3),
    Prop("tyres", tyres, (-0.42, 0, -0.42), (1.02, 0.72, 0.52), 0.014, 3000),
    Prop("sandbags", sandbags, (-1.25, 0, -0.28), (1.25, 0.82, 0.28), 0.02, 3400),
    Prop("hydrant", hydrant, (-0.22, 0, -0.24), (0.22, 0.82, 0.2), 0.011, 1500),
    Prop("gas_pump", pump, (-0.48, 0, -0.36), (0.48, 1.9, 0.36), 0.0145, 3000),
    Prop("dumpster", dumpster, (-1.1, 0, -0.78), (1.1, 1.36, 0.78), 0.021, 2600),
    Prop("covered_body", body_bag, (-0.5, -0.02, -1.04), (0.5, 0.36, 1.04), 0.016, 2200),
]


def build(q):
    q.build()
