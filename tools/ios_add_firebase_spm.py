"""Add the Firebase iOS SDK (Analytics + Crashlytics) to an exported Xcode project.

Godot 4.7 cannot declare Swift packages from a .gdip plugin. The AdMob plugin
already writes a local package (build/ios/admob_spm/Package.swift) that the app
target links, so we add Firebase to that package. Run after every iOS export:
  python3 tools/ios_add_firebase_spm.py build/ios
"""
import pathlib
import re
import sys

FIREBASE_URL = "https://github.com/firebase/firebase-ios-sdk.git"
FIREBASE_VERSION = "13.2.0"
PRODUCTS = ["FirebaseAnalytics", "FirebaseCrashlytics"]


def patch(package: pathlib.Path) -> bool:
    text = package.read_text(encoding="utf-8")
    if FIREBASE_URL in text:
        return False
    dep = f'        .package(url: "{FIREBASE_URL}", exact: "{FIREBASE_VERSION}"),\n'
    text, n = re.subn(r"(    dependencies: \[\n)", r"\1" + dep.replace("\\", "\\\\"), text, count=1)
    if n != 1:
        raise SystemExit("package dependencies list not found")
    prods = "".join(
        f'                .product(name: "{p}", package: "firebase-ios-sdk"),\n' for p in PRODUCTS
    )
    text, n = re.subn(r"(            dependencies: \[\n)", r"\1" + prods, text, count=1)
    if n != 1:
        raise SystemExit("target dependencies list not found")
    package.write_text(text, encoding="utf-8")
    return True


def main() -> None:
    export_dir = pathlib.Path(sys.argv[1] if len(sys.argv) > 1 else "build/ios")
    package = export_dir / "admob_spm" / "Package.swift"
    if not package.exists():
        raise SystemExit(f"{package} not found: export the iOS project first")
    print("Firebase added" if patch(package) else "Firebase already present", "->", package)


if __name__ == "__main__":
    main()
