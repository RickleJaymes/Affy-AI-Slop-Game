"""Makes the shots, what bullets do to bodies, and the echo after a burst. Everything is computed here; no recordings.
python3 tools/gun_sounds.py   (needs numpy and scipy)
A shot is four things on top of each other: the crack (a few ms, bright), the punch (80 to 900 Hz, where small speakers still
play it), the works of the gun (clicks of steel), and the air afterwards. An earlier version was nearly all below 120 Hz."""
import numpy as np, os
from scipy.signal import butter, sosfilt
from scipy.io import wavfile

SR = 44100
OUT = os.path.join(os.path.dirname(__file__), "..", "assets", "audio")


def flt(x, kind, f, order=2):
    return sosfilt(butter(order, f, kind, fs=SR, output="sos"), x)


def T(secs):
    return np.arange(int(secs * SR)) / SR


def save(name, x, peak=0.92):
    x = flt(x, "highpass", 38)
    x = x / (np.abs(x).max() + 1e-9) * peak
    n = len(x) // 6
    x[-n:] *= np.linspace(1, 0, n) ** 1.5
    wavfile.write(os.path.join(OUT, name + ".wav"), SR, (x * 32767).astype(np.int16))


def shot(r, secs, crack, punch, low, body, works, air, dark=7000, drive=2.4):
    """crack/punch/works/air: how loud; low: where the punch ends up (Hz); body: how long it rings (s); dark: top of the crack."""
    t = T(secs)
    n = r.standard_normal(len(t))
    low *= r.uniform(0.96, 1.04)
    a = flt(n, "bandpass", [1400, dark]) * np.exp(-t / 0.0055) * crack * 1.5
    a += flt(r.standard_normal(len(t)), "bandpass", [500, 2600]) * np.exp(-t / 0.022) * crack * 0.8
    f = low + low * 5.0 * np.exp(-t / 0.007) + low * 1.3 * np.exp(-t / 0.03)
    ph = 2 * np.pi * np.cumsum(f) / SR
    b = (np.sin(ph) + 0.5 * np.sin(2.02 * ph) + 0.25 * np.sin(3.1 * ph)) * np.exp(-t / body)
    b += flt(r.standard_normal(len(t)), "bandpass", [170, 900]) * np.exp(-t / (body * 0.8)) * 1.1
    x = a + b * punch
    x = np.tanh(x * drive) / np.tanh(drive)                         # pressed together: loud without being long
    for at, hz, g in works:                                         # slide, bolt, lever
        k = np.maximum(t - at * r.uniform(0.95, 1.05), 0)
        on = t >= at
        x += on * np.exp(-k / 0.007) * g * (flt(r.standard_normal(len(t)), "bandpass", [hz * 0.7, min(hz * 1.5, 15000)]) * 1.2 + 0.35 * np.sin(2 * np.pi * hz * k))
    w = flt(r.standard_normal(len(t)), "bandpass", [240, 2400])
    x += w * np.exp(-t / (secs * 0.2)) * np.minimum(t / 0.012, 1) * air
    return x


GUNS = {
    #               secs crack punch low  body  works                                          air  dark
    "gun_smg":      (0.30, 0.95, 0.85, 120, 0.030, [(0.030, 3600, 0.20), (0.052, 2500, 0.16)], 0.10, 8500),
    "gun_m4":       (0.45, 1.10, 1.00, 100, 0.042, [(0.036, 3000, 0.17), (0.064, 2100, 0.14)], 0.16, 9000),
    "gun_lmg":      (0.45, 1.00, 1.25, 84, 0.052, [(0.034, 2200, 0.26), (0.060, 1500, 0.20)], 0.16, 7000),
    "gun_shotgun":  (0.85, 1.00, 1.45, 74, 0.085, [], 0.28, 6000),
    "gun_aa12":     (0.50, 0.95, 1.30, 82, 0.062, [(0.055, 1700, 0.22), (0.090, 1200, 0.17)], 0.18, 6000),
    "gun_rifle":    (0.80, 1.25, 1.20, 90, 0.065, [], 0.28, 9500),
    "gun_sniper":   (1.20, 1.45, 1.40, 76, 0.090, [], 0.36, 11000),
    "gun_spas":     (0.70, 0.30, 1.50, 90, 0.110, [(0.05, 900, 0.1)], 0.16, 2600),
    "gun_revolver": (0.75, 1.20, 1.20, 96, 0.060, [], 0.26, 9000),
    "pistol_shot":  (0.38, 1.05, 0.90, 126, 0.034, [(0.030, 3900, 0.24), (0.055, 2900, 0.18)], 0.13, 8500),
}


def guns():
    for name, g in GUNS.items():
        for v in range(3):                                          # three of each, so a burst doesn't sound like a machine
            save(name if v == 0 else "%s_%d" % (name, v + 1), shot(np.random.default_rng([v, *name.encode()]), *g))


def tails():
    """The street answers once the shooting stops. A big one and a short one for rooms."""
    r = np.random.default_rng(4)
    t = T(1.7)
    x = np.zeros(len(t))
    for at, g, hz in [(0.07, 1.0, 1700), (0.16, 0.6, 1300), (0.27, 0.42, 1000), (0.43, 0.26, 800), (0.62, 0.15, 620)]:
        k = np.maximum(t - at, 0)
        x += (t >= at) * flt(r.standard_normal(len(t)), "bandpass", [130, hz]) * np.minimum(k / 0.008, 1) * np.exp(-k / 0.13) * g
    save("gun_tail", x, 0.6)
    t = T(0.5)
    x = flt(r.standard_normal(len(t)), "bandpass", [180, 1900]) * np.minimum(t / 0.004, 1) * np.exp(-t / 0.085)
    save("gun_tail_room", x, 0.6)


def bodies():
    for v in range(4):                                              # a bullet into meat: a slap and something wet
        r = np.random.default_rng(20 + v)
        t = T(0.17)
        f = r.uniform(150, 200) + 260 * np.exp(-t / 0.006)
        x = np.sin(2 * np.pi * np.cumsum(f) / SR) * np.exp(-t / 0.022)
        x += flt(r.standard_normal(len(t)), "bandpass", [700, 3400]) * np.exp(-t / 0.011) * 0.9
        for k in range(3):
            at = r.uniform(0.018, 0.06)
            d = np.maximum(t - at, 0)
            x += (t >= at) * flt(r.standard_normal(len(t)), "bandpass", [900, 2600]) * np.exp(-d / 0.008) * r.uniform(0.2, 0.4)
        save("flesh_%d" % (v + 1), np.tanh(x * 1.8), 0.85)
    for v in range(2):                                              # a head: a melon and a stick
        r = np.random.default_rng(40 + v)
        t = T(0.26)
        x = np.sin(2 * np.pi * np.cumsum(110 + 420 * np.exp(-t / 0.008)) / SR) * np.exp(-t / 0.035) * 1.1
        for k in range(6):
            at = 0.002 + k * r.uniform(0.005, 0.012)
            d = np.maximum(t - at, 0)
            x += (t >= at) * flt(r.standard_normal(len(t)), "bandpass", [1500, 6000]) * np.exp(-d / 0.0035) * r.uniform(0.5, 1.0)
        x += flt(r.standard_normal(len(t)), "bandpass", [500, 1800]) * np.minimum(t / 0.03, 1) * np.exp(-t / 0.05) * 0.5
        save("skull_%d" % (v + 1), np.tanh(x * 1.6), 0.88)
    r = np.random.default_rng(60)                                   # it's dead: short, low, for the one who shot only
    t = T(0.16)
    x = np.sin(2 * np.pi * np.cumsum(190 + 330 * np.exp(-t / 0.012)) / SR) * np.exp(-t / 0.032) + 0.35 * np.sin(2 * np.pi * 1150 * t) * np.exp(-t / 0.014)
    save("kill_tick", x, 0.7)
    r = np.random.default_rng(61)                                   # ringing off steel
    t = T(0.3)
    x = sum(np.sin(2 * np.pi * f * t) * np.exp(-t / d) for f, d in [(1870, 0.05), (2930, 0.035), (4410, 0.025), (6150, 0.015)]) + flt(r.standard_normal(len(t)), "highpass", 2500) * np.exp(-t / 0.006) * 2
    save("ping_steel", x, 0.6)


if __name__ == "__main__":
    guns()
    tails()
    bodies()
