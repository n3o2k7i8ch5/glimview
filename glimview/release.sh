#!/bin/zsh
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "$0")/.." && pwd)"
source "$ROOT_DIR/glimview/config.env"

MODE="notarized"
if [[ "${1:-}" == "--local" ]]; then
  MODE="local"
fi

export LUMAVIEW_ARCH="${ARCH:-arm64}"
PROJECT_DIR="$ROOT_DIR"
source "$ROOT_DIR/Scripts/build-common.sh"

OUTPUT_DIR="${OUTPUT_DIR:-$ROOT_DIR/dist}"
OUTPUT_DIR="${OUTPUT_DIR:a}"
STAGE_DIR="$(mktemp -d /tmp/glimview-release.XXXXXX)"
DERIVED_DATA="$STAGE_DIR/DerivedData"
APP_PATH="$STAGE_DIR/${APP_NAME}.app"

cleanup() {
  rm -rf "$STAGE_DIR"
}
trap cleanup EXIT

mkdir -p "$OUTPUT_DIR"
cd "$ROOT_DIR"

if [[ "$MODE" == "notarized" ]]; then
  SIGN_ID="${DEVELOPER_ID_APPLICATION:-}"
  if [[ -z "$SIGN_ID" ]]; then
    SIGN_ID="$(security find-identity -v -p codesigning 2>/dev/null | sed -n 's/.*"\(Developer ID Application:[^"]*\)".*/\1/p' | head -n 1)"
  fi
  if [[ -z "$SIGN_ID" ]]; then
    print -u2 "Brak certyfikatu 'Developer ID Application' w Keychain."
    print -u2 "Dodaj go w Xcode -> Settings -> Accounts -> Manage Certificates -> '+' -> Developer ID Application."
    print -u2 "Dla szybkiego lokalnego builda uruchom: ./glimview/release.sh --local"
    exit 2
  fi
  if ! xcrun notarytool history --keychain-profile "$NOTARY_PROFILE" --output-format json >/dev/null 2>&1; then
    print -u2 "Brak profilu notaryzacji '$NOTARY_PROFILE' w Keychain."
    print -u2 "Utworz go raz poleceniem:"
    print -u2 "  xcrun notarytool store-credentials \"$NOTARY_PROFILE\" --apple-id <TWÓJ_APPLE_ID> --team-id \"$TEAM_ID\" --password <APP_SPECIFIC_PASSWORD>"
    exit 2
  fi
else
  SIGN_ID="${LOCAL_SIGN_IDENTITY:-}"
  if [[ -z "$SIGN_ID" ]]; then
    SIGN_ID="$(security find-identity -v -p codesigning 2>/dev/null | sed -n 's/.*"\(Apple Development:[^"]*\)".*/\1/p' | head -n 1)"
  fi
  [[ -n "$SIGN_ID" ]] || SIGN_ID="-"
fi

build_release_app "$DERIVED_DATA" CODE_SIGN_IDENTITY=- CODE_SIGN_STYLE=Manual

ditto "$DERIVED_DATA/Build/Products/Release/LumaView.app" "$APP_PATH"
VERSION="$(/usr/libexec/PlistBuddy -c 'Print :CFBundleShortVersionString' "$APP_PATH/Contents/Info.plist")"

if [[ "$MODE" == "notarized" ]]; then
  codesign --force --sign "$SIGN_ID" --options runtime --timestamp "$APP_PATH"
  codesign --verify --deep --strict --verbose=2 "$APP_PATH"

  DMG_PATH="$OUTPUT_DIR/${APP_NAME}-${VERSION}-${LUMAVIEW_PACKAGE_PLATFORM}.dmg"
  rm -f "$DMG_PATH" "$DMG_PATH.sha256"

  DMG_STAGE="$STAGE_DIR/dmg-root"
  mkdir -p "$DMG_STAGE"
  ditto "$APP_PATH" "$DMG_STAGE/${APP_NAME}.app"
  ln -s /Applications "$DMG_STAGE/Applications"

  hdiutil create -volname "${APP_NAME} ${VERSION}" -srcfolder "$DMG_STAGE" -ov -format UDZO "$DMG_PATH" >/dev/null
  codesign --force --sign "$SIGN_ID" --timestamp "$DMG_PATH"

  xcrun notarytool submit "$DMG_PATH" --keychain-profile "$NOTARY_PROFILE" --wait
  xcrun stapler staple -v "$DMG_PATH"
  xcrun stapler validate -v "$DMG_PATH"
  spctl --assess --type open --context context:primary-signature -vv "$DMG_PATH"

  (cd "$OUTPUT_DIR" && shasum -a 256 "$(basename "$DMG_PATH")" > "${DMG_PATH}.sha256")
  echo "Znotaryzowany release gotowy: $DMG_PATH"
else
  codesign --force --sign "$SIGN_ID" --options runtime "$APP_PATH"
  codesign --verify --deep --strict "$APP_PATH"

  LOCAL_APP="$OUTPUT_DIR/${APP_NAME}.app"
  rm -rf "$LOCAL_APP"
  ditto "$APP_PATH" "$LOCAL_APP"
  echo "Lokalny build gotowy: $LOCAL_APP (podpisany: $SIGN_ID)"
fi
