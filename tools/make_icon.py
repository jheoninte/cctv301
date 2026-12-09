"""Draw the app icon (1024x1024, no alpha, as the App Store requires) and
the boot splash. Usage (repo root): python tools/make_icon.py  (needs Pillow)
"""
import math
import pathlib

from PIL import Image, ImageDraw, ImageFilter, ImageFont

ROOT = pathlib.Path(__file__).resolve().parent.parent
MONO = ROOT / "assets" / "fonts" / "JetBrainsMono-Medium.ttf"
BG = (12, 16, 15)
GREEN = (111, 211, 154)
DIM = (58, 74, 68)
RED = (224, 69, 58)


def rot(points, cx, cy, deg):
    a = math.radians(deg)
    return [(cx + (x - cx) * math.cos(a) - (y - cy) * math.sin(a),
             cy + (x - cx) * math.sin(a) + (y - cy) * math.cos(a)) for x, y in points]


def camera_layer(size):
    s = size / 1024
    img = Image.new("RGBA", (size, size), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    # wall bracket
    d.rectangle([150 * s, 230 * s, 200 * s, 470 * s], fill=DIM)
    d.polygon([(200 * s, 330 * s), (360 * s, 330 * s), (360 * s, 370 * s), (200 * s, 370 * s)], fill=DIM)
    # camera body, tilted down toward the viewer
    cx, cy, ang = 560 * s, 360 * s, 18
    body = [(330 * s, 270 * s), (760 * s, 270 * s), (760 * s, 450 * s), (330 * s, 450 * s)]
    hood = [(300 * s, 245 * s), (800 * s, 245 * s), (800 * s, 285 * s), (300 * s, 285 * s)]
    lens = [(760 * s, 300 * s), (860 * s, 280 * s), (860 * s, 440 * s), (760 * s, 420 * s)]
    for poly, col in ((body, (70, 88, 81)), (hood, (90, 112, 103)), (lens, (40, 52, 48))):
        d.polygon(rot(poly, cx, cy, ang), fill=col)
    # lens glass
    lx, ly = rot([(860 * s, 360 * s)], cx, cy, ang)[0]
    d.ellipse([lx - 52 * s, ly - 70 * s, lx + 22 * s, ly + 70 * s], fill=(18, 26, 24))
    d.ellipse([lx - 30 * s, ly - 40 * s, lx + 8 * s, ly + 40 * s], fill=GREEN)
    # REC light on the body
    rx, ry = rot([(390 * s, 320 * s)], cx, cy, ang)[0]
    d.ellipse([rx - 22 * s, ry - 22 * s, rx + 22 * s, ry + 22 * s], fill=RED)
    return img


def icon(size=1024):
    img = Image.new("RGB", (size, size), BG)
    # faint green glow + scanlines
    glow = Image.new("RGB", (size, size), BG)
    gd = ImageDraw.Draw(glow)
    gd.ellipse([size * 0.1, size * 0.15, size * 0.9, size * 0.95], fill=(22, 40, 32))
    img = Image.blend(img, glow.filter(ImageFilter.GaussianBlur(size // 8)), 1.0)
    d = ImageDraw.Draw(img)
    for y in range(0, size, max(2, size // 256)):
        if (y // max(2, size // 256)) % 2 == 0:
            d.line([(0, y), (size, y)], fill=(0, 0, 0), width=1)
    img = Image.alpha_composite(img.convert("RGBA"), camera_layer(size)).convert("RGB")
    d = ImageDraw.Draw(img)
    font = ImageFont.truetype(str(MONO), int(size * 0.26))
    text = "301"
    w = d.textlength(text, font=font)
    d.text(((size - w) / 2, size * 0.58), text, font=font, fill=GREEN)
    # corner brackets like a camera viewfinder
    m, L, t = size * 0.07, size * 0.12, max(4, size // 64)
    for (x, y, dx, dy) in ((m, m, 1, 1), (size - m, m, -1, 1), (m, size - m, 1, -1), (size - m, size - m, -1, -1)):
        d.line([(x, y), (x + dx * L, y)], fill=GREEN, width=t)
        d.line([(x, y), (x, y + dy * L)], fill=GREEN, width=t)
    return img


def main():
    out = ROOT / "assets" / "icon"
    out.mkdir(parents=True, exist_ok=True)
    # Use the designed artwork when present (art/icon_source.png),
    # otherwise draw the placeholder icon.
    src = ROOT / "art" / "icon_source.png"
    if src.exists():
        big = Image.open(src).convert("RGB").resize((1024, 1024), Image.LANCZOS)
    else:
        big = icon(1024)
    big.save(out / "icon_1024.png")
    big.resize((192, 192), Image.LANCZOS).save(ROOT / "icon.png")
    # splash: icon centered on the game background, portrait
    splash = Image.new("RGB", (720, 1280), BG)
    splash.paste(big.resize((320, 320), Image.LANCZOS), (200, 420))
    splash.save(out / "splash.png")
    print("wrote", out / "icon_1024.png", ROOT / "icon.png", out / "splash.png")


if __name__ == "__main__":
    main()
