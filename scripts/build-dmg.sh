#!/bin/bash
# Buduje MacPulse (Release) i pakuje do instalatora DMG.
# Użycie: scripts/build-dmg.sh [wersja]   np. scripts/build-dmg.sh 1.0.0
set -euo pipefail

cd "$(dirname "$0")/.."

VERSION="${1:-dev}"
APP_NAME="MacPulse"
DERIVED="build/DerivedData"
STAGING="build/dmg-staging"
DMG="build/${APP_NAME}-${VERSION}.dmg"

rm -rf "$DERIVED" "$STAGING" "$DMG"
mkdir -p "$STAGING"

xcodebuild build \
  -project "${APP_NAME}.xcodeproj" \
  -scheme "$APP_NAME" \
  -configuration Release \
  -destination "platform=macOS" \
  -derivedDataPath "$DERIVED" \
  CODE_SIGN_IDENTITY="-" \
  -quiet

APP="${DERIVED}/Build/Products/Release/${APP_NAME}.app"
[ -d "$APP" ] || { echo "Brak ${APP}" >&2; exit 1; }

# Zapisz wersję wydania w Info.plist aplikacji (dla wbudowanego updatera GitHub)
if [[ "$VERSION" =~ ^[0-9]+(\.[0-9]+){1,2}$ ]]; then
  /usr/libexec/PlistBuddy -c "Set :CFBundleShortVersionString ${VERSION}" "${APP}/Contents/Info.plist"
fi

# Podpis ad-hoc całego pakietu (bez płatnego konta Apple Developer)
codesign --force --deep --sign - "$APP"

cp -R "$APP" "$STAGING/"
ln -s /Applications "$STAGING/Applications"

hdiutil create \
  -volname "$APP_NAME" \
  -srcfolder "$STAGING" \
  -ov -format UDZO \
  "$DMG"

echo "Gotowe: $DMG"
