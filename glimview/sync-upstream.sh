#!/bin/zsh
# Builds the GlimView source from LumaView: a clean copy of its files plus rebrand.py.
#
# sync-upstream.sh             takes the newest LumaView
# sync-upstream.sh <commit>    takes the given LumaView commit
# sync-upstream.sh --current   keeps the LumaView version already in use
#
# The result is staged, not committed. See AKTUALIZACJA.md.
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "$0")/.." && pwd)"
source "$ROOT_DIR/glimview/config.env"
cd "$ROOT_DIR"

if ! git diff --quiet -- . ':!glimview' || [[ -n "$(git ls-files --others --exclude-standard -- . ':!glimview')" ]]; then
  print -u2 "Poza folderem glimview/ są ręczne zmiany, a ten skrypt by je nadpisał:"
  git status --short -- . ':!glimview' >&2
  print -u2 "Przenieś je do glimview/rebrand.py albo cofnij."
  exit 1
fi

git remote get-url upstream >/dev/null 2>&1 || git remote add upstream "https://github.com/$UPSTREAM_REPO.git"
# LumaView's version tags would clash with GlimView's.
git fetch --quiet --no-tags upstream main

CURRENT="$(git merge-base HEAD upstream/main)"
[[ ! -f "$(git rev-parse --git-path MERGE_HEAD)" ]] || CURRENT="$(git rev-parse MERGE_HEAD)"
if [[ "${1:-}" == "--current" ]]; then
  TARGET="$CURRENT"
else
  TARGET="$(git rev-parse --verify "${1:-upstream/main}^{commit}")"
fi
if ! git merge-base --is-ancestor "$CURRENT" "$TARGET"; then
  print -u2 "$TARGET jest starsze niż wersja LumaView, której GlimView już używa ($CURRENT)."
  exit 1
fi

STAGE_DIR="$(mktemp -d /tmp/glimview-sync.XXXXXX)"
trap 'rm -rf "$STAGE_DIR"' EXIT
git archive "$TARGET" | tar -x -C "$STAGE_DIR"
python3 glimview/rebrand.py "$STAGE_DIR"

if [[ "$TARGET" != "$CURRENT" ]]; then
  git merge --quiet --no-commit --no-ff --strategy ours "$TARGET" >/dev/null
fi
git ls-files -z -- . ':!glimview' | xargs -0 rm -f
cp -R "$STAGE_DIR/." "$ROOT_DIR/"
git add --all

print "GlimView $VERSION ($BUILD_NUMBER) z LumaView $(git log -1 --format='%h, %s' "$TARGET")"
if [[ "$TARGET" != "$CURRENT" ]]; then
  REPLACED="$(git diff --stat "$CURRENT" "$TARGET" -- LumaView/UpdateChecker.swift PRIVACY.md SECURITY.md)"
  if [[ -n "$REPLACED" ]]; then
    print "\nLumaView zmieniło pliki, które GlimView zastępuje własnymi. Sprawdź, czy trzeba coś przenieść:\n$REPLACED"
  fi
  print "\nCo nowego w LumaView:"
  git log --format='  %h %s' "$CURRENT..$TARGET"
fi
print "\nDalej: ./Scripts/validate-project.sh, przegląd zmian (git diff --cached) i git commit."
