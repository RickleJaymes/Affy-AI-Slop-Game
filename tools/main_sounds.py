"""Synthesizes the sounds of Main Street (all original, nothing sampled).  python3 tools/main_sounds.py   (numpy, scipy)"""
import numpy as np
from rows_sounds import R, band, env, room, save, t
from freight_sounds import ring


def shutter():                                                       # slats over a drum, faster and faster, and a stop
    r = np.random.default_rng(1); x = np.zeros(int(2.5 * R)); at = .05; gap = .1
    while at < 1.75:
        n = int(.09 * R); i = int(at * R)
        x[i:i + n] += (ring(n, (410, 690, 1130, 1870), .025, r) * .35 + band(r.normal(size=n), 300, 5200) * env(n, .001, .018)) * r.uniform(.6, 1)
        at += gap; gap = max(.035, gap * .95)
    n = int(.6 * R); i = int(1.78 * R)
    x[i:i + n] += np.sin(2 * np.pi * 74 * np.arange(n) / R) * env(n, .002, .12) * 1.6 + ring(n, (210, 388, 655, 1210), .16, r) * .4
    save("shutter_up", room(x, .6, .7, r, 3200), .75)


def tower():                                                         # one stroke, from high up
    r = np.random.default_rng(2); n = int(4.2 * R); s = np.arange(n) / R
    x = sum(a * np.sin(2 * np.pi * 98 * k * s + r.uniform(0, 6)) * np.exp(-s / d) for k, a, d in ((1, 1, 2.4), (2, .8, 1.7), (2.4, .6, 1.2), (3, .45, .9), (4.02, .4, .7), (5.43, .25, .4), (6.8, .18, .25)))
    x += band(r.normal(size=n), 500, 4000) * env(n, .001, .02) * .7
    save("tower_bell", room(x, 1.5, .5, r, 2600), .8)


def till():                                                          # somebody sold something
    r = np.random.default_rng(3); x = np.zeros(int(1.1 * R))
    for at, f in ((.0, (190, 320)), (.1, (2093, 4190, 6280)), (.2, (2637, 5274))):
        n = int(.8 * R); i = int(at * R)
        x[i:i + n] += ring(n, f, .22 if f[0] > 1000 else .03, r)[:len(x[i:i + n])] * (.5 if f[0] > 1000 else 1)
    n = int(.12 * R); i = int(.34 * R); x[i:i + n] += band(r.normal(size=n), 200, 2400) * env(n, .002, .03)
    save("till", room(x, .25, .25, r, 5000), .55)


def flash():                                                         # a charge whines up, a shutter, a bulb
    r = np.random.default_rng(4); n = int(2.0 * R); s = t(2.0)
    f = 1200 + 5200 * (s / 1.5) ** 2
    x = np.sin(2 * np.pi * np.cumsum(f) / R) * .05 * (s < 1.5) * np.minimum(s / .3, 1)
    i = int(1.5 * R); m = n - i
    x[i:] += band(r.normal(size=m), 200, 6500) * env(m, .0005, .05) + np.sin(2 * np.pi * 90 * np.arange(m) / R) * env(m, .001, .06)
    save("photo", room(x, .3, .3, r, 5000), .6)


if __name__ == "__main__":
    shutter(); tower(); till(); flash()
