#!/usr/bin/env python3
"""Build the investigation-desk background (assets/ui/desk_bg.jpg).

Dark teal desk with a faint blueprint grid, keyframe photos pinned near the
edges, red string between pins, scratches/noise and a strong vignette so the
UI on top stays readable.  Deterministic (fixed seed).

    python3 tools/make_desk_bg.py
"""
import glob
import math
import os
import random

from PIL import Image, ImageDraw, ImageEnhance, ImageFilter, ImageOps

W, H = 1440, 3200
OUT = "assets/ui/desk_bg.jpg"
random.seed(301)


def keyframes():
    fs = sorted(set(glob.glob("assets/keyframes/case0*/*.jpg")))
    return fs


def photo(path, width):
    im = Image.open(path).convert("RGB")
    im = ImageOps.fit(im, (width, int(width * 0.62)))
    im = ImageOps.grayscale(im)
    im = ImageOps.colorize(im, (8, 20, 24), (170, 205, 205))
    im = ImageEnhance.Brightness(im).enhance(0.75)
    pad = int(width * 0.04)
    card = Image.new("RGB", (im.width + pad * 2, im.height + pad * 2 + int(width * 0.12)), (150, 152, 142))
    card.paste(im, (pad, pad))
    d = ImageDraw.Draw(card)
    # handwriting-ish scribble lines on the white strip
    y0 = im.height + pad + int(width * 0.04)
    for i in range(2):
        x = pad + random.randint(0, 30)
        y = y0 + i * int(width * 0.035)
        d.line([(x, y), (x + random.randint(width // 4, width // 2), y + random.randint(-3, 3))], fill=(70, 70, 70), width=3)
    card = card.convert("RGBA")
    return card


def paste_rot(base, card, cx, cy, angle):
    r = card.rotate(angle, expand=True, resample=Image.BICUBIC)
    sh = Image.new("RGBA", r.size, (0, 0, 0, 0))
    sh.paste((0, 0, 0, 170), (0, 0), r.split()[3])
    sh = sh.filter(ImageFilter.GaussianBlur(14))
    base.alpha_composite(sh, (int(cx - r.width / 2 + 10), int(cy - r.height / 2 + 16)))
    base.alpha_composite(r, (int(cx - r.width / 2), int(cy - r.height / 2)))


def pin(d, x, y):
    d.ellipse([x - 13, y - 13, x + 13, y + 13], fill=(150, 20, 24))
    d.ellipse([x - 6, y - 9, x + 2, y - 2], fill=(235, 120, 120))


def main():
    base = Image.new("RGBA", (W, H), (9, 22, 27, 255))
    d = ImageDraw.Draw(base)
    # vertical gradient
    for y in range(H):
        t = y / H
        c = (int(9 + 6 * math.sin(t * 3.1)), int(22 + 8 * math.sin(t * 3.1)), int(27 + 9 * math.sin(t * 3.1)))
        d.line([(0, y), (W, y)], fill=c + (255,))
    # blueprint grid
    for x in range(0, W, 48):
        d.line([(x, 0), (x, H)], fill=(20, 44, 52, 255) if x % 240 else (26, 56, 66, 255), width=1)
    for y in range(0, H, 48):
        d.line([(0, y), (W, y)], fill=(20, 44, 52, 255) if y % 240 else (26, 56, 66, 255), width=1)

    kfs = keyframes()
    random.shuffle(kfs)
    # photos around the edges: (cx, cy, width, angle)
    spots = [
        (60, 150, 420, -8), (1390, 380, 400, 7), (30, 1050, 380, 10), (1420, 1500, 420, -9),
        (40, 2050, 400, -6), (1400, 2450, 380, 8), (300, 3120, 460, 4), (1150, 3110, 440, -5),
        (720, 40, 360, 3),
    ]
    pins = []
    for i, (cx, cy, w, a) in enumerate(spots):
        card = photo(kfs[i % len(kfs)], w)
        paste_rot(base, card, cx, cy, a)
        px = cx + (w * 0.3 if cx < W / 2 else -w * 0.3)
        py = cy - card.height * 0.38
        pins.append((px, py))
    # paper scraps
    for _ in range(4):
        x, y = random.choice([random.randint(-60, 160), random.randint(W - 160, W + 60)]), random.randint(0, H)
        scrap = Image.new("RGBA", (260, 340), (150, 150, 138, 255))
        sd = ImageDraw.Draw(scrap)
        for k in range(10):
            sd.line([(20, 30 + k * 28), (220 - random.randint(0, 80), 30 + k * 28)], fill=(90, 90, 86, 255), width=3)
        scrap = ImageEnhance.Brightness(scrap.convert("RGB")).enhance(0.38).convert("RGBA")
        paste_rot(base, scrap, x, y, random.randint(-20, 20))
    # red string
    order = [0, 8, 1, 3, 2, 4, 5, 7, 6, 4]
    sl = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    sdr = ImageDraw.Draw(sl)
    for a, b in zip(order, order[1:]):
        (x1, y1), (x2, y2) = pins[a], pins[b]
        sdr.line([(x1, y1), (x2, y2)], fill=(185, 28, 34, 210), width=5)
    base.alpha_composite(sl.filter(ImageFilter.GaussianBlur(0.8)))
    d = ImageDraw.Draw(base)
    for p in pins:
        pin(d, *p)

    # darken the centre column where the UI lives, plus vignette
    mask = Image.new("L", (W, H), 0)
    md = ImageDraw.Draw(mask)
    md.rounded_rectangle([170, 120, W - 170, H - 160], 120, fill=215)
    mask = mask.filter(ImageFilter.GaussianBlur(120))
    dark = Image.new("RGBA", (W, H), (6, 15, 19, 255))
    base = Image.composite(dark, base, mask)
    vig = Image.new("L", (W, H), 0)
    ImageDraw.Draw(vig).ellipse([-W * 0.35, -H * 0.15, W * 1.35, H * 1.15], fill=255)
    vig = ImageOps.invert(vig.filter(ImageFilter.GaussianBlur(220)))
    base = Image.composite(Image.new("RGBA", (W, H), (0, 0, 0, 255)), base, vig.point(lambda v: int(v * 0.75)))
    # film noise
    noise = Image.effect_noise((W, H), 24).convert("L")
    base = Image.blend(base.convert("RGB"), Image.merge("RGB", (noise, noise, noise)), 0.035)
    os.makedirs(os.path.dirname(OUT), exist_ok=True)
    base.save(OUT, quality=84, subsampling=2)  # 4:2:0, Godot can't import 4:4:4
    print(OUT, base.size)


if __name__ == "__main__":
    main()
