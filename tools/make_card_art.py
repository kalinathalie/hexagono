#!/usr/bin/env python3
"""The player card of the top bar, drawn after the one of Phoenix 2 (BGAnimations/SelectHud.lua):

  Graphics/UI/Player bar (doubleres).png     the title bar: brushed metal in greys, which the theme
                                             paints with the color of the player's rank
  Graphics/UI/Player card (doubleres).png    what goes over it: the yellow-green lines, the white
                                             strip of the name with its slanted end, the black
                                             place of the hearts and the round frame of the avatar
  Graphics/UI/Player empty (doubleres).png   the same bar for the side without a player

Drawn for the left player (the avatar at the outer end, on the left); the theme mirrors them.
Positions were measured on a 1080p capture, in the theme's pixels: u is the distance from the edge
of the timer box outward, y the height on the screen.

Usage: python tools/make_card_art.py [--out THEME_FOLDER]
"""
import argparse
import os

import numpy as np
from PIL import Image

U0, U1, Y0, Y1 = -8, 392, 2, 68       # what the images cover; the timer box is drawn over u < 0
K, SS = 2, 4                          # texture pixels per theme pixel, samples per texture pixel
AVATAR = (323, 390, 4, 65.6)          # the frame: u, u, y, y
BAR_TOP, BAR, LINE, STRIP = 6.6, 9.2, (34, 36.6), 56
NAME = (136.9, 135.1)                 # where the white strip ends, at its top and at its bottom


def grid():
    n = K * SS
    y, x = np.mgrid[0:(Y1 - Y0) * n, 0:(U1 - U0) * n].astype(np.float64)
    return U1 - (x + .5) / n, Y0 + (y + .5) / n


def rounded(u, y, box, r):
    """Signed distance to a rounded box: negative inside."""
    u0, u1, y0, y1 = box
    dx = np.abs(u - (u0 + u1) / 2) - (u1 - u0) / 2 + r
    dy = np.abs(y - (y0 + y1) / 2) - (y1 - y0) / 2 + r
    return np.hypot(np.maximum(dx, 0), np.maximum(dy, 0)) + np.minimum(np.maximum(dx, dy), 0) - r


def save(rgb, alpha, path):
    """Premultiplied while it shrinks, so that no dark edge appears around the shapes."""
    a = np.clip(alpha, 0, 1)
    h, w = a.shape
    planes = [Image.fromarray((p * 1.0).astype(np.float32), "F").resize((w // SS, h // SS), Image.BOX)
              for p in (rgb[..., 0] * a, rgb[..., 1] * a, rgb[..., 2] * a, a)]
    r, g, b, a = (np.asarray(p, dtype=np.float64) for p in planes)
    out = np.dstack([r, g, b]) / np.maximum(a, 1e-6)[..., None]
    im = Image.fromarray(np.dstack([np.clip(out, 0, 255), a * 255]).round().astype(np.uint8), "RGBA")
    im.save(path, optimize=True)
    print("%-36s %s %d KB" % (os.path.basename(path), im.size, os.path.getsize(path) // 1024))


def brushed(u, y):
    """Light of the metal, 0..1: dark in the middle, with streaks that widen toward the timer."""
    along = np.clip(1 - u / 323, 0, 1)        # 0 at the avatar, 1 at the timer
    v = (y - BAR) / (LINE[0] - BAR)           # 0 at the top of the bar, 1 at its bottom
    light = .50 - .12 * along + .05 * np.cos(v * 5)
    for start, end, w0, w1, power in ((1.06, .74, .05, .19, .62), (.62, .20, .03, .10, .17), (.30, -.10, .05, .16, .20), (.92, .52, .02, .05, .13)):
        line = start + (end - start) * along ** .8
        width = w0 + (w1 - w0) * along
        light += power * np.exp(-((v - line) / width) ** 2) * np.clip(.35 + along * 1.1, 0, 1)
    return np.clip(light * 1.06, .2, 1)


def lime(u):
    """The thin lines: greener at the avatar, yellow at the timer."""
    t = np.clip(1 - u / 323, 0, 1)[..., None]
    return np.array([150, 236, 62.0]) * (1 - t) + np.array([236, 255, 40.0]) * t


def card(u, y):
    rgb, alpha = np.zeros(u.shape + (3,)), np.zeros(u.shape)

    def put(mask, color):
        rgb[mask] = color[mask] if isinstance(color, np.ndarray) and color.ndim == 3 else color
        alpha[mask] = 1

    inner = u < AVATAR[0] + 3
    put(inner & (y >= LINE[1]) & (y < STRIP), (4, 4, 6))
    # the name: white, ending in a slanted edge with soft corners
    edge = NAME[0] + (NAME[1] - NAME[0]) * (y - LINE[1]) / (STRIP - LINE[1])
    strip = rounded(u - edge, y, (0, 400, LINE[1] - .6, STRIP), 2.2) < 0
    shade = 255 - 14 * np.clip((y - LINE[1]) / (STRIP - LINE[1]), 0, 1)[..., None] * np.ones(3)
    put(inner & strip & (y >= LINE[1]), shade)
    lines = ((y >= BAR_TOP) & (y < BAR)) | ((y >= LINE[0]) & (y < LINE[1]))
    put(inner & lines, lime(u))
    # the avatar's frame: a bright ring with a darker edge, open inside
    d = rounded(u, y, AVATAR, 7.4)
    t = np.clip((y - AVATAR[2]) / (AVATAR[3] - AVATAR[2]), 0, 1)[..., None]
    ring = np.array([250, 255, 74.0]) * (1 - t) + np.array([226, 244, 20.0]) * t
    ring = np.where((d > -.7)[..., None], ring * .82, ring)
    hole = d < -2.5
    rgb[hole], alpha[hole] = 0, 0
    put((d < 0) & ~hole, ring)
    return rgb, alpha


def empty(u, y):
    """Dark glass that fades outward, between two thin lines."""
    fade = np.clip((372 - u) / 190, 0, 1) ** 1.2
    v = np.clip((y - BAR_TOP) / (STRIP - BAR_TOP), 0, 1)
    inside = (y >= BAR_TOP) & (y < STRIP)
    lines = inside & ((y < BAR_TOP + 1.6) | (y >= STRIP - 1.6))
    rgb = np.zeros(u.shape + (3,)) + np.array([10, 30, 18.0]) * (1 - v)[..., None] + np.array([3, 9, 6.0]) * v[..., None]
    rgb[lines] = np.array([92, 196, 60.0])
    return rgb, np.where(lines, .75, .72) * inside * fade


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--out", default=os.path.join(os.path.dirname(os.path.abspath(__file__)), ".."))
    a = ap.parse_args()
    folder = os.path.join(a.out, "Graphics", "UI")
    os.makedirs(folder, exist_ok=True)
    u, y = grid()
    bar = (y >= BAR - .4) & (y < LINE[0] + .4) & (u < AVATAR[0] + 3)
    save(brushed(u, y)[..., None] * np.full(3, 255.0), bar.astype(np.float64), os.path.join(folder, "Player bar (doubleres).png"))
    save(*card(u, y), os.path.join(folder, "Player card (doubleres).png"))
    save(*empty(u, y), os.path.join(folder, "Player empty (doubleres).png"))


if __name__ == "__main__":
    main()
