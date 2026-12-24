"""Bakes every sculpted model into tools/art/out/. Then run: godot --headless --path . --script tools/bake_models.gd
Usage: python3 tools/art/sculpt.py [name ...]      Needs numpy, scipy, meshoptimizer."""
import os
import sys
from multiprocessing import Pool

os.environ.update(OMP_NUM_THREADS="1", OPENBLAS_NUM_THREADS="1")       # one model per core

import animals
import characters
import foliage
import guns
import props

JOBS = {b.name: (characters.build, b) for b in characters.BODIES} | {q.name: (props.build, q) for q in props.PROPS + animals.ANIMALS + guns.WEAPONS} | {n: (foliage.build, n) for n in foliage.PLANTS}


def run(name):
    f, arg = JOBS[name]
    try:
        f(arg)
    except Exception as e:
        print("FAILED", name, repr(e), flush=True)
        raise


if __name__ == "__main__":
    names = [n for n in JOBS if len(sys.argv) < 2 or any(n.startswith(a) for a in sys.argv[1:])]
    with Pool(4) as p:
        list(p.imap_unordered(run, names, chunksize=1))
