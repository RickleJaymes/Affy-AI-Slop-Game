"""Bakes every tileable surface texture in assets/textures/ (albedo, normal, orm).
Offline art tool, not part of the game. Needs numpy, scipy, pillow.
Usage: python3 tools/art/textures.py [name ...]"""
import pathlib
import sys
import zlib
from multiprocessing import Pool

import numpy as np
from PIL import Image, ImageDraw, ImageFilter
from scipy import ndimage as nd

N = 1024
OUT = pathlib.Path(__file__).resolve().parents[2] / "assets/textures"
Y, X = np.mgrid[0:N, 0:N].astype(np.float32) / N


# ---------------------------------------------------------------- helpers (all of them tile)

def noise(rng, low, high, power=1.0, stretch=(1, 1)):
    """Band-limited noise, 0..1, `low`..`high` cycles per tile."""
    fy = np.fft.fftfreq(N, 1 / N)[:, None] * stretch[1]
    fx = np.fft.rfftfreq(N, 1 / N)[None, :] * stretch[0]
    f = np.hypot(fx, fy)
    amp = np.where((f >= low) & (f <= high), 1.0 / np.maximum(f, 1e-6) ** power, 0)
    img = np.fft.irfft2(np.fft.rfft2(rng.standard_normal((N, N))) * amp, (N, N))
    lo, hi = np.percentile(img, [0.5, 99.5])
    return np.clip((img - lo) / (hi - lo), 0, 1).astype(np.float32)


def fbm(rng, low=2, high=256):
    return noise(rng, low, high, 1.7)


def cells(rng, n):
    """Distance to nearest and second nearest of n random points, and the nearest one's index."""
    from scipy.spatial import cKDTree
    pts = rng.random((n, 2))
    d, i = cKDTree(pts, boxsize=1.0).query(np.stack([X.ravel(), Y.ravel()], 1) % 1.0, k=2, workers=1)
    return (d[:, 0].reshape(N, N).astype(np.float32), d[:, 1].reshape(N, N).astype(np.float32), i[:, 0].reshape(N, N))


def warp(img, rng, amount, low=2, high=24):
    dx, dy = (noise(rng, low, high, 1.5) - 0.5) * amount * N, (noise(rng, low, high, 1.5) - 0.5) * amount * N
    return nd.map_coordinates(img, [Y * N + dy, X * N + dx], order=1, mode="grid-wrap")


def cracks(rng, n, width, wobble=0.05):
    d1, d2, _ = cells(rng, n)
    return np.clip(1 - warp(d2 - d1, rng, wobble, 3, 60) / width, 0, 1)


def blur(a, s):
    return nd.gaussian_filter(a, s, mode="wrap")


def step(a, lo, hi):
    t = np.clip((a - lo) / (hi - lo), 0, 1)
    return t * t * (3 - 2 * t)


def ramp(t, *colors):
    c = np.array(colors, np.float32)
    x = np.clip(t, 0, 1) * (len(c) - 1)
    i = np.minimum(x.astype(int), len(c) - 2)
    f = (x - i)[..., None]
    return c[i] * (1 - f) + c[i + 1] * f


def mix(a, b, t):
    t = np.asarray(t)
    if t.ndim == 2 and np.ndim(a) == 3:
        t = t[..., None]
    return a * (1 - t) + b * t


def save(name, albedo, height, rough, metal=0.0, depth=4.0, size=1024, ao_strength=1.0):
    """`depth` scales the normal map; height is 0..1."""
    albedo = np.clip(albedo, 0, 1)
    ao = np.clip(1 - (blur(height, 7) - height) * 3.0 * ao_strength, 0.25, 1)
    albedo = albedo * (0.55 + 0.45 * ao[..., None])
    gx = (np.roll(height, -1, 1) - np.roll(height, 1, 1)) * depth * 4
    gy = (np.roll(height, -1, 0) - np.roll(height, 1, 0)) * depth * 4
    n = np.stack([-gx, gy, np.ones_like(gx)], -1)
    n /= np.linalg.norm(n, axis=-1, keepdims=True)
    orm = np.stack([ao, np.broadcast_to(rough, ao.shape), np.broadcast_to(metal, ao.shape)], -1)
    for suffix, img, s in (("albedo", albedo, size), ("normal", n * 0.5 + 0.5, size), ("orm", orm, size // 2)):
        im = Image.fromarray((np.clip(img, 0, 1) * 255 + 0.5).astype(np.uint8))
        im.resize((s, s), Image.LANCZOS).save(OUT / f"{name}_{suffix}.jpg", quality=90, subsampling=0)


# ---------------------------------------------------------------- ground

def grass(r):
    base = fbm(r, 2, 60)
    # Thousands of short strokes read as trampled grass.
    im = Image.new("L", (N, N), 90)
    d = ImageDraw.Draw(im)
    for _ in range(26000):
        x, y, a, l, v = r.random() * N, r.random() * N, r.normal(-np.pi / 2, 0.9), r.uniform(8, 30), int(r.uniform(30, 255))
        for ox in (-N, 0, N):
            for oy in (-N, 0, N):
                if -40 < x + ox < N + 40 and -40 < y + oy < N + 40:
                    d.line([x + ox, y + oy, x + ox + np.cos(a) * l, y + oy + np.sin(a) * l], fill=v, width=2)
    blades = np.asarray(im, np.float32) / 255
    h = 0.75 * blades + 0.25 * base
    dead = step(fbm(r, 2, 20), 0.45, 0.8)
    col = mix(ramp(h, (.12, .145, .065), (.235, .275, .12), (.4, .43, .21)), ramp(h, (.2, .165, .095), (.37, .31, .18), (.52, .46, .29)), dead * 0.75)
    save("grass", col, h, 0.93, depth=2.2)


def dirt(r):
    d1, _, i = cells(r, 900)
    size = r.random(900)[i]
    stones = np.clip(1 - d1 / (0.004 + 0.012 * size), 0, 1) ** 0.5 * (size > 0.45)
    base = fbm(r, 3, 400)
    h = np.maximum(base * 0.55, stones * 0.9)
    col = mix(ramp(base, (.18, .14, .1), (.3, .24, .17), (.42, .35, .26)), ramp(size, (.26, .24, .21), (.42, .39, .35)), step(stones, 0.2, 0.5))
    save("dirt", col, h, 0.95, depth=4)


def asphalt(r):
    grain = noise(r, 90, 420, 0.3)
    patch = fbm(r, 1, 12)
    crack = np.maximum(cracks(r, 14, 0.0045, 0.12), cracks(r, 90, 0.0022, 0.06) * step(patch, 0.55, 0.75))
    oil = step(fbm(r, 2, 10), 0.72, 0.95)
    h = grain * 0.35 + 0.45 - crack * 0.6
    col = ramp(grain * 0.55 + patch * 0.45, (.12, .12, .125), (.215, .213, .212), (.32, .315, .3))
    col = mix(col, np.array((.03, .03, .03)), np.maximum(crack * 0.9, oil * 0.5))
    save("asphalt", col, h, 0.93 - oil * 0.45, depth=3.0)


def concrete(r):
    """Paving slabs, 2 x 2 per tile."""
    base, fine = fbm(r, 2, 200), noise(r, 80, 400, 0.5)
    u, v = (X * 2) % 1, (Y * 2) % 1
    gap = 1 - step(np.minimum(np.minimum(u, 1 - u), np.minimum(v, 1 - v)), 0.004, 0.014)
    crack = cracks(r, 10, 0.003, 0.15) * step(fbm(r, 1, 6), 0.4, 0.6)
    tone = r.random((2, 2))[(Y * 2).astype(int) % 2, (X * 2).astype(int) % 2]
    col = ramp(base * 0.7 + fine * 0.15 + tone * 0.2, (.24, .235, .22), (.39, .38, .355), (.52, .51, .48))
    moss = step(fbm(r, 4, 60), 0.55, 0.85) * blur(gap, 10) * 3
    col = mix(mix(col, np.array((.07, .065, .055)), np.maximum(gap, crack) * 0.85), np.array((.14, .17, .07)), np.clip(moss, 0, 0.8))
    save("concrete", col, base * 0.2 + fine * 0.12 + 0.55 - gap * 0.5 - crack * 0.4, 0.9, depth=3)


# ---------------------------------------------------------------- walls

def brick(r):
    rows, cols = 24, 8
    row = np.floor(Y * rows)
    u = (X * cols + (row % 2) * 0.5) % cols
    fx, fy = u % 1, (Y * rows) % 1
    edge = np.minimum(np.minimum(fx, 1 - fx) * 3.0, np.minimum(fy, 1 - fy))
    edge = edge + (noise(r, 30, 200, 0.8) - 0.5) * 0.09
    b = step(edge, 0.07, 0.15)
    tone = r.random((rows, cols))[row.astype(int) % rows, u.astype(int) % cols]
    base, grime = fbm(r, 6, 400), fbm(r, 1, 10)
    col = ramp(tone * 0.65 + base * 0.35, (.17, .075, .055), (.31, .13, .09), (.42, .2, .135), (.4, .27, .2))
    col = mix(ramp(base, (.24, .225, .2), (.41, .39, .35)), col, b)
    col = mix(col, col * 0.7, step(grime, 0.45, 1.0)[..., None])
    save("brick", col, b * (0.55 + tone * 0.15) + base * 0.25, 0.9 - b * 0.06, depth=3.6)


def siding(r):
    """Horizontal clapboards; white paint so buildings can tint it."""
    rows = 10
    fy, row = (Y * rows) % 1, np.floor(Y * rows).astype(int) % rows
    grain = noise(r, 3, 400, 0.9, (1.6, 0.12))
    tone = r.random(rows)[row]
    peel = step(fbm(r, 4, 200) + (fy - 0.5) * 0.25, 0.87, 0.92)
    dirt_ = fbm(r, 2, 30)
    paint = ramp(tone * 0.3 + (1 - dirt_) * 0.7, (.5, .49, .46), (.72, .71, .68), (.85, .84, .81))
    col = mix(paint, ramp(grain, (.17, .13, .1), (.36, .3, .24)), peel)
    lap = np.clip(fy * 1.0, 0, 1)
    shadow = 1 - step(fy, 0.0, 0.05) * 0.75
    col = col * (1 - 0.65 * shadow[..., None] * (fy < 0.05)[..., None])
    save("siding", col, lap * 0.55 + grain * 0.08 - peel * 0.07 + 0.2, 0.72 + peel * 0.2, depth=3.2, ao_strength=0.5)


def trim(r):
    """Painted boards for window frames, door leaves and posts; white so they can be tinted."""
    grain, base = noise(r, 3, 400, 0.9, (1.4, 0.1)), fbm(r, 2, 60)
    chips = step(fbm(r, 6, 220) * 0.8 + grain * 0.2, 0.76, 0.82)
    col = ramp(base * 0.7 + grain * 0.3, (.58, .57, .53), (.74, .73, .69), (.84, .83, .79))
    col = mix(col, ramp(grain, (.2, .15, .11), (.36, .3, .24)), chips)
    save("trim", col, 0.5 + grain * 0.12 - chips * 0.12, 0.7 + chips * 0.2, depth=1.6)


def plaster(r):
    base, fine = fbm(r, 2, 120), noise(r, 60, 300, 0.7)
    crack = cracks(r, 9, 0.0022, 0.2) * step(fbm(r, 1, 6), 0.45, 0.6)
    stain = step(noise(r, 2, 60, 1.4, (0.3, 3.0)), 0.55, 0.95)
    damage = step(fbm(r, 2, 60), 0.94, 0.985) * 0.6
    col = ramp(base * 0.8 + fine * 0.2, (.56, .53, .47), (.71, .68, .62), (.8, .78, .72))
    col = mix(col, np.array((.36, .3, .22)), stain * 0.36)
    col = mix(mix(col, np.array((.42, .39, .35)), damage), np.array((.15, .13, .11)), crack * 0.8)
    save("plaster", col, 0.55 + base * 0.12 + fine * 0.1 - crack * 0.25 - damage * 0.2, 0.93, depth=2.4)


def planks(r):
    """Floor / fence boards, 8 per tile, running along X."""
    rows = 8
    fy, row = (Y * rows) % 1, np.floor(Y * rows).astype(int) % rows
    seam = r.random(rows)[row]
    butt = np.abs((X - seam + 0.5) % 1 - 0.5)
    gap = np.maximum(1 - step(np.minimum(fy, 1 - fy), 0.015, 0.05), 1 - step(butt, 0.0015, 0.004))
    shift = (r.random(rows)[row] * N).astype(int)
    grain = noise(r, 2, 420, 0.75, (1.6, 0.06))
    grain = grain[(Y * N).astype(int), ((X * N).astype(int) + shift) % N]
    knots = np.clip(1 - cells(r, 26)[0] / 0.013, 0, 1)
    tone = r.random(rows)[row]
    wear = fbm(r, 2, 40)
    col = ramp(grain * 0.6 + tone * 0.4, (.13, .085, .05), (.27, .185, .115), (.42, .305, .2))
    col = mix(col, col.mean(-1, keepdims=True) * np.array((1.05, 1.0, .93)), wear[..., None] * 0.6)
    col = mix(col, np.array((.035, .025, .018)), np.clip(gap + knots * 0.7, 0, 1) * 0.9)
    save("planks", col, 0.6 + grain * 0.22 + tone * 0.08 - gap * 0.6 - knots * 0.1, 0.8 + wear * 0.12, depth=3)


def corrugated(r):
    ridges = 12
    wave = 0.5 + 0.5 * np.cos(X * ridges * 2 * np.pi)
    base = fbm(r, 2, 200)
    streak = noise(r, 2, 90, 1.2, (0.25, 3.0))
    rust = step(streak * 0.55 + base * 0.45, 0.55, 0.72)
    screws = np.zeros((N, N), np.float32)
    for sy in (0.06, 0.56):
        for k in range(0, ridges, 2):
            screws = np.maximum(screws, np.clip(1 - np.hypot((X - k / ridges + 0.5) % 1 - 0.5, Y - sy) / 0.006, 0, 1))
    col = mix(ramp(base, (.4, .42, .43), (.58, .6, .6), (.68, .69, .68)), ramp(base, (.17, .075, .035), (.33, .155, .07), (.45, .25, .13)), rust)
    save("corrugated", col, wave * 0.8 + base * 0.04 + step(screws, 0, 0.4) * 0.12, 0.42 + rust * 0.45, (1 - rust) * 0.75, depth=5.5, ao_strength=0.35)


def metal(r):
    """Painted steel with chips and scratches; light, so parts can tint it."""
    base, fine = fbm(r, 2, 200), noise(r, 100, 400, 0.4)
    chips = step(fbm(r, 5, 300), 0.74, 0.79)
    scratch = step(noise(r, 3, 420, 0.5, (0.1, 2.5)), 0.86, 0.96)
    rust = step(fbm(r, 3, 90), 0.62, 0.85)
    col = mix(ramp(base, (.5, .5, .49), (.68, .68, .66)), ramp(fine, (.2, .1, .05), (.4, .21, .1)), np.maximum(chips, rust * 0.75))
    save("metal", mix(col, col * 1.35, scratch[..., None] * 0.4), 0.6 + fine * 0.05 - chips * 0.2 + rust * fine * 0.2, 0.45 + np.maximum(chips, rust) * 0.45, 0.25, depth=2)


def shingles(r):
    rows, cols = 12, 10
    row = np.floor(Y * rows).astype(int)
    u = (X * cols + r.random(rows)[row % rows] * cols) % cols
    fx, fy = u % 1, (Y * rows) % 1
    tone = r.random((rows, cols))[row % rows, u.astype(int) % cols]
    gap = 1 - step(np.minimum(fx, 1 - fx), 0.01, 0.04)
    grain = noise(r, 60, 420, 0.3)
    moss = step(fbm(r, 2, 80), 0.62, 0.85)
    col = ramp(tone * 0.6 + grain * 0.4, (.085, .08, .08), (.17, .155, .15), (.27, .245, .23))
    col = mix(col * (1 - 0.7 * np.maximum(gap, 1 - step(fy, 0, 0.12))[..., None]), np.array((.12, .14, .06)), moss * 0.6)
    save("shingles", col, fy * 0.6 + tone * 0.15 + grain * 0.12 - gap * 0.3, 0.94, depth=3.6, ao_strength=0.5)


def tiles(r):
    n = 8
    fx, fy, ix, iy = (X * n) % 1, (Y * n) % 1, (X * n).astype(int) % n, (Y * n).astype(int) % n
    gap = 1 - step(np.minimum(np.minimum(fx, 1 - fx), np.minimum(fy, 1 - fy)), 0.012, 0.03)
    tone, grime = r.random((n, n))[iy, ix], fbm(r, 2, 80)
    broken = cracks(r, 40, 0.003, 0.04) * (tone > 0.72)
    col = mix(np.array((.66, .64, .58)), np.array((.27, .32, .31)), ((ix + iy) % 2).astype(np.float32)[..., None] * np.ones(3))
    col = col * (0.75 + tone[..., None] * 0.2)
    col = mix(col, np.array((.17, .14, .1)), np.clip(step(grime, 0.35, 0.9) * 0.65 + gap * 0.8 + broken * 0.7, 0, 0.92))
    save("tiles", col, 0.6 - gap * 0.4 + tone * 0.05 - broken * 0.25, 0.35 + step(grime, 0.3, 0.8) * 0.5, depth=2.5)


def bark(r):
    ridge = noise(r, 3, 120, 0.9, (0.3, 1.8))
    fine = noise(r, 30, 420, 0.6, (0.4, 1.5))
    h = np.abs(ridge * 2 - 1) ** 0.7 * 0.8 + fine * 0.2
    moss = step(fbm(r, 2, 40), 0.6, 0.9)
    col = mix(ramp(h, (.09, .07, .055), (.24, .19, .15), (.4, .34, .275)), np.array((.13, .15, .07)), moss * 0.45)
    save("bark", col, h, 0.95, depth=5)


# ---------------------------------------------------------------- special maps

def detail(r):
    """Packed greyscale helpers for shaders: R fabric weave, G grime, B splatter, A cloud noise."""
    weave = 0.5 + 0.25 * np.sin(X * 128 * 2 * np.pi) * np.sign(np.sin(Y * 64 * 2 * np.pi)) + 0.25 * np.sin(Y * 128 * 2 * np.pi)
    weave = np.clip(weave * 0.6 + noise(r, 20, 300, 0.6) * 0.4, 0, 1)
    d1, _, i = cells(r, 420)
    size = r.random(420)[i] ** 3
    splat = step(warp(np.clip(1 - d1 / (0.004 + 0.05 * size), 0, 1), r, 0.03, 4, 60), 0.1, 0.35)
    img = np.stack([weave, fbm(r, 2, 300), splat, fbm(r, 1, 64)], -1)
    Image.fromarray((img * 255).astype(np.uint8), "RGBA").resize((512, 512), Image.LANCZOS).save(OUT / "detail.png")


def leaf_cards(r):
    """Atlas with alpha: left half a conifer branch, right half a cluster of broad leaves."""
    s = 1024
    im = Image.new("RGBA", (s, s // 2), (40, 52, 24, 0))
    d = ImageDraw.Draw(im)
    half = s // 2

    def twig(x0, y0, x1, y1, size, tone):
        """A thin shoot with needles all along it, darker below and pale at the young tip."""
        length = np.hypot(x1 - x0, y1 - y0)
        ang = np.arctan2(y1 - y0, x1 - x0)
        d.line([x0, y0, x1, y1], fill=(58, 42, 28, 255), width=2 if size < 15 else 3)
        n = max(5, int(length / 1.9))
        for k in range(n + 1):
            t = k / n
            px, py = x0 + (x1 - x0) * t, y0 + (y1 - y0) * t
            for side in (-1, 1):
                a = ang + side * r.uniform(0.35, 0.85) * (1.1 - 0.5 * t)
                l = size * r.uniform(0.75, 1.2) * (1 - 0.35 * t)
                g = tone * r.uniform(0.62, 1.1) * (0.75 + 0.5 * t)
                d.line([px, py, px + np.cos(a) * l, py + np.sin(a) * l], fill=(int(42 * g), int(66 * g), int(36 * g), 255), width=2)

    # A bough: one stem, side shoots that sag and split, daylight between them.
    root, tip = np.array([half / 2, half - 4.0]), np.array([half / 2 + 6, 26.0])
    d.line([*root, *tip], fill=(60, 44, 30, 255), width=6)
    for i, t in enumerate(np.linspace(0.07, 0.97, 17)):
        side = 1 if i % 2 else -1
        p = root + (tip - root) * t
        out = (205 * np.sin(min(t * 2.6 + 0.35, np.pi * 0.5)) * (1.03 - t) + 16) * r.uniform(0.82, 1.1)
        a = -np.pi / 2 + side * r.uniform(0.82, 1.06)
        e = p + np.array([np.cos(a), np.sin(a)]) * out
        e = np.clip(e, 12, half - 12)
        tone = 0.42 if r.random() < 0.07 else r.uniform(0.85, 1.2)
        twig(*p, *e, 15, tone)
        for u in (0.35, 0.58, 0.78):
            if out > 60:
                q = p + (e - p) * u
                for s2 in (-1, 1):
                    b = a + s2 * r.uniform(0.6, 0.9)
                    f = np.clip(q + np.array([np.cos(b), np.sin(b)]) * out * (0.42 * (1.15 - u)), 10, half - 10)
                    twig(*q, *f, 12, tone * r.uniform(0.85, 1.15))
    twig(*(root + (tip - root) * 0.15), *tip, 15, 1.05)
    leaves = []
    for _ in range(520):
        a, rad = r.uniform(0, 2 * np.pi), 225 * np.sqrt(r.random())
        leaves.append((half * 1.5 + np.cos(a) * rad, half / 2 + np.sin(a) * rad * 0.95, r.uniform(0, 2 * np.pi), r.uniform(26, 44)))
    for i, (cx, cy, a, l) in enumerate(leaves):
        g = 0.5 + 0.75 * i / len(leaves) * r.uniform(0.7, 1.2)
        tint = r.random() < 0.13
        col = (int(118 * g), int(92 * g), int(38 * g), 255) if tint else (int(66 * g), int(88 * g), int(36 * g), 255)
        pts = [(cx + np.cos(a) * l * u - np.sin(a) * l * w, cy + np.sin(a) * l * u + np.cos(a) * l * w)
               for u, w in ((-.5, 0), (-.2, .22), (.15, .2), (.5, 0), (.15, -.2), (-.2, -.22))]
        pts = [(min(max(x, half + 8), s - 8), min(max(y, 8), half - 8)) for x, y in pts]
        d.polygon(pts, fill=col)
        d.line([pts[0], pts[3]], fill=tuple(int(c * 0.75) for c in col[:3]) + (255,), width=2)
    # Bleed colour into the transparent area so mipmaps don't get dark fringes.
    a = np.asarray(im).astype(np.float32)
    alpha = a[..., 3:] / 255
    col, w = a[..., :3] * alpha, alpha.copy()
    for sig in (2, 6, 18, 60):
        c, k = nd.gaussian_filter(a[..., :3] * alpha, (sig, sig, 0)), nd.gaussian_filter(alpha, (sig, sig, 0))
        fill = (w < 0.5) & (k > 1e-3)
        col, w = np.where(fill, c / np.maximum(k, 1e-3), col), np.where(fill, 1, w)
    Image.fromarray(np.concatenate([np.clip(col, 0, 255), a[..., 3:]], -1).astype(np.uint8), "RGBA").save(OUT / "leaves.png")


def blood(r):
    """2 x 2 atlas of splats for decals: colour with alpha."""
    s = 256
    sheet = np.zeros((s * 2, s * 2, 4), np.float32)
    yy, xx = np.mgrid[-1:1:s * 1j, -1:1:s * 1j]
    for k in range(4):
        f = 0.42 - np.hypot(xx, yy) + 0.14 * sum(np.sin(np.arctan2(yy, xx) * m + r.uniform(0, 6)) / m ** 0.8 for m in range(2, 9)) * 0.6
        for _ in range(60):
            a, d_ = r.uniform(0, 2 * np.pi), r.uniform(0.35, 0.88)
            f = np.maximum(f, r.uniform(0.01, 0.06) * (1.1 - d_) * 1.6 - np.hypot(xx - np.cos(a) * d_, yy - np.sin(a) * d_))
        a = np.clip(f * 28, 0, 1) * np.clip((0.98 - np.hypot(xx, yy)) * 12, 0, 1)
        thick = np.clip(f * 4, 0, 1)
        j, i = divmod(k, 2)
        sheet[j * s:(j + 1) * s, i * s:(i + 1) * s] = np.stack([0.24 - thick * 0.12, 0.012 + 0 * a, 0.01 + 0 * a, a * (0.75 + thick * 0.22)], -1)
    Image.fromarray((np.clip(sheet, 0, 1) * 255).astype(np.uint8), "RGBA").save(OUT / "blood.png")


ALL = [grass, dirt, asphalt, concrete, brick, siding, trim, plaster, planks, corrugated, metal, shingles, tiles, bark, detail, leaf_cards, blood]


def run(f):
    f(np.random.default_rng(zlib.crc32(f.__name__.encode())))
    return f.__name__


if __name__ == "__main__":
    OUT.mkdir(parents=True, exist_ok=True)
    todo = [f for f in ALL if len(sys.argv) < 2 or f.__name__ in sys.argv[1:]]
    with Pool(4) as p:
        for name in p.imap_unordered(run, todo):
            print("baked", name)
