"""One playable person: flesh, head, hair and clothes put together as layers."""
import numpy as np

from anatomy import bump
from characters import Body
from sdf import *

from .cloth import Fit
from .hair import Locks, hairline
from .sheet import Art
from .paint import Layer, fbm, mix, noise, ramp, rgb


class Hero(Body):
    def __init__(self, name, face, wear, top, **o):
        """`wear(f, hero)` lists the clothes, `top(hero)` prepares hair and hats and returns a function (h, skull, f) -> layers."""
        o = {"living": True, "sleeve": "none", "neck": .572, **o}
        self.neck_w = o.pop("neck_w", 1.0)
        self.arm_hair = o.pop("arm_hair", 0.0)
        self.veins = o.pop("veins", .5)
        super().__init__("npc_" + name, **o)
        self.id, self.face, self.wear, self._head = name, face, wear, top
        self._crown = None
        self.art = Art(self)

    # Coordinates that paint functions ask for.
    def at_head(self, p):
        return self.head_local(p)

    def at_fit(self, p):
        return Fit(self, p)

    def flesh(self, f):
        """Torso with neck and collar bones, arms, hands and shins."""
        s, y0, w = self, f.y0, self.neck_w
        neck = cone(f.p, (0, 1.49 + y0, .024), (0, s.head_y + .075, .008), .064 * w, .0555 * w)
        cord = cone(f.m, (.014, 1.522 + y0, -.034 * w), (.054 * w, s.head_y + .085, .018), .0095, .0105)
        neck = smin(neck, cord, .024)
        if not s.female:
            neck = smin(neck, ellipsoid(f.p, (0, s.head_y - .045, -.043 * w), (.011, .016, .013)), .014)
        d = smin(f.chest, neck, .045)
        d = smin(d, cone(f.m, (.022, 1.513 + y0, -.052), (.14, 1.535 + y0, -.012), .0065, .0060), .02)
        return smin(d, f.arm, .04), neck

    def layers(self, p, part=None):
        s = self
        f = Fit(s, p)
        f.part = part
        body, neck = s.flesh(f)
        skin = np.minimum(smin(np.maximum(body, -(f.a[:, 1] + s.upper + .245)), f.hand, .012), np.maximum(f.leg, np.maximum(f.g[:, 1] + s.thigh + .25, -.375 - s.thigh - f.g[:, 1])))
        out = s.wear(f, s)
        if part != "body":
            h = s.head_local(p)
            skull, ball, teeth = s.face.shape(h)
            f.skull = skull
            skin = smin(skin, skull * s.head, .022)
            out += [Layer(ball * s.head, s.face.paint_eye, bind="head", name="eye", art="face")]
            if s.face.grin:
                out.append(Layer(teeth * s.head, s.face.paint_teeth, bind="head", art="face"))
        else:
            h, f.skull = None, None
        if s._crown is None:
            s._crown = s._head(s)
        out += s._crown(f, h if h is not None else s.head_local(p), f.skull)
        out += [Layer(skin, s.paint_flesh, name="skin", art="face" if part != "hand" else None), Layer(f.nails, s.paint_nails, name="skin")]
        return out

    def paint_flesh(self, look):
        col, rough, _ = self.face.paint_skin(look)
        f = look.fit
        arm = ramp(-f.a[:, 1], .1, .2) * ramp(.09 - np.abs(f.arm), 0, .03)
        warm = rgb(self.face.blush)
        w = f.a[:, 1] - self.wrist
        # knuckles, fingertips and elbows are redder
        red = .5 * bump(w, -.095, .012) + .45 * ramp(-w, .155, .19) + .4 * bump(f.a[:, 1], -self.upper, .035) * (f.a[:, 2] > 0)
        col = mix(col, warm, np.clip(red * arm, 0, 1) * .5)
        if self.veins:
            vein = np.exp(-(np.abs(f.a[:, 2] + .006 + .012 * np.sin(f.a[:, 1] * 38) + .006 * np.sin(f.a[:, 1] * 91)) / .0016) ** 2) * (f.a[:, 0] > 0) * ramp(-f.a[:, 1], self.upper + .06, self.upper + .12)
            col = mix(col, col * v(.86, .9, .98), vein * self.veins)
        if self.arm_hair:
            hairs = ramp(noise(f.a, (1100, 130, 700), 6), .62, .8) * ramp(-f.a[:, 1], self.upper + .02, self.upper + .09) * ramp(f.a[:, 1], self.wrist - .03, self.wrist + .02)
            col = mix(col, rgb(self.face.brow), hairs * self.arm_hair * .5)
        if look.ao is not None:
            col = mix(col, col * v(.62, .45, .42), (1 - look.ao) * .7)
        return col, rough, 0.0

    def paint_nails(self, look):
        col = rgb(self.face.skin) * v(1.06, .97, .95)
        return np.broadcast_to(np.clip(col, 0, 1), (len(look.p), 3)), .35, 0.0
