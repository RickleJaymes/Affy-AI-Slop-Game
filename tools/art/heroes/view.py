"""Quick look at a sculpt without the game: sphere-traces it on the processor.
python3 -m heroes.view affy head|bust|body|back|side|<deg> [size] -> tools/art/out/view_<...>.png   (from tools/art)"""
import pathlib
import sys

import numpy as np

from sdf import *

from .paint import Look, paint


def march(f, o, fwd, t, steps, close):
    """Distance along every ray to the first surface; 9 = nothing there."""
    live, hit = np.arange(len(o)), np.zeros(len(o), bool)
    for i in range(steps):
        d = f(o[live] + fwd * t[live][:, None])
        done = d < close
        hit[live[done]] = True
        t[live] += np.where(done, 0, np.maximum(d * .85, .0003))
        live = live[~done & (t[live] < 1.85)]
        if not len(live):
            break
    if len(live):
        hit[live] = f(o[live] + fwd * t[live][:, None]) < close + .002
    return np.where(hit, t, 9).astype(f32), hit


def render(hero, center, radius, yaw, w=440, h=520, part=None, pitch=0.0, steps=26):
    """Orthographic picture from the front, turned by `yaw` degrees."""
    a = np.radians(yaw)
    x, y = np.meshgrid(np.linspace(-1, 1, w) * w / h, np.linspace(1, -1, h))
    fwd = v(-np.sin(a) * 1, 0, np.cos(a))
    right = np.cross(v(0, 1, 0), -fwd).astype(f32)
    up = v(0, 1, 0)
    if pitch:
        t = np.radians(pitch)
        fwd, up = fwd * np.cos(t) - up * np.sin(t), up * np.cos(t) + fwd * np.sin(t)
    f = lambda q: np.min(np.stack([l.d for l in hero.layers(q, part)]), 0)
    # A small picture first: it tells the big one where to start and which rays hit nothing.
    k = 6
    ch, cw = h // k + 1, w // k + 1
    xs, ys = np.meshgrid((np.arange(cw) * k + k / 2) / w * 2 - 1, 1 - (np.arange(ch) * k + k / 2) / h * 2)
    base = lambda x, y: (v(*center) + (x.ravel()[:, None] * w / h * right + y.ravel()[:, None] * up).astype(f32) * radius - fwd * .9).astype(f32)
    slack = radius / h * k * 1.6
    t0, _ = march(f, base(xs, ys), fwd, np.zeros(ch * cw, f32), 34, slack)
    t0 = t0.reshape(ch, cw)
    from scipy.ndimage import minimum_filter
    t0 = np.maximum(minimum_filter(t0, 3) - slack, 0)[np.arange(h) // k][:, np.arange(w) // k].ravel()
    o = base(x * h / w, y)
    t, hit = np.full(len(o), 9, f32), np.zeros(len(o), bool)
    some = np.nonzero(t0 < 1.8)[0]
    t[some], hit[some] = march(f, o[some], fwd, t0[some].astype(f32), steps, .0003)
    img = np.full((len(o), 3), .82, f32)
    p = o[hit] + fwd * t[hit][:, None]
    n = gradient(f, p, .00035)
    ao = occlusion(f, p, n, .05)
    hero.art.prime(hero, p, n, part)
    color, rough, metal, _ = paint(hero.layers(p, part), Look(hero, p, n, ao))
    lin = np.where(color > .04, ((color + .055) / 1.055) ** 2.4, color / 12.92)
    light = np.zeros((len(p), 3), f32)
    view = -fwd
    for way, c, e in (((-.6, .65, -.75), (1, .93, .84), 1.25), ((.9, .25, -.4), (.6, .72, 1), .3), ((.3, .5, 1), (.8, .85, 1), .5)):
        l = way[0] * right + way[1] * up + way[2] * fwd
        l = l / np.linalg.norm(l)
        k = np.clip(n @ l, 0, 1)
        half = (l + view) / np.linalg.norm(l + view)
        g = 2 / np.maximum(rough, .1) ** 3
        spec = np.clip(n @ half, 0, 1) ** g * (g + 2) / 8 * (.05 + .7 * metal)
        light += (k[:, None] * lin * (1 - metal[:, None] * .6) + (spec * k)[:, None] * (1 + metal[:, None] * (lin * 2 - 1))) * v(*c) * e
    light += lin * (v(.5, .56, .66) * .5 * (.6 + .4 * n[:, 1:2])) * ao[:, None]
    light *= (.55 + .45 * ao)[:, None]
    light = light / (1 + light * .25)
    img[hit] = np.clip(np.where(light > .0031, 1.055 * np.maximum(light, 1e-6) ** (1 / 2.4) - .055, light * 12.92), 0, 1)
    return (img.reshape(h, w, 3) * 255).astype(np.uint8)


VIEWS = {"head": (.145, .165, 0), "head34": (.145, .165, 35), "headside": (.145, .165, 90), "headback": (.145, .165, 160), "bust": (-.1, .42, 0), "bust34": (-.1, .42, 30),
         "body": (None, .98, 0), "body34": (None, .98, 32), "side": (None, .98, 90), "back": (None, .98, 180), "legs": (-.95, .5, 20), "feet": (-1.4, .24, 25), "hips": (-.6, .4, 20), "bustback": (-.1, .42, 180)}


def shot(job):
    from . import cast
    name, view, size = job
    hero = cast.HEROES[name]
    at, r, yaw = VIEWS[view]
    c = (0, .93 if at is None else hero.head_y + at, 0)
    part = "head" if view.startswith("head") else None
    w = size if at is not None else int(size * .62)
    from PIL import Image
    im = Image.fromarray(render(hero, c, r, yaw, w, int(size * 1.15) if at is not None else size, part))
    out = pathlib.Path(__file__).resolve().parents[1] / "out"
    out.mkdir(exist_ok=True)
    im.save(out / f"view_{name}_{view}.png")
    return np.asarray(im)


if __name__ == "__main__":
    from multiprocessing import Pool
    from PIL import Image
    names, views, size = sys.argv[1].split(","), sys.argv[2].split(","), int(sys.argv[3]) if len(sys.argv) > 3 else 420
    with Pool(4) as pool:
        ims = pool.map(shot, [(n, w, size) for n in names for w in views], chunksize=1)
    hh = max(i.shape[0] for i in ims)
    ims = [np.pad(i, ((0, hh - i.shape[0]), (0, 0), (0, 0))) for i in ims]
    Image.fromarray(np.concatenate(ims, 1)).save(pathlib.Path(__file__).resolve().parents[1] / "out" / "view.png")
