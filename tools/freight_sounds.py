"""Synthesizes the sounds of The Freight (all original, nothing sampled).  python3 tools/freight_sounds.py   (numpy, scipy)"""
import numpy as np
from rows_sounds import R, band, env, room, save, t


def ring(n, freqs, decay, rng):
    s = np.arange(n) / R
    return sum(np.sin(2 * np.pi * f * s + rng.uniform(0, 6)) * np.exp(-s / (decay * rng.uniform(.6, 1.2))) for f in freqs)


def knock():                                                         # three on sheet metal, a pause, three more. Polite.
    r = np.random.default_rng(1); x = np.zeros(int(2.7 * R))
    for at in (.05, .33, .61, 1.55, 1.83, 2.11):
        n = int(.35 * R); i = int(at * R)
        x[i:i + n] += (np.sin(2 * np.pi * 105 * np.arange(n) / R) * env(n, .002, .07) + ring(n, (310, 523, 870), .06, r) * .3 + band(r.normal(size=n), 200, 2500) * env(n, .001, .012)) * r.uniform(.85, 1)
    save("box_knock", band(room(x, .5, .5, r, 1400), 60, 2200), .75)


def scratch():                                                       # nails, slowly, from the inside
    r = np.random.default_rng(2); x = np.zeros(int(2.4 * R))
    for at in (0, .8, 1.5):
        d = r.uniform(.5, .75); n = int(d * R); i = int(at * R)
        g = band(r.normal(size=n), 1800, 5200) * (.55 + .45 * np.sign(np.sin(2 * np.pi * r.uniform(34, 48) * np.arange(n) / R)))
        x[i:i + n] += g[:len(x[i:i + n])] * (np.hanning(n) ** .7)[:len(x[i:i + n])]
    save("box_scratch", room(x, .4, .5, r, 2600), .5)


def crane():                                                         # tons of steel changing its mind
    r = np.random.default_rng(3); n = int(3.2 * R); s = t(3.2)
    f = 88 + 26 * np.sin(2 * np.pi * .4 * s) + 9 * np.sin(2 * np.pi * 1.7 * s)
    p = 2 * np.pi * np.cumsum(f) / R
    x = sum(np.sin(p * k + np.sin(p * .5)) / k for k in (1, 2.01, 3.02, 5.1, 7.3)) * (.6 + .4 * np.sin(2 * np.pi * 11 * s) ** 2)
    x += band(r.normal(size=n), 300, 1500) * .35
    save("crane_groan", room(x * np.hanning(n) ** .5, 1.6, .9, r, 1500), .8)


def lamp():                                                          # a big contactor, and then the lamp above it wakes up
    r = np.random.default_rng(4); n = int(1.3 * R); s = t(1.3)
    x = np.sin(2 * np.pi * (62 * s + 2 * np.exp(-s * 40))) * env(n, .001, .1) * 1.4 + band(r.normal(size=n), 400, 5000) * env(n, .0005, .015)
    x += np.sign(np.sin(2 * np.pi * 120 * s)) * .06 * np.minimum(s / .15, 1) * np.exp(-s / .5)
    save("lamp_on", room(x, .9, .7, r, 2400), .85)


def surge():                                                         # too much of it, and then none
    r = np.random.default_rng(5); n = int(3.4 * R); s = t(3.4)
    f = 60 * (1 + 1.6 * np.clip(s / 1.4, 0, 1) ** 2) * np.where(s < 1.45, 1, np.exp(-(s - 1.45) * 1.7))
    p = 2 * np.pi * np.cumsum(f) / R
    x = np.tanh(3 * (np.sin(p) + .6 * np.sin(p * 2) + .4 * np.sin(p * 5))) * np.where(s < 1.45, .15 + s / 1.8, .8 * np.exp(-(s - 1.45) * 1.6))
    k = int(1.45 * R); m = n - k
    x[k:] += band(r.normal(size=m), 60, 3500) * env(m, .002, .16) * 2.2
    save("power_dies", room(x, 1.2, .6, r, 2000), .95)


def train():                                                         # 14 s of freight behind the wall
    r = np.random.default_rng(6); d = 14.0; n = int(d * R); s = t(d)
    near = np.clip(np.minimum(s / 3.0, (d - s) / 3.5), 0, 1) ** 1.5
    x = band(r.normal(size=n), 28, 170) * 2.2 + band(r.normal(size=n), 170, 900) * .3
    q = .35
    while q < d - .8:
        for k in (0, .13):
            m = int(.22 * R); i = int((q + k) * R)
            x[i:i + m] += (np.sin(2 * np.pi * 74 * np.arange(m) / R) * env(m, .002, .05) * 1.7 + band(r.normal(size=m), 500, 3000) * env(m, .001, .02) * .6)
        q += .62
    sq = 2 * np.pi * np.cumsum(1450 + 160 * np.sin(2 * np.pi * .23 * s)) / R
    x += np.sin(sq) * band(r.normal(size=n), None, 8) * .9 * (s > 4) * (s < 11)
    save("train_pass", np.tanh(room(x * near, 1.0, .5, r, 900)[:n] * .9), .9)


def steam():
    r = np.random.default_rng(7); d = 4.6; n = int(d * R); s = t(d)
    x = band(r.normal(size=n), 1400, 8000) * np.minimum(s / .12, 1) * np.clip((d - s) / 1.6, 0, 1) + band(r.normal(size=n), 200, 700) * .3 * np.exp(-s)
    save("steam", x, .5)


def fence():
    r = np.random.default_rng(8); x = np.zeros(int(1.3 * R))
    for _ in range(15):
        i = int(r.uniform(0, .85) * R); n = int(.3 * R)
        x[i:i + n] += ring(n, r.uniform(1100, 4200, 5), .035, r) * r.uniform(.3, 1)
    save("fence_rattle", x, .6)


for f in (knock, scratch, crane, lamp, surge, train, steam, fence): f()
