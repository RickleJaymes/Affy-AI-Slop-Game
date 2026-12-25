#!/usr/bin/env python3
"""Speaks everything the characters say besides their one famous line, and June's tapes, and saves it as
assets/audio/lines/<who>_<first 8 letters of the md5 of the line>.ogg (see scripts/resources/voice_set.gd).
Lines come from resources/voices/, resources/story/favours/ and resources/story/notes/tape_*.tres.
Needs flite and sox. Only makes what is missing and removes what nobody says any more; --all redoes everything."""
import glob, hashlib, os, re, subprocess, sys, tempfile
from concurrent.futures import ThreadPoolExecutor

ROOT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..")
OUT = os.path.join(ROOT, "assets", "audio", "lines")
STRING = re.compile(r'"((?:[^"\\]|\\.)*)"')

# who: flite voice, stretch, pitch, liveliness, sox effects. The same recipes as voices.sh. BD doesn't speak.
VOICES = {
    "affy": ("rms", 1.0, 132, 34, "pitch 130 equalizer 1250 1.2q 7 bass -5 overdrive 4 10"),
    "old_man": ("awb", 1.18, 97, 18, "pitch -170 tremolo 6.5 26 equalizer 900 1q 3 treble -4"),
    "moist": ("kal16", 1.06, 86, 26, "pitch -260 bass 7 equalizer 500 1q 4 overdrive 5 12 treble -2"),
    "bunny": ("slt", 1.0, 168, 40, "pitch -150 bass 4 equalizer 2600 1q 3"),
    "tdog": ("rms", 1.02, 114, 44, "pitch -210 bass 6 equalizer 700 1q 3 overdrive 3 8"),
    "rick": ("rms", 1.0, 116, 36, "pitch -60 bass 4 equalizer 1800 1q 4 overdrive 4 10 reverb 8"),
    "lapper": ("kal16", .98, 108, 40, "pitch 70 equalizer 2300 1.1q 4 bass 2 overdrive 2 6"),
    "june": ("slt", 1.02, 190, 30, "pitch 40 highpass 220 lowpass 4600 overdrive 5 6 tremolo 0.7 12"),
}
SAID = {"AFK": "A F K", "BD": "B D", "TDOG": "T dog", "goddamn": "god dam", "y'all": "yawl", "Y'all": "Yawl", "Junie": "Joonie"}


def text(s):
    return s.replace('\\"', '"').replace("\\n", "\n").replace("\\\\", "\\")


def field(body, name):
    m = re.search(rf"^{name} = (.*?)$(?=\n\w|\n*\Z)", body, re.M | re.S)
    return m[1] if m else ""


def jobs():
    for path in glob.glob(os.path.join(ROOT, "resources/voices/*.tres")):
        body = open(path, encoding="utf-8").read()
        who = os.path.basename(path)[:-5]
        for name in ("lines", "after", "replies"):
            for m in re.finditer(r'(&?)"((?:[^"\\]|\\.)*)"', field(body, name)):
                if not m[1]:             # names of occasions are written &"like this"
                    yield who, text(m[2])
    for path in glob.glob(os.path.join(ROOT, "resources/story/favours/*.tres")):
        body = open(path, encoding="utf-8").read()
        for name in ("ask", "thanks", "arrives"):
            for s in STRING.findall(field(body, name)):
                yield os.path.basename(path)[:-5], text(s)
    for path in glob.glob(os.path.join(ROOT, "resources/story/notes/tape_*.tres")):
        for s in text(STRING.findall(field(open(path, encoding="utf-8").read(), "text"))[0]).split("\n\n"):
            yield "june", s


def aloud(line):
    """Capitals are for the eye; a speaking machine spells them."""
    for a, b in SAID.items():
        line = re.sub(rf"(?<!\w){a}(?!\w)", b, line)
    return re.sub(r"\b[A-Z][A-Z']+\b", lambda m: m[0].lower(), line)


def speak(job):
    out, who, line = job
    voice, stretch, pitch, life, effects = VOICES[who]
    with tempfile.TemporaryDirectory() as t:
        subprocess.run(["flite", "-voice", voice, "--setf", f"duration_stretch={stretch}", "--setf", f"int_f0_target_mean={pitch}",
                        "--setf", f"int_f0_target_stddev={life}", "-t", aloud(line), "-o", t + "/v.wav"], check=True)
        subprocess.run(["sox", t + "/v.wav", "-r", "24000", "-C", "0", out, "gain", "-6", *effects.split(), "norm", "-2", "pad", "0", "0.08"],
                       check=True, stderr=subprocess.DEVNULL)


if __name__ == "__main__":
    os.makedirs(OUT, exist_ok=True)
    wanted = {}
    for who, line in jobs():
        if who in VOICES:
            wanted[os.path.join(OUT, f"{who}_{hashlib.md5(line.encode()).hexdigest()[:8]}.ogg")] = (who, line)
    for old in glob.glob(os.path.join(OUT, "*.ogg")):
        if os.path.normpath(old) not in {os.path.normpath(w) for w in wanted}:
            os.remove(old)
            if os.path.exists(old + ".import"):
                os.remove(old + ".import")
    todo = [(o, *w) for o, w in wanted.items() if not os.path.exists(o) or "--all" in sys.argv]
    with ThreadPoolExecutor(4) as pool:
        list(pool.map(speak, todo))
    print("lines:", len(wanted), "made now:", len(todo))
