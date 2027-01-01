#!/usr/bin/env python3
"""The gameplay art in the style of Phoenix 2, drawn from scratch: no third-party file goes in.

  Graphics/Gameplay/Judgment 1x6 (doubleres).png   PERFECT, PERFECT, GREAT, GOOD, BAD, MISS
  Graphics/Gameplay/Combo label (doubleres).png    COMBO
  Graphics/Gameplay/Life frame (doubleres).png     the life bar's dark frame with green lines
  Graphics/Gameplay/Life fill.png                  the rainbow, red at the outer end
  Graphics/Gameplay/Life empty.png                 the navy blue behind it
  Graphics/Gameplay/Life cursor (doubleres).png    the blue light at the end of the life
  Graphics/Gameplay/Stage box (doubleres).png      the STAGE plate
  Fonts/_Combo P2/Combo P2 numbers 10x1 (doubleres).png, Combo P2 numbers.ini

The letters are block letters built from rectangles on a grid (x and y in letter heights),
slanted and filled with a vertical gradient. Sizes and colors were measured on the official
Phoenix 2 gameplay video (1920x1080; the theme works at 1280x720).

Usage: python tools/make_gameplay_art.py [--out THEME_FOLDER]
"""
import argparse
import os

import numpy as np
from PIL import Image, ImageChops, ImageDraw, ImageFilter

SS = 6            # supersampling
SLANT = 0.17      # horizontal shift per letter height
V, H = 0.36, 0.25  # thickness of the vertical and the horizontal strokes


def rect(x0, y0, x1, y1):
    return [(x0, y0), (x1, y0), (x1, y1), (x0, y1)]


def corner(x, y, r=.13):
    """A cut at an outer corner: r is the size of the bevel, its signs point into the letter."""
    rx, ry = (r, r) if not isinstance(r, tuple) else r
    return [(x, y), (x + rx, y), (x, y + ry)]


def corners(w, which, r=.13, h=1.0):
    """Bevels for the named corners (tl, tr, bl, br) of a w x h block."""
    at = {"tl": (0, 0, 1, 1), "tr": (w, 0, -1, 1), "bl": (0, h, 1, -1), "br": (w, h, -1, -1)}
    return [corner(at[c][0], at[c][1], (r * at[c][2], r * at[c][3])) for c in which.split()]


# each letter: width, polygons to fill, polygons to cut
GLYPHS = {
    "P": (1.14, [rect(0, 0, 1.14, .74), rect(0, 0, V, 1)], [rect(V, H, 1.14 - V, .49)] + corners(1.14, "tr br", .12, .74)),
    "E": (1.03, [rect(0, 0, 1.03, 1)], [rect(V, H, 1.03, .385), rect(V, .62, 1.03, .75), rect(.97, .38, 1.03, .63)]),
    "R": (1.16, [rect(0, 0, 1.16, .70), rect(0, 0, V, 1), rect(.76, .6, 1.12, 1)],
          [rect(V, H, 1.16 - V, .46), [(1.17, .52), (1.17, .80), (1.03, .66)]] + corners(1.16, "tr", .12)),
    "F": (1.01, [rect(0, 0, 1.01, H), rect(0, 0, V, 1), rect(0, .385, .92, .63)], []),
    "C": (1.10, [rect(0, 0, 1.10, H), rect(0, 0, V, 1), rect(0, .75, 1.08, 1), rect(.76, 0, 1.10, .42)], corners(1.10, "tl bl", .13)),
    "T": (1.07, [rect(0, 0, 1.07, H), rect(.355, 0, .715, 1)], []),
    "G": (1.16, [rect(0, 0, 1.13, H), rect(0, 0, V, 1), rect(0, .75, 1.16, 1), rect(.80, .46, 1.16, 1), rect(.58, .46, 1.16, .67)], corners(1.16, "tl bl", .13)),
    "A": (1.18, [rect(0, 0, 1.18, 1)], [rect(V, H, 1.18 - V, .46), rect(V, .70, 1.18 - V, 1)] + corners(1.18, "tl", .30) + corners(1.18, "tr", .10)),
    "O": (1.18, [rect(0, 0, 1.18, 1)], [rect(V - .01, H, 1.19 - V, .75)] + corners(1.18, "tl tr bl br", .13)),
    "D": (1.18, [rect(0, 0, 1.18, 1)], [rect(V, H, 1.18 - V, .75)] + corners(1.18, "tr br", .27)),
    "B": (1.15, [rect(0, 0, 1.15, 1)], [rect(V, .22, 1.15 - V, .39), rect(V, .61, 1.15 - V, .78), [(1.06, .50), (1.16, .41), (1.16, .59)]] + corners(1.15, "tr br", .11)),
    "M": (1.42, [[(0, 1), (0, 0), (.44, 0), (.71, .40), (.98, 0), (1.42, 0), (1.42, 1), (1.08, 1), (1.08, .46), (.84, .82), (.58, .82), (.34, .46), (.34, 1)]], []),
    "I": (V, [rect(0, 0, V, 1)], []),
    "L": (1.0, [rect(0, 0, V, 1), rect(0, .75, 1.0, 1)], []),
    "S": (1.08, [rect(0, 0, 1.08, H), rect(0, 0, V, .62), rect(0, .385, 1.08, .62), rect(1.08 - V, .385, 1.08, 1), rect(0, .75, 1.08, 1)],
          [corner(0, 0, (.12, .12)), corner(0, .62, (.12, -.12)), corner(1.08, .385, (-.12, .12)), corner(1.08, 1, (-.12, -.12))]),
}
GLYPHS.update({
    "H": (1.16, [rect(0, 0, V, 1), rect(1.16 - V, 0, 1.16, 1), rect(0, .385, 1.16, .63)], []),
    "J": (1.08, [rect(1.08 - V, 0, 1.08, 1), rect(0, .75, 1.08, 1), rect(0, .58, V, 1)], corners(1.08, "bl br", .13)),
    "K": (1.18, [rect(0, 0, V, 1), rect(0, .385, .62, .63), [(.50, .50), (.78, 0), (1.18, 0), (.86, .50), (1.20, 1), (.80, 1)]], []),
    "N": (1.20, [rect(0, 0, V, 1), rect(1.20 - V, 0, 1.20, 1), [(0, 0), (.44, 0), (1.20, .74), (1.20, 1), (.78, 1), (0, .26)]], []),
    "Q": (1.18, [rect(0, 0, 1.18, 1), [(.66, .62), (.90, .62), (1.24, 1.12), (.92, 1.12)]], [rect(V - .01, H, 1.19 - V, .75)] + corners(1.18, "tl tr bl", .13)),
    "U": (1.16, [rect(0, 0, V, 1), rect(1.16 - V, 0, 1.16, 1), rect(0, .75, 1.16, 1)], corners(1.16, "bl br", .13)),
    "V": (1.22, [[(0, 0), (.40, 0), (.61, .62), (.82, 0), (1.22, 0), (.84, 1), (.38, 1)]], []),
    "W": (1.62, [[(0, 0), (.36, 0), (.46, .58), (.66, .12), (.96, .12), (1.16, .58), (1.26, 0), (1.62, 0), (1.38, 1), (1.02, 1), (.81, .52), (.60, 1), (.24, 1)]], []),
    "X": (1.20, [[(0, 0), (.42, 0), (.60, .30), (.78, 0), (1.20, 0), (.84, .50), (1.20, 1), (.78, 1), (.60, .70), (.42, 1), (0, 1), (.36, .50)]], []),
    "Y": (1.20, [[(0, 0), (.40, 0), (.60, .34), (.80, 0), (1.20, 0), (.78, .62), (.78, 1), (.42, 1), (.42, .62)]], []),
    "Z": (1.08, [rect(0, 0, 1.08, H), rect(0, .75, 1.08, 1), [(.62, .2), (1.08, .2), (.46, .80), (0, .80)]], []),
    "-": (.62, [rect(0, .385, .62, .63)], []),
    "+": (.90, [rect(0, .385, .90, .63), rect(.30, .14, .60, .88)], []),
    "%": (1.24, [rect(0, 0, .46, .44), rect(.78, .56, 1.24, 1), [(.80, 0), (1.06, 0), (.44, 1), (.18, 1)]], [rect(.16, .15, .30, .30), rect(.94, .71, 1.08, .86)]),
    "/": (.86, [[(.50, 0), (.86, 0), (.36, 1), (0, 1)]], []),
    ".": (.30, [rect(0, .74, .30, 1)], []),
    ",": (.30, [[(0, .74), (.30, .74), (.30, 1), (.12, 1.2), (.0, 1.2)]], []),
    ":": (.30, [rect(0, .20, .30, .46), rect(0, .74, .30, 1)], []),
    "'": (.28, [[(0, 0), (.28, 0), (.20, .38), (.06, .38)]], []),
    "!": (.34, [[(0, 0), (.34, 0), (.29, .66), (.05, .66)], rect(.02, .76, .32, 1)], []),
    "(": (.56, [[(.30, 0), (.56, 0), (.56, .22), (.34, .36), (.34, .64), (.56, .78), (.56, 1), (.30, 1), (0, .74), (0, .26)]], []),
    ")": (.56, [[(.26, 0), (0, 0), (0, .22), (.22, .36), (.22, .64), (0, .78), (0, 1), (.26, 1), (.56, .74), (.56, .26)]], []),
    "~": (.90, [[(0, .56), (.24, .36), (.46, .36), (.64, .48), (.90, .32), (.90, .50), (.68, .68), (.46, .68), (.26, .54), (0, .72)]], []),
    "&": (1.20, [rect(0, 0, .96, 1)], [rect(.32, .22, .62, .38), rect(.32, .60, .66, .78), [(.90, .40), (1.0, .40), (1.0, .58), (.84, .50)]] + corners(.96, "tl tr bl", .12)),
    "#": (1.10, [rect(.20, 0, .44, 1), rect(.66, 0, .90, 1), rect(0, .24, 1.10, .42), rect(0, .60, 1.10, .78)], []),
})
GLYPHS["&"][1].append([(.66, .56), (1.20, .56), (1.20, .76), (1.04, .76), (1.18, 1), (.80, 1)])
# digits: upright, 0.92 wide, thinner strokes
W, DV, DH = .92, .27, .21
DIGITS = {
    "0": ([rect(0, 0, W, 1)], [rect(DV, DH, W - DV, 1 - DH)] + corners(W, "tl tr bl br", .14)),
    "1": ([rect(.14, 0, .68, DH), rect(.68 - DV, 0, .68, 1)], [corner(.68, 0, (-.12, .12))]),
    "2": ([rect(0, 0, W, DH), rect(W - DV, 0, W, .61), rect(0, .40, W, .61), rect(0, .40, DV, 1), rect(0, 1 - DH, W, 1)],
          [corner(W, 0, (-.14, .14)), corner(W, .61, (-.14, -.14)), corner(0, .40, (.14, .14))]),
    "3": ([rect(0, 0, W, DH), rect(W - DV, 0, W, 1), rect(.12, .40, W, .61), rect(0, 1 - DH, W, 1)],
          [corner(W, 0, (-.14, .14)), corner(W, 1, (-.14, -.14)), [(W - .08, .505), (W + .01, .43), (W + .01, .58)]]),
    "4": ([rect(0, 0, DV, .70), rect(0, .49, W, .70), rect(W - DV, 0, W, 1)], [corner(0, .70, (.12, -.12))]),
    "5": ([rect(0, 0, W, DH), rect(0, 0, DV, .61), rect(0, .40, W, .61), rect(W - DV, .40, W, 1), rect(0, 1 - DH, W, 1)],
          [corner(W, .40, (-.14, .14)), corner(W, 1, (-.14, -.14))]),
    "6": ([rect(0, 0, W, 1)], [rect(DV, DH, W, .40), rect(DV, .61, W - DV, 1 - DH), corner(W, .40, (-.14, .14))] + corners(W, "tl bl br", .14)),
    "7": ([rect(0, 0, W, DH), rect(W - DV, 0, W, 1)], [corner(W, 0, (-.14, .14))]),
    "8": ([rect(0, 0, W, 1)], [rect(DV, DH, W - DV, .40), rect(DV, .61, W - DV, 1 - DH), [(.07, .505), (0, .44), (0, .57)], [(W - .07, .505), (W, .44), (W, .57)]] + corners(W, "tl tr bl br", .14)),
    "9": ([rect(0, 0, W, 1)], [rect(DV, DH, W - DV, .40), rect(0, .61, W - DV, 1 - DH), corner(0, .61, (.14, -.14))] + corners(W, "tl tr br", .14)),
    # for the difficulty balls (tools/make_select_art.py): co-op "x2" and unrated "??"
    "x": ([[(.06, .34), (.36, .34), (.88, 1), (.58, 1)], [(.58, .34), (.88, .34), (.36, 1), (.06, 1)]], []),
    "?": ([rect(.04, 0, W, DH), rect(W - DV, 0, W, .58), rect(.34, .38, W, .58), rect(.34, .38, .34 + DV, .68), rect(.34, .79, .34 + DV, 1)], [corner(W, 0, (-.14, .14)), corner(W, .58, (-.14, -.14))]),
}


def rounded(mask, radius):
    """Rounds the corners of a mask: blur and cut at half."""
    return mask.filter(ImageFilter.GaussianBlur(radius)).point(lambda v: 255 if v > 127 else 0)


def glyph_mask(fill, cut, height, width, radius):
    """A letter as a mask at SS times the size, with a margin of one stroke around."""
    k = height * SS
    pad = int(k * .2)
    im = Image.new("L", (int(width * k) + 2 * pad, k + 2 * pad), 0)
    d = ImageDraw.Draw(im)
    for polys, v in ((fill, 255), (cut, 0)):
        for p in polys:
            pts = [(pad + x * k, pad + y * k) for x, y in p]
            if len(pts) == 4 and v == 255 and pts[0][1] == pts[1][1] and pts[0][0] == pts[3][0]:
                d.rectangle([pts[0], (pts[2][0] - 1, pts[2][1] - 1)], fill=v)
            else:
                d.polygon(pts, fill=v)
    return rounded(im, k * radius) if radius else im, pad


def word_mask(text, height, gap=.115, slant=SLANT):
    """The word's mask at SS times the size, slanted; returns it and its margin."""
    k = height * SS
    pad = int(k * .2)
    total = sum(GLYPHS[c][0] for c in text) + gap * (len(text) - 1)
    out = Image.new("L", (int((total + slant) * k) + 2 * pad, k + 2 * pad), 0)
    x = 0.0
    for c in text:
        w, fill, cut = GLYPHS[c]
        m, p = glyph_mask(fill, cut, height, w, .022)
        out.paste(255, (int(x * k) + pad - p, pad - p), m)
        x += w + gap
    # slant: the top goes right, the base stays
    shift = slant
    return out.transform(out.size, Image.AFFINE, (1, shift, -shift * (k + pad), 0, 1, 0), resample=Image.BICUBIC), pad


def gradient(size, stops, y0, y1):
    """Vertical gradient between y0 and y1; stops: [(position 0..1, (r, g, b))]."""
    w, h = size
    t = np.clip((np.arange(h) - y0) / max(1, y1 - y0), 0, 1)
    pos = [s[0] for s in stops]
    rows = np.stack([np.interp(t, pos, [s[1][c] for s in stops]) for c in range(3)], axis=1)
    return Image.fromarray(np.repeat(rows[:, None, :], w, axis=1).astype(np.uint8), "RGB")


def grow(mask, r):
    return mask.filter(ImageFilter.GaussianBlur(r)).point(lambda v: min(255, v * 12))


def style(mask, pad, height, stops, edge, outline, out_w=.045, edge_w=.022, drop=.04):
    """Gradient letters with a light line inside the edge, a dark outline and a short drop."""
    k = height * SS
    size = mask.size
    out = Image.new("RGBA", size, (0, 0, 0, 0))
    dark = grow(mask, k * out_w * .62)
    low = Image.new("L", size, 0)                                 # not ImageChops.offset: it wraps around
    low.paste(dark, (0, int(k * drop)))
    soft = ImageChops.lighter(dark, low).filter(ImageFilter.GaussianBlur(k * .012))
    out.paste(Image.new("RGBA", size, outline + (255,)), (0, 0), soft)
    body = gradient(size, stops, pad, pad + k).convert("RGBA")
    out.paste(body, (0, 0), mask)
    inner = mask.filter(ImageFilter.GaussianBlur(k * edge_w)).point(lambda v: 255 if v > 215 else 0)
    line = ImageChops.subtract(mask, inner)
    out.paste(Image.new("RGBA", size, edge + (255,)), (0, 0), line.point(lambda v: int(v * .75)))
    return out


def shrink(im):
    return im.resize((im.width // SS, im.height // SS), Image.LANCZOS)


SILVER = [(0, (250, 250, 250)), (.45, (226, 227, 230)), (1, (168, 170, 176))]
JUDGMENTS = [
    ("PERFECT", [(0, (40, 244, 240)), (.45, (38, 214, 240)), (1, (30, 138, 236))], (96, 240, 255), (8, 62, 120)),
    ("PERFECT", [(0, (40, 244, 240)), (.45, (38, 214, 240)), (1, (30, 138, 236))], (96, 240, 255), (8, 62, 120)),
    ("GREAT", [(0, (150, 255, 84)), (.45, (74, 232, 62)), (1, (14, 168, 52))], (196, 255, 150), (6, 76, 24)),
    ("GOOD", [(0, (255, 246, 92)), (.45, (255, 214, 40)), (1, (244, 148, 20))], (255, 250, 170), (112, 58, 4)),
    ("BAD", [(0, (255, 128, 255)), (.45, (226, 70, 246)), (1, (146, 28, 214))], (255, 190, 255), (64, 8, 96)),
    ("MISS", [(0, (255, 132, 112)), (.45, (250, 64, 56)), (1, (196, 18, 34))], (255, 190, 170), (88, 6, 14)),
]
CAP = 64          # letter height in the doubleres sheet: 32 in the theme, as in the video


def judgment_sheet():
    cells = [shrink(style(*word_mask(t, CAP), CAP, stops, edge, dark)) for t, stops, edge, dark in JUDGMENTS]
    w = max(c.width for c in cells)
    w += w % 2
    h = cells[0].height + cells[0].height % 2
    sheet = Image.new("RGBA", (w, h * len(cells)), (0, 0, 0, 0))
    for i, c in enumerate(cells):
        sheet.alpha_composite(c, ((w - c.width) // 2, i * h))
    return sheet


def combo_label():
    return shrink(style(*word_mask("COMBO", 34), 34, SILVER, (255, 255, 255), (34, 36, 40), out_w=.09))


def combo_numbers():
    """Ten equal cells; returns the sheet and the advance of a digit, both doubleres."""
    cap, cell = 82, (96, 112)
    sheet = Image.new("RGBA", (cell[0] * 10, cell[1]), (0, 0, 0, 0))
    for n in range(10):
        fill, cut = DIGITS[str(n)]
        m, pad = glyph_mask(fill, cut, cap, W, .025)
        im = shrink(style(m, pad, cap, SILVER, (255, 255, 255), (34, 36, 40), out_w=.045, edge_w=.02))
        sheet.alpha_composite(im, (n * cell[0] + (cell[0] - im.width) // 2, (cell[1] - im.height) // 2))
    return sheet, 88


def rounded_rect(size, box, r, fill, width=0, line=None, scale=4):
    im = Image.new("RGBA", (size[0] * scale, size[1] * scale), (0, 0, 0, 0))
    ImageDraw.Draw(im).rounded_rectangle([v * scale for v in box], r * scale, fill=fill, outline=line, width=int(width * scale))
    return im.resize(size, Image.LANCZOS)


def life_frame(w=772, h=72):
    """386 x 36 theme pixels: dark band, green lines, gray brackets at both ends, and a hole
    where the life shows (see LIFE in BGAnimations/ScreenGameplay overlay/LifeMeter.lua)."""
    im = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    im.alpha_composite(rounded_rect((w, h), (1, 2, w - 2, h - 3), 9, (18, 30, 26, 235)))
    d = ImageDraw.Draw(im)
    for y in range(8, h - 8, 4):                                   # scan lines at the ends
        d.line([(6, y), (w - 7, y)], fill=(40, 74, 56, 150))
    im.alpha_composite(rounded_rect((w, h), (1, 2, w - 2, h - 3), 9, None, 3, (62, 214, 92, 255)))
    g = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    d = ImageDraw.Draw(g)
    for y in (2, h - 5):                                           # the brackets: gray, over the green
        d.line([(12, y + 1), (116, y + 1)], fill=(150, 158, 154, 255), width=3)
        d.line([(w - 13, y + 1), (w - 117, y + 1)], fill=(150, 158, 154, 255), width=3)
    im.alpha_composite(g)
    d = ImageDraw.Draw(im)
    d.rectangle([12, 15, w - 13, h - 16], outline=(196, 204, 210, 255), width=2)
    d.rectangle([14, 17, w - 15, h - 18], fill=(0, 0, 0, 0))
    return im


def life_fill(w=372, h=19):
    """The rainbow along the whole bar; the theme crops it to the life."""
    stops = [(0, (236, 40, 44)), (.12, (242, 92, 40)), (.24, (232, 232, 44)), (.42, (30, 232, 52)), (.58, (40, 226, 236)),
             (.72, (40, 120, 246)), (.86, (86, 60, 240)), (1, (176, 60, 244))]
    x = np.linspace(0, 1, w)
    row = np.stack([np.interp(x, [s[0] for s in stops], [s[1][c] for s in stops]) for c in range(3)], axis=1)
    y = np.linspace(0, 1, h)
    light = np.interp(y, [0, .3, .5, 1], [.70, 1.06, 1.0, .58])    # a tube: dark edges, light upper half
    a = np.clip(row[None] * light[:, None, None] + 26 * np.exp(-((y - .3) / .12) ** 2)[:, None, None], 0, 255)
    return Image.fromarray(a.astype(np.uint8), "RGB").convert("RGBA")


def life_empty(w=8, h=19):
    y = np.linspace(0, 1, h)
    c = [np.interp(y, [0, .45, .5, 1], v) for v in ([38, 52, 34, 26], [52, 82, 44, 32], [104, 146, 104, 84])]
    a = np.repeat(np.stack(c, axis=1)[:, None, :], w, axis=1)
    return Image.fromarray(a.astype(np.uint8), "RGB").convert("RGBA")


def life_cursor(w=48, h=88):
    """A white bar in blue light."""
    k = 4
    m = Image.new("L", (w * k, h * k), 0)
    ImageDraw.Draw(m).rounded_rectangle([(w / 2 - 3.5) * k, 15 * k, (w / 2 + 3.5) * k, (h - 15) * k], 3 * k, fill=255)
    glow = m.filter(ImageFilter.GaussianBlur(6 * k)).point(lambda v: min(255, int(v * 2.6)))
    near = m.filter(ImageFilter.GaussianBlur(2 * k)).point(lambda v: min(255, int(v * 1.5)))
    im = Image.new("RGBA", m.size, (0, 90, 255, 0))
    im.putalpha(glow.point(lambda v: int(v * .8)))
    im.paste(Image.new("RGBA", m.size, (60, 170, 255, 255)), (0, 0), near)
    im.paste(Image.new("RGBA", m.size, (240, 250, 255, 255)), (0, 0), m.filter(ImageFilter.GaussianBlur(k * .5)))
    return im.resize((w, h), Image.LANCZOS)


def stage_box(w=156, h=112):
    """78 x 56 theme pixels: silver STAGE tab over a dark green plate with a pointed base."""
    k = 4
    im = Image.new("RGBA", (w * k, h * k), (0, 0, 0, 0))
    d = ImageDraw.Draw(im)
    P = lambda pts: [(x * k, y * k) for x, y in pts]
    shape = [(12, 2), (144, 2), (152, 12), (154, 90), (104, 108), (52, 108), (2, 90), (4, 12)]
    d.polygon(P(shape), fill=(150, 156, 160, 255))
    inner = [(14, 6), (142, 6), (148, 14), (149, 86), (102, 103), (54, 103), (7, 86), (8, 14)]
    d.polygon(P(inner), fill=(20, 40, 32, 255))
    for y in range(40, 102, 4):
        d.line(P([(9, y), (147, y)]), fill=(44, 78, 62, 255), width=int(1.3 * k))
    d.polygon(P([(14, 5), (142, 5), (148, 13), (148, 26), (140, 34), (16, 34), (8, 26), (8, 13)]), fill=(214, 218, 224, 255))
    d.polygon(P([(14, 5), (142, 5), (148, 13), (8, 13)]), fill=(244, 246, 250, 255))
    im = im.resize((w, h), Image.LANCZOS)
    text, pad = word_mask("STAGE", 17, gap=.13)
    small = text.resize((text.width // SS, text.height // SS), Image.LANCZOS)
    im.paste(Image.new("RGBA", small.size, (38, 42, 50, 255)), ((w - small.width) // 2, 20 - small.height // 2), small)
    return im


NUMBERS_INI = """[common]
Baseline=49
Top=8
LineSpacing=56
DrawExtraPixelsLeft=2
DrawExtraPixelsRight=2
AdvanceExtraPixels=0

[main]
Line 0=0123456789

%s
"""


def main():
    here = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
    ap = argparse.ArgumentParser(description=__doc__.split("\n")[0])
    ap.add_argument("--out", default=here, help="theme folder")
    a = ap.parse_args()
    g, f = os.path.join(a.out, "Graphics", "Gameplay"), os.path.join(a.out, "Fonts", "_Combo P2")
    os.makedirs(g, exist_ok=True)
    os.makedirs(f, exist_ok=True)
    for name, im in (("Judgment 1x6 (doubleres)", judgment_sheet()), ("Combo label (doubleres)", combo_label()),
                     ("Life frame (doubleres)", life_frame()), ("Life fill", life_fill()), ("Life empty", life_empty()),
                     ("Life cursor (doubleres)", life_cursor()), ("Stage box (doubleres)", stage_box())):
        im.save(os.path.join(g, name + ".png"), optimize=True)
        print("%-28s %s" % (name, im.size))
    numbers, advance = combo_numbers()
    numbers.save(os.path.join(f, "Combo P2 numbers 10x1 (doubleres).png"), optimize=True)
    with open(os.path.join(f, "Combo P2 numbers.ini"), "w", newline="\n") as h:
        h.write(NUMBERS_INI % "\n".join("%d=%d" % (n, advance // 2) for n in range(10)))
    print("%-28s %s" % ("Combo P2 numbers", numbers.size))


if __name__ == "__main__":
    main()
