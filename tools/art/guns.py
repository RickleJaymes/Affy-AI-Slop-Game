"""Sculpts every weapon. Barrels point toward -Z, blades stand up +Y with the edge toward -Z.
A gun is made of a body, a magazine and a bolt (or slide, pump, string, cylinder), each a model of its own,
so the animation code can move them. The info of the body says where hands, magazine and bolt handle are."""
import numpy as np

from props import CHROME, DARK, POLY, Part, Prop, RUBBER, STEEL, WOOD, WOOD2, mirror
from sdf import *

BRASS, GREEN, TAPE = (.55, .38, .14), (.1, .115, .07), (.05, .05, .052)


def _rifle(p):       # body, magazine and bolt are separate models so reloads can move them
    m = mirror(p)
    recv = box(p, (0, 0.012, -0.05), (0.024, 0.036, 0.17), 0.008)
    lower = box(p, (0, -0.036, -0.03), (0.02, 0.03, 0.1), 0.008)
    guard = smax(box(p, (0, 0.006, -0.375), (0.028, 0.032, 0.15), 0.013), -box(m, (0.034, 0.008, -0.375), (0.006, 0.008, 0.12), 0.004), 0.004)
    vents = np.min(np.stack([box(m, (0.03, 0.006, z), (0.008, 0.009, 0.013), 0.005) for z in np.arange(-0.49, -0.25, 0.045)]), 0)
    guard = smax(guard, -vents, 0.002)
    barrel = cylinder(p, (0, 0.014, -0.62), 2, 0.0115, 0.2, 0.002)
    brake = smax(cylinder(p, (0, 0.014, -0.845), 2, 0.0175, 0.034, 0.004), -box(p, (0, 0.014, -0.848), (0.03, 0.006, 0.017), 0.003), 0.002)
    gas = np.minimum(box(p, (0, 0.034, -0.55), (0.012, 0.022, 0.018), 0.005), cylinder(p, (0, 0.044, -0.47), 2, 0.008, 0.09, 0.002))
    rail = smax(box(p, (0, 0.058, -0.12), (0.012, 0.008, 0.2), 0.002), -(np.abs((p[:, 2] / 0.016) % 1 - 0.5) * 0.016 - 0.0045), 0.001)
    rail = np.minimum(rail, box(p, (0, 0.05, -0.12), (0.0105, 0.005, 0.2), 0.002))
    sight = smax(box(p, (0, 0.096, -0.07), (0.02, 0.028, 0.045), 0.012), -cylinder(p, (0, 0.099, -0.07), 2, 0.0145, 0.09), 0.003)
    sight = np.minimum(sight, box(p, (0, 0.068, -0.07), (0.016, 0.01, 0.036), 0.004))
    front = box(p, (0, 0.066, -0.55), (0.003, 0.02, 0.005), 0.002)
    q = (p - v(0, -0.05, -0.125)) @ rot("x", 0.0)
    curve = q.copy()
    curve[:, 2] = curve[:, 2] + (curve[:, 1] * 1.0) ** 2 * 1.7
    mag = box(curve, (0, -0.095, 0), (0.0135, 0.1, 0.031), 0.006)
    mag = smax(mag, -(np.abs((curve[:, 1] / 0.026) % 1 - 0.5) * 0.026 - 0.002 + (np.abs(curve[:, 0]) < 0.0115) * 1), 0.002)
    grip = pistol_grip(p, 0.075, -0.105)
    trigger = np.minimum(np.maximum(torus(p, (0, -0.07, 0.012), 0, 0.026, 0.0032), p[:, 1] + 0.055), cone(p, (0, -0.06, 0.012), (0, -0.083, 0.004), 0.003, 0.0028))
    stock_t = extrude(polygon(p[:, 2], p[:, 1], [(.12, .032), (.2, .034), (.41, .03), (.42, -.1), (.385, -.105), (.27, -.035), (.12, -.022)]), p[:, 0], 0.019, 0.009)
    stock_t = smax(stock_t, -extrude(polygon(p[:, 2], p[:, 1], [(.27, .01), (.37, .01), (.375, -.06), (.29, -.015)]), p[:, 0], 0.1), 0.006)
    butt = box(p, (0, -0.036, 0.424), (0.021, 0.07, 0.009), 0.007)
    bolt = np.minimum(cylinder(p, (0.04, 0.026, 0.0), 0, 0.007, 0.018, 0.002), box(p, (0.0235, 0.024, -0.04), (0.0025, 0.009, 0.046)))
    lower = np.maximum(lower, -box(p, (0, -0.07, -0.125), (0.0145, 0.03, 0.033), 0.004))
    wrap = np.maximum(guard - 0.003, np.abs(p[:, 2] + 0.44) - 0.028) - np.sin(p[:, 2] * 700) * 0.0008
    rounds = np.minimum(cylinder(p, (0.002, 0.006, -0.135), 2, 0.006, 0.024, 0.002), cone(p, (0.002, 0.006, -0.155), (0.002, 0.006, -0.172), 0.0045, 0.001))
    body = [Part(np.min(np.stack([recv, lower]), 0), STEEL, 0.7, 0.42), Part(np.min(np.stack([barrel, brake, gas, front, trigger]), 0), DARK, 0.8, 0.38),
            Part(guard, WOOD, 0, 0.55), Part(np.minimum(grip, stock_t), WOOD, 0, 0.5), Part(np.minimum(rail, sight), POLY, 0.2, 0.5),
            Part(butt, RUBBER, 0, 0.9), Part(wrap, (.15, .13, .085), 0, 0.95)]
    return body, [Part(mag, (.09, .092, .095), 0.6, 0.45), Part(rounds, (.55, .38, .14), 0.9, 0.3)], [Part(bolt, (.3, .305, .31), 0.9, 0.3)]


def _pistol(p):
    m = mirror(p)
    slide = smax(box(p, (0, 0.024, -0.075), (0.0135, 0.0165, 0.096), 0.005), -box(m, (0.0145, 0.024, 0.0), (0.0025, 0.013, 0.018)) - (np.abs((p[:, 2] / 0.006) % 1 - 0.5) * 0.004), 0.001)
    slide = smax(slide, -box(p, (0.01, 0.035, -0.07), (0.008, 0.008, 0.021), 0.002), 0.001)
    frame = box(p, (0, 0.0, -0.075), (0.0115, 0.0095, 0.088), 0.004)
    muzzle = smax(cylinder(p, (0, 0.024, -0.173), 2, 0.0075, 0.008), -cylinder(p, (0, 0.024, -0.18), 2, 0.0048, 0.02), 0.001)
    grip = smin(box(p, (0, -0.052, 0.0), (0.0135, 0.048, 0.0215), 0.008, rot("x", 0.22)), box(p, (0, -0.002, 0.018), (0.01, 0.008, 0.02), 0.006), 0.012)
    panel = np.maximum(grip - 0.0022, np.abs((p[:, 1] + 0.055)) - 0.034) - np.sin(p[:, 1] * 900) * np.sin(p[:, 2] * 900) * 0.0006
    panel = np.maximum(panel, np.abs(p[:, 2] - 0.0) - 0.017)
    guard = np.maximum(torus(p, (0, -0.018, -0.045), 0, 0.02, 0.0032), p[:, 1] + 0.004)
    trig = cone(p, (0, -0.008, -0.04), (0, -0.027, -0.046), 0.003, 0.0025)
    sights = np.minimum(box(p, (0, 0.043, -0.163), (0.002, 0.004, 0.004), 0.001), box(m, (0.006, 0.043, 0.012), (0.0035, 0.004, 0.004), 0.001))
    hammer = box(p, (0, 0.018, 0.028), (0.004, 0.01, 0.006), 0.003, rot("x", -0.5))
    base = box(p, (0, -0.1, 0.012), (0.0135, 0.005, 0.025), 0.004, rot("x", 0.22))
    barrel = cylinder(p, (0, 0.022, -0.09), 2, 0.0075, 0.085, 0.001)
    mag = np.minimum(box(p, (0, -0.052, 0.0), (0.009, 0.047, 0.0165), 0.003, rot("x", 0.22)), base)
    tip = np.minimum(cylinder(p, (0, -0.002, -0.012), 2, 0.0045, 0.009, 0.001), cone(p, (0, -0.002, -0.02), (0, -0.002, -0.029), 0.004, 0.0015))
    return ([Part(np.min(np.stack([frame, grip, guard, trig]), 0), DARK, 0.5, 0.45), Part(panel, WOOD, 0, 0.5), Part(np.minimum(barrel, hammer), STEEL, 0.9, 0.3)],
            [Part(mag, (.2, .205, .21), 0.8, 0.35), Part(tip, (.55, .38, .14), 0.9, 0.3)],
            [Part(slide, (.13, .133, .14), 0.85, 0.34), Part(np.minimum(muzzle, sights), STEEL, 0.9, 0.3)])


def machete(p):
    # Blade up +Y from the hand, edge toward -Z.
    edge = polygon(p[:, 2], p[:, 1], [(.018, .07), (.02, .3), (.03, .5), (.012, .575), (-.03, .55), (-.05, .48), (-.034, .3), (-.022, .07)])
    thick = np.clip(0.0022 - np.clip(-0.012 - p[:, 2], 0, 1) * 0.045, 0.0006, 0.0025)
    blade = np.maximum(edge, np.abs(p[:, 0]) - thick - 0.0008)
    handle = smin(box(p, (0, 0.0, 0.0), (0.0125, 0.068, 0.0165), 0.01), ellipsoid(p, (0, -0.07, -0.004), (0.014, 0.018, 0.024)), 0.012)
    handle = handle - np.sin(p[:, 1] * 420) * 0.0009
    rivets = np.min(np.stack([cylinder(p, (0, y, 0), 0, 0.0038, 0.0145, 0.001) for y in (-.045, 0, .045)]), 0)
    guard = box(p, (0, 0.069, 0), (0.014, 0.005, 0.023), 0.004)
    stain = np.where(wobble(p, 46) + wobble(p, 130, 3) * 0.5 > 0.95 - p[:, 1] * 0.9, 1.0, 0.0)
    clean, dirty = np.where(stain > 0, blade + 0.0015, blade), np.where(stain > 0, blade, blade + 0.0015)
    return [Part(clean, (.36, .365, .37), 0.85, 0.36), Part(dirty, (.13, .02, .015), 0.1, 0.4), Part(handle, RUBBER, 0, 0.8), Part(np.minimum(rivets, guard), STEEL, 0.9, 0.35)]


def bat(p):
    body = smin(cone(p, (0, -0.08, 0), (0, 0.32, 0), 0.0135, 0.021), cone(p, (0, 0.32, 0), (0, 0.66, 0), 0.022, 0.0335), 0.05)
    knob = ellipsoid(p, (0, -0.092, 0), (0.024, 0.012, 0.024))
    tape = np.maximum(np.abs(body) - 0.0025, np.abs(p[:, 1] - 0.03) - 0.105) - np.sin(p[:, 1] * 300 + np.arctan2(p[:, 0], p[:, 2])) * 0.0012
    nails = np.min(np.stack([cone(p, (0, y, 0), (np.cos(a) * 0.068, y + 0.01, np.sin(a) * 0.068), 0.0025, 0.0014) for y, a in
                             ((.42, .3), (.46, 2.4), (.5, 4.2), (.54, 1.2), (.57, 3.3), (.61, 5.4), (.62, .4), (.45, 5.2), (.52, 2.9))]), 0)
    wire = np.min(np.stack([np.abs(cylinder(p, (0, y, 0), 1, 0.034, 0.004)) - 0.0022 for y in (.4, .44, .49, .545, .6)]), 0)
    return [Part(smin(body, knob, 0.01), (.31, .19, .095), 0, 0.55), Part(tape, (.05, .05, .052), 0, 0.9), Part(np.minimum(nails, wire), (.24, .16, .11), 0.7, 0.55)]


def low(*d):
    return np.min(np.stack(d), 0)


def ribs(x, pitch, depth):
    return np.maximum(0, np.cos(x * 2 * np.pi / pitch)) * depth


def trigger(p, z=0.012, y=-0.056):
    return np.minimum(np.maximum(torus(p, (0, y - 0.012, z), 0, 0.026, 0.0034), p[:, 1] - y), cone(p, (0, y, z), (0, y - 0.024, z - 0.008), 0.0034, 0.003))


def pistol_grip(p, z=0.075, y=-0.1):
    g = smin(box(p, (0, y, z), (0.0155, 0.052, 0.022), 0.012, rot("x", 0.38)), box(p, (0, y + 0.054, z - 0.022), (0.0145, 0.02, 0.028), 0.006), 0.012)
    return g - ribs(p[:, 1] + p[:, 2] * 0.4, 0.011, 0.0011) * (np.abs(p[:, 2] - z) < 0.018)


def shotgun(p):
    """Farm pump gun: long barrel over a tube, wooden pump and stock."""
    recv = smax(box(p, (0, 0.008, -0.03), (0.021, 0.038, 0.125), 0.01), -box(p, (0.022, 0.018, -0.05), (0.006, 0.013, 0.038), 0.004), 0.002)
    barrel = smax(cylinder(p, (0, 0.026, -0.46), 2, 0.0125, 0.32, 0.002), -cylinder(p, (0, 0.026, -0.78), 2, 0.0095, 0.05), 0.001)
    tube = np.minimum(cylinder(p, (0, -0.004, -0.4), 2, 0.0125, 0.25, 0.004), cylinder(p, (0, -0.004, -0.655), 2, 0.0145, 0.016, 0.004))
    clamp = box(p, (0, 0.011, -0.63), (0.008, 0.024, 0.009), 0.003)
    bead = np.minimum(length(p - v(0, 0.043, -0.765)) - 0.0042, box(p, (0, 0.05, 0.03), (0.007, 0.006, 0.01), 0.002))
    stock = extrude(polygon(p[:, 2], p[:, 1], [(.09, .03), (.15, .014), (.24, .012), (.45, .004), (.455, -.118), (.42, -.125), (.24, -.06), (.17, -.066), (.12, -.062), (.09, -.028)]), p[:, 0], 0.0215, 0.0135)
    wrap = np.maximum(np.abs(stock) - 0.0028, np.abs(p[:, 2] - 0.31) - 0.03) - np.sin(p[:, 2] * 700) * 0.0008
    butt = box(p, (0, -0.058, 0.46), (0.0215, 0.064, 0.009), 0.007)
    shells = np.min(np.stack([cylinder(p, (-0.0275, 0.012, z), 1, 0.0085, 0.024, 0.002) for z in (-.1, -.079, -.058, -.037, -.016)]), 0)
    caps = np.min(np.stack([cylinder(p, (-0.0275, -0.014, z), 1, 0.0088, 0.005, 0.001) for z in (-.1, -.079, -.058, -.037, -.016)]), 0)
    saddle = box(p, (-0.0215, 0.01, -0.058), (0.003, 0.014, 0.056), 0.002)
    body = [Part(recv, STEEL, 0.75, 0.42), Part(low(barrel, tube, clamp), DARK, 0.8, 0.36), Part(trigger(p, 0.045, -0.026), DARK, 0.7, 0.4), Part(stock, WOOD, 0, 0.5), Part(wrap, TAPE, 0, 0.95),
            Part(butt, RUBBER, 0, 0.9), Part(bead, BRASS, 0.9, 0.3), Part(shells, (.32, .035, .03), 0, 0.55), Part(np.minimum(caps, caps), BRASS, 0.9, 0.3), Part(saddle, POLY, 0, 0.8)]
    pump = smax(cylinder(p, (0, -0.004, -0.42), 2, 0.0255, 0.085, 0.008), -cylinder(p, (0, -0.004, -0.42), 2, 0.0135, 0.2), 0.002) + ribs(p[:, 2], 0.0125, 0.0026)
    pump = np.maximum(pump, p[:, 1] - 0.014)
    arm = box(p, (0.0145, 0.0, -0.24), (0.0018, 0.005, 0.11), 0.001)
    return body, None, [Part(pump, WOOD2, 0, 0.55), Part(arm, STEEL, 0.8, 0.35)]


def spas(p):
    """Brutal semi-automatic: slotted heat shield, ribbed fore-end, hook stock folded over the top."""
    recv = smax(box(p, (0, 0.006, -0.02), (0.0255, 0.045, 0.165), 0.008), -box(p, (0.026, 0.016, -0.04), (0.006, 0.015, 0.05), 0.004), 0.002)
    recv = recv - 0.0015 * (np.abs(np.abs(p[:, 0]) - 0.0255) < 0.004) * (np.abs(p[:, 1] + 0.02) < 0.004)
    barrel = smax(cylinder(p, (0, 0.028, -0.44), 2, 0.0135, 0.3, 0.002), -cylinder(p, (0, 0.028, -0.74), 2, 0.0098, 0.05), 0.001)
    shield = smax(np.abs(np.hypot(p[:, 0], p[:, 1] - 0.028) - 0.023) - 0.0022, np.maximum(np.abs(p[:, 2] + 0.42) - 0.235, 0.012 - p[:, 1]), 0.001)
    slots = np.min(np.stack([box(p, (0, 0.05, z), (0.0055, 0.014, 0.014), 0.004) for z in np.arange(-0.63, -0.2, 0.04)] + [box(mirror(p), (0.022, 0.032, z), (0.012, 0.005, 0.014), 0.004) for z in np.arange(-0.61, -0.2, 0.04)]), 0)
    shield = smax(shield, -slots, 0.0015)
    tube = np.minimum(cylinder(p, (0, -0.008, -0.42), 2, 0.0145, 0.27, 0.004), cylinder(p, (0, -0.008, -0.69), 2, 0.0175, 0.02, 0.004) + ribs(np.arctan2(p[:, 0], p[:, 1] + 0.008), np.pi / 6, 0.0012))
    fore = smax(box(p, (0, -0.012, -0.36), (0.031, 0.03, 0.12), 0.012), -np.minimum(cylinder(p, (0, 0.028, -0.36), 2, 0.026, 0.3), 9), 0.002) + ribs(p[:, 2], 0.021, 0.0045) * (np.abs(p[:, 0]) > 0.012)
    muzzle = smax(cylinder(p, (0, 0.028, -0.745), 2, 0.0185, 0.022, 0.003), -box(p, (0, 0.028, -0.752), (0.03, 0.005, 0.009), 0.002), 0.001)
    muzzle = smax(muzzle, -cylinder(p, (0, 0.028, -0.76), 2, 0.0105, 0.04), 0.001)
    sight = np.minimum(box(p, (0, 0.06, -0.63), (0.0025, 0.013, 0.012), 0.001), np.minimum(np.maximum(torus(p, (0, 0.066, 0.1), 2, 0.0085, 0.0028), 9 * (p[:, 1] < 0)), box(p, (0, 0.054, 0.1), (0.007, 0.006, 0.006), 0.001)))
    rail = np.min(np.stack([cone(mirror(p), (0.0165, 0.066, 0.16), (0.0165, 0.066, -0.26), 0.0042, 0.0042), cone(mirror(p), (0.0165, 0.066, 0.16), (0.0165, 0.02, 0.165), 0.0042, 0.0042)]), 0)
    plate = np.minimum(box(p, (0, 0.056, -0.27), (0.0215, 0.034, 0.0045), 0.003), torus(p, (0, 0.098, -0.262), 2, 0.017, 0.0036))
    grip = np.minimum(pistol_grip(p, 0.105, -0.095), box(p, (0, -0.045, 0.04), (0.019, 0.016, 0.075), 0.007))
    body = [Part(recv, (.085, .087, .092), 0.6, 0.45), Part(low(barrel, muzzle, sight), DARK, 0.8, 0.36), Part(shield, (.07, .072, .076), 0.7, 0.42), Part(tube, STEEL, 0.8, 0.36), Part(fore, POLY, 0, 0.75),
            Part(low(rail, plate), STEEL, 0.75, 0.38), Part(grip, POLY, 0, 0.78), Part(trigger(p, 0.05, -0.05), DARK, 0.6, 0.4)]
    handle = np.minimum(cylinder(p, (0.04, 0.018, -0.02), 0, 0.0072, 0.018, 0.003), box(p, (0.0245, 0.016, -0.045), (0.0025, 0.0125, 0.044)))
    return body, None, [Part(handle, STEEL, 0.9, 0.3)]


def smg(p):
    """Stamped sheet metal, side-folding wire stock and a long stick magazine."""
    recv = np.minimum(cylinder(p, (0, 0.014, -0.06), 2, 0.0225, 0.18, 0.004), box(p, (0, -0.016, -0.03), (0.0165, 0.02, 0.13), 0.005))
    jacket = smax(cylinder(p, (0, 0.014, -0.32), 2, 0.0185, 0.085, 0.003), -np.min(np.stack([cylinder(p @ rot("z", a), tuple(v(0, 0.014, z) @ rot("z", a)), 0, 0.0065, 0.05) for z in np.arange(-0.385, -0.25, 0.024) for a in (0, 1.05, 2.1)]), 0), 0.001)
    barrel = smax(cylinder(p, (0, 0.014, -0.36), 2, 0.0085, 0.1, 0.002), -cylinder(p, (0, 0.014, -0.46), 2, 0.0055, 0.03), 0.001)
    well = box(p, (0, -0.05, -0.155), (0.0155, 0.03, 0.0215), 0.004)
    fore = box(p, (0, -0.012, -0.255), (0.0205, 0.0185, 0.055), 0.008) + ribs(p[:, 2], 0.014, 0.0018)
    wire = np.min(np.stack([cone(mirror(p), (0.0165, 0.0, 0.1), (0.0165, -0.012, 0.3), 0.0045, 0.0045), cone(mirror(p), (0.0165, -0.012, 0.3), (0.012, -0.085, 0.308), 0.0045, 0.0045), box(p, (0, -0.05, 0.306), (0.0165, 0.05, 0.005), 0.003)]), 0)
    front = np.minimum(np.maximum(torus(p, (0, 0.05, -0.39), 2, 0.0115, 0.0025), 0.04 - p[:, 1]), box(p, (0, 0.042, -0.39), (0.0018, 0.011, 0.003), 0.001))
    rear = smax(box(p, (0, 0.045, 0.07), (0.0095, 0.011, 0.007), 0.002), -cylinder(p, (0, 0.05, 0.07), 2, 0.0035, 0.05), 0.001)
    tape_ = np.maximum(np.abs(pistol_grip(p, 0.075, -0.082)) - 0.0022, np.abs(p[:, 1] + 0.085) - 0.034) - np.sin(p[:, 1] * 800) * 0.0007
    body = [Part(np.minimum(recv, well), (.1, .105, .11), 0.7, 0.45), Part(np.minimum(jacket, barrel), DARK, 0.8, 0.38), Part(fore, WOOD, 0, 0.55), Part(low(wire, front, rear), STEEL, 0.8, 0.36),
            Part(pistol_grip(p, 0.075, -0.082), POLY, 0, 0.75), Part(tape_, (.2, .18, .12), 0, 0.95), Part(trigger(p, 0.015, -0.034), DARK, 0.6, 0.4)]
    mag = box(p, (0, -0.128, -0.155), (0.0115, 0.105, 0.0165), 0.004) - 0.0012 * (np.abs(np.abs(p[:, 2] + 0.155) - 0.008) < 0.0025)
    round_ = cone(p, (0, -0.02, -0.15), (0, -0.018, -0.168), 0.0052, 0.0022)
    bolt = np.minimum(cylinder(p, (-0.036, 0.022, -0.1), 0, 0.0065, 0.016, 0.003), box(p, (-0.0215, 0.022, -0.09), (0.0025, 0.007, 0.03)))
    return body, [Part(mag, (.12, .123, .13), 0.7, 0.4), Part(round_, BRASS, 0.9, 0.3)], [Part(bolt, STEEL, 0.9, 0.3)]


def sniper(p):
    """Hunting rifle: long barrel, big scope, camouflage tape on a pale stock."""
    recv = np.minimum(cylinder(p, (0, 0.02, -0.03), 2, 0.0185, 0.13, 0.004), box(p, (0, 0.004, -0.03), (0.0165, 0.015, 0.13), 0.004))
    barrel = smax(cone(p, (0, 0.02, -0.14), (0, 0.02, -0.92), 0.0145, 0.0095), -cylinder(p, (0, 0.02, -0.94), 2, 0.0052, 0.04), 0.001)
    brake = smax(cylinder(p, (0, 0.02, -0.93), 2, 0.0165, 0.036, 0.004), -np.min(np.stack([box(p, (0, 0.02, z), (0.03, 0.007, 0.0055), 0.002) for z in (-.95, -.932, -.914)]), 0), 0.001)
    stock = extrude(polygon(p[:, 2], p[:, 1], [(-.5, .004), (-.5, -.022), (-.3, -.034), (-.06, -.036), (.05, -.034), (.075, -.085), (.105, -.115), (.13, -.105), (.13, -.06), (.2, -.052), (.43, -.115), (.46, -.108), (.46, .012), (.4, .03), (.22, .03), (.16, .004), (.1, -.002)]), p[:, 0], 0.0215, 0.012)
    wrap = np.maximum(np.abs(stock) - 0.0025, np.minimum(np.minimum(np.abs(p[:, 2] + 0.4) - 0.035, np.abs(p[:, 2] + 0.22) - 0.03), np.abs(p[:, 2] - 0.3) - 0.04)) - np.sin(p[:, 2] * 640) * 0.0008
    pad = box(p, (0, -0.05, 0.466), (0.0215, 0.062, 0.009), 0.007)
    cheek = box(p, (0, 0.04, 0.3), (0.017, 0.012, 0.07), 0.009)
    scope = np.minimum(cylinder(p, (0, 0.082, -0.05), 2, 0.0145, 0.15, 0.003), np.minimum(cylinder(p, (0, 0.082, -0.225), 2, 0.0255, 0.05, 0.005), cylinder(p, (0, 0.082, 0.11), 2, 0.0215, 0.035, 0.005)))
    scope = smin(scope, np.minimum(cone(p, (0, 0.082, -0.15), (0, 0.082, -0.185), 0.0145, 0.025), cone(p, (0, 0.082, 0.05), (0, 0.082, 0.08), 0.0145, 0.021)), 0.004)
    knobs = np.minimum(cylinder(p, (0, 0.105, -0.04), 1, 0.0105, 0.011, 0.002), cylinder(p, (0.023, 0.082, -0.04), 0, 0.0105, 0.011, 0.002)) + ribs(np.arctan2(p[:, 0], p[:, 2] + 0.04), 0.35, 0.0006)
    lens = np.minimum(cylinder(p, (0, 0.082, -0.2755), 2, 0.0215, 0.002), cylinder(p, (0, 0.082, 0.1455), 2, 0.0175, 0.002))
    mounts = np.min(np.stack([np.minimum(cylinder(p, (0, 0.082, z), 2, 0.0185, 0.009, 0.002), box(p, (0, 0.052, z), (0.0105, 0.018, 0.009), 0.002)) for z in (-.12, .02)]), 0)
    legs = np.min(np.stack([cone(mirror(p), (0.012, -0.03, -0.47), (0.02, -0.036, -0.23), 0.0062, 0.005), box(p, (0, -0.028, -0.475), (0.016, 0.009, 0.012), 0.004)]), 0)
    body = [Part(recv, STEEL, 0.8, 0.36), Part(np.minimum(barrel, brake), DARK, 0.8, 0.4), Part(np.minimum(stock, cheek), (.2, .15, .085), 0, 0.6), Part(wrap, GREEN, 0, 0.95), Part(pad, RUBBER, 0, 0.9),
            Part(np.minimum(scope, knobs), (.045, .047, .05), 0.5, 0.4), Part(lens, (.03, .05, .075), 0.2, 0.05), Part(low(mounts, legs), DARK, 0.7, 0.4), Part(trigger(p, 0.035, -0.032), DARK, 0.6, 0.4)]
    mag = box(p, (0, -0.055, -0.07), (0.0125, 0.032, 0.038), 0.004)
    handle = np.min(np.stack([cylinder(p, (0, 0.02, 0.07), 2, 0.0115, 0.05, 0.002), cone(p, (0.008, 0.018, 0.075), (0.05, -0.012, 0.085), 0.0058, 0.0055), length(p - v(0.055, -0.016, 0.086)) - 0.0115]), 0)
    return body, [Part(mag, (.09, .092, .095), 0.6, 0.45)], [Part(handle, CHROME, 0.9, 0.28)]


def revolver(p):
    """Heavy six-shooter."""
    barrel = smax(cylinder(p, (0, 0.028, -0.155), 2, 0.0105, 0.085, 0.002), -cylinder(p, (0, 0.028, -0.24), 2, 0.0062, 0.05), 0.001)
    under = np.minimum(box(p, (0, 0.008, -0.145), (0.0075, 0.0115, 0.075), 0.004), box(p, (0, 0.0415, -0.13), (0.0042, 0.0045, 0.105), 0.001) + ribs(p[:, 2], 0.0042, 0.0006))
    frame = extrude(polygon(p[:, 2], p[:, 1], [(-.075, .046), (.028, .046), (.034, .03), (.026, -.012), (.012, -.02), (-.075, -.016)]), p[:, 0], 0.0105, 0.004)
    frame = smax(frame, -box(p, (0, 0.016, -0.0375), (0.03, 0.0225, 0.0255), 0.002), 0.001)
    sight = np.minimum(box(p, (0, 0.05, -0.225), (0.0016, 0.0065, 0.009), 0.001), box(mirror(p), (0.0045, 0.05, 0.018), (0.003, 0.004, 0.004), 0.001))
    grip = extrude(polygon(p[:, 2], p[:, 1], [(.004, -.012), (.03, -.004), (.036, -.03), (.052, -.075), (.066, -.108), (.03, -.118), (.02, -.09), (.005, -.045)]), p[:, 0], 0.0155, 0.01)
    medal = cylinder(p, (0, -0.042, 0.026), 0, 0.0055, 0.0162, 0.001)
    guard = np.minimum(np.maximum(torus(p, (0, -0.024, -0.022), 0, 0.0215, 0.0034), p[:, 1] + 0.012), cone(p, (0, -0.014, -0.02), (0, -0.035, -0.027), 0.0034, 0.0026))
    body = [Part(low(barrel, under, frame, sight), (.3, .305, .315), 0.9, 0.27), Part(guard, STEEL, 0.9, 0.3), Part(grip, WOOD, 0, 0.42), Part(medal, BRASS, 0.9, 0.3)]
    c = v(0, 0.016, -0.0375)
    a = np.arctan2(p[:, 0], p[:, 1] - c[1])
    drum = cylinder(p, tuple(c), 2, 0.0205, 0.0235, 0.002)
    flutes = np.min(np.stack([cone(p, (np.sin(t) * 0.0225, c[1] + np.cos(t) * 0.0225, -0.065), (np.sin(t) * 0.0225, c[1] + np.cos(t) * 0.0225, -0.036), 0.0048, 0.0035) for t in np.arange(6) * np.pi / 3 + np.pi / 6]), 0)
    holes = np.min(np.stack([cylinder(p, (np.sin(t) * 0.0128, c[1] + np.cos(t) * 0.0128, -0.0375), 2, 0.0046, 0.05) for t in np.arange(6) * np.pi / 3]), 0)
    rims = np.min(np.stack([cylinder(p, (np.sin(t) * 0.0128, c[1] + np.cos(t) * 0.0128, -0.0145), 2, 0.0056, 0.0012) for t in np.arange(6) * np.pi / 3]), 0)
    drum = smax(smax(drum, -flutes, 0.001), -np.maximum(holes, p[:, 2] + 0.05), 0.001) + np.sin(a) * 0
    rod = cylinder(p, (0, c[1], -0.075), 2, 0.003, 0.02, 0.001)
    hammer = np.minimum(box(p, (0, 0.04, 0.034), (0.0035, 0.013, 0.006), 0.002, rot("x", -0.5)), box(p, (0, 0.052, 0.044), (0.0052, 0.003, 0.008), 0.0015, rot("x", -0.3)))
    return body, [Part(np.minimum(drum, rod), (.27, .275, .285), 0.9, 0.28), Part(rims, BRASS, 0.9, 0.3)], [Part(hammer, STEEL, 0.9, 0.3)]


def lmg(p):
    """Belt-fed bruiser with a box underneath, bipod folded forward."""
    recv = box(p, (0, 0.008, -0.03), (0.029, 0.045, 0.19), 0.007)
    cover = box(p, (0, 0.058, -0.035), (0.0265, 0.011, 0.12), 0.005) + ribs(p[:, 2], 0.03, 0.0013) * (p[:, 1] > 0.066)
    barrel = smax(cylinder(p, (0, 0.022, -0.55), 2, 0.0125, 0.32, 0.002), -cylinder(p, (0, 0.022, -0.88), 2, 0.007, 0.05), 0.001)
    fins = np.maximum(cylinder(p, (0, 0.022, -0.45), 2, 0.0185, 0.16, 0.002), 0.0025 - np.abs(np.mod(p[:, 2], 0.015) - 0.0075))
    flash = smax(cone(p, (0, 0.022, -0.83), (0, 0.022, -0.89), 0.013, 0.021), -np.minimum(cone(p, (0, 0.022, -0.86), (0, 0.022, -0.92), 0.009, 0.019), box(p, (0, 0.022, -0.875), (0.004, 0.05, 0.02))), 0.001)
    guard = smax(box(p, (0, -0.008, -0.31), (0.0285, 0.025, 0.095), 0.012), -cylinder(p, (0, 0.022, -0.31), 2, 0.021, 0.2), 0.001) + ribs(p[:, 2], 0.024, 0.002)
    handle = np.min(np.stack([cone(p, (0.012, 0.115, -0.2), (0.012, 0.115, -0.09), 0.0105, 0.0105), cone(p, (0, 0.06, -0.21), (0.012, 0.115, -0.2), 0.005, 0.005), cone(p, (0, 0.06, -0.1), (0.012, 0.115, -0.09), 0.005, 0.005)]), 0)
    legs = np.minimum(cone(mirror(p), (0.016, -0.012, -0.71), (0.034, -0.045, -0.47), 0.0066, 0.0056), box(p, (0, 0.006, -0.71), (0.02, 0.02, 0.013), 0.004))
    stock = smax(extrude(polygon(p[:, 2], p[:, 1], [(.15, .042), (.44, .036), (.45, -.095), (.41, -.1), (.3, -.034), (.15, -.026)]), p[:, 0], 0.022, 0.01), -box(p, (0, -0.0, 0.31), (0.04, 0.014, 0.05), 0.01), 0.003)
    pad = box(p, (0, -0.028, 0.455), (0.0225, 0.07, 0.009), 0.007)
    grip = pistol_grip(p, 0.095, -0.095)
    sight = np.minimum(box(p, (0, 0.05, -0.66), (0.003, 0.028, 0.006), 0.001), smax(box(p, (0, 0.082, 0.05), (0.013, 0.015, 0.006), 0.002), -box(p, (0, 0.092, 0.05), (0.003, 0.012, 0.02)), 0.001))
    body = [Part(np.minimum(recv, cover), (.105, .108, .1), 0.65, 0.45), Part(low(barrel, fins, flash, sight), DARK, 0.8, 0.38), Part(guard, POLY, 0, 0.75), Part(np.minimum(handle, legs), STEEL, 0.7, 0.4),
            Part(np.minimum(stock, grip), GREEN, 0, 0.7), Part(pad, RUBBER, 0, 0.9), Part(trigger(p, 0.03, -0.035), DARK, 0.6, 0.4)]
    can = box(p, (-0.012, -0.108, -0.09), (0.034, 0.062, 0.062), 0.006) - 0.0014 * (np.abs(np.abs(p[:, 2] + 0.09) - 0.035) < 0.004) - 0.0014 * (np.abs(p[:, 1] + 0.108) < 0.003)
    lid = box(p, (-0.012, -0.05, -0.09), (0.036, 0.008, 0.064), 0.003)
    links = np.min(np.stack([cylinder(p, (-0.036 - 0.004 * np.sin(i * .8), -0.04 + i * 0.0135, -0.09), 2, 0.0056, 0.027, 0.002) for i in range(7)]), 0)
    tips = np.min(np.stack([cone(p, (-0.036 - 0.004 * np.sin(i * .8), -0.04 + i * 0.0135, -0.115), (-0.036 - 0.004 * np.sin(i * .8), -0.04 + i * 0.0135, -0.136), 0.0046, 0.0015) for i in range(7)]), 0)
    bolt = np.minimum(cylinder(p, (0.044, 0.02, -0.05), 0, 0.0075, 0.018, 0.003), box(p, (0.0285, 0.02, -0.07), (0.003, 0.008, 0.045)))
    return body, [Part(np.minimum(can, lid), (.105, .115, .06), 0.3, 0.6), Part(np.minimum(links, tips), BRASS, 0.9, 0.3)], [Part(bolt, STEEL, 0.9, 0.3)]


def crossbow(p):
    """Built in a shed: leaf spring limbs, wooden tiller, red-dot tube."""
    tiller = extrude(polygon(p[:, 2], p[:, 1], [(-.42, .008), (-.42, -.03), (-.2, -.034), (0, -.034), (.06, -.03), (.2, -.03), (.36, -.09), (.39, -.09), (.39, .024), (.24, .022), (.1, .006)]), p[:, 0], 0.0195, 0.008)
    groove = cylinder(p, (0, 0.012, -0.2), 2, 0.0055, 0.24)
    tiller = smax(tiller, -groove, 0.002)
    q = mirror(p)
    bend = q[:, 2] + 0.4 - (q[:, 0] / 0.33) ** 2 * 0.13
    limb = np.maximum(np.maximum(np.abs(bend) - 0.0045, np.abs(q[:, 1] + 0.004) - 0.0155 + q[:, 0] * 0.026), q[:, 0] - 0.33)
    tip = cylinder(q, (0.325, -0.004, -0.275), 1, 0.0125, 0.0125, 0.003)
    lash = np.minimum(box(p, (0, -0.006, -0.4), (0.026, 0.024, 0.017), 0.006), 9) + ribs(p[:, 1] + p[:, 2] * 0.4, 0.007, 0.0014)
    stirrup = np.maximum(torus(p * v(1, 1, 0.8) + v(0, 0, -0.02), (0, -0.006, -0.37), 1, 0.043, 0.0052), p[:, 2] + 0.41)
    dot = smax(cylinder(p, (0, 0.066, -0.0), 2, 0.0195, 0.045, 0.004), -cylinder(p, (0, 0.066, 0), 2, 0.0155, 0.09), 0.001)
    mount = box(p, (0, 0.03, 0.0), (0.008, 0.02, 0.022), 0.003)
    grip = pistol_grip(p, 0.075, -0.082)
    nut = cylinder(p, (0, 0.01, -0.015), 0, 0.0125, 0.0115, 0.002)
    body = [Part(np.minimum(tiller, grip), WOOD, 0, 0.55), Part(np.minimum(limb, stirrup), STEEL, 0.8, 0.42), Part(low(tip, nut), DARK, 0.7, 0.4), Part(lash, (.16, .13, .08), 0, 0.95), Part(np.minimum(dot, mount), DARK, 0.4, 0.45),
            Part(trigger(p, 0.022, -0.028), DARK, 0.6, 0.4)]
    return body, crossbow_bolt(p - v(0, 0.013, -0.22)), [Part(crossbow_string(p), (.4, .38, .33), 0, 0.8)]


def crossbow_string(p):          # drawn: from the limb tips back to the nut
    return cone(mirror(p), (0.322, -0.002, -0.275), (0.006, 0.013, -0.02), 0.0022, 0.0022)


def crossbow_bolt(p):
    shaft = cylinder(p, (0, 0, 0.0), 2, 0.0038, 0.18, 0.001)
    head = np.minimum(cone(p, (0, 0, -0.18), (0, 0, -0.23), 0.0062, 0.0008), np.maximum(np.abs(p[:, 1]) - 0.0012, polygon(p[:, 0], p[:, 2], [(0, -.236), (.013, -.19), (-.013, -.19)])))
    fins = np.min(np.stack([np.maximum(np.abs((p @ rot("z", a))[:, 0]) - 0.0012, np.maximum(polygon((p @ rot("z", a))[:, 1], p[:, 2], [(.0, .1), (.016, .125), (.016, .168), (0, .172)]), 0)) for a in (0, 2.09, 4.19)]), 0)
    return [Part(shaft, (.055, .055, .06), 0.1, 0.5), Part(head, CHROME, 0.9, 0.3), Part(fins, (.5, .06, .04), 0, 0.7)]


def shell(p):                    # 12 gauge
    tube = cylinder(p, (0, 0, -0.006), 2, 0.0095, 0.026, 0.002)
    base = np.minimum(cylinder(p, (0, 0, 0.022), 2, 0.0098, 0.009, 0.001), cylinder(p, (0, 0, 0.031), 2, 0.0108, 0.0015, 0.0005))
    return [Part(np.maximum(tube, -base), (.36, .035, .03), 0, 0.5), Part(base, BRASS, 0.9, 0.28)]


def two_shells(p):
    return [Part(np.minimum(a.d, b.d), a.look[:3], a.look[3], a.look[4]) for a, b in zip(shell(p - v(0, 0, -0.034)), shell(p - v(0, 0, 0.034)))]


def speedloader(p):
    ring = [(np.sin(t) * 0.0128, np.cos(t) * 0.0128) for t in np.arange(6) * np.pi / 3]
    cases = np.min(np.stack([cylinder(p, (x, y, -0.006), 2, 0.0047, 0.015, 0.001) for x, y in ring]), 0)
    tips = np.min(np.stack([cone(p, (x, y, -0.02), (x, y, -0.031), 0.0042, 0.0016) for x, y in ring]), 0)
    knob = np.minimum(cylinder(p, (0, 0, 0.013), 2, 0.0205, 0.006, 0.002), cylinder(p, (0, 0, 0.026), 2, 0.009, 0.01, 0.002) + ribs(np.arctan2(p[:, 0], p[:, 1]), 0.52, 0.0007))
    return [Part(cases, BRASS, 0.9, 0.28), Part(tips, (.3, .16, .09), 0.7, 0.4), Part(knob, POLY, 0, 0.6)]


def axe(p):
    """Fire axe: red head, long hickory handle."""
    sway = p - np.stack([np.zeros(len(p)), np.zeros(len(p)), np.sin(p[:, 1] * 7 + 0.6) * 0.012], 1).astype(f32)
    handle = box(sway, (0, 0.24, 0), (0.0125, 0.4, 0.0185), 0.011)
    knob = ellipsoid(sway, (0, -0.15, 0.006), (0.0155, 0.026, 0.029))
    tape_ = np.maximum(np.abs(handle) - 0.0025, np.abs(p[:, 1] - 0.0) - 0.09) - np.sin(p[:, 1] * 320) * 0.0009
    head = polygon(p[:, 2], p[:, 1], [(.04, .575), (-.03, .58), (-.09, .605), (-.135, .635), (-.14, .56), (-.128, .47), (-.085, .5), (-.03, .52), (.04, .52)])
    thick = 0.016 - np.clip(-p[:, 2] - 0.02, 0, 1) * 0.125
    head = smax(head, np.abs(p[:, 0]) - np.maximum(thick, 0.0012), 0.003)
    pick = cone(p, (0, 0.55, 0.03), (0, 0.535, 0.125), 0.014, 0.002)
    edge = np.maximum(head, p[:, 2] + 0.105)
    blood = np.where(wobble(p, 60) + wobble(p, 140, 3) * 0.5 > 0.5 + (p[:, 2] + 0.14) * 9, 1.0, 0.0)
    return [Part(np.minimum(handle, knob), (.36, .23, .12), 0, 0.55), Part(tape_, TAPE, 0, 0.95), Part(np.minimum(np.maximum(head, -p[:, 2] - 0.105), pick), (.34, .035, .025), 0.35, 0.5),
            Part(np.where(blood > 0, edge + 0.0015, edge), CHROME, 0.9, 0.3), Part(np.where(blood > 0, edge, edge + 0.0015), (.12, .012, .01), 0.1, 0.4)]


def sledge(p):
    handle = box(p, (0, 0.26, 0), (0.0145, 0.42, 0.0175), 0.013)
    grip = np.maximum(np.abs(handle) - 0.003, np.abs(p[:, 1] + 0.02) - 0.11) - np.sin(p[:, 1] * 300 + p[:, 2] * 60) * 0.0012
    head = smax(box(p, (0, 0.655, 0), (0.042, 0.043, 0.105), 0.012), -box(mirror(p), (0.05, 0.655, 0), (0.012, 0.06, 0.035), 0.008), 0.004) + wobble(p, 90) * 0.0012
    face = np.maximum(head, 0.088 - np.abs(p[:, 2]))
    wedge = box(p, (0, 0.7, 0), (0.012, 0.004, 0.014), 0.002)
    chain = np.minimum(torus(p, (0, 0.595, 0), 1, 0.024, 0.0055), torus(p, (0, 0.58, 0.004), 1, 0.0235, 0.005))
    blood = wobble(p, 70) + wobble(p, 160, 3) * 0.6 > 0.25
    return [Part(handle, (.3, .19, .095), 0, 0.6), Part(grip, (.2, .17, .11), 0, 0.95), Part(np.maximum(head, np.abs(p[:, 2]) - 0.088), (.11, .112, .12), 0.75, 0.5), Part(np.where(blood, face + 0.0015, face), STEEL, 0.85, 0.35),
            Part(np.where(blood, face, face + 0.0015), (.12, .012, .01), 0.1, 0.4), Part(np.minimum(wedge, chain), STEEL, 0.85, 0.4)]


def crowbar(p):
    hexa = lambda q, r: np.max(np.abs(np.stack([q[:, 0] * np.cos(a) + q[:, 1] * np.sin(a) for a in (0, 1.047, 2.094)])), 0) - r
    shaft = np.maximum(hexa(np.stack([p[:, 0], p[:, 2]], 1), 0.0095), np.abs(p[:, 1] - 0.2) - 0.31)
    r = np.hypot(p[:, 2] + 0.045, p[:, 1] - 0.51)
    hook = np.maximum(np.hypot(r - 0.045, p[:, 0]) - 0.0102, 0.51 - p[:, 1])
    claw = smax(box(p, (0, 0.487, -0.098), (0.0135, 0.034, 0.0065), 0.002, rot("x", 0.28)), -box(p, (0, 0.462, -0.1), (0.0028, 0.022, 0.03), 0.001), 0.001)
    foot = box(p, (0, -0.128, -0.012), (0.0135, 0.034, 0.0065), 0.002, rot("x", -0.45))
    tape_ = np.maximum(np.abs(shaft) - 0.003, np.abs(p[:, 1] - 0.0) - 0.075) - np.sin(p[:, 1] * 330) * 0.001
    return [Part(np.minimum(shaft, hook), (.1, .16, .19), 0.55, 0.5), Part(np.minimum(claw, foot), STEEL, 0.9, 0.35), Part(tape_, TAPE, 0, 0.95)]


def piece(f, i):
    return lambda p: f(p)[i]


LENGTH_OF_PULL = 0.235      # hand to butt plate; the drawings are longer than anybody here can shoulder


def short_stock(f, start, end, wanted):
    """The same gun with everything behind `start` squeezed so that it ends at `wanted`."""
    k = (end - start) / (wanted - start)

    def squeezed(p):
        q = p.copy()
        q[:, 2] = np.where(q[:, 2] > start, start + (q[:, 2] - start) * k, q[:, 2])
        return f(q)
    return squeezed


def gun(name, f, lo, hi, cell, tris, info, mag=None, bolt=None):
    """Models of a gun: the body plus boxes for its magazine and bolt."""
    if info["stock"] > 0.2:
        end = info["right"][2] + LENGTH_OF_PULL
        f = short_stock(f, info["right"][2] + 0.05, info["stock"], end)
        info["stock"] = end
    out = [Prop(name, piece(f, 0), lo, hi, cell, tris, info, 0.03)]
    if mag:
        out.append(Prop(name + "_mag", piece(f, 1), mag[0], mag[1], cell * 0.8, mag[2], None, 0.02))
    if bolt:
        out.append(Prop(name + "_bolt", piece(f, 2), bolt[0], bolt[1], cell * 0.8, bolt[2], None, 0.02))
    return out


# Where things are on each gun: hands, muzzle, the middle of the magazine, the bolt handle and how far it travels.
WEAPONS = [
    *gun("rifle", _rifle, (-0.06, -0.27, -0.9), (0.06, 0.14, 0.45), 0.0031, 7000,
         {"right": [0, -0.1, 0.08], "left": [0, -0.028, -0.38], "muzzle": [0, 0.014, -0.89], "mag": [0, -0.15, -0.14], "bolt": [0.05, 0.026, 0], "travel": 0.08, "sight": 0.099, "stock": 0.42},
         ((-0.025, -0.27, -0.21), (0.025, 0.025, 0.0), 1400), ((0.015, 0.0, -0.1), (0.07, 0.045, 0.02), 500)),
    *gun("pistol", _pistol, (-0.03, -0.12, -0.2), (0.03, 0.06, 0.06), 0.0016, 4000,
         {"right": [0, -0.05, 0.005], "left": [0, -0.055, -0.005], "muzzle": [0, 0.024, -0.185], "mag": [0, -0.09, 0.015], "bolt": [0, 0.03, -0.01], "travel": 0.04, "sight": 0.046, "stock": 0},
         ((-0.02, -0.115, -0.045), (0.02, 0.012, 0.05), 900), ((-0.022, 0.0, -0.2), (0.022, 0.055, 0.035), 2200)),
    *gun("shotgun", shotgun, (-0.045, -0.14, -0.8), (0.035, 0.07, 0.48), 0.003, 6500,
         {"right": [0, -0.036, 0.13], "left": [0, -0.012, -0.42], "muzzle": [0, 0.026, -0.8], "mag": [0, -0.03, -0.05], "bolt": [0, -0.012, -0.42], "travel": 0.11, "sight": 0.047, "stock": 0.46, "pump": 1},
         None, ((-0.035, -0.04, -0.52), (0.035, 0.03, -0.12), 1500)),
    *gun("spas", spas, (-0.045, -0.17, -0.79), (0.045, 0.13, 0.2), 0.003, 8000,
         {"right": [0, -0.09, 0.108], "left": [0, -0.036, -0.36], "muzzle": [0, 0.028, -0.78], "mag": [0, -0.045, -0.06], "bolt": [0.05, 0.018, -0.02], "travel": 0.09, "sight": 0.072, "stock": 0.17},
         None, ((0.015, -0.01, -0.1), (0.07, 0.045, 0.02), 500)),
    *gun("smg", smg, (-0.045, -0.15, -0.48), (0.04, 0.075, 0.32), 0.0026, 6500,
         {"right": [0, -0.078, 0.078], "left": [0, -0.026, -0.255], "muzzle": [0, 0.014, -0.47], "mag": [0, -0.17, -0.155], "bolt": [-0.045, 0.022, -0.1], "travel": 0.075, "sight": 0.051, "stock": 0.3},
         ((-0.022, -0.245, -0.185), (0.022, -0.005, -0.125), 900), ((-0.06, 0.005, -0.13), (-0.012, 0.04, -0.05), 400)),
    *gun("sniper", sniper, (-0.045, -0.14, -0.985), (0.045, 0.125, 0.485), 0.0033, 8000,
         {"right": [0, -0.06, 0.112], "left": [0, -0.03, -0.33], "muzzle": [0, 0.02, -0.98], "mag": [0, -0.065, -0.07], "bolt": [0.055, -0.016, 0.086], "travel": 0.09, "sight": 0.082, "stock": 0.46},
         ((-0.022, -0.1, -0.12), (0.022, -0.015, -0.02), 500), ((-0.018, -0.035, 0.0), (0.075, 0.04, 0.13), 900)),
    *gun("revolver", revolver, (-0.025, -0.13, -0.25), (0.025, 0.065, 0.075), 0.0016, 4200,
         {"right": [0, -0.052, 0.03], "left": [0, -0.058, 0.02], "muzzle": [0, 0.028, -0.245], "mag": [0, 0.016, -0.03], "bolt": [0, 0.05, 0.04], "travel": 0.012, "sight": 0.055, "stock": 0},
         ((-0.026, -0.01, -0.1), (0.026, 0.042, -0.01), 1500), ((-0.01, 0.02, 0.02), (0.01, 0.065, 0.06), 300)),
    *gun("lmg", lmg, (-0.055, -0.17, -0.92), (0.055, 0.14, 0.475), 0.0034, 8000,
         {"right": [0, -0.09, 0.098], "left": [0, -0.034, -0.31], "muzzle": [0, 0.022, -0.91], "mag": [-0.012, -0.15, -0.09], "bolt": [0.055, 0.02, -0.05], "travel": 0.1, "sight": 0.095, "stock": 0.455},
         ((-0.065, -0.18, -0.165), (0.035, 0.065, -0.015), 1800), ((0.015, 0.0, -0.125), (0.075, 0.045, 0.0), 500)),
    *gun("crossbow", crossbow, (-0.36, -0.15, -0.5), (0.36, 0.1, 0.41), 0.0036, 6500,
         {"right": [0, -0.078, 0.078], "left": [0, -0.03, -0.24], "muzzle": [0, 0.013, -0.44], "mag": [0, 0.013, -0.12], "bolt": [0, 0.013, -0.02], "travel": -0.24, "sight": 0.066, "stock": 0.39},
         ((-0.025, -0.012, -0.47), (0.025, 0.038, -0.03), 700), ((-0.34, -0.012, -0.29), (0.34, 0.026, 0.0), 700)),
    Prop("shell", shell, (-0.014, -0.014, -0.036), (0.014, 0.014, 0.036), 0.0014, 400, None, 0.01),
    Prop("two_shells", two_shells, (-0.014, -0.014, -0.07), (0.014, 0.014, 0.07), 0.0016, 700, None, 0.01),
    Prop("speedloader", speedloader, (-0.024, -0.024, -0.036), (0.024, 0.024, 0.04), 0.0014, 900, None, 0.01),
    Prop("machete", machete, (-0.03, -0.1, -0.07), (0.03, 0.59, 0.05), 0.0026, 2600, {"right": [0, 0, 0]}, 0.02),
    Prop("bat", bat, (-0.08, -0.12, -0.08), (0.08, 0.71, 0.08), 0.0034, 3400, {"right": [0, 0.02, 0], "left": [0, -0.055, 0]}, 0.02),
    Prop("axe", axe, (-0.03, -0.19, -0.16), (0.03, 0.66, 0.14), 0.003, 3400, {"right": [0, 0.12, 0], "left": [0, -0.07, 0.006]}, 0.02),
    Prop("sledge", sledge, (-0.055, -0.17, -0.12), (0.055, 0.72, 0.12), 0.0035, 3200, {"right": [0, 0.14, 0], "left": [0, -0.08, 0]}, 0.02),
    Prop("crowbar", crowbar, (-0.02, -0.17, -0.12), (0.02, 0.58, 0.04), 0.0026, 2400, {"right": [0, 0, 0]}, 0.02),
]
