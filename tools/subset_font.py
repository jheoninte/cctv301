"""Subset Noto Sans JP for the game (keeps the variable weight axis).

The full font is ~9.6 MB. This keeps ASCII/Latin-1, punctuation, kana,
full-width forms, all JIS X 0208 kanji (~6,300) and every character used in
data/ and scripts/, which brings it to ~4 MB.

Usage (repo root, needs `pip install fonttools`):
  python tools/subset_font.py path/to/NotoSansJP[wght].ttf
Writes assets/fonts/NotoSansJP-Subset.ttf. Re-run after adding a case that
uses rare kanji.
"""
import pathlib
import sys

from fontTools import subset

ROOT = pathlib.Path(__file__).resolve().parent.parent
OUT = ROOT / "assets" / "fonts" / "NotoSansJP-Subset.ttf"


def jis_x_0208() -> set[str]:
    chars = set()
    for hi in range(0xA1, 0xFF):
        for lo in range(0xA1, 0xFF):
            try:
                chars.add(bytes([hi, lo]).decode("euc_jp"))
            except UnicodeDecodeError:
                pass
    return chars


def used_in_repo() -> set[str]:
    chars = set()
    for folder in ("data", "scripts"):
        for p in (ROOT / folder).rglob("*"):
            if p.suffix in (".json", ".gd", ".tscn"):
                chars |= set(p.read_text(encoding="utf-8"))
    return chars


def main() -> None:
    src = sys.argv[1]
    if len(sys.argv) > 2 and sys.argv[2] == "--story":
        return story(src)
    ranges = [(0x20, 0x7E), (0xA0, 0xFF), (0x2000, 0x206F), (0x2190, 0x21FF),
              (0x2460, 0x24FF), (0x25A0, 0x26FF), (0x3000, 0x30FF), (0xFF00, 0xFFEF)]
    cps = {c for a, b in ranges for c in range(a, b + 1)}
    cps |= {ord(c) for c in jis_x_0208() | used_in_repo() if len(c) == 1}
    opts = subset.Options()
    opts.layout_features = ["*"]
    opts.name_IDs = ["*"]
    opts.notdef_outline = True
    font = subset.load_font(src, opts)
    sub = subset.Subsetter(opts)
    sub.populate(unicodes=sorted(cps))
    sub.subset(font)
    OUT.parent.mkdir(parents=True, exist_ok=True)
    subset.save_font(font, str(OUT), opts)
    print(f"{OUT} {OUT.stat().st_size / 1e6:.1f} MB, {len(cps)} code points")


STORY_OUT = ROOT / "assets" / "fonts" / "ShipporiMinchoB1-Subset.ttf"


def story(src: str) -> None:
    """Story font (Shippori Mincho B1 Bold): only kana, ASCII and characters the
    game actually uses, so it stays small. Re-run after adding or editing text:
      python tools/subset_font.py path/to/ShipporiMinchoB1-Bold.ttf --story
    """
    ranges = [(0x20, 0x7E), (0x2000, 0x206F), (0x3000, 0x30FF), (0xFF00, 0xFFEF)]
    cps = {c for a, b in ranges for c in range(a, b + 1)}
    cps |= {ord(c) for c in used_in_repo() if len(c) == 1}
    opts = subset.Options()
    opts.layout_features = ["*"]
    opts.name_IDs = ["*"]
    opts.notdef_outline = True
    font = subset.load_font(src, opts)
    sub = subset.Subsetter(opts)
    sub.populate(unicodes=sorted(cps))
    sub.subset(font)
    subset.save_font(font, str(STORY_OUT), opts)
    print(f"{STORY_OUT} {STORY_OUT.stat().st_size / 1e6:.1f} MB, {len(cps)} code points")


if __name__ == "__main__":
    main()
