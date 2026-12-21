#!/bin/zsh
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "$0")/.." && pwd)"
TARGET_REF="${1:-upstream/main}"

cd "$ROOT_DIR"

if [[ -n "$(git status --porcelain)" ]]; then
  print -u2 "Working tree has uncommitted changes. Commit or stash them before syncing."
  exit 1
fi

git fetch upstream --tags

if ! git merge --no-edit -X theirs "$TARGET_REF"; then
  print -u2 "Merge conflict encountered. Resolve manually, then run ./glimview/apply-rebrand.sh."
  exit 1
fi

"$ROOT_DIR/glimview/apply-rebrand.sh"

if [[ -n "$(git status --porcelain)" ]]; then
  git add -A
  git commit -m "chore: reapply GlimView rebrand after syncing $TARGET_REF"
fi

echo "Synced with $TARGET_REF and reapplied GlimView branding."
