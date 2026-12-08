#!/usr/bin/env bash
# Prints the text of a GitHub release page (the release build uses it; run it yourself to preview):
#   scripts/release-notes.sh            → for the version in the VERSION file
#   scripts/release-notes.sh 0.5.0      → for an older release
# It puts together:
#   1. the install steps (.github/release-notes/install.md, with the real version filled in)
#   2. "What's new" in your own words, if .github/release-notes/v<version>.md exists (optional)
#   3. every commit since the previous release (your commit messages) + a link comparing the two
set -eo pipefail
cd "$(dirname "$0")/.."

VERSION="${1:-$(tr -d '[:space:]' < VERSION)}"
TAG="v$VERSION"
REPO="https://github.com/WazzoMC/pyralis"

# Before the tag exists (a preview on your Mac), use the latest commit instead.
if git rev-parse -q --verify "refs/tags/$TAG" >/dev/null; then END="$TAG"; else END="HEAD"; fi
# The release before this one: the newest tag that comes before END.
PREVIOUS="$(git describe --tags --abbrev=0 "$END^" 2>/dev/null || true)"

sed "s/{{VERSION}}/$VERSION/g" .github/release-notes/install.md
echo
echo "## What's new"
echo
if [ -f ".github/release-notes/$TAG.md" ]; then
  cat ".github/release-notes/$TAG.md"
  echo
fi

if [ -n "$PREVIOUS" ]; then
  echo "### All changes since ${PREVIOUS#v}"
  echo
  # One line per commit, oldest first; the release commit itself ("Pyralis X.Y.Z") is left out, and
  # a message used twice (a follow-up commit with the same message) is listed once.
  git log --no-merges --reverse --pretty='- %s' "$PREVIOUS..$END" | grep -v "^- Pyralis [0-9]" | awk '!seen[$0]++' || true
  echo
  # (Braces around the names: without them bash would read the "…" as part of the name.)
  echo "Every line of code that changed: [${PREVIOUS}…${TAG}](${REPO}/compare/${PREVIOUS}...${TAG})"
else
  echo "The first release of Pyralis. 🔥"
fi
