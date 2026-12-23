"""Composes the app icon: the portrait from tools/make_app_icon.gd in front of a burning sky.
Usage: python3 tools/art/app_icon.py <portrait.png> <icon.png> <icon.ico>"""
import sys

import numpy as np
from PIL import Image, ImageDraw, ImageEnhance, ImageFilter

N = 1024


def background():
    y, x = np.mgrid[0:N, 0:N] / N
    glow = np.exp(-(((x - 0.5) / 0.42) ** 2 + ((y - 0.5) / 0.42) ** 2) * 1.3)[..., None]
    rng = np.random.default_rng(7)
    smoke = Image.fromarray((rng.random((9, 9)) * 255).astype("uint8")).resize((N, N), Image.BICUBIC)
    smoke = (np.asarray(smoke) / 255.0)[..., None] * 0.5 + 0.6
    col = np.array([0.045, 0.02, 0.022]) + glow * smoke * np.array([0.86, 0.13, 0.03])
    return Image.fromarray((np.clip(col, 0, 1) * 255).astype("uint8")).convert("RGBA")


def compose(portrait, size):
    """Small sizes get a tighter crop and more contrast, or the face turns to mud."""
    small = size <= 48
    face = portrait
    if small:
        face = face.crop((100, 40, 930, 870)).resize((N, N), Image.LANCZOS)
    rgb = ImageEnhance.Contrast(face.convert("RGB")).enhance(1.25 if small else 1.2)
    rgb = ImageEnhance.Brightness(rgb).enhance(0.95 if small else 1.05)
    alpha = face.getchannel("A")
    img = background()
    dark = Image.new("RGBA", (N, N), (6, 3, 4, 255))      # a dark line around the head
    img.paste(dark, (0, 0), alpha.filter(ImageFilter.GaussianBlur(14)).point(lambda v: min(255, int(v * 1.6))))
    img.paste(rgb, (0, 0), alpha)
    if not small:                                         # darker towards the corners
        y, x = np.mgrid[0:N, 0:N] / N - 0.5
        shade = np.clip(1.25 - (x ** 2 + y ** 2) * 1.6, 0, 1)[..., None]
        a = np.asarray(img).astype(float)
        a[..., :3] *= shade
        img = Image.fromarray(a.astype("uint8"))
    mask = Image.new("L", (N, N), 0)
    ImageDraw.Draw(mask).rounded_rectangle((0, 0, N - 1, N - 1), 150, fill=255)
    ImageDraw.Draw(img).rounded_rectangle((8, 8, N - 9, N - 9), 144, outline=(245, 171, 69, 255), width=0 if small else 14)
    img.putalpha(mask)
    img = img.resize((size, size), Image.LANCZOS)
    return img.filter(ImageFilter.UnsharpMask(0.6, 60, 0)) if small else img


def main():
    portrait = Image.open(sys.argv[1]).convert("RGBA")
    compose(portrait, 256).save(sys.argv[2])
    images = [compose(portrait, s) for s in (256, 128, 64, 48, 32, 16)]
    images[0].save(sys.argv[3], append_images=images[1:], sizes=[i.size for i in images])


main()
