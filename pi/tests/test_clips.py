"""Tests for tools/make_clips.py: light copies of the preview videos. Needs ffmpeg; skipped without it.
Run: python pi/tests/test_clips.py"""
import json
import os
import shutil
import subprocess
import sys
import tempfile

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, os.path.join(HERE, "..", "..", "tools"))
import make_clips as mc  # noqa: E402

failures = 0


def check(cond, msg):
    global failures
    print(("ok   " if cond else "FAIL ") + msg)
    failures += 0 if cond else 1


if not (shutil.which("ffmpeg") and shutil.which("ffprobe")):
    print("all passed (skipped: no ffmpeg)")
    sys.exit(0)


def song(root, name, preview, video=None):
    d = os.path.join(root, name)
    os.makedirs(d)
    with open(os.path.join(d, "chart.ssc"), "w") as f:
        f.write("#PREVIEWVID:%s;\n" % preview)
    if video == "broken":
        open(os.path.join(d, preview), "wb").write(b"not a video")
    elif video:
        subprocess.run(["ffmpeg", "-v", "error", "-f", "lavfi", "-i", "testsrc=size=%s:rate=60:duration=1" % video,
                        "-c:v", "mpeg1video", os.path.join(d, preview)], check=True)
    return d


with tempfile.TemporaryDirectory() as t:
    out = os.path.join(t, "out", "pack", "song.mp4")
    d = song(t, "wide", "a_P.mpg", "640x360")
    check(mc.make_clip(d, out) == "clip", "a preview video gets a copy")
    info = json.loads(subprocess.run(["ffprobe", "-v", "error", "-show_streams", "-of", "json", out], capture_output=True, text=True).stdout)["streams"]
    check(len(info) == 1 and info[0]["codec_name"] == "h264" and (info[0]["width"], info[0]["height"]) == mc.STRIP, "H.264 at the size of the strip, no sound")
    check(info[0]["r_frame_rate"] == "30/1" and info[0]["pix_fmt"] == "yuv420p", "at most 30 frames a second, in the format the Pi decodes")
    with open(out, "rb") as f:
        head = f.read(4096)
    check(b"moov" in head, "the index comes first, so it opens without reading the end")
    check(mc.make_clip(d, out) == "kept", "not made again")
    check(mc.make_clip(d, out, True) == "clip", "--force makes it again")
    check(not os.path.exists(out + ".part"), "no half file left")

    sq = os.path.join(t, "out", "pack", "square.mp4")
    check(mc.make_clip(song(t, "square", "s_P.mpg", "320x240"), sq) == "clip", "a 4:3 preview fills the strip")
    bad = os.path.join(t, "out", "pack", "bad.mp4")
    check(mc.make_clip(song(t, "bad", "b_P.mpg", "broken"), bad) == "error" and not os.path.exists(bad), "a broken video is left alone")
    check(mc.make_clip(song(t, "gone", "missing_P.mpg"), bad) == "none", "a missing one too")
    check(mc.make_clip(song(t, "image", "x.png"), bad) == "none", "an image is not a video")
    for p in ("01 - OLD", "17 - NEW"):
        os.makedirs(os.path.join(t, "packs", p, "s"))
    check([p for _, p, _ in mc.songs(os.path.join(t, "packs"))] == ["17 - NEW", "01 - OLD"], "the newest pack first")

print("all passed" if failures == 0 else "%d failed" % failures)
sys.exit(1 if failures else 0)
