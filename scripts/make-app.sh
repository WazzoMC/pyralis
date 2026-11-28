#!/usr/bin/env bash
# Builds Pyralis.app in .build/ for both kinds of Mac (Apple silicon and Intel), without installing it.
# Used by ../build.sh (which then installs it on this Mac) and by the release build on GitHub.
set -eo pipefail
cd "$(dirname "$0")/.."

# The version lives in one place: the VERSION file (change it there, nowhere else).
VERSION="$(tr -d '[:space:]' < VERSION)"
ARCHS=(--arch arm64 --arch x86_64)

echo "🔨 Building Pyralis $VERSION (Apple silicon + Intel)..."
# Apple's build tools warn that Intel is "deprecated" for this Mac's own macOS version. Harmless:
# Pyralis is built for macOS 14 and up, where Intel is fully supported. So that one line is hidden.
swift build -c release "${ARCHS[@]}" 2>&1 | { grep -v "x86_64 architecture is deprecated" || true; }
BIN="$(swift build -c release "${ARCHS[@]}" --show-bin-path)/Pyralis"

APP=".build/Pyralis.app"
rm -rf "$APP"
mkdir -p "$APP/Contents/MacOS" "$APP/Contents/Resources"
cp "$BIN" "$APP/Contents/MacOS/Pyralis"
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
# Free "ad-hoc" signature (no paid Apple Developer account, see ROADMAP.md).
codesign --force --sign - "$APP"
echo "✅ Built $APP ($(lipo -archs "$APP/Contents/MacOS/Pyralis"))"
