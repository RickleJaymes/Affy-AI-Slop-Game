"""Synthesizes ambience, music layers, footsteps and zombie voices (all original, nothing sampled).
Loops are built in the frequency domain or wrapped around their end, so they repeat without a click.
Usage: OMP_NUM_THREADS=1 python3 tools/art/sounds.py      (needs numpy, scipy, soundfile)"""
import pathlib, sys
import numpy as np, soundfile as sf
from scipy.signal import butter, sosfilt, lfilter
from concurrent.futures import ProcessPoolExecutor

R = 44100
OUT = pathlib.Path(__file__).resolve().parents[2] / "assets/audio"


def norm(x, peak):
    return x / (np.abs(x).max() + 1e-9) * peak


def band(x, lo, hi, order=2):
    if lo and hi: s = butter(order, [lo, hi], "bandpass", fs=R, output="sos")
    elif hi: s = butter(order, hi, "lowpass", fs=R, output="sos")
    else: s = butter(order, lo, "highpass", fs=R, output="sos")
    return sosfilt(s, x)


def loop_noise(n, shape, rng):
    """Periodic noise: `shape(freqs)` gives the spectrum."""
    f = np.fft.rfftfreq(n, 1 / R)
    return norm(np.fft.irfft(shape(f) * np.exp(2j * np.pi * rng.random(len(f))), n), 1.0)


def loop_reverb(x, seconds, wet, rng, bright=3500):
    """Reverb that wraps around the loop."""
    n = len(x)
    m = min(int(seconds * R), n)
    ir = rng.normal(size=m) * np.exp(-6.0 * np.arange(m) / m)
    ir = band(ir, 120, bright)
    ir /= np.sqrt((ir ** 2).sum())
    w = np.fft.irfft(np.fft.rfft(x) * np.fft.rfft(ir, n), n)
    return x * (1 - wet) + w * wet


def add(buf, at, clip, gain=1.0):
    """Mixes a clip in at a time in seconds, wrapping past the end."""
    i = (int(at * R) + np.arange(len(clip))) % len(buf)
    np.add.at(buf, i, clip * gain)


def lfo(n, cycles, phase=0.0):
    return 0.5 + 0.5 * np.sin(2 * np.pi * (np.arange(n) / n * cycles + phase))


def write_loop(name, left, right, level):
    x = np.stack([left, right], 1)
    x *= level / np.sqrt((x ** 2).mean())
    x = np.tanh(x * 1.05)
    path = OUT / "loops" / (name + ".ogg")
    path.parent.mkdir(parents=True, exist_ok=True)
    with sf.SoundFile(str(path), "w", R, 2, format="OGG", subtype="VORBIS") as f:
        for i in range(0, len(x), 8192):
            f.write(x[i:i + 8192])
    side = pathlib.Path(str(path) + ".import")
    if not side.exists():
        side.write_text(f'[remap]\n\nimporter="oggvorbisstr"\ntype="AudioStreamOggVorbis"\n\n[deps]\n\nsource_file="res://assets/audio/loops/{name}.ogg"\n\n[params]\n\nloop=true\nloop_offset=0\nbpm=0\nbeat_count=0\nbar_beats=4\n')
    print(f"{name}: {len(x) / R:.2f}s seam {np.abs(x[0] - x[-1]).max():.4f} typical step {np.abs(np.diff(x[:, 0])).max():.4f}")


def write_clip(name, x, peak):
    fade = min(len(x) // 8, 400)
    x = x.copy()
    x[-fade:] *= np.linspace(1, 0, fade)
    sf.write(str(OUT / "generated" / (name + ".wav")), norm(x, peak), R, subtype="PCM_16")


# ---------------------------------------------------------------- ambience

def wind():
    rng = np.random.default_rng(1)
    n = 26 * R
    ch = []
    for side in range(2):
        low = loop_noise(n, lambda f: 1 / (1 + (f / 170) ** 2) * (f > 25), rng)
        mid = loop_noise(n, lambda f: np.exp(-((f - 420) / 230) ** 2), rng)
        leaves = loop_noise(n, lambda f: np.exp(-((f - 3800) / 2300) ** 2), rng)
        gust = 0.35 + 0.65 * lfo(n, 2, 0.1 + side * 0.05) * lfo(n, 5, 0.4)
        ch.append(low * (0.5 + 0.5 * gust) + mid * gust ** 2 * 0.6 + leaves * gust ** 2 * 0.16)
    write_loop("wind", *ch, 0.13)


def chirp(rng, f0, f1, length, trill=0.0, rate=30):
    t = np.arange(int(length * R)) / R
    u = t / length
    f = f0 + (f1 - f0) * u + trill * np.sin(2 * np.pi * rate * t)
    ph = 2 * np.pi * np.cumsum(f) / R
    return (np.sin(ph) + 0.12 * np.sin(2 * ph)) * np.sin(np.pi * u) ** 1.2


def birds():
    rng = np.random.default_rng(4)
    n = 38 * R
    l, r = np.zeros(n), np.zeros(n)
    for _ in range(17):                      # each phrase is one bird somewhere around the player
        at, pan, far = rng.uniform(0, 38), rng.uniform(0.1, 0.9), rng.uniform(0.15, 1.0)
        kind = rng.integers(4)
        base = rng.uniform(2300, 4300)
        for k in range(rng.integers(2, 7)):
            if kind == 0: c, step = chirp(rng, base, base * 1.35, 0.09), 0.17
            elif kind == 1: c, step = chirp(rng, base * 1.2, base * 0.85, 0.22, 260, 38), 0.34
            elif kind == 2: c, step = chirp(rng, base, base * 1.02, 0.32), 0.45
            else: c, step = chirp(rng, base * 1.4, base, 0.055), 0.085
            at += step * rng.uniform(0.9, 1.15)
            add(l, at, c, far * (1 - pan) * 0.5)
            add(r, at, c, far * pan * 0.5)
    for _ in range(3):                       # a crow far off
        at = rng.uniform(0, 38)
        for k in range(3):
            t = np.arange(int(0.26 * R)) / R
            saw = 2 * ((t * (560 - 120 * t / 0.26)) % 1) - 1
            c = band(saw + rng.normal(size=len(t)) * 0.5, 700, 2400) * np.sin(np.pi * t / 0.26) ** 0.7
            add(l, at + k * 0.42, c, 0.13); add(r, at + k * 0.42, c, 0.08)
    write_loop("birds", loop_reverb(l, 1.8, 0.45, rng, 6000), loop_reverb(r, 1.8, 0.45, rng, 6000), 0.035)


def crickets():
    rng = np.random.default_rng(6)
    n = 20 * R
    t = np.arange(n) / R
    l, r = np.zeros(n), np.zeros(n)
    for i in range(9):
        f = round(rng.uniform(3900, 5200) * 20) / 20
        beats = rng.integers(26, 52)                       # chirps per loop
        phase = (t * beats / 20 + rng.random()) % 1
        gate = np.clip(np.sin(np.pi * np.clip(phase / 0.45, 0, 1)), 0, 1)
        syll = 0.5 + 0.5 * np.sin(2 * np.pi * round(rng.uniform(26, 34) * 20) / 20 * t)
        s = np.sin(2 * np.pi * f * t) * gate * syll ** 2 * (0.4 + 0.6 * lfo(n, rng.integers(1, 3), rng.random())) * rng.uniform(0.2, 1)
        p = rng.uniform(0.05, 0.95)
        l += s * (1 - p); r += s * p
    hush = loop_noise(n, lambda f: np.exp(-((f - 5200) / 900) ** 2), rng) * 0.12
    owl = np.zeros(n)
    for at, f, d in ((6.0, 370, 0.32), (6.5, 370, 0.16), (6.75, 350, 0.55), (15.2, 372, 0.3), (15.7, 352, 0.6)):
        tt = np.arange(int(d * R)) / R
        add(owl, at, np.sin(2 * np.pi * f * tt + 0.6 * np.sin(2 * np.pi * 5 * tt)) * np.sin(np.pi * tt / d) ** 1.5, 0.35)
    owl = loop_reverb(owl, 3.0, 0.7, rng, 1500)
    write_loop("crickets", loop_reverb(l, 0.8, 0.25, rng, 9000) + hush + owl, loop_reverb(r, 0.8, 0.25, rng, 9000) + np.roll(hush, 999) + owl * 0.6, 0.05)


def fire():
    rng = np.random.default_rng(8)
    n = 9 * R
    x = loop_noise(n, lambda f: 1 / (1 + (f / 260) ** 1.5) * (f > 40), rng) * (0.25 + 0.2 * lfo(n, 5))
    for _ in range(120):
        t = np.arange(int(0.02 * R)) / R
        add(x, rng.uniform(0, 9), band(rng.normal(size=len(t)), 1500, 7000) * np.exp(-t * rng.uniform(200, 700)), rng.uniform(0.05, 0.8) ** 2)
    write_loop("fire", x, x, 0.1)


# ---------------------------------------------------------------- music: three layers, one loop

BPM = 84.0
BEAT = 60 / BPM
BARS = 8
N = int(BARS * 4 * BEAT * R)
T = np.arange(N) / R
hz = lambda m: 440 * 2 ** ((m - 69) / 12)
CHORDS = [[38, 45, 50, 53], [38, 45, 50, 53], [34, 46, 50, 53], [34, 41, 50, 53], [31, 43, 50, 55], [31, 43, 46, 55], [33, 45, 49, 52], [33, 45, 49, 55]]


def pad(notes, start, length, bright, rng):
    """Detuned saws through a slow filter: strings."""
    n = int(length * R)
    t = np.arange(n) / R
    x = np.zeros(n)
    for m in notes:
        for d in (-0.07, 0.0, 0.08):
            f = hz(m + d)
            ph = rng.random()
            for h in range(1, 9):
                if f * h < 5000:
                    x += np.sin(2 * np.pi * (f * h * t + ph * h)) / h ** (2.1 - bright)
    env = np.minimum(t / 1.1, 1) * np.minimum((length - t) / 1.3, 1)
    return x * np.clip(env, 0, 1)


def drum(f0, f1, length, noise, rng):
    t = np.arange(int(length * R)) / R
    f = f1 + (f0 - f1) * np.exp(-t * 28)
    return np.sin(2 * np.pi * np.cumsum(f) / R) * np.exp(-t * 7.0 / length * 0.7) + band(rng.normal(size=len(t)), 200, 2600) * np.exp(-t * 60) * noise


# ---------------------------------------------------------------- one-shots

def footsteps():
    rng = np.random.default_rng(20)
    for i in range(1, 5):
        n = int(0.24 * R)
        t = np.arange(n) / R
        noise = lambda lo, hi: band(rng.normal(size=n), lo, hi)
        j = rng.uniform(0.9, 1.12)
        heel = lambda at, w: np.where(t > at, np.exp(-np.clip(t - at, 0, 1) * w), 0)
        toe = rng.uniform(0.055, 0.08)
        write_clip(f"step_concrete_{i}", np.sin(2 * np.pi * 105 * j * t) * heel(0, 55) * 0.8 + noise(700, 3800) * heel(0, 95) * 1.1 + noise(1200, 5200) * heel(toe, 60) * 0.45, 0.5)
        crackle = np.repeat(rng.random(n // 60 + 1), 60)[:n] ** 3
        write_clip(f"step_grass_{i}", noise(1400, 7500) * crackle * np.sin(np.pi * np.clip(t / 0.2, 0, 1)) * 1.4 + np.sin(2 * np.pi * 70 * j * t) * heel(0, 40) * 0.5, 0.36)
        write_clip(f"step_dirt_{i}", noise(300, 2600) * crackle * heel(0, 22) * 1.5 + np.sin(2 * np.pi * 80 * j * t) * heel(0, 45) * 0.8, 0.42)
        write_clip(f"step_wood_{i}", (np.sin(2 * np.pi * 142 * j * t) + 0.6 * np.sin(2 * np.pi * 331 * j * t) + 0.25 * np.sin(2 * np.pi * 610 * j * t)) * heel(0, 34) + noise(400, 2500) * heel(0, 120) + np.sin(2 * np.pi * 190 * j * t) * heel(toe, 50) * 0.4, 0.5)
        write_clip(f"step_metal_{i}", sum(np.sin(2 * np.pi * f * j * t) * a for f, a in ((260, 1), (713, .6), (1190, .45), (2140, .25))) * heel(0, 24) + noise(1500, 6000) * heel(0, 140), 0.42)
        # Broken glass: a crunch with splinters ringing out of it
        own = np.random.default_rng(40 + i)
        ring = np.zeros(n)
        for _ in range(9):
            at, f = own.uniform(0.0, 0.11), own.uniform(2600, 7800)
            ring += np.where(t > at, np.sin(2 * np.pi * f * (t - at)) * np.exp(-np.clip(t - at, 0, 1) * own.uniform(45, 110)), 0) * own.uniform(0.2, 0.6)
        write_clip(f"step_glass_{i}", band(own.normal(size=n), 1800, 9000) * crackle * heel(0, 16) * 1.6 + ring * 0.7 + band(own.normal(size=n), 500, 2500) * heel(0, 80) * 0.5, 0.5)


VOWELS = {"uh": (560, 1050, 2350), "oh": (430, 820, 2300), "ah": (720, 1180, 2500), "eh": (510, 1650, 2450), "er": (420, 1250, 1650)}


def throat(rng, length, pitch, vowels, rough, breath, attack=0.12, release=0.35):
    """Voice: ragged glottal pulses plus breath through moving formants."""
    n = int(length * R)
    u = np.arange(n) / n
    f0 = np.interp(u, np.linspace(0, 1, len(pitch)), pitch)
    wob = np.interp(np.arange(n), np.arange(0, n + 900, 900), np.cumsum(rng.normal(size=n // 900 + 2)) * 0.02)
    f0 = f0 * (1 + np.clip(wob, -0.12, 0.12) + 0.05 * np.sin(2 * np.pi * rng.uniform(4, 7) * u * length))
    ph = np.cumsum(f0) / R
    k = np.floor(ph).astype(int)
    amp = (1 - rough * rng.random(k.max() + 2))[k] * np.where((k % 2 == 0) | (rough < 0.3), 1, 1 - rough * 0.6)   # fry: weak every other pulse
    frac = ph % 1
    src = (np.where(frac < 0.6, np.sin(np.pi * frac / 0.6) ** 2, 0) - 0.35) * amp
    src = np.diff(src, prepend=0) * 14
    src = src + band(rng.normal(size=n), 300, 5000) * breath * (0.5 + 0.5 * np.sin(np.pi * np.clip(frac / 0.7, 0, 1)))
    out = np.zeros(n)
    hop = 512
    keys = np.array([VOWELS[v] for v in vowels], float)
    states = [np.zeros(2) for _ in range(3)]
    for s in range(0, n, hop):
        fr = [np.interp(s / n, np.linspace(0, 1, len(vowels)), keys[:, j]) for j in range(3)]
        for j, (f, bw, g) in enumerate(zip(fr, (110, 150, 260), (1.0, 0.75, 0.4))):
            r = np.exp(-np.pi * bw / R)
            a = [1, -2 * r * np.cos(2 * np.pi * f / R), r * r]
            y, states[j] = lfilter([(1 - r) * 2], a, src[s:s + hop], zi=states[j])
            out[s:s + hop] += y * g
    t = np.arange(n) / R
    env = np.minimum(t / attack, 1) * np.minimum((length - t) / release, 1)
    chest = band(out, 60, 260) * 0.8
    return np.tanh((out + chest) / (np.abs(out).max() + 1e-9) * 2.2) * np.clip(env, 0, 1)


def voices():
    rng = np.random.default_rng(31)
    c = lambda name, x, p=0.8: write_clip(name, x, p)
    c("zombie_groan_1", throat(rng, 1.9, [72, 86, 78, 58], ["oh", "uh", "oh"], 0.6, 0.12, 0.25, 0.7))
    c("zombie_groan_2", throat(rng, 1.4, [95, 88, 70], ["uh", "er", "oh"], 0.7, 0.15, 0.15, 0.6))
    c("zombie_groan_3", throat(rng, 2.3, [64, 62, 76, 66, 52], ["er", "oh", "uh", "er"], 0.75, 0.2, 0.3, 0.9))
    c("zombie_groan_4", np.concatenate([throat(rng, 0.6, [84, 70], ["uh", "oh"], 0.7, 0.2, 0.08, 0.2), throat(rng, 1.1, [78, 98, 66], ["oh", "ah", "uh"], 0.7, 0.2, 0.1, 0.5)]))
    c("zombie_alert", throat(rng, 1.15, [95, 175, 205, 130], ["uh", "ah", "eh", "ah"], 0.65, 0.35, 0.05, 0.4), 0.9)
    c("zombie_attack", throat(rng, 0.55, [150, 215, 120], ["ah", "eh", "uh"], 0.75, 0.5, 0.03, 0.18), 0.9)
    c("zombie_death", throat(rng, 1.3, [165, 120, 80, 45], ["ah", "uh", "oh", "er"], 0.8, 0.4, 0.03, 0.7), 0.85)


def stings():
    rng = np.random.default_rng(40)
    n = int(5.5 * R)
    t = np.arange(n) / R
    # Nightfall: a far siren winding up over a low hit
    f = 210 + 230 * np.clip(t / 2.2, 0, 1) - 230 * np.clip((t - 3.0) / 2.5, 0, 1)
    ph = 2 * np.pi * np.cumsum(f) / R
    siren = band(sum(np.sin(ph * h) / h for h in range(1, 7)), 200, 1500) * np.minimum(t / 0.6, 1) * np.clip((5.4 - t) / 2, 0, 1)
    hit = np.concatenate([drum(90, 32, 2.5, 0.6, rng), np.zeros(n)])[:n]
    ir = band(rng.normal(size=2 * R) * np.exp(-3 * np.arange(2 * R) / R), 150, 2000); ir /= np.sqrt((ir ** 2).sum())
    wet = np.convolve(siren, ir[::1], "full")[:n] if False else np.fft.irfft(np.fft.rfft(siren, 2 * n) * np.fft.rfft(ir, 2 * n), 2 * n)[:n]
    write_clip("night_falls", siren * 0.15 + wet * 0.5 + hit * 0.8, 0.7)
    # Dawn: open fifths swelling
    d = np.concatenate([pad([50, 57, 62, 66, 69], 0, 5.0, 0.3, rng), np.zeros(n)])[:n]
    wet = np.fft.irfft(np.fft.rfft(d, 2 * n) * np.fft.rfft(ir, 2 * n), 2 * n)[:n]
    write_clip("dawn_breaks", d * 0.4 + wet * 0.6, 0.55)


# ---------------------------------------------------------------- what the town itself does, heard from where it stands

def places():
    """Loops for AudioStreamPlayer3D, see scenes/world/place_sounds.gd. Quiet, uneven, with long pauses."""
    def ring(rng, freqs, length, decay):                    # something struck
        t = np.arange(int(length * R)) / R
        return sum(a * np.sin(2 * np.pi * f * t + rng.random() * 6) * np.exp(-t * decay * (0.6 + 0.4 * f / freqs[0][0])) for f, a in freqs)

    def groan(rng, f0, f1, length, rough):                  # wood or iron giving way a little: stick and slip
        n = int(length * R)
        u = np.arange(n) / n
        f = f0 + (f1 - f0) * u + rough * np.interp(u, np.linspace(0, 1, 9), rng.normal(size=9))
        ph = np.cumsum(f) / R
        ticks = np.exp(-((ph % 1) * 9))
        body = band(ticks * (0.7 + 0.3 * rng.random(n)), 260, 2100) + 0.4 * band(ticks, 90, 420)
        return body * np.sin(np.pi * u) ** 0.8

    rng = np.random.default_rng(41)                          # old timber
    x = np.zeros(17 * R)
    for at, f0, f1, d in ((0.7, 38, 61, 1.1), (2.1, 58, 33, 0.8), (6.4, 30, 44, 1.6), (11.2, 70, 96, 0.5), (11.9, 92, 60, 0.7), (14.6, 26, 35, 1.2)):
        add(x, at, norm(groan(rng, f0, f1, d, 5), 1.0), rng.uniform(0.35, 1.0))
    x = loop_reverb(x, 0.7, 0.35, rng, 2600)
    write_loop("place_creak", x, x, 0.05)

    rng = np.random.default_rng(42)                          # water into a bucket, then into what is on the floor
    x = np.zeros(11 * R)
    at = 0.3
    while at < 10.6:
        f = rng.uniform(760, 1300)
        t = np.arange(int(0.16 * R)) / R
        drop = np.sin(2 * np.pi * (f * t + f * 1.8 * t ** 2)) * np.exp(-t * 34) + 0.25 * band(rng.normal(size=len(t)), 2500, 7000) * np.exp(-t * 160)
        add(x, at, drop, rng.uniform(0.3, 1.0))
        at += rng.choice([0.74, 0.92, 1.35, 0.4]) * rng.uniform(0.9, 1.1)
    x = loop_reverb(x, 0.9, 0.4, rng, 4200)
    write_loop("place_drip", x, x, 0.035)

    rng = np.random.default_rng(43)                          # a loose sheet of iron in the wind
    n = 19 * R
    x = band(loop_noise(n, lambda f: np.exp(-((f - 900) / 500) ** 2), rng), None, 3000) * (lfo(n, 2) * lfo(n, 5, 0.3)) ** 2 * 0.12
    for start in (1.2, 7.0, 7.9, 13.4):
        at = start
        for k in range(rng.integers(2, 7)):
            hit = ring(rng, [(rng.uniform(170, 210), 1.0), (433, 0.7), (691, 0.55), (1130, 0.4), (1870, 0.22), (2740, 0.12)], 0.7, 9)
            add(x, at, hit + 0.5 * np.pad(band(rng.normal(size=900), 800, 5000), (0, len(hit) - 900)), rng.uniform(0.15, 0.75))
            at += rng.uniform(0.09, 0.42)
    x = loop_reverb(x, 0.8, 0.3, rng, 3600)
    write_loop("place_sheet", x, x, 0.045)

    rng = np.random.default_rng(44)                          # a tube that is about to give up
    n = 9 * R
    t = np.arange(n) / R
    hum = sum(a * np.sin(2 * np.pi * f * t + p) for f, a, p in ((120, 1.0, 0), (240, 0.55, 1), (360, 0.4, 2), (600, 0.22, 0.4), (840, 0.14, 1.7), (1560, 0.05, 1.2)))
    gate = np.ones(n)
    for at, d in ((1.7, 0.05), (1.83, 0.11), (5.2, 0.32), (5.6, 0.04), (7.9, 0.07)):
        gate[int(at * R):int((at + d) * R)] = 0.08
        add(hum, at + d, band(rng.normal(size=500), 1800, 8000) * np.exp(-np.arange(500) / 90), 1.6)
    gate = np.convolve(gate, np.ones(160) / 160, "same")
    x = hum * gate + loop_noise(n, lambda f: np.exp(-((f - 4200) / 1500) ** 2), rng) * 0.1 * gate
    x[:200] *= np.linspace(0, 1, 200); x[-200:] *= np.linspace(1, 0, 200)
    write_loop("place_hum", x, x, 0.05)

    rng = np.random.default_rng(45)                          # flies
    n = 12 * R
    t = np.arange(n) / R
    x = np.zeros(n)
    for i in range(6):
        f = rng.uniform(165, 235)
        way = np.interp(t, np.linspace(0, 12, 41), np.r_[(v := rng.normal(size=40)), v[0]])
        near = np.clip(np.interp(t, np.linspace(0, 12, 31), np.r_[(w := rng.uniform(-0.5, 1, 30)), w[0]]), 0, 1) ** 1.5
        ph = np.cumsum(f + way * 14) / R
        ph *= round(ph[-1]) / ph[-1]
        x += band(2 * (ph % 1) - 1, 150, 3200) * near
    write_loop("place_flies", x, x, 0.04)

    rng = np.random.default_rng(46)                          # a rope that hits its pole
    x = np.zeros(15 * R)
    for start in (0.8, 5.1, 6.3, 11.0):
        at = start
        for k in range(rng.integers(2, 6)):
            add(x, at, ring(rng, [(1210 * rng.uniform(0.98, 1.02), 1.0), (2890, 0.5), (4710, 0.22)], 0.9, 7), rng.uniform(0.2, 0.9))
            at += rng.uniform(0.3, 0.85)
    x = loop_reverb(x, 1.0, 0.3, rng, 5200)
    write_loop("place_rope", x, x, 0.035)

    rng = np.random.default_rng(47)                          # cloth and plastic that the wind gets into
    n = 14 * R
    gust = np.clip(lfo(n, 2, 0.2) * lfo(n, 3, 0.7) * 1.6, 0, 1) ** 2
    flap = np.abs(np.sin(2 * np.pi * np.cumsum(3.5 + 7 * gust) / R)) ** 6
    x = band(loop_noise(n, lambda f: 1 / (1 + (f / 1500) ** 2) * (f > 180), rng), 220, 5200) * gust * (0.15 + flap)
    x[:400] *= np.linspace(0, 1, 400); x[-400:] *= np.linspace(1, 0, 400)
    write_loop("place_tarp", x, x, 0.045)


JOBS = [wind, birds, crickets, fire, footsteps, voices, stings, places]

if __name__ == "__main__":
    wanted = [j for j in JOBS if len(sys.argv) < 2 or j.__name__ in sys.argv[1:]]
    with ProcessPoolExecutor(2) as pool:
        for r in [pool.submit(j) for j in wanted]:
            r.result()
