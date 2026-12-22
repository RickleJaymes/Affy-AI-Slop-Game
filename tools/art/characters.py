"""Sculpts the survivor and the zombie bodies: one skinned mesh each, coloured by region in the shader.
Vertex colour = weights for skin, top, bottoms, hair (the rest is boots and gear).
Custom data = ambient occlusion, gore, eyes, wear."""
import numpy as np

import export
from sdf import *

SKIN, TOP, BOTTOM, HAIR, GEAR, EYE = range(6)
BONES = ["hips", "spine", "head", "arm_l", "forearm_l", "thigh_l", "shin_l", "arm_r", "forearm_r", "thigh_r", "shin_r"]
ARM_OUT, LEG_OUT = 0.85, 0.05       # bind pose angles, radians


class Body:
    """Joint heights are shared with the animation code (see `joints` in the exported meta)."""

    def __init__(self, name, **o):
        self.name = name
        d = dict(hip=0.95, spine=0.08, neck=0.62, shoulder=(0.2, 0.5), upper=0.3, thigh_at=(0.1, -0.05), thigh=0.44,
                 fat=1.0, belly=0.0, chest=1.0, limb=1.0, head=1.0, sleeve="long", hair="none", hump=0.0, gaunt=0.0, gear=False,
                 hood=False, gash=False, female=False, jaw=0.0, cap=False, tris=9000, tear=0.0, hands=1.0, barefoot=False,
                 living=False, eye=1.0, overalls=False, hat=None, glasses=False)
        d.update(o)
        self.__dict__.update(d)
        self.sh = v(self.shoulder[0], self.hip + self.spine + self.shoulder[1], 0)
        self.th = v(self.thigh_at[0], self.hip + self.thigh_at[1], 0)
        self.head_y = self.hip + self.spine + self.neck

    # Limbs are sculpted hanging straight down, then rotated out into the bind pose.
    def arm_local(self, p):
        return (p - self.sh) @ rot("z", ARM_OUT)

    def leg_local(self, p):
        return (p - self.th) @ rot("z", LEG_OUT)

    def regions(self, p):
        """Distance to each region at every point."""
        s = self
        m = p.copy()
        m[:, 0] = np.abs(m[:, 0])
        side = np.sign(p[:, 0])
        y0 = s.hip - 0.95          # torso features are laid out for a 0.95 m hip height
        fold = wobble(p * v(1, 0.7, 1), 34, 1) * 0.0035 + wobble(p, 70, 2) * 0.0012
        f, hump = s.fat, s.hump
        out = {}

        # --- torso
        chest = ellipsoid(p, (0, 1.41 + y0, 0.005 + hump * 0.5), (0.172 * s.chest * f, 0.2, 0.118 * s.chest * f))
        belly = ellipsoid(p, (0, 1.17 + y0, -0.004 - s.belly * 0.5), (0.142 * f + s.belly * 0.5, 0.2, 0.102 * f + s.belly))
        yoke = cone(m, (0.0, 1.535 + y0, 0.012 + hump * 0.6), (s.sh[0] - 0.02, s.sh[1] + 0.0, 0.004), 0.066 * f, 0.062 * f)
        torso = smin(smin(chest, belly, 0.09), yoke, 0.07)
        if s.female:
            torso = smin(torso, ellipsoid(m, (0.072, 1.4 + y0, -0.088), (0.062, 0.062, 0.05)), 0.05)
            torso = smax(torso, -ellipsoid(m, (0.25, 1.16 + y0, 0), (0.11, 0.16, 0.2)), 0.08)
        if hump:
            torso = smin(torso, ellipsoid(p, (0, 1.5 + y0, 0.07 + hump), (0.15 * f, 0.14, 0.09)), 0.1)
        if s.gaunt:    # ribs and spine pushing through
            ribs = np.sin((p[:, 1] + np.abs(p[:, 0]) * 0.5) * 150) * 0.004 * np.clip(1 - np.abs(p[:, 1] - 1.36 - y0) / 0.14, 0, 1)
            torso = torso - ribs * s.gaunt
        pelvis = ellipsoid(p, (0, 0.95 + y0, 0.004), (0.146 * f + s.belly * 0.35, 0.125, 0.108 * f + s.belly * 0.5))
        neck = cone(p, (0, 1.5 + y0, 0.012 + hump * 0.5), (0, s.head_y + 0.06, -0.004), 0.058 * s.limb, 0.052 * s.limb)

        # --- arms
        a = s.arm_local(m)
        l, u = s.limb, s.upper
        bare_upper = smin(cone(a, (0, 0, 0), (0, -u, 0), 0.054 * l * f, 0.041 * l), ellipsoid(a, (0, -0.02, 0), (0.06 * l * f, 0.075, 0.062 * l * f)), 0.04)
        bare_fore = smin(cone(a, (0, -u, 0), (0, -u - 0.265, 0), 0.041 * l, 0.028 * l), ellipsoid(a, (0, -u - 0.075, 0.006), (0.043 * l, 0.09, 0.041 * l)), 0.03)
        hand = s.hand(a, -u - 0.265, side)
        cuff = {"long": u + 0.245, "torn": u + 0.1, "short": u * 0.62, "none": -1}[s.sleeve]
        skin = smin(bare_upper, bare_fore, 0.03) + np.where(a[:, 1] > -cuff + 0.02, 0.022, 0.0)     # slimmer under sleeves
        skin = smin(skin, hand, 0.025)
        if cuff > 0:
            jag = (np.sin(np.arctan2(a[:, 0], a[:, 2]) * 5 + side * 2) * 0.03 + wobble(a, 60) * 0.02) * s.tear
            sleeve = smin(cone(a, (0, 0.0, 0), (0, -u, 0), 0.07 * l * f, 0.056 * l), cone(a, (0, -u, 0), (0, -u - 0.27, 0), 0.056 * l, 0.043 * l), 0.02)
            bend = np.exp(-((a[:, 1] + u) / 0.07) ** 2) * np.sin(a[:, 1] * 190 + a[:, 2] * 60) * 0.0035
            sleeve = smax(sleeve - bend, -(a[:, 1] + cuff + jag), 0.008)
            if s.sleeve == "long" and not s.tear:
                sleeve = smin(sleeve, torus(a, (0, -cuff + 0.006, 0), 1, 0.038 * l, 0.009), 0.01)
            torso = smin(torso, sleeve, 0.055)
        else:
            torso = smax(torso, -(length(a - v(0.0, -0.02, 0)) - 0.078), 0.012)      # sleeveless: cut at the shoulder

        # --- legs
        g = s.leg_local(m)
        t = s.thigh
        leg = smin(cone(g, (0, 0, 0), (0, -t, 0), 0.092 * l * f, 0.062 * l), cone(g, (0, -t, 0), (0, -t - 0.34, 0), 0.062 * l, 0.05 * l), 0.03)
        leg = smin(leg, ellipsoid(g, (0, -t - 0.1, 0.014), (0.056 * l, 0.12, 0.062 * l)), 0.04)
        knee = np.exp(-((g[:, 1] + t) / 0.09) ** 2) * np.sin(g[:, 1] * 150 + g[:, 2] * 50) * 0.004
        ankle = np.exp(-((g[:, 1] + t + 0.3) / 0.06) ** 2) * np.sin(g[:, 1] * 170) * 0.005
        crotch = np.exp(-((p[:, 1] - 0.87 - y0) / 0.07) ** 2) * np.sin(p[:, 1] * 110 + m[:, 0] * 90) * 0.003
        pants = smin(pelvis, leg - knee - ankle, 0.05) - crotch
        pants = np.minimum(pants, 9)
        hem = 0.12 if s.gear else 0.075
        if s.tear:
            hem += 0.05 * s.tear * (1 + np.sin(np.arctan2(g[:, 0], g[:, 2]) * 4 + side) * 0.6) + (side > 0) * 0.1 * s.tear
        pants = smax(pants, -(g[:, 1] + t + 0.44 - hem), 0.006)
        shin = cone(g, (0, -t + 0.05, 0), (0, -t - 0.36, 0), 0.048 * l, 0.036 * l)
        foot_y = -t - 0.36 - (s.hip - s.thigh_at[1] * -1 - t - 0.41)
        boot = s.boot(g, -t - 0.41)
        if s.barefoot:
            skin = np.minimum(skin, boot + 0.008)
            boot = boot * 0 + 9
        skin = np.minimum(skin, shin)

        # --- clothes meet at the waist
        hem_y = 0.935 + y0 + np.sin(np.arctan2(p[:, 0], p[:, 2]) * 5) * 0.014 * s.tear + wobble(p, 40) * 0.02 * s.tear
        skirt = cone(p, (0, 1.12 + y0, 0), (0, 0.95 + y0, 0.0), 0.142 * f, 0.163 * f, (v(0, 0, 1), 0.78)) - s.belly * 0.55
        top = smin(torso, skirt, 0.06) - fold
        top = smax(top, -(p[:, 1] - hem_y), 0.008)
        flesh = torso + 0.012
        neckline = length((p - v(0, 1.62 + y0, -0.045)) * v(1, 0.8, 1)) - (0.088 if not s.gear else 0.07)
        top = smax(top, -neckline, 0.01)
        if s.gash:     # torn open side with bite wounds underneath
            hole = ellipsoid(p, (0.09, 1.22 + y0, -0.11 - s.belly), (0.075, 0.1, 0.08)) + wobble(p, 55, 4) * 0.016
            top = smax(top, -hole, 0.006)
            flesh = smax(flesh, -(hole + 0.022 + wobble(p, 90, 5) * 0.006), 0.012)
        skin = smin(smin(skin, flesh, 0.02), neck, 0.045)

        # --- head
        h = (p - v(0, s.head_y, -hump * 0.4)) / s.head
        hm = h.copy()
        hm[:, 0] = np.abs(hm[:, 0])
        face, eyes = s.face(h, hm)
        skin = smin(skin, face * s.head, 0.03)
        out[SKIN], out[TOP], out[BOTTOM], out[GEAR], out[EYE] = skin, top, pants, boot, eyes * s.head
        out[HAIR] = s.hair_shape(h, hm, y0, p) * s.head
        if s.hood:
            back = length((p - v(0, s.head_y - 0.01, 0.075)) * v(1, 1.25, 1)) - 0.1
            collar = torus((p - v(0, s.head_y - 0.025, 0.02)) @ rot("x", 0.35), (0, 0, 0), 1, 0.085, 0.03)
            out[TOP] = smin(out[TOP], smin(smax(back, -(length(p - v(0, s.head_y + 0.05, 0.06)) - 0.085), 0.02), collar, 0.03) - fold, 0.03)
        if s.gear:
            s.equipment(p, m, g, a, out)
        if s.overalls:
            s.dungarees(p, m, y0, out)
        if s.hat == "straw":
            out[GEAR] = np.minimum(out[GEAR], s.straw_hat(h) * s.head)
        if s.glasses:
            out[GEAR] = np.minimum(out[GEAR], s.spectacles(h, hm) * s.head)
        if s.cap:
            out[GEAR] = np.minimum(out[GEAR], s.cap_shape(h) * s.head)
        return out

    def dungarees(self, p, m, y0, out):
        """Bib and straps of a pair of overalls, a second skin over the shirt."""
        shirt = out[TOP]
        shell = np.abs(shirt) - 0.013
        front = np.maximum(np.abs(p[:, 0]) - 0.105, np.maximum(np.maximum(p[:, 1] - 1.4 - y0, 0.9 + y0 - p[:, 1]), p[:, 2] + 0.02))
        waist = np.maximum(p[:, 1] - 1.12 - y0, 0.88 + y0 - p[:, 1])
        straps = np.maximum(np.abs(m[:, 0] - 0.088) - 0.02, 1.3 + y0 - p[:, 1])
        bib = smax(shell, np.min(np.stack([front, waist, straps]), 0), 0.006)
        pocket = box(p, (0, 1.29 + y0, -0.14 - self.belly * 0.6), (0.055, 0.045, 0.03), 0.01)
        bib = smin(bib, smax(pocket, shirt - 0.02, 0.004), 0.004)
        out[BOTTOM] = smin(out[BOTTOM], bib, 0.012)

    def straw_hat(self, h):
        """Wide, tired brim and a dented crown."""
        a = np.arctan2(h[:, 0], h[:, 2])
        weave = np.sin(length(h[:, [0, 2]]) * 520) * 0.0012 + np.sin(a * 60) * 0.0008
        r = length(h[:, [0, 2]] - np.array([0, 0.012], f32))
        droop = 0.198 - np.clip(r - 0.09, 0, 1) * 0.12 + np.sin(a * 2 + 0.6) * 0.09 * np.clip(r - 0.09, 0, 1) + np.sin(a * 5) * 0.03 * np.clip(r - 0.12, 0, 1)
        brim = np.maximum(np.abs(h[:, 1] - droop) - 0.005, r - 0.205 - np.sin(a * 7) * 0.006 - np.sin(a * 23) * 0.003)
        crown = smax(ellipsoid(h, (0, 0.2, 0.012), (0.094, 0.125, 0.11)), -(h[:, 1] - 0.19), 0.006)
        crown = smax(crown, -ellipsoid(h, (0, 0.35, 0.0), (0.03, 0.045, 0.09)), 0.02)
        band = np.maximum(np.abs(ellipsoid(h, (0, 0.2, 0.012), (0.096, 0.4, 0.112))) - 0.004, np.abs(h[:, 1] - 0.215) - 0.013)
        return np.minimum(smin(brim, crown, 0.01) - weave, band)

    def spectacles(self, h, m):
        rim = torus((m - v(0.032, 0.127, -0.103)) @ rot("x", np.pi / 2), (0, 0, 0), 1, 0.0205, 0.0024)
        bridge = cone(h, (-0.012, 0.131, -0.107), (0.012, 0.131, -0.107), 0.002, 0.002)
        arm = cone(m, (0.053, 0.129, -0.1), (0.081, 0.138, 0.012), 0.0022, 0.0022)
        return np.min(np.stack([rim, bridge, arm]), 0)

    def hand(self, a, wrist, side):
        """Relaxed, slightly curled hand. Palm faces the body, thumb forward (-Z)."""
        q = (a - v(0, wrist, 0)) / self.hands
        palm = box(q, (0, -0.05, 0), (0.014, 0.046, 0.038), 0.013)
        d = palm
        for i in range(4):
            z = -0.029 + i * 0.0195
            n = 0.034 + (0.006 if i in (1, 2) else 0) - (0.007 if i == 3 else 0)
            k0, k1, k2 = (0, -0.09, z), (-0.008, -0.09 - n, z * 1.05), (-0.027, -0.09 - n * 1.65, z * 1.03)
            d = smin(d, smin(cone(q, k0, k1, 0.0095, 0.0085), cone(q, k1, k2, 0.0085, 0.0068), 0.004), 0.007)
        d = smin(d, smin(cone(q, (0, -0.025, -0.03), (-0.008, -0.062, -0.058), 0.0125, 0.0095), cone(q, (-0.008, -0.062, -0.058), (-0.014, -0.09, -0.064), 0.0095, 0.0075), 0.005), 0.012)
        return d * self.hands

    def boot(self, g, sole):
        q = g - v(0, sole, 0)
        upper = smin(ellipsoid(q, (0.004, 0.045, -0.075), (0.047, 0.05, 0.115)), cone(q, (0, 0.05, 0.022), (0, 0.17 if self.gear else 0.1, 0.012), 0.048, 0.053), 0.05)
        upper = smax(upper, -(q[:, 1] - 0.012), 0.004)
        sole_ = box(q, (0.004, 0.014, -0.055), (0.05, 0.014, 0.142), 0.012)
        return np.minimum(upper, sole_)

    def face(self, h, m):
        """Head in local space: origin at the neck joint, chin about y=0.03, crown about y=0.27."""
        g, s_eye = self.gaunt, self.eye
        d = ellipsoid(h, (0, 0.165, 0.012), (0.077, 0.1, 0.095))
        d = smin(d, ellipsoid(h, (0, 0.09 - self.jaw * 0.3, -0.036), (0.054 - g * 0.006, 0.066, 0.055)), 0.035)
        d = smin(d, length(h - v(0, 0.036 - self.jaw * 0.4, -0.072)) - 0.017, 0.03)
        d = smin(d, cone(m, (0.028, 0.03 - self.jaw * 0.3, -0.058), (0.058, 0.075, -0.004), 0.013, 0.014), 0.03)       # jaw line
        d = smin(d, ellipsoid(m, (0.05, 0.105, -0.06), (0.02, 0.014, 0.022)), 0.022)                          # cheek bones
        d = smin(d, cone(m, (0.006, 0.152, -0.09), (0.052, 0.15, -0.066), 0.009, 0.007), 0.02)                 # brow
        d = smax(d, -(length((m - v(0.032, 0.129, -0.1)) * v(0.8, 1.15 / s_eye, 0.9)) - (0.0165 * s_eye + g * 0.003)), 0.014)  # sockets
        if g:
            d = smax(d, -ellipsoid(m, (0.062, 0.075, -0.066), (0.014 + g * 0.004, 0.024, 0.026)), 0.022)                # hollow cheeks
        d = smin(d, smin(cone(h, (0, 0.139, -0.092), (0, 0.1, -0.114), 0.0075, 0.0115), ellipsoid(m, (0.011, 0.096, -0.104), (0.0085, 0.0075, 0.01)), 0.008), 0.012)
        mouth_y = 0.066 - self.jaw * 0.12
        d = smin(d, ellipsoid(h, (0, mouth_y, -0.086), (0.024, 0.0115, 0.0125)), 0.012)
        gape = 0.0035 + self.jaw * 0.2
        d = smax(d, -ellipsoid(h, (0, mouth_y - gape * 0.4, -0.099), (0.021, gape, 0.02 + self.jaw * 0.25)), 0.004)
        ear = smax(ellipsoid(m, (0.08, 0.122, 0.01), (0.011, 0.031, 0.02)), -ellipsoid(m, (0.09, 0.124, 0.004), (0.008, 0.02, 0.011)), 0.004)
        d = smin(d, ear, 0.008)
        return d, length(m - v(0.031, 0.1285, -0.0735 - (s_eye - 1) * 0.006)) - 0.0145 * s_eye

    def hair_shape(self, h, m, y0, p):
        style = self.hair
        if style == "none":
            return np.full(len(h), 9.0, f32)
        shell = ellipsoid(h, (0, 0.17, 0.018), (0.083, 0.104, 0.1))
        strand = np.sin(np.arctan2(h[:, 0], h[:, 2]) * 34 + wobble(h, 40) * 2) * 0.0024 + wobble(h, 55, 3) * 0.004
        line = h[:, 1] - 0.187 + np.clip(h[:, 2] + 0.05, 0, 0.1) * 1.15 + np.abs(h[:, 0]) * 0.1    # hairline: high in front, low behind
        d = smax(shell - strand, -line, 0.012)
        if style == "patchy":
            d = smax(d, -(wobble(h, 26, 6) * 0.03 + 0.004), 0.006)
        if style == "long":
            drape = cone(h, (0, 0.18, 0.03), (0.01, -0.1, 0.075), 0.088, 0.062, (v(0, 0, 1), 0.62))
            side_ = cone(m, (0.068, 0.17, -0.002), (0.083, -0.05, 0.0), 0.026, 0.014)
            jag = h[:, 1] + 0.085 + np.sin(np.arctan2(h[:, 0], h[:, 2]) * 11) * 0.03
            d = smin(d, smax(smin(drape, side_, 0.03) - strand * 1.8, -jag, 0.01), 0.02)
            d = smax(d, -(ellipsoid(h, (0, 0.1, -0.12), (0.062, 0.09, 0.09))), 0.01)
        if style == "wild":        # hasn't seen a comb since the world ended
            a, b = np.arctan2(h[:, 0], h[:, 2] - 0.02), np.arctan2(h[:, 1] - 0.17, length(h[:, [0, 2]]))
            tuft = (np.abs(np.sin(a * 5.5 + np.sin(b * 6))) ** 0.7 * np.abs(np.cos(b * 5 + a)) ** 0.5) * 0.045 + wobble(h, 45, 7) * 0.02
            mop = ellipsoid(h, (0, 0.185, 0.03), (0.092, 0.108, 0.105)) - tuft
            d = np.minimum(d, smax(mop, -(line + 0.004), 0.008))
        if style == "old":         # bald on top, a white fringe and a beard down to the chest
            d = smax(d, h[:, 1] - 0.185, 0.012)
            d = np.minimum(d, cone(m, (0.018, 0.157, -0.103), (0.05, 0.155, -0.082), 0.0075, 0.006) - strand)
        if style in ("old", "long_beard"):
            beard = smax(ellipsoid(h, (0, 0.05, -0.045), (0.066, 0.06, 0.066)) - strand * 1.5, h[:, 1] - 0.085 - np.abs(h[:, 0]) * 0.45, 0.008)
            tail = cone(h, (0, 0.03, -0.075), (0.008, -0.13, -0.1), 0.055, 0.016, (v(0, 0, 1), 0.7)) - strand * 2.2
            beard = smin(beard, tail, 0.03)
            d = np.minimum(d, smax(beard, -ellipsoid(h, (0, 0.066, -0.104), (0.022, 0.009, 0.03)), 0.004))
        if style == "beard":
            beard = smax(ellipsoid(h, (0, 0.05, -0.04), (0.064, 0.058, 0.062)) - strand, h[:, 1] - 0.079 - np.abs(h[:, 0]) * 0.45, 0.008)
            d = np.minimum(d, smax(beard, -ellipsoid(h, (0, 0.066, -0.104), (0.022, 0.009, 0.03)), 0.004))
        return d

    def cap_shape(self, h):
        """Knitted beanie."""
        rib = np.sin(np.arctan2(h[:, 0], h[:, 2] - 0.015) * 44) * 0.0016
        dome = smax(ellipsoid(h, (0, 0.176, 0.016), (0.089, 0.113, 0.106)) - rib, -(h[:, 1] - 0.168 + h[:, 2] * 0.16), 0.008)
        q = (h - v(0, 0.178, 0.016)) @ rot("x", -0.16)
        band = smax(np.abs(ellipsoid(q, (0, 0.0, 0), (0.09, 0.2, 0.106))) - 0.007, np.abs(q[:, 1]) - 0.021, 0.008) - rib
        return smin(dome, band, 0.004)

    def equipment(self, p, m, g, a, out):
        """The survivor's kit: collar, backpack with bedroll, belt, holster, knee pads, gloves."""
        y0 = self.hip - 0.95
        fold = wobble(p, 45, 8) * 0.004
        collar = torus((p - v(0, self.head_y - 0.012, 0.012)) @ rot("x", 0.22), (0, 0, 0), 1, 0.072, 0.02)
        placket = box(p, (0, 1.26 + y0, -0.128), (0.012, 0.25, 0.02), 0.008)
        pockets = box(m, (0.075, 1.42 + y0, -0.118), (0.042, 0.045, 0.02), 0.012, rot("y", -0.25))
        flaps = box(m, (0.075, 1.458 + y0, -0.124), (0.045, 0.013, 0.021), 0.007, rot("y", -0.25))
        out[TOP] = smin(out[TOP], smin(collar, np.minimum(pockets, flaps), 0.005), 0.012)
        out[TOP] = smin(out[TOP], smax(placket, out[TOP] - 0.006, 0.004), 0.004)
        pack = box(p, (0, 1.33 + y0, 0.215), (0.148, 0.2, 0.082), 0.05) - fold * 1.4
        lid = box(p, (0, 1.515 + y0, 0.205), (0.155, 0.045, 0.1), 0.04) - fold
        pouch = box(p, (0, 1.24 + y0, 0.305), (0.105, 0.09, 0.034), 0.028) - fold
        side_p = box(m, (0.158, 1.22 + y0, 0.205), (0.026, 0.08, 0.055), 0.024) - fold
        straps = np.minimum(box(m, (0.082, 1.38 + y0, 0.3), (0.012, 0.16, 0.012), 0.005), box(m, (0.082, 1.235 + y0, 0.338), (0.011, 0.1, 0.008), 0.004))
        rolled = cylinder(p, (0, 1.615 + y0, 0.215), 0, 0.066, 0.19, 0.02) - np.sin(np.hypot(p[:, 1] - 1.615 - y0, p[:, 2] - 0.215) * 380) * 0.002 * (np.abs(p[:, 0]) > 0.165)
        ties = torus(m, (0.1, 1.615 + y0, 0.215), 0, 0.068, 0.007)
        shoulder_strap = np.abs(smin(out[TOP], out[TOP], 0)) - 0.011
        shoulder_strap = smax(shoulder_strap, np.abs(m[:, 0] - 0.105 - (p[:, 1] - 1.4 - y0) * 0.02) - 0.024, 0.006)
        shoulder_strap = np.maximum(shoulder_strap, -(p[:, 1] - 1.2 - y0))
        belt = np.abs(smin(out[BOTTOM], out[TOP], 0.02)) - 0.012
        belt = np.maximum(belt, np.abs(p[:, 1] - 0.985 - y0) - 0.021)
        buckle = box(p, (0, 0.985 + y0, -0.137), (0.028, 0.02, 0.012), 0.005)
        pouches = np.minimum(box(p, (-0.13, 0.965 + y0, -0.085), (0.036, 0.045, 0.028), 0.01, rot("y", 0.75)), box(p, (-0.17, 0.96 + y0, 0.0), (0.024, 0.05, 0.04), 0.01))
        right = np.where(p[:, 0:1] > 0, g, g + 9)
        holster = smin(box(right, (0.098, -0.13, -0.005), (0.018, 0.085, 0.036), 0.012), box(right, (0.112, -0.05, 0.005), (0.013, 0.04, 0.02), 0.008), 0.01)
        holster = np.minimum(holster, np.maximum(np.abs(length(right[:, [0, 2]]) - 0.092) - 0.007, np.abs(right[:, 1] + 0.16) - 0.013))
        pads = smax(ellipsoid(g, (0, -self.thigh + 0.005, -0.035), (0.052, 0.078, 0.052)), g[:, 2] + 0.018, 0.01)
        cargo = box(g, (0.083, -0.24, 0.0), (0.017, 0.07, 0.052), 0.012) - fold * 0.5
        out[BOTTOM] = smin(out[BOTTOM], cargo, 0.01)
        wrist = -self.upper - 0.265
        glove = np.maximum(self.hand(a, wrist, 1) - 0.0035, a[:, 1] - wrist + 0.0)
        glove = np.maximum(glove, -(a[:, 1] - wrist + 0.105))       # fingerless
        gear = [out[GEAR], pack, lid, pouch, side_p, straps, rolled, ties, shoulder_strap, belt, buckle, pouches, holster, pads, glove]
        out[GEAR] = np.min(np.stack(gear), 0)
        # Kit shades for the shader: 0 leather, 0.33 black nylon, 0.66 canvas, 1 wool.
        shade = v(0.0, .66, .66, .66, .55, .33, 1.0, .33, .33, .15, .33, .33, .33, .33, .2)
        self.kit = shade[np.argmin(np.stack(gear), 0)]

    # ------------------------------------------------------------ mesh building

    def field(self, p):
        r = self.regions(p)
        return np.min(np.stack(list(r.values())), 0)

    def joints(self):
        s = self
        return {"hips": [0, s.hip, 0], "spine": [0, s.spine, 0], "head": [0, s.neck, 0],
                "arm": [s.shoulder[0], s.shoulder[1], 0], "forearm": [0, -s.upper, 0], "hand": [0, -s.upper - 0.265 - 0.07, 0],
                "thigh": [s.thigh_at[0], s.thigh_at[1], 0], "shin": [0, -s.thigh, 0]}

    def segments(self):
        """(bone, start, end, radius) in the bind pose, for skin weights."""
        s, segs = self, []
        ra, rl = rot("z", ARM_OUT), rot("z", LEG_OUT)
        hip, top = s.hip, s.hip + s.spine
        segs += [("hips", v(-0.05, hip - 0.03, 0), v(0.05, hip - 0.03, 0), 0.12), ("spine", v(0, top + 0.12, 0), v(0, top + 0.47, 0), 0.13),
                 ("spine", v(-0.1, top + 0.45, 0), v(0.1, top + 0.45, 0), 0.075), ("head", v(0, s.head_y + 0.07, 0), v(0, s.head_y + 0.2, 0), 0.08)]
        for tag, sx in (("l", -1), ("r", 1)):
            flip = v(sx, 1, 1)
            A = lambda y: (ra @ v(0, y, 0) + s.sh) * flip
            L = lambda y: (rl @ v(0, y, 0) + s.th) * flip
            segs += [("arm_" + tag, A(-0.03), A(-s.upper + 0.03), 0.05), ("forearm_" + tag, A(-s.upper - 0.03), A(-s.upper - 0.42), 0.04),
                     ("thigh_" + tag, L(-0.06), L(-s.thigh + 0.04), 0.075), ("shin_" + tag, L(-s.thigh - 0.04), L(-s.thigh - 0.4), 0.055)]
        return segs

    def skin(self, p, region):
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
        near = dist.min(1, keepdims=True)
        w = np.clip(1 - (dist - near) / 0.07, 0, 1) ** 2
        y0 = self.hip - 0.95
        rigid = (region == GEAR) & (p[:, 1] > 1.1 + y0) & (np.abs(p[:, 0]) < 0.3) & (p[:, 1] < self.head_y + 0.05)
        w[rigid] = np.eye(len(BONES))[BONES.index("spine")]
        headish = ((region == HAIR) | (region == EYE)) | ((region == GEAR) & (p[:, 1] >= self.head_y + 0.05)) & (np.abs(p[:, 0]) < (0.26 if self.hat else 0.2))
        w[headish] = np.eye(len(BONES))[BONES.index("head")]
        order = np.argsort(-w, 1)[:, :4]
        top = np.take_along_axis(w, order, 1)
        return order.astype(np.int32), (top / top.sum(1, keepdims=True)).astype(f32)

    def build(self, cell=0.0085):
        reach = 0.2 + np.sin(ARM_OUT) * (self.upper + 0.47) * 1.02 + 0.02
        verts, tris, normals = mesh(self.field, (-reach, -0.02, -0.26 - self.belly - 0.05), (reach, self.head_y + 0.31 * self.head, 0.38), cell)
        r = self.regions(verts)
        d = np.stack([r[i] for i in range(6)], 1)
        region = d.argmin(1)
        soft = np.exp(-(d - d.min(1, keepdims=True)) / 0.0025)
        soft /= soft.sum(1, keepdims=True)
        colors = soft[:, :4].astype(f32)
        ao = occlusion(self.field, verts, normals, 0.13)
        custom = np.stack([ao, self.gore(verts, region), (region == EYE).astype(f32), self.iris(verts)], 1)
        bones, weights = self.skin(verts, region)
        uvs = None
        main = export.surface("body", verts, tris, normals, self.tris, colors, custom, bones, weights, uvs, lods=(0.45, 0.16))
        far = self.pose_far(verts, normals, bones, weights)
        far_s = export.surface("far", far[0], tris, far[1], 420, colors, custom, lods=())
        export.write(self.name, [main, far_s], {"joints": self.joints(), "arm_out": ARM_OUT, "leg_out": LEG_OUT, "bones": BONES})

    def iris(self, p):
        """Distance from the middle of the pupil, 1 = one iris away."""
        h = (p - v(0, self.head_y, -self.hump * 0.4)) / self.head
        return np.clip(np.hypot(np.abs(h[:, 0]) - 0.0305, h[:, 1] - 0.127) / (0.012 * self.eye), 0, 1).astype(f32)

    def gore(self, p, region):
        if self.living:       # leather boots, black frames, straw hats in the accent colour
            head = p[:, 1] - self.head_y
            return np.where(head < 0, 0.0, np.where((head > 0.16) & (self.hat is not None), 1.0, 0.33)).astype(f32)
        if self.gear:
            self.regions(p)
            return np.where(p[:, 1] > self.head_y + 0.06, 1.0, self.kit).astype(f32)      # kit shade instead of gore
        y0 = self.hip - 0.95
        q = p - v(0, self.head_y, 0)
        d = [length((q - v(0, 0.045, -0.09)) * v(1, 0.75, 1)) - 0.045, length((q - v(0.01, -0.08, -0.1)) * v(1.1, 0.7, 0.6)) - 0.05]
        a = self.arm_local(p * v(1, 1, 1))
        b = self.arm_local(p * v(-1, 1, 1))
        d += [length(a - v(0, -self.upper - 0.36, 0)) - 0.09, length(b - v(0, -self.upper - 0.38, 0)) - 0.06]
        if self.gash:
            d.append(length(p - v(0.09, 1.2 + y0, -0.11 - self.belly)) - 0.115)
        d = np.min(np.stack(d), 0) + wobble(p, 60, 9) * 0.02
        return np.clip(0.5 - d / 0.04, 0, 1).astype(f32)

    def pose_far(self, p, n, bones, weights):
        """Static reaching pose for distant zombies."""
        s = self
        pose = {"spine": rot("x", -0.35)}
        out, outn = np.zeros_like(p), np.zeros_like(n)
        for i, b in enumerate(BONES):
            w = np.where(bones == i, weights, 0).sum(1)[:, None]
            if not w.any():
                continue
            q, m = p, n
            sx = -1 if b.endswith("_l") else 1
            if b.startswith(("arm", "forearm")):
                root = s.sh * v(sx, 1, 1)
                r = rot("x", 1.55) @ rot("z", ARM_OUT * -sx)
                q, m = (q - root) @ r.T + root, m @ r.T
            if not b.startswith(("thigh", "shin", "hips")):
                root = v(0, s.hip + s.spine, 0)
                q, m = (q - root) @ pose["spine"].T + root, m @ pose["spine"].T
            out += q * w
            outn += m * w
        return out.astype(f32), (outn / np.maximum(length(outn)[:, None], 1e-6)).astype(f32)


ZOMBIE = dict(hip=0.9, neck=0.6, shoulder=(0.195, 0.49), thigh_at=(0.1, -0.04), thigh=0.42, gaunt=0.7, jaw=0.05)
BODIES = [
    Body("survivor", gear=True, cap=True, hair="beard", tris=16000, fat=1.04),
    Body("npc_bd", living=True, eye=1.55, hair="wild", sleeve="short", fat=0.93, jaw=0.02, gaunt=0.35, limb=0.94, tris=11000),
    Body("npc_affy", living=True, hair="long_beard", hat="straw", overalls=True, sleeve="none", belly=0.075, fat=1.14, limb=1.08, hands=1.08, tris=13000),
    Body("npc_old_man", living=True, hair="old", glasses=True, sleeve="long", hump=0.05, fat=0.98, belly=0.03, limb=0.92, neck=0.59, head=1.03, tris=13000),
    Body("zombie_man", **ZOMBIE, sleeve="torn", tear=1.0, hair="patchy", gash=True, tris=7000),
    Body("zombie_woman", **{**ZOMBIE, "shoulder": (0.175, 0.48)}, sleeve="short", tear=0.6, hair="long", female=True, fat=0.88, limb=0.86, head=0.95, tris=7000),
    Body("zombie_hoodie", **ZOMBIE, sleeve="long", hood=True, hair="none", fat=1.12, belly=0.05, limb=1.1, tris=7000),
    Body("zombie_runner", **{**ZOMBIE, "jaw": 0.09, "gaunt": 1.0}, sleeve="none", tear=1.0, hair="patchy", fat=0.86, limb=0.85, hands=1.12, gash=True, barefoot=True, tris=7000),
    Body("zombie_tank", hip=0.9, neck=0.56, shoulder=(0.3, 0.46), upper=0.32, thigh_at=(0.13, -0.04), thigh=0.42, sleeve="none", tear=1.0, fat=1.5, belly=0.09,
         chest=1.12, limb=1.6, head=0.98, hump=0.06, hair="none", hands=1.5, jaw=0.06, gaunt=0.3, gash=True, tris=9000),
]


def build(b):
    b.build()
