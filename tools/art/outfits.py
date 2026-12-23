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


# ---------------------------------------------------------------- the four classes

def gunner(s, p, m, g, a, out, y0):
    """Plate carrier with full magazine pouches, helmet and headset."""
    top, body = out[TOP], np.minimum(out[TOP], out[BOTTOM])
    front = np.maximum(np.maximum(np.abs(p[:, 0]) - .128 + np.clip(p[:, 1] - 1.38 - y0, 0, 1) * .45, np.abs(p[:, 1] - 1.31 - y0) - .158), np.where(np.abs(p[:, 2]) > .03, -1, 1) * .02)
    plate = smax(shell(top, -.01, .03), front, .012)
    edge = smax(shell(top, .02, .034), np.abs(front + .006) - .003, .001)
    side = smax(smax(shell(top, -.005, .016), band(p, 1.235 + y0, .066), .004), .11 - np.abs(p[:, 0]), .004) + np.maximum(0, np.cos(p[:, 1] * 230)) * .0018
    molle = smax(shell(top, .026, .0335), np.maximum(np.abs(np.mod(p[:, 1] - y0, .034) - .017) - .0065, np.maximum(front + .012, 1.335 + y0 - p[:, 1])), .001)
    gear = [(plate, CANVAS), (edge, NYLON), (side, NYLON), (molle, NYLON)]
    for x in (-.078, 0.0, .078):       # magazines
        c = (x, 1.232 + y0, -.174)
        pouch = box(p, c, (.034, .054, .017), .006) + crease(p[:, 1] * 130, 6) * -.0012
        mag = box(p, (x, 1.302 + y0, -.174), (.025, .03, .0105), .003) + np.maximum(0, np.cos(p[:, 0] * 520)) * .001
        gear += [(pouch, CANVAS), (np.maximum(np.abs(pouch) - .0022, band(p, 1.262 + y0, .006)), NYLON), (mag, STEEL * .97)]
    radio = np.minimum(box(p, (-.105, 1.405 + y0, -.128), (.021, .042, .015), .004, rot("y", .3)), cone(p, (-.118, 1.44 + y0, -.125), (-.13, 1.58 + y0, -.1), .0055, .0048))
    tag = box(p, (.05, 1.405 + y0, -.156), (.038, .017, .012), .003, rot("y", -.18))
    # small assault pack
    fold = crease(p[:, 1] * 44 + wobble(p, 20) * 1.5, 5) * -.004
    pack = box(p, (0, 1.32 + y0, .185), (.118, .155, .055), .03) + fold
    pocket = box(p, (0, 1.265 + y0, .245), (.092, .075, .022), .016) + fold
    laces = np.maximum(np.abs(np.abs(p[:, 0]) - np.abs(np.mod(p[:, 1] * 12, 2) - 1) * .05) - .003, np.abs(pack - .003) - .003)
    laces = np.maximum(laces, np.maximum(1.36 + y0 - p[:, 1], p[:, 1] - 1.46 - y0))
    gear += [(radio, NYLON), (tag, ACCENT), (pack, CANVAS), (pocket, CANVAS), (laces, NYLON)]
    gear += straps(m, top, .1, y0, 1.42, .026, CANVAS) + belt(s, p, body, .985 + y0, .024, NYLON, STEEL)
    for x, z, turn in ((-.142, -.05, .9), (-.155, .03, 1.5), (.148, .045, -1.6)):
        gear.append((box(p, (x, .967 + y0, z), (.03, .042, .022), .008, rot("y", turn)), CANVAS))
    right = np.where(p[:, 0:1] > 0, g, g + 9)
    holster = np.minimum(smin(box(right, (.098, -.14, -.005), (.014, .078, .032), .008), box(right, (.106, -.055, .008), (.011, .036, .018), .006), .008),
                         np.maximum(np.abs(length(right[:, [0, 2]]) - .1) - .005, np.minimum(np.abs(right[:, 1] + .1), np.abs(right[:, 1] + .19)) - .011))
    gear.append((holster, NYLON))
    cap = smax(ellipsoid(g, (0, -s.thigh + .002, -.034), (.058, .07, .048)), g[:, 2] + .026, .004)
    pad = smax(cap, -np.maximum(np.abs(g[:, 1] + s.thigh) - .003, -.062 - g[:, 2]), .001)
    gear += [(pad, NYLON), (np.maximum(np.abs(length(g[:, [0, 2]]) - .075) - .003, np.minimum(np.abs(g[:, 1] + s.thigh - .045), np.abs(g[:, 1] + s.thigh + .045)) - .008), NYLON)]
    cargo = box(g, (.086, -.25, .0), (.013, .066, .05), .006) + fold * .4
    flap = box(g, (.0885, -.19, 0), (.0135, .016, .053), .004)
    out[BOTTOM] = np.minimum(out[BOTTOM], np.minimum(cargo, flap))
    # scarf tucked into the collar
    n = p - v(0, s.head_y - .02, .008)
    scarf = np.minimum(torus(n @ rot("x", .2), (0, 0, 0), 1, .066, .024), torus(n @ rot("x", .05), (0, -.028, -.006), 1, .078, .022)) + crease(np.arctan2(n[:, 0], n[:, 2]) * 5 + n[:, 1] * 110, 3) * -.006
    gear.append((scarf, ACCENT))
    return gear


def gunner_head(s, h, m):
    dome = smax(ellipsoid(h, (0, .182, .02), (.098, .112, .117)), -(h[:, 1] - .166 - np.clip(-h[:, 2] - .02, 0, .1) * .12 + np.clip(h[:, 2] - .02, 0, 1) * .55 + bump(h[:, 2], .015, .03) * -.012), .003)
    rim = smax(np.abs(ellipsoid(h, (0, .182, .02), (.0985, .1125, .1175))) - .0035, np.abs(h[:, 1] - .17 - np.clip(-h[:, 2] - .02, 0, .1) * .12 + np.clip(h[:, 2] - .02, 0, 1) * .55 + bump(h[:, 2], .015, .03) * -.012) - .0035, .002)
    mount = box(h, (0, .232, -.098), (.019, .018, .01), .003, rot("x", -.35))
    rail = box(m, (.0985, .192, .02), (.004, .008, .045), .002)
    cup = smin(cylinder(m, (.09, .125, .012), 0, .032, .013, .008), box(m, (.09, .125, .012), (.01, .036, .026), .012), .004)
    mic = np.minimum(cone(h, (-.1, .11, -.005), (-.072, .056, -.088), .0042, .004), ellipsoid(h, (-.066, .058, -.096), (.009, .006, .006)))
    strap = np.maximum(np.abs(ellipsoid(h, (0, .182, .02), (.1, .114, .119))) - .0025, np.abs(h[:, 1] - .207 - h[:, 2] * .1) - .011)
    lens = box(m, (.032, .236, -.0855), (.03, .017, .013), .01, rot("x", -.62) @ rot("y", -.3))
    lens = np.where(h[:, 1] > .2, lens, 9)
    return [(dome, CANVAS), (rim, NYLON), (mount, NYLON), (rail, NYLON), (cup, NYLON), (mic, NYLON), (strap, NYLON), (lens, STEEL)]


def bruiser(s, p, m, g, a, out, y0):
    """Cut-off leather over bare arms, tyre-tread shoulder, chains, taped fists."""
    top, body = out[TOP], np.minimum(out[TOP], out[BOTTOM])
    # open leather waistcoat
    gap = np.maximum(np.abs(p[:, 0]) - .042 - np.clip(p[:, 1] - 1.2 - y0, 0, 1) * .14, p[:, 2])
    vest = smax(smax(shell(top, -.008, .013), -gap, .004), -(p[:, 1] - .955 - y0), .003)
    vest = smax(vest, -(length(a - v(.0, -.02, 0)) - .086), .006) + crease(p[:, 1] * 40 + p[:, 0] * 25 + wobble(p, 18) * 2, 5) * -.0025
    lapel = smax(shell(top, .008, .021), np.maximum(np.abs(np.abs(p[:, 0]) - .064 - np.clip(p[:, 1] - 1.2 - y0, 0, 1) * .15) - .018, np.maximum(p[:, 2], 1.33 + y0 - p[:, 1])), .003)
    gear = [(vest, LEATHER), (lapel, LEATHER)]
    studs = np.min(np.stack([length(m - v(.058 + max(0, y - 1.2) * .14, y + y0, -.142 + max(0, y - 1.38) * .3)) - .011 for y in (1.02, 1.1, 1.18, 1.26)]), 0)
    gear.append((studs, STEEL))
    # shoulder plate cut from a tyre, bolted over padding
    left = np.where(p[:, 0:1] < 0, a, a + 9)
    q = (left - v(.012, -.012, 0)) @ rot("z", -.25)
    ang = np.arctan2(q[:, 2], q[:, 1])
    tyre = smax(np.abs(ellipsoid(q, (0, -.02, 0), (.098, .105, .104))) - .011, -(q[:, 1] + .06 - np.abs(q[:, 2]) * .25), .004)
    tyre = smax(tyre, -(q[:, 0] + .035), .004) + np.where(ellipsoid(q, (0, -.02, 0), (.098, .105, .104)) > 0, np.maximum(0, np.cos(q[:, 1] * 260 + np.abs(q[:, 2]) * 150)) * .0055, 0)
    bolts = np.min(np.stack([length(q - v(.084, -.005, z)) - .008 for z in (-.045, 0, .045)] + [length(q - v(.045, .07, z)) - .008 for z in (-.035, .035)]), 0)
    gear += [(tyre, NYLON), (bolts, STEEL)]
    # chain across the chest and back
    along = (p[:, 0] * .72 + (p[:, 1] - 1.28 - y0) * .69)
    across = (p[:, 0] * -.69 + (p[:, 1] - 1.28 - y0) * .72) * 1.0
    link = np.abs(np.mod(along / .034, 1) - .5) * .034
    flat = np.mod(np.floor(along / .034), 2) > 0             # every other link stands on edge
    lift = top - .024
    ring_ = np.where(flat, np.hypot(np.hypot(np.maximum(link - .006, 0), across) - .0125, lift), np.hypot(np.hypot(np.maximum(link - .006, 0), lift) - .009, across))
    chain = np.maximum(ring_ - .0062, np.abs(along) - .24)
    gear.append((np.where(p[:, 2] < .02, chain, 9), STEEL))
    gear += belt(s, p, body, .975 + y0, .034, LEATHER, STEEL)
    plate = box(p, (0, .978 + y0, -.14 - s.belly - (s.fat - 1) * .12), (.052, .036, .008), .006) + np.maximum(0, .006 - np.abs(length((p - v(0, .978 + y0, 0))[:, :2]) - .024)) * -.5
    gear.append((plate, STEEL))
    # forearms: tape, and a ring of spiked leather on the right one
    w = -s.upper - .265
    limb = out["arm"]
    tape = smax(limb - .0055, np.abs(a[:, 1] - w - .05) - .075, .003) + np.maximum(0, np.cos(a[:, 1] * 330 + a[:, 0] * 70 + a[:, 2] * 40)) * .0022
    gear.append((tape, CANVAS))
    right = np.where(p[:, 0:1] > 0, a, a + 9)
    guard = smax(np.where(p[:, 0] > 0, limb, 9) - .014, np.abs(right[:, 1] - w - .125) - .045, .004)
    gear.append((guard, LEATHER))
    ring = np.arctan2(right[:, 2], right[:, 0])
    near = np.mod(ring / (np.pi / 3) + .5, 1) - .5
    r = length(right[:, [0, 2]])
    for y in (.1, .15):
        spike = np.maximum(np.hypot(near * np.pi / 3 * r, right[:, 1] - w - y) - .009 * np.clip((.088 - r) / .03, 0, 1), np.maximum(r - .088, .04 - r))
        gear.append((spike, STEEL))
    gear += [(smax(out["hand"] - .003, np.abs(a[:, 1] - w + .062) - .034, .002) + np.maximum(0, np.cos(a[:, 1] * 420 + a[:, 0] * 90)) * .0014, CANVAS)]
    # shin guards and a ripped flag of cloth at the hip
    t = s.thigh
    shin = smax(shell(out[BOTTOM], -.002, .013), np.maximum(np.abs(g[:, 1] + t + .16) - .13, g[:, 2] + .012), .006)
    shin = shin + bump(g[:, 0], 0, .014) * -.007
    gear += [(shin, STEEL), (np.maximum(np.abs(length(g[:, [0, 2]]) - .07) - .004, np.minimum(np.abs(g[:, 1] + t + .09), np.abs(g[:, 1] + t + .24)) - .01), LEATHER)]
    rag = np.maximum(np.maximum(shell(out[BOTTOM], .002, .016), np.maximum(p[:, 1] - .96 - y0, .6 + y0 + np.sin(p[:, 2] * 60) * .03 - p[:, 1])), np.maximum(.07 - p[:, 0], np.abs(p[:, 2] - .02) - .07))
    gear.append((rag + crease(p[:, 2] * 75 + p[:, 1] * 10, 3) * -.004, ACCENT))
    # bedroll carried low
    c = v(0, 1.03 + y0, .165)
    roll = cylinder(p, tuple(c), 0, .058, .17, .012) + np.maximum(0, np.sin(np.hypot(p[:, 1] - c[1], p[:, 2] - c[2]) * 420)) * .002 * (np.abs(p[:, 0]) > .155)
    gear += [(roll + crease(p[:, 0] * 50 + wobble(p, 25), 5) * -.003, ACCENT), (torus(m, (.09, 1.03 + y0, .165), 0, .06, .007), LEATHER)]
    return gear


def bruiser_head(s, h, m):
    goggles = np.minimum(torus((m - v(.034, .206, -.098)) @ rot("x", 1.95), (0, 0, 0), 1, .023, .0055), ellipsoid(m, (.034, .206, -.098), (.021, .021, .007)))
    strap = np.maximum(np.abs(ellipsoid(h, (0, .172, .016), (.081, .104, .1))) - .003, np.abs(h[:, 1] - .2 - h[:, 2] * .05) - .0085)
    rings = torus((h - v(.088, .098, .012)), (0, 0, 0), 0, .0085, .0018)
    return [(goggles, STEEL), (strap, LEATHER), (rings, STEEL)]


def mechanic(s, p, m, g, a, out, y0):
    """Work overalls, leather apron, belt full of tools, a powered backpack and a respirator."""
    top, body = out[TOP], np.minimum(out[TOP], out[BOTTOM])
    collar = torus((p - v(0, s.head_y - .03, .014)) @ rot("x", .3), (0, 0, 0), 1, .078, .015)
    zip_ = smax(shell(top, -.002, .006), np.maximum(np.abs(p[:, 0]) - .006, p[:, 2]), .001)
    out[TOP] = np.minimum(out[TOP], collar)
    stripe = np.minimum(np.maximum(band(p, 1.2 + y0, .021), np.abs(p[:, 0]) - .4), np.abs(np.where(np.abs(a[:, 0]) < .12, a[:, 1], 9) + .19) - .019)
    stripes = smax(shell(top, -.002, .0045), stripe, .001)
    shins = smax(shell(out[BOTTOM], -.002, .0045), np.abs(g[:, 1] + s.thigh + .1) - .02, .001)
    gear = [(zip_, STEEL), (stripes, ACCENT), (shins, ACCENT)]
    apron = np.maximum(np.maximum(np.abs(p[:, 0]) - .118 + np.clip(p[:, 1] - 1.2 - y0, 0, 1) * .28, p[:, 2] + .02), np.maximum(p[:, 1] - 1.4 - y0, .7 + y0 - p[:, 1]))
    apron = smax(shell(body, .001, .016), apron, .005) + crease(p[:, 0] * 45 + p[:, 1] * 8 + wobble(p, 15) * 1.5, 5) * -.003
    pocket = smax(shell(body, .012, .026), np.maximum(np.abs(p[:, 0]) - .055, np.maximum(np.abs(p[:, 1] - 1.28 - y0) - .045, p[:, 2])), .003)
    gear += [(apron, LEATHER), (pocket, LEATHER)]
    for x, l in ((-.03, .05), (.0, .062), (.028, .045)):          # pens and drivers in the bib
        gear.append((cone(p, (x, 1.28 + y0, -.146), (x * 1.15, 1.29 + l + y0, -.146), .0055, .0045), STEEL if x else ACCENT))
    gear += belt(s, p, body, .985 + y0, .027, LEATHER, STEEL)
    # tools round the hips
    for x, z, turn in ((-.155, -.03, 1.3), (.15, -.045, -1.2), (.12, .095, 2.6)):
        gear.append((box(p, (x, .945 + y0, z), (.042, .06, .023), .008, rot("y", turn)), LEATHER))
    wrench = np.minimum(cone(p, (.168, .8 + y0, -.03), (.166, .98 + y0, -.04), .0075, .0075), np.maximum(np.abs(np.hypot(p[:, 1] - 1.005 - y0, p[:, 2] + .042) - .019) - .0085, np.abs(p[:, 0] - .166) - .0055))
    wrench = smax(wrench, -box(p, (.166, 1.025 + y0, -.042), (.03, .02, .0085)), .001)
    hammer = np.minimum(cone(p, (-.172, .76 + y0, .0), (-.17, .985 + y0, -.01), .0085, .008), box(p, (-.17, 1.0 + y0, -.01), (.0125, .014, .042), .003))
    tape = cylinder(p, (-.1, .955 + y0, -.118), 2, .032, .014, .004)
    gear += [(wrench, STEEL), (hammer, STEEL), (tape, ACCENT)]
    # generator pack
    frame = box(p, (0, 1.3 + y0, .16), (.115, .175, .022), .008)
    tank = cylinder(p, (-.058, 1.34 + y0, .225), 1, .052, .14, .018)
    ribs = np.maximum(np.abs(tank) - .003, np.minimum(np.abs(np.mod(p[:, 1] - y0, .062) - .03) - .005, 9))
    unit = box(p, (.066, 1.275 + y0, .225), (.053, .085, .048), .008) + np.maximum(0, np.cos(p[:, 1] * 330)) * .002 * (p[:, 2] > .26)
    dial = cylinder(p, (.066, 1.32 + y0, .275), 2, .018, .006, .002)
    coil = np.hypot(np.hypot(p[:, 0] - .066, p[:, 2] - .225) - .026, np.mod(p[:, 1] - y0 + np.arctan2(p[:, 2] - .225, p[:, 0] - .066) / (2 * np.pi) * .018, .018) - .009) - .0055
    coil = np.maximum(coil, np.abs(p[:, 1] - 1.42 - y0) - .055)
    core = cylinder(p, (.066, 1.42 + y0, .225), 1, .012, .075, .003)
    aerial = np.minimum(cone(p, (.105, 1.35 + y0, .2), (.125, 1.8 + y0, .215), .0055, .0048), length(p - v(.125, 1.805 + y0, .215)) - .0095)
    hose = cone(p, (-.058, 1.48 + y0, .22), (-.1, 1.55 + y0, .12), .012, .012) + np.maximum(0, np.cos(p[:, 1] * 700)) * .0015
    gear += [(frame, NYLON), (tank, ACCENT), (ribs, STEEL), (unit, STEEL), (dial, NYLON), (coil, LEATHER), (core, STEEL), (aerial, STEEL), (hose, NYLON)]
    gear += straps(m, top, .092, y0, 1.18, .02, NYLON)
    gear += gloves(s, a, out["hand"], False, CANVAS)
    # respirator hanging under the chin
    c = v(0, 1.5 + y0, -.118)
    mask = smin(ellipsoid(p, tuple(c), (.042, .034, .03)), ellipsoid(p, tuple(c + v(0, .024, .004)), (.025, .022, .022)), .015)
    can = cylinder(m @ rot("y", .55), tuple((c + v(.045, -.012, -.004)) @ rot("y", .55)), 0, .024, .012, .003)
    loop = torus((p - v(0, s.head_y - .045, .012)) @ rot("x", .5), (0, 0, 0), 1, .088, .0045)
    gear += [(mask, NYLON), (can, ACCENT), (loop, NYLON)]
    return gear


def mechanic_head(s, h, m):
    """Welder's cap, brim to the back, and a mask flipped up on top."""
    dome = smax(ellipsoid(h, (0, .178, .017), (.0865, .1115, .1055)), -(h[:, 1] - .183 + h[:, 2] * .1), .003) + crease(np.arctan2(h[:, 0], h[:, 2]) * 3, 9) * -.0015
    brim = np.maximum(np.abs(h[:, 1] - .172 + (h[:, 2] - .1) * .25 + h[:, 0] ** 2 * 2.5) - .0032, np.hypot(h[:, 0], (h[:, 2] - .08) * 1.05) - .072)
    brim = np.maximum(brim, -(h[:, 2] - .08))
    q = (h - v(0, .262, -.075)) @ rot("x", -1.05)
    shield = smax(smax(np.abs(ellipsoid(q, (0, 0, .045), (.092, .12, .098))) - .0045, q[:, 2] - .03, .004), np.abs(q[:, 1]) - .095, .004)
    window = box(q, (0, .012, -.053), (.046, .024, .008), .004)
    arm = cone(m, (.093, .185, .01), (.09, .25, -.05), .007, .006)
    knob = cylinder(m, (.096, .185, .01), 0, .014, .006, .002)
    glasses = np.minimum(torus((m - v(.0315, .127, -.1005)) @ rot("x", 1.5708), (0, 0, 0), 1, .0185, .0034), np.minimum(cone(h, (-.012, .131, -.104), (.012, .131, -.104), .003, .003), cone(m, (.05, .129, -.097), (.0785, .136, .012), .0032, .0032)))
    return [(dome, ACCENT), (brim, ACCENT), (shield, STEEL), (window, NYLON), (arm, NYLON), (knob, STEEL), (glasses, NYLON)]


def drifter(s, p, m, g, a, out, y0):
    """Hooded cloak with a ragged hem, wrapped legs, a quiver of stakes, knives on the belt."""
    top, body = out[TOP], np.minimum(out[TOP], out[BOTTOM])
    ang = np.arctan2(p[:, 0], p[:, 2])
    y = p[:, 1] - y0
    # cloak: hangs from the shoulders, open at the front, longer at the back
    from anatomy import loft
    flare = [(.5, .25, .2, 0, .06), (.7, .235, .19, 0, .05), (.95, .215, .17, 0, .035), (1.2, .225, .172, 0, .012), (1.4, .24, .17, 0, .004), (1.5, .215, .142, 0, .01), (1.57, .125, .105, 0, .014), (1.62, .08, .08, 0, .014)]
    cape = loft(y, p[:, 0], p[:, 2], flare, 2.2) + crease(ang * 7 + wobble(p, 8) * .9, 2) * -.02 * step(-y, -1.45, -.8) + crease(ang * 13 + y * 5, 3) * -.006
    hem = .62 + np.sin(ang * 5) * .035 + np.sin(ang * 13 + 1) * .03 + np.sin(ang * 29) * .012 + step(-p[:, 2], -.02, .1) * .28
    cape = np.maximum(np.maximum(np.abs(cape) - .0055, hem - y), y - 1.6)
    opening = np.maximum(np.abs(p[:, 0]) - .05 - np.clip(1.5 - y, 0, 1) * .19, p[:, 2])
    arms = length(a[:, [0, 2]]) - .085                       # slits for the arms
    arms = np.maximum(np.maximum(arms, a[:, 1] + .1), .165 - np.abs(p[:, 0]))
    cape = smax(smax(cape, -opening, .004), -arms, .006)
    gear = [(cape, ACCENT)]
    clasp = cylinder(p, (0, 1.515 + y0, -.098), 2, .016, .008, .003)
    gear.append((clasp, STEEL))
    # wraps
    t = s.thigh
    legs = smax(shell(out[BOTTOM], -.004, .008), np.abs(g[:, 1] + t + .2) - .13, .002) + np.maximum(0, np.cos(g[:, 1] * 190 + g[:, 0] * 60)) * .003
    w = -s.upper - .265
    fore = smax(out["arm"] - .0065, np.abs(a[:, 1] - w - .06) - .07, .002) + np.maximum(0, np.cos(a[:, 1] * 230 - a[:, 2] * 60)) * .0025
    gear += [(legs, CANVAS), (fore, LEATHER)] + gloves(s, a, out["hand"], True, NYLON)
    gear += belt(s, p, body, .985 + y0, .018, LEATHER, STEEL)
    sash = smax(shell(top, -.003, .011), np.abs(p[:, 0] * .62 + (p[:, 1] - 1.24 - y0) * -.78) - .021, .002)
    gear.append((np.maximum(sash, .99 + y0 - p[:, 1]), LEATHER))
    for x, tilt in ((-.13, .25), (-.158, .1)):              # knives
        q = (p - v(x, .95 + y0, -.055 - (x + .13) * -1.6)) @ rot("z", tilt)
        gear += [(box(q, (0, -.045, 0), (.008, .062, .017), .004), LEATHER), (cone(q, (0, .02, 0), (0, .075, 0), .0085, .0075), CANVAS), (box(q, (0, .017, 0), (.0065, .004, .02), .002), STEEL)]
    gear.append((box(p, (.145, .955 + y0, -.02), (.04, .05, .028), .014, rot("y", -1.3)), CANVAS))
    # quiver over the cloak
    q = (p - v(.045, 1.36 + y0, .215)) @ rot("z", -.42)
    tube = np.maximum(cylinder(q, (0, -.03, 0), 1, .05, .2, .008), -cylinder(q, (0, .19, 0), 1, .043, .05))
    rims = np.minimum(torus(q, (0, .165, 0), 1, .05, .005), torus(q, (0, -.15, 0), 1, .05, .005))
    gear += [(tube, LEATHER), (rims, STEEL)]
    for i, (x, z, l) in enumerate(((-.02, -.012, .3), (.018, -.018, .27), (.004, .02, .32), (.026, .014, .25), (-.024, .018, .28))):
        shaft = cone(q, (x, 0, z), (x * 1.3, l - .03, z * 1.3), .0032, .0032)
        fin = np.minimum(box(q, (x * 1.3, l - .055, z * 1.3), (.011, .024, .0012)), box(q, (x * 1.3, l - .055, z * 1.3), (.0012, .024, .011)))
        gear += [(shaft, CANVAS), (fin, ACCENT if i % 2 else NYLON)]
    return gear


def drifter_head(s, h, m):
    """Deep hood and a scarf over nose and mouth."""
    q = h - v(0, .165, .028)
    outer = ellipsoid(q, (0, .005, .01), (.112, .135, .128))
    peak = ellipsoid(q, (0, .055, .075), (.07, .085, .085))
    outer = smin(outer, peak, .04) + crease(np.arctan2(h[:, 0], h[:, 1] - .1) * 6 + h[:, 2] * 40, 4) * -.0045
    hollow = ellipsoid(q, (0, -.005, -.01), (.101, .124, .118))
    hole = ellipsoid(h, (0, .145, -.135), (.077, .108, .1))
    hood = smax(smax(outer, -hollow, .004), -hole, .006)
    hood = smax(hood, .028 - h[:, 1], .01)
    rim = torus((h - v(0, .147, -.088)) @ rot("x", 1.45), (0, 0, 0), 1, .0, .0) * 0 + np.maximum(np.abs(hole) - .006, np.abs(outer) - .006)
    cowl = np.minimum(torus((h - v(0, .012, .015)) @ rot("x", .15), (0, 0, 0), 1, .083, .032), torus((h - v(0, -.022, .01)) @ rot("x", .05), (0, 0, 0), 1, .1, .03)) + crease(np.arctan2(h[:, 0], h[:, 2]) * 5 + h[:, 1] * 80, 3) * -.007
    face = np.maximum(ellipsoid(h, (0, .075, -.028), (.0705, .068, .0885)), h[:, 1] - .113 - np.clip(-h[:, 2] - .07, 0, 1) * .25) + crease(h[:, 1] * 95 + np.abs(h[:, 0]) * 40, 4) * -.0035
    return [(hood, ACCENT), (rim, LEATHER), (cowl, CANVAS), (face, CANVAS)]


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


BODY = {"gunner": gunner, "bruiser": bruiser, "mechanic": mechanic, "drifter": drifter, "riot": riot, "foreman": foreman, "santa": santa}
HEAD = {"gunner": gunner_head, "bruiser": bruiser_head, "mechanic": mechanic_head, "drifter": drifter_head, "riot": riot_head, "foreman": hard_hat,
        "straw": straw_hat, "glasses": spectacles, "bandana": bandana, "bunny_ears": bunny_ears, "santa_hat": santa_hat}
