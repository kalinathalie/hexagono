"""Tests for tools/make_thumbs.py: the wheel thumbnail, the preview strip of songs without a
preview video and the screen-size copy of oversized backgrounds.
Run: python pi/tests/test_thumbs.py"""
import os
import sys
import tempfile

from PIL import Image

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, os.path.join(HERE, "..", "..", "tools"))
import make_thumbs as mt  # noqa: E402

failures = 0


def check(cond, msg):
    global failures
    print(("ok   " if cond else "FAIL ") + msg)
    failures += 0 if cond else 1


def song(root, name, tags, files):
    d = os.path.join(root, name)
    os.makedirs(d)
    with open(os.path.join(d, "chart.ssc"), "w", encoding="utf-8") as f:
        f.write("".join("#%s:%s;\n" % kv for kv in tags.items()))
    for f, size in files.items():
        p = os.path.join(d, f)
        if size:
            Image.new("RGB", size, (200, 30, 30) if "P" in f else (30, 30, 200)).save(p)
        else:
            open(p, "wb").write(b"x")
    return d


def size(p):
    with Image.open(p) as im:
        return im.size


with tempfile.TemporaryDirectory() as t:
    out = os.path.join(t, "out.jpg")

    d = song(t, "video", {"PREVIEWVID": "a_P.mpg", "BACKGROUND": "bg.png"}, {"a_P.mpg": None, "bg.png": (640, 480)})
    check(mt.make_strip(d, out, False) == "video" and not os.path.exists(out), "a preview video needs no strip")

    d = song(t, "image", {"PREVIEWVID": "P.png", "BACKGROUND": "bg.png"}, {"P.png": (3840, 2160), "bg.png": (640, 480)})
    check(mt.make_strip(d, out, False) == "strip" and size(out) == mt.STRIP, "a preview that is an image becomes a strip")
    with Image.open(out) as im:
        check(im.getpixel((10, 10))[0] > 150, "made from the preview image, not from the background")
    check(mt.make_strip(d, out, False) == "kept", "not made again while the source is older")
    check(mt.make_strip(d, out, True) == "strip", "--force makes it again")
    os.remove(out)

    d = song(t, "missing", {"PREVIEWVID": "gone_P.mpg", "BACKGROUND": "BG.PNG"}, {"bg.png": (1280, 720)})
    check(mt.make_strip(d, out, False) == "strip" and size(out) == mt.STRIP, "a missing preview falls back to the background")
    os.remove(out)

    d = song(t, "elsewhere", {"PREVIEWVID": "SongMovies/a.mpg", "BACKGROUND": "bg.png"}, {"a.mpg": None, "bg.png": (1280, 720)})
    check(mt.make_strip(d, out, False) == "strip", "a preview in a folder that is not there does not play, even with a file of that name beside the chart")
    os.remove(out)

    d = song(t, "bare", {}, {})
    check(mt.make_strip(d, out, False) == "none" and not os.path.exists(out), "no image at all: no strip")

    d = song(t, "huge", {"BACKGROUND": "bg.png"}, {"bg.png": (3840, 2160)})
    check(mt.make_art(d, out, False) == "art" and size(out) == (1280, 720), "a 4K background gets a 1280x720 copy")
    os.remove(out)
    d = song(t, "tall", {"BACKGROUND": "bg.png"}, {"bg.png": (2000, 2000)})
    check(mt.make_art(d, out, False) == "art" and size(out) == (720, 720), "the copy keeps the shape")
    os.remove(out)
    d = song(t, "small", {"BACKGROUND": "bg.png"}, {"bg.png": (1280, 720)})
    check(mt.make_art(d, out, False) == "small" and not os.path.exists(out), "a screen-size background is used as it is")

print("all passed" if failures == 0 else "%d failed" % failures)
sys.exit(1 if failures else 0)
