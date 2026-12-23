"""What people wear on top of their clothes. Every function adds parts to `out` (see Body.regions) and
returns the gear as a list of (distance, shade). Shades: leather, nylon, canvas, the accent colour, steel, bone."""
import numpy as np

from anatomy import bump, crease, step
from sdf import *

LEATHER, NYLON, CANVAS, ACCENT, STEEL = 0.0, 0.25, 0.5, 0.75, 1.0
SKIN, TOP, BOTTOM, HAIR, GEAR, EYE = range(6)


def shell(d, inner, outer):
    """Layer between two distances from a surface."""
    return np.maximum(d - outer, inner - d)


def band(p, y, half):
    return np.abs(p[:, 1] - y) - half


def stitched(d, p, freq=300):
    return d + np.maximum(0, np.sin(p[:, 1] * freq) * np.sin(p[:, 0] * freq)) * .0006


def belt(s, p, body, y, half=.021, shade=LEATHER, buckle=STEEL):
    d = smax(shell(body, -.004, .011), band(p, y, half), .003)
    b = box(p, (0, y, -.122 - s.belly * 1.05 - (s.fat - 1) * .1), (.026, .019, .012), .003)
    b = smax(b, -box(p, (0, y, -.135 - s.belly * 1.05 - (s.fat - 1) * .1), (.018, .011, .02), .002), .001)
    return [(d, shade), (b, buckle)]


def gloves(s, a, hand, fingerless=True, shade=LEATHER):
    w = -s.upper - .265
    cut = w - (.112 if fingerless else .3)
    g = smax(hand - .0032, a[:, 1] - w - .012, .002)
    cuff = smax(np.maximum(hand - .006, a[:, 1] - w - .02), w - .004 - a[:, 1], .002)
    return [(smax(np.minimum(g, cuff), cut - a[:, 1], .001), shade)]


def straps(m, body, x, y0, low, width=.021, shade=NYLON):
    d = shell(body, -.004, .0105)
    d = smax(d, np.abs(m[:, 0] - x) - width, .003)
    return [(np.maximum(d, low + y0 - m[:, 1]), shade)]


# ---------------------------------------------------------------- shared pieces

# ---------------------------------------------------------------- townspeople and the infected

def dungarees(s, p, m, y0, out):
    """Bib and straps of a pair of overalls, a second skin over the shirt."""
    shirt = out[TOP]
    layer = shell(shirt, -.013, .012)
    front = np.maximum(np.abs(p[:, 0]) - .1, np.maximum(np.maximum(p[:, 1] - 1.4 - y0, .9 + y0 - p[:, 1]), p[:, 2] + .02))
    waist = np.maximum(p[:, 1] - 1.12 - y0, .88 + y0 - p[:, 1])
    strap = np.maximum(np.abs(m[:, 0] - .088) - .019, 1.3 + y0 - p[:, 1])
    bib = smax(layer, np.min(np.stack([front, waist, strap]), 0), .004)
    pocket = smax(shell(shirt, .01, .021), np.maximum(np.abs(p[:, 0]) - .05, np.maximum(np.abs(p[:, 1] - 1.29 - y0) - .042, p[:, 2])), .002)
    out[BOTTOM] = np.minimum(smin(out[BOTTOM], bib, .008), pocket) + crease(p[:, 1] * 38 + p[:, 0] * 20 + wobble(p, 14) * 2, 6) * -.0025
    buttons = np.minimum(length(m - v(.088, 1.385 + y0, -.128 - s.belly * .45)) - .011, 9)
    return [(buttons, STEEL)]


def cook(s, p, m, y0, out):
    """Stained apron that lost to the belly, and a towel over the shoulder."""
    body = np.min(np.stack([out[TOP], out[BOTTOM], out[SKIN]]), 0)
    cut = np.maximum(np.maximum(np.abs(p[:, 0]) - .15 + np.clip(p[:, 1] - 1.22 - y0, 0, 1) * .42, p[:, 2] + .0), np.maximum(p[:, 1] - 1.42 - y0, .66 + .2 * s.female + y0 + np.sin(p[:, 0] * 30) * .008 - p[:, 1]))
    apron = smax(shell(body, .002, .015), cut, .004) + crease(p[:, 0] * 34 + p[:, 1] * 9 + wobble(p, 12) * 1.6, 5) * -.0035
    string = smax(shell(body, -.002, .009), np.maximum(band(p, 1.13 + y0, .009), np.abs(p[:, 0]) - .3 + (.09 if s.female else 0)), .002)
    neck = torus((p - v(0, 1.5 + y0, .015)) @ rot("x", .55), (0, 0, 0), 1, .1, .007)
    towel = smax(shell(out[TOP], .003, .018), np.maximum(np.abs(p[:, 0] + .115) - .045, 1.24 + y0 - p[:, 1]), .004) + crease(p[:, 0] * 110, 3) * -.004
    return [(apron, ACCENT), (string, ACCENT), (neck, ACCENT)] + ([(towel, CANVAS)] if not s.female else [])


def riot(s, p, m, g, a, out, y0):
    """What is left of a riot officer: cracked plates that stop bullets."""
    top = out[TOP]
    chest = np.maximum(np.maximum(np.abs(p[:, 0]) - .165 + np.clip(p[:, 1] - 1.4 - y0, 0, 1) * .5, np.abs(p[:, 1] - 1.29 - y0) - .2), -1)
    plate = smax(shell(top, -.008, .03), np.where(np.abs(p[:, 2]) > .02, chest, 1), .01)
    seams = np.minimum(np.abs(np.mod(p[:, 1] - y0, .075) - .037), 9) - .003
    plate = smax(plate, -np.maximum(seams, .02 - top), .002) + np.maximum(0, .01 - np.abs(p[:, 0] * .8 + p[:, 1] - 1.42 - y0 + np.sin(p[:, 1] * 90) * .006)) * .5
    shoulder = smax(np.abs(ellipsoid(a, (.01, -.03, 0), (.094, .11, .092))) - .008, -(a[:, 1] + .12), .004)
    shoulder = smax(shoulder, -(a[:, 0] + .03), .004)
    fore = smax(shell(out["arm"], .008, .022), np.maximum(np.abs(a[:, 1] + s.upper + .13) - .085, -a[:, 0] - .002), .005)
    thigh = smax(shell(out[BOTTOM], -.002, .018), np.maximum(np.abs(g[:, 1] + .2) - .11, g[:, 2] - .01), .006)
    shin = smax(shell(out[BOTTOM], -.002, .018), np.maximum(np.abs(g[:, 1] + s.thigh + .15) - .14, g[:, 2] + .005), .006)
    knee = smax(ellipsoid(g, (0, -s.thigh, -.035), (.062, .07, .05)), g[:, 2] + .02, .004)
    return [(plate, NYLON), (shoulder, NYLON), (fore, NYLON), (thigh, NYLON), (shin, NYLON), (knee, NYLON)] + belt(s, p, np.minimum(top, out[BOTTOM]), .985 + y0, .027, NYLON, STEEL)


def suit(s, p, m, g, a, out, y0):
    """Long purple coat with peaked lapels, a ruffled shirt, flared trousers and more gold than is wise."""
    y = p[:, 1] - y0
    ring = np.arctan2(p[:, 0], p[:, 2])
    from anatomy import loft
    skirt = loft(y, p[:, 0], p[:, 2], [(.6, .262, .215, 0, .012), (.8, .228, .183, 0, .009), (.95, .197, .152, 0, .005), (1.06, .174, .128, 0, .002), (1.12, .16, .116, 0, 0)], 2.3)
    skirt = np.abs(skirt + crease(ring * 4 + .6, 2) * -.009 * np.clip((1.0 - y) * 3, 0, 1)) - .0062
    skirt = smax(skirt, np.maximum(y - 1.1, .64 - y), .004)
    skirt = smax(skirt, -np.maximum(np.abs(p[:, 0]) - np.clip(.94 - y, 0, 1) * .34, p[:, 2]), .004)          # falls open below the button
    waist = bump(y, 1.13, .07) * .009
    out[TOP] = smin(out[TOP] + waist, skirt, .012)
    shin = g[:, 1] + s.thigh
    flare = np.hypot(g[:, 0], g[:, 2] - .012) - .062 - np.clip(-shin - .1, 0, 1) * .15 + crease(np.arctan2(g[:, 0], g[:, 2]) * 3, 3) * -.003
    out[BOTTOM] = smin(out[BOTTOM], smax(flare, np.maximum(shin + .08, -.395 - shin), .006), .012)
    top = out[TOP]
    depth = np.clip((y - 1.1) / .4, 0, 1)
    vee = np.maximum(np.abs(p[:, 0]) - .012 - depth * .062, np.maximum(1.1 - y, p[:, 2]))
    shirt = smax(shell(top, -.004, .006), np.maximum(vee, y - 1.6), .002) + np.maximum(0, np.cos(p[:, 0] * 420)) * -.002
    frill = np.maximum(np.abs(p[:, 0] + np.sin(p[:, 1] * 260) * .007) - .017, np.maximum(p[:, 2], np.abs(y - 1.31) - .16))
    frill = smax(shell(top, .0, .0145 ), frill, .002) + np.cos(p[:, 1] * 330) * .002
    peak = .034 + bump(y, 1.405, .03) * .034 + depth * .014
    lapel = np.maximum(np.maximum(-(np.abs(p[:, 0]) - .012 - depth * .062), np.abs(p[:, 0]) - .012 - depth * .062 - peak), np.maximum(np.maximum(1.1 - y, y - 1.62), p[:, 2] - .02))
    lapel = smax(shell(top, .002, .0145), lapel, .003)
    notch = np.maximum(np.abs(y - 1.452 + m[:, 0] * .3) - .0022, .05 - m[:, 0])
    lapel = smax(lapel, -notch, .001)
    n = p - v(0, s.head_y - .076, .014)
    collar = smax(np.abs(np.hypot(n[:, 0], n[:, 2] * .95) - .079 + n[:, 1] * .45) - .0065, np.maximum(np.abs(n[:, 1]) - .036, .032 - n[:, 1] * .35 - np.abs(n[:, 0]) - np.where(n[:, 2] > 0, 9, 0)), .003)
    gear = [(shirt, "bone"), (frill, "bone"), (lapel, NYLON), (collar, NYLON)]
    # gold: buttons, two chains, a medallion, cuff links and rings
    gold = [np.maximum(length(m[:, :2] - v(.05, 1.075 + y0 - k * .075)[:2]) - .0105, np.maximum(shell(top, .0, .011), p[:, 2])) for k in range(2)]
    for drop, tube in ((.19, .0052), (.13, .0042)):
        path = np.hypot(p[:, 0] / .068, np.clip((y - 1.53) / drop, -9, 0)) - 1
        gold.append(np.maximum(np.hypot(path * .055, top - .0135) - tube - .0012, np.maximum(p[:, 2] - .02, y - 1.6)))
    gold.append(cylinder(p, (0, 1.335 + y0, -.158 * s.chest), 2, .024, .006, .003) + np.maximum(0, .003 - np.abs(length(p[:, :2] - v(0, 1.335 + y0)) - .015)) * .5)
    hand = -s.upper - .265
    gold.append(smax(shell(out["arm"], .008, .024), np.abs(a[:, 1] + s.upper + .236) - .0045, .001))
    gold.append(smax(shell(out["hand"], -.002, .0045), np.abs(a[:, 1] - hand + .103) - .0045, .001))
    gear += [(d, ACCENT) for d in gold]
    square = np.maximum(np.maximum(np.abs(p[:, 0] + .098) - .024, np.abs(y - 1.35 - np.abs(np.sin(p[:, 0] * 160)) * .012) - .012), p[:, 2])
    return gear + [(smax(shell(top, .0, .009), square, .002), "bone")]


def suit_head(s, h, m):
    """Gold-rimmed shades, pushed down the nose just enough to look over them."""
    c = v(.0325, .1215, -.1045)
    q = (m - c) @ rot("y", -.22)
    drop = np.hypot(q[:, 0] / 1.18, (q[:, 1] + np.abs(q[:, 0]) * .1) * 1.05)
    lens = np.maximum(drop - .0212, np.abs(q[:, 2]) - .0056)
    rim = np.hypot(drop - .0238, q[:, 2]) - .0036
    bridge = cone(h, (-.013, .1275, -.1085), (.013, .1275, -.1085), .0034, .0034)
    side = cone(m, (.056, .1265, -.0975), (.0795, .136, .012), .0032, .0032)
    return [(lens, NYLON), (np.min(np.stack([rim, bridge, side]), 0), ACCENT)]


def fluffy(p):
    return wobble(p, 60) * .0045 + wobble(p, 120, 3) * .0025


def santa(s, p, m, g, a, out, y0):
    """Red coat with white fur down the front, round the hem and the cuffs, and a wide black belt."""
    y = p[:, 1] - y0
    coat = smax(np.minimum(out[TOP], out[BOTTOM]) - .012, np.maximum(y - 1.06, .8 - y), .01)      # skirt of the coat over the hips
    out[TOP] = smin(out[TOP], coat, .02)
    top, fur = out[TOP], fluffy(p)
    front = smax(shell(top, -.004, .016) + fur, np.maximum(np.maximum(np.abs(p[:, 0]) - .034, p[:, 2]), y - 1.5), .008)
    hem = smax(shell(top, -.012, .024) + fur, band(p, .822 + y0, .034), .012)
    cuff = smax(shell(out["arm"], .0, .034) + fur, np.maximum(np.abs(a[:, 1] + s.upper + .225) - .032, -.4 - a[:, 1] - s.upper), .012)
    collar = torus((p - v(0, 1.55 + y0, -.004)) @ rot("x", .12), (0, 0, 0), 1, .102, .029) + fur
    strap = smax(shell(top, -.004, .02), band(p, 1.0 + y0, .031), .003)
    q = np.stack([np.abs(p[:, 0]) - .05, np.abs(y - 1.0) - .043], 1)
    frame = np.maximum(q.max(1), -(q.max(1) + .013))
    buckle = smax(shell(top, .012, .03), np.maximum(frame, p[:, 2]), .002)
    return [(front, ACCENT), (hem, ACCENT), (cuff, ACCENT), (collar, ACCENT), (strap, NYLON), (buckle, STEEL)]


def santa_cap(h):
    """The red part: it flops over to one side."""
    dome = smax(ellipsoid(h, (0, .2, .02), (.094, .118, .108)), .19 - h[:, 1] - h[:, 2] * .14, .004)
    fold = smin(cone(h, (0, .27, .025), (.06, .345, .05), .068, .045), cone(h, (.06, .345, .05), (.135, .285, .075), .042, .018), .02)
    return smin(dome, fold, .025) + crease(h[:, 0] * 45 + h[:, 1] * 70 + wobble(h, 20) * 2, 4) * -.004


def santa_hat(s, h, m):
    fur = fluffy(h)
    line = h[:, 1] + h[:, 2] * .14
    trim = smax(shell(ellipsoid(h, (0, .186, .019), (.093, .116, .107)), -.004, .019) + fur, np.abs(line - .204) - .021, .012)
    return [(trim, ACCENT), (ellipsoid(h, (.148, .262, .08), (.031, .031, .031)) + fur * 1.3, ACCENT)]


def riot_head(s, h, m):
    dome = smax(ellipsoid(h, (0, .178, .018), (.105, .125, .128)), -np.maximum(h[:, 1] - .19, -h[:, 2] - .03) - 0, .004)
    shellh = smax(ellipsoid(h, (0, .172, .018), (.105, .128, .128)), -(h[:, 1] - .1 + np.clip(-h[:, 2] + .0, 0, .1) * -1.1), .004)
    hollow = ellipsoid(h, (0, .165, .012), (.088, .112, .108))
    helmet = smax(shellh, -hollow, .003)
    visor = np.maximum(np.abs(ellipsoid(h, (0, .14, .0), (.108, .16, .134))) - .0035, np.maximum(np.maximum(h[:, 1] - .2, .075 - h[:, 1] + h[:, 0] * .6), h[:, 2] + .045))
    crack = np.abs(h[:, 0] * 1.3 - h[:, 1] + .12 + np.sin(h[:, 1] * 130) * .006) - .0022
    visor = np.maximum(visor, -crack)
    guard = np.maximum(shell(hollow, .001, .014), np.maximum(h[:, 1] - .11, np.maximum(-.01 - h[:, 1], -h[:, 2] + .03)))
    return [(helmet, NYLON), (visor, STEEL), (guard, NYLON)]


def foreman(s, p, m, g, a, out, y0):
    """The mill's foreman: hi-vis vest stretched over the bulk, chains, a length of rebar through the shoulder."""
    top = out[TOP]
    vest = np.maximum(np.maximum(1.02 + y0 - p[:, 1], -(length(a - v(0, -.02, 0)) - .13)), -np.maximum(np.abs(p[:, 0]) - .05, p[:, 2]))
    vest = smax(shell(top, -.006, .012), vest, .005) + crease(p[:, 1] * 36 + p[:, 0] * 14 + wobble(p, 14) * 2, 5) * -.004
    tape = smax(shell(top, .008, .0165), np.minimum(band(p, 1.12 + y0, .024), np.maximum(np.abs(m[:, 0] - .15) - .024, 1.1 + y0 - p[:, 1])), .002)
    tape = np.maximum(tape, vest - .006)
    bars = np.min(np.stack([cone(p, q, r, .011, .011) for q, r in (((.2, 1.3 + y0, -.3), (.27, 1.62 + y0, .28)), ((-.02, 1.2 + y0, .1), (-.12, 1.52 + y0, .42)), ((-.25, 1.35 + y0, .05), (-.36, 1.68 + y0, .3)))]), 0)
    bars = bars + np.maximum(0, np.cos((p[:, 1] + p[:, 2]) * 330)) * .0018
    link = np.abs(np.mod(p[:, 0] / .04, 1) - .5) * .04
    sag = p[:, 1] - 1.0 - y0 + np.abs(p[:, 0]) * .05
    chain = np.maximum(np.hypot(np.hypot(np.maximum(link - .007, 0), sag) - .013, top - .022) - .006, np.abs(p[:, 0]) - .3)
    return [(vest, ACCENT), (tape, STEEL), (bars, STEEL), (chain, STEEL)]


def hard_hat(s, h, m):
    dome = smax(ellipsoid(h, (0, .19, .012), (.1, .105, .118)), -(h[:, 1] - .19), .004) + bump(h[:, 0], 0, .01) * -.006
    brim = np.maximum(np.abs(h[:, 1] - .19 + np.clip(-h[:, 2] - .08, 0, 1) * .3) - .0045, np.hypot(h[:, 0] * 1.06, (h[:, 2] - np.where(h[:, 2] < 0, -.022, .0))) - .122)
    dent = ellipsoid(h, (-.06, .28, -.03), (.04, .04, .045))
    return [(smax(np.minimum(dome, brim), -dent, .006), ACCENT)]


def straw_hat(s, h, m):
    """Wide, tired brim and a dented crown."""
    a = np.arctan2(h[:, 0], h[:, 2])
    r = length(h[:, [0, 2]] - np.array([0, .012], f32))
    weave = np.sin(r * 620) * .001 + np.sin(a * 70) * np.cos(r * 620) * .0007
    droop = .198 - np.clip(r - .09, 0, 1) * .12 + np.sin(a * 2 + .6) * .09 * np.clip(r - .09, 0, 1) + np.sin(a * 5) * .03 * np.clip(r - .12, 0, 1)
    brim = np.maximum(np.abs(h[:, 1] - droop) - .0038, r - .205 - np.sin(a * 7) * .006 - np.sin(a * 23) * .004)
    crown = smax(ellipsoid(h, (0, .2, .012), (.093, .125, .11)), -(h[:, 1] - .19), .003)
    crown = smax(crown, -ellipsoid(h, (0, .35, 0), (.028, .045, .088)), .012)
    ribbon = np.maximum(np.abs(ellipsoid(h, (0, .2, .012), (.0955, .4, .112))) - .003, np.abs(h[:, 1] - .213) - .012)
    return [(np.minimum(smin(brim, crown, .005) - weave, 9), ACCENT), (ribbon, LEATHER)]


def spectacles(s, h, m):
    rim = torus((m - v(.0315, .127, -.1015)) @ rot("x", np.pi / 2), (0, 0, 0), 1, .0195, .0034)
    bridge = cone(h, (-.012, .131, -.1055), (.012, .131, -.1055), .003, .003)
    side = cone(m, (.051, .129, -.098), (.0785, .136, .012), .0032, .0032)
    return [(np.min(np.stack([rim, bridge, side]), 0), NYLON)]


def bandana(s, h, m):
    wrap = np.maximum(shell(ellipsoid(h, (0, .176, .017), (.0835, .107, .1025)), -.004, .0025), .172 - h[:, 1] - h[:, 2] * -.12) + crease(np.arctan2(h[:, 0], h[:, 2]) * 4 + h[:, 1] * 60, 5) * -.002
    knot = np.min(np.stack([ellipsoid(h, (0, .16, .118), (.018, .013, .012)), cone(h, (0, .158, .12), (-.03, .09, .14), .01, .005), cone(h, (0, .158, .12), (.026, .1, .145), .01, .005)]), 0)
    return [(wrap, ACCENT), (knot, ACCENT)]


def bunny_ears(s, h, m):
    """A headband with two tall ears, one of them bent, and hoops in her own."""
    skull = ellipsoid(h, (0, .178, .018), (.0925, .1125, .1085))
    band_ = smax(np.abs(skull) - .0045, np.maximum(np.abs(h[:, 2] - .002) - .008, .15 - h[:, 1]), .002)
    right = np.minimum(cone(h, (.038, .283, .002), (.05, .37, .006), .021, .025, (v(0, 0, 1), .38)), cone(h, (.05, .37, .006), (.056, .44, .012), .025, .009, (v(0, 0, 1), .38)))
    left = np.minimum(cone(h, (-.038, .283, .002), (-.05, .365, .004), .021, .025, (v(0, 0, 1), .38)), cone(h, (-.05, .365, .004), (-.098, .392, -.018), .024, .01, (v(0, 0, 1), .45)))
    ears = smin(right, left, .003)
    hollow = np.minimum(cone(h, (.04, .3, -.012), (.052, .405, -.006), .009, .01), cone(h, (-.04, .3, -.012), (-.05, .36, -.009), .009, .011))
    hoop = torus(m, (.088, .073, .006), 0, .02, .0022)
    return [(band_, NYLON), (smax(ears, -hollow, .003), ACCENT), (hoop, STEEL)]


BODY = {"riot": riot, "foreman": foreman, "santa": santa, "suit": suit}
HEAD = {"riot": riot_head, "suit": suit_head, "foreman": hard_hat,
        "straw": straw_hat, "glasses": spectacles, "bandana": bandana, "bunny_ears": bunny_ears, "santa_hat": santa_hat}
