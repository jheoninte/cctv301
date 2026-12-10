#!/usr/bin/env python3
"""Build App Store screenshots (6.9", 1320x2868) from smoke-test captures.

1. Capture raw screens at the store size:
   xvfb-run -a -s "-screen 0 1400x3000x24" godot --path . --rendering-driver opengl3 \
       --resolution 1320x2868 -- --smoke --shots=/tmp/ss69
2. python3 tools/make_store_shots.py /tmp/ss69 <out_dir> --font <ShipporiMinchoB1.ttf>

Each output is a caption in mincho over a framed, scaled-down game screen.
The IAP review screenshot is the raw case-select screen (store_iap_review.png).
"""
import argparse
import os
import shutil

from PIL import Image, ImageDraw, ImageFilter, ImageFont

W, H = 1320, 2868
BG = (7, 9, 10)
INK = (232, 226, 210)
RED = (214, 64, 56)
DIM = (120, 140, 130)

# (raw shot, caption lines, red word index or -1, tag line)
SHOTS = [
    ("1_title", ["防犯カメラの映像だけが、", "真相を知っている。"], "映像解析ミステリー"),
    ("0b_prologue_look", ["その夜、映像の中の誰かが", "こちらを、見た。"], "PROLOGUE"),
    ("3_investigation", ["3台のカメラ、6つの時間。", "異変をマークして証拠に。"], "INVESTIGATION"),
    ("3b_clue_detail", ["小さな違和感が、", "やがて一本の線になる。"], "EVIDENCE"),
    ("4_report", ["集めた証拠で、", "報告書に真相を書け。"], "REPORT"),
    ("6a_recap_stamp", ["すべてがつながる瞬間、", "事件は解決する。"], "SOLVED"),
    ("1b_cases", ["日常に潜む4つの事件。", "あなたの目が頼りだ。"], "CASE FILES"),
]


def fit_font(path, size):
    return ImageFont.truetype(path, size)


def make(raw_dir, out_dir, font_path, i, shot, lines, tag):
    src = Image.open(os.path.join(raw_dir, shot + ".png")).convert("RGB")
    canvas = Image.new("RGB", (W, H), BG)
    d = ImageDraw.Draw(canvas)

    # faint scanlines across the whole canvas
    for y in range(0, H, 4):
        d.line([(0, y), (W, y)], fill=(11, 14, 15))

    tag_font = fit_font(font_path, 40)
    cap_font = fit_font(font_path, 92)
    top = 210
    tw = d.textlength(tag, font=tag_font)
    d.text(((W - tw) / 2, top), tag, font=tag_font, fill=DIM)
    y = top + 110
    for n, line in enumerate(lines):
        lw = d.textlength(line, font=cap_font)
        color = RED if (n == len(lines) - 1 and shot == "0b_prologue_look") else INK
        d.text(((W - lw) / 2, y), line, font=cap_font, fill=color)
        y += 140

    # game screen: scale to fit the rest, keep phone aspect, crop the empty bottom
    scale = 0.74
    sw, sh = int(W * scale), int(H * scale)
    screen = src.resize((sw, sh), Image.LANCZOS)
    x0 = (W - sw) // 2
    y0 = y + 90
    avail = H - y0
    if sh > avail:
        screen = screen.crop((0, 0, sw, avail))
    # shadow + thin frame
    shadow = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    sd = ImageDraw.Draw(shadow)
    sd.rounded_rectangle([x0 - 6, y0 - 6, x0 + sw + 6, H + 40], 48, fill=(0, 0, 0, 200))
    shadow = shadow.filter(ImageFilter.GaussianBlur(24))
    canvas.paste(shadow, (0, 0), shadow)
    mask = Image.new("L", screen.size, 0)
    ImageDraw.Draw(mask).rounded_rectangle([0, 0, screen.size[0], screen.size[1] + 60], 44, fill=255)
    canvas.paste(screen, (x0, y0), mask)
    d = ImageDraw.Draw(canvas)
    d.rounded_rectangle([x0 - 3, y0 - 3, x0 + sw + 3, H + 60], 47, outline=(52, 60, 58), width=3)

    name = "store_%02d_%s.png" % (i + 1, shot)
    canvas.save(os.path.join(out_dir, name))
    return name


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("raw_dir")
    ap.add_argument("out_dir")
    ap.add_argument("--font", required=True)
    a = ap.parse_args()
    os.makedirs(a.out_dir, exist_ok=True)
    for i, (shot, lines, tag) in enumerate(SHOTS):
        print(make(a.raw_dir, a.out_dir, a.font, i, shot, lines, tag))
    shutil.copy(os.path.join(a.raw_dir, "1b_cases.png"), os.path.join(a.out_dir, "store_iap_review.png"))
    print("store_iap_review.png")


if __name__ == "__main__":
    main()
