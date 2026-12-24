"""The animals of the town, in pieces that the game moves: body, head, leg, tail. Nose toward -Z.
Body: origin on the ground between the feet. Head, leg and tail: origin where they turn."""
import numpy as np

from sdf import cone, ellipsoid, length, rot, smin, torus, v, wobble
from props import Part, Prop, mirror

FUR = (.33, .18, .08)
CREAM = (.4, .33, .24)
BLACK = (.02, .015, .013)
HIDE = (.19, .115, .062)


def fur(p, k=1.0):
    return (wobble(p, 60) * .003 + wobble(p, 26, 2) * .004) * k


def dog_body(p):
    m = mirror(p)
    d = smin(ellipsoid(p, (0, .47, -.16), (.115, .15, .19)), ellipsoid(p, (0, .485, .14), (.095, .115, .22)), .09)
    d = smin(d, ellipsoid(m, (.065, .43, .27), (.055, .11, .09)), .05)              # haunches
    d = smin(d, ellipsoid(m, (.075, .46, -.23), (.05, .11, .075)), .04)             # shoulders
    d = smin(d, cone(p, (0, .53, -.27), (0, .64, -.37), .085, .068), .06) - fur(p)
    chest = np.maximum(d - .002, np.maximum(p[:, 2] + .17, p[:, 1] - .47 + .3 * (p[:, 2] + .3)))
    collar = torus(p @ rot('x', .75) , v(0, .592, -.328) @ rot('x', .75), 1, .078, .012)
    return [Part(d, FUR, 0, .95, 1.0), Part(chest, CREAM, 0, .95), Part(collar, (.5, .03, .025), 0, .5)]


def dog_head(p):
    m = mirror(p)
    d = smin(ellipsoid(p, (0, .055, -.06), (.07, .068, .085)), cone(p, (0, .035, -.11), (0, .018, -.215), .043, .029), .04)
    d = smin(d, cone(p, (0, .0, .02), (0, .04, -.03), .062, .06), .04)
    ear = np.minimum(cone(m, (.045, .115, -.03), (.082, .1, -.03), .026, .028, (v(0, 0, 1), .45)), cone(m, (.082, .1, -.03), (.096, .02, -.045), .028, .015, (v(1, 0, 0), .45)))
    d = smin(d, ear, .012) - fur(p, .6)
    muzzle = np.maximum(d - .0018, np.maximum(p[:, 2] + .125, p[:, 1] - .05))
    mouth = np.maximum(cone(m, (.0, -.004, -.2), (.034, .0, -.13), .006, .005), -d - .006)
    eye = length(m - v(.0375, .075, -.118)) - .0125
    nose = ellipsoid(p, (0, .034, -.238), (.019, .014, .013))
    return [Part(d, FUR, 0, .95, 1.0), Part(muzzle, CREAM, 0, .95), Part(np.minimum(eye, nose), BLACK, 0, .15), Part(mouth, (.08, .03, .03), 0, .6)]


def dog_leg(p):
    d = smin(cone(p, (0, .03, 0), (0, -.17, .012), .05, .03), cone(p, (0, -.17, .012), (0, -.37, -.004), .027, .021), .02)
    d = smin(d, ellipsoid(p, (0, -.385, -.022), (.03, .024, .045)), .015) - fur(p, .5)
    sock = np.maximum(d - .0016, p[:, 1] + .3)
    return [Part(d, FUR, 0, .95, 1.0), Part(sock, CREAM, 0, .95)]


def dog_tail(p):
    d = smin(cone(p, (0, 0, 0), (0, .08, .12), .026, .03), cone(p, (0, .08, .12), (0, .2, .17), .03, .012), .03) - fur(p, 1.2)
    return [Part(d, FUR, 0, .95, 1.0), Part(np.maximum(d - .0016, .14 - p[:, 1]), CREAM, 0, .95)]


def deer_body(p):
    m = mirror(p)
    d = smin(ellipsoid(p, (0, .98, -.26), (.17, .23, .3)), ellipsoid(p, (0, 1.0, .24), (.155, .19, .34)), .14)
    d = smin(d, ellipsoid(m, (.09, .93, .46), (.085, .2, .15)), .07)
    d = smin(d, ellipsoid(m, (.1, .95, -.38), (.075, .18, .12)), .06)
    d = smin(d, cone(p, (0, 1.08, -.46), (0, 1.42, -.68), .125, .075), .09) - fur(p, 1.4)
    belly = np.maximum(d - .003, p[:, 1] - .86)
    rump = np.maximum(d - .003, np.maximum(.6 - p[:, 2], length(p - v(0, 1.0, .62)) - .16))
    tail = ellipsoid(p, (0, 1.02, .62), (.035, .1, .035))
    return [Part(np.minimum(d, tail), HIDE, 0, .95, 1.0), Part(np.minimum(belly, rump), (.3, .26, .2), 0, .95)]


def deer_head(p):
    m = mirror(p)
    d = smin(ellipsoid(p, (0, .06, -.05), (.066, .075, .1)), cone(p, (0, .035, -.12), (0, -.03, -.29), .054, .032), .05)
    d = smin(d, cone(p, (0, -.03, .02), (0, .04, -.03), .07, .06), .04)
    d = smin(d, cone(m, (.05, .1, .0), (.17, .16, .03), .026, .03, (v(0, 0, 1), .4)), .015) - fur(p, .8)
    bone = np.full(len(p), 9.0)
    path = [(.03, .12, -.01), (.09, .27, .07), (.2, .4, .06), (.24, .56, -.04)]
    for i in range(3):
        bone = np.minimum(bone, cone(m, path[i], path[i + 1], .016 - i * .003, .013 - i * .004))
    for a, b in (((.05, .18, .02), (.07, .27, -.1)), ((.15, .34, .065), (.16, .5, .02)), ((.2, .4, .06), (.31, .5, .1))):
        bone = np.minimum(bone, cone(m, a, b, .011, .004))
    eye = length(m - v(.056, .075, -.1)) - .017
    nose = ellipsoid(p, (0, -.022, -.315), (.022, .017, .014))
    return [Part(d, HIDE, 0, .95, 1.0), Part(bone, (.27, .2, .13), 0, .6), Part(np.minimum(eye, nose), BLACK, 0, .1)]


def deer_leg(p):
    d = smin(cone(p, (0, .05, 0), (0, -.36, .03), .085, .038), cone(p, (0, -.36, .03), (0, -.84, -.01), .033, .022), .03) - fur(p, .6)
    hoof = cone(p, (0, -.85, -.015), (0, -.9, -.03), .026, .034)
    return [Part(d, HIDE, 0, .95, 1.0), Part(hoof, (.05, .04, .035), 0, .5)]


def rat(p):
    m = mirror(p)
    d = smin(ellipsoid(p, (0, .036, .03), (.032, .033, .062)), cone(p, (0, .034, -.03), (0, .024, -.092), .024, .008), .02) - fur(p, .35)
    d = np.minimum(d, ellipsoid(m, (.025, .008, -.02), (.008, .007, .016)))
    d = np.minimum(d, ellipsoid(m, (.028, .008, .06), (.009, .008, .02)))
    skin = np.minimum(ellipsoid(m, (.021, .058, -.045), (.012, .013, .005)), ellipsoid(p, (0, .024, -.1), (.004, .004, .004)))
    tail = np.minimum(cone(p, (0, .02, .085), (.03, .008, .16), .007, .005), cone(p, (.03, .008, .16), (-.01, .006, .25), .005, .002))
    return [Part(d, (.13, .1, .085), 0, .9, 1.0), Part(np.minimum(skin, tail), (.45, .26, .23), 0, .7), Part(length(m - v(.013, .044, -.067)) - .0045, BLACK, 0, .1)]


ANIMALS = [
    Prop("dog_body", dog_body, (-.16, .28, -.48), (.16, .75, .42), .0095, 1800, None, .1, (.35, .1)),
    Prop("dog_head", dog_head, (-.14, -.09, -.28), (.14, .16, .1), .006, 1600, None, .06, (.35, .1)),
    Prop("dog_leg", dog_leg, (-.07, -.42, -.09), (.07, .1, .08), .0062, 420, None, .06, (.35, .1)),
    Prop("dog_tail", dog_tail, (-.06, -.05, -.05), (.06, .24, .22), .006, 260, None, .06, (.35, .1)),
    Prop("deer_body", deer_body, (-.26, .66, -.82), (.26, 1.54, .74), .018, 1600, None, .16, (.35, .1)),
    Prop("deer_head", deer_head, (-.35, -.13, -.36), (.35, .6, .16), .0092, 1500, None, .1, (.35, .1)),
    Prop("deer_leg", deer_leg, (-.11, -.92, -.11), (.11, .16, .13), .0095, 380, None, .1, (.35, .1)),
    Prop("rat", rat, (-.05, 0, -.11), (.05, .08, .26), .0036, 700, None, .03, (.35, .1)),
]
