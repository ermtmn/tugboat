#!/bin/sh
# Godot'un dışa aktardığı Xcode projesine reklam (Google Mobile Ads + UMP) ve satın alma kodunu ekler. ADR-0036.
# Kullanım (Codemagic, dışa aktarımdan sonra): sh native/azsecure/ios_app/integrate.sh <xcode klasörü> <AdMob uygulama kimliği>
set -e
HERE="$(cd "$(dirname "$0")" && pwd)"
PROJ_DIR="$(cd "$1" && pwd)"
GAD_APP_ID="$2"
PROJ=$(ls -d "$PROJ_DIR"/*.xcodeproj | head -1)
echo "Xcode projesi: $PROJ"

# Google SDK'ları (SPM paketlerindeki xcframework zip'leri; sürüm ve sağlama toplamı sabit)
GMA_URL="https://dl.google.com/googleadmobadssdk/9721b8258709181c/googlemobileadsios-spm-13.13.0.zip"
GMA_SHA="9721b8258709181c07ccb886f1acb60d2675e56992f70ef0780161ef2cee555b"
UMP_URL="https://dl.google.com/googleadmobadssdk/90fe6bf3b0f4ce0d/googleusermessagingplatformios-spm-3.1.0.zip"
UMP_SHA="90fe6bf3b0f4ce0d0199628c0871de58b6f673375148b98d52348aecc86db231"
WORK="$(mktemp -d)"
fetch() {
  curl -fsSL -o "$WORK/$1.zip" "$2"
  echo "$3  $WORK/$1.zip" | shasum -a 256 -c -
  mkdir -p "$WORK/$1" && unzip -q "$WORK/$1.zip" -d "$WORK/$1"
}
fetch gma "$GMA_URL" "$GMA_SHA"
fetch ump "$UMP_URL" "$UMP_SHA"
GMA_FW=$(find "$WORK/gma" -maxdepth 4 -name "GoogleMobileAds.xcframework" -type d | head -1)
UMP_FW=$(find "$WORK/ump" -maxdepth 4 -name "UserMessagingPlatform.xcframework" -type d | head -1)
test -n "$GMA_FW" && test -n "$UMP_FW"

DEST="$PROJ_DIR/azmonetize"
rm -rf "$DEST" && mkdir -p "$DEST"
cp -R "$GMA_FW" "$UMP_FW" "$DEST/"
cp "$HERE/AzMonetizeIOS.mm" "$DEST/"
printf '// Swift çalışma zamanını bağlamak için boş dosya (Google Mobile Ads Swift kodu içerir)\nimport Foundation\n' > "$DEST/AzSwiftShim.swift"
ls -la "$DEST"

gem list -i xcodeproj >/dev/null 2>&1 || gem install xcodeproj --no-document
ruby "$HERE/integrate.rb" "$PROJ" "$DEST"

# Info.plist: AdMob kimliği, izleme izni açıklaması, SKAdNetwork listesi (Google'ın örnek projesindeki liste)
PLIST=$(find "$PROJ_DIR" -maxdepth 2 -name "*-Info.plist" | head -1)
echo "Info.plist: $PLIST"
PB=/usr/libexec/PlistBuddy
$PB -c "Delete :GADApplicationIdentifier" "$PLIST" 2>/dev/null || true
$PB -c "Add :GADApplicationIdentifier string $GAD_APP_ID" "$PLIST"
$PB -c "Delete :NSUserTrackingUsageDescription" "$PLIST" 2>/dev/null || true
$PB -c "Add :NSUserTrackingUsageDescription string 'Your data will be used to show you more relevant ads. The game is free thanks to ads.'" "$PLIST"
$PB -c "Delete :SKAdNetworkItems" "$PLIST" 2>/dev/null || true
$PB -c "Add :SKAdNetworkItems array" "$PLIST"
i=0
for id in cstr6suwn9 4fzdc2evr5 2fnua5tdw4 ydx93a7ass p78axxw29g v72qych5uu ludvb6z3bs cp8zw746q7 3sh42y64q3 c6k4g5qg8m \
  s39g8k73mm wg4vff78zm 3qy4746246 f38h382jlk hs6bdukanm mlmmfzh3r3 v4nxqhlyqp wzmmz9fp6w su67r6k2v3 yclnxrl5pm \
  t38b2kh725 7ug5zh24hu gta9lk7p23 vutu7akeur y5ghdn5j9k v9wttpbfk9 n38lu8286q 47vhws6wlr kbd757ywx3 9t245vhmpl \
  a2p9lx4jpn 22mmun2rn5 44jx6755aq k674qkevps 4468km3ulz 2u9pt9hc89 8s468mfl3y klf5c3l5u5 ppxm28t8ap kbmxgpxpgc \
  uw77j35x4d 578prtvx9j 4dzt52r2t5 tl55sbb4fm c3frkrj4fj e5fvkxwrpn 8c4e2ghe7u 3rd42ekr43 97r2b46745 3qcr597p9d; do
  $PB -c "Add :SKAdNetworkItems:$i dict" "$PLIST"
  $PB -c "Add :SKAdNetworkItems:$i:SKAdNetworkIdentifier string $id.skadnetwork" "$PLIST"
  i=$((i + 1))
done
# izin metninin Türkçesi (Godot dil klasörü varsa)
for f in $(find "$PROJ_DIR" -path "*tr.lproj/InfoPlist.strings" 2>/dev/null); do
  printf '\n"NSUserTrackingUsageDescription" = "Verilerin sana daha uygun reklamlar göstermek için kullanılır. Oyun reklamlar sayesinde ücretsiz.";\n' >> "$f"
  echo "TR izin metni: $f"
done
$PB -c "Print :GADApplicationIdentifier" "$PLIST"
echo "Reklam ve satın alma kodu eklendi."
