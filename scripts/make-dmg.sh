#!/usr/bin/env bash
# Makes .build/Pyralis-<version>.dmg: the disk image people download, with a "drag Pyralis to
# Applications" window. Uses the app from scripts/make-app.sh (built first if it's missing) and
# dmgbuild, a small Python tool that's installed into .build/ the first time (nothing system-wide).
set -eo pipefail
cd "$(dirname "$0")/.."

VERSION="$(tr -d '[:space:]' < VERSION)"
[ -d .build/Pyralis.app ] || scripts/make-app.sh

VENV=".build/dmgbuild-venv"
if [ ! -x "$VENV/bin/dmgbuild" ]; then
  echo "📦 Installing dmgbuild (once)..."
  /usr/bin/python3 -m venv "$VENV"
  "$VENV/bin/pip" install --quiet --disable-pip-version-check "dmgbuild==1.6.5"
fi

OUT=".build/Pyralis-$VERSION.dmg"
rm -f "$OUT"
echo "💿 Making $OUT..."
# (macOS's disk tool prints "deprecated" notes while dmgbuild uses it; harmless, so they're hidden.)
"$VENV/bin/dmgbuild" -s scripts/dmg-settings.py -D app=.build/Pyralis.app "Pyralis" "$OUT" 2>&1 \
  | { grep -v "is deprecated" || true; }
echo "✅ Made $OUT ($(du -h "$OUT" | cut -f1 | tr -d ' '))"
