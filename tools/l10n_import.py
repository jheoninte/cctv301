"""Translator sheet (xlsx or CSV) -> localization/strings.csv for Godot.

Usage (repo root, needs `pip install openpyxl`):
  python tools/l10n_import.py localization/cctv301_l10n.xlsx

Checks every translation against the Japanese source: %s/%d placeholders must
match in count and order, \\n must stay escaped (no real line breaks), and the
max_len hint (CJK counts as 2) is reported when exceeded. Empty cells fall back
to English at runtime (Japanese for the en column).
Writes localization/strings.csv (keys,ja,ko,en,zh_CN,zh_TW), which Godot
imports as one .translation per language.
"""
import csv
import pathlib
import re
import sys

ROOT = pathlib.Path(__file__).resolve().parent.parent
OUT = ROOT / "localization" / "strings.csv"
LANGS = ["ja", "ko", "en", "zh_CN", "zh_TW", "fr", "de", "th", "vi", "id", "ru", "es_419", "pt_BR", "pl", "it", "tr", "uk", "cs", "ar"]
PH = re.compile(r"%0?\d*[sd]")


def read_rows(path: pathlib.Path) -> list[dict]:
    if path.suffix == ".xlsx":
        import openpyxl
        ws = openpyxl.load_workbook(path, read_only=True)["strings"]
        it = ws.iter_rows(values_only=True)
        hdr = [str(h) for h in next(it)]
        return [{h: ("" if v is None else str(v)) for h, v in zip(hdr, r)} for r in it if r[0]]
    with open(path, encoding="utf-8-sig", newline="") as fh:
        return list(csv.DictReader(fh))


def width(s: str) -> int:
    return sum(2 if ord(c) > 0x2E80 else 1 for c in s.replace("\\n", ""))


def main() -> int:
    rows = read_rows(pathlib.Path(sys.argv[1]))
    existing = {row["keys"]: row for row in read_rows(OUT)} if OUT.exists() else {}
    problems = []
    for r in rows:
        ja_ph = [p[-1] for p in PH.findall(r["ja"])]
        for lang in LANGS[1:]:
            v = r.get(lang, "")
            if not v:
                continue
            if [p[-1] for p in PH.findall(v)] != ja_ph:
                problems.append(f"{r['key']} [{lang}] placeholders {PH.findall(v)} != {PH.findall(r['ja'])}")
            if "\n" in v or "\r" in v:
                problems.append(f"{r['key']} [{lang}] has a real line break; use \\n")
            ml = int(r.get("max_len") or 0)
            if ml and width(v) > ml:
                problems.append(f"{r['key']} [{lang}] length {width(v)} > max_len {ml}: {v}")
    for p in problems:
        print("WARN", p)
    if any("placeholders" in p or "line break" in p for p in problems):
        return 1
    with open(OUT, "w", encoding="utf-8", newline="") as fh:
        w = csv.writer(fh, lineterminator="\n")
        w.writerow(["keys"] + LANGS)
        for r in rows:
            w.writerow([r["key"]] + [r.get(lang) or existing.get(r["key"], {}).get(lang, "") for lang in LANGS])
    print(f"{OUT}: {len(rows)} keys")
    return 0


if __name__ == "__main__":
    sys.exit(main())
