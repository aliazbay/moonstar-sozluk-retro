#!/bin/sh
# Mac kurulum dosyasını üretir: açılınca programı Uygulamalar klasörüne
# sürüklemeye yarayan bir disk görüntüsü.
# Kullanım: araclar/mac_paketle.sh [hedef klasör]   (varsayılan: uygulama/build)
set -e
cd "$(dirname "$0")/../uygulama"
hedef=${1:-build}
surum=$(sed -n 's/^version: *\([0-9.]*\).*/\1/p' pubspec.yaml)
flutter build macos --release
hazirlik=$(mktemp -d)
chmod 755 "$hazirlik"
trap 'rm -rf "$hazirlik"' EXIT
ditto build/macos/Build/Products/Release/moonstar_retro.app "$hazirlik/MoonStar Retro.app"
ln -s /Applications "$hazirlik/Applications"
# Derleyen bilgisayarın klasör yolları hata ayıklama bilgisinde kalmasın.
# Dosya değişince imza bozulur; projedeki izinlerle yeniden atılır.
/usr/bin/strip -S "$hazirlik/MoonStar Retro.app/Contents/MacOS/moonstar_retro"
codesign --force --sign - --preserve-metadata=identifier --entitlements macos/Runner/Release.entitlements "$hazirlik/MoonStar Retro.app"
codesign --verify --deep --strict "$hazirlik/MoonStar Retro.app"
hdiutil create -quiet -ov -format UDZO -volname "MoonStar Retro" -srcfolder "$hazirlik" \
  "$hedef/MoonStar-Retro-$surum-macOS.dmg"
echo "$hedef/MoonStar-Retro-$surum-macOS.dmg"
