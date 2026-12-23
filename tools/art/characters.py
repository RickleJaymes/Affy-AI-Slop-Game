"""Sculpts everybody: the four classes, townspeople and the infected. One skinned mesh each, coloured by
region in the shader. Vertex colour = weights for skin, top, bottoms, hair (the rest is boots and gear).
Custom data = ambient occlusion, gore, eyes, iris (on gear: which material, see outfits.py).
Body, head and hands are meshed separately, so faces and fingers get finer detail."""
import numpy as np

import export
import outfits
from anatomy import *
from sdf import *

SKIN, TOP, BOTTOM, HAIR, GEAR, EYE = range(6)
HAND_BONES = ["hand", "index_a", "index_b", "grip_a", "grip_b", "thumb"]
BONES = ["hips", "spine", "head", "arm_l", "forearm_l", "thigh_l", "shin_l", "arm_r", "forearm_r", "thigh_r", "shin_r"] + [b + s for s in ("_l", "_r") for b in HAND_BONES]
ARM_OUT, LEG_OUT = 0.85, 0.05       # bind pose angles, radians
FOREARM = 0.265


class Body:
    """Joint heights are shared with the animation code (see `joints` in the exported meta)."""

    def __init__(self, name, **o):
        self.name = name
        d = dict(hip=0.95, spine=0.08, neck=0.62, shoulder=(0.185, 0.505), upper=0.3, thigh_at=(0.095, -0.05), thigh=0.44,
                 fat=1.0, belly=0.0, chest=1.0, limb=1.0, head=1.0, sleeve="long", hair="none", beard=None, stache=False, hump=0.0, gaunt=0.0, jowls=0.0,
                 hood=False, gash=False, female=False, jaw=0.0, tear=0.0, hands=1.0, barefoot=False, collar=False, skirt=False, open_shirt=False,
                 living=False, eye=1.0, overalls=False, apron=False, outfit=None, hat=None, lipless=False, noseless=False, scars=False, old=False,
                 claws=False, throat=0.0, boils=False, lips=1.0, nose=1.0, soft=0.0, tris=(5200, 2400, 480))
        d.update(o)
        self.__dict__.update(d)
        self.sh = v(self.shoulder[0], self.hip + self.spine + self.shoulder[1], 0)
        self.th = v(self.thigh_at[0], self.hip + self.thigh_at[1], 0)
        self.head_y = self.hip + self.spine + self.neck
        self.wrist = -self.upper - FOREARM

    # Limbs are sculpted hanging straight down, then rotated out into the bind pose.
    def arm_local(self, p):
        return (p - self.sh) @ rot("z", ARM_OUT)

    def leg_local(self, p):
        return (p - self.th) @ rot("z", LEG_OUT)

    def head_local(self, p):
        return (p - v(0, self.head_y, -self.hump * 0.4)) / self.head

    def regions(self, p):
        """Distance to each region at every point, plus the bare arm and hand for whatever is worn on them."""
        s = self
        m = p.copy()
        m[:, 0] = np.abs(m[:, 0])
        side = np.sign(p[:, 0])
        y0 = s.hip - 0.95          # torso features are laid out for a 0.95 m hip height
        y = p[:, 1] - y0
        a, g = s.arm_local(m), s.leg_local(m)
        gear = []
        out = {}

        # --- flesh
        chest = torso(s, p, m, y0)
        bare = arm(s, a)
        palm, nails = hand(a - v(0, s.wrist, 0), s.hands, s.claws)
        neck = cone(p, (0, 1.5 + y0, 0.018 + s.hump * 0.6), (0, s.head_y + 0.06, 0.002), 0.056 * (0.5 + 0.5 * s.limb), 0.05 * (0.5 + 0.5 * s.limb))
        cord = cone(m, (0.014, 1.52 + y0, -0.036), (0.05, s.head_y + 0.07, 0.01), 0.0085, 0.0095)
        neck = smin(neck, cord, 0.016 if s.gaunt else 0.026)
        if s.throat:
            sac = ellipsoid(p, (0, s.head_y - 0.06 - s.throat * 0.35, -0.055 - s.throat * 0.3), (0.07 + s.throat * 0.3, 0.06 + s.throat * 0.5, 0.05 + s.throat * 0.45)) + crease(p[:, 0] * 60 + wobble(p, 40) * 1.5, 3) * -0.004
            neck = smin(neck, sac, 0.03)
        shoulder = smin(chest, bare, 0.04)
        if s.boils:
            for i in range(16):
                q = v(np.sin(i * 2.4) * 0.17, 1.06 + (i % 6) * 0.07 + y0, -0.1 - s.belly * 0.95 + abs(np.sin(i * 2.4)) * 0.16)
                shoulder = smin(shoulder, length(p - q) - 0.018 - 0.014 * abs(np.cos(i * 1.7)), 0.016)
        out["arm"], out["hand"] = bare, palm

        # --- shirt
        ang = np.arctan2(p[:, 0], -p[:, 2])
        wob = wobble(p, 13) * 1.5
        cloth = crease(y * 40 + np.cos(ang * 2) * 1.4 + wob, 6) * 0.006 * bump(y, 1.04, 0.075) + crease((y * 0.75 + m[:, 0] * 1.1) * 48 + wob, 6) * 0.006 * bump(y, 1.36, 0.07) * step(m[:, 0], 0.03, 0.13)
        cloth = cloth + crease(p[:, 0] * 26 + y * 11 + wob * 1.4, 8) * 0.0035 * step(-y, -1.36, -1.15) + wobble(p, 75, 2) * 0.0007
        loose = 0.012 + 0.013 * step(-y, -1.24, -1.0) - s.belly * 0.05
        shirt = chest - loose
        cuff = {"long": s.upper + 0.245, "torn": s.upper + 0.09, "short": s.upper * 0.62, "rolled": s.upper + 0.06, "none": -1}[s.sleeve]
        if cuff > 0:
            jag = (crease(np.arctan2(a[:, 0], a[:, 2]) * 2.5 + side, 2) * 0.05 + wobble(a, 60) * 0.014) * s.tear
            grow = 0.0105 + 0.006 * bump(a[:, 1], -s.upper, 0.1)
            folds = crease(a[:, 1] * 74 + a[:, 2] * 36 + wob, 5) * 0.0075 * bump(a[:, 1], -s.upper + 0.005, 0.065) + crease(a[:, 1] * 52 + a[:, 0] * 45 + wob * 1.3, 6) * 0.0055 * bump(a[:, 1], -0.1, 0.07)
            folds = folds + crease(a[:, 1] * 90 + a[:, 2] * 30 + wob, 4) * 0.005 * bump(a[:, 1], -s.upper - 0.2, 0.05)
            sleeve = bare - grow - folds
            sleeve = smax(np.maximum(sleeve, a[:, 1] - 0.03), -(a[:, 1] + cuff + jag), 0.004)
            shirt = smin(shirt, sleeve, 0.03)
            if s.outfit != "santa":
                shirt = np.minimum(shirt, np.maximum(shoulder - 0.008, -0.1 - a[:, 1]))          # no bare skin over the seam
            if s.sleeve in ("long", "rolled") and not s.tear:
                height = 0.013 if s.sleeve == "long" else 0.024
                shirt = np.minimum(shirt, smax(shell_(bare, 0.004, 0.0165 if s.sleeve == "long" else 0.021), np.abs(a[:, 1] + cuff - height) - height, 0.004))
            under = np.where(a[:, 1] > -cuff + 0.015, 0.012, 0.0) if not s.tear else 0.003      # slimmer under the sleeve
            flesh = smin(chest + 0.012, bare + under, 0.03)
        else:
            shirt = smax(shirt, -(length(a - v(0.004, -0.02, 0)) - 0.082 * (0.4 + 0.6 * s.limb)), 0.004)
            flesh = shoulder + 0.002
        rag = crease(ang * 3.5 + 1, 2) * -0.055 * s.tear + wobble(p, 42) * 0.016 * s.tear
        shirt = smax(shirt - cloth, -(y - 0.915 - rag * 0.7), 0.004)
        if s.belly > 0.12 and s.outfit != "santa":         # rides up over the gut
            shirt = smax(shirt, -(y - 1.0 - step(-p[:, 2], 0.0, 0.2) * 0.02), 0.004)
        low = 0.05 if s.tear else 0.0
        neckline = length((p - v(0, 1.625 + y0, -0.05)) * v(1, 0.8 - low, 1)) - (0.09 + low * 0.6 if not s.collar else 0.076)
        shirt = smax(shirt, -neckline, 0.004)
        shirt = np.minimum(shirt, np.maximum(np.abs(neckline) - 0.0035, np.abs(chest - loose) - 0.004))     # stitched edge
        if s.collar:
            c = (p - v(0, s.head_y - 0.052, 0.012)) @ rot("x", 0.32)
            flap = np.maximum(np.abs(np.hypot(c[:, 0], c[:, 2]) - 0.07 - np.abs(c[:, 1]) * 0.55) - 0.0045, np.abs(c[:, 1]) - 0.024)
            flap = smax(flap, 0.018 - np.abs(c[:, 0]) - np.where(c[:, 2] > 0, 9, 0), 0.003)
            placket = smax(shell_(shirt, -0.002, 0.005), np.maximum(np.abs(p[:, 0]) - 0.0135, p[:, 2]), 0.001)
            shirt = np.minimum(np.minimum(shirt, flap), np.maximum(placket, -neckline))
        if s.open_shirt:
            shirt = smax(shirt, -np.maximum(np.abs(p[:, 0] + 0.01) - 0.03 - step(-y, -1.5, -0.95) * 0.06, p[:, 2]) + wobble(p, 50) * 0.004, 0.004)
        if s.gash:                 # torn open side with bite wounds and ribs underneath
            hole = ellipsoid(p, (0.085, 1.22 + y0, -0.1 - s.belly), (0.07, 0.095, 0.075)) + wobble(p, 55, 4) * 0.014
            shirt = smax(shirt, -hole, 0.003)
            wound = hole + 0.018 + wobble(p, 90, 5) * 0.006
            flesh = smax(flesh, -wound, 0.005)
            bones = np.hypot(np.abs(np.mod(y + p[:, 0] * 0.4, 0.034) - 0.017), chest + 0.017) - 0.0058
            gear.append((np.maximum(bones, wound - 0.004), "bone"))
        out[TOP] = shirt

        # --- trousers and feet
        seat = smin(loft(y, p[:, 0], p[:, 2], [(0.86, 0.13 * s.fat, 0.105 * s.fat, 0, 0.004), (0.94, 0.166 * s.fat, 0.12 * s.fat, 0, 0.006), (1.0, 0.16 * s.fat, 0.112 * s.fat, 0, 0.004), (1.06, 0.15 * s.fat, 0.105 * s.fat, 0, 0.002)], 2.5) - s.belly * 0.3,
                    ellipsoid(m, (0.075, 0.93 + y0, 0.07), (0.075, 0.08, 0.062)), 0.03)
        crotch = crease((m[:, 0] * 0.8 + y) * 62 + wob, 5) * 0.006 * bump(y, 0.87, 0.055) * step(-p[:, 2], -0.03, 0.05)
        legs = pants(s, g, m, p, y0)
        trousers = smin(seat, np.maximum(legs, g[:, 1] - 0.02), 0.03) - crotch
        fly = smax(shell_(trousers, -0.002, 0.003), np.maximum(np.abs(p[:, 0] - 0.008) - 0.014, np.maximum(p[:, 2], 0.88 - y)), 0.001)
        pocket = np.maximum(np.abs(trousers) - 0.0022, np.abs(m[:, 0] - 0.105 - (y - 0.97) * 0.5) - 0.0025 + np.where((y > 0.9) & (y < 1.0) & (p[:, 2] < 0.03), 0, 1))
        trousers = np.minimum(np.minimum(trousers, fly), pocket)
        hem = 0.105 if s.living and not s.apron else 0.07
        if s.tear:
            hem = hem + 0.05 * s.tear * (1 + np.sin(np.arctan2(g[:, 0], g[:, 2]) * 4 + side) * 0.6 + np.sin(np.arctan2(g[:, 0], g[:, 2]) * 11) * 0.25) + (side > 0) * 0.11 * s.tear
            tear_ = ellipsoid(g, (0.01, -s.thigh + 0.03, -0.055), (0.038, 0.05, 0.04)) + wobble(g, 80, 2) * 0.01
            trousers = np.where(side < 0, smax(trousers, -tear_, 0.003), trousers)
        trousers = smax(trousers, -(g[:, 1] + s.thigh + 0.44 - hem), 0.003)
        if s.skirt:
            ring = np.arctan2(p[:, 0], p[:, 2])
            gown = loft(y, p[:, 0], p[:, 2], [(0.42, 0.25, 0.2, 0, 0.02), (0.7, 0.215, 0.165, 0, 0.012), (0.93, 0.17, 0.125, 0, 0.006), (1.08, 0.135, 0.1, 0, 0.0)], 2.2) + crease(ring * 6 + wob * 0.8, 2) * -0.018 * step(-y, -1.02, -0.6)
            tail = 0.5 + crease(ring * 4.5, 1) * -0.13 + wobble(p, 30) * 0.02
            trousers = np.maximum(np.maximum(np.abs(gown) - 0.005, tail - y), y - 1.05)
        out[BOTTOM] = trousers
        shin = leg(s, g)
        sole = -s.thigh - 0.41
        if s.barefoot:
            q = g - v(0, sole, 0)
            foot = loft(-q[:, 2], q[:, 0], q[:, 1], [(-0.055, 0.022, 0.024, 0, 0.028), (-0.03, 0.03, 0.036, 0, 0.036), (0.02, 0.031, 0.044, 0, 0.044), (0.08, 0.035, 0.028, 0, 0.028), (0.13, 0.04, 0.017, 0.002, 0.018), (0.155, 0.036, 0.012, 0.002, 0.014)], 2.3)
            for i in range(5):
                x, r = 0.03 - i * 0.0155, 0.0078 + 0.004 * (i == 4)
                foot = smin(foot, cone(q, (x, 0.013, -0.14), (x, 0.01, -0.172 - 0.008 * i + 0.002 * i * i), r, r * 0.85), 0.004)
            shin = smin(shin, foot, 0.02)
        else:
            gear.append((boot(s, g, sole, 0.26 if s.outfit == "santa" else 0.17 if s.outfit in outfits.BODY else 0.125), outfits.NYLON if s.outfit == "santa" else outfits.LEATHER))
        shin = np.maximum(shin, g[:, 1] + (0.12 if not s.skirt else -0.05))
        flesh = np.minimum(smin(flesh, neck, 0.03), smin(np.maximum(bare, -(a[:, 1] + 0.05)), palm, 0.012))
        flesh = np.minimum(flesh, np.where(side < 0, shin, shin) if s.tear or s.skirt or s.barefoot else np.maximum(shin, g[:, 1] + s.thigh + 0.2))

        # --- head
        h = s.head_local(p)
        hm = h.copy()
        hm[:, 0] = np.abs(hm[:, 0])
        skull, eyes, teeth = face(s, h, hm)
        out[SKIN] = smin(flesh, skull * s.head, 0.018)
        out[EYE] = eyes * s.head
        out[HAIR] = hair(s, h, hm) * s.head
        gear += [(teeth * s.head, "bone"), (nails, "bone" if not s.living else "nail")]
        if s.hood:
            back = length((p - v(0, s.head_y - 0.012, 0.078)) * v(1, 1.25, 1)) - 0.096
            bag = smax(back, -(length(p - v(0, s.head_y + 0.05, 0.062)) - 0.084), 0.008) + crease(np.arctan2(p[:, 0], y - 1.6) * 5 + wob, 4) * -0.006
            rim = torus((p - v(0, s.head_y - 0.026, 0.02)) @ rot("x", 0.35), (0, 0, 0), 1, 0.084, 0.022)
            cords = cone(m, (0.032, 1.55 + y0, -0.1), (0.036, 1.4 + y0, -0.142 - s.belly), 0.0036, 0.0036)
            pouch = smax(shell_(shirt, 0.0, 0.011), np.maximum(np.maximum(np.abs(p[:, 0]) - 0.13 + (y - 1.02) * 0.4, np.abs(y - 1.07) - 0.06), p[:, 2]), 0.004)
            out[TOP] = np.minimum(smin(out[TOP], smin(bag, rim, 0.012), 0.012), pouch)
            gear.append((cords, outfits.CANVAS))

        # --- everything worn on top
        if s.outfit in outfits.BODY:
            gear += outfits.BODY[s.outfit](s, p, m, g, a, out, y0)
        if s.overalls:
            gear += outfits.dungarees(s, p, m, y0, out)
        if s.apron:
            gear += outfits.cook(s, p, m, y0, out)
        if s.hat == "santa_hat":
            out[TOP] = np.minimum(out[TOP], outfits.santa_cap(h) * s.head)
        for worn in (s.outfit, s.hat):
            if worn in outfits.HEAD:
                gear += [(d * s.head, shade) for d, shade in outfits.HEAD[worn](s, h, hm)]
        d = np.stack([q[0] for q in gear])
        out[GEAR] = d.min(0)
        shades = np.array([{"bone": -1.0, "nail": -2.0}.get(q[1], q[1]) for q in gear], f32)
        self.kit = shades[d.argmin(0)]
        return out

    # ------------------------------------------------------------ mesh building

    def field(self, p):
        r = self.regions(p)
        return np.min(np.stack([r[i] for i in range(6)]), 0)

    def joints(self):
        s = self
        j = {"hips": [0, s.hip, 0], "spine": [0, s.spine, 0], "head": [0, s.neck, 0], "arm": [s.shoulder[0], s.shoulder[1], 0], "forearm": [0, -s.upper, 0],
             "thigh": [s.thigh_at[0], s.thigh_at[1], 0], "shin": [0, -s.thigh, 0], "hand": [0, -FOREARM, 0]}
        return {k: [float(c) for c in o] for k, o in (j | hand_joints(s.hands)).items()}

    def segments(self):
        """(bone, start, end, radius) in the bind pose, for skin weights."""
        s, segs = self, []
        ra, rl = rot("z", ARM_OUT), rot("z", LEG_OUT)
        hip, top = s.hip, s.hip + s.spine
        segs += [("hips", v(-0.05, hip - 0.03, 0), v(0.05, hip - 0.03, 0), 0.12), ("spine", v(0, top + 0.12, 0), v(0, top + 0.47, 0), 0.13),
                 ("spine", v(-0.1, top + 0.45, 0), v(0.1, top + 0.45, 0), 0.075), ("head", v(0, s.head_y + 0.07, 0), v(0, s.head_y + 0.2, 0), 0.08)]
        for tag, sx in (("l", -1), ("r", 1)):
            flip = v(sx, 1, 1)
            A = lambda q: (ra @ v(*q) + s.sh) * flip
            L = lambda y: (rl @ v(0, y, 0) + s.th) * flip
            segs += [("arm_" + tag, A((0, -0.03, 0)), A((0, -s.upper + 0.03, 0)), 0.05), ("forearm_" + tag, A((0, -s.upper - 0.03, 0)), A((0, s.wrist + 0.02, 0)), 0.035),
                     ("thigh_" + tag, L(-0.06), L(-s.thigh + 0.04), 0.075), ("shin_" + tag, L(-s.thigh - 0.04), L(-s.thigh - 0.4), 0.055)]
            for b, p, q, r in hand_segments(s.hands):
                segs.append((f"{b}_{tag}", A(p + v(0, s.wrist, 0)), A(q + v(0, s.wrist, 0)), r))
        return segs

    def skin(self, p, region, falloff=0.07):
        dist = np.full((len(p), len(BONES)), 9.0, f32)
        for bone, a, b, r in self.segments():
            i = BONES.index(bone)
            dist[:, i] = np.minimum(dist[:, i], cone(p, a, b, 0, 0) - r)
        # A limb never pulls on the other side of the body.
        for i, b in enumerate(BONES):
            if b.endswith("_l"):
                dist[:, i] += np.clip(p[:, 0] + 0.01, 0, 1) * 6
            elif b.endswith("_r"):
                dist[:, i] += np.clip(-p[:, 0] + 0.01, 0, 1) * 6
            if falloff > 0.03 and b[:4] in ("inde", "grip", "thum"):
                dist[:, i] += 1.0
        near = dist.min(1, keepdims=True)
        w = np.clip(1 - (dist - near) / falloff, 0, 1) ** 2
        y0, spine, head = self.hip - 0.95, np.eye(len(BONES))[1], np.eye(len(BONES))[2]
        w[(region == GEAR) & (p[:, 1] > 1.1 + y0) & (np.abs(p[:, 0]) < 0.21) & ((p[:, 1] < self.head_y + 0.05) | (p[:, 2] > 0.155))] = spine
        up = p[:, 1] >= self.head_y + 0.05
        w[(region == HAIR) | (region == EYE) | (np.isin(region, (GEAR, TOP)) & up & (np.abs(p[:, 0]) < (0.26 if self.hat or self.outfit == "foreman" else 0.17)) & (p[:, 2] < 0.17 if not self.hat else True))] = head
        if self.hair == "dreads":          # below the jaw the locks rest on the shoulders
            t = np.clip((self.head_y + .05 - p[:, 1:2]) / .13, 0, 1)
            w = np.where((region == HAIR)[:, None], head * (1 - t) + spine * t, w)
        order = np.argsort(-w, 1)[:, :4]
        top = np.take_along_axis(w, order, 1)
        return order.astype(np.int32), (top / top.sum(1, keepdims=True)).astype(f32)

    def boxes(self):
        """Fine boxes around the head and the right hand; the rest is the body."""
        c = (rot("z", ARM_OUT) @ v(0, self.wrist - 0.1 * self.hands, 0)) + self.sh
        r = 0.125 * self.hands
        big = 0.21 if self.hat or self.outfit == "foreman" else 0.16
        top = {"bunny_ears": 0.47, "santa_hat": 0.41}.get(self.hat, 0.31)
        return (v(-big, self.head_y + 0.0, -0.24), v(big, self.head_y + top * self.head, 0.235 if self.hat else 0.175)), (c - v(r, r, r * 0.8), c + v(r, r, r * 0.8))

    def build(self):
        s = self
        head, palm = s.boxes()
        inside = lambda p, b: np.max(np.stack([b[0][i] - p[:, i] for i in range(3)] + [p[:, i] - b[1][i] for i in range(3)]), 0)
        cut = 0.003
        mirror = lambda p: np.concatenate([np.abs(p[:, :1]), p[:, 1:]], 1)
        rest = lambda p: np.maximum(s.field(p), -np.minimum(inside(p, head), inside(mirror(p), palm)) - cut)
        reach = s.sh[0] + np.sin(ARM_OUT) * (s.upper + 0.47) * 1.02 + 0.03
        tall = head[1][1]
        parts = [("body", mesh(rest, (-reach, -0.02, -0.3 - s.belly * 1.7), (reach, tall, 0.4), 0.0074), s.tris[0], 0.07),
                 ("head", mesh(lambda p: np.maximum(s.field(p), inside(p, head)), head[0] - 0.01, head[1] + 0.01, 0.0042), s.tris[1], 0.07),
                 ("hand", mesh(lambda p: np.maximum(s.field(p), inside(p, palm)), palm[0] - 0.006, palm[1] + 0.006, 0.0024 * s.hands), s.tris[2], 0.011)]
        if s.hair == "dreads":
            reach = v(.2, 0, .2) * s.head
            parts.append(("locks", mesh(lambda p: dreadlocks(s.head_local(p)) * s.head, v(0, s.head_y - .47, 0) - reach, v(0, s.head_y + .31, .02) + reach, 0.0046), 9500, 0.07))
        surfaces, full = [], []
        for id_, (verts, tris, normals), target, falloff in parts:
            for flip in ((1, -1) if id_ == "hand" else (1,)):
                f = v(flip, 1, 1)
                q, n, t = verts * f, normals * f, (tris if flip > 0 else tris[:, ::-1])
                r = s.regions(q)
                kit = s.kit
                d = np.stack([r[i] for i in range(6)], 1)
                region = d.argmin(1)
                if id_ == "locks":
                    region[:] = HAIR
                    d[:] = 9.0
                    d[:, HAIR] = 0.0
                soft = np.exp(-(d - d.min(1, keepdims=True)) / 0.0018)
                soft /= soft.sum(1, keepdims=True)
                custom = np.stack([occlusion(s.field, q, n, 0.12), s.shade(q), (region == EYE).astype(f32), s.iris(q, region, kit)], 1)
                colors = soft[:, :4].astype(f32)
                colors[(region == GEAR) & (kit == -2.0)] = (1, 0, 0, 0)            # living nails are skin
                bones, weights = s.skin(q, region, falloff)
                surfaces.append(export.surface(id_, q, t, n, target, colors, custom, bones, weights, lods=(0.42, 0.13)))
                full.append((q, t, n, colors, custom, bones, weights))
        base = np.cumsum([0] + [len(f[0]) for f in full])
        cat = [np.concatenate([f[i] + (base[k] if i == 1 else 0) for k, f in enumerate(full)]) for i in range(7)]
        far = s.pose_far(cat[0], cat[2], cat[5], cat[6])
        far_s = export.surface("far", far[0], cat[1], far[1], 460, cat[3], cat[4], lods=())
        export.write(s.name, [export.merge("body", surfaces), far_s], {"joints": s.joints(), "arm_out": ARM_OUT, "leg_out": LEG_OUT, "bones": BONES})

    def iris(self, p, region, kit):
        """Around the eyes: distance from the pupil, 1 = one iris away. Elsewhere the gear's material: 0 = bone, 0.2 to 1 = shade."""
        h = self.head_local(p)
        d = np.clip(np.hypot(np.abs(h[:, 0]) - 0.0308, h[:, 1] - 0.1278) / (0.0068 * self.eye), 0, 1)
        near = (np.abs(h[:, 1] - 0.1278) < 0.024) & (h[:, 2] < -0.05) & (np.abs(h[:, 0]) < 0.055) & (region != GEAR)
        return np.where((region == EYE) | near, d, np.where(kit < 0, 0.0, 0.2 + 0.8 * np.clip(kit, 0, 1))).astype(f32)

    def shade(self, p):
        """Blood on the infected."""
        if self.living:
            return np.zeros(len(p), f32)
        y0 = self.hip - 0.95
        q = p - v(0, self.head_y, 0)
        d = [length((q - v(0, 0.045, -0.09)) * v(1, 0.75, 1)) - 0.045, length((q - v(0.01, -0.08, -0.1)) * v(1.1, 0.7, 0.6)) - 0.05]
        a, b = self.arm_local(p), self.arm_local(p * v(-1, 1, 1))
        d += [length(a - v(0, self.wrist - 0.11, 0)) - 0.09, length(b - v(0, self.wrist - 0.12, 0)) - 0.07]
        if self.gash:
            d.append(length(p - v(0.085, 1.2 + y0, -0.1 - self.belly)) - 0.115)
        if self.tear:
            d.append(length(self.leg_local(p * v(-1, 1, 1)) - v(0, -self.thigh + 0.02, -0.05)) - 0.05)
        d = np.min(np.stack(d), 0) + wobble(p, 60, 9) * 0.02
        return np.clip(0.5 - d / 0.04, 0, 1).astype(f32)

    def pose_far(self, p, n, bones, weights):
        """Static reaching pose for distant zombies."""
        s = self
        tilt = rot("x", -0.35)
        out, outn = np.zeros_like(p), np.zeros_like(n)
        for i, b in enumerate(BONES):
            w = np.where(bones == i, weights, 0).sum(1)[:, None]
            if not w.any():
                continue
            q, m = p, n
            sx = -1 if b.endswith("_l") else 1
            if b.startswith(("arm", "forearm", "hand", "index", "grip", "thumb")):
                root = s.sh * v(sx, 1, 1)
                r = rot("x", 1.55) @ rot("z", ARM_OUT * -sx)
                q, m = (q - root) @ r.T + root, m @ r.T
            if not b.startswith(("thigh", "shin", "hips")):
                root = v(0, s.hip + s.spine, 0)
                q, m = (q - root) @ tilt.T + root, m @ tilt.T
            out += q * w
            outn += m * w
        return out.astype(f32), (outn / np.maximum(length(outn)[:, None], 1e-6)).astype(f32)


def shell_(d, inner, outer):
    return np.maximum(d - outer, inner - d)


Z = dict(hip=0.9, neck=0.6, shoulder=(0.18, 0.495), thigh_at=(0.095, -0.04), thigh=0.42, gaunt=0.7, jaw=0.05, tear=0.8)
HERO = dict(living=True, tris=(12500, 5200, 1500))
FOLK = dict(living=True, tris=(8500, 4200, 900))
BODIES = [
    Body("class_gunner", **HERO, outfit="gunner", hair="crew", beard="short", fat=1.04, chest=1.04, scars=True),
    Body("class_bruiser", **HERO, outfit="bruiser", hair="mohawk", beard="full", sleeve="none", fat=1.16, chest=1.12, limb=1.26, hands=1.1, scars=True, belly=0.02),
    Body("class_mechanic", **HERO, outfit="mechanic", hair="crew", sleeve="rolled", stache=True, fat=1.03),
    Body("class_drifter", **HERO, outfit="drifter", hair="slick", fat=0.93, limb=0.92),
    Body("npc_bd", **FOLK, eye=1.55, hair="wild", sleeve="short", fat=0.93, jaw=0.02, gaunt=0.35, limb=0.94),
    Body("npc_affy", **FOLK, hair="patchy", beard="long", hat="straw", overalls=True, sleeve="none", belly=0.075, fat=1.12, limb=1.1, hands=1.06),
    Body("npc_old_man", **FOLK, hair="old", beard="long", hat="glasses", old=True, collar=True, hump=0.05, fat=0.98, belly=0.03, limb=0.92, neck=0.59, head=1.03),
    Body("npc_moist", **FOLK, hair="slick", hat="bandana", stache=True, beard="short", apron=True, sleeve="short", belly=0.255, fat=1.5, chest=1.08, limb=1.32, head=1.1, jowls=1.0, hands=1.12, shoulder=(0.24, 0.49), thigh_at=(0.12, -0.05)),
    Body("npc_tdog", **FOLK, outfit="santa", hat="santa_hat", hair="slick", beard="santa", stache=True, sleeve="long", belly=0.275, fat=1.42, chest=1.06, limb=1.26, head=1.08, jowls=0.8, nose=1.2, hands=1.12,
         shoulder=(0.232, 0.49), thigh_at=(0.118, -0.05)),
    Body("npc_bunny", **{**FOLK, "tris": (9500, 5600, 900)}, hair="dreads", hat="bunny_ears", apron=True, sleeve="rolled", female=True, fat=0.97, limb=0.9, head=0.96, hands=0.92,
         shoulder=(0.168, 0.5), neck=0.61, lips=1.7, nose=1.2, soft=1.0),
    Body("zombie_man", **Z, sleeve="torn", hair="patchy", gash=True, collar=True),
    Body("zombie_woman", **{**Z, "shoulder": (0.165, 0.485), "tear": 0.6}, sleeve="short", hair="long", female=True, fat=0.92, limb=0.86, head=0.95, lipless=True),
    Body("zombie_hoodie", **{**Z, "tear": 0.4}, sleeve="long", hood=True, fat=1.08, belly=0.03, limb=1.05, noseless=True),
    Body("zombie_heavy", **{**Z, "gaunt": 0.2, "shoulder": (0.21, 0.485)}, sleeve="short", hair="patchy", fat=1.24, belly=0.13, limb=1.18, open_shirt=False, hands=1.05),
    Body("zombie_old", **{**Z, "gaunt": 0.9}, sleeve="torn", hair="old", old=True, collar=True, hump=0.05, fat=0.9, limb=0.86, lipless=True),
    Body("zombie_runner", **{**Z, "jaw": 0.09, "gaunt": 1.0, "tear": 1.0}, sleeve="none", hair="patchy", fat=0.88, limb=0.85, hands=1.1, gash=True, barefoot=True, claws=True, noseless=True),
    Body("zombie_tank", hip=0.9, neck=0.56, shoulder=(0.285, 0.47), upper=0.32, thigh_at=(0.125, -0.04), thigh=0.42, sleeve="none", tear=1.0, fat=1.45, belly=0.08,
         chest=1.14, limb=1.62, head=0.98, hump=0.07, hands=1.5, jaw=0.07, gaunt=0.45, gash=True, lipless=True, claws=True, tris=(6800, 2600, 700)),
    Body("zombie_retcher", **{**Z, "jaw": 0.17, "gaunt": 0.8}, sleeve="torn", hair="patchy", throat=0.075, belly=0.07, fat=0.98, limb=0.9, lipless=True, open_shirt=True),
    Body("zombie_pouncer", **{**Z, "jaw": 0.1, "gaunt": 1.0, "tear": 1.0, "upper": 0.35}, sleeve="none", fat=0.9, chest=1.06, limb=0.94, hands=1.32, claws=True, barefoot=True, hump=0.07, lipless=True, noseless=True, hat="bandana"),
    Body("zombie_wailer", **{**Z, "shoulder": (0.16, 0.485), "jaw": 0.24, "gaunt": 0.95, "tear": 0.9}, sleeve="none", hair="long", female=True, skirt=True, barefoot=True, fat=0.86, limb=0.78, hands=1.08, claws=True, eye=1.25),
    Body("zombie_gasbag", **{**Z, "gaunt": 0.0, "shoulder": (0.24, 0.48), "thigh_at": (0.125, -0.04), "tear": 1.0}, sleeve="none", fat=1.4, belly=0.27, limb=1.2, boils=True, throat=0.05, open_shirt=True, tris=(6200, 2200, 420)),
    Body("zombie_hardcase", **{**Z, "tear": 0.2, "gaunt": 0.4}, sleeve="long", outfit="riot", fat=1.1, chest=1.06, limb=1.1, lipless=True, tris=(7200, 3000, 480)),
    Body("zombie_foreman", hip=0.9, neck=0.56, shoulder=(0.3, 0.47), upper=0.34, thigh_at=(0.13, -0.04), thigh=0.42, sleeve="none", tear=1.0, fat=1.5, belly=0.12, chest=1.18, limb=1.75,
         head=1.0, hump=0.08, hands=1.65, jaw=0.12, gaunt=0.5, lipless=True, claws=True, outfit="foreman", tris=(9000, 3200, 900)),
]


def build(b):
    b.build()
