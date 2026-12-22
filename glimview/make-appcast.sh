#!/bin/zsh
# Announces the DMG from dist/ to installed apps: signs it and writes glimview/site/public/appcast.xml.
# macOS asks for access to the signing key in the Keychain; users of the app never see that.
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "$0")/.." && pwd)"
source "$ROOT_DIR/glimview/config.env"
DMG="${OUTPUT_DIR:-$ROOT_DIR/dist}/$APP_NAME-$VERSION-Mac-Universal.dmg"
APPCAST="${APPCAST:-$ROOT_DIR/glimview/site/public/appcast.xml}"
DOWNLOAD_URL_PREFIX="${DOWNLOAD_URL_PREFIX:-https://github.com/$GITHUB_REPO/releases/download/v$VERSION/}"
NOTES="$ROOT_DIR/glimview/release-notes/$VERSION.md"
PAGE="$ROOT_DIR/glimview/site/public/index.html"

LINKS="$(grep -oE 'releases/download/[^"]*' "$PAGE" | sort -u)"
if [[ "$LINKS" != "releases/download/v$VERSION/${DMG:t}" ]] || ! grep -q "Version $VERSION " "$PAGE"; then
  print -u2 "Strona nie podaje wersji $VERSION: $PAGE"
  exit 2
fi

STAGE="$(mktemp -d /tmp/glimview-feed.XXXXXX)"
trap 'rm -rf "$STAGE"' EXIT

if ! curl -fsSL -o "$STAGE/published" "$DOWNLOAD_URL_PREFIX${DMG:t}" || ! cmp -s "$STAGE/published" "$DMG"; then
  print -u2 "Pod adresem $DOWNLOAD_URL_PREFIX${DMG:t} nie ma tego samego pliku co $DMG. Najpierw opublikuj wydanie."
  exit 2
fi
rm "$STAGE/published"
cp "$DMG" "$STAGE/"
if [[ -f "$NOTES" ]]; then cp "$NOTES" "$STAGE/$(basename "$DMG" .dmg).md"; fi

KEY_OPTIONS=()
if [[ -n "${SPARKLE_KEY_FILE:-}" ]]; then KEY_OPTIONS=(--ed-key-file "$SPARKLE_KEY_FILE"); fi
"$ROOT_DIR/.build/packages/artifacts/sparkle/Sparkle/bin/generate_appcast" "${KEY_OPTIONS[@]}" --embed-release-notes \
  --download-url-prefix "$DOWNLOAD_URL_PREFIX" -o "$APPCAST" "$STAGE"
grep -q "sparkle:edSignature" "$APPCAST"
echo "$APPCAST"
