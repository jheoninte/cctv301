#!/usr/bin/env python3
"""After a Godot iOS export, finish the per-language Info.plist strings.

- Renames zh_CN.lproj / zh_TW.lproj to Apple's zh-Hans.lproj / zh-Hant.lproj
  (folders and Xcode project references).
- Adds the App Tracking Transparency prompt (ios.NSUserTrackingUsageDescription
  in localization/strings.csv) to every language's InfoPlist.strings.
- Adds the photo-saving prompt for the result share sheet
  (ios.NSPhotoLibraryAddUsageDescription).
- Sets the home-screen name per language (ios.CFBundleDisplayName), replacing
  any value Godot wrote.
- Lists the languages in knownRegions and CFBundleLocalizations.

Usage: python3 tools/ios_localize_infoplist.py build/ios
Run it after every export (with tools/ios_add_firebase_spm.py).
"""
import csv
import os
import plistlib
import re
import sys

RENAME = {"zh_CN": "zh-Hans", "zh_TW": "zh-Hant"}
KEYS = {
    "ios.NSUserTrackingUsageDescription": "NSUserTrackingUsageDescription",
    "ios.CFBundleDisplayName": "CFBundleDisplayName",  # home-screen name per language
    "ios.NSPhotoLibraryAddUsageDescription": "NSPhotoLibraryAddUsageDescription",  # share sheet "Save Image"
}


def esc(s: str) -> str:
    return s.replace("\\", "\\\\").replace('"', '\\"').replace("\n", "\\n")


def main(out_dir: str) -> None:
    root = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
    proj = next(f for f in os.listdir(out_dir) if f.endswith(".xcodeproj"))
    name = proj[: -len(".xcodeproj")]
    app_dir = os.path.join(out_dir, name)
    pbx_path = os.path.join(out_dir, proj, "project.pbxproj")
    pbx = open(pbx_path, encoding="utf-8").read()

    for old, new in RENAME.items():
        src = os.path.join(app_dir, old + ".lproj")
        dst = os.path.join(app_dir, new + ".lproj")
        if os.path.isdir(src) and not os.path.exists(dst):
            os.rename(src, dst)
        pbx = pbx.replace(f"/* {old} */", f"/* {new} */")
        pbx = pbx.replace(f"name = {old};", f'name = "{new}";')
        pbx = pbx.replace(f"path = {old}.lproj/", f'path = "{new}.lproj/')
        pbx = re.sub(rf'path = "{re.escape(new)}\.lproj/InfoPlist\.strings;', f'path = "{new}.lproj/InfoPlist.strings";', pbx)

    langs = sorted(d[: -len(".lproj")] for d in os.listdir(app_dir) if d.endswith(".lproj"))

    rows = {}
    with open(os.path.join(root, "localization", "strings.csv"), encoding="utf-8") as f:
        for row in csv.DictReader(f):
            if row["keys"] in KEYS:
                rows[KEYS[row["keys"]]] = row

    inv = {v: k for k, v in RENAME.items()}
    for lang in langs:
        path = os.path.join(app_dir, lang + ".lproj", "InfoPlist.strings")
        text = open(path, encoding="utf-8").read() if os.path.exists(path) else ""
        col = inv.get(lang, lang)
        for plist_key, row in rows.items():
            value = row.get(col) or row.get("en")
            if not value:
                continue
            line = f'{plist_key} = "{esc(value)}";'
            pat = re.compile(rf"^{plist_key}\s*=.*$", re.M)
            if pat.search(text):
                text = pat.sub(lambda _: line, text)
            else:
                text = text.rstrip("\n") + "\n" + line + "\n"
        open(path, "w", encoding="utf-8").write(text)

    m = re.search(r"knownRegions = \((.*?)\);", pbx, re.S)
    if m:
        regions = ["en", "Base"] + [l for l in langs if l != "en"]
        body = "".join(f'\n\t\t\t\t"{r}",' if "-" in r else f"\n\t\t\t\t{r}," for r in regions)
        pbx = pbx[: m.start(1)] + body + "\n\t\t\t" + pbx[m.end(1):]
    open(pbx_path, "w", encoding="utf-8").write(pbx)

    info_path = os.path.join(app_dir, f"{name}-Info.plist")
    with open(info_path, "rb") as f:
        info = plistlib.load(f)
    info["CFBundleLocalizations"] = langs
    with open(info_path, "wb") as f:
        plistlib.dump(info, f)

    if "ja" not in langs:
        print("WARNING: no ja.lproj; the Japanese home-screen name will not apply")
    print("Localized Info.plist strings:", ", ".join(langs))


if __name__ == "__main__":
    main(sys.argv[1] if len(sys.argv) > 1 else "build/ios")
