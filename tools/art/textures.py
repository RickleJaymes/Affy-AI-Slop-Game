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
    grain = noise(r, 110, 480, 0.2)
    d1, _, i = cells(r, 26000)
    chip = r.random(26000)[i]
    stones = np.clip(1 - d1 / 0.0036, 0, 1) ** 0.6 * (chip > 0.35)          # what the tyres have laid bare
    patch, worn = fbm(r, 1, 12), step(fbm(r, 2, 30), 0.35, 0.8)
    crack = np.maximum(cracks(r, 11, 0.0035, 0.16), cracks(r, 260, 0.0018, 0.05) * step(patch, 0.62, 0.72))     # long ones, and here and there a crazed spot
    oil = step(fbm(r, 2, 14), 0.86, 1.0)
    h = grain * 0.2 + stones * 0.3 * (0.4 + 0.6 * worn) + 0.4 - crack * 0.6
    col = ramp(patch * 0.6 + worn * 0.4, (.135, .135, .138), (.19, .188, .185), (.25, .245, .235)) * (0.82 + 0.36 * grain[..., None])
    col = mix(col, ramp(chip, (.2, .2, .2), (.36, .35, .33), (.46, .43, .38)), stones * (0.25 + 0.5 * worn))
    col = mix(col, np.array((.03, .03, .03)), np.maximum(crack * 0.9, oil * 0.4))
    save("asphalt", col, h, 0.94 - oil * 0.3, depth=1.7)


def concrete(r):
    """Paving slabs, 2 x 2 per tile."""
    base, fine = fbm(r, 2, 200), noise(r, 80, 460, 0.4)
    warpx, warpy = (fbm(r, 4, 90) - 0.5) * 0.012, (fbm(r, 4, 90) - 0.5) * 0.012
    u, v = (X * 2 + warpx) % 1, (Y * 2 + warpy) % 1
    rim = np.minimum(np.minimum(u, 1 - u), np.minimum(v, 1 - v))
    gap = 1 - step(rim, 0.004, 0.014)
    chipped = (1 - step(rim, 0.012, 0.045)) * step(fbm(r, 8, 120), 0.6, 0.75)
    crack = cracks(r, 10, 0.003, 0.15) * step(fbm(r, 1, 6), 0.4, 0.6)
    pits = step(noise(r, 60, 300, 0.4), 0.9, 0.97)
    grit = step(noise(r, 150, 500, 0.1), 0.75, 1.0)
    tone = r.random((2, 2))[(Y * 2).astype(int) % 2, (X * 2).astype(int) % 2]
    col = ramp(base * 0.55 + fine * 0.3 + tone * 0.2, (.25, .243, .225), (.375, .365, .34), (.49, .478, .45))
    col = mix(col, np.array((.52, .5, .46)), grit * 0.3)
    moss = step(fbm(r, 4, 60), 0.55, 0.85) * blur(gap, 10) * 3
    col = mix(mix(col, np.array((.07, .065, .055)), np.maximum(np.maximum(gap, crack) * 0.85, np.maximum(pits * 0.45, chipped * 0.35))), np.array((.13, .145, .075)), np.clip(moss, 0, 0.75))
    save("concrete", col, base * 0.2 + fine * 0.14 + 0.55 - gap * 0.5 - crack * 0.4 - pits * 0.12 - chipped * 0.2, 0.92, depth=3)


def cast(r):
    """Concrete poured into a mould: barriers, pillars, walls. No joints."""
    base, fine, big = fbm(r, 3, 260), noise(r, 80, 460, 0.4), fbm(r, 1, 8)
    d1, _, i = cells(r, 1500)
    bubbles = np.clip(1 - d1 / (0.0012 + 0.0042 * r.random(1500)[i] ** 4), 0, 1) ** 0.5
    crack = cracks(r, 7, 0.0026, 0.2) * step(fbm(r, 1, 6), 0.5, 0.65)
    spall = step(fbm(r, 3, 60), 0.88, 0.93)
    d2, _, j = cells(r, 9000)
    stones = np.clip(1 - d2 / 0.005, 0, 1) ** 0.5 * (r.random(9000)[j] > 0.3)
    col = ramp(base * 0.45 + big * 0.35 + fine * 0.2, (.27, .262, .245), (.39, .382, .36), (.5, .49, .465))
    col = mix(col, ramp(r.random(9000)[j], (.3, .28, .25), (.5, .48, .44)), spall * stones * 0.7)
    col = mix(col, np.array((.08, .075, .065)), np.maximum(np.maximum(bubbles * 0.7, crack * 0.85), spall * (1 - stones) * 0.35))
    save("cast", col, 0.6 + base * 0.1 + fine * 0.07 - bubbles * 0.25 - crack * 0.35 - spall * (0.22 - stones * 0.12), 0.92, depth=2.6)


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
    col = mix(col, col @ np.array((.3, .59, .11))[:, None] * np.array((1.06, 1.0, .94)), 0.38)       # fifty years of soot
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
    """Painted boards for window frames, door leaves and posts; white so they can be tinted. Paint lets go along the grain."""
    grain, base = noise(r, 3, 400, 0.9, (1.4, 0.1)), fbm(r, 2, 60)
    flake = noise(r, 3, 260, 1.2, (2.2, 0.45))
    chips = step(flake * 0.75 + grain * 0.25 + (fbm(r, 1, 6) - 0.5) * 0.35, 0.8, 0.84)
    hair = step(noise(r, 6, 420, 0.7, (2.4, 0.06)), 0.86, 0.95) * 0.5            # fine cracks
    col = ramp(base * 0.7 + grain * 0.3, (.56, .55, .51), (.7, .69, .65), (.8, .79, .75))
    col = mix(col, ramp(grain, (.21, .17, .13), (.38, .33, .27)), np.maximum(chips, hair))
    save("trim", col, 0.5 + grain * 0.12 - chips * 0.14 - hair * 0.05, 0.7 + chips * 0.2, depth=1.8)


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
    """Floor / fence boards, 8 per tile, running along X. Greyed by the weather, brown where something kept it off."""
    rows = 8
    fy, row = (Y * rows) % 1, np.floor(Y * rows).astype(int) % rows
    seam = r.random(rows)[row]
    butt = np.abs((X - seam + 0.5) % 1 - 0.5)
    gap = np.maximum(1 - step(np.minimum(fy, 1 - fy), 0.012, 0.05), 1 - step(butt, 0.0015, 0.004))
    shift = (r.random(rows)[row] * N).astype(int)
    pick = lambda g: g[(Y * N).astype(int), ((X * N).astype(int) + shift) % N]
    grain, split = pick(noise(r, 2, 420, 0.75, (1.6, 0.06))), pick(step(noise(r, 3, 300, 0.9, (1.2, 0.03)), 0.86, 0.95))
    knots = np.clip(1 - cells(r, 30)[0] / 0.012, 0, 1)
    tone, grey = r.random(rows)[row], r.random(rows)[row] * 0.5 + fbm(r, 2, 40) * 0.6
    nails = np.clip(1 - np.hypot(((X - seam + 0.5) % 1 - 0.5) - 0.012, (np.abs(fy - 0.5) - 0.28) / rows) / 0.0032, 0, 1)
    col = ramp(grain * 0.7 + tone * 0.3, (.12, .08, .05), (.26, .18, .115), (.4, .295, .2))
    col = mix(col, ramp(grain * 0.8 + tone * 0.2, (.13, .125, .115), (.29, .28, .26), (.44, .425, .395)), np.clip(grey, 0, 0.85))
    col = mix(col, np.array((.035, .025, .018)), np.clip(gap + knots * 0.7 + split * 0.7 + nails, 0, 1) * 0.9)
    save("planks", col, 0.6 + grain * 0.24 + tone * 0.08 - gap * 0.6 - split * 0.25 - knots * 0.1, 0.84 + grey * 0.1, depth=3)


def corrugated(r):
    ridges = 12
    wave = 0.5 + 0.5 * np.cos(X * ridges * 2 * np.pi)
    base, fine = fbm(r, 2, 200), noise(r, 60, 420, 0.5)
    streak = noise(r, 2, 160, 1.1, (0.3, 4.0))
    ends = np.minimum(np.abs(Y - 0.06), np.abs(Y - 0.56))                       # it starts where sheets overlap and at the screws
    rust = step(streak * 0.5 + base * 0.38 + np.exp(-ends * 9) * 0.2 + (1 - wave) * 0.07, 0.62, 0.78)
    film = step(streak * 0.6 + base * 0.4, 0.35, 0.7)
    screws = np.zeros((N, N), np.float32)
    for sy in (0.06, 0.56):
        for k in range(0, ridges, 2):
            screws = np.maximum(screws, np.clip(1 - np.hypot((X - k / ridges + 0.5) % 1 - 0.5, Y - sy) / 0.006, 0, 1))
    lap = np.clip(1 - np.abs(Y - 0.53) / 0.004, 0, 1)
    col = ramp(base, (.36, .37, .37), (.5, .51, .5), (.6, .6, .585))
    col = mix(col, col * np.array((.86, .72, .58)), film * 0.75)
    col = mix(col, ramp(fine * 0.6 + base * 0.4, (.12, .06, .035), (.26, .13, .07), (.4, .22, .12)), rust * 0.92)
    col = mix(col, np.array((.08, .06, .05)), np.maximum(lap * 0.7, step(screws, 0, 0.5) * 0.6))
    save("corrugated", col, wave * 0.8 + base * 0.04 + rust * fine * 0.05 + step(screws, 0, 0.4) * 0.12, 0.5 + rust * 0.42 + film * 0.1, (1 - rust) * (1 - film * 0.5) * 0.6, depth=5.5, ao_strength=0.35)


def metal(r):
    """Painted steel; light, so parts can tint it. Rust is not in here: the shader puts it where it belongs."""
    base, fine = fbm(r, 2, 200), noise(r, 100, 400, 0.4)
    chalk = step(noise(r, 2, 60, 1.3, (1.4, 0.35)), 0.45, 0.95)
    scratch = step(noise(r, 3, 420, 0.5, (0.1, 2.5)), 0.9, 0.98)
    dents = blur(step(fbm(r, 3, 14), 0.7, 1.0), 6)
    chips = step(fbm(r, 8, 400), 0.9, 0.94)
    col = ramp(base * 0.7 + chalk * 0.3, (.5, .5, .485), (.62, .62, .6), (.7, .7, .68))
    col = mix(col, ramp(fine, (.24, .21, .18), (.42, .39, .35)), np.maximum(chips * 0.8, scratch * 0.3))
    save("metal", col, 0.6 + fine * 0.04 - chips * 0.12 - dents * 0.35, 0.5 + chalk * 0.18 + chips * 0.25, 0.2, depth=1.8)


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


def _bleed(im, name):
    """Runs the colour out under the transparent part, so that far pictures get no dark rim, and saves it."""
    a = np.asarray(im).astype(np.float32)
    alpha = a[..., 3:] / 255
    col, w = a[..., :3] * alpha, alpha.copy()
    for sig in (2, 6, 18, 60):
        c, k = nd.gaussian_filter(a[..., :3] * alpha, (sig, sig, 0)), nd.gaussian_filter(alpha, (sig, sig, 0))
        fill = (w < 0.5) & (k > 1e-3)
        col, w = np.where(fill, c / np.maximum(k, 1e-3), col), np.where(fill, 1, w)
    Image.fromarray(np.concatenate([np.clip(col, 0, 255), a[..., 3:]], -1).astype(np.uint8), "RGBA").save(OUT / (name + ".png"))


def weeds(r):
    """4 x 2 cells: four things that come up through pavement, and four pieces of ivy."""
    s = 512                                                     # drawn at twice the size
    sheet = Image.new("RGBA", (s * 4, s * 2), (60, 66, 34, 0))
    shade = lambda c, g: tuple(int(min(v * g, 255)) for v in c) + (255,)

    def stalk(d, x, h, lean, width, colour, base):
        pts = [(x + lean * t ** 1.8, base - h * t) for t in np.linspace(0, 1, 12)]
        for i in range(11):
            d.line([pts[i], pts[i + 1]], fill=shade(colour, 0.55 + 0.6 * i / 11), width=max(2, int(width * (1 - i / 11.5))))
        return pts

    def leaf(d, x, y, a, l, w, colour, notch=0):
        side = [(t, np.sin(np.pi * t ** 0.8) * w * (1 - notch * (k % 2))) for k, t in enumerate(np.linspace(0, 1, 11))]
        put = lambda t, q: (x + np.cos(a) * l * t - np.sin(a) * q, y + np.sin(a) * l * t + np.cos(a) * q)
        d.polygon([put(t, q) for t, q in side] + [put(t, -q) for t, q in side[::-1]], fill=colour)
        d.line([put(0, 0), put(0.92, 0)], fill=tuple(int(c * 0.7) for c in colour[:3]) + (255,), width=2)

    for cell in range(8):
        im = Image.new("RGBA", (s, s), (60, 66, 34, 0))
        d = ImageDraw.Draw(im)
        base, mid = s - 2, s / 2
        if cell == 0:                                           # couch grass, half of it dry
            for _ in range(95):
                x = mid + r.normal(0, 50)
                dry = r.random() < 0.55
                stalk(d, x, r.uniform(150, 440), (x - mid) * 1.5 + r.normal(0, 40), 9, (150, 128, 74) if dry else (92, 104, 46), base)
        elif cell == 1:                                         # dock: broad leaves, a brown spike
            for _ in range(5):
                pts = stalk(d, mid + r.normal(0, 26), r.uniform(320, 470), r.normal(0, 60), 9, (112, 74, 44), base)
                for x, y in pts[6:]:
                    for _ in range(16):
                        q, g = r.normal(0, 9), r.normal(0, 11)
                        d.ellipse([x + q - 6, y + g - 6, x + q + 6, y + g + 6], fill=shade((96, 62, 42), r.uniform(0.55, 1.1)))
            for i in range(17):
                a = -np.pi / 2 + r.uniform(-1.35, 1.35)
                leaf(d, mid + r.normal(0, 20), base - 4, a, r.uniform(150, 250), r.uniform(20, 32), shade((86, 104, 46) if r.random() < 0.75 else (112, 92, 52), r.uniform(0.6, 1.1)))
        elif cell == 2:                                         # ragweed: stems with cut leaves
            for _ in range(7):
                pts = stalk(d, mid + r.normal(0, 40), r.uniform(280, 480), r.normal(0, 70), 8, (104, 96, 52), base)
                for i, (x, y) in enumerate(pts[1:]):
                    for side in (-1, 1):
                        for q in range(3):
                            leaf(d, x, y, -np.pi / 2 + side * (0.75 + 0.35 * q) + r.normal(0, 0.15), r.uniform(45, 80) * (1.2 - i / 14), 8, shade((84, 100, 48), r.uniform(0.6, 1.2)), 0.5)
        elif cell == 3:                                         # dandelion and thistle, low
            for i in range(26):
                a = -np.pi / 2 + r.uniform(-1.5, 1.5)
                leaf(d, mid + r.normal(0, 14), base - 6, a, r.uniform(120, 215), 20, shade((78, 98, 42), r.uniform(0.6, 1.2)), 0.6)
            for _ in range(5):
                x, y = stalk(d, mid + r.normal(0, 14), r.uniform(210, 330), r.normal(0, 50), 5, (120, 104, 62), base)[-1]
                d.ellipse([x - 13, y - 13, x + 13, y + 13], fill=(172, 168, 152, 255))
        else:                                                   # ivy, thinner towards its edge
            for _ in range(5):
                x0 = r.uniform(120, s - 120)
                stalk(d, x0, r.uniform(380, 500), r.normal(0, 60), 7, (74, 56, 38), base)
            n = [230, 190, 150, 110][cell - 4]
            for i in range(n):
                x, y = mid + r.normal(0, 98), r.uniform(20, base - 10)
                if not 26 < x < s - 26:
                    continue
                size, g = r.uniform(19, 32), (0.45 + 0.7 * i / n) * r.uniform(0.8, 1.15)
                tone = shade((98, 58, 38) if r.random() < 0.08 else (62, 82, 38), g)
                a0 = r.uniform(0, 6.3)
                pts = []
                for q in range(10):                             # five lobes
                    rad = size * (1.0 if q % 2 == 0 else 0.5)
                    pts.append((np.clip(x + np.cos(a0 + q * np.pi / 5) * rad, 3, s - 3), np.clip(y + np.sin(a0 + q * np.pi / 5) * rad, 3, s - 3)))
                d.polygon(pts, fill=tone)
                d.line([pts[0], (x, y), pts[4]], fill=tuple(int(c * 1.25) for c in tone[:3]) + (255,), width=2)
        sheet.paste(im, (cell % 4 * s, cell // 4 * s))
    _bleed(sheet.resize((1024, 512), Image.LANCZOS), "weeds")


def marks(r):
    """4 x 2 cells of what lies on roads and runs down walls: colour with alpha."""
    s = 512
    yy, xx = np.mgrid[-1:1:s * 1j, -1:1:s * 1j].astype(np.float32)
    patch = lambda g: g[:s, :s]
    rim = np.clip((1 - np.maximum(np.abs(xx), np.abs(yy))) * 7, 0, 1)
    round_ = step(1 - np.hypot(xx, yy), 0.0, 0.5)
    fine, big = patch(noise(r, 60, 420, 0.4)), patch(fbm(r, 3, 60))
    sheet = np.zeros((s * 2, s * 4, 4), np.float32)

    def put(cell, col, a):
        j, i = divmod(cell, 4)
        sheet[j * s:(j + 1) * s, i * s:(i + 1) * s] = np.concatenate([np.broadcast_to(np.asarray(col, np.float32), (s, s, 3)), a[..., None]], -1)
    d1, d2, _ = cells(r, 420)                                   # 0 crazing: the road has let go in small plates
    net = patch(1 - step(d2 - d1, 0.0016, 0.0055))
    put(0, ramp(big, (.03, .03, .028), (.05, .048, .042), (.09, .08, .06)), np.maximum(net * 0.95, 0.16 * round_) * step(round_ + (big - 0.5) * 0.9, 0.25, 0.5))
    line = np.cumsum(r.normal(0, 1, s))                          # 1 one long crack with side arms, tar poured along part of it
    line = nd.gaussian_filter1d(line - np.linspace(line[0], line[-1], s), 1.2) * 0.006
    gap = np.abs(yy - line[None, :])
    arms = patch(cracks(r, 24, 0.0035, 0.14)) * (1 - step(gap, 0.1, 0.4))
    tar = (1 - step(gap, 0.035, 0.05)) * step(patch(fbm(r, 1, 5)), 0.5, 0.53)
    put(1, (.025, .025, .026), np.maximum(np.maximum(1 - step(gap, 0.006, 0.016), arms * 0.85), tar * 0.8) * rim)
    skid = 0                                                    # 2 two tyres that locked
    for c in (-0.55, 0.55):
        bend = c + 0.10 * xx ** 2
        skid = np.maximum(skid, (1 - step(np.abs(yy - bend), 0.10, 0.15)) * (0.6 + 0.4 * np.cos((yy - bend) * 130)))
    put(2, (.02, .02, .02), skid * step(fine * 0.6 + big * 0.4, 0.2, 0.7) * np.clip((1 - np.abs(xx)) * 2.2, 0, 1) * 0.8)
    im = Image.new("RGBA", (s, s), (56, 36, 18, 0))              # 3 leaves blown together
    d = ImageDraw.Draw(im)
    tones = [(92, 52, 22), (74, 42, 18), (112, 74, 32), (60, 38, 20), (98, 84, 44), (120, 60, 24)]
    for i in range(1500):
        x, y = s / 2 + r.normal(0, 105), s / 2 + r.normal(0, 92)
        if not (14 < x < s - 14 and 14 < y < s - 14):
            continue
        a, l, g = r.uniform(0, 6.3), r.uniform(9, 17), r.uniform(0.45, 1.15)
        c, n = np.array((np.cos(a), np.sin(a))), np.array((-np.sin(a), np.cos(a)))
        col = tuple(int(v * g) for v in tones[r.integers(6)]) + (255,)
        p = np.array((x, y))
        d.polygon([tuple(p + c * l * u + n * l * w) for u, w in ((-.9, 0), (-.3, .45), (.3, .4), (1, 0), (.3, -.4), (-.3, -.45))], fill=col)
        d.line([tuple(p - c * l), tuple(p + c * l)], fill=tuple(int(v * 0.6) for v in col[:3]) + (255,))
    leaves = np.asarray(im).astype(np.float32) / 255
    put(3, leaves[..., :3], leaves[..., 3])
    run = np.zeros((s, s), np.float32)                          # 4 what a wall gets from rain, from the top down
    for _ in range(46):
        c, w, l = r.normal(0, 0.42), r.uniform(0.01, 0.06), r.uniform(0.5, 1.95)
        run = np.maximum(run, np.exp(-((xx - c - 0.02 * (big - 0.5)) / w) ** 2) * np.clip(1 - (yy + 1) / l, 0, 1) ** 0.7 * r.uniform(0.35, 1))
    put(4, ramp(big, (.05, .045, .038), (.075, .065, .05), (.1, .085, .065)), run * (0.55 + 0.45 * fine) * np.clip((1 - np.abs(xx)) * 4, 0, 1) * 0.85)
    foot = step(big * 0.55 + fine * 0.2 + (yy + 1) * 0.42 - xx ** 4 * 0.6, 0.62, 1.02)      # 5 moss and splashed mud at a wall's foot
    put(5, ramp(fine * 0.5 + big * 0.5, (.05, .05, .028), (.095, .1, .045), (.15, .135, .08)), foot * np.clip((1 - np.abs(xx)) * 3, 0, 1) * 0.85)
    drip = np.zeros((s, s), np.float32)                         # 6 oil where a car stood
    for _ in range(26):
        x, y, q = r.normal(0, 0.3), r.normal(0, 0.24), r.uniform(0.02, 0.2) ** 1.2
        drip = np.maximum(drip, np.clip((1 - np.hypot(xx - x, yy - y) / q) * 3, 0, 1) * r.uniform(0.4, 1))
    put(6, (.022, .02, .018), nd.gaussian_filter(drip, 5) * (0.75 + 0.25 * fine) * 0.85)
    d1, _, i = cells(r, 9000)                                   # 7 a pothole: gravel and dirt in a ragged hole
    stones = patch(np.clip(1 - d1 / 0.006, 0, 1) ** 0.5 * (r.random(9000)[i] > 0.25))
    hole = step(round_ + (big - 0.5) * 1.1, 0.42, 0.5)
    edge = step(round_ + (big - 0.5) * 1.1, 0.34, 0.42) - hole
    col = mix(ramp(big, (.05, .042, .034), (.085, .072, .056), (.12, .1, .075)), ramp(patch(r.random(9000)[i]), (.1, .1, .095), (.2, .19, .175), (.32, .3, .27)), stones * 0.9)
    put(7, mix(col, np.array((.03, .03, .03)), edge), np.maximum(hole, edge * 0.9) * rim)
    sheet[..., :3] = np.clip(sheet[..., :3], 0, 1) ** (1 / 2.2) * np.array(1.0)
    leaves_at = sheet[:s, 3 * s:4 * s, :3]
    leaves_at[...] = leaves[..., :3]
    _bleed(Image.fromarray((np.clip(sheet, 0, 1) * 255).astype(np.uint8), "RGBA").resize((1024, 512), Image.LANCZOS), "marks")


def goods(r):
    """4 x 4 labels in pale ink; every shop tints them its own way. All names are made up or plain words."""
    from PIL import ImageFont
    s = 256
    font = lambda q: ImageFont.truetype("DejaVuSans-Bold.ttf", q)      # only its picture ends up in the game
    words = ["BEANS", "CORN", "PEAS", "SOUP", "OATS", "RICE", "FLOUR", "CRACKERS", "TABLETS", "GAUZE", "SALVE", "SOAP", "NAILS", "SCREWS", "PAINT", "GREASE"]
    small = ["IN WATER", "SWEET CUT", "GARDEN", "HEARTY", "ROLLED", "LONG GRAIN", "ALL PURPOSE", "SALTED", "24 COUNT", "STERILE", "FOR HANDS", "UNSCENTED", "3 INCH", "WOOD 40", "EXTERIOR", "NO. 2"]
    sheet = Image.new("RGB", (s * 4, s * 4))
    for i in range(16):
        im = Image.new("RGB", (s, s), (226, 220, 204))
        d = ImageDraw.Draw(im)
        dark, mid_ = (52, 48, 44), (150, 142, 128)
        kind = i % 4
        if kind == 0:
            d.rectangle([0, 0, s, 66], fill=mid_)
            d.rectangle([0, 72, s, 78], fill=dark)
            d.ellipse([98, 192, 158, 248], fill=mid_, outline=dark, width=4)
        elif kind == 1:
            d.rectangle([0, 84, s, 168], fill=dark)
            for q in range(0, s, 18):
                d.line([q, 178, q + 9, 250], fill=mid_, width=6)
        elif kind == 2:
            d.polygon([(0, 0), (s, 0), (s, 60), (0, 150)], fill=mid_)
            d.rectangle([24, 196, s - 24, 240], outline=dark, width=4)
        else:
            d.rectangle([12, 12, s - 12, s - 12], outline=dark, width=6)
            d.ellipse([70, 24, 186, 100], fill=mid_)
        f, w = 64, words[i]
        while font(f).getlength(w) > s - 36:
            f -= 2
        ink = (232, 226, 210) if kind == 1 else dark
        d.text((s / 2, 126), w, font=font(f), fill=ink, anchor="mm")
        d.text((s / 2, 176 if kind != 1 else 60), small[i], font=font(22), fill=dark, anchor="mm")
        for q in range(16):                                     # bar code
            d.rectangle([196 + q * 3, 226, 196 + q * 3 + r.integers(0, 2), 246], fill=dark)
        a = np.asarray(im).astype(np.float32) / 255
        dirt = noise(r, 2, 120, 1.2)[::4, ::4]
        scuff = step(noise(r, 8, 128, 0.9)[::4, ::4], 0.86, 0.95)
        yy, xx = np.mgrid[-1:1:s * 1j, -1:1:s * 1j]
        worn = step(np.maximum(np.abs(xx), np.abs(yy)) + (dirt - 0.5) * 0.12, 0.94, 1.0)
        a = mix(a * (0.72 + 0.34 * dirt[..., None]), np.array((.62, .57, .48)), np.clip(scuff + worn, 0, 1) * 0.6)
        sheet.paste(Image.fromarray((np.clip(a, 0, 1) * 255).astype(np.uint8)), (i % 4 * s, i // 4 * s))
    sheet.save(OUT / "goods.png")


ALL = [weeds, marks, goods, grass, dirt, asphalt, concrete, cast, brick, siding, trim, plaster, planks, corrugated, metal, shingles, tiles, bark, detail, leaf_cards, blood]


def run(f):
    f(np.random.default_rng(zlib.crc32(f.__name__.encode())))
    return f.__name__


if __name__ == "__main__":
    OUT.mkdir(parents=True, exist_ok=True)
    todo = [f for f in ALL if len(sys.argv) < 2 or f.__name__ in sys.argv[1:]]
    with Pool(4) as p:
        for name in p.imap_unordered(run, todo):
            print("baked", name)
