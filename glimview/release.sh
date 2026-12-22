#!/bin/zsh
# Usage: release.sh            a signed and notarized DMG in dist/
#        release.sh --local    an app for this Mac in dist/
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "$0")/.." && pwd)"
source "$ROOT_DIR/glimview/config.env"

MODE="notarized"
if [[ "${1:-}" == "--local" ]]; then
  MODE="local"
fi

export LUMAVIEW_ARCH="${ARCH:-universal}"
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
  if [[ -n "$(git status --porcelain)" ]]; then
    print -u2 "Są niezapisane zmiany. Wydanie musi odpowiadać commitowi."
    exit 2
  fi
  "$ROOT_DIR/glimview/sync-upstream.sh" --current >/dev/null
  if [[ -n "$(git status --porcelain)" ]]; then
    print -u2 "Kod różni się od tego, co buduje sync-upstream.sh. Sprawdź i zapisz zmiany (git diff --cached)."
    exit 2
  fi
  FEED_URL="${WEBSITE_URL}appcast.xml"
  FEED_STATUS="$(curl -sS -o "$STAGE_DIR/feed.xml" -w '%{http_code}' "$FEED_URL")"
  case "$FEED_STATUS" in
    404) ;;
    200)
      PUBLISHED_BUILD="$(sed -n 's:.*<sparkle\:version>\(.*\)</.*:\1:p' "$STAGE_DIR/feed.xml" | sort -n | tail -n 1)"
      if [[ -n "$PUBLISHED_BUILD" ]] && (( BUILD_NUMBER <= PUBLISHED_BUILD )); then
        print -u2 "Build $PUBLISHED_BUILD jest już wydany. Podnieś BUILD_NUMBER w glimview/config.env, inaczej nikt nie dostanie aktualizacji."
        exit 2
      fi ;;
    *) print -u2 "Nie udało się sprawdzić wydanych wersji ($FEED_URL: $FEED_STATUS)."; exit 2 ;;
  esac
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

build_release_app "$DERIVED_DATA" -clonedSourcePackagesDirPath "$ROOT_DIR/.build/packages" CODE_SIGN_IDENTITY=- CODE_SIGN_STYLE=Manual

ditto "$DERIVED_DATA/Build/Products/Release/LumaView.app" "$APP_PATH"

SPARKLE="$APP_PATH/Contents/Frameworks/Sparkle.framework"
for item in XPCServices Headers PrivateHeaders Modules; do # XPCServices are only for sandboxed apps
  rm -rf "$SPARKLE/$item" "$SPARKLE/Versions/B/$item"
done

# Hardened runtime refuses to load an ad-hoc signed framework, so local builds go without it.
SIGN_OPTIONS=()
[[ "$MODE" == "notarized" ]] && SIGN_OPTIONS=(--options runtime --timestamp)
sign() { codesign --force --sign "$SIGN_ID" "${SIGN_OPTIONS[@]}" "$@"; }
sign "$SPARKLE/Versions/B/Autoupdate"
sign "$SPARKLE/Versions/B/Updater.app"
sign "$SPARKLE"
sign "$APP_PATH"

if [[ "$MODE" == "notarized" ]]; then
  codesign --verify --deep --strict --verbose=2 "$APP_PATH"
  verify_app_architecture "$APP_PATH"

  APP_ZIP="$STAGE_DIR/${APP_NAME}.zip"
  ditto -c -k --keepParent "$APP_PATH" "$APP_ZIP"
  xcrun notarytool submit "$APP_ZIP" --keychain-profile "$NOTARY_PROFILE" --wait
  xcrun stapler staple -v "$APP_PATH"
  xcrun stapler validate -v "$APP_PATH"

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
  codesign --verify --deep --strict "$APP_PATH"

  LOCAL_APP="$OUTPUT_DIR/${APP_NAME}.app"
  rm -rf "$LOCAL_APP"
  ditto "$APP_PATH" "$LOCAL_APP"
  echo "Lokalny build gotowy: $LOCAL_APP (podpisany: $SIGN_ID)"
fi
