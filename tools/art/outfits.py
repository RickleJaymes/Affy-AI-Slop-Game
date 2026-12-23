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


def spectacles(s, h, m):
    rim = torus((m - v(.0315, .127, -.1015)) @ rot("x", np.pi / 2), (0, 0, 0), 1, .0195, .0034)
    bridge = cone(h, (-.012, .131, -.1055), (.012, .131, -.1055), .003, .003)
    side = cone(m, (.051, .129, -.098), (.0785, .136, .012), .0032, .0032)
    return [(np.min(np.stack([rim, bridge, side]), 0), NYLON)]


def bandana(s, h, m):
    wrap = np.maximum(shell(ellipsoid(h, (0, .176, .017), (.0835, .107, .1025)), -.004, .0025), .172 - h[:, 1] - h[:, 2] * -.12) + crease(np.arctan2(h[:, 0], h[:, 2]) * 4 + h[:, 1] * 60, 5) * -.002
    knot = np.min(np.stack([ellipsoid(h, (0, .16, .118), (.018, .013, .012)), cone(h, (0, .158, .12), (-.03, .09, .14), .01, .005), cone(h, (0, .158, .12), (.026, .1, .145), .01, .005)]), 0)
    return [(wrap, ACCENT), (knot, ACCENT)]


BODY = {"riot": riot, "foreman": foreman}
HEAD = {"riot": riot_head, "foreman": hard_hat, "glasses": spectacles, "bandana": bandana}
