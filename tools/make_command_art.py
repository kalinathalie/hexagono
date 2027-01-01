#!/usr/bin/env python3
"""The command window of the song select in the style of Phoenix 2, drawn from scratch: no
third-party file goes in. All in Graphics/Command, twice the theme's pixels:

  Panel           the black window with its green light; 263 x 307 lit, 18 more around
  Panel flash     the light that fills it when it opens and when a category is entered
  Row, Text       the green boxes of the options (232 x 52) and of the explanation (232 x 61)
  Row flash, Text flash   the same boxes lit up, for a moment, when something changes
  Badge, Badge on         the black badge of an option (56 x 44), the second with a green edge
  Bracket         the yellow mark to the left of the cursor (the right one is its mirror)
  Labels 1x8      the names of the categories, in the order of Modules/XSCW.Categories.lua

Sizes, places and colors were measured on a Phoenix 2 video at 1920x1080
(Modules/XSCW.Layout.lua has the places).

Usage: python tools/make_command_art.py [--out THEME_FOLDER]
"""
import argparse
import os

import numpy as np
from PIL import Image, ImageChops, ImageDraw, ImageFilter

import make_gameplay_art as letters   # same folder: the block letters
from make_select_art import over, smoke

K = 2                                 # pixels per theme pixel


def box_distance(w, h, x0, y0, x1, y1, r=0.0):
    """Signed distance of each pixel to a rounded box, positive inside."""
    y, x = np.mgrid[0:h, 0:w] + .5
    qx, qy = np.abs(x - (x0 + x1) / 2) - (x1 - x0) / 2 + r, np.abs(y - (y0 + y1) / 2) - (y1 - y0) / 2 + r
    return r - np.hypot(np.maximum(qx, 0), np.maximum(qy, 0)) - np.minimum(np.maximum(qx, qy), 0)


def step(v):
    return np.clip(v + .5, 0, 1)


def image(rgb, alpha):
    return Image.fromarray(np.dstack([np.clip(rgb, 0, 255), np.clip(alpha, 0, 1) * 255]).astype(np.uint8), "RGBA")


def panel(w=263, h=307, m=18):
    """Black inside, a bright line at the edge and a light that falls off in uneven waves."""
    W, H = (w + 2 * m) * K, (h + 2 * m) * K
    d = box_distance(W, H, m * K, m * K, W - m * K, H - m * K, 3)
    px = d / K * 1.5                                                   # the video's pixels
    cloud = smoke(np.random.default_rng(5), W, H, (5, 9, 16))
    reach = .84 + .42 * np.clip((cloud - .3) * 1.8, 0, 1)
    g = 232 * np.exp(-np.maximum(px - 3, 0) / (9 * reach)) + 92 * np.exp(-np.maximum(px, 0) / (34 * reach))
    rgb = np.dstack([g * .03 + np.exp(-((px - 2) / 1.6) ** 2) * 62, g, g * .05 + np.exp(-((px - 2) / 1.6) ** 2) * 66])
    out = -px                                                          # outside: a black edge, a thin line, a faint glow
    rgb = np.where((out > 0)[..., None], 0, rgb)
    line = np.exp(-((out - 4.6) / .9) ** 2)
    rgb = over(rgb, np.array([36, 176, 62.0]), line * .9)
    alpha = np.where(out <= 4, 1, np.maximum(line * .8, np.exp(-np.maximum(out - 4, 0) / 5) * .55))
    rgb = np.where((out > 6)[..., None], np.array([0, 70, 14.0]), rgb)
    return image(rgb, alpha)


def panel_flash(w=263, h=307):
    W, H = w * K, h * K
    d = box_distance(W, H, 0, 0, W, H, 3) / K
    y = np.mgrid[0:H, 0:W][0] / H
    a = np.exp(-np.maximum(d, 0) / 34) * (.55 + .45 * np.sin(np.pi * y)) + .10
    return image(np.zeros((H, W, 3)) + np.array([48, 255, 140.0]), a * step(d * K))


def mesh(W, H):
    """The fine grid that shows when a box lights up."""
    y, x = np.mgrid[0:H, 0:W]
    return ((x % 4 < 2) ^ (y % 4 < 2)).astype(float)


def box(w, h, fill, edge, lit=False):
    """fill: colors (center, sides, top and bottom); a line around and the grid when lit."""
    W, H = w * K, h * K
    d = box_distance(W, H, 0, 0, W, H, 4)
    y, x = np.mgrid[0:H, 0:W].astype(float)
    u, v = np.abs(x / (W - 1) * 2 - 1), np.abs(y / (H - 1) * 2 - 1)
    c, s, t = (np.array(f, float) for f in fill)
    rgb = over(over(np.zeros((H, W, 3)) + c, s, u ** 2.2), t, v ** 3.2)
    if lit:
        rgb = rgb * (.84 + .28 * mesh(W, H))[..., None]
    rgb = over(rgb, np.array(edge, float), step(2.6 - d) * step(d))
    return image(rgb, step(d))


def badge(edge=None, w=56, h=44):
    W, H = w * K, h * K
    d = box_distance(W, H, 1, 1, W - 1, H - 1, 26)
    rgb = np.zeros((H, W, 3)) + np.array([3, 6, 4.0])
    if edge:
        rgb = over(rgb, np.array(edge, float), step(2.8 - d))
    return image(rgb, step(d))


def bracket(w=13, h=38, ss=8):
    """A thin arrow head, thick at the tip and fading to its ends."""
    W, H = w * K * ss, h * K * ss
    m = Image.new("L", (W, H), 0)
    ImageDraw.Draw(m).polygon([(W * .88, H * .02), (W * .06, H * .5), (W * .88, H * .98), (W * .42, H * .5)], fill=255)
    m = m.resize((w * K, h * K), Image.LANCZOS)
    im = letters.gradient(m.size, [(0, (214, 170, 20)), (.5, (255, 246, 70)), (1, (214, 170, 20))], 0, m.size[1]).convert("RGBA")
    glow = Image.new("RGBA", m.size, (60, 50, 0, 0))
    glow.putalpha(m.filter(ImageFilter.GaussianBlur(1.6)))
    im.putalpha(m)
    glow.alpha_composite(im)
    return glow


WHITE = ((255, 255, 255), (255, 255, 255), (232, 226, 232))
LABELS = [   # lines: (word, width, height) in theme pixels; color of the edge; face from top to bottom
    ([("SPEED", 86, 31)], (236, 26, 66), WHITE),
    ([("AUTO", 54, 15), ("VELOCITY", 93, 16)], (228, 16, 132), WHITE),
    ([("DISPLAY", 96, 31)], (238, 122, 16), ((255, 255, 255), (255, 252, 226), (255, 226, 150))),
    ([("NOTE", 44, 29), ("SKIN", 44, 29)], (176, 160, 40), ((255, 255, 250), (252, 252, 226), (232, 226, 170))),
    ([("JUDGE", 84, 31)], (38, 74, 236), ((255, 255, 255), (238, 244, 255), (196, 214, 255))),
    ([("JUDGE", 72, 15), ("TIMING", 84, 16)], (206, 24, 172), WHITE),
    ([("ETC.", 74, 31)], (96, 104, 176), ((255, 255, 255), (244, 246, 255), (206, 212, 240))),
    ([("RESET", 84, 31)], (150, 22, 14), ((255, 250, 120), (255, 232, 40), (236, 190, 10))),
]
CELL = (104, 40)


def label(lines, edge, face, ss=3):
    """A category's name: block letters pressed to the width of the box, with a colored edge."""
    q = K * ss
    W, H = CELL[0] * q, CELL[1] * q
    m = Image.new("L", (W, H), 0)
    side = len(lines) == 2 and lines[0][2] > 20                        # two words in one line
    total = sum(h for _, _, h in lines) + 2 * (len(lines) - 1)
    x, y = -(sum(w for _, w, _ in lines) + 7) / 2, -total / 2
    for word, w, h in lines:
        t, _ = letters.word_mask(word, 40, gap=.10, slant=.14)
        t = t.crop(t.getbbox()).resize((w * q, h * q), Image.LANCZOS)
        cx, cy = (x + w / 2, 0) if side else (0, y + h / 2)
        m.paste(255, (int(W / 2 + cx * q - w * q / 2), int(H / 2 + cy * q - h * q / 2)), t)
        x, y = x + w + 7, y + h + 2
    m = m.filter(ImageFilter.MaxFilter(3))                             # pressing thins the upright strokes
    dark = letters.grow(m, q * .8)
    soft = dark.filter(ImageFilter.GaussianBlur(q * .5))
    out = Image.new("RGBA", (W, H), edge + (0,))
    out.putalpha(ImageChops.lighter(dark, soft.point(lambda v: int(v * .8))))
    f = letters.gradient((W, H), [(0, face[0]), (.55, face[1]), (1, face[2])], H * .14, H * .86).convert("RGBA")
    out.paste(f, (0, 0), m)
    return out.resize((CELL[0] * K, CELL[1] * K), Image.LANCZOS)


def labels():
    sheet = Image.new("RGBA", (CELL[0] * K, CELL[1] * K * len(LABELS)), (0, 0, 0, 0))
    for i, l in enumerate(LABELS):
        sheet.paste(label(*l), (0, i * CELL[1] * K))
    return sheet


def main():
    here = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
    ap = argparse.ArgumentParser(description=__doc__.split("\n")[0])
    ap.add_argument("--out", default=here, help="theme folder")
    a = ap.parse_args()
    g = os.path.join(a.out, "Graphics", "Command")
    os.makedirs(g, exist_ok=True)
    row, text = ((0, 70, 0), (0, 98, 4), (4, 104, 6)), ((0, 16, 0), (0, 40, 6), (2, 66, 18))
    for name, im in (("Panel", panel()), ("Panel flash", panel_flash()),
                     ("Row", box(232, 52, row, (38, 190, 44))), ("Text", box(232, 61, text, (28, 172, 38))),
                     ("Row flash", box(232, 52, ((16, 128, 66), (22, 158, 84), (34, 190, 104)), (84, 255, 150), True)),
                     ("Text flash", box(232, 61, ((10, 92, 46), (18, 130, 66), (34, 214, 108)), (84, 255, 150), True)),
                     ("Badge", badge()), ("Badge on", badge((74, 168, 62))), ("Bracket", bracket()),
                     ("Labels 1x%d" % len(LABELS), labels())):
        p = os.path.join(g, name + " (doubleres).png")
        im.save(p, optimize=True)
        print("%-14s %s %d KB" % (name, im.size, os.path.getsize(p) // 1024))


if __name__ == "__main__":
    main()
