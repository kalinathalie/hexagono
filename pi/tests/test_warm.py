"""Tests for outfox-warm: what it reads, in which order, and when it stops.
Run: python pi/tests/test_warm.py"""
import importlib.util
import os
import sys
import tempfile
from importlib.machinery import SourceFileLoader

HERE = os.path.dirname(os.path.abspath(__file__))
loader = SourceFileLoader("outfox_warm", os.path.join(HERE, "..", "config", "bin", "outfox-warm"))
spec = importlib.util.spec_from_loader("outfox_warm", loader)
w = importlib.util.module_from_spec(spec)
spec.loader.exec_module(w)

failures = 0


def check(cond, msg):
    global failures
    print(("ok   " if cond else "FAIL ") + msg)
    failures += 0 if cond else 1


def put(root, path, size):
    p = os.path.join(root, *path.split("/"))
    os.makedirs(os.path.dirname(p), exist_ok=True)
    with open(p, "wb") as f:
        f.write(b"x" * size)


with tempfile.TemporaryDirectory() as d:
    t = os.path.join(d, "Themes", "Infinitesimal")
    put(d, "Cache/Image.db", 1000)
    put(t, "Thumbs/01/a.jpg", 100)
    put(t, "Thumbs/_strips/01/a.jpg", 100)
    put(t, "Graphics/x.png", 100)
    put(d, "Songs/01 - OLD/a/a_P.mpg", 5000)
    put(d, "Songs/17 - NEW/b/b_P.MPG", 5000)
    put(d, "Songs/17 - NEW/b/b.mp3", 9000)
    put(d, "Songs/17 - NEW/b/BGA.mp4", 9000)

    names = [os.path.basename(p) for p in w.previews(d)]
    check(names == ["b_P.MPG", "a_P.mpg"], "only preview videos, newest pack first: %s" % names)
    w.WHOLE, w.HEAD, w.TAIL = 4000, 2000, 500
    check(w.warm(1 << 30, d, t) == [1300, 5000], "small files whole, the head and the tail of each preview")
    check(w.warm(1 << 30, d, t, only_small=True) == [1300, 0], "the repeat leaves the previews out")
    check(w.warm(1000, d, t) == [1000, 0], "stops when the budget is spent")
    check(w.warm(3800, d, t) == [1300, 2500], "the newest pack is what fits")
    w.WHOLE = 6000
    check(w.warm(1 << 30, d, t) == [1300, 10000], "a small preview is read whole: opening it reads most of it")

    w.CLIP_HEAD = 300
    put(t, "Thumbs/_clips/17 - NEW/b.mp4", 900)
    names = [os.path.basename(p) for p in w.previews(d, t)]
    check(names == ["b.mp4", "a_P.mpg"], "the light copy stands for its preview: %s" % names)
    check(w.warm(1 << 30, d, t) == [1300, 5300], "only the head of a copy, and the copies are not among the small files")
    check(w.read(os.path.join(d, "missing")) == 0, "a file that is gone is skipped")
    m = os.path.join(d, "meminfo")
    with open(m, "w") as f:
        f.write("MemTotal:  8000000 kB\nMemAvailable:    6000 kB\n")
    check(w.available(m) == 6000 * 1024, "free memory in bytes")
    check(list(w.previews(os.path.join(d, "nowhere"))) == [], "no songs folder yet")

if sys.platform.startswith("linux"):
    with tempfile.TemporaryDirectory() as d:
        lock = os.path.join(d, "l")
        first = w.only_one(lock)
        check(first is not None and w.only_one(lock) is None, "a second one gives up while the first runs")
        first.close()
        check(w.only_one(lock) is not None, "free again once the first ends")

print("all passed" if failures == 0 else "%d failed" % failures)
sys.exit(1 if failures else 0)
