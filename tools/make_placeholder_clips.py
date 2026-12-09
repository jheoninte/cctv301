#!/usr/bin/env python3
"""Generate placeholder .ogv clips for every clip in a case, to test real video playback
in Godot before the Veo clips exist. Output goes to assets/video/_placeholder/<case>/
(git-ignored). The game prefers real clips in assets/video/<case>/ when present.

Usage (from repo root):
  python tools/make_placeholder_clips.py              # case01
  python tools/make_placeholder_clips.py case02

Each clip: dark noisy frame, a grey box that moves across (shows playback/seek), a
quiet hum, run through the same filter as real clips (tools/cctv_filter.py).
After generating, open the Godot editor once so the .ogv files get imported.
"""
import json
import pathlib
import subprocess
import sys
import tempfile

ROOT = pathlib.Path(__file__).resolve().parent.parent
sys.path.insert(0, str(ROOT / "tools"))
import cctv_filter  # noqa: E402


def main() -> int:
    case_id = sys.argv[1] if len(sys.argv) > 1 else "case01"
    case = json.loads((ROOT / "data" / "cases" / case_id / "case.json").read_text(encoding="utf-8"))
    out_dir = ROOT / "assets" / "video" / "_placeholder" / case_id
    with tempfile.TemporaryDirectory() as tmp:
        for i, clip in enumerate(case["clips"]):
            dur = float(clip.get("duration", 8.0))
            shade = 0x18 + (i % 3) * 6
            raw = pathlib.Path(tmp) / f"clip_{clip['id']}.mp4"
            subprocess.run([
                "ffmpeg", "-y", "-loglevel", "error",
                "-f", "lavfi", "-i", f"color=c=0x{shade:02x}{shade + 8:02x}{shade:02x}:s=1280x720:d={dur}:r=24",
                "-f", "lavfi", "-i", f"color=c=0x8a9a94:s=120x220:d={dur}:r=24",
                "-f", "lavfi", "-i", f"anoisesrc=d={dur}:c=brown:a=0.02",
                "-filter_complex", f"[0][1]overlay=x='100+t*{1000 / dur:.1f}':y=300[v]",
                "-map", "[v]", "-map", "2:a", "-c:v", "libx264", "-pix_fmt", "yuv420p", "-c:a", "aac",
                str(raw),
            ], check=True)
            cctv_filter.convert(raw, out_dir / f"clip_{clip['id']}.ogv", dur, 4)
    print(f"done: {out_dir}")
    return 0


if __name__ == "__main__":
    sys.exit(main())
