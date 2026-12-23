"""Parts of a person as distance fields: torso, limbs, head and hands. Used by characters.py.
Local spaces: head = origin at the neck joint; arm and leg = hanging straight down from the joint;
hand = origin at the wrist, fingers down (-Y), thumb forward (-Z), palm toward the body (-X)."""
import numpy as np
from scipy.interpolate import PchipInterpolator

from sdf import *


def loft(t, u, w, rows, n=2.4):
    """Tube along t. Rows: t, half width (u), half depth (w), centre u, centre w. n > 2 = boxier section."""
    r = np.array(sorted(rows), np.float64)
    f = PchipInterpolator(r[:, 0], r[:, 1:], axis=0)(np.clip(t, r[0, 0], r[-1, 0])).astype(f32)
    a, b = f[:, 0], f[:, 1]
    u, w = u - f[:, 2], w - f[:, 3]
    k = (np.abs(u / a) ** n + np.abs(w / b) ** n) ** (1 / n)
    radius = np.hypot(u, w)
    d = np.where(k > 1e-3, radius * (1 - 1 / np.maximum(k, 1e-3)), -np.minimum(a, b))
    d = np.maximum(d, -np.minimum(a, b))
    over = np.maximum(r[0, 0] - t, t - r[-1, 0])
    return np.where(over > 0, np.hypot(np.maximum(d, 0), over), np.maximum(d, over))


def crease(phase, sharp=5):
    """Cloth folds: broad ridges with narrow valleys, 0 on the ridge, -1 in the valley."""
    return -(1 - np.abs(np.sin(phase))) ** sharp


def bump(x, at, width):
    return np.exp(-((x - at) / width) ** 2)


def step(x, a, b):
    t = np.clip((x - a) / (b - a), 0, 1)
    return t * t * (3 - 2 * t)


# ---------------------------------------------------------------- torso and limbs

def torso(s, p, m, y0):
    f, c = s.fat, s.chest
    y = p[:, 1] - y0
    if s.female:
        rows = [(.90, .16, .112, 0, .008), (1.0, .152, .102, 0, .006), (1.12, .122, .086, 0, 0), (1.25, .138, .096, 0, -.002), (1.38, .156, .108, 0, 0),
                (1.46, .152, .094, 0, .008), (1.525, .105, .07, 0, .016), (1.585, .056, .056, 0, .016)]
    else:
        rows = [(.90, .155, .112, 0, .006), (1.0, .152, .106, 0, .004), (1.12, .144, .1, 0, 0), (1.25, .16, .112, 0, -.002), (1.37, .178, .122, 0, -.002),
                (1.455, .176, .108, 0, .008), (1.525, .122, .08, 0, .016), (1.585, .064, .062, 0, .016)]
    rows = [(t, a * f * (c if t > 1.2 else 1), b * f * (c if t > 1.2 else 1), u, w) for t, a, b, u, w in rows]
    z = p[:, 2] - s.hump * step(y, 1.25, 1.52)
    d = loft(y, p[:, 0], z, rows, 2.5)
    if s.belly:
        gut = ellipsoid(p, (0, 1.1 + y0, -.02 - s.belly * .55), (.13 * f + s.belly * .62, .17 + s.belly * .35, .085 * f + s.belly * .75))
        d = smin(d, gut, .07)
    if s.female:
        d = smin(d, ellipsoid(m, (.068, 1.385 + y0, -.092), (.056, .055, .046)), .035)
    else:            # chest plates and the groove between them
        d = smin(d, ellipsoid(m, (.075 * c, 1.405 + y0, -.088 * c * f), (.078 * c, .058, .036)), .03)
    d = smin(d, ellipsoid(m, (.085, 1.41 + y0, .082 + s.hump), (.062, .085, .034)), .04)                  # shoulder blades
    trap = .02 * (c - 1) + s.hump * .8
    d = smin(d, cone(m, (.03, 1.575 + y0, .018 + trap), (s.shoulder[0] * .86, s.sh[1] + .012, .006 + trap * .6), .042, .044), .035)      # neck to shoulder
    d = d + bump(m[:, 0], 0, .012) * step(p[:, 2], .0, .06) * .006                                        # spine groove
    if s.hump:
        d = smin(d, ellipsoid(p, (0, 1.49 + y0, .075 + s.hump), (.14 * f, .13, .075)), .07)
    if s.gaunt:      # ribs, collar bones and hips pushing through
        rib = crease((y + m[:, 0] * .45 + np.abs(p[:, 2]) * .25) * 92, 3) * bump(y, 1.3, .1) * step(m[:, 0], .02, .06)
        d = d - rib * -.0065 * s.gaunt
        d = smin(d, cone(m, (.02, 1.512 + y0, -.05 + s.hump * .9), (.14, 1.53 + y0, -.012 + s.hump * .8), .0085, .0075), .016)
        d = smin(d, ellipsoid(m, (.115 * f, 1.0 + y0, -.075), (.03, .045, .03)), .03)
    return d


def arm(s, a):
    l, u, f = s.limb, s.upper, s.fat
    k = 0.5 * (1 + f)
    rows = [(.03, .04 * l * k, .05 * l * k, -.012, 0), (-.02, .058 * l * k, .064 * l * k, -.004, 0), (-.09, .053 * l * k, .057 * l * k, 0, 0),
            (-u * .62, .045 * l, .05 * l, 0, -.004), (-u + .02, .037 * l, .041 * l, 0, 0), (-u - .06, .042 * l, .045 * l, .003, 0),
            (-u - .16, .034 * l, .036 * l, .001, 0), (-u - .25, .0235 * l, .03 * l, 0, 0), (-u - .3, .022 * l, .031 * l, 0, 0)]
    d = loft(a[:, 1], a[:, 0], a[:, 2], rows, 2.25)
    if s.gaunt or s.sleeve == "none":       # muscle and tendon lines
        d = d + crease(a[:, 2] * 60 + 1.57, 4) * -.0022 * bump(a[:, 1], -u * .5, .07) + crease(a[:, 2] * 95 + a[:, 1] * 12, 4) * -.0018 * bump(a[:, 1], -u - .12, .07)
        d = smin(d, ellipsoid(a, (.004, -u + .002, .03 * l), (.017, .024, .014)), .02)          # elbow
    return d


def leg_rows(s, extra=0.0):
    l, t = s.limb, s.thigh
    k = 0.6 + 0.4 * s.fat
    return [(.04, .08 * l * k + extra, .095 * l * k + extra, 0, .004), (-.05, .087 * l * k + extra, .1 * l * k + extra, 0, .003), (-t * .5, .073 * l * k + extra, .082 * l * k + extra, 0, 0),
            (-t + .04, .056 * l + extra, .062 * l + extra, 0, -.004), (-t - .02, .053 * l + extra, .06 * l + extra, 0, -.004), (-t - .13, .051 * l + extra, .06 * l + extra, 0, .014),
            (-t - .26, .039 * l + extra, .044 * l + extra, 0, .009), (-t - .37, .033 * l + extra, .038 * l + extra, 0, .006), (-t - .42, .034 * l + extra, .04 * l + extra, 0, .004)]


def leg(s, g):
    d = loft(g[:, 1], g[:, 0], g[:, 2], leg_rows(s), 2.2)
    return smin(d, ellipsoid(g, (0, -s.thigh - .002, -.044 * s.limb), (.03, .036, .02)), .025)      # knee cap


def pants(s, g, m, p, y0):
    """Loose trousers: straight tubes that bunch up behind the knees and over the boots."""
    t, y = s.thigh, g[:, 1]
    rows = leg_rows(s, .013)
    rows = [(q[0], q[1], q[2] * (1.0 if q[0] > -t - .1 else 1.12), 0, q[4] * .5) for q in rows]
    d = loft(y, g[:, 0], g[:, 2], rows, 2.5)
    ang = np.arctan2(g[:, 0], -g[:, 2])
    wob = wobble(g, 16, 3) * 1.4
    d += crease(y * 62 + np.cos(ang) * 1.6 + wob, 5) * -.0085 * bump(y, -t + .005, .085)
    d += crease(y * 72 + ang * .7 + wob, 4) * -.0095 * bump(y, -t - .33, .075)
    d += crease(y * 30 + ang * 2.2 + wob * 1.3, 7) * -.007 * bump(y, -t * .35, .16)
    d += bump(np.abs(ang) - np.pi / 2, 0, .035) * -.0016                                           # side seams
    return d


def boot(s, g, sole, tall=.15):
    q = g - v(0, sole, 0)
    foot = loft(-q[:, 2], q[:, 0], q[:, 1], [(-.075, .02, .024, 0, .042), (-.055, .036, .044, 0, .05), (0, .041, .052, 0, .055), (.06, .042, .044, .001, .046),
                                               (.115, .046, .034, .004, .036), (.165, .042, .027, .004, .031), (.198, .02, .016, .002, .026)], 2.4)
    shaft = loft(q[:, 1], q[:, 0], q[:, 2], [(.03, .04, .052, 0, .012), (.08, .044, .054, 0, .01), (tall, .053, .06, 0, .009)], 2.3)
    d = smin(foot, shaft, .03)
    d = smin(d, torus(q, (0, tall - .004, .009), 1, .051, .0075), .006)
    tongue = np.abs(q[:, 0]) < .02
    lace = np.minimum(box(q, (0, .083, -.052), (.022, .05, .012), .006, rot("x", .55)), 9)
    d = smin(d, lace + crease(q[:, 1] * 210, 2) * -.003 * tongue, .004)
    d = smax(d, -(q[:, 1] - .016), .003)
    sole_ = extrude(polygon(q[:, 0], q[:, 2], [(-.03, .078), (.03, .078), (.037, .0), (.036, -.05), (.05, -.1), (.049, -.16), (.03, -.202), (-.012, -.206), (-.038, -.17), (-.042, -.1), (-.034, -.04), (-.036, .02)]),
                    q[:, 1] - .011, .0125, .004)
    tread = np.where(q[:, 1] < .008, np.maximum(0, np.cos(q[:, 2] * 330)) * .0025, 0)
    return np.minimum(d, sole_ + tread)


# ---------------------------------------------------------------- hands

FINGERS = [(-.0325, .092, .043, .029, .0088), (-.0115, .097, .047, .032, .0091), (.0095, .094, .044, .03, .0087), (.029, .085, .035, .025, .0076)]   # z, knuckle, two bones, radius
THUMB = [(-.004, -.026, -.028), (-.014, -.062, -.052), (-.02, -.093, -.06)]


def hand(q, size=1.0, claws=False):
    """Open hand, slightly curled. Returns (flesh, nails)."""
    q = q / size
    m = loft(q[:, 1], q[:, 0], q[:, 2], [(.03, .0215, .029, 0, 0), (.0, .0205, .029, 0, 0), (-.025, .0175, .036, 0, -.002), (-.06, .0155, .0425, 0, -.002), (-.092, .0125, .041, 0, -.002), (-.1, .0095, .038, 0, -.002)], 2.6)
    m = smin(m, ellipsoid(q, (-.011, -.045, -.024), (.0135, .032, .0165)), .012)                 # ball of the thumb
    m = smin(m, ellipsoid(q, (-.009, -.05, .024), (.011, .034, .014)), .012)                      # heel of the hand
    m = smax(m, -ellipsoid(q, (-.026, -.062, 0), (.014, .024, .02)), .012)                        # hollow palm
    nails = np.full(len(q), 9.0, f32)
    for i, (z, k, l1, l2, r) in enumerate(FINGERS):
        base, mid, tip = v(0, -k, z), v(-.0045, -k - l1, z * 1.04), v(-.013, -k - l1 - l2, z * 1.05)
        f = smin(cone(q, base + v(0, .02, 0), mid, r * 1.05, r * .92), cone(q, mid, tip, r * .92, r * .76), .002)
        f = smin(f, length(q - base - v(.0045, 0, 0)) - r * .93, .006)                              # knuckle
        f = smin(f, length((q - mid - v(.0015, 0, 0)) * v(1, .8, 1)) - r * .97, .003)               # joint
        f = f + crease((q[:, 1] - mid[1]) * 420 + 1.57, 3) * -.0007 * bump(q[:, 1], mid[1], .006) * (q[:, 0] > mid[0])
        m = smin(m, f, .0035)
        n_at = tip + v(.0052, -.0005, 0)
        nail = box(q, n_at, (.0022, .0062, r * .56), .0016, rot("z", -.28))
        if claws:
            nail = np.minimum(nail, cone(q, tip + v(.002, -.002, 0), tip + v(-.009, -.03, 0), r * .55, .0008))
        nails = np.minimum(nails, nail)
    a, b, c = (v(*t) for t in THUMB)
    t = smin(cone(q, a, b, .0155, .0108), cone(q, b, c, .0108, .0088), .003)
    t = smin(t, length(q - b - v(.002, 0, -.002)) - .0115, .004)
    m = smin(m, t, .009)
    m = m + crease(q[:, 2] * 150 + 1.57, 4) * -.0012 * bump(q[:, 1], -.065, .025) * (q[:, 0] > 0)      # tendons
    nail = box(q, c + v(.0035, -.001, -.0068), (.0055, .0065, .0022), .0016, rot("x", .15))
    if claws:
        nail = np.minimum(nail, cone(q, c, c + v(-.004, -.026, -.006), .0055, .0008))
    return m * size, np.minimum(nails, nail) * size


def hand_joints(size=1.0):
    """Offsets of the finger bones from their parents (right hand)."""
    z, k, l1, _, _ = FINGERS[0]
    zg, kg, lg, _, _ = FINGERS[1]
    a, b, _ = THUMB
    scale = lambda q: [float(c) * size for c in q]
    return {"index_a": scale((0, -k, z)), "index_b": scale((-.0045, -l1, 0)), "grip_a": scale((0, -kg + .003, .009)), "grip_b": scale((-.0045, -lg + .002, 0)), "thumb": scale(a)}


def hand_segments(size=1.0):
    """Bone -> centre lines in hand space, for the skin weights."""
    segs = [("hand", (0, 0, 0), (0, -.075, 0), .024)]
    for i, (z, k, l1, l2, r) in enumerate(FINGERS):
        part = "index" if i == 0 else "grip"
        base, mid, tip = (0, -k - .004, z), (-.0045, -k - l1, z), (-.013, -k - l1 - l2, z)
        segs += [(part + "_a", base, tuple(np.array(mid) + (0, .003, 0)), r), (part + "_b", tuple(np.array(mid) - (0, .003, 0)), tip, r)]
    segs.append(("thumb", tuple(np.array(THUMB[0]) * .4 + np.array(THUMB[1]) * .6), THUMB[2], .011))
    return [(b, np.array(p, f32) * size, np.array(q, f32) * size, r * size) for b, p, q, r in segs]


# ---------------------------------------------------------------- head

def face(s, h, m):
    """Returns skin, eyeballs, teeth. Chin at about y=.025, crown at .272, eyes at .128."""
    g, j, e = s.gaunt, s.jaw, s.eye
    drop = j * .42
    d = ellipsoid(h, (0, .172, .016), (.0765, .1, .096))
    jaw = loft(h[:, 1], h[:, 0], h[:, 2], [(.02 - drop, .019, .021, 0, -.062), (.034 - drop, .033, .033, 0, -.05), (.06 - drop * .7, .0475 - g * .003, .049, 0, -.036), (.092 - drop * .2, .0565 - g * .006, .063, 0, -.025),
                                               (.126, .064 - g * .003, .072, 0, -.017), (.158, .068, .077, 0, -.01), (.19, .066, .076, 0, -.002), (.22, .052, .06, 0, .004)], 2.7)
    d = smin(d, jaw, .018)
    d = smin(d, ellipsoid(m, (.051, .107, -.057), (.019, .0115, .021)), .014)                                                  # cheek bones
    if s.soft:                          # rounder cheeks, small chin
        d = smin(d, ellipsoid(m, (.036, .087, -.056), (.027, .031, .026)), .026)
        d = smin(d, ellipsoid(h, (0, .036, -.062), (.024, .02, .02)), .02)
    d = smin(d, cone(m, (.009, .1495, -.0885 + s.soft * .0045), (.051, .1505, -.0655 + s.soft * .003), .0075 - s.soft * .001, .0062), .013)                                      # brow
    d = smax(d, -ellipsoid(m, (.071, .165, -.05), (.012, .028, .024)), .02)                                                    # temples
    eye_c = v(.0312, .1285, -.0745 - (e - 1) * .005)
    d = smax(d, -(length((m - eye_c - v(0, 0, -.017)) * v(.78, 1.2 / e, .8)) - (.0165 * e + g * .0025)), .009)                   # sockets
    ball_r = .0128 * e
    ball = length(m - eye_c) - ball_r
    q = m - eye_c                                                                                                              # lids around an almond opening
    gap = (.0052 if not s.living else .0056) * e ** 2.2 * np.clip(1 - (q[:, 0] / (.0155 * e)) ** 2, 0, 1)
    lids = smax(length(q) - ball_r - .0019, gap - np.abs(q[:, 1] + .0008 + q[:, 0] * -.05), .0015)
    d = smin(d, np.maximum(lids, q[:, 2] - .004), .0035)
    if g:
        d = smax(d, -ellipsoid(m, (.063, .078 - drop * .4, -.055), (.011 + g * .006, .022, .026)), .016)                        # hollow cheeks
    if s.jowls:                         # full cheeks and a second chin
        d = smin(d, ellipsoid(m, (.046, .076, -.04), (.036, .036, .042)), .022)
        d = smin(d, ellipsoid(h, (0, .02, -.034), (.062, .026, .046)), .024)
    # nose
    if not s.noseless:
        n = smin(cone(h, (0, .14, -.0895), (0, .106, -.1085), .0062, .0085), ellipsoid(h, (0, .0985, -.1085), (.0088, .0082, .0095)), .006)
        n = smin(n, ellipsoid(m, (.0118 * s.nose, .0955, -.1), (.0066 * s.nose, .0066, .0098)), .005)
        d = smin(d, n, .009)
        d = smax(d, -ellipsoid(m, (.0062, .0885, -.1065), (.0034, .0045, .005)), .002)
    else:
        d = smax(d, -ellipsoid(m, (.006, .103, -.098), (.0062, .0125, .012)), .003)
        d = smax(d, np.abs(h[:, 0]) * -1 + .0012 + (np.hypot(h[:, 1] - .103, h[:, 2] + .098) > .014) * -1, .001)
    # mouth
    my = .0645 - drop * .45
    if not s.lipless:
        d = smin(d, ellipsoid(h, (0, my + .0048 + drop * .4, -.0868), (.0235, .0045 * s.lips, .0085 + .0022 * (s.lips - 1))), .006)
        d = smin(d, ellipsoid(h, (0, my - .0052 - drop * .55, -.0852), (.0205, .0055 * s.lips, .0085 + .0022 * (s.lips - 1))), .006)
        d = smin(d, ellipsoid(h, (0, .03 - drop, -.0765), (.015, .011, .012)), .012)
    gape = .0011 + drop * .52
    wide = .0215 + (.006 if s.lipless else 0)
    cavity = ellipsoid(h, (0, my, -.09), (wide, gape + (.0075 if s.lipless else 0), .03 + j * .1))
    d = smax(d, -cavity, .0025)
    if s.lipless:                       # one cheek torn open to the back teeth
        d = smax(d, -(ellipsoid(h, (.036, my + .002, -.066), (.019, .013, .026)) + wobble(h, 170, 3) * .003), .003)
    teeth = np.full(len(h), 9.0, f32)
    if j or s.lipless:
        curve = h[:, 2] + .0815 - (h[:, 0] / .028) ** 2 * .017
        each = np.abs(np.mod(h[:, 0] / .0066, 1) - .5) * .0066
        upper = np.maximum(np.maximum(np.abs(curve) - .003, np.abs(h[:, 1] - (my + gape * .8 + .0015)) - .0052 - np.sin(h[:, 0] * 900) * .0008), np.abs(h[:, 0]) - .03)
        lower = np.maximum(np.maximum(np.abs(curve) - .003, np.abs(h[:, 1] - (my - gape * .85 - .0015)) - .0048 - np.sin(h[:, 0] * 700 + 1) * .001), np.abs(h[:, 0]) - .028)
        teeth = np.maximum(np.minimum(upper, lower), .0006 - each) - .0002
    ear = smax(ellipsoid(m, (.0775, .121, .012), (.0085, .03, .0185)), -ellipsoid(m, (.086, .124, .007), (.0065, .019, .0105)), .003)
    ear = smin(ear, torus((m - v(.081, .126, .012)) @ rot("z", 1.35), (0, 0, 0), 1, .0165, .0032), .003)
    d = smin(d, np.where(h[:, 2] > -.03, ear, 9), .006)
    if s.scars:
        d = d + crease(h[:, 1] * 70 + h[:, 0] * 130, 12) * -.003 * bump(h[:, 0], -.04, .02)
    if s.old:
        lines = crease(h[:, 1] * 330 + np.abs(h[:, 0]) * 22, 3) * bump(h[:, 1], .178, .016) + crease(m[:, 0] * 160 + h[:, 1] * 95, 4) * bump(m[:, 0], .034, .008) * bump(h[:, 1], .083, .018)
        d = d - lines * .0016 * step(-h[:, 2], .03, .07)
    return d, ball, teeth


def ringlets(h):
    """A wet Jheri curl: three layers of corkscrews from the crown to the collar, short ones over the forehead."""
    d = np.full(len(h), 9.0, f32)
    for layer, count, tip_y in ((0, 9, .128), (1, 12, .062), (2, 13, .0)):
        for i in range(count):
            for side in (-1, 1):
                az = .2 + (i + .5 * (layer % 2) + .25) / count * 2.95        # 0 = over the nose, pi = back of the head
                jig = np.sin(i * 5.1 + layer * 2.7 + side * 1.3)
                sx, cz = np.sin(az) * side, -np.cos(az)
                brow = np.clip((1.15 - az) / .4, 0, 1)                   # keeps the face free
                r = .087 + layer * .0075 * (1 - brow)
                root = v(sx * .05, .272 - layer * .012 + jig * .003, .014 + cz * .062)
                edge = v(sx * r * 1.05, .216 - layer * .008 + jig * .005, .018 + cz * r * 1.14)
                low = max(tip_y + jig * .012, .196 + layer * .004) if brow > .5 else max(tip_y + jig * .014, .13 * brow)
                side_ = v(sx * (r + .021), (edge[1] + low) / 2, .02 + cz * (r + .025))
                tip = v(sx * (r + .016 + .008 * jig), low, .022 + cz * (r + .022 + .006 * jig))
                w = .0124 + .001 * jig
                pts = [root, edge, side_, tip]
                for k in range(3):
                    a, b = pts[k], pts[k + 1]
                    t = np.clip(((h - a) @ (b - a)) / max((b - a) @ (b - a), 1e-9), 0, 1)
                    q = h - a - (b - a) * t[:, None]
                    turn = np.arctan2(q[:, 0], q[:, 2]) + h[:, 1] * 380 * side + h[:, 0] * 90 + i
                    fat = w * (.85 if k == 0 else 1.0) * (1 - .3 * t * (k == 2))
                    d = np.minimum(d, (length(q) - fat * (1 + .2 * np.cos(turn))) * .85)
    return d


def dreadlocks(h):
    """Long rope-like locks: from a parting on the crown over the edge of the skull, some down the front, most down the back."""
    d = np.full(len(h), 9.0, f32)
    for layer, count, length_ in ((0, 12, .36), (1, 10, .43)):
        for i in range(count):
            for side in (-1, 1):
                u = (i + .5 * layer + .3) / count
                az = .95 + u * 2.15                         # 0 = over the nose, pi = back of the head
                jig = np.sin(i * 7.3 + layer * 2.1 + side)
                sx, cz = np.sin(az) * side, -np.cos(az)
                front = az < 1.38
                r = .094 + layer * .009
                root = v(.006 * side + sx * .03, .276 - layer * .006, .012 + cz * .05)
                edge = v(sx * r * .93, .19 + jig * .006, .018 + cz * r * 1.08)
                ear = v(sx * (r + .006), .07 + jig * .01, .02 + cz * (r + .012))
                end = -length_ + .05 * jig + (.09 if front else 0)
                if front:                                   # over the collarbone, onto the chest
                    fall = v((.088 + layer * .014 + jig * .006) * side, -.07, -.075 - .02 * layer)
                    tip = v((.084 + .014 * layer + jig * .012) * side, end, -.158 - .012 * layer)
                else:
                    fall = v(sx * (.085 + layer * .012), -.075, max(.02 + cz * .115, .035) + .035 + layer * .016)
                    tip = v(sx * .125 + jig * .008, end, .125 + layer * .02 + abs(jig) * .006)
                pts = [root, edge, ear, fall, tip]
                pts[3][2] += .012 * np.cos(i * 2.6 + layer) * (not front)
                pts[4][2] += .016 * np.cos(i * 2.6 + layer) * (not front)
                w = .0112 + .0016 * jig
                for k in range(4):
                    d = np.minimum(d, cone(h, tuple(pts[k]), tuple(pts[k + 1]), w * (.8 if k == 0 else 1), w * (.72 if k == 3 else 1)))
    return d + np.sin(h[:, 1] * 420 + h[:, 0] * 160 + h[:, 2] * 160) * .0009


def hair(s, h, m):
    style = s.hair
    if style == "none":
        return np.full(len(h), 9.0, f32)
    around = np.arctan2(h[:, 0], h[:, 2])
    shell = ellipsoid(h, (0, .174, .019), (.0835, .1055, .1015))
    lock = crease(around * 17 + wobble(h, 32) * 1.6, 2) * -.0042 + wobble(h, 62, 3) * .0028       # clumps with gaps between
    line = h[:, 1] - .189 + np.clip(h[:, 2] + .05, 0, .1) * 1.15 + np.abs(h[:, 0]) * .1
    d = smax(shell + lock, -line, .008)
    if style == "patchy":
        d = smax(d, -(wobble(h, 26, 6) * .03 + .006), .004)
    if style == "crew":
        d = smax(ellipsoid(h, (0, .173, .018), (.0795, .102, .0985)) + wobble(h, 210, 2) * .0008, -line, .004)
    if style == "dreads":
        rows = np.abs(np.mod(around / .42, 1) - .5) * .42 * length(h[:, [0, 2]])               # parted scalp; the locks are a mesh of their own
        d = smax(ellipsoid(h, (0, .174, .019), (.0815, .1035, .1)) + np.exp(-(rows / .003) ** 2) * .003, -(line + .024), .005)
    if style == "jheri":
        d = smax(ellipsoid(h, (0, .176, .02), (.086, .108, .1035)) + lock * .8, -(line + .012), .005)
    if style == "mohawk":
        crest = np.maximum(np.abs(h[:, 0]) - .013 - np.clip(.3 - h[:, 1], 0, .1) * .06, ellipsoid(h, (0, .19, .02), (.2, .125, .115)))
        crest = smax(crest, -(length((h - v(0, .165, .02)) * v(1, 1, 1)) - .085), .004) + crease(h[:, 2] * 75 + h[:, 1] * 60, 3) * -.006
        d = np.maximum(crest, .15 - h[:, 1])
    if style == "slick":
        d = np.minimum(d, smax(cone(h, (0, .18, .07), (0, .06, .085), .055, .035) + lock * .7, -(h[:, 1] - .03), .01))
    if style == "long":
        drape = cone(h, (0, .18, .03), (.01, -.1, .075), .086, .06, (v(0, 0, 1), .62))
        side = cone(m, (.066, .17, -.002), (.081, -.05, 0), .024, .012)
        jag = h[:, 1] + .085 + np.sin(around * 11) * .03
        d = smin(d, smax(smin(drape, side, .02) + lock * 1.7, -jag, .006), .012)
        d = smax(d, -ellipsoid(h, (0, .1, -.12), (.06, .09, .09)), .008)
    if style == "wild":
        a, b = np.arctan2(h[:, 0], h[:, 2] - .02), np.arctan2(h[:, 1] - .17, length(h[:, [0, 2]]))
        tuft = (np.abs(np.sin(a * 5.5 + np.sin(b * 6))) ** .7 * np.abs(np.cos(b * 5 + a)) ** .5) * .045 + wobble(h, 45, 7) * .02
        d = np.minimum(d, smax(ellipsoid(h, (0, .185, .03), (.09, .106, .103)) - tuft + lock * .6, -(line + .004), .006))
    if style == "old":
        d = smax(d, h[:, 1] - .185, .01)
    if s.living and style != "wild":
        d = np.minimum(d, cone(m, (.0165, .1525, -.0965), (.049, .1535, -.0735), .0044, .0032) + crease(m[:, 0] * 420, 2) * -.0012)      # eyebrows
    strand = crease(h[:, 0] * 260 + wobble(h, 50) * 2, 2) * -.003
    if s.beard:
        slit = -ellipsoid(h, (0, .0645, -.1), (.0225, .0085, .03))
        size = {"short": .0, "full": .006, "long": .008, "santa": .013}[s.beard]
        b = smax(ellipsoid(h, (0, .05, -.036), (.0585 + size, .055 + size, .0605 + size)) + strand, h[:, 1] - .081 - np.abs(h[:, 0]) * .5, .006)
        if s.beard == "long":
            b = smin(b, cone(h, (0, .03, -.07), (.008, -.115, -.1), .052, .012, (v(0, 0, 1), .7)) + strand * 1.8, .025)
        if s.beard == "santa":        # a big soft one that rests on the chest
            curl = crease(h[:, 0] * 95 + np.sin(h[:, 1] * 60) * 1.4 + wobble(h, 30) * 2, 3) * -.006
            b = smin(b, ellipsoid(h, (0, -.012, -.077), (.076, .092, .05)) + curl, .03)
            b = smin(b, cone(h, (0, -.06, -.095), (.006, -.135, -.115), .045, .014, (v(0, 0, 1), .75)) + curl, .025)
        d = np.minimum(d, smax(b, slit, .003))
    if s.stache:
        d = np.minimum(d, smin(cone(m, (0, .0765, -.1005), (.026, .069, -.087), .007, .0045), cone(m, (.026, .069, -.087), (.034, .05, -.078), .0045, .0025), .004) + strand * .6)
    return d
