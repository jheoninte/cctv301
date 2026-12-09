"""Subset the Korean / Chinese fonts used when the game runs in ko, zh_CN, zh_TW.

UI (sans, Noto Sans KR/SC/TC Medium): ASCII, punctuation, a common character
set (all KS X 1001 Hangul / GB2312 level 1 / Big5 level 1) plus every
character of that language in localization/strings.csv.
Story (serif, Noto Serif KR/SC/TC Bold): ASCII, punctuation and only the
characters the language actually uses, so it stays small.
Japanese keeps NotoSansJP-Subset / ShipporiMinchoB1-Subset (tools/subset_font.py).

Download the static TTFs from Google Fonts (fonts.gstatic.com, e.g. via
https://fonts.googleapis.com/css2?family=Noto+Sans+KR:wght@500 with a non-browser
user agent) into one folder named SansKR.ttf, SansSC.ttf, SansTC.ttf,
SerifKR.ttf, SerifSC.ttf, SerifTC.ttf, then (repo root, `pip install fonttools`):
  python tools/subset_l10n_fonts.py path/to/folder
Re-run after changing translations.
"""
import csv
import pathlib
import sys

from fontTools import subset

ROOT = pathlib.Path(__file__).resolve().parent.parent
FONTS = ROOT / "assets" / "fonts"
BASE_RANGES = [(0x20, 0x7E), (0xA0, 0xFF), (0x2000, 0x206F), (0x2190, 0x21FF),
               (0x25A0, 0x26FF), (0x3000, 0x303F), (0xFF00, 0xFFEF)]


def lang_chars(lang: str) -> set[str]:
    chars = set()
    with open(ROOT / "localization" / "strings.csv", encoding="utf-8") as fh:
        for row in csv.DictReader(fh):
            chars |= set(row.get(lang) or "")
    return chars


def common(lang: str) -> set[str]:
    codec, lead, trail = {
        "ko": ("euc_kr", range(0xB0, 0xC9), range(0xA1, 0xFF)),  # 2,350 Hangul
        "zh_CN": ("gb2312", range(0xB0, 0xD8), range(0xA1, 0xFF)),  # level 1, 3,755
        "zh_TW": ("big5", range(0xA4, 0xC7), list(range(0x40, 0x7F)) + list(range(0xA1, 0xFF))),  # level 1, ~5,400
    }[lang]
    out = set()
    for hi in lead:
        for lo in trail:
            try:
                out.add(bytes([hi, lo]).decode(codec))
            except UnicodeDecodeError:
                pass
    return out


def make(src: pathlib.Path, dst: pathlib.Path, chars: set[str]) -> None:
    cps = {c for a, b in BASE_RANGES for c in range(a, b + 1)}
    cps |= {ord(c) for c in chars if len(c) == 1}
    opts = subset.Options()
    opts.layout_features = ["*"]
    opts.name_IDs = ["*"]
    opts.notdef_outline = True
    font = subset.load_font(str(src), opts)
    sub = subset.Subsetter(opts)
    sub.populate(unicodes=sorted(cps))
    sub.subset(font)
    subset.save_font(font, str(dst), opts)
    print(f"{dst.name}: {dst.stat().st_size / 1e6:.2f} MB, {len(cps)} code points")


def main() -> None:
    src = pathlib.Path(sys.argv[1])
    for lang, tag in [("ko", "KR"), ("zh_CN", "SC"), ("zh_TW", "TC")]:
        used = lang_chars(lang)
        make(src / f"Sans{tag}.ttf", FONTS / f"NotoSans{tag}-Subset.ttf", used | common(lang))
        make(src / f"Serif{tag}.ttf", FONTS / f"NotoSerif{tag}-Subset.ttf", used)


if __name__ == "__main__":
    main()
