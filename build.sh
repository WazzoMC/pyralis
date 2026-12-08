#!/usr/bin/env bash
# Builds Pyralis and installs it as /Applications/Pyralis.app, then starts it.
# Run it again any time the code changes. (The building itself is in scripts/make-app.sh.)
set -e
cd "$(dirname "$0")"

scripts/make-app.sh

# /Applications is where Finder and Spotlight look. Fall back to ~/Applications if it isn't writable.
APP="/Applications/Pyralis.app"
if [ ! -w /Applications ]; then
  mkdir -p "$HOME/Applications"
  APP="$HOME/Applications/Pyralis.app"
fi

echo "📦 Installing to $APP"
pkill -x Pyralis 2>/dev/null || true
pkill -x Prism 2>/dev/null || true   # the old name, if it's still running
# Copied into the existing app (not deleted first), so macOS keeps recognising it (Launch at Login).
ditto .build/Pyralis.app "$APP"
open "$APP"
echo "✅ Pyralis is running."
echo "   Option+B        → wallpapers (or your own shortcut from config.jsonc)"
echo "   Option+Shift+B  → themes"
