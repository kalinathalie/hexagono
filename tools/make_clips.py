#!/usr/bin/env python3
"""Light copies of the songs' preview videos for the song select.

OutFox opens the preview video in the thread that draws. The original previews are up to 60 MB,
in old formats that need the first megabytes and the end of the file before they play: from an SD
card that freezes the song select for 0.1 to 0.6 s on every song not seen since the boot. These
copies are 616x346, the size they are shown at, in H.264 with the index first: they open with a
few hundred KB, wherever they are, and take less of the processor. The originals are not touched,
and the theme uses them when a copy is missing.

Output: Thumbs/_clips/<pack>/<song>.mp4, about 1 MB each.

Usage (on the machine that runs OutFox; needs ffmpeg; about 80 minutes for 1,500 songs on a Pi 5):
    python3 tools/make_clips.py                      # ~/.project-outfox/Songs -> ./Thumbs/_clips
    python3 tools/make_clips.py --songs DIR --out DIR --force --jobs 2
Only copies that are missing or older than their video are made; it can be stopped and resumed.
"""
import argparse
import os
import subprocess
import sys
from concurrent.futures import ThreadPoolExecutor

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from make_thumbs import STRIP, preview_video, up_to_date  # noqa: E402  (same folder)

# the frame rate first: half of the frames of a 60 FPS video need no scaling
FILTER = ("fps=fps='min(30,source_fps)',scale=%d:%d:force_original_aspect_ratio=increase:flags=bicubic,"
          "crop=%d:%d,format=yuv420p" % (STRIP + STRIP))


def command(src, out):
    return ["ffmpeg", "-v", "error", "-nostdin", "-y", "-i", src, "-an", "-sn", "-vf", FILTER,
            "-c:v", "libx264", "-preset", "veryfast", "-crf", "25", "-g", "30", "-movflags", "+faststart", "-f", "mp4", out]


def make_clip(folder, out, force=False):
    """"none" without a preview video, "kept", "clip", or "error" (the original keeps being used)."""
    src = preview_video(folder)
    if not src:
        return "none"
    if up_to_date(out, [src], force):
        return "kept"
    os.makedirs(os.path.dirname(out), exist_ok=True)
    part = out + ".part"                       # a stopped run never leaves half a clip in place
    r = subprocess.run(command(src, part), capture_output=True, text=True)
    if r.returncode != 0 or not os.path.exists(part) or os.path.getsize(part) < 2000:
        if os.path.exists(part):
            os.remove(part)
        print("skip", src, r.stderr.strip()[:160], file=sys.stderr)
        return "error"
    os.replace(part, out)
    return "clip"


def songs(root):
    """(folder, pack, song), newest pack first: the packs are numbered in release order."""
    for pack in sorted(os.listdir(root), reverse=True):
        pdir = os.path.join(root, pack)
        if os.path.isdir(pdir):
            for song in sorted(os.listdir(pdir)):
                if os.path.isdir(os.path.join(pdir, song)):
                    yield os.path.join(pdir, song), pack, song


def main():
    here = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
    ap = argparse.ArgumentParser(description=__doc__.split("\n")[0])
    ap.add_argument("--songs", action="append", help="songs folder (repeatable), default ~/.project-outfox/Songs")
    ap.add_argument("--out", default=os.path.join(here, "Thumbs", "_clips"), help="output folder, default <theme>/Thumbs/_clips")
    ap.add_argument("--jobs", type=int, default=2, help="videos at a time, default 2")
    ap.add_argument("--cores", type=int, default=2, help="processor cores to use, 0 for all; default 2: on a Pi 5, all of them "
                    "reach its temperature limit and are no faster")
    ap.add_argument("--force", action="store_true", help="make every copy again")
    a = ap.parse_args()
    if a.cores > 0 and hasattr(os, "sched_setaffinity"):        # ffmpeg inherits it
        os.sched_setaffinity(0, sorted(os.sched_getaffinity(0))[:a.cores])
    counts = {}
    with ThreadPoolExecutor(a.jobs) as pool:
        work = [pool.submit(make_clip, d, os.path.join(a.out, pack, song + ".mp4"), a.force)
                for root in (a.songs or [os.path.expanduser("~/.project-outfox/Songs")]) for d, pack, song in songs(root)]
        for i, w in enumerate(work, 1):
            r = w.result()
            counts[r] = counts.get(r, 0) + 1
            if i % 100 == 0:
                print("%d/%d" % (i, len(work)), flush=True)
    print("clips: " + " ".join("%s=%d" % kv for kv in sorted(counts.items())))


if __name__ == "__main__":
    main()
