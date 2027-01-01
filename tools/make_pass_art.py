#!/usr/bin/env python3
"""The scene of PASS M and PASS G ("HEY!! IS THIS REALLY YOUR BEST?"), drawn from scratch: no
third-party file goes in. In Graphics/Pass:

  Back.jpg        1280x720: clouds of green light in the dark
  Light           a soft six-sided spot, drawn many times by the theme, in several colors
  Slash           the streak of light that cuts the words
  Line 1..4       the words, in the block letters of the titles, as metal with a green edge

The rhythm is in Modules/PIU/PassScene.lua.

Usage: python tools/make_pass_art.py [--out THEME_FOLDER]
"""
import argparse
import os

import numpy as np
from PIL import Image, ImageFilter

import make_gameplay_art as letters   # same folder: the block letters
from make_select_art import over, smoke

LINES = ["HEY!!", "IS THIS", "REALLY", "YOUR BEST?"]
CAP = 62 * 2      # letter height, twice the theme's pixels
METAL = [(0, (255, 255, 255)), (.34, (214, 226, 220)), (.50, (120, 140, 130)), (.56, (236, 246, 240)), (1, (150, 178, 160))]


def back(w=1280, h=720, seed=12):
    """Green everywhere, with lime and cyan lights added to it, so they never turn to mud."""
    rng = np.random.default_rng(seed)
    y, x = np.mgrid[0:h, 0:w].astype(float)
    u, v = (x - w / 2) / (w / 2), (y - h / 2) / (h / 2)
    img = np.zeros((h, w, 3)) + np.array([0, 74, 40.0])
    for color, power, low, octaves in (((0, 190, 84), .85, .34, (2, 3, 6)), ((0, 120, 190), .80, .46, (2, 4, 7)), ((120, 255, 30), .62, .56, (2, 4, 8)), ((210, 255, 210), .30, .62, (3, 6, 12))):
        cloud = np.clip((smoke(rng, w, h, octaves) - low) / (1 - low) * 1.9, 0, 1)
        cloud = cloud * cloud * (3 - 2 * cloud)
        img += np.array(color, float) * (cloud * power)[..., None]
    angle = np.arctan2(v * .62, u)
    rays = (.5 + .5 * np.sin(angle * 9 + 1.3)) * (.5 + .5 * np.sin(angle * 23 + .4))
    img += np.array([70, 255, 130.0]) * (.20 * rays * np.clip(np.hypot(u, v) * 1.1, 0, 1))[..., None]
    shade = 1 - .46 * np.exp(-((u / .62) ** 2 + (v / .50) ** 2))                    # calmer behind the words
    edge = np.clip(1.10 - u ** 2 * .62 - v ** 2 * .58, .06, 1)
    return Image.fromarray(np.clip(img * (shade * edge)[..., None], 0, 255).astype(np.uint8), "RGB").filter(ImageFilter.GaussianBlur(3))


def light(n=96):
    """Six-sided, a little brighter at its edge, as out-of-focus light."""
    y, x = np.mgrid[0:n, 0:n] - (n - 1) / 2
    d = np.maximum(np.abs(x) * .5 + np.abs(y) * 3 ** .5 / 2, np.abs(x)) / (n * .40)
    a = np.clip((1 - d) * 14, 0, 1) * (.46 + .5 * np.clip(d, 0, 1) ** 5)
    im = np.dstack([np.full((n, n, 3), 255.0), np.clip(a, 0, 1) * 255]).astype(np.uint8)
    return Image.fromarray(im, "RGBA").filter(ImageFilter.GaussianBlur(1.1))


def slash(w=1400, h=64):
    y, x = np.mgrid[0:h, 0:w].astype(float)
    u, v = np.abs(x / (w - 1) * 2 - 1), np.abs(y - (h - 1) / 2)
    thick = 1.2 + 7 * (1 - u) ** 1.5
    a = np.exp(-(v / thick) ** 2) + .5 * np.exp(-v / (thick * 2.2)) * (1 - u)
    core = np.clip(1.3 - v / thick, 0, 1)[..., None]
    rgb = np.array([150, 255, 90.0]) * (1 - core) + 255 * core
    return Image.fromarray(np.dstack([rgb, np.clip(a * (1 - u ** 6), 0, 1) * 255]).astype(np.uint8), "RGBA")


letters.GLYPHS.setdefault("?", (letters.W,) + tuple(letters.DIGITS["?"]))    # it is kept with the digits


def line(text):
    parts = [letters.style(*letters.word_mask(w, CAP // 2, gap=.14), CAP // 2, METAL, (255, 255, 255), (4, 54, 22), out_w=.075, edge_w=.03, drop=.06) for w in text.split(" ")]
    gap = int(CAP / 2 * letters.SS * .02)
    im = Image.new("RGBA", (sum(p.width for p in parts) + gap * (len(parts) - 1), parts[0].height), (0, 0, 0, 0))
    x = 0
    for p in parts:
        im.alpha_composite(p, (x, 0))
        x += p.width + gap
    k = 2 / letters.SS
    im = im.resize((int(im.width * k), int(im.height * k)), Image.LANCZOS)
    halo = im.getchannel("A").filter(ImageFilter.GaussianBlur(9)).point(lambda v: int(v * .62))
    out = Image.new("RGBA", im.size, (30, 255, 96, 0))
    out.putalpha(halo)
    out.alpha_composite(im)
    return out.crop(out.getbbox())


def main():
    here = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
    ap = argparse.ArgumentParser(description=__doc__.split("\n")[0])
    ap.add_argument("--out", default=here, help="theme folder")
    g = os.path.join(ap.parse_args().out, "Graphics", "Pass")
    os.makedirs(g, exist_ok=True)
    back().save(os.path.join(g, "Back.jpg"), quality=88)
    light().save(os.path.join(g, "Light.png"), optimize=True)
    slash().save(os.path.join(g, "Slash.png"), optimize=True)
    for i, text in enumerate(LINES, 1):
        im = line(text)
        im.save(os.path.join(g, "Line %d (doubleres).png" % i), optimize=True)
        print(text, im.size)
    print(sum(os.path.getsize(os.path.join(g, f)) for f in os.listdir(g)) // 1024, "KB")


if __name__ == "__main__":
    main()
