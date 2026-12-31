"""Synthesizes the sounds of The Rows (all original, nothing sampled).  python3 tools/rows_sounds.py   (numpy, scipy)"""
import pathlib, wave
import numpy as np
from scipy.signal import butter, sosfilt

R = 44100
OUT = pathlib.Path(__file__).resolve().parents[1] / "assets/audio"


def band(x, lo, hi, order=2):
    kind = "bandpass" if lo and hi else "lowpass" if hi else "highpass"
    return sosfilt(butter(order, [lo, hi] if lo and hi else hi or lo, kind, fs=R, output="sos"), x)


def t(s): return np.arange(int(s * R)) / R


def env(n, a, d):
    x = np.arange(n) / R
    return np.minimum(x / a, 1) * np.exp(-np.maximum(x - a, 0) / d)


def room(x, seconds, wet, rng, bright=3000):
    m = int(seconds * R)
    ir = band(rng.normal(size=m) * np.exp(-6 * np.arange(m) / m), 150, bright)
    ir /= np.sqrt((ir ** 2).sum())
    n = len(x) + m
    return (np.pad(x, (0, m)) + wet * np.fft.irfft(np.fft.rfft(x, n) * np.fft.rfft(ir, n), n))


def save(name, x, peak):
    f = min(len(x) // 6, 600)
    x = x / np.abs(x).max() * peak
    x[-f:] *= np.linspace(1, 0, f)
    with wave.open(str(OUT / (name + ".wav")), "wb") as w:
        w.setnchannels(1); w.setsampwidth(2); w.setframerate(R)
        w.writeframes((x * 32767).astype("<i2").tobytes())


def corn():
    r = np.random.default_rng(1); x = np.zeros(int(.7 * R))
    for _ in range(26):
        i = r.integers(0, int(.5 * R)); n = int(r.uniform(.02, .09) * R)
        x[i:i + n] += band(r.normal(size=n), r.uniform(1500, 3500), 9000) * np.hanning(n) * r.uniform(.2, 1)
    save("corn_rustle", x, .5)


def feeding():
    r = np.random.default_rng(2); x = np.zeros(int(1.6 * R))
    for at in (.05, .42, .7, 1.15):
        n = int(.22 * R); s = t(.22)
        wet = band(r.normal(size=n), 300, 1800) * env(n, .02, .06)
        pops = np.sin(2 * np.pi * (240 - 500 * s) * s) * env(n, .004, .03)
        i = int(at * R); x[i:i + n] += wet * r.uniform(.6, 1) + pops * .5
    save("feeding", x, .55)


def bang():
    r = np.random.default_rng(3); n = int(.5 * R); s = t(.5)
    x = np.sin(2 * np.pi * (70 * s + 3 * np.exp(-s * 30))) * env(n, .002, .09) + band(r.normal(size=n), 200, 1600) * env(n, .001, .03) * .7
    for k in range(5): x += np.sin(2 * np.pi * r.uniform(300, 900) * s) * env(n, .001, .02) * .2
    save("door_bang", room(x, .4, .5, r), .95)


def scream():
    r = np.random.default_rng(4); n = int(1.9 * R); s = t(1.9)
    f = 520 + 330 * np.minimum(s / .25, 1) - 260 * np.maximum(s - .7, 0) + 30 * np.sin(2 * np.pi * 7 * s) + 25 * band(r.normal(size=n), None, 30) * 8
    p = 2 * np.pi * np.cumsum(f) / R
    v = sum(np.sin(p * k) / k ** .7 for k in range(1, 9)) * (1 + .5 * np.sin(p * .5))
    v = band(v, 900, 1500) + band(v, 2300, 3200) * .7 + band(r.normal(size=n), 1500, 4000) * .3
    v *= np.minimum(s / .08, 1) * np.clip((1.9 - s) / .8, 0, 1)
    save("scream_far", band(room(v, 2.6, 2.2, r, 1800), 250, 1900), .6)


def engine():
    r = np.random.default_rng(5)
    n = int(2.6 * R); s = t(2.6); x = np.zeros(n)
    for a in (0, .45, .9, 1.35):                                     # it cranks
        m = int(.42 * R); q = t(.42)
        g = np.sign(np.sin(2 * np.pi * (150 + 40 * np.sin(2 * np.pi * 9 * q)) * q)) * (1 + .7 * np.sin(2 * np.pi * 9 * q))
        x[int(a * R):int(a * R) + m] += band(g + r.normal(size=m) * .3, 120, 1400) * np.hanning(m) ** .4 * .5
    f = 18 + 22 * np.clip((s - 1.75) / .7, 0, 1); p = 2 * np.pi * np.cumsum(f) / R
    x += band((np.maximum(np.sin(p), 0) ** 6 + np.maximum(np.sin(p * 2 + .4), 0) ** 8) * 3 + r.normal(size=n) * .15, 30, 900) * (s > 1.75)
    save("harvester_start", np.tanh(x * 2), .95)
    s = t(2.0); n = len(s); p = 2 * np.pi * 32 * s                    # whole turns in two seconds: it loops
    ns = np.fft.irfft(np.fft.rfft(r.normal(size=n)) * (np.fft.rfftfreq(n, 1 / R) < 3500), n)
    x = (np.maximum(np.sin(p), 0) ** 6 + .7 * np.maximum(np.sin(p * 2 + .4), 0) ** 8 + .4 * np.sin(p * .5)) * 1.4 + ns * .25 * (1.2 + np.sin(2 * np.pi * 8 * s))
    save_loop("harvester_run", np.tanh(x * 1.4), .9)


def save_loop(name, x, peak):
    x = x / np.abs(x).max() * peak
    with wave.open(str(OUT / (name + ".wav")), "wb") as w:
        w.setnchannels(1); w.setsampwidth(2); w.setframerate(R)
        w.writeframes((x * 32767).astype("<i2").tobytes())


def hogs():
    r = np.random.default_rng(6)
    for i in range(3):
        d = (.35, .5, .28)[i]; n = int(d * R); s = t(d)
        f = (95, 80, 120)[i] + 25 * np.sin(2 * np.pi * 3 * s)
        g = np.sign(np.sin(2 * np.pi * np.cumsum(f) / R)) * .5 + r.normal(size=n) * .5
        save(f"hog_{i + 1}", band(g * (1 + np.sin(2 * np.pi * 27 * s)), 180, 1300) * np.hanning(n) ** .6, .6)


def clock():
    r = np.random.default_rng(7); n = int(.12 * R); s = t(.12)
    save("tick", np.sin(2 * np.pi * 2100 * s) * env(n, .0005, .008) + band(r.normal(size=n), 900, 5000) * env(n, .0005, .006) + np.sin(2 * np.pi * 320 * s) * env(n, .001, .02) * .5, .5)


def omen():                                                          # the hour comes off its hook: a low bell, backwards
    r = np.random.default_rng(8); n = int(4.5 * R); s = t(4.5)
    x = sum(np.sin(2 * np.pi * 55 * k * s * (1 - .004 * s)) * a for k, a in ((1, 1), (2.02, .7), (2.97, .5), (4.2, .3), (5.4, .2)))
    x *= (s / 4.2) ** 3 * (s < 4.2)
    save("hour_slips", room(x + band(r.normal(size=n), 200, 700) * (s / 4.2) ** 4 * (s < 4.2) * .5, 1.5, .8, r, 1200), .85)


def crank():
    r = np.random.default_rng(9); x = np.zeros(int(1.2 * R))
    for i in range(9):
        n = int(.09 * R); s = t(.09); k = int(i * .12 * R)
        x[k:k + n] += (np.sin(2 * np.pi * (780 + 40 * (i % 2)) * s) * .6 + band(r.normal(size=n), 700, 4000)) * env(n, .001, .015)
    save("ratchet", room(x, .3, .3, r), .7)


if __name__ == "__main__":
    for f in (corn, feeding, bang, scream, engine, hogs, clock, omen, crank): f()
