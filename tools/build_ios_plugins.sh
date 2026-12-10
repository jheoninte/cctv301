#!/bin/bash
# Builds the iOS plugins in ios/plugins/ (StoreKit "InAppStore", "ATT", "Firebase") for Godot 4.7.2.
# Needs Xcode and scons (brew install scons). Run from the repo root:
#   bash tools/build_ios_plugins.sh [work_dir]
# The AdMob plugin is not built here: its iOS binaries come from the poing-studios
# release (see docs/IOS.md).
set -euo pipefail
GODOT_TAG=4.7.2-stable
REPO="$(cd "$(dirname "$0")/.." && pwd)"
WORK="${1:-$HOME/dev-build}"
mkdir -p "$WORK"
cd "$WORK"
[ -d godot-ios-plugins ] || git clone https://github.com/godotengine/godot-ios-plugins.git
cd godot-ios-plugins
if [ ! -f godot/core/version_generated.gen.h ]; then
  rm -rf godot
  git clone --depth 1 --branch "$GODOT_TAG" https://github.com/godotengine/godot.git godot
  # A short partial engine build generates the *.gen.h headers the plugins include.
  (cd godot && ../scripts/timeout scons platform=ios target=template_debug -j8 || true)
fi
# Godot 4.7 targets iOS 14+, AdMob needs 15+.
sed -i '' 's/version-min=12.0/version-min=15.0/g' SConstruct
# Add our own plugins (tools/ios_plugins/*) to the plugin list and sources.
for own in att firebase share; do
  grep -q "'$own'" SConstruct || sed -i '' "s/'photo_picker'/'photo_picker', '$own'/" SConstruct
  rm -rf plugins/$own && cp -R "$REPO/tools/ios_plugins/$own" plugins/$own
done

for plugin in inappstore att firebase share; do
  for target in release_debug release; do
    rm -f plugins/$plugin/*.o; rm -rf bin/$plugin.$target.xcframework
    ./scripts/generate_xcframework.sh $plugin $target 4.0
  done
  out="$REPO/ios/plugins/$plugin"
  mkdir -p "$out"
  rm -rf "$out"/*.xcframework
  cp -R bin/$plugin.release.xcframework "$out/$plugin.release.xcframework"
  cp -R bin/$plugin.release_debug.xcframework "$out/$plugin.debug.xcframework"
  cp plugins/$plugin/$plugin.gdip "$out/"
done
echo "iOS plugins built into $REPO/ios/plugins"
