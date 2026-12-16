#!/usr/bin/env python3
"""Rebuild the Season 1 montage and its separate BGM with FFmpeg."""

import argparse
from pathlib import Path
import subprocess


ROOT = Path(__file__).resolve().parents[1]
VIDEO_DIR = ROOT / "assets/video"
FPS = 24
DISSOLVE = 10 / FPS

# Case, clip, source in (seconds), length (frames), left edge of the 4:3 crop.
SHOTS = [
    (1, 15, 0.4, 84, 170),   # Stairwell door
    (1, 13, 1.3, 82, 205),   # The look into the lobby camera
    (7, 12, 3.2, 91, 125),   # Candy by the mailboxes
    (10, 10, 2.2, 77, 270),  # Road reflection and the bus shelter
    (10, 11, 1.4, 89, 175),  # The elevator opens on the third floor
    (10, 12, 0.0, 180, 0),   # The residents go inside 301
]


def render_montage(ffmpeg: str) -> None:
    inputs = []
    filters = []
    for index, (case, clip, start, frames, left) in enumerate(SHOTS):
        inputs += [
            "-ss", str(start), "-t", str((frames + 2) / FPS),
            "-i", str(VIDEO_DIR / f"case{case:02d}/clip_{clip:02d}.ogv"),
        ]
        filters.append(
            f"[{index}:v]crop=960:720:{left}:0,scale=1920:1440,"
            f"zoompan=z='1+0.032*on/{frames}':x='iw/2-iw/zoom/2':"
            f"y='ih/2-ih/zoom/2':d=1:s=768x576:fps={FPS},"
            f"trim=end_frame={frames},setsar=1,format=yuv444p[v{index}]"
        )
    elapsed = SHOTS[0][3] / FPS
    previous = "v0"
    for index, (_, _, _, frames, _) in enumerate(SHOTS[1:], 1):
        output = f"mix{index}"
        elapsed -= DISSOLVE
        filters.append(
            f"[{previous}][v{index}]xfade=transition=fade:"
            f"duration={DISSOLVE:.6f}:offset={elapsed:.6f}[{output}]"
        )
        elapsed += frames / FPS
        previous = output
    hold = 2.6
    elapsed += hold
    filters.append(
        f"[{previous}]tpad=stop_mode=clone:stop_duration={hold},vignette=PI/10,fade=t=in:d=0.7,"
        f"fade=t=out:st={elapsed - 1.7:.6f}:d=1.65,format=yuv420p[out]"
    )
    subprocess.run([
        ffmpeg, "-y", "-v", "error", "-filter_complex_threads", "1", *inputs,
        "-filter_complex", ";".join(filters), "-map", "[out]", "-an",
        "-c:v", "libtheora", "-q:v", "7", str(VIDEO_DIR / "season01_ending.ogv"),
    ], check=True)


def render_music(ffmpeg: str, source: Path) -> None:
    subprocess.run([
        ffmpeg, "-y", "-v", "error", "-i", str(source), "-map", "0:a:0",
        "-map_metadata", "-1", "-t", "35.0",
        "-af", "afade=t=in:d=0.12,afade=t=out:st=30.85:d=4.15",
        "-c:a", "libvorbis", "-q:a", "6", str(ROOT / "assets/audio/bgm/ending.ogg"),
    ], check=True)


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("music", type=Path, help="Original The Case File audio")
    parser.add_argument("--ffmpeg", default="ffmpeg")
    args = parser.parse_args()
    render_montage(args.ffmpeg)
    render_music(args.ffmpeg, args.music)
