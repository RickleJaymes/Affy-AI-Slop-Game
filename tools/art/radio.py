#!/usr/bin/env python3
"""Speaks every radio line of the story and saves it as assets/audio/radio/<name>.ogg.
Lines come from resources/story/chapters/*.tres and resources/story/radio.tres.
Needs flite and sox. Only makes what is missing, unless called with --all."""
import glob, os, re, subprocess, sys, tempfile
from concurrent.futures import ThreadPoolExecutor

ROOT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..")
OUT = os.path.join(ROOT, "assets", "audio", "radio")


def lists(path):
    text = open(path, encoding="utf-8").read()
    for name, body in re.findall(r'^(\w+) = Array\[String\]\(\[(.*)\]\)$', text, re.M):
        yield name, re.findall(r'"((?:[^"\\]|\\.)*)"', body)


def jobs():
    for path in sorted(glob.glob(os.path.join(ROOT, "resources/story/chapters/*.tres"))):
        n = os.path.basename(path)[:-5]
        for name, lines in lists(path):
            if not name.endswith(("calls", "done")):
                continue
            for i, line in enumerate(lines):
                yield f"{n}_{ {'done_calls': 'done', 'hold_calls': 'hold', 'told_calls': 'told', 'told_done': 'told_done'}.get(name, 'start')}_{i}", line
    for name, lines in lists(os.path.join(ROOT, "resources/story/radio.tres")):
        for i, line in enumerate(lines):
            yield f"{name}_{i}", line


def speak(job):
    name, line = job
    out = os.path.join(OUT, name + ".ogg")
    if not line or (os.path.exists(out) and "--all" not in sys.argv):
        return
    with tempfile.TemporaryDirectory() as t:
        subprocess.run(["flite", "-voice", "slt", "--setf", "duration_stretch=1.14", "--setf", "int_f0_target_mean=158",
                        "--setf", "int_f0_target_stddev=24", "-t", line, "-o", t + "/v.wav"], check=True)
        # A small speaker on a bad channel: narrow, crushed, with hiss and a click at both ends.
        subprocess.run(["sox", t + "/v.wav", "-r", "22050", t + "/r.wav", "highpass", "420", "lowpass", "2900",
                        "gain", "-8", "overdrive", "14", "10", "gain", "-4", "compand", "0.02,0.1", "6:-60,-60,-30,-16,-10,-9", "norm", "-5", "pad", "0.16", "0.2"], check=True)
        length = subprocess.run(["soxi", "-D", t + "/r.wav"], capture_output=True, text=True, check=True).stdout.strip()
        subprocess.run(["sox", "-n", "-r", "22050", "-c", "1", t + "/h.wav", "synth", length, "pinknoise", "highpass", "900",
                        "lowpass", "4200", "tremolo", "7", "40", "gain", "-23", "fade", "t", "0.01", length, "0.05"], check=True)
        subprocess.run(["sox", "-m", t + "/r.wav", t + "/h.wav", "-C", "0", out, "norm", "-3"], check=True)


if __name__ == "__main__":
    os.makedirs(OUT, exist_ok=True)
    wanted = {name for name, _ in jobs()}
    for old in glob.glob(os.path.join(OUT, "*.ogg")):          # what nobody says any more
        if os.path.basename(old)[:-4] not in wanted or "--all" in sys.argv:
            for f in (old, old + ".import"):
                if os.path.exists(f):
                    os.remove(f)
    with ThreadPoolExecutor(4) as pool:
        list(pool.map(speak, jobs()))
    print("radio lines:", len(os.listdir(OUT)))
