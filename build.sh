#!/usr/bin/env bash
# Builds Pyralis and installs it as /Applications/Pyralis.app, then starts it.
# Run it again any time the code changes.
set -e
cd "$(dirname "$0")"

# The version lives in one place: the VERSION file (change it there, nowhere else).
VERSION="$(tr -d '[:space:]' < VERSION)"

echo "🔨 Building Pyralis $VERSION..."
swift build -c release

# /Applications is where Finder and Spotlight look. Fall back to ~/Applications if it isn't writable.
APP="/Applications/Pyralis.app"
if [ ! -w /Applications ]; then
  mkdir -p "$HOME/Applications"
  APP="$HOME/Applications/Pyralis.app"
fi

echo "📦 Installing to $APP"
pkill -x Pyralis 2>/dev/null || true
pkill -x Prism 2>/dev/null || true   # the old name, if it's still running
mkdir -p "$APP/Contents/MacOS" "$APP/Contents/Resources"
cp .build/release/Pyralis "$APP/Contents/MacOS/Pyralis"
cp Resources/AppIcon.icns "$APP/Contents/Resources/AppIcon.icns"
chmod 644 "$APP/Contents/Resources/AppIcon.icns"   # readable by Finder and the Dock
cat > "$APP/Contents/Info.plist" <<PLIST
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
    <key>CFBundleExecutable</key><string>Pyralis</string>
    <key>CFBundleIdentifier</key><string>io.github.wazzomc.pyralis</string>
    <key>CFBundleName</key><string>Pyralis</string>
    <key>CFBundleDisplayName</key><string>Pyralis</string>
    <key>CFBundleIconFile</key><string>AppIcon</string>
    <key>CFBundlePackageType</key><string>APPL</string>
    <key>CFBundleShortVersionString</key><string>$VERSION</string>
    <key>CFBundleVersion</key><string>$VERSION</string>
    <key>NSHumanReadableCopyright</key><string>© 2026 Alex Marinescu · MIT License</string>
    <key>LSMinimumSystemVersion</key><string>14.0</string>
    <key>LSUIElement</key><true/>
    <key>NSHighResolutionCapable</key><true/>
</dict>
</plist>
PLIST
codesign --force --sign - "$APP" >/dev/null 2>&1 || true
open "$APP"
echo "✅ Pyralis is running."
echo "   Hyper+B        → wallpapers"
echo "   Hyper+Shift+B  → themes"
