"""Sounds of version 3: coughing, quiet kills, breaking furniture, bow, gates, a heart in the ears.
Usage: OMP_NUM_THREADS=1 python3 tools/art/hard_sounds.py"""
import numpy as np
from sounds import R, norm, band, throat, write_clip, add


def env(n, attack, fall):
    t = np.arange(n) / R
    return np.minimum(t / attack, 1) * np.exp(-t / fall)


def noise(rng, length, lo, hi, attack, fall):
    n = int(length * R)
    return norm(band(rng.normal(size=n), lo, hi), 1.0) * env(n, attack, fall)


def mix(length, *parts):
    x = np.zeros(int(length * R))
    for at, clip, gain in parts:
        i = int(at * R)
        m = min(len(clip), len(x) - i)
        x[i:i + m] += clip[:m] * gain
    return x


def crack(rng, length, count, low=300, high=5200):
    """Wood fibres giving way one after the other."""
    x = np.zeros(int(length * R))
    for at in np.sort(rng.random(count) ** 1.8) * length * 0.75:
        f = rng.uniform(low, low * 5)
        n = int(rng.uniform(0.01, 0.05) * R)
        t = np.arange(n) / R
        c = (band(rng.normal(size=n), low, high) + np.sin(2 * np.pi * f * t) * 0.8) * np.exp(-t * rng.uniform(90, 260))
        i = int(at * R)
        m = min(n, len(x) - i)
        x[i:i + m] += c[:m] * rng.uniform(0.3, 1.0)
    return x


def main():
    rng = np.random.default_rng(300)
    one = lambda pitch: throat(rng, 0.24, [pitch, pitch * 0.8, pitch * 0.55], ["ah", "uh"], 0.8, 2.4, 0.012, 0.16)
    write_clip("cough", mix(1.25, (0.0, one(165), 0.8), (0.33, one(180), 1.0), (0.62, one(140), 0.7)), 0.7)
    write_clip("quiet_kill", mix(0.95, (0.0, noise(rng, 0.3, 700, 6000, 0.03, 0.06), 0.35), (0.12, noise(rng, 0.3, 90, 900, 0.004, 0.07), 1.0),
                                  (0.16, noise(rng, 0.4, 1200, 4200, 0.03, 0.09), 0.3), (0.55, noise(rng, 0.38, 50, 240, 0.02, 0.1), 0.6)), 0.6)
    write_clip("wood_snap", mix(0.9, (0.0, noise(rng, 0.2, 120, 2600, 0.001, 0.03), 1.0), (0.01, crack(rng, 0.8, 26), 0.9)), 0.85)
    write_clip("cloth_rip", mix(0.7, (0.0, noise(rng, 0.65, 1500, 7500, 0.12, 0.35) * (0.4 + 0.6 * (rng.random(int(0.65 * R)) > 0.35)), 1.0)), 0.45)
    n = int(0.85 * R)
    t = np.arange(n) / R
    creak = np.sin(2 * np.pi * np.cumsum(180 + 90 * t + 24 * np.sin(2 * np.pi * 21 * t)) / R) * (0.5 + 0.5 * np.sign(np.sin(2 * np.pi * (26 + 14 * t) * t)))
    write_clip("bow_draw", band(creak + rng.normal(size=n) * 0.15, 250, 3000) * np.minimum(t / 0.1, 1) * np.minimum((0.85 - t) / 0.15, 1), 0.35)
    m = int(0.5 * R)
    t = np.arange(m) / R
    twang = np.sin(2 * np.pi * (118 * t + 3 * np.exp(-t * 20))) * np.exp(-t * 13) + 0.4 * np.sin(2 * np.pi * 236 * t) * np.exp(-t * 20)
    write_clip("bow_shot", mix(0.5, (0.0, twang, 0.9), (0.0, noise(rng, 0.12, 400, 4000, 0.001, 0.02), 0.7), (0.02, noise(rng, 0.3, 1500, 8000, 0.03, 0.07), 0.25)), 0.55)
    n = int(3.2 * R)
    t = np.arange(n) / R
    groan = np.tanh(3 * np.sin(2 * np.pi * np.cumsum(150 + 70 * np.sin(np.pi * t / 3.2) + 6 * np.sin(2 * np.pi * 27 * t)) / R)) * np.sin(np.pi * t / 3.2)
    write_clip("gate_open", mix(3.4, (0.0, noise(rng, 0.4, 100, 3500, 0.001, 0.06), 1.0), (0.1, band(groan, 160, 2400), 0.35), (0.1, noise(rng, 3.1, 60, 500, 0.5, 2.0), 0.35),
                                (3.0, noise(rng, 0.4, 60, 1500, 0.001, 0.08), 1.0)), 0.85)
    beat = lambda f: np.sin(2 * np.pi * f * np.arange(int(0.18 * R)) / R) * env(int(0.18 * R), 0.01, 0.045)
    write_clip("heartbeat", mix(0.7, (0.0, beat(52), 1.0), (0.24, beat(44), 0.75)), 0.8)
    write_clip("stone_hit", mix(0.5, (0.0, noise(rng, 0.1, 900, 7000, 0.0005, 0.012), 1.0), (0.13, noise(rng, 0.08, 1200, 7000, 0.0005, 0.01), 0.5), (0.21, noise(rng, 0.08, 1500, 7000, 0.0005, 0.009), 0.3)), 0.8)
    write_clip("bottle", mix(0.9, *[(rng.random() * 0.25, np.sin(2 * np.pi * rng.uniform(2200, 7800) * np.arange(int(0.3 * R)) / R) * env(int(0.3 * R), 0.0005, rng.uniform(0.02, 0.09)), 0.4) for _ in range(22)],
                             (0.0, noise(rng, 0.12, 1800, 9000, 0.0005, 0.02), 1.0)), 0.8)


main()
