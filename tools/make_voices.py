#!/usr/bin/env python3
"""Levels the announcer's lines that come with the song packs (Songs/<pack>/info/sound.*).

The group wheel says the name of the version it stops on. Those recordings differ by 7 dB and some
have seconds of silence; the copies made here are trimmed and equally loud. The packs' files are
not touched, and the theme plays them as they are when a copy is missing.

Output: Thumbs/_voices/<pack>.ogg

Usage (needs ffmpeg and numpy; a few seconds):
    python3 tools/make_voices.py                      # ~/.project-outfox/Songs -> ./Thumbs/_voices
    python3 tools/make_voices.py --songs DIR --out DIR --force
"""
import argparse
import os
import subprocess
import sys

import numpy as np

R = 44100
SOUND_EXT = (".ogg", ".mp3", ".wav")
LEVEL = -11.0      # dB RMS of the spoken part


def levels(a, w=R // 50):
    return np.array([20 * np.log10(np.sqrt(np.mean(a[i:i + w] ** 2)) + 1e-7) for i in range(0, max(1, len(a) - w), w)])


def speech(a):
    db = levels(a); return db[db > db.max() - 25]


def smooth(g, n):
    return np.convolve(np.pad(g, (n, n), mode="edge"), np.ones(2 * n + 1) / (2 * n + 1), "valid")


def treat(a):
    w = R // 50
    loud = np.where(levels(a) > levels(a).max() - 42)[0]
    a = a[max(0, loud[0] * w - w):min(len(a), (loud[-1] + 3) * w)]
    env = np.repeat(levels(a), w); env = np.pad(env, (0, len(a) - len(env)), mode="edge")
    want = speech(a).mean()
    a = a * 10 ** (smooth(np.clip((want - env) * .45, -6, 7) * (env > want - 24), R // 25) / 20)      # slow compressor
    for _ in range(6):                                                    # loudness of the speech, peaks held at -1 dB
        a = a * 10 ** ((LEVEL - 10 * np.log10(np.mean(10 ** (speech(a) / 10)))) / 20)
        a = np.tanh(a / .89 * 1.0) * .89 if np.abs(a).max() > .89 else a
    n = R // 200; a[:n] *= np.linspace(0, 1, n); a[-4 * n:] *= np.linspace(1, 0, 4 * n)
    return a


def read(path):
    """The sound as mono samples, empty when ffmpeg cannot read it."""
    r = subprocess.run(["ffmpeg", "-v", "quiet", "-i", path, "-ac", "1", "-ar", str(R), "-f", "f32le", "-"], capture_output=True)
    return np.frombuffer(r.stdout, np.float32).copy()


def write(path, a):
    os.makedirs(os.path.dirname(path), exist_ok=True)
    subprocess.run(["ffmpeg", "-v", "error", "-y", "-f", "f32le", "-ar", str(R), "-ac", "1", "-i", "-", "-c:a", "libvorbis", "-q:a", "6",
                    "-map_metadata", "-1", path], input=a.astype(np.float32).tobytes(), check=True)


def info_sound(pack):
    """The pack's own line: the first sound in its "info" folder, or None."""
    folder = os.path.join(pack, "info")
    for f in sorted(os.listdir(folder)) if os.path.isdir(folder) else []:
        if f.lower().endswith(SOUND_EXT):
            return os.path.join(folder, f)
    return None


def main():
    here = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
    ap = argparse.ArgumentParser(description=__doc__.split("\n")[0])
    ap.add_argument("--songs", action="append", help="songs folder (repeatable), default ~/.project-outfox/Songs")
    ap.add_argument("--out", default=os.path.join(here, "Thumbs", "_voices"), help="output folder, default <theme>/Thumbs/_voices")
    ap.add_argument("--force", action="store_true", help="make every copy again")
    a = ap.parse_args()
    for root in a.songs or [os.path.expanduser("~/.project-outfox/Songs")]:
        for pack in sorted(os.listdir(root)):
            src, out = info_sound(os.path.join(root, pack)), os.path.join(a.out, pack + ".ogg")
            if not src or (not a.force and os.path.exists(out) and os.path.getmtime(out) >= os.path.getmtime(src)):
                continue
            sound = read(src)
            if len(sound) < R // 5 or np.abs(sound).max() < .01:
                print("skip", src, file=sys.stderr)
                continue
            write(out, treat(sound))
            print("voice:", pack)


if __name__ == "__main__":
    main()
