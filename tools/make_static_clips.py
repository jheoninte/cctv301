#!/usr/bin/env python3
"""Build the "nothing happens" clips from a camera keyframe instead of generating them with Veo.

Clips with "source": "keyframe" in case.json are made here from
assets/keyframes/<case>/<camera>.(jpg|png) plus a light effect, then run through the
same CCTV filter as Veo clips. Output: assets/video/<case>/clip_<id>.ogv

Effects ("effect" in case.json):
  steady        no change
  dark          lights off: darker frame
  dim_flicker   bulb dims once around the middle
  lights_sweep  lights switch on for a few seconds, then off (someone passing off-screen)
  day           daytime: brighter, flatter, cooler frame

Usage (repo root):  python tools/make_static_clips.py [case01] [--only=10,11]
"""
import json
import pathlib
import subprocess
import sys
import tempfile

ROOT = pathlib.Path(__file__).resolve().parent.parent
sys.path.insert(0, str(ROOT / "tools"))
import cctv_filter  # noqa: E402

EFFECTS = {
    "steady": "eq=brightness=0",
    "dark": "eq=brightness=-0.18:contrast=0.9",
    # brightness dips between 3.6s and 4.4s
    "dim_flicker": "eq=eval=frame:brightness='if(between(t,3.6,4.4),-0.2,0)'",
    # starts dark, lit from 1.5s to 5.5s
    "lights_sweep": "eq=eval=frame:brightness='if(between(t,1.5,5.5),0,-0.2)'",
    "day": "eq=brightness=0.10:contrast=0.85:gamma=1.35:saturation=0.8",
}


def keyframe(case_id: str, camera: str) -> pathlib.Path:
    for ext in ("jpg", "png", "webp"):
        p = ROOT / "assets" / "keyframes" / case_id / f"{camera}.{ext}"
        if p.exists():
            return p
    raise FileNotFoundError(f"no keyframe for {case_id}/{camera}")


def main() -> int:
    args = [a for a in sys.argv[1:] if not a.startswith("--only=")]
    only = [a.split("=", 1)[1].split(",") for a in sys.argv[1:] if a.startswith("--only=")]
    case_id = args[0] if args else "case01"
    case = json.loads((ROOT / "data" / "cases" / case_id / "case.json").read_text(encoding="utf-8"))
    out_dir = ROOT / "assets" / "video" / case_id
    with tempfile.TemporaryDirectory() as tmp:
        for clip in case["clips"]:
            if clip.get("source") != "keyframe":
                continue
            if only and clip["id"] not in only[0]:
                continue
            dur = float(clip.get("duration", 8.0))
            effect = EFFECTS[clip.get("effect", "steady")]
            raw = pathlib.Path(tmp) / f"clip_{clip['id']}.mp4"
            subprocess.run([
                "ffmpeg", "-y", "-loglevel", "error",
                "-loop", "1", "-framerate", "24", "-i", str(keyframe(case_id, clip["camera"])),
                "-f", "lavfi", "-i", f"anoisesrc=d={dur}:c=brown:a=0.015",
                "-t", str(dur), "-vf", effect + ",scale=trunc(iw/2)*2:trunc(ih/2)*2,format=yuv420p",
                "-c:v", "libx264", "-c:a", "aac", "-shortest", str(raw),
            ], check=True)
            cctv_filter.convert(raw, out_dir / f"clip_{clip['id']}.ogv", dur, 6)
    print(f"done: {out_dir}")
    return 0


if __name__ == "__main__":
    sys.exit(main())
