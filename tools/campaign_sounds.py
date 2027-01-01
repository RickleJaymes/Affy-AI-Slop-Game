"""Makes the campaign's music and the sounds it needs that weren't there yet. Everything is computed here; no recordings.
python3 tools/campaign_sounds.py   (needs numpy, scipy and ffmpeg)"""
import numpy as np, subprocess, os
from scipy.signal import butter, sosfilt, fftconvolve
from scipy.io import wavfile

SR = 44100
ROOT = os.path.join(os.path.dirname(__file__), "..", "assets")
rng = np.random.default_rng(7)


def flt(x, kind, f, order=2):
    return sosfilt(butter(order, f, kind, fs=SR, output="sos"), x, axis=0)


def env(n, a, d):
    t = np.arange(n) / SR
    return np.minimum(t / max(a, 1e-4), 1.0) * np.exp(-np.maximum(t - a, 0) / d)


def noise(n):
    return rng.standard_normal(n)


def save(name, x, peak=0.85):
    x = np.asarray(x, float)
    x = x / (np.abs(x).max() + 1e-9) * peak
    n = min(len(x) // 8, 400)
    x[-n:] *= np.linspace(1, 0, n)
    wavfile.write(os.path.join(ROOT, "audio", name + ".wav"), SR, (x * 32767).astype(np.int16))


def save_loop(name, x, peak=0.7):
    x = x / (np.abs(x).max() + 1e-9) * peak
    tmp = "/tmp/_loop.wav"
    wavfile.write(tmp, SR, (x * 32767).astype(np.int16))
    subprocess.run(["ffmpeg", "-y", "-loglevel", "error", "-i", tmp, "-c:a", "libvorbis", "-q:a", "4", os.path.join(ROOT, "loops", name + ".ogg")], check=True)
    os.remove(tmp)


# --- Single sounds ---------------------------------------------------------------------------------------------------------
def effects():
    for i in range(4):
        n = int(SR * 0.42)
        x = flt(noise(n), "bandpass", [500 + i * 60, 3200]) * env(n, 0.03, 0.07)
        for k in range(5):                                            # drops that fall back
            f = rng.uniform(500, 1400)
            at = int(SR * rng.uniform(0.05, 0.25))
            m = int(SR * 0.05)
            t = np.arange(m) / SR
            x[at:at + m] += 0.35 * np.sin(2 * np.pi * f * t * (1 + 5 * t)) * env(m, 0.002, 0.012)
        x += 0.6 * flt(noise(n), "lowpass", 260) * env(n, 0.01, 0.05)
        save("step_water_%d" % (i + 1), x, 0.5)
    n = int(SR * 0.5)
    x = np.zeros(n)
    for at, g in [(0.0, 1.0), (0.09, 0.55), (0.16, 0.35), (0.205, 0.2)]:          # a shell on concrete
        m = n - int(at * SR)
        t = np.arange(m) / SR
        for f in (4100, 5900, 8700):
            x[-m:] += g * np.sin(2 * np.pi * f * t * rng.uniform(0.98, 1.02)) * np.exp(-t / 0.018)
    save("shell_drop", x, 0.35)
    n = int(SR * 1.4)
    x = flt(noise(n), "highpass", 3000) * env(n, 0.02, 0.5)
    crackle = (rng.random(n) < 0.004) * noise(n) * 4
    x += flt(crackle, "bandpass", [1500, 9000]) * env(n, 0.05, 0.6)
    save("sizzle", x, 0.6)
    n = int(SR * 1.3)
    t = np.arange(n) / SR
    f = 55 + 30 * np.minimum(t / 0.3, 1)
    ph = np.cumsum(2 * np.pi * f / SR)
    x = np.tanh(2 * np.sin(ph)) * 0.5 + 0.3 * np.sin(ph * 7.02) + 0.2 * np.sin(ph * 13.1)
    ratch = (np.sin(ph * 0.5) > 0.96) * noise(n)
    x = (x + flt(ratch, "bandpass", [1500, 6000]) * 1.6) * np.minimum(t / 0.05, 1) * np.minimum((1.3 - t) / 0.2, 1)
    save("winch", x, 0.6)
    n = int(SR * 1.7)
    t = np.arange(n) / SR
    x = sum(np.sin(2 * np.pi * f * t + 3 * np.sin(2 * np.pi * 5.1 * t) * 0.15) * g for f, g in [(311, 1), (330, 0.9), (466, 0.5), (622, 0.25)])
    x = x * np.minimum(t / 0.5, 1) ** 2 * np.exp(-np.maximum(t - 0.5, 0) / 0.35)
    save("sting", flt(x, "lowpass", 2200), 0.5)
    n = int(SR * 0.7)
    x = np.zeros(n)
    for k in range(9):
        at = int(SR * rng.uniform(0, 0.45))
        m = n - at
        t = np.arange(m) / SR
        x[at:] += sum(np.sin(2 * np.pi * f * t) for f in rng.uniform(2600, 7200, 3)) * np.exp(-t / 0.05) * rng.uniform(0.3, 1)
    save("keys", x, 0.35)
    # The gate's alarm: one turn of it, soft edged, played again and again while it runs.
    n = int(SR * 1.1)
    t = np.arange(n) / SR
    f = np.where(t < 0.5, 415.0, 311.0)
    ph = np.cumsum(2 * np.pi * f / SR)
    x = np.tanh(1.6 * np.sin(ph)) + 0.35 * np.sin(2 * ph)
    x *= np.minimum(1, np.minimum(np.abs(t - 0.5) / 0.02, np.minimum(t / 0.02, np.maximum(1.02 - t, 0) / 0.03)))
    save("klaxon", flt(x, "lowpass", 1700), 0.6)
    n = int(SR * 2.6)
    t = np.arange(n) / SR
    rumble = flt(noise(n), "lowpass", 160) * 3
    clank = flt((np.sin(2 * np.pi * 6 * t) > 0.985) * noise(n), "bandpass", [700, 4200]) * 3
    save("gate_roll", (rumble + clank) * np.minimum(t / 0.1, 1) * np.minimum((2.6 - t) / 0.3, 1), 0.7)
    n = int(SR * 0.5)
    t = np.arange(n) / SR
    save("fuel", sum(np.sin(2 * np.pi * rng.uniform(180, 420) * np.maximum(t - a, 0) * (1 + 3 * t)) * (t > a) * np.exp(-np.maximum(t - a, 0) / 0.05) for a in (0.0, 0.13, 0.24, 0.36)), 0.5)


# --- Rain -------------------------------------------------------------------------------------------------------------------
def rain():
    n = SR * 12
    x = np.zeros((n, 2))
    for c in range(2):
        b = flt(noise(n), "bandpass", [700, 7500], 1) * 0.5 + flt(noise(n), "lowpass", 500, 1) * 0.4
        d = flt((rng.random(n) < 0.0012) * noise(n) * 14, "bandpass", [900, 5200])
        x[:, c] = b + d
    f = SR                                                      # the end runs into the start
    u = np.sqrt(np.linspace(0, 1, f))[:, None]
    x[:f] = x[:f] * u + x[-f:] * u[::-1]
    save_loop("rain", x[:-f], 0.5)


# --- Music: three parts of the same sixteen bars, all in step -----------------------------------------------------------------
BPM = 104
BEAT = 60 / BPM
BARS = 16
N = int(round(BARS * 4 * BEAT * SR))
D1 = 36.708


def note(semi):
    return D1 * 2 ** (semi / 12)


def put(x, at, s, g=1.0, pan=0.0):
    i = int(at * SR) % N
    m = len(s)
    idx = (i + np.arange(m)) % N                                # what rings over the end rings on at the start
    np.add.at(x[:, 0], idx, s * g * (1 - max(pan, 0)))
    np.add.at(x[:, 1], idx, s * g * (1 + min(pan, 0)))


def room(x, secs=1.8, much=0.25):
    n = int(secs * SR)
    ir = np.stack([flt(noise(n), "lowpass", 3800) * np.exp(-np.arange(n) / SR / (secs / 4)) for _ in range(2)], 1)
    ir /= np.sqrt((ir ** 2).sum(0))
    y = np.concatenate([x, x[:n]])                              # round the loop once
    wet = np.stack([fftconvolve(np.concatenate([x[-n:, c], x[:, c]]), ir[:, c])[n:n + N] for c in range(2)], 1)
    return x + wet * much


def string(f, secs, bright=0.5, seed=0):
    """A plucked string (Karplus-Strong)."""
    n = int(secs * SR)
    p = int(SR / f)
    r = np.random.default_rng(seed)
    buf = flt(r.uniform(-1, 1, p), "lowpass", 800 + 6000 * bright)
    out = np.zeros(n)
    buf = np.array(buf)
    pos = 0
    k = 0.996
    while pos < n:
        m = min(p, n - pos)
        out[pos:pos + m] = buf[:m]
        buf = k * 0.5 * (buf + np.roll(buf, 1))
        pos += p
    return out


CHORDS = [0, 0, 0, 0, 3, 3, 0, 0, 5, 5, 0, 0, 8, 7, 0, 0]          # roots bar by bar, semitones over D


def tension():
    x = np.zeros((N, 2))
    t = np.arange(N) / SR
    for det, pan in [(-0.13, -0.5), (0.0, 0), (0.17, 0.5)]:          # a low drone that breathes in step with the loop
        ph = 2 * np.pi * np.round((note(12) + det) * N / SR) / N * np.arange(N)
        s = (np.sin(ph) + 0.4 * np.sin(2 * ph) + 0.2 * np.sin(3 * ph)) * (0.75 + 0.25 * np.sin(2 * np.pi * 4 * t / (N / SR) + det * 9))
        x[:, 0] += s * 0.16 * (1 - max(pan, 0))
        x[:, 1] += s * 0.16 * (1 + min(pan, 0))
    bow = lambda f, secs: (lambda m: flt(sum(((np.arange(m) * (f * d) / SR) % 1.0) * 2 - 1 for d in (0.996, 1.0, 1.005)), "lowpass", 900) * np.sin(np.linspace(0, np.pi, m)) ** 0.8)(int(secs * SR))
    for bar, semi in [(0, 36), (2, 37), (4, 39), (6, 36), (8, 41), (10, 36), (12, 44), (13, 43), (14, 36)]:
        put(x, bar * 4 * BEAT, bow(note(semi), 7.6 * BEAT if bar not in (12, 13) else 4 * BEAT), 0.055, 0.3 if bar % 4 else -0.3)
    for bar in range(BARS):                                          # a guitar, far off, out of tune on purpose
        for beat, semi, g in [(0.0, 24, 1.0), (1.5, 31, 0.6), (2.5, 27 if bar % 4 != 3 else 30, 0.7)]:
            if bar % 2 == 0 or beat == 0:
                put(x, (bar * 4 + beat) * BEAT, string(note(semi + CHORDS[bar]) * 1.004, 2.4, 0.35, bar * 7 + int(beat * 4)), 0.30 * g, -0.35)
    return room(x, 2.6, 0.5)


def drum(f0, f1, secs, click=0.3):
    n = int(secs * SR)
    t = np.arange(n) / SR
    f = f1 + (f0 - f1) * np.exp(-t / 0.035)
    return np.sin(np.cumsum(2 * np.pi * f / SR)) * np.exp(-t / (secs / 4)) + click * flt(noise(n), "bandpass", [900, 5000]) * np.exp(-t / 0.008)


def drive():
    x = np.zeros((N, 2))
    kick, tom, tom2 = drum(130, 46, 0.5), drum(170, 82, 0.5), drum(220, 110, 0.42)
    shk = flt(noise(int(0.09 * SR)), "highpass", 6000) * env(int(0.09 * SR), 0.012, 0.022)
    clap = flt(noise(int(0.3 * SR)), "bandpass", [900, 3600]) * env(int(0.3 * SR), 0.002, 0.07)
    for bar in range(BARS):
        at = bar * 4 * BEAT
        for b in (0, 0.75, 2, 2.75) if bar % 2 == 0 else (0, 1.5, 2, 3.5):
            put(x, at + b * BEAT, kick, 0.9)
        for b in (1, 3):
            put(x, at + b * BEAT, clap, 0.33)
            put(x, at + b * BEAT + 0.012, clap, 0.2, 0.5)
        for k in range(16):
            put(x, at + k * BEAT / 4 + (0.012 if k % 2 else 0), shk, 0.13 if k % 4 else 0.2, 0.4 if k % 2 else -0.2)
        for b, d, p in ((1.25, tom, -0.5), (1.5, tom2, 0.5), (2.5, tom, -0.5)) if bar % 4 != 3 else ((2, tom2, 0.5), (2.25, tom2, 0.4), (2.5, tom, -0.2), (2.75, tom, -0.4), (3, tom2, 0.5), (3.25, tom, 0), (3.5, tom, -0.5), (3.75, tom, -0.5)):
            put(x, at + b * BEAT, d, 0.5, p)
        for b, semi in [(0, 12), (0.5, 12), (1, 12), (1.5, 15), (2, 12), (2.5, 12), (3, 10), (3.5, 11)]:       # the bass
            m = int(0.42 * BEAT * SR)
            f = note(semi + CHORDS[bar])
            ph = np.arange(m) * f / SR
            s = np.tanh(2.5 * flt((ph % 1.0) * 2 - 1, "lowpass", 420)) * env(m, 0.004, 0.16)
            put(x, at + b * BEAT, s, 0.33)
    return room(x, 0.9, 0.14)


def peak():
    x = np.zeros((N, 2))

    def chug(semi, secs, seed):
        f = note(semi)
        s = string(f, secs, 0.9, seed) + string(f * 1.498, secs, 0.9, seed + 1) * 0.8 + string(f * 2.004, secs, 0.9, seed + 2) * 0.5
        return flt(flt(np.tanh(s * 9), "lowpass", 3600), "highpass", 90) * np.minimum(1, (secs * SR - np.arange(len(s))) / 900)

    for bar in range(BARS):
        at = bar * 4 * BEAT
        r = CHORDS[bar] + 12
        for b, l, o in [(0, 0.42, 0), (0.5, 0.2, 0), (0.75, 0.2, 0), (1, 0.42, 0), (1.5, 0.42, 3), (2, 0.42, 0), (2.5, 0.2, 0), (2.75, 0.2, 0), (3, 0.42, -2), (3.5, 0.42, -1)]:
            put(x, at + b * BEAT, chug(r + o, l * BEAT, bar * 31 + int(b * 4)), 0.17, -0.6)
            put(x, at + b * BEAT + 0.008, chug(r + o, l * BEAT, bar * 37 + int(b * 4) + 500), 0.17, 0.6)
        if bar % 2 == 0:                                            # brass, or something that used to be
            for k, semi in enumerate((36, 37) if bar % 4 == 0 else (39, 36)):
                m = int(1.7 * BEAT * SR)
                f = note(semi + CHORDS[bar])
                ph = np.arange(m) * f / SR
                s = flt(sum(((ph * d) % 1.0) * 2 - 1 for d in (0.995, 1.0, 1.006)), "lowpass", 1500) * env(m, 0.05, 0.5)
                put(x, at + k * 2 * BEAT, s, 0.13, 0.2)
        crash = flt(noise(int(1.6 * SR)), "highpass", 4200) * env(int(1.6 * SR), 0.002, 0.4)
        if bar % 4 == 0:
            put(x, at, crash, 0.14, 0.3)
    return room(x, 1.1, 0.16)


effects()
rain()
save_loop("tension", tension(), 0.6)
save_loop("drive", drive(), 0.75)
save_loop("peak", peak(), 0.7)
