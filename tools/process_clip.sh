#!/bin/bash
# Veo로 받은 mp4 하나를 게임용 .ogv로 변환하고, 확인용 프레임 띠(strip.png)를 만든다.
# 사용법 (저장소 루트에서): bash tools/process_clip.sh <받은 mp4> <case> <clip id>
#   예: bash tools/process_clip.sh ~/Downloads/video_123.mp4 case04 10
# 결과: assets/raw/<case>/clip_<id>.mp4 (원본, git 제외), assets/video/<case>/clip_<id>.ogv,
#       /tmp/f<case>_<id>/strip.png (0.5/2/4/6/7.5초 프레임)
set -e
cd "$(dirname "$0")/.."
mkdir -p "assets/raw/$2" "assets/video/$2"
cp "$1" "assets/raw/$2/clip_$3.mp4"
python3 tools/cctv_filter.py "assets/raw/$2/clip_$3.mp4" "assets/video/$2/clip_$3.ogv" >/dev/null
d="/tmp/f$2_$3"; mkdir -p "$d"
for t in 0.5 2 4 6 7.5; do
  ffmpeg -v error -y -ss $t -i "assets/raw/$2/clip_$3.mp4" -frames:v 1 -vf scale=320:-1 "$d/$t.png"
done
ffmpeg -v error -y -i "$d/0.5.png" -i "$d/2.png" -i "$d/4.png" -i "$d/6.png" -i "$d/7.5.png" -filter_complex hstack=5 "$d/strip.png"
ffprobe -v error -show_entries format=duration -of csv=p=0 "assets/raw/$2/clip_$3.mp4"
