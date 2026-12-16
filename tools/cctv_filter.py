#!/usr/bin/env python3
"""Turn a raw Veo clip (.mp4) into a game-ready CCTV clip (.ogv, Theora + Vorbis).

Godot 4's VideoStreamPlayer only plays Ogg Theora, so every clip goes through this.
Look: desaturated, slight green, grain, vignette, soft low-bitrate feel.
Timestamp / camera name are NOT burned in; the game draws them (ClipPlayer).

Usage:
  python tools/cctv_filter.py raw/clip_05.mp4 assets/video/case01/clip_05.ogv
  python tools/cctv_filter.py --batch assets/raw/case01 assets/video/case01
      (batch: every *.mp4 in the input folder -> same name .ogv)

Needs ffmpeg with libtheora + libvorbis on PATH (Windows: winget install Gyan.FFmpeg).
"""
import argparse
import pathlib
import shutil
import subprocess
import sys

VIDEO_FILTER = ",".join([
    "scale=1280:720:force_original_aspect_ratio=increase",
    "crop=1280:720",
    "fps=24",
    "eq=saturation=0.55:contrast=1.08:brightness=-0.02",
    "colorchannelmixer=rr=0.92:gg=1.04:bb=0.90",  # slight green tint
    "scale=640:360",                              # throw away detail...
    "scale=1280:720:flags=neighbor",              # ...and blow it back up (cheap CCTV softness)
    "noise=alls=10:allf=t",
    "vignette=PI/4.5",
])
EXTERIOR_NIGHT_FILTER = VIDEO_FILTER.replace(
    "saturation=0.55:contrast=1.08:brightness=-0.02",
    "saturation=0.80:contrast=1.03:brightness=0.008:gamma=1.10",
).replace("vignette=PI/4.5", "vignette=PI/8")


def convert(
    src: pathlib.Path, dst: pathlib.Path, duration: float | None, quality: int,
    *, room_tone: bool = False, exterior_night: bool = False,
) -> None:
    dst.parent.mkdir(parents=True, exist_ok=True)
    cmd = ["ffmpeg", "-y", "-loglevel", "error", "-i", str(src)]
    if room_tone:
        cmd += [
            "-f", "lavfi", "-i", "anoisesrc=c=brown:a=0.015:r=44100:seed=301",
            "-map", "0:v:0", "-map", "1:a:0", "-shortest",
        ]
    if duration:
        cmd += ["-t", str(duration)]
    cmd += [
        "-vf", EXTERIOR_NIGHT_FILTER if exterior_night else VIDEO_FILTER,
        "-c:v", "libtheora", "-q:v", str(quality),
        "-c:a", "libvorbis", "-q:a", "3", "-ar", "44100", "-ac", "2",
        str(dst),
    ]
    print(" ".join(cmd))
    subprocess.run(cmd, check=True)


def main() -> int:
    p = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    p.add_argument("src")
    p.add_argument("dst")
    p.add_argument("--batch", action="store_true", help="src and dst are folders")
    p.add_argument("--duration", type=float, default=None, help="trim to N seconds")
    p.add_argument("--quality", type=int, default=6, help="theora quality 0-10 (default 6)")
    p.add_argument("--room-tone", action="store_true", help="replace source audio with quiet room tone")
    p.add_argument("--exterior-night", action="store_true", help="retain detail in wide outdoor night footage")
    a = p.parse_args()
    if not shutil.which("ffmpeg"):
        print("ffmpeg not found on PATH", file=sys.stderr)
        return 1
    src, dst = pathlib.Path(a.src), pathlib.Path(a.dst)
    if a.batch:
        files = sorted(src.glob("*.mp4"))
        if not files:
            print(f"no .mp4 files in {src}", file=sys.stderr)
            return 1
        for f in files:
            convert(
                f, dst / (f.stem + ".ogv"), a.duration, a.quality,
                room_tone=a.room_tone, exterior_night=a.exterior_night,
            )
    else:
        convert(
            src, dst, a.duration, a.quality,
            room_tone=a.room_tone, exterior_night=a.exterior_night,
        )
    return 0


if __name__ == "__main__":
    sys.exit(main())
