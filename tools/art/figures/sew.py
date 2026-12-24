"""Drops the garments of a character side by side (they do not depend on each other's folds) and remembers the result.
Usage (from tools/art): python -m figures.sew name garments"""
import os
import subprocess
import sys

if __name__ == "__main__":
    name, count = sys.argv[1], int(sys.argv[2])
    if len(sys.argv) > 3:
        from . import cast
        cast.dress(name)
        sys.exit()
    jobs = [subprocess.Popen([sys.executable, "-m", "figures.sew", name, str(count), "go"], env={**os.environ, "SEW": str(k + 1), "OMP_NUM_THREADS": "1"}, stdout=subprocess.DEVNULL) for k in range(count)]
    for j in jobs:
        j.wait()
