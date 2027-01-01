#!/usr/bin/env python3
"""The song select's stage in the style of Phoenix 2, drawn from scratch: no third-party file goes in.

  Graphics/Select/Stage.png           1280x380, from y 340 down: the blue mosaic under the song's
                                      title, the curved wall of the wheel between two lines of green
                                      light, and the dark floor under the difficulty balls
  Graphics/Select/Dome.png            1280x112: the dark dome behind the top bar, with its green line
  Graphics/Select/Balls 7x1.png       the difficulty balls: single, double, single and double
                                      performance, empty, half-double, co-op (the order of the art it
                                      replaces, "fullbar balls 7x1")
  Fonts/Ball digits 12x1 (doubleres).png, Ball digits.ini   the levels inside the balls

Positions were measured on a Phoenix 2 capture at 1280x720, the theme's own size.

Usage: python tools/make_select_art.py [--out THEME_FOLDER]
"""
import argparse
import os

import numpy as np
from PIL import Image

import make_gameplay_art as letters   # same folder: the block digits of the combo

W, TOP, H = 1280, 340, 380
GREEN, CORE = np.array([38, 255, 30.0]), np.array([214, 255, 150.0])


def u(x):
    """0 at the center of the screen, 1 at its sides."""
    return np.abs(x - W / 2) / (W / 2)


def wall_top(x):
    return 424 - 52 * u(x) ** 1.6


def wall_bottom(x):
    return 590 + 20 * u(x) ** 1.6


def dome(x):
    return 84 - 0.00043 * (x - W / 2) ** 2


def light(dist, power):
    """Color and strength of a line of light at a distance in pixels: a thin core in a wide glow."""
    core = np.exp(-(dist / 1.7) ** 2)
    near = np.exp(-(np.abs(dist) / 7.0) ** 1.2)
    far = np.exp(-np.abs(dist) / 24.0)
    strength = np.clip(core + near * .75 + far * .38 * power, 0, 1)
    mix = np.clip(core * 1.1, 0, 1)[..., None]
    return CORE * mix + GREEN * (1 - mix), strength


def over(img, color, alpha):
    a = np.clip(alpha, 0, 1)[..., None]
    return img * (1 - a) + color * a


def stage(seed=26):
    rng = np.random.default_rng(seed)
    y, x = np.mgrid[TOP:TOP + H, 0:W].astype(np.float64)
    img = np.zeros((H, W, 3)) + np.array([7, 9, 11.0])

    # floor: rows of small hexagons of light in perspective, with colored reflections
    depth = np.clip((y - 560) / 160, 0, 1)
    scale = 10 + 46 * depth
    row = np.floor(np.log1p(np.maximum(y - 556, 0)) * 9)
    shift = np.where(row % 2 == 0, .5, 0)
    cell = (x - W / 2) / scale + shift
    dot = np.exp(-((cell - np.round(cell)) / .20) ** 2)
    across = np.log1p(np.maximum(y - 556, 0)) * 9
    dot *= np.exp(-((across - row - .5) / .27) ** 2)
    noise = rng.random((64, 200))[np.clip(row, 0, 63).astype(int), np.clip(np.round(cell) + 100, 0, 199).astype(int)]
    img = over(img, np.array([120, 130, 140.0]), dot * (.10 + .30 * noise) * np.clip((y - 590) / 30, 0, 1))
    for cx, cy, rx, ry, c, a in ((250, 640, 330, 60, (150, 20, 24), .30), (1040, 650, 320, 60, (120, 20, 90), .26),
                                 (640, 690, 380, 50, (30, 60, 120), .22)):
        img = over(img, np.array(c, float), a * np.exp(-(((x - cx) / rx) ** 2 + ((y - cy) / ry) ** 2)))

    # mosaic behind the title: blocks of blue, fading down into the wall
    bw, bh = 43, 37
    tone = rng.random((16, W // bw + 2))
    t = tone[((y - TOP) // bh).astype(int), (x // bw).astype(int)]
    t = .55 * t + .45 * rng.random((32, W // 21 + 2))[((y - TOP) // 18).astype(int), (x // 21).astype(int)]
    blue = np.stack([12 + 34 * t, 34 + 66 * t, 58 + 84 * t], axis=-1)
    fade = np.clip((wall_top(x) - y) / 20 + .35, 0, 1) * np.clip((y - 346) / 6, 0, 1)
    img = over(img, blue, .92 * fade * (1 - .25 * np.exp(-((x - W / 2) / 300) ** 2)))

    # the wall: dark green, lit from both lines
    inside = np.clip(y - wall_top(x) + 1, 0, 1) * np.clip(wall_bottom(x) - y + 1, 0, 1)
    img = over(img, np.array([6, 22, 10.0]), .94 * inside)
    for line, up in ((wall_top, 1), (wall_bottom, -1)):
        d = y - line(x)
        color, s = light(d / (1 + .8 * u(x) ** 2), .55 + .55 * u(x))      # the lines grow toward the sides
        img = over(img, color, s * (.62 + .38 * u(x)))
    # streaks of light along the wall, near the sides
    for off, a in ((16, .30), (30, .18), (-14, .22)):
        img = over(img, GREEN, a * u(x) ** 2 * np.exp(-((y - wall_top(x) - off) / 2.2) ** 2))
        img = over(img, GREEN, a * u(x) ** 2 * np.exp(-((y - wall_bottom(x) + off) / 2.2) ** 2))
    return Image.fromarray(np.clip(img, 0, 255).astype(np.uint8), "RGB")


def dome_image(h=112):
    y, x = np.mgrid[0:h, 0:W].astype(np.float64)
    d = y - dome(x)
    inside = np.clip(-d + .5, 0, 1)
    color = np.zeros((h, W, 3)) + np.array([5, 14, 9.0])
    grid = np.maximum(np.exp(-((x % 22 - 11) / 1.1) ** 2), np.exp(-((y % 14 - 7) / 1.1) ** 2))
    color = over(color, np.array([26, 92, 46.0]), .34 * grid * np.clip(y / 60, 0, 1))
    alpha = .93 * inside
    c, s = light(d, .9)
    s = s * np.clip((np.abs(x - W / 2) + 40) / 120, .55, 1)
    out_a = s + alpha * (1 - s)
    rgb = (c * s[..., None] + color * (alpha * (1 - s))[..., None]) / np.maximum(out_a, 1e-6)[..., None]
    return Image.fromarray(np.dstack([np.clip(rgb, 0, 255), np.clip(out_a * 255, 0, 255)]).astype(np.uint8), "RGBA")


# the seven balls: (dark, middle, bright), in the sheet's order
BALLS = [
    ((88, 4, 8), (196, 20, 22), (255, 96, 74)),        # single
    ((6, 66, 14), (22, 158, 40), (110, 244, 110)),     # double
    ((66, 8, 92), (156, 36, 206), (234, 130, 255)),    # single performance
    ((8, 34, 104), (28, 92, 214), (116, 184, 255)),    # double performance
    ((16, 17, 19), (46, 48, 52), (122, 126, 132)),     # empty
    ((4, 74, 90), (18, 158, 186), (120, 238, 255)),    # half-double
    ((108, 72, 0), (214, 158, 12), (255, 230, 110)),   # co-op
]


def ball(colors, size=76, r=33.0, ss=3):
    n = size * ss
    y, x = (np.mgrid[0:n, 0:n] + .5) / ss - size / 2
    d = np.hypot(x, y) / r
    dark, mid, bright = (np.array(c, float) for c in colors)
    # a glass sphere: lit from above, darker rim, a soft reflection in the upper half
    shade = np.clip(.62 - .55 * y / r * .8 - .35 * d ** 2, 0, 1)[..., None]
    img = dark * (1 - shade) + mid * shade
    glow = np.exp(-(((x) / (r * .62)) ** 2 + ((y + r * .46) / (r * .30)) ** 2))[..., None]
    img = img * (1 - .55 * glow) + bright * .55 * glow
    low = np.exp(-(((x) / (r * .55)) ** 2 + ((y - r * .66) / (r * .22)) ** 2))[..., None]
    img = img * (1 - .30 * low) + bright * .30 * low
    ring = np.exp(-((d - .93) / .035) ** 2)[..., None]
    img = img * (1 - .8 * ring) + bright * .8 * ring
    edge = np.clip((1.04 - d) * r, 0, 1)
    out = np.clip((d - .97) * r, 0, 1)[..., None]
    img = img * (1 - .75 * out)
    a = np.dstack([np.clip(img, 0, 255), edge * 255]).astype(np.uint8)
    return Image.fromarray(a, "RGBA").resize((size, size), Image.LANCZOS)


def ball_sheet():
    cells = [ball(c) for c in BALLS]
    w, h = cells[0].size
    sheet = Image.new("RGBA", (w * len(cells), h), (0, 0, 0, 0))
    for i, c in enumerate(cells):
        sheet.alpha_composite(c, (i * w, 0))
    return sheet


CHARS = "0123456789x?"
DIGITS_INI = """[common]
Baseline=27
Top=5
LineSpacing=32
DrawExtraPixelsLeft=3
DrawExtraPixelsRight=3
AdvanceExtraPixels=0

[main]
Line 0=%s

%s
"""


def ball_digits(cap=44, cell=(56, 64)):
    """White block digits with a dark edge, 22 theme pixels tall."""
    sheet = Image.new("RGBA", (cell[0] * len(CHARS), cell[1]), (0, 0, 0, 0))
    white = [(0, (255, 255, 255)), (1, (236, 238, 242))]
    for i, c in enumerate(CHARS):
        fill, cut = letters.DIGITS[c]
        m, pad = letters.glyph_mask(fill, cut, cap, letters.W, .025)
        im = letters.shrink(letters.style(m, pad, cap, white, (255, 255, 255), (12, 12, 14), out_w=.07, drop=.05))
        sheet.alpha_composite(im, (i * cell[0] + (cell[0] - im.width) // 2, (cell[1] - im.height) // 2))
    return sheet


def main():
    here = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
    ap = argparse.ArgumentParser(description=__doc__.split("\n")[0])
    ap.add_argument("--out", default=here, help="theme folder")
    a = ap.parse_args()
    g = os.path.join(a.out, "Graphics", "Select")
    os.makedirs(g, exist_ok=True)
    for name, im in (("Stage", stage()), ("Dome", dome_image()), ("Balls 7x1", ball_sheet())):
        im.save(os.path.join(g, name + ".png"), optimize=True)
        print("%-12s %s %d KB" % (name, im.size, os.path.getsize(os.path.join(g, name + ".png")) // 1024))
    fonts = os.path.join(a.out, "Fonts")
    os.makedirs(fonts, exist_ok=True)
    ball_digits().save(os.path.join(fonts, "Ball digits 12x1 (doubleres).png"), optimize=True)
    with open(os.path.join(fonts, "Ball digits.ini"), "w", newline="\n") as h:
        h.write(DIGITS_INI % (CHARS, "\n".join("%d=%d" % (i, 23) for i in range(len(CHARS)))))


if __name__ == "__main__":
    main()
