#!/usr/bin/env python3
"""Lighter copies of OutFox's own noteskins whose arrows are drawn from huge textures.

OutFox's "default" noteskin, the one guests play with, draws 96-pixel arrows from 512-pixel
ones. Without mipmaps the Pi's GPU reads far more texture than it shows: in busy charts it was
at 93 to 98% and the game fell to 55 FPS. The copy has the same files with each image at twice
its drawn size (the "(res WxH)" in its name), so it looks the same and costs a fraction.
It goes in the user's NoteSkins folder under the same name, which OutFox prefers over its own;
OutFox's files are not touched. Delete the folder to go back.

Usage: python3 light_noteskins.py OUTFOX_PUMP_NOTESKINS USER_PUMP_NOTESKINS
A noteskin the user already has under that name is left alone, unless this script made it.
"""
import os
import re
import shutil
import sys

from PIL import Image

MARK = "made by hexagono light_noteskins.txt"
RES = re.compile(r"\(re[sx] (\d+)x(\d+)\)", re.I)
TIMES = 2          # texture pixels per drawn pixel, at the noteskin's own size
HEAVY = 3          # worth a copy from this many times on


def target(name, size):
    """The lighter size of an image, or None when it is fine as it is."""
    m = RES.search(name)
    if not m:
        return None
    w, h = int(m.group(1)) * TIMES, int(m.group(2)) * TIMES
    return (w, h) if size[0] > w and size[1] > h else None


def is_heavy(folder):
    for f in os.listdir(folder):
        m = RES.search(f)
        if m and f.lower().endswith(".png") and "tap note" in f.lower():
            with Image.open(os.path.join(folder, f)) as im:
                if im.size[0] >= int(m.group(1)) * HEAVY:
                    return True
    return False


def make(src, dst):
    """Copies a noteskin with lighter images; returns how many shrank."""
    part = dst + ".part"
    shutil.rmtree(part, ignore_errors=True)
    os.makedirs(part)
    shrunk = 0
    for f in sorted(os.listdir(src)):
        s, d = os.path.join(src, f), os.path.join(part, f)
        if os.path.isdir(s):
            shutil.copytree(s, d)
            continue
        size = None
        if f.lower().endswith(".png"):
            with Image.open(s) as im:
                size = target(f, im.size)
                if size:
                    im.convert("RGBA").resize(size, Image.LANCZOS).save(d, optimize=True)
                    shrunk += 1
        if not size:
            shutil.copy2(s, d)
    with open(os.path.join(part, MARK), "w") as h:
        h.write(src + "\n")
    shutil.rmtree(dst, ignore_errors=True)
    os.rename(part, dst)
    return shrunk


def main(src_root, dst_root):
    for name in sorted(os.listdir(src_root)):
        src, dst = os.path.join(src_root, name), os.path.join(dst_root, name)
        if not os.path.isdir(src) or not is_heavy(src):
            continue
        if os.path.exists(dst) and not os.path.exists(os.path.join(dst, MARK)):
            print("%s: you have your own, left alone" % name)
            continue
        if os.path.exists(dst) and os.path.getmtime(os.path.join(dst, MARK)) >= os.path.getmtime(src):
            print("%s: already there" % name)
            continue
        print("%s: %d images made lighter" % (name, make(src, dst)))


if __name__ == "__main__":
    if len(sys.argv) != 3:
        sys.exit(__doc__)
    os.makedirs(sys.argv[2], exist_ok=True)
    main(sys.argv[1], sys.argv[2])
