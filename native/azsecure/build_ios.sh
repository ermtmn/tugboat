#!/bin/sh
# AzSecure GDExtension'ını iOS için derler; xcframework'leri ve .gdextension dosyasını game/addons/azsecure altına koyar.
# Depoda game/addons/azsecure yoktur: masaüstü/testlerde eklenti yüklenmez, oyun dosyaya düşer.
# Kullanım (Codemagic): GODOT=<godot ikilisi> sh native/azsecure/build_ios.sh
set -e
cd "$(dirname "$0")"
GODOT_CPP_COMMIT="7d69bf214ce5f4bd2a75ce9047f606bdd536e679"
ADDON="../../game/addons/azsecure"
OUT="$ADDON/bin"

command -v scons >/dev/null || pip3 install --quiet scons || brew install scons
if [ ! -d godot-cpp ]; then
  git clone --quiet https://github.com/godotengine/godot-cpp.git godot-cpp
  git -C godot-cpp checkout --quiet "$GODOT_CPP_COMMIT"
fi
"$GODOT" --headless --dump-extension-api >/dev/null 2>&1 || true
test -f extension_api.json

scons platform=ios arch=arm64 ios_simulator=no target=template_release custom_api_file="$PWD/extension_api.json" -j"$(sysctl -n hw.ncpu)"

rm -rf "$OUT" && mkdir -p "$OUT"
xcodebuild -create-xcframework -library bin/libazsecure.ios.template_release.arm64.a -output "$OUT/libazsecure.ios.template_release.xcframework"
xcodebuild -create-xcframework -library godot-cpp/bin/libgodot-cpp.ios.template_release.arm64.a -output "$OUT/libgodot-cpp.ios.template_release.xcframework"
cp azsecure.gdextension "$ADDON/"
ls -R "$ADDON" | head -20
