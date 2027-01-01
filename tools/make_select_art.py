#!/usr/bin/env python3
"""The song select's stage in the style of Phoenix 2, drawn from scratch: no third-party file goes in.

  Graphics/Select/Stage.png           1280x380, from y 340 down: the blue mosaic under the song's
                                      title, the curved wall of the wheel between two lines of green
                                      light, and the dark floor under the difficulty balls
  Graphics/Select/Dome.png            1280x112: the dark dome behind the top bar, with its green line
  Graphics/Select/Balls 7x1 (doubleres).png   the difficulty balls: single, double, single and double
                                      performance, empty, half-double, co-op (the order of the art it
                                      replaces, "fullbar balls 7x1")
  Fonts/Ball digits 12x1 (doubleres).png, Ball digits.ini   the levels inside the balls;
                                      Big level: the one of the large ball (the
                                      engine joins fonts whose names start alike)
  Fonts/Block 16x5 (doubleres).png, Block.ini   block capitals, as the arcade's titles
  Graphics/Background/Menu.jpg        1280x720: the dark green hall behind the other menus
  Graphics/UI/Profile card (doubleres).png   the frame of the profile list
  Graphics/UI/ModIcon (doubleres).png        the black badge with a green edge (AV, BGA, noteskin)
  Graphics/UI/Step artist (doubleres).png, Step artist label (doubleres).png   the plate of the
                                      song transition
  Graphics/Common splash.png          the window OutFox shows while it loads
  Graphics/CornerArrows/<corner> <word> (doubleres).png   the arrows at the corners: red BACK at the
                                      top, grey while the groups are open, blue SHIFT at the bottom

Positions were measured on a Phoenix 2 capture at 1280x720, the theme's own size.

Usage: python tools/make_select_art.py [--out THEME_FOLDER]
"""
import argparse
import os

import numpy as np
from PIL import Image, ImageDraw, ImageFilter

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


def dome_image(h=112, seed=5):
    rng = np.random.default_rng(seed)
    y, x = np.mgrid[0:h, 0:W].astype(np.float64)
    d = y - dome(x)
    inside = np.clip(-d + .5, 0, 1)
    color = np.zeros((h, W, 3)) + np.array([5, 14, 9.0])
    grid = np.maximum(np.exp(-((x % 22 - 11) / 1.1) ** 2), np.exp(-((y % 14 - 7) / 1.1) ** 2))
    color = over(color, np.array([26, 92, 46.0]), .34 * grid * np.clip(y / 60, 0, 1))
    alpha = .93 * inside
    c, s = light(d, .9)
    s = s * np.clip((np.abs(x - W / 2) + 40) / 120, .55, 1)
    # a band of light over the middle of the line, mint inside, ragged with flames at its edges
    thick = 7.5 * np.exp(-((x - W / 2) / 235) ** 4) + .01
    jag = np.zeros((2, W))
    for step, power in ((34, 2.0), (13, 1.6), (5, 1.1)):
        for side in (0, 1):
            knots = rng.random(W // step + 3) ** 2
            jag[side] += power * np.interp(np.arange(W) / step, np.arange(len(knots)), knots)
    reach = np.where(d < 0, thick + jag[0] * thick / 7.5, thick + jag[1] * thick / 7.5)
    band = np.clip((reach - np.abs(d)) / 2.2, 0, 1)
    halo = np.exp(-np.maximum(np.abs(d) - reach, 0) / 9) * thick / 7.5 * .55
    mint = np.clip(1 - np.abs(d) / np.maximum(thick, .5), 0, 1)[..., None] ** .7
    glow = np.array([40, 236, 44.0]) * (1 - mint) + np.array([96, 255, 138.0]) * mint
    b = np.clip(np.maximum(band, halo), 0, 1) * np.clip(thick / 4, 0, 1)
    c = c * (1 - b[..., None]) + glow * b[..., None]
    s = np.maximum(s, b)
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


# the same balls as plain discs: the color of the rim and of the face
DISCS = [
    ((255, 58, 40), (206, 18, 20)),        # single
    ((70, 255, 76), (20, 148, 38)),        # double
    ((240, 110, 255), (150, 32, 200)),     # single performance
    ((88, 172, 255), (26, 84, 206)),       # double performance
    None,                                  # empty: the dark glass
    ((90, 240, 255), (14, 146, 176)),      # half-double
    ((255, 236, 70), (214, 150, 10)),      # co-op
]


def disc_ball(colors, size=76, r=33.0, k=2, ss=2):
    """A plain disc inside the metal rim of the large ball, seen from the front."""
    n = size * k * ss
    y, x = (np.mgrid[0:n, 0:n] + .5) / (k * ss) - size / 2
    d, a = np.hypot(x, y) / r, np.arctan2(y, x)
    rim, face = (np.array(c, float) for c in colors)
    img = np.zeros((n, n, 3)) + face * np.clip(1.06 - .16 * y / r, 0, 1.25)[..., None]
    line = lambda at, w: np.exp(-((d - at) / w) ** 2)
    img = over(img, rim * .28, np.clip((d - .86) * 40, 0, 1))             # the metal of the rim
    light = .72 + .28 * np.cos(a + 2.2)                                   # lit from the upper left
    img = over(img, rim, np.clip(line(.945, .040) * light * 1.2, 0, 1))
    img = over(img, np.array([255, 255, 255.0]), line(.955, .016) * np.clip(np.cos(a + 2.2), 0, 1) ** 6 * .8)
    edge = np.clip((1.005 - d) * r * k, 0, 1)
    px = np.dstack([np.clip(img, 0, 255), edge * 255]).astype(np.uint8)
    return Image.fromarray(px, "RGBA").resize((size * k, size * k), Image.LANCZOS)


def ball_sheet():
    cells = [disc_ball(c) if c else ball(BALLS[i], 152, 66.0) for i, c in enumerate(DISCS)]
    w, h = cells[0].size
    sheet = Image.new("RGBA", (w * len(cells), h), (0, 0, 0, 0))
    for i, c in enumerate(cells):
        sheet.alpha_composite(c, (i * w, 0))
    return sheet


def smoke(rng, w, h, octaves=(4, 8, 16, 32)):
    """Soft clouds, 0..1."""
    total, out = 0.0, np.zeros((h, w))
    for k, n in enumerate(octaves):
        g = Image.fromarray((rng.random((n, n * 2)) * 255).astype(np.uint8)).resize((w, h), Image.BICUBIC)
        out += np.asarray(g, float) / 255 / (k + 1)
        total += 1 / (k + 1)
    return out / total


def menu(seed=8, h=720):
    """A dark hall lit in green, with the light of the stage on the floor."""
    rng = np.random.default_rng(seed)
    y, x = np.mgrid[0:h, 0:W].astype(np.float64)
    cloud = smoke(rng, W, h)
    img = np.zeros((h, W, 3)) + np.array([3, 9, 9.0])
    beam = np.exp(-(((x - W / 2) / 520) ** 2 + ((y - 250) / 260) ** 2))
    img = over(img, np.array([0, 120, 74.0]), np.clip(beam * (.25 + .75 * cloud) * .62, 0, 1))
    floor = np.exp(-(((x - W / 2) / 430) ** 2 + ((y - 650) / 26) ** 2))
    img = over(img, np.array([40, 255, 120.0]), .55 * floor)
    rays = np.clip((y - 648) / 30, 0, 1) * np.exp(-((y - 648) / 46) ** 2) * (np.sin((x - W / 2) / (4 + np.maximum(y - 600, 0) / 18)) > .55)
    img = over(img, np.array([60, 230, 130.0]), .18 * rays * np.exp(-((x - W / 2) / 520) ** 2))
    for _ in range(90):                                            # sparks
        sx, sy, r, a = rng.uniform(0, W), rng.uniform(60, h), rng.uniform(.8, 2.2), rng.uniform(.15, .6)
        x0, x1, y0, y1 = int(max(0, sx - 8)), int(min(W, sx + 9)), int(max(0, sy - 8)), int(min(h, sy + 9))
        yy, xx = np.mgrid[y0:y1, x0:x1]
        img[y0:y1, x0:x1] = over(img[y0:y1, x0:x1], np.array([150, 255, 180.0]), a * np.exp(-(((xx - sx) ** 2 + (yy - sy) ** 2) / r ** 2)))
    edge = np.clip(1 - ((x - W / 2) / 900) ** 2 - ((y - 360) / 620) ** 2, .25, 1)[..., None]
    return Image.fromarray(np.clip(img * edge, 0, 255).astype(np.uint8), "RGB")


def text(word, cap, color, gap=.13):
    """A word in the block letters, slanted, in one color with a dark edge."""
    m, pad = letters.word_mask(word, cap, gap=gap)
    return letters.shrink(letters.style(m, pad, cap, [(0, color), (1, tuple(int(c * .78) for c in color))], (255, 255, 255), (4, 18, 8), out_w=.05))


def plate(size, box, r, fill, line, width, scale=4, glow=0):
    """A rounded plate with a colored edge and an optional glow of the same color."""
    k = scale
    im = Image.new("RGBA", (size[0] * k, size[1] * k), (0, 0, 0, 0))
    b = [v * k for v in box]
    if glow:
        m = Image.new("L", im.size, 0)
        ImageDraw.Draw(m).rounded_rectangle(b, r * k, outline=255, width=int(width * k))
        im.paste(Image.new("RGBA", im.size, line[:3] + (255,)), (0, 0), m.filter(ImageFilter.GaussianBlur(glow * k)).point(lambda v: min(255, int(v * 1.5))))
    ImageDraw.Draw(im).rounded_rectangle(b, r * k, fill=fill, outline=line, width=int(width * k))
    return im.resize(size, Image.LANCZOS)


EDGE = (62, 230, 96, 255)


def splash(w=854, h=480):
    """The loading window: the hall, a hexagon of green light and the theme's name."""
    k = 2
    im = menu().resize((w * k, h * k), Image.LANCZOS).convert("RGB")
    yy, xx = np.mgrid[0:h * k, 0:w * k].astype(float)
    cx, cy, r = w * k / 2, h * k / 2, h * k * .40
    dx, dy = np.abs(xx - cx), np.abs(yy - cy)
    d = np.maximum(dx * .5 + dy * 3 ** .5 / 2, dx) - r                     # to the sides of a hexagon
    col, a = light(d / k, 1.0)
    out = over(np.asarray(im, float), col, a * .95)
    col, a = light((d + r * .09) / k, .2)
    out = Image.fromarray(np.clip(over(out, col, a * .35), 0, 255).astype(np.uint8)).convert("RGBA").resize((w, h), Image.LANCZOS)
    name = text("HEXAGONO", 74, (96, 255, 120))
    out.alpha_composite(name, ((w - name.width) // 2, (h - name.height) // 2))
    return out.convert("RGB")


def profile_card(w=620, h=832):
    """310 x 416 theme pixels around a 300 x 406 frame: header, then a window of 268 x 318."""
    im = plate((w, h), (12, 12, w - 13, h - 13), 18, (9, 17, 13, 244), EDGE, 4, glow=5)
    d = ImageDraw.Draw(im)
    for y in range(22, 128, 5):                                    # scan lines on the header
        d.line([(24, y), (w - 25, y)], fill=(30, 70, 44, 120))
    a, b = text("PROFILE", 32, (70, 255, 110)), text("SELECT", 32, (70, 255, 110))
    x = (w - a.width - b.width - 6) // 2
    im.alpha_composite(a, (x, 72 - a.height // 2))
    im.alpha_composite(b, (x + a.width + 6, 72 - b.height // 2))
    d.line([(22, 130), (w - 23, 130)], fill=EDGE, width=3)
    x0, x1, y0, y1 = w // 2 - 268, w // 2 + 268, h // 2 - 254, h // 2 + 381
    d.rectangle([x0 - 3, y0 - 3, x1 + 2, y1 + 2], outline=(40, 110, 62, 255), width=3)
    d.rectangle([x0, y0, x1 - 1, y1 - 1], fill=(0, 0, 0, 0))
    return im


def mod_icon():
    """64 x 64 theme pixels with a badge of 58 x 42, the size of the one it replaces."""
    return plate((128, 128), (7, 23, 120, 105), 13, (6, 8, 7, 255), EDGE, 3, glow=3)


def step_artist(w=512, h=150):
    """256 x 75 theme pixels: a dark plate; the ball goes at its outer end, the name at the other."""
    return plate((w, h), (10, 26, w - 11, h - 27), 14, (8, 16, 12, 236), EDGE, 3, glow=4)


def step_artist_label():
    a, b = text("STEP", 16, (90, 255, 126)), text("ARTIST", 16, (90, 255, 126))
    im = Image.new("RGBA", (a.width + b.width + 4, max(a.height, b.height)), (0, 0, 0, 0))
    im.alpha_composite(a, (0, 0))
    im.alpha_composite(b, (a.width + 4, 0))
    return im


# the corner arrows, measured on a 112-pixel corner of the capture enlarged to 440
ARROW = dict(edge=(32, 392), notch=(320, 124), arm=588)   # square, tip of the notch, x + y of the cut
NEON = {   # the words, in strokes inside a box one unit high
    "B": (.86, [[(0, 0), (.66, 0), (.80, .14), (.80, .36), (.66, .48), (0, .48)], [(.66, .48), (.84, .62), (.84, .86), (.70, 1), (0, 1), (0, 0)]]),
    "A": (.96, [[(0, 1), (.44, 0), (.54, 0), (.96, 1)]]),
    "C": (.84, [[(.84, 0), (.16, 0), (0, .16), (0, .84), (.16, 1), (.84, 1)]]),
    "K": (.84, [[(0, 0), (0, 1)], [(.80, 0), (.22, .5), (.84, 1)], [(0, .5), (.22, .5)]]),
    "S": (.84, [[(.84, 0), (.12, 0), (0, .14), (0, .36), (.12, .5), (.72, .5), (.84, .64), (.84, .86), (.72, 1), (0, 1)]]),
    "H": (.84, [[(0, 0), (0, 1)], [(.84, 0), (.84, 1)], [(0, .5), (.84, .5)]]),
    "I": (.0, [[(0, 0), (0, 1)]]),
    "F": (.80, [[(.80, 0), (0, 0), (0, 1)], [(0, .5), (.68, .5)]]),
    "T": (.84, [[(0, 0), (.84, 0)], [(.42, 0), (.42, 1)]]),
}
RED = dict(line=((255, 236, 232), (150, 96, 100)), gap=((150, 0, 14), (84, 0, 12)), dark=(112, 0, 10), halo=(255, 24, 16), rim=(255, 226, 120),
           bands=(((255, 22, 8), (255, 74, 16)), ((255, 140, 18), (255, 196, 26)), ((255, 226, 20), (255, 250, 60))), word=(255, 238, 96), neon=(255, 92, 8))
GREY = dict(line=((255, 255, 255), (214, 214, 214)), gap=((52, 52, 52), (36, 36, 36)), dark=(30, 30, 30), halo=(0, 0, 0), rim=(196, 196, 196),
            bands=(((104, 104, 104), (112, 112, 112)),) * 3, word=(176, 176, 176), neon=(0, 0, 0))
BLUE = dict(line=((255, 255, 255), (176, 188, 226)), gap=((16, 74, 232), (6, 10, 150)), dark=(8, 44, 190), halo=(20, 80, 255), rim=(120, 236, 255),
            bands=(((84, 142, 255), (170, 236, 255)), ((70, 190, 255), (150, 244, 255)), ((206, 240, 255), (255, 255, 255))), word=(70, 232, 255), neon=(0, 110, 255))


def to_segments(px, py, points):
    """Distance from each pixel to a line through the points."""
    best = np.full(px.shape, 1e9)
    for (ax, ay), (bx, by) in zip(points, points[1:]):
        dx, dy = bx - ax, by - ay
        t = np.clip(((px - ax) * dx + (py - ay) * dy) / max(1e-9, dx * dx + dy * dy), 0, 1)
        best = np.minimum(best, np.hypot(px - ax - t * dx, py - ay - t * dy))
    return best


def neon_word(px, py, word, at, angle, cap=44, gap=.34, slant=.14):
    """Distance from each pixel to the strokes of a word centered at a point, turned by an angle."""
    total = sum(NEON[c][0] for c in word) + gap * (len(word) - 1)
    c, s = np.cos(np.radians(angle)), np.sin(np.radians(angle))
    x, y = ((px - at[0]) * c + (py - at[1]) * s) / cap, (-(px - at[0]) * s + (py - at[1]) * c) / cap
    best, left = np.full(px.shape, 1e9), -total / 2
    for ch in word:
        w, strokes = NEON[ch]
        for st in strokes:
            best = np.minimum(best, to_segments(x, y, [(left + sx + slant * (.5 - sy), sy - .5) for sx, sy in st]))
        left += w + gap
    return best * cap


def into_arrow(x, y):
    """How far inside the arrow a pixel is, with sharp corners at any depth: a square without two
    notches and without the corner opposite the tip."""
    a, b = ARROW["edge"]
    nx, ny = ARROW["notch"]
    r2 = 2 ** .5
    notch = lambda p, q: (nx - p + np.abs(q - ny)) / r2          # inside when before either side of the notch
    return np.minimum.reduce([x - a, y - a, b - x, b - y, (ARROW["arm"] - x - y) / r2, notch(x, y), notch(y, x)])


def corner_arrow(right, bottom, word, c, size=224, ss=3):
    """One arrow, its tip toward the corner: a metal double line around three nested chevrons."""
    n = size * ss
    gy, gx = (np.mgrid[0:n, 0:n] + .5) * 440 / n
    x, y = (440 - gx if right else gx), (440 - gy if bottom else gy)     # the art is drawn for the top left
    soft = 440 / n * 1.2
    d = into_arrow(x, y)
    along = np.clip((x + y - 64) / 560, 0, 1)[..., None]
    mix = lambda pair: np.array(pair[0], float) * (1 - along) + np.array(pair[1], float) * along
    step = lambda v: np.clip(v / soft + .5, 0, 1)
    img, alpha = np.zeros((n, n, 3)) + np.array(c["halo"], float), np.exp(-np.maximum(-d, 0) / 11) * .8 * (max(c["halo"]) > 0)
    alpha = np.maximum(alpha, np.exp(-np.maximum(-d, 0) / 5) * .55)
    img, alpha = over(img, mix(c["gap"]), step(d)), np.maximum(alpha, step(d))
    metal = np.abs(np.sin((x - y) / 58.0)) ** .7                         # the shine of the metal, along the line
    line = mix(c["line"]) * (.72 + .28 * metal[..., None])
    for a, b in ((0, 8), (25, 33)):
        img = over(img, line, step(d - a) * step(b - d))
    img = over(img, np.array(c["dark"], float), step(d - 33))
    tip = np.minimum(x, y)
    for (a, b), band in zip(((88, 131), (151, 199), (217, 999)), c["bands"]):
        e = np.minimum(np.minimum(d - 45, tip - a), b - tip)
        img = over(img, mix(band), step(e))
        img = over(img, np.array(c["rim"], float), step(e) * step(5 - e) * .9)
    w = neon_word(gx, gy, word, (128 if right else 312, 122 if bottom else 318), 45 if right != bottom else -45)
    near = np.clip((26 - w) / 10, 0, 1)
    img = over(img, np.array(c["neon"], float) * .55, near)
    img = over(img, np.array(c["neon"], float), np.exp(-(np.maximum(w - 6, 0) / 10) ** 1.4))
    img = over(img, np.array(c["word"], float), step(8 - w))
    alpha = np.maximum(alpha, near)
    out = np.dstack([np.clip(img, 0, 255), np.clip(alpha, 0, 1) * 255]).astype(np.uint8)
    return Image.fromarray(out, "RGBA").resize((size, size), Image.LANCZOS)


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


LARGE_INI = DIGITS_INI.replace("=27", "=54").replace("=5\n", "=10\n").replace("=32", "=64").replace("=3\n", "=6\n")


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


# the block font: every capital with its accents, drawn over the plain letter, lowered and shorter
ACCENTS = {"´": "ÁÉÍÓÚÝ", "`": "ÀÈÌÒÙ", "^": "ÂÊÎÔÛ", "~": "ÃÑÕ", "¨": "ÄËÏÖÜ", "¸": "Ç"}
BASE = dict(zip("ÁÉÍÓÚÝÀÈÌÒÙÂÊÎÔÛÃÑÕÄËÏÖÜÇ", "AEIOUYAEIOUAEIOUANOAEIOUC"))
FONT = "ABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789-+%/.,:'!()~&#?" + "".join(BASE)
FONT_INI = """[common]
Baseline=34
Top=10
LineSpacing=40
DrawExtraPixelsLeft=7
DrawExtraPixelsRight=7
AdvanceExtraPixels=0

[main]
%s

%s
"""


def accent(kind, w):
    """The accent's polygons, above a letter of the given width (y < 0)."""
    c = w / 2
    return {"´": [[(c - .06, -.10), (c + .14, -.36), (c + .42, -.36), (c + .14, -.10)]],
            "`": [[(c + .06, -.10), (c - .14, -.36), (c - .42, -.36), (c - .14, -.10)]],
            "^": [[(c - .36, -.10), (c - .12, -.36), (c + .12, -.36), (c + .36, -.10), (c + .10, -.10), (c, -.20), (c - .10, -.10)]],
            "~": [[(c - .38, -.12), (c - .24, -.34), (c - .02, -.34), (c + .10, -.25), (c + .38, -.36), (c + .24, -.13), (c + .04, -.13), (c - .10, -.22)]],
            "¨": [letters.rect(c - .34, -.34, c - .08, -.12), letters.rect(c + .08, -.34, c + .34, -.12)],
            "¸": [[(c - .10, 1.0), (c + .14, 1.0), (c + .14, 1.22), (c - .16, 1.22), (c - .16, 1.12), (c - .02, 1.12)]]}[kind]


def block_font(cap=48, cell=(112, 88), columns=16):
    """White letters of 24 theme pixels with a dark edge; returns the sheet and each width."""
    k = cap * letters.SS
    rows = -(-len(FONT) // columns)
    sheet = Image.new("RGBA", (cell[0] * columns, cell[1] * rows), (0, 0, 0, 0))
    widths = []
    for i, c in enumerate(FONT):
        plain = BASE.get(c, c)
        if plain in letters.GLYPHS:
            w, fill, cut = letters.GLYPHS[plain]
        else:                                                      # digits and "?", slanted with the rest
            (fill, cut), w = letters.DIGITS[plain], letters.W
        marks = [p for kind, which in ACCENTS.items() if c in which for p in accent(kind, w)]
        size = (cell[0] * letters.SS, cell[1] * letters.SS)
        m = Image.new("L", size, 0)
        d = ImageDraw.Draw(m)
        x0, y0 = (size[0] - w * k) / 2, 27 * letters.SS
        for polys, v in ((fill, 255), (cut, 0), (marks, 255)):
            for p in polys:
                d.polygon([(x0 + x * k, y0 + y * k) for x, y in p], fill=v)
        m = letters.rounded(m, k * .022)
        s = letters.SLANT
        m = m.transform(size, Image.AFFINE, (1, s, -s * (y0 + k / 2), 0, 1, 0), resample=Image.BICUBIC)
        im = letters.style(m, y0, cap, [(0, (255, 255, 255)), (1, (206, 210, 216))], (255, 255, 255), (10, 14, 12), out_w=.055, drop=.05)
        sheet.alpha_composite(letters.shrink(im), ((i % columns) * cell[0], (i // columns) * cell[1]))
        widths.append(int(round((w + .13) * cap / 2)))
    lines = ["Line %d=%s" % (r, FONT[r * columns:(r + 1) * columns]) for r in range(rows)]
    return sheet, rows, FONT_INI % ("\n".join(lines), "\n".join("%d=%d" % (i, w) for i, w in enumerate(widths)))


def main():
    here = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
    ap = argparse.ArgumentParser(description=__doc__.split("\n")[0])
    ap.add_argument("--out", default=here, help="theme folder")
    a = ap.parse_args()
    g = os.path.join(a.out, "Graphics", "Select")
    os.makedirs(g, exist_ok=True)
    for name, im in (("Stage", stage()), ("Dome", dome_image()), ("Balls 7x1 (doubleres)", ball_sheet())):
        im.save(os.path.join(g, name + ".png"), optimize=True)
        print("%-12s %s %d KB" % (name, im.size, os.path.getsize(os.path.join(g, name + ".png")) // 1024))
    for folder, name, im in (("Background", "Menu.jpg", menu()), ("UI", "Profile card (doubleres).png", profile_card()),
                             ("UI", "ModIcon (doubleres).png", mod_icon()), ("UI", "Step artist (doubleres).png", step_artist()),
                             ("UI", "Step artist label (doubleres).png", step_artist_label())):
        f = os.path.join(a.out, "Graphics", folder)
        os.makedirs(f, exist_ok=True)
        im.save(os.path.join(f, name), **({"quality": 90} if name.endswith("jpg") else {"optimize": True}))
        print("%-30s %s %d KB" % (name, im.size, os.path.getsize(os.path.join(f, name)) // 1024))
    splash().save(os.path.join(a.out, "Graphics", "Common splash.png"), optimize=True)
    f = os.path.join(a.out, "Graphics", "CornerArrows")
    os.makedirs(f, exist_ok=True)
    for right in (False, True):
        side = "right" if right else "left"
        for name, im in (("top %s" % side, corner_arrow(right, False, "BACK", RED)), ("top %s grey" % side, corner_arrow(right, False, "BACK", GREY)),
                         ("bottom %s" % side, corner_arrow(right, True, "SHIFT", BLUE))):
            p = os.path.join(f, name + " (doubleres).png")
            im.save(p, optimize=True)
            print("%-30s %s %d KB" % (name, im.size, os.path.getsize(p) // 1024))
    fonts = os.path.join(a.out, "Fonts")
    os.makedirs(fonts, exist_ok=True)
    sheet, rows, ini = block_font()
    sheet.save(os.path.join(fonts, "Block 16x%d (doubleres).png" % rows), optimize=True)
    with open(os.path.join(fonts, "Block.ini"), "w", newline="\n", encoding="utf-8") as h:
        h.write(ini)
    print("Block font   %s" % (sheet.size,))
    ball_digits().save(os.path.join(fonts, "Ball digits 12x1 (doubleres).png"), optimize=True)
    with open(os.path.join(fonts, "Ball digits.ini"), "w", newline="\n") as h:
        h.write(DIGITS_INI % (CHARS, "\n".join("%d=%d" % (i, 23) for i in range(len(CHARS)))))
    # the same digits for the large ball, drawn at their size
    ball_digits(88, (112, 128)).save(os.path.join(fonts, "Big level 12x1 (doubleres).png"), optimize=True)
    with open(os.path.join(fonts, "Big level.ini"), "w", newline="\n") as h:
        h.write(LARGE_INI % (CHARS, "\n".join("%d=%d" % (i, 46) for i in range(len(CHARS)))))


if __name__ == "__main__":
    main()
