"""Tests for tools/make_voices.py: the announcer's lines of the song packs, trimmed and equally loud.
Needs ffmpeg and numpy; skipped without them. Run: python pi/tests/test_voices.py"""
import os
import shutil
import subprocess
import sys
import tempfile

HERE = os.path.dirname(os.path.abspath(__file__))
TOOL = os.path.join(HERE, "..", "..", "tools", "make_voices.py")
failures = 0


def check(cond, msg):
    global failures
    print(("ok   " if cond else "FAIL ") + msg)
    failures += 0 if cond else 1


try:
    import numpy as np
except ImportError:
    np = None
if not (np and shutil.which("ffmpeg")):
    print("all passed (skipped: no ffmpeg or numpy)")
    sys.exit(0)
sys.path.insert(0, os.path.dirname(TOOL))
import make_voices as mv  # noqa: E402


def line(volume, before=.5, after=1.0):
    """A second of two syllables, the second quieter, between two silences."""
    t = np.arange(mv.R // 2) / mv.R
    s = np.sin(2 * np.pi * 250 * t) * np.sin(np.pi * t / .5) ** .3
    return np.concatenate([np.zeros(int(before * mv.R)), s * volume, s * volume * .4, np.zeros(int(after * mv.R))]).astype(np.float32)


loud, quiet = mv.treat(line(.9)), mv.treat(line(.1))
check(abs(mv.speech(loud).mean() - mv.speech(quiet).mean()) < 1, "a loud and a quiet recording end equally loud")
check(.95 < len(quiet) / mv.R < 1.25, "the silence around the line is cut (%.2f s)" % (len(quiet) / mv.R))
check(np.abs(loud).max() <= .9 and np.abs(quiet).max() <= .9, "the peaks stay under -0.9 dB")
half = len(quiet) // 2
check(np.abs(quiet[half:]).max() > .5 * np.abs(quiet[:half]).max(), "a syllable that falls is brought up")

with tempfile.TemporaryDirectory() as t:
    songs, out = os.path.join(t, "Songs"), os.path.join(t, "out")
    mv.write(os.path.join(songs, "14 - XX", "info", "Sound.ogg"), line(.3))
    os.makedirs(os.path.join(songs, "15 - NONE", "song"))
    os.makedirs(os.path.join(songs, "16 - BAD", "info"))
    with open(os.path.join(songs, "16 - BAD", "info", "sound.mp3"), "wb") as f:
        f.write(b"not a sound")
    run = lambda *a: subprocess.run([sys.executable, TOOL, "--songs", songs, "--out", out, *a], capture_output=True, text=True)
    r = run()
    check(r.returncode == 0 and os.listdir(out) == ["14 - XX.ogg"], "one copy per pack with a readable line: %s %s" % (os.listdir(out), r.stderr[-120:]))
    check("skip" in r.stderr, "a broken file is reported and skipped")
    check("voice" not in run().stdout and "voice" in run("--force").stdout, "made once, again with --force")
    check(mv.info_sound(os.path.join(songs, "15 - NONE")) is None, "a pack without a line")

print("all passed" if failures == 0 else "%d failed" % failures)
sys.exit(1 if failures else 0)
