"""Tests for pi/assets/light_noteskins.py. Run: python pi/tests/test_light_noteskins.py"""
import os
import sys
import tempfile

from PIL import Image

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, os.path.join(HERE, "..", "assets"))
import light_noteskins as ln  # noqa: E402

failures = 0


def check(cond, msg):
    global failures
    print(("ok   " if cond else "FAIL ") + msg)
    failures += 0 if cond else 1


def skin(root, name, files):
    d = os.path.join(root, name)
    os.makedirs(d)
    for f, size in files.items():
        if size:
            Image.new("RGBA", size, (255, 0, 0, 255)).save(os.path.join(d, f))
        else:
            open(os.path.join(d, f), "w").write("x")
    return d


def size(*p):
    with Image.open(os.path.join(*p)) as im:
        return im.size


check(ln.target("Center Tap Note 3x2 (res 192x128).png", (1536, 1024)) == (384, 256), "twice the drawn size, all frames")
check(ln.target("Center Tap Lift (rex 64x64).png", (64, 64)) is None, "an image already small stays, even with OutFox's typo")
check(ln.target("_flash (doubleres).png", (256, 256)) is None, "no drawn size in the name: left as it is")

with tempfile.TemporaryDirectory() as t:
    src, dst = os.path.join(t, "src"), os.path.join(t, "dst")
    os.makedirs(dst)
    heavy = {"UpLeft Tap Note 3x2 (res 192x128).png": (1536, 1024), "Glow (doubleres).png": (256, 256), "NoteSkin.lua": None, "metrics.ini": None}
    skin(src, "default", heavy)
    skin(src, "rhythm", {"UpLeft Tap Note 3x2 (res 192x128).png": (384, 256)})
    skin(src, "mine", heavy)
    skin(dst, "mine", {"NoteSkin.lua": None})
    ln.main(src, dst)
    check(size(dst, "default", "UpLeft Tap Note 3x2 (res 192x128).png") == (384, 256), "the arrows shrink")
    check(size(dst, "default", "Glow (doubleres).png") == (256, 256) and os.path.exists(os.path.join(dst, "default", "NoteSkin.lua")), "the rest is copied")
    check(not os.path.exists(os.path.join(dst, "rhythm")), "a light noteskin needs no copy")
    check(os.listdir(os.path.join(dst, "mine")) == ["NoteSkin.lua"], "the user's own noteskin of that name is left alone")
    check(size(src, "default", "UpLeft Tap Note 3x2 (res 192x128).png") == (1536, 1024), "OutFox's files are not touched")
    before = os.path.getmtime(os.path.join(dst, "default", ln.MARK))
    ln.main(src, dst)
    check(os.path.getmtime(os.path.join(dst, "default", ln.MARK)) == before, "not made again")

print("all passed" if failures == 0 else "%d failed" % failures)
sys.exit(1 if failures else 0)
