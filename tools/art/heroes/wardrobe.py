"""What each of them wears, after the reference sheets. Every function returns layers (see cloth.py)."""
import numpy as np

from anatomy import bump, loft
from sdf import *

from .cloth import *
from .paint import Layer, fbm, mix, noise, ramp, rgb

BRASS = metal("#c4963c", .34)
GOLD = metal("#e0ae3e", .26, .15)
STEEL = metal("#a9abad", .34, .3)


def edge_line(patch, inset=.0):
    """For fabric(lines=...): distance to the rim of a patch."""
    return lambda look: np.abs(patch.flat(look.fit) + inset)


def nearest(*fs):
    return lambda look: np.min(np.stack([g(look) for g in fs]), 0)


# ---------------------------------------------------------------- Affy: mechanic's coveralls

AFFY = dict(color="#343d57", weave=.10, fade=.2, grime=.85, grime_color="#4a3626", ink=.55, stains=(("#15120f", .75, 15, 3), ("#6b4526", .8, 11, 17)))
AFFY_CHEST = Patch([(.065, 1.235), (.165, 1.235), (.17, 1.36), (.065, 1.36)])
AFFY_HIP = Patch([(.03, .80), (.125, .80), (.128, .93), (.028, .93)], "back")
AFFY_THIGH = Patch([(-.055, -.13 + .16), (.055, -.13 + .16), (.06, .185), (-.06, .185)], "thigh")


def affy(f, s):
    y0, u, y, mx = f.y0, s.upper, f.y, f.ax
    top = shirt_body(f, .015, 1.1, .012, .94)
    top = smin(top, sleeve(f, u + .005, .02, 1.1), .035)
    legs = trousers(f, (.1, .083, .075, .076), .182, .132, 1.05, 1.15, 1.25, .075, 1.03)
    suit = smin(top, legs, .035)
    vee = np.maximum(mx - np.clip(y - 1.335, 0, 1) * .34, f.z)
    suit = smax(suit, -vee, .003)
    suit = smax(suit, -neck_hole(f, .08), .004)
    placket = smax(shell(suit, -.003, .0025), np.maximum(np.abs(f.x + .004) - .014, np.maximum(f.z, y - 1.34)), .0015)
    waist = smax(shell(np.minimum(top, legs), -.004, .0045), np.abs(y - 1.0) - .0175, .003)
    suit = np.minimum(np.minimum(suit, placket), waist)
    lapel = Patch([(.016, 1.36), (.05, 1.47), (.085, 1.455), (.113, 1.495), (.082, 1.565), (.05, 1.575), (.035, 1.47)])
    flaps = lapel.on(f, smin(f.chest - .017, f.arm - .02, .03), .0075, .001)
    coll = standing_collar(f, .05, .086, .34, .05, .0035, -.075, .5)
    pockets = [AFFY_CHEST.on(f, suit, .0035), AFFY_HIP.on(f, suit, .0035), AFFY_THIGH.on(f, suit, .0085, .004, .004)]
    flap = Patch([(-.058, .15), (.058, .15), (.06, .19), (-.06, .19)], "thigh").on(f, suit, .0125, .001)
    pocket_top = np.min(np.stack(pockets + [flap]), 0)

    def seams(look):
        g = look.fit
        return np.min(np.stack([np.abs(AFFY_CHEST.flat(g)), np.abs(AFFY_HIP.flat(g)), np.abs(AFFY_THIGH.flat(g)), np.abs(np.abs(g.y - 1.0) - .0175), np.where((g.y > 1.02) & (g.z > 0), np.abs(g.y - 1.455), 9),
                                np.where(g.g[:, 1] < -.1, np.abs(np.abs(g.gang) - 1.57) * .08, 9), np.where((g.z < 0) & (g.y < 1.34) & (g.y > .9), np.abs(np.abs(g.x + .004) - .014), 9)]), 0)
    cloth_ = fabric(**AFFY, lines=seams)
    out = [Layer(np.minimum(np.minimum(suit, flaps), np.minimum(coll, pocket_top)), cloth_, name="cloth", art="suit")]
    under = smax(f.chest - .005 - .002 * ridge(f.x * 60, y * 9, 4), np.maximum(np.maximum(-neck_hole(f, .115, 0, -.006), 1.25 - y), y - 1.6), .003)
    out.append(Layer(under, fabric("#b8a584", .12, .15, .5, "#8b7a63", stains=(("#7d6a50", .6, 18, 9),)), name="cloth"))
    roll = np.minimum(cuff(f, u - .012, .026, .0315, 1.0), cuff(f, u + .012, .012, .027, 1.0))
    out.append(Layer(roll, fabric("#4c5061", .22, .25, .5, "#33271d", stains=(("#2f2c33", .7, 20, 3),)), name="cloth", art="suit"))
    # braces: straight in front, one strap behind that splits at a leather patch
    face_ = np.minimum(suit, pocket_top)
    behind = np.where(y > 1.33, (mx - (y - 1.33) * .66) / 1.2, mx)
    front_x = np.interp(y, [1.05, 1.35, 1.5], [.140, .172, .163])
    line = np.where(f.z < 0, mx - front_x, behind)
    web = smax(strap(f, face_, line, .0165, .0052, .003), np.maximum(1.045 - y, y - 1.62), .002)
    out.append(Layer(web, fabric("#3f2c20", .25, .2, .35, "#120d09", rough=.7), bind="spine", name="strap"))
    q = f.m - v(.172, 1.345 + y0, 0)
    zf = np.maximum(shell(face_, .004, .0085), f.z)
    frame = np.maximum(np.abs(np.maximum(np.abs(q[:, 0]) - .0195, np.abs(q[:, 1]) - .0155)) - .0032, zf)
    clip = np.maximum(np.maximum(np.abs(f.ax - np.where(f.z < 0, .139, 0)) - .006, np.abs(y - 1.03) - .02), shell(face_, .0, .0078))
    out.append(Layer(np.minimum(frame, clip), STEEL, bind="spine"))
    patch = smax(shell(face_, .002, .0095), np.maximum(np.maximum(np.abs(f.x) * .8 + np.abs(y - 1.345) * .6 - .025, np.abs(y - 1.345) - .028), -f.z), .003)
    out.append(Layer(patch, scuffed("#5a4028", .5, .6), bind="spine"))
    # tools: pens and a screwdriver in the chest pocket, a wrench in the thigh pocket, a rag behind
    for i, (c, x) in enumerate((("#b3372c", -.088), ("#c9762c", -.075), ("#d8d6cf", -.06), ("#8f2f28", -.048))):
        zz = -.138 - .004 * (i % 2)
        pen = np.minimum(cone(f.p, (x, 1.32 + y0, zz + .012), (x - .002, 1.385 + y0, zz + .002), .0042, .0042), 9)
        out.append(Layer(np.maximum(pen, 1.34 + y0 - f.p[:, 1]), rgb(c), .4, bind="spine"))
    g = f.g - v(.098, -s.thigh + .2, -.012)
    left = np.where(f.side < 0, 0, 9)
    wr = extrude(np.minimum(np.maximum(np.abs(g[:, 2]) - .0065, np.abs(g[:, 1]) - .05), np.maximum(np.hypot(g[:, 2], g[:, 1] - .058) - .018, -np.maximum(np.abs(g[:, 2] - .002) - .0065, .056 - g[:, 1]))), g[:, 0], .0032, .001)
    out.append(Layer(wr + left, STEEL, bind="thigh"))
    r = (f.p - v(-.112, .0, .108)) * v(-1, 1, 1)
    sway = np.interp(r[:, 1] - y0, [.68, .8, .95], [.018, .012, 0])
    rag = np.maximum(np.abs(r[:, 0] - sway + .008 * np.sin(r[:, 1] * 30)) - np.interp(r[:, 1] - y0, [.66, .72, .86, .93], [.006, .046, .05, .026]), np.maximum(r[:, 1] - y0 - .945, .655 - r[:, 1] + y0))
    fold = .012 * np.sin(r[:, 0] * 190 + np.sin(r[:, 1] * 24)) + .006
    rag = smax(np.abs(r[:, 2] - fold - np.interp(r[:, 1] - y0, [.66, .8, .95], [.012, .012, .0])) - .0042, rag, .003) * .7
    out.append(Layer(rag, fabric("#a33a34", .15, .25, .5, "#2a0f0c", stains=(("#3a1310", .8, 22, 7),)), bind="hips"))
    shoes, up, q = feet(f, "work", "#4b3626", "#2a2019", "#7d6a4c", None, .7, .5)
    return out + shoes


# ---------------------------------------------------------------- Big Moist: chef's whites

FAT = (("#b5762c", .72, 17, 11), ("#8a4f1e", .55, 26, 23))


def checks(look, col):
    """Kitchen checks: black and white threads crossing."""
    f = look.fit
    u, w = f.gang * .083, f.g[:, 1]
    a, b = np.sin(u * 2 * np.pi / .023) > 0, np.sin(w * 2 * np.pi / .023) > 0
    k = a.astype(f32) + b
    tone = np.where(k == 0, .78, np.where(k == 1, .27, .05))
    return np.repeat(tone[:, None], 3, 1) * v(1, .98, .96)


def moist(f, s):
    y0, u, y, mx = f.y0, s.upper, f.y, f.ax
    white = dict(color="#e6e1d8", weave=.05, fade=.09, ink=.62)
    legs = trousers(f, (.112, .1, .096, .09), .2, .15, 1.05, 1.1, 1.3, .08, 1.05)
    out = [Layer(legs, fabric("#777777", 0, .1, .25, "#2b241c", pattern=checks, ink=.6))]
    coat = shirt_body(f, .016, 1.0, .02, .98)
    hips = loft(y, f.x, f.z, [(.80, .235, .182, 0, .008), (.92, .215, .168, 0, .008), (1.04, .188, .145, 0, .003), (1.12, .172, .13, 0, 0)], 2.4) - .009 * ridge(f.round * 2.6, y * 4, 14)
    tail = smax(np.maximum(hips, np.maximum(y - 1.1, .835 - y)), -(hips + .008), .003)
    tail = np.maximum(tail, np.where(np.abs(f.ang) < 2.0, 1.05 - y, -9))              # tucked under the apron in front
    coat = smin(coat, tail, .012)
    coat = smin(coat, sleeve(f, u + .0, .024, 1.15), .035)
    coat = smax(coat, -neck_hole(f, .076, 0, .012), .004)
    front = Patch([(-.082, 1.0), (.082, 1.0), (.086, 1.49), (-.086, 1.497)], "front", 1, .003)
    coat = np.minimum(coat, front.on(f, coat, .0055, .002))
    coll = standing_collar(f, .088, .083, .22, .034, .0045, -.066, .14)
    breast = Patch([(.15, 1.225), (.222, 1.235), (.225, 1.355), (.15, 1.35)], "front", -1)
    arm_pocket = Patch([(-.03, -.205), (.028, -.205), (.03, -.115), (-.032, -.115)], "arm", -1)
    coat = np.minimum(np.minimum(coat, coll), np.minimum(breast.on(f, coat, .0025), arm_pocket.on(f, coat, .0045)))

    def seams(look):
        g = look.fit
        return np.min(np.stack([np.abs(front.flat(g)), np.abs(breast.flat(g)), np.abs(arm_pocket.flat(g)), np.where(g.z > .03, np.abs(np.abs(g.x)), 9), np.where(g.z > 0, np.abs(g.y - 1.475), 9)]), 0)
    out.append(Layer(coat, fabric(**white, lines=seams, stains=(("#b5762c", .5, 14, 41),)), name="cloth", art="top"))
    out.append(Layer(np.minimum(cuff(f, u - .012, .024, .035, 1.0), cuff(f, u + .012, .013, .031, 1.0)), fabric(**white, stains=(("#b5762c", .4, 20, 43),)), name="cloth", art="top"))
    for i in (0, 1):
        q = f.a - v(.094, -.12, -.01 + i * .017)
        out.append(Layer(cone(q, (0, -.03, 0), (.004, .036 + .004 * i, 0), .0052, .0052) + np.where(f.side < 0, 0, 9), lambda look: (np.where((look.fit.a[:, 1] > -.098)[:, None], v(.09, .08, .08), v(.75, .35, .12)), .35, 0.0), bind="arm"))
    # half apron, wrapped to the back and tied there
    wide = loft(y, f.x, f.z, [(.5, .272, .222, 0, -.006), (.7, .252, .203, 0, -.004), (.9, .234, .186, 0, 0), (1.03, .204, .16, 0, 0), (1.12, .184, .143, 0, 0)], 2.4)
    wide = smin(wide, np.minimum(hips, legs) - .010, .02)
    drape = .011 * ridge(f.round * 2.3 + (1.0 - y) * 1.1, y * 3.2, 15) * ramp(-y, -1.04, -.8) + .009 * ridge((y * .9 + f.x * 1.1) * 21, f.x * 5, 16) * bump(y, .96, .09)
    wide = wide - drape
    gap = np.pi - .30 - np.clip(1.02 - y, 0, 1) * .75
    apron = smax(np.abs(wide) - .0045, np.maximum(np.maximum(y - 1.075, .565 + .006 * np.sin(f.ang * 9) - y), (np.abs(f.ang) - gap) * .2), .004)
    around = np.minimum(wide, coat)
    tie = smax(np.abs(around - .004) - .0075, np.abs(y - 1.055 - .006 * np.sin(f.ang * 3)) - .024, .005) + .005 * (1 - ridge(y * 75 + np.sin(f.ang * 2), f.round * 1.2, 17))
    pocket = smax(np.maximum(wide - .0085, -wide), polygon(f.x, y, rect(.075, .175, .76, .9)) * (f.z < 0) + 9 * (f.z >= 0), .003)
    k = f.p - v(0, 1.045 + y0, .162)
    knot = smin(ellipsoid(k, (0, 0, .012), (.022, .02, .018)), np.minimum(ellipsoid(k, (.032, .006, .006), (.03, .017, .014)), ellipsoid(k, (-.03, .012, .006), (.028, .016, .014))), .006)
    tails = np.minimum(box(k, (.018, -.14, .03), (.018, .13, .0032), .002, rot("x", -.1) @ rot("z", .05)), box(k, (-.014, -.105, .032), (.017, .1, .0032), .002, rot("x", -.12) @ rot("z", -.07))) - .003 * np.sin(k[:, 1] * 50) * np.sin(k[:, 0] * 80)
    dirty = fabric("#e2d3b8", .06, .1, .12, "#8d6a3d", stains=FAT, ink=.6)
    out.append(Layer(np.min(np.stack([apron, pocket]), 0), dirty, bind="apron", art="apron"))
    out.append(Layer(np.min(np.stack([tie, knot, tails]), 0), dirty, bind="hips"))
    # towel stuck through the string at his right hip
    r = (f.p - v(.166, 0, -.152)) * v(-1, 1, 1)
    r = r @ rot("y", .8)
    yy = r[:, 1] - y0
    tw = np.maximum(np.abs(r[:, 0] + .01 - (1.06 - yy) * .05) - np.interp(yy, [.62, .85, 1.0, 1.08], [.036, .034, .022, .026]), np.maximum(yy - 1.095, .63 + r[:, 0] * .35 - yy))
    towel = smax(np.abs(r[:, 2] + .012 + (1.06 - yy) * .03 - .009 * np.sin(r[:, 0] * 150 + np.sin(yy * 14))) - .006, tw, .004) * .75

    def striped(look, col):
        yv = look.p[:, 1] - y0
        red = (np.abs(yv - .69) < .008) | (np.abs(yv - .715) < .004) | (np.abs(yv - .665) < .004) | (np.abs(yv - 1.04) < .007) | (np.abs(yv - 1.02) < .003)
        return np.where(red[:, None], rgb("#b23a37"), col)
    out.append(Layer(towel, fabric("#ddd3c4", .1, .12, .2, "#8d6a3d", pattern=striped, stains=(("#b5762c", .4, 20, 47),)), bind="hips"))
    shoes, up, q = feet(f, "clog", "#1b1a1b", "#0f0e0e", dirt=.2, shine=.28)
    return out + shoes[:2]


# ---------------------------------------------------------------- suits: Rick in white, TDOG in black

def tailored(f, s, c):
    y0, u, y, mx = f.y0, s.upper, f.y, f.ax
    k = s.chest * s.fat
    crease_line = .0022 * np.exp(-(f.g[:, 0] / .004) ** 2) * (f.g[:, 1] < -.12)
    legs = trousers(f, c["legs"], .172 * c["w"], .124 * c["w"], 1.0, .75, c["stack"], c["hem"], 1.06) - crease_line
    band = smax(shell(legs, -.004, .0035), np.abs(y - 1.03) - .02, .002)

    def tlines(look):
        g = look.fit
        return np.min(np.stack([np.where(g.g[:, 1] < -.1, np.abs(np.abs(g.gang) - 1.57) * .08, 9), np.abs(np.abs(g.y - 1.03) - .02), np.where(g.z < 0, np.abs(g.ax - .115 - (g.y - .97) * .45), 9) + 9 * (g.y < .87)]), 0)
    cloth_ = dict(color=c["suit"], weave=.05, fade=c["fade"], grime=c["grime"], grime_color=c["mud"], ink=c["ink"], rough=.8)
    out = [Layer(np.minimum(legs, band), fabric(**cloth_, lines=tlines), art="legs")]
    # shirt, open at the neck
    shirt = f.chest - .008 - torso_folds(f, .55)
    shirt = smax(shirt, 1.0 - y, .004)
    vy = c["open"]
    vee = np.maximum(mx - np.clip(y - vy, 0, 1) * c["vee"] - .002 * np.sin(y * 60), f.z)
    shirt = smax(smax(shirt, -vee, .003), -neck_hole(f, .079), .003)
    placket = smax(shell(shirt, -.003, .003), np.maximum(np.abs(f.x + .003 + np.clip(y - vy, 0, 1) * c["vee"]) - .013, f.z), .001)
    shirt = np.minimum(shirt, placket)
    satin = fabric(c["shirt"], .03, .16, ink=.6, rough=c["sheen"], lines=lambda look: np.where((look.fit.z < 0) & (look.fit.y < vy), np.abs(np.abs(look.fit.x + .003) - .013), 9))
    out.append(Layer(shirt, satin, name="cloth", art="shirt"))
    studs = np.min(np.stack([np.maximum(np.hypot(f.x + .004, y - yy) - .0052, np.maximum(shell(shirt, -.002, .003), f.z)) for yy in np.arange(vy - .02, 1.05, -.075)]), 0)
    out.append(Layer(studs, rgb(c["stud"]), .3, bind="spine"))
    # jacket: padded shoulders, open front, rounded away below the button
    pad = c["pad"]
    tor = f.chest - .021 - .008 * ramp(-y, -1.3, -1.1)
    tor = smin(tor, cone(f.m, (.06, 1.545 + y0, .012), (s.sh[0] + .012, s.sh[1] + .020, .004), .034, .05 * pad), .05)
    skirt = loft(y, f.x, f.z, [(.74, .236 * c["w"], .182 * c["w"], 0, .012), (.86, .222 * c["w"], .17 * c["w"], 0, .009), (1.0, .196 * c["w"], .148 * c["w"], 0, .004), (1.12, .172 * c["w"], .128 * c["w"], 0, 0), (1.26, .14, .095, 0, 0)], 2.4)
    skirt = np.maximum(skirt, np.maximum(y - 1.26, .775 - y))
    coat = smin(tor, skirt, .05) - torso_folds(f, .7) * .8 - .004 * ridge(f.round * 2.2, y * 3, 18) * ramp(-y, -1.05, -.85)
    coat = smax(coat, .775 - y, .005)
    arms = sleeve(f, u + .245, .0235, c["arm_folds"])
    whole = smin(coat, arms, .04)
    lap = c["gap"]
    edge = np.interp(y, [.77, .85, .95, 1.05, 1.12, 1.3, 1.45, 1.6], [lap * 1.9, lap * 1.55, lap * 1.18, lap, lap * .92, lap * .98, .062, .058])
    cutf = np.maximum(mx - edge, f.z)
    whole = smax(whole, -cutf, .004)
    whole = smax(whole, -neck_hole(f, .088, 0, -.004), .004)
    inner = -(coat + .0095)
    whole = np.where(y < 1.08, smax(whole, inner, .003), whole)
    lapel = Patch([(lap * .9, 1.13), (lap * .97 + .012, 1.12), (lap + .052, 1.40), (lap + .058, 1.428), (lap + .034, 1.440), (lap + .043, 1.452), (.115, 1.475), (.1, 1.555), (.066, 1.6), (.052, 1.575), (.057, 1.45), (lap * .94, 1.3)])
    lap_d = np.maximum(lapel.on(f, coat, .0065, .002), -cutf)
    vent = np.maximum(np.abs(f.x) - .0012, np.maximum(y - .95, -f.z))
    whole = smax(whole, -np.maximum(vent, -(whole + .004)), .001)
    flaps = Patch([(.098 * c["w"], .955), (.178 * c["w"], .945), (.18 * c["w"], .985), (.1 * c["w"], .995)])
    chestp = Patch([(.088, 1.335), (.142, 1.345), (.142, 1.362), (.088, 1.352)], "front", -1)
    whole = np.min(np.stack([whole, lap_d, flaps.on(f, coat, .0045), chestp.on(f, coat, .003)]), 0)
    coll = standing_collar(f, .052, c["ring"] + .011, .3, .062, .0045, -.07, .4)

    def jlines(look):
        g = look.fit
        return np.min(np.stack([np.abs(lapel.flat(g)), np.abs(flaps.flat(g)), np.abs(chestp.flat(g)), np.where(g.z > 0, np.abs(g.x), 9), np.where((g.z > .02) & (g.y < 1.4), np.abs(g.ax - .1 + (1.25 - g.y) * .06), 9),
                                np.where(g.a[:, 1] > -.06, np.abs(g.a[:, 1] + .035) + .001, 9) + 9 * (g.ax < s.sh[0] - .01)]), 0)
    out.append(Layer(np.minimum(whole, coll), fabric(**cloth_, lines=jlines), name="cloth", art="coat"))
    knob = np.maximum(np.hypot(f.x - lap * 1.04 - .008, y - 1.085) - .0085, np.maximum(shell(coat, -.002, .005), f.z))
    sleeve_knobs = np.min(np.stack([length(f.a - v(.026, -u - .236 + i * .017, .034 * s.limb + .013)) - .0062 for i in range(4)]), 0)
    out.append(Layer(np.minimum(knob, sleeve_knobs), rgb(c["button"]), .35))
    # shirt collar worn over the lapels, and the shirt's cuffs
    pts = c["collar"]
    wing = Patch(pts, corner=.003)
    base = np.minimum(smin(f.chest - .017, coat, .01), lap_d) if c["over"] else f.chest - .012
    wings = wing.on(f, base, .0075, .004)
    ring = standing_collar(f, .05, c["ring"], .3, .046, .0032, -.062, .42)
    out.append(Layer(np.minimum(wings, ring), fabric(c["shirt"], .03, .12, ink=.5, rough=c["sheen"], lines=edge_line(wing, .004)), name="cloth"))
    out.append(Layer(cuff(f, u + .25, .0145, .0125), fabric(c["shirt"], .03, .1, rough=c["sheen"]), name="cloth"))
    return out, coat, shirt, legs


def rick(f, s):
    c = dict(suit="#ebe7e1", fade=.05, grime=.18, mud="#8d7a63", ink=.55, w=1.0, legs=(.094, .072, .064, .064), stack=.25, hem=.085, open=1.255, vee=.30, ring=.075, shirt="#cc3f79", sheen=.5, stud="#f0c9d8",
             pad=1.0, gap=.072, arm_folds=.95, button="#cfc9bf", over=True, collar=[(.032, 1.50), (.045, 1.565), (.075, 1.575), (.10, 1.53), (.128, 1.435), (.088, 1.445), (.052, 1.415)])
    out, coat, shirt, legs = tailored(f, s, c)
    y, y0 = f.y, f.y0
    loops = np.maximum(np.minimum(np.abs(f.ax - .075), np.abs(f.ax - .14)) - .0045, np.maximum(np.abs(y - 1.03) - .024, shell(legs, .0, .0115)))
    out.append(Layer(loops, rgb("#e2ddd6"), bind="hips"))
    belt = smax(shell(np.minimum(legs, shirt), -.002, .0085), np.abs(y - 1.03) - .0175, .002)
    out.append(Layer(belt, scuffed("#2e1d15", .3, .42), bind="hips"))
    wide = np.minimum(legs, shirt)
    b = np.maximum(np.abs(f.x) - .027, np.abs(y - 1.03) - .019)
    out.append(Layer(np.minimum(np.maximum(np.abs(b) - .0036, np.maximum(shell(wide, .006, .0135), f.z)), np.maximum(np.maximum(np.abs(y - 1.03) - .002, np.abs(f.x) - .024), np.maximum(shell(wide, .006, .0125), f.z))), GOLD, bind="hips"))
    # thin gold chain on the bare chest, rings
    body, _ = s.flesh(f)
    drop = np.hypot(f.x / .070, np.clip((y - 1.535) / .098, -9, 0)) - 1
    links = .0011 * np.sin(np.arctan2(f.x, 1.535 - y) * 62)
    chain = np.maximum(np.hypot(drop * .06, body - .0022) - .0031 - links, np.maximum(f.z, y - 1.56))
    hand = f.a[:, 1] - s.wrist
    ring = lambda z, at: np.maximum(shell(f.hand, -.001, .0028), np.maximum(np.abs(hand + at) - .0034, np.abs(f.a[:, 2] - z) - .011))
    out.append(Layer(np.minimum(chain, np.minimum(ring(.0095, .112), ring(.029, .1))), GOLD))
    d, sole, la, toe, q = shoe(f, "loafer")
    x, yy, z = q.T
    ridge_ = np.maximum(shell(d, -.001, .003), np.abs(np.hypot(x * 1.35, z + .088) - .047) - .0022 + 9 * (z > -.085))
    vamp = np.maximum(shell(d, -.002, .0034), np.maximum(np.abs(z + .066) - .017, .035 - yy))
    out.append(Layer(np.min(np.stack([d, ridge_, vamp]), 0), scuffed("#efebe4", .25, .34), bind="shin"))
    out.append(Layer(sole, scuffed("#26201b", .3, .5), bind="shin"))
    bit = np.maximum(shell(d, .002, .008), np.min(np.stack([np.abs(np.hypot(np.abs(x) - .02, z + .066) - .0088) - .0021, np.maximum(np.abs(z + .066) - .0019, np.abs(x) - .013)]), 0) + 9 * (yy < .035))
    out.append(Layer(bit, GOLD, bind="shin"))
    return out


def tdog(f, s):
    c = dict(suit="#17171b", fade=.22, grime=.12, mud="#3a3129", ink=.6, w=1.13, legs=(.112, .088, .077, .078), stack=.7, hem=.07, open=1.40, vee=.42, ring=.086, shirt="#131214", sheen=.62, stud="#3a3838",
             pad=1.16, gap=.085, arm_folds=1.0, button="#0c0c0d", over=False, collar=[(.012, 1.44), (.03, 1.5), (.048, 1.57), (.078, 1.58), (.09, 1.54), (.092, 1.475), (.05, 1.455)])
    out, coat, shirt, legs = tailored(f, s, c)
    y, y0 = f.y, f.y0
    belt = smax(shell(np.minimum(legs, shirt), -.002, .0095), np.abs(y - 1.03) - .019, .002)
    out.append(Layer(belt, scuffed("#17130f", .3, .35), bind="hips"))
    b = np.stack([f.x, y - 1.03, f.z], 1)
    frame = np.maximum(np.abs(np.maximum(np.abs(b[:, 0]) - .025, np.abs(b[:, 1]) - .017)) - .0036, np.maximum(shell(np.minimum(legs, shirt), .006, .0145), f.z))
    prong = np.maximum(np.maximum(np.abs(b[:, 1]) - .0022, np.abs(b[:, 0]) - .024), np.maximum(shell(np.minimum(legs, shirt), .006, .0135), f.z))
    out.append(Layer(np.minimum(frame, prong), STEEL, bind="hips"))
    shoes, up, q = feet(f, "derby", "#141212", "#0b0a0a", "#0e0d0d", "#141212", .12, .2)
    return out + shoes


# ---------------------------------------------------------------- BD: hoodie, headphones, cargo trousers

def cargo_pocket(f, legs, z0=-.055, z1=.06, y0=.20, y1=.39, deep=.02):
    bag = Patch(rect(z0, z1, y0, y1), "thigh").on(f, legs, deep * .55, .004, deep * .45)
    lid = Patch([(z0 - .004, y1 - .045), (z1 + .004, y1 - .045), (z1 + .005, y1 + .012), (z0 - .005, y1 + .012)], "thigh").on(f, legs, deep + .005, .002)
    return np.minimum(bag, lid)


def cargo_lines(g, z0=-.055, z1=.06, y0=.20, y1=.39):
    q = np.stack([g.g[:, 2], g.g[:, 1] + g.t], 1)
    a = polygon(q[:, 0], q[:, 1], rect(z0, z1, y0, y1))
    b = polygon(q[:, 0], q[:, 1], rect(z0 - .004, z1 + .004, y1 - .045, y1 + .012))
    pleat = np.abs(np.abs(q[:, 0] - (z0 + z1) / 2) - .014) + 9 * ((q[:, 1] < y0) | (q[:, 1] > y1 - .045))
    return np.where(g.g[:, 0] > .02, np.min(np.stack([np.abs(a), np.abs(b), pleat]), 0), 9)


def bd(f, s):
    y0, u, y, mx = f.y0, s.upper, f.y, f.ax
    legs = trousers(f, (.108, .094, .084, .082), .176, .13, 1.0, 1.15, 1.2, .07, 1.05)
    pocket = cargo_pocket(f, legs)

    def plines(look):
        g = look.fit
        return np.min(np.stack([cargo_lines(g), np.where(g.g[:, 1] < -.1, np.abs(np.abs(g.gang) - 1.57) * .085, 9), np.where((g.z < 0) & (g.y > .87), np.abs(g.ax - .115 - (g.y - .97) * .45), 9)]), 0)
    charcoal = fabric("#393437", .12, .2, .35, "#5a4a3a", ink=.6, lines=plines)
    out = [Layer(np.minimum(legs, pocket), charcoal, art="legs")]
    # hoodie, two sizes too big
    base = smin(f.chest - .026, loft(y, f.x, f.z, [(.93, .19, .145, 0, .004), (1.05, .205, .158, 0, 0), (1.2, .2, .152, 0, 0), (1.36, .198, .148, 0, 0)], 2.4), .03)
    body = smax(base - torso_folds(f, 1.5), .945 - y, .01)
    slv = smax(np.maximum(f.arm - .029 - .010 * bump(f.a[:, 1], -u - .13, .09) - sleeve_folds(f, 1.6), f.a[:, 1] - .03), -(f.a[:, 1] + u + .232), .01)
    top = smin(body, slv, .06)
    top = smax(top, -neck_hole(f, .082, 0, .0), .006)
    rib = smax(np.abs(loft(y, f.x, f.z, [(.88, .186, .143, 0, .004), (.97, .2, .155, 0, .004)], 2.4)) - .008 - .0014 * np.cos(f.ang * 95), np.abs(y - .925) - .032, .006)
    wrist = cuff(f, u + .245, .024, .0125 + 0, 0) - .0011 * np.cos(f.aang * 34)
    drop = np.abs(f.a[:, 1] + .075)
    pouch = Patch([(.0, 1.0), (.135, 1.0), (.15, 1.045), (.088, 1.165), (0, 1.165)])
    top = np.minimum(top, pouch.on(f, base - torso_folds(f, 1.5), .012, .004, .008))
    # the hood lies folded on his back and around the neck
    n = f.p - v(0, s.head_y - .075, .012)
    q = n @ rot("x", .42)
    ang = np.arctan2(q[:, 0], q[:, 2])
    roll = np.hypot((np.hypot(q[:, 0], q[:, 2] * .92) - .098) * .92, q[:, 1] * .8 + .012 * np.cos(ang)) - .034 - .006 * np.cos(ang) - .006 * ridge(ang * 2.2, q[:, 1] * 30, 19)
    roll = smax(roll, .003 - np.abs(f.x) - np.where(f.z > -.03, 9, 0), .012)
    bag = ellipsoid(f.p, (0, s.head_y - .118, .125), (.118, .118, .062)) - .007 * ridge((f.x * 1.0) * 24 * np.sign(f.x + 1e-6) + f.p[:, 1] * 24, f.x * 6, 20)
    bag = smax(bag, -ellipsoid(f.p, (0, s.head_y - .02, .098), (.062, .075, .034)), .02)
    hood = smin(roll, bag, .035)
    all_ = smin(top, hood, .012)

    def hlines(look):
        g = look.fit
        return np.min(np.stack([np.abs(pouch.flat(g)), np.where(g.ax > s.sh[0] - .04, np.abs(g.a[:, 1] + .075), 9), np.where((g.z > .08) & (g.p[:, 1] > s.head_y - .24), np.abs(g.x), 9), np.abs(g.y - .958)]), 0)
    fleece = dict(color="#2f4a4c", weave=.14, fade=.2, grime=.25, grime_color="#1c2422", ink=.6, rough=.95)
    out.append(Layer(all_, fabric(**fleece, lines=hlines), name="cloth", art="top"))
    out.append(Layer(np.minimum(rib, wrist), fabric("#2a4345", .1, .15, .2, "#1c2422", ink=.6, rough=.95), name="cloth", art="top"))
    surf = np.minimum(all_, 9)
    line = np.abs(np.hypot(mx - .034 - .006 * np.sin(y * 21) * f.side, surf - .003)) - .0036 - .0006 * np.sin(y * 900)
    cord = np.maximum(line, np.maximum(np.maximum(f.z, y - 1.52), 1.255 + .02 * f.side - y))
    knot = ellipsoid(np.stack([mx - .034 - .006 * np.sin(1.26 * 21) * f.side, y - 1.255 - .02 * f.side, surf - .004], 1), (0, 0, 0), (.0065, .009, .006)) + 9 * (f.z > 0)
    out.append(Layer(np.minimum(cord, knot), fabric("#d9ceb4", .25, .1, .3, "#8c7b5e"), bind="spine"))
    # headphones around the neck
    c = f.m - v(.079, s.head_y - .062, -.092)
    c = c @ rot("y", .62) @ rot("z", -.12)
    cup = cylinder(c, (.012, 0, 0), 0, .043, .013, .007)
    face_ = np.maximum(cylinder(c, (.0265, 0, 0), 0, .034, .0045, .003), -torus(c, (.031, 0, 0), 0, .024, .0016))
    pad = torus(c * v(1, 1, 1), (-.0105, 0, 0), 0, .0315, .0128)
    hp = np.minimum(cup, face_)
    b = (f.p - v(0, s.head_y - .045, .0)) @ rot("x", .38)
    band = np.maximum(np.abs(np.hypot(b[:, 0], b[:, 2] * .86) - .104) - .0045, np.maximum(np.abs(b[:, 1]) - .0125, -b[:, 2] - .055))
    yoke = np.maximum(np.abs(np.hypot(c[:, 1], c[:, 2]) - .047) - .003, np.maximum(np.abs(c[:, 0] - .014) - .006, -c[:, 1] - .01))
    plastic = scuffed("#1d1c1e", .25, .32, "#2a2624")
    out.append(Layer(np.min(np.stack([hp, smax(band, -9, .002), yoke]), 0), plastic, bind="spine"))
    out.append(Layer(pad, scuffed("#121113", .2, .55, "#2a2624"), bind="spine"))
    d, sole, la, toe, q = shoe(f, "sneaker")
    x, yy, z = q.T
    cap = np.maximum(shell(d, -.002, .003), np.maximum(z + .170 + np.abs(x) * .3, -9))
    rand = np.maximum(shell(d, -.002, .0035), yy - .026)
    stripe = np.exp(-((yy - .03) / .002) ** 2)
    out.append(Layer(d, scuffed("#232124", .4, .85, "#6d5b45"), bind="shin"))
    out.append(Layer(np.min(np.stack([sole, cap, rand]), 0), scuffed("#d9d0bd", .75, .7, "#6d5b45"), bind="shin"))
    out.append(Layer(la, scuffed("#ddd4c0", .4, .8), bind="shin"))
    return out


# ---------------------------------------------------------------- Big Bunny Bar: pink armour

PINK, PLUM, WINE = "#c26d84", "#4b3150", "#7b2a55"


def speckle(color, amount=.35, rough=.75, dots="#e0a5a8"):
    """Cloth and leather with the tiny flecks of paint and rust everything of hers has."""
    return dict(color=color, weave=.08, fade=.16, ink=.62, rough=rough, stains=((dots, amount * .8, 40, 51), ("#8d5a3a", amount * .7, 30, 57)))


def patch_picture(f, y0):
    """The white rabbit on her chest: returns colour layers in the plane of the patch."""
    x, y = f.x, f.y - 1.335
    ax = np.abs(x)
    head = np.hypot(x / 1.12, y + .014) - .021
    ears = np.minimum(np.hypot((ax - .0115 - (y - .02) * .12) / .52, (y - .024) / 1.35) - .0145, 9)
    inner = np.hypot((ax - .0115 - (y - .02) * .12) / .3, (y - .023) / 1.15) - .0115
    eyes = np.hypot(ax - .0085, y + .011) - .0021
    nose = np.maximum(np.abs(x) - .0022, np.abs(y + .0165) - .0012)
    mouth = np.abs(np.hypot(ax - .003, y + .0195) - .003) - .0005 + 9 * (y > -.0195)
    whisk = np.maximum(np.minimum(np.abs(y + .015 - (ax - .02) * .12), np.abs(y + .019 + (ax - .02) * .1)) - .0004, np.maximum(.0165 - ax, ax - .028))
    return head, ears, inner, np.min(np.stack([eyes, nose, mouth, whisk]), 0)


def bunny(f, s):
    y0, u, y, mx = f.y0, s.upper, f.y, f.ax
    legs = trousers(f, (.106, .085, .084, .066), .19, .134, 1.12, 1.1, .95, .16, 1.04)
    cargo = cargo_pocket(f, legs, -.05, .052, .18, .34, .018)
    shin_bag = Patch(rect(-.035, .04, -.165, -.04), "thigh").on(f, legs, .013, .003, .006)
    shin_lid = Patch(rect(-.038, .043, -.073, -.031), "thigh").on(f, legs, .021, .002)

    def plines(look):
        g = look.fit
        return np.min(np.stack([cargo_lines(g, -.05, .052, .18, .34), np.where(g.g[:, 1] < -.1, np.abs(np.abs(g.gang) - 1.57) * .085, 9), np.where((g.z < 0) & (g.y > .87), np.abs(g.ax - .115 - (g.y - .97) * .45), 9)]), 0)
    out = [Layer(np.min(np.stack([legs, cargo, shin_bag, shin_lid]), 0), fabric(**speckle(PLUM, .4), lines=plines), art="legs")]
    # shirt
    shirt = smin(shirt_body(f, .012, .9, .008, .98), sleeve(f, u + .01, .015, 1.0), .035)
    vee = np.maximum(mx - np.clip(y - 1.42, 0, 1) * .5, f.z)
    shirt = smax(smax(shirt, -vee, .003), -neck_hole(f, .076), .004)
    wing = Patch([(.012, 1.45), (.034, 1.5), (.045, 1.575), (.075, 1.585), (.095, 1.55), (.1, 1.475), (.058, 1.462)], corner=.003)
    wings = wing.on(f, smin(f.chest - .015, f.arm - .015, .03), .008, .003)
    ring = standing_collar(f, .056, .070, .3, .042, .0035, -.055, .45)
    out.append(Layer(np.min(np.stack([shirt, wings, ring]), 0), fabric(**speckle(WINE, .3), lines=edge_line(wing, .004)), name="cloth", art="top"))
    out.append(Layer(np.minimum(cuff(f, u - .006, .024, .026, 1.0), cuff(f, u + .018, .012, .0225, 1.0)), fabric(**speckle("#b06a85", .3)), name="cloth", art="top"))
    # plate carrier: front and back plate, shoulder pads, cummerbund
    body = smin(f.chest - .016, loft(y, f.x, f.z, [(1.05, .142, .112, 0, 0), (1.2, .146, .118, 0, 0), (1.4, .15, .125, 0, 0)], 2.6), .03)
    plate_pts = [(0, 1.085), (.108, 1.085), (.114, 1.2), (.108, 1.335), (.084, 1.425), (0, 1.425)]
    front, back = Patch(plate_pts, corner=.008), Patch(plate_pts, "back", corner=.008)
    plates = np.minimum(front.on(f, body, .021, .01), back.on(f, body, .019, .01))
    rows = np.maximum(np.abs(np.mod(y - 1.09, .047) - .0235) - .0205, 0)
    plates = plates + .0024 * np.exp(-((np.abs(np.mod(y - 1.09, .047) - .0235) - .0235) / .003) ** 2)
    cumm = smax(shell(body, -.002, .0125), np.maximum(np.abs(y - 1.155) - .048, -9), .004) + .0022 * np.exp(-(np.abs(np.abs(y - 1.155) - .016) / .0025) ** 2)
    pad_line = mx - .098 + (y - 1.45) * .05
    pads = smax(np.maximum(shell(smin(f.chest - .014, f.arm - .015, .03), -.002, .017), np.abs(pad_line) - .029), np.maximum(1.475 - y - .03 * (f.z > 0), y - 1.7), .006)
    pads = pads + .002 * np.exp(-(np.abs(np.abs(pad_line) - .02) / .0022) ** 2)

    def pink_lines(look):
        g = look.fit
        return np.minimum(np.abs(front.flat(g) + .006), np.abs(back.flat(g) + .006))
    out.append(Layer(np.min(np.stack([plates, cumm, pads]), 0), fabric(**speckle(PINK, .5), lines=pink_lines), bind="spine"))
    # webbing from the pads to the plate, with big gold buckles
    webb = smax(np.maximum(shell(np.minimum(body - .012, plates), -.004, .006), np.abs(mx - .0925 + (y - 1.42) * .05) - .0135), np.maximum(1.35 - y, y - 1.49), .002)
    out.append(Layer(webb, fabric("#33213a", .2, .2, ink=.5), bind="spine"))
    surf = np.minimum(plates, np.minimum(webb, pads))
    fr = lambda cx, cy, hw, hh, w=.0036: np.maximum(np.abs(np.maximum(np.abs(mx - cx) - hw, np.abs(y - cy) - hh)) - w, np.maximum(shell(np.minimum(body - .012, plates), .003, .0125), f.z))
    gold = [fr(.0925, 1.452, .02, .0155)]
    # bunny patch
    badge = Patch([(.0, 1.288), (.043, 1.288), (.047, 1.292), (.047, 1.392), (.043, 1.396), (0, 1.396)], corner=.003)

    def picture(look):
        g = look.fit
        head, ears, inner, ink = patch_picture(g, y0)
        col, r, _ = fabric(**speckle("#c47b8d", .4), lines=lambda l: np.abs(badge.flat(l.fit) + .004))(look)
        rim = np.minimum(head, ears)
        col = mix(col, rgb("#3a1f2a"), ramp(.0022 - rim, 0, .0008))
        col = mix(col, rgb("#efe3d6"), ramp(-rim, -.0002, .0006))
        col = mix(col, rgb("#d98a9b"), ramp(-inner, -.0003, .0006) * (head > 0))
        return mix(col, rgb("#2a1a1e"), ramp(-ink, -.0003, .0004)), r, 0.0
    out.append(Layer(badge.on(f, body - .021, .0045, .003), picture, bind="spine"))
    # magazine pouches across the belly
    for x0, x1, c in ((.083, .137, PINK), (.0315, .079, "#4a2f55"), (-.0265, .0275, "#4a2f55"), (-.0785, -.0305, "#4a2f55"), (-.137, -.083, PINK)):
        cx = (x0 + x1) / 2
        turn = -cx * 4.2
        zz = -.158 + abs(cx) ** 2 * 3.6
        q = (f.p - v(cx * 1.02, 1.128 + y0, zz)) @ rot("y", turn)
        w = (x1 - x0) / 2 - .001
        bag = box(q, (0, 0, 0), (w, .05, .019), .007)
        lid = box(q, (0, .035, -.004), (w + .0015, .022, .0215), .006)
        tab = box(q, (0, .012, -.0215), (.006, .02, .0032), .002)
        out.append(Layer(np.minimum(bag, lid), fabric(**speckle(c, .4), lines=lambda look, q0=(cx, zz, turn, w): np.abs(((look.p - v(q0[0] * 1.02, 1.128 + y0, q0[1])) @ rot("y", q0[2]))[:, 1] - .013)), bind="spine"))
        out.append(Layer(tab, fabric("#33213a", .2, .2), bind="spine"))
        gold.append(length(q - v(0, .0, -.0245)) - .0042)
    # belt with buckle, key ring and pouches on the hips
    hipd = np.minimum(legs, shirt)
    belt = smax(shell(hipd, -.002, .011), np.abs(y - 1.012) - .021, .003)
    out.append(Layer(belt, fabric("#38243f", .15, .2, ink=.5, rough=.65), bind="hips"))
    b = np.maximum(np.abs(f.x) - .026, np.abs(y - 1.012) - .023)
    gold.append(np.maximum(np.minimum(np.abs(b) - .004, np.maximum(b + .009, 0) - .0), np.maximum(shell(hipd, .006, .017), f.z)))
    rq = f.p - v(.088, .945 + y0, -.168)
    gold += [torus(rq, (0, .035, 0), 2, .0095, .0026), torus(rq, (0, -.018, 0), 2, .012, .0026), cone(rq, (0, .026, 0), (0, -.004, 0), .0046, .0034)]
    hq = (f.m - v(.196, .955 + y0, .028)) @ rot("y", -.18)
    hip_bag = np.minimum(box(hq, (0, 0, 0), (.026, .062, .046), .009), box(hq, (.003, .038, 0), (.0275, .028, .0485), .008))
    out.append(Layer(hip_bag, fabric(**speckle(PINK, .5), lines=lambda look: np.abs(look.fit.y - .966)), bind="hips"))
    gold.append(length(hq - v(.031, .008, 0)) - .005)
    # drop pouch and its strap on the right thigh
    right = np.where(f.side > 0, 0, 9)
    dq = f.g - v(.112, -s.thigh + .30, -.075)
    dq = dq @ rot("y", .5)
    drop = np.minimum(box(dq, (0, 0, 0), (.021, .068, .038), .008), box(dq, (.003, .046, 0), (.0225, .026, .04), .007))
    out.append(Layer(drop + right, fabric(**speckle("#55385c", .4), lines=lambda look: np.abs((look.fit.g[:, 1] + s.thigh - .32))), bind="thigh"))
    tstrap = smax(shell(legs, -.001, .0065), np.abs(f.g[:, 1] + s.thigh - .29) - .014, .002) + right
    out.append(Layer(tstrap, fabric("#33213a", .2, .2), bind="thigh"))
    gold.append(length(dq - v(.0265, .018, 0)) - .0048 + right)
    # knee pads
    k = f.g + v(0, s.thigh - .004, 0)
    smooth = tube(f, (.106, .085, .084, .066)) - .006
    oval = lambda a, b: ((np.abs(k[:, 0]) / a) ** 3 + (np.abs(k[:, 1]) / b) ** 3 + 1e-9) ** (1 / 3)
    shell_k = smax(np.maximum(smooth - .026 + .012 * oval(.056, .078) ** 2, k[:, 2] + .012), (oval(.056, .078) - 1) * .06, .006)
    rim = smax(np.maximum(smooth - .010, k[:, 2] + .006), (oval(.063, .086) - 1) * .06, .006)
    out.append(Layer(shell_k, scuffed("#c87d8c", .8, .5, "#8d5a3a"), bind="knee"))
    out.append(Layer(rim, fabric(**speckle("#8f4a63", .4)), bind="knee"))
    kstrap = smax(shell(legs, -.002, .0075), np.minimum(np.abs(k[:, 1] - .036) - .011, np.abs(k[:, 1] + .042) - .011), .002)
    out.append(Layer(kstrap, fabric("#33213a", .2, .2), bind="knee"))
    # gloves without fingers
    hand = f.a[:, 1] - s.wrist
    glove = smax(np.maximum(f.hand - .0042, hand - .03), -.108 - hand, .002)
    band = smax(shell(np.minimum(f.hand, f.arm), .0, .0085), np.abs(hand - .02) - .014, .003)
    guard = smax(shell(f.hand, .0, .0085), np.maximum(np.abs(hand + .082) - .013, np.maximum(-f.a[:, 0], np.abs(f.a[:, 2]) - .037)), .004)
    out.append(Layer(np.minimum(glove, band), fabric(**speckle("#4a2f55", .3), lines=lambda look: np.abs(look.fit.a[:, 1] - s.wrist - .006)), name="glove"))
    out.append(Layer(guard, scuffed("#c26d84", .5, .5), name="glove"))
    gold.append(np.maximum(np.maximum(np.abs(hand - .02) - .008, np.abs(f.a[:, 2]) - .008), np.maximum(shell(np.minimum(f.hand, f.arm), .007, .0115), -f.a[:, 0])))
    # boots
    shoes, up, q = feet(f, "combat", "#b7647a", "#4a2a3c", "#d99aa6", "#c4798b", .7, .5)
    bstrap = smax(shell(up, -.001, .0075), np.abs(q[:, 1] - .2) - .012, .002)
    shoes.append(Layer(bstrap, fabric("#33213a", .2, .2), bind="shin"))
    top_roll = smax(shell(up, -.002, .008), np.abs(q[:, 1] - .242) - .012, .005)
    shoes.append(Layer(top_roll, scuffed("#9c5068", .5, .6), bind="shin"))
    gold.append(np.maximum(np.abs(np.maximum(np.abs(q[:, 1] - .2) - .012, np.abs(q[:, 2] - .008) - .014)) - .0035, np.maximum(shell(up, .005, .0125), -q[:, 0])))
    lace_box = shoes
    d_gold = np.stack(gold)
    out.append(Layer(d_gold.min(0), GOLD, name="metal"))
    return out + shoes
