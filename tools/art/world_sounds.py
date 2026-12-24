"""Synthesizes what the places of the town sound like: the fair's music box, the drive-in's projector,
the radios of the three kitchens, the chapel bell, ringing phones. All original, nothing sampled.
Usage: OMP_NUM_THREADS=1 python3 tools/art/world_sounds.py"""
import numpy as np
from concurrent.futures import ProcessPoolExecutor
from sounds import R, norm, band, loop_noise, loop_reverb, add, lfo, write_loop, write_clip


def hz(note):
    return 440.0 * 2 ** ((note - 69) / 12)


def pluck(f, length, bright, rng):
    """Karplus-Strong string."""
    n = int(length * R)
    p = max(int(R / f), 2)
    s = band(rng.uniform(-1, 1, p * 3), None, bright)[-p:]
    out = np.empty(n)
    buf = s - s.mean()
    for i in range(0, n, p):
        m = min(p, n - i)
        out[i:i + m] = buf[:m]
        buf = 0.497 * (buf + np.roll(buf, 1))
    return out * np.minimum(1, np.linspace(6, 0, n))


def bell(f, length, parts, rng):
    t = np.arange(int(length * R)) / R
    return sum(a * np.exp(-t * d) * np.sin(2 * np.pi * f * r * t + rng.random() * 6) for r, a, d in parts)


def radio(x, rng, drive=1.6):
    """A small speaker in a bad mood."""
    n = len(x)
    x = band(np.tanh(norm(x, 1.0) * drive), 260, 3600)
    hiss = band(rng.normal(size=n), 900, 4200) * 0.012 * (0.5 + lfo(n, 5))
    pops = np.zeros(n)
    for _ in range(int(n / R * 1.3)):
        pops[rng.integers(n - 60)] = rng.uniform(-0.5, 0.5)
    return norm(x, 0.8) + hiss + band(pops, 500, 5000)


def music_box():
    """A waltz in minor that has been running for too long: some teeth are bent, some are gone."""
    rng = np.random.default_rng(11)
    beat = 0.52
    tune = [(0, 76), (1, 72), (2, 69), (3, 71), (5, 68), (6, 72), (7, 69), (8, 64), (9, 65), (11, 64),
            (12, 74), (13, 71), (14, 68), (15, 72), (17, 69), (18, 71), (19, 68), (20, 64), (21, 69)]
    low = [57, 56, 57, 53, 52, 57, 52, 57]
    n = int(beat * 24 * 2 * R)
    x = np.zeros(n)
    parts = [(1, 1, 3.2), (3.01, 0.32, 6), (5.4, 0.16, 11), (8.9, 0.06, 20)]
    for turn in (0, 1):
        for at, note in tune:
            if turn and rng.random() < 0.22:
                continue                 # a tooth is missing
            bend = -0.6 if note in (68, 72) else rng.uniform(-0.12, 0.05)
            add(x, (at + turn * 24) * beat + rng.uniform(0, 0.03) + 0.05 * turn, bell(hz(note + 12 + bend), 2.2, parts, rng), 0.5)
        for bar, note in enumerate(low):
            for q in (0, 1, 2):
                add(x, (bar * 3 + q + turn * 24) * beat, bell(hz(note + (0 if q == 0 else 7 + q * 3) - 0.15), 1.6, parts, rng), 0.24 if q else 0.36)
    x = loop_reverb(x, 2.6, 0.5, rng, 5000)
    # The motor drags: slow wow
    t = (np.arange(n) + 210 * np.sin(2 * np.pi * 7 * np.arange(n) / n)) % n
    x = np.interp(t, np.arange(n), x)
    write_loop("music_box", x, np.roll(x, 300), 0.09)


def wheel():
    """Old iron going round: a groan every few seconds over a low rumble."""
    rng = np.random.default_rng(12)
    n = int(12 * R)
    x = band(loop_noise(n, lambda f: 1 / (f + 40), rng), 30, 220) * 0.5
    for at in (0.6, 3.4, 5.2, 8.1, 10.3):
        length = rng.uniform(0.9, 1.9)
        m = int(length * R)
        t = np.arange(m) / R
        f = rng.uniform(210, 380) * (1 + 0.25 * np.sin(np.pi * t / length) + 0.012 * np.sin(2 * np.pi * 27 * t))
        g = np.tanh(3 * np.sin(2 * np.pi * np.cumsum(f) / R) * (0.6 + 0.4 * np.sin(2 * np.pi * 33 * t)))
        add(x, at, band(g, 200, 2600) * np.sin(np.pi * t / length) ** 2, 0.16)
    x = loop_reverb(x, 1.8, 0.4, rng, 2500)
    write_loop("wheel", x, np.roll(x, 900), 0.08)


def projector():
    rng = np.random.default_rng(13)
    n = int(6 * R)
    t = np.arange(n) / R
    x = np.zeros(n)
    tick = band(rng.normal(size=int(0.02 * R)), 900, 5200) * np.exp(-np.arange(int(0.02 * R)) / 150)
    for i in range(6 * 18):
        add(x, i / 18, tick, 0.5 if i % 2 else 0.8)
    hum = np.sin(2 * np.pi * 60 * t) * 0.3 + np.sin(2 * np.pi * 180 * t) * 0.12
    tone = np.sin(2 * np.pi * 430 * t) * 0.1 * (lfo(n, 1) > 0.9)
    x = x * 0.6 + hum + tone + band(loop_noise(n, lambda f: 1 / (f + 200), rng), 300, 3000) * 0.3
    write_loop("projector", x, x, 0.07)


def strum(x, at, notes, rng, gain, bright=2600, length=0.7, spread=0.012):
    for i, note in enumerate(notes):
        add(x, at + i * spread, pluck(hz(note), length, bright, rng), gain)


def radio_taco():
    """Quick, sunny and slightly out of tune."""
    rng = np.random.default_rng(21)
    beat = 60 / 132
    chords = [[48, 55, 60, 64, 67], [43, 55, 59, 62, 67], [43, 55, 59, 65, 67], [48, 55, 60, 64, 67], [41, 53, 57, 60, 65], [48, 55, 60, 64, 67], [43, 55, 59, 65, 67], [48, 55, 60, 64, 67]]
    tune = [(0, 76), (.5, 79), (1, 84), (2, 83), (2.5, 84), (3, 79), (4, 77), (4.5, 79), (5, 83), (6, 86), (7, 83), (8, 77), (8.5, 79), (9, 83), (10, 81), (10.5, 83), (11, 79), (12, 84), (12.5, 83), (13, 79), (14, 76),
            (16, 81), (16.5, 84), (17, 89), (18, 88), (18.5, 86), (19, 84), (20, 88), (20.5, 86), (21, 84), (22, 79), (23, 76), (24, 77), (24.5, 79), (25, 83), (26, 86), (26.5, 83), (27, 79), (28, 84), (29, 79), (30, 84)]
    n = int(32 * 2 * beat * R)
    x = np.zeros(n)
    shaker = band(rng.normal(size=int(0.05 * R)), 3000, 9000) * np.exp(-np.arange(int(0.05 * R)) / 500)
    for turn in range(2):
        o = turn * 32 * beat
        for bar, c in enumerate(chords):
            for q in range(4):
                add(x, o + (bar * 4 + q) * beat, pluck(hz(c[0] - (5 if q == 2 else 0) - (0 if q % 2 == 0 else 0)), 0.5, 900, rng), 1.1 if q % 2 == 0 else 0)
                strum(x, o + (bar * 4 + q + 0.5) * beat, c[1:], rng, 0.33, 3200, 0.3, 0.006)
                for e in (0, .5, .75):
                    add(x, o + (bar * 4 + q + e) * beat, shaker, 0.16)
        for at, note in tune:
            for d in (0, 4 if note % 12 in (0, 5, 7) else 3):       # in thirds, below
                add(x, o + at * beat, pluck(hz(note - d + 0.06), 0.6, 5200, rng), 0.5)
    y = radio(loop_reverb(x, 0.7, 0.2, rng), rng)
    write_loop("radio_taco", y, y, 0.1)


def radio_bunny():
    """Slow electric piano, rain on a window, nothing the matter at all."""
    rng = np.random.default_rng(22)
    beat = 60 / 74
    chords = [[41, 60, 64, 67, 69], [40, 59, 62, 67, 71], [38, 57, 60, 65, 69], [43, 58, 62, 65, 69], [41, 57, 60, 64, 67], [40, 55, 59, 62, 67], [38, 57, 60, 64, 65], [36, 55, 59, 64, 67]]
    tune = [(1, 76), (2.5, 74), (3, 72), (5, 71), (6.5, 74), (9, 72), (10, 69), (11, 72), (13.5, 74), (17, 79), (18.5, 76), (19, 72), (21, 74), (22.5, 71), (25, 69), (26, 72), (27, 76), (29, 74), (30, 71)]
    n = int(32 * beat * R)
    x = np.zeros(n)
    piano = [(1, 1, 2.2), (2, 0.22, 3.5), (4.0, 0.12, 7), (7.0, 0.05, 14)]
    kick = np.sin(2 * np.pi * np.cumsum(48 + 70 * np.exp(-np.arange(int(0.2 * R)) / 700)) / R) * np.exp(-np.arange(int(0.2 * R)) / 2600)
    hat = band(rng.normal(size=int(0.05 * R)), 4000, 9000) * np.exp(-np.arange(int(0.05 * R)) / 450)
    for bar, c in enumerate(chords):
        o = bar * 4 * beat
        add(x, o, bell(hz(c[0]), 2.6, [(1, 1, 1.4), (2, 0.2, 3)], rng), 0.7)
        for at in (0, 1.5, 2.66):
            for i, note in enumerate(c[1:]):
                add(x, o + at * beat + i * 0.014, bell(hz(note), 2.0, piano, rng), 0.2 if at else 0.28)
        for q in range(4):
            add(x, o + q * beat, kick if q % 2 == 0 else band(hat, 1200, 4000), 0.7 if q % 2 == 0 else 0.5)
            add(x, o + (q + 0.62) * beat, hat, 0.12)
    for at, note in tune:
        add(x, at * beat + 0.02, bell(hz(note), 1.8, piano, rng), 0.42)
    y = radio(loop_reverb(x, 1.4, 0.25, rng), rng, 1.2)
    write_loop("radio_bunny", y, y, 0.09)


def radio_bbq():
    """Twelve bars of somebody's back porch."""
    rng = np.random.default_rng(23)
    beat = 60 / 96
    roots = [40, 45, 40, 40, 45, 45, 40, 40, 47, 45, 40, 47]
    n = int(48 * beat * R)
    x = np.zeros(n)
    stomp = band(rng.normal(size=int(0.15 * R)), 50, 260) * np.exp(-np.arange(int(0.15 * R)) / 1500)
    clap = band(rng.normal(size=int(0.09 * R)), 900, 3800) * np.exp(-np.arange(int(0.09 * R)) / 700)
    scale = [64, 67, 69, 70, 71, 74, 76]
    for bar, r in enumerate(roots):
        o = bar * 4 * beat
        for q in range(4):
            for swing, step in ((0, 7), (0.66, 7 if q % 2 == 0 else 9)):
                add(x, o + (q + swing) * beat, pluck(hz(r), 0.5, 1500, rng), 0.7)
                add(x, o + (q + swing) * beat, pluck(hz(r + (step if swing == 0 else (9 if q % 2 == 0 else 7))), 0.45, 1800, rng), 0.5)
            add(x, o + q * beat, stomp if q % 2 == 0 else clap, 0.9 if q % 2 == 0 else 0.5)
        if bar % 4 in (1, 3):              # the guitar answers
            for at in (0, 0.66, 1, 1.66, 2, 2.66):
                if rng.random() < 0.85:
                    m = pluck(hz(scale[rng.integers(len(scale))]), 0.9, 4200, rng)
                    add(x, o + at * beat, m, 0.75)
    y = radio(loop_reverb(x, 0.9, 0.18, rng), rng, 2.2)
    write_loop("radio_bbq", y, y, 0.1)


def clips():
    rng = np.random.default_rng(31)
    # Chapel bell, low and cracked
    x = bell(174, 6.5, [(0.5, 0.7, 0.55), (1, 1, 0.8), (1.19, 0.6, 1.1), (1.5, 0.35, 1.3), (2.0, 0.6, 1.4), (2.52, 0.25, 2.4), (3.01, 0.2, 3), (4.1, 0.12, 5), (5.4, 0.08, 8)], rng)
    x[:int(0.03 * R)] += band(rng.normal(size=int(0.03 * R)), 300, 3000) * 0.4
    write_clip("bell", x, 0.8)
    # Two old bells and a clapper
    t = np.arange(int(1.9 * R)) / R
    hits = (np.sin(2 * np.pi * 22 * t) > 0.6).astype(float)
    env = lfilter_decay(hits)
    x = env * (np.sin(2 * np.pi * 1320 * t) + 0.8 * np.sin(2 * np.pi * 1585 * t) + 0.3 * np.sin(2 * np.pi * 3710 * t)) * np.minimum(1, (1.9 - t) * 4)
    write_clip("phone_ring", x, 0.7)
    # Swing chain
    m = int(1.5 * R)
    t = np.arange(m) / R
    x = np.zeros(m)
    for at, f0, f1, length in ((0, 690, 900, 0.5), (0.75, 940, 610, 0.6)):
        i = int(at * R); q = int(length * R); u = np.arange(q) / q
        f = f0 + (f1 - f0) * u + 26 * np.sin(2 * np.pi * 41 * u * length)
        x[i:i + q] += np.tanh(4 * np.sin(2 * np.pi * np.cumsum(f) / R)) * np.sin(np.pi * u) ** 1.5
    write_clip("swing", band(x, 500, 4500), 0.4)
    # A dozen crows leaving at once
    m = int(1.8 * R)
    x = np.zeros(m)
    for _ in range(15):
        at = rng.uniform(0, 0.5); rate = rng.uniform(8, 12)
        for i in range(int((1.7 - at) * rate)):
            q = int(0.07 * R); j = int((at + i / rate) * R)
            if j + q < m:
                x[j:j + q] += band(rng.normal(size=q), 180, 1800) * np.hanning(q) * np.exp(-i * 0.13)
    write_clip("wings", x, 0.6)
    # A tube giving up
    m = int(0.7 * R); t = np.arange(m) / R
    x = np.sign(np.sin(2 * np.pi * 120 * t)) * (rng.random(m) < 0.7) * np.exp(-t * 7) * 0.4
    x[int(0.32 * R):int(0.34 * R)] += rng.normal(size=int(0.34 * R) - int(0.32 * R)) * 0.8
    write_clip("lamp_out", band(x, 200, 6000), 0.5)


def life():
    """The small things: a pen on cardboard, a tape recorder, a dog, flies, wind chimes."""
    rng = np.random.default_rng(23)
    # Felt pen: a handful of squeaky strokes
    m = int(0.62 * R); x = np.zeros(m)
    for i in range(6):
        at = 0.02 + i * 0.095 + rng.uniform(0, 0.02); q = int(rng.uniform(0.05, 0.08) * R); j = int(at * R); u = np.arange(q) / q
        f = rng.uniform(1500, 2300) * (1 + 0.25 * np.sin(np.pi * u))
        x[j:j + q] += (np.sin(2 * np.pi * np.cumsum(f) / R) * 0.25 + band(rng.normal(size=q), 1200, 7000) * 0.5) * np.sin(np.pi * u) ** 0.6
    write_clip("marker", x, 0.3)
    # Tape recorder: the key goes down, the reels start
    m = int(0.9 * R); x = np.zeros(m); t = np.arange(m) / R
    for at, a in ((0.03, 1.0), (0.09, 0.6)):
        q = int(0.03 * R); j = int(at * R)
        x[j:j + q] += band(rng.normal(size=q), 300, 5000) * np.exp(-np.arange(q) / R * 160) * a
    x += band(rng.normal(size=m), 700, 5200) * 0.06 * np.clip(t * 5 - 0.5, 0, 1) * np.clip((0.9 - t) * 5, 0, 1)
    write_clip("tape", x, 0.45)
    # Dog: two barks, one whine, some panting
    def bark(f0, length):
        q = int(length * R); u = np.arange(q) / q
        f = f0 * (1 + 0.55 * np.sin(np.pi * np.clip(u * 1.3, 0, 1)))
        p = 2 * np.pi * np.cumsum(f) / R
        s = sum(np.sin(p * k) / k ** 0.75 for k in range(1, 14)) + band(rng.normal(size=q), 500, 4000) * 1.1
        return band(np.tanh(s * 0.9), 280, 4200) * np.clip(u * 18, 0, 1) * np.exp(-u * 3.4)
    for i, (f0, gap) in enumerate(((330, 0.27), (300, 0.36))):
        x = np.zeros(int(0.9 * R)); add(x, 0.02, bark(f0, 0.2), 1.0); add(x, 0.02 + gap, bark(f0 * 0.95, 0.22), 0.9)
        write_clip("dog_bark_%d" % (i + 1), x, 0.7)
    q = int(0.8 * R); u = np.arange(q) / q
    f = 760 + 340 * np.sin(np.pi * u) ** 2 + 18 * np.sin(2 * np.pi * 9 * u)
    write_clip("dog_whine", (np.sin(2 * np.pi * np.cumsum(f) / R) + band(rng.normal(size=q), 900, 3000) * 0.12) * np.sin(np.pi * u) ** 0.7, 0.3)
    x = np.zeros(int(1.6 * R))
    for i in range(8):
        q = int(0.13 * R); add(x, 0.03 + i * 0.19, band(rng.normal(size=q), 900 if i % 2 else 600, 3800) * np.hanning(q), 0.9 if i % 2 else 0.6)
    write_clip("dog_pant", x, 0.25)
    x = np.zeros(int(0.35 * R))      # rat
    for at in (0.02, 0.12, 0.2):
        q = int(0.05 * R); u = np.arange(q) / q
        add(x, at, np.sin(2 * np.pi * np.cumsum(3400 + 900 * np.sin(np.pi * u)) / R) * np.hanning(q), 0.8)
    write_clip("squeak", x, 0.22)
    # Car alarm: an old two-tone horn that has had enough
    m = int(1.3 * R); t = np.arange(m) / R
    f = np.where((t * 3.1) % 1 < 0.5, 415.0, 523.0)
    p = 2 * np.pi * np.cumsum(f) / R
    x = np.tanh(2.5 * (np.sin(p) + 0.6 * np.sin(p * 1.26) + 0.4 * np.sin(p * 2))) * (0.75 + 0.25 * np.sign(np.sin(2 * np.pi * 3.1 * t)))
    write_clip("car_alarm", band(x, 350, 4200) * np.clip(t * 60, 0, 1), 0.55)
    # Flies
    n = int(5 * R); t = np.arange(n) / R; x = np.zeros(n)
    for i in range(4):
        f = 170 + i * 23 + 26 * lfo(n, 3 + i)
        x += np.tanh(3 * np.sin(2 * np.pi * np.cumsum(f) / R)) * (0.25 + 0.75 * np.clip(lfo(n, 2 + i), 0, 1))
    x = band(x, 150, 2600); write_loop("flies", x, x, 0.12)
    # Wind chimes
    n = int(14 * R); x = np.zeros(n); notes = [79, 82, 84, 86, 91]
    at = 0.3
    while at < 11.5:
        for _ in range(rng.integers(1, 5)):
            add(x, at, bell(hz(notes[rng.integers(5)]), 2.4, [(1, 1, 1.9), (2.76, 0.4, 4), (5.4, 0.18, 9)], rng), rng.uniform(0.2, 0.6))
            at += rng.uniform(0.07, 0.3)
        at += rng.uniform(0.8, 3.0)
    write_loop("chimes", x, np.roll(x, int(0.012 * R)), 0.1)


def lfilter_decay(hits):
    from scipy.signal import lfilter
    return lfilter([1 - 0.9995], [1, -0.9995], hits) * 8


if __name__ == "__main__":
    with ProcessPoolExecutor(4) as pool:
        for job in [pool.submit(f) for f in (music_box, wheel, projector, radio_taco, radio_bunny, radio_bbq, clips, life)]:
            job.result()
