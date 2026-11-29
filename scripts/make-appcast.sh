#!/usr/bin/env bash
# Writes appcast.xml: the small file Pyralis reads (Sparkle, Sources/Pyralis/Updates.swift) to find out
# whether there's a newer version, where to download it, and its signature.
#   scripts/make-appcast.sh Pyralis-0.5.0.zip
# Signs the zip with the private key from $SPARKLE_PRIVATE_KEY (the release build's secret) or, on
# Alex's Mac, from the login Keychain. Each release attaches the result, and Pyralis reads it from
# https://github.com/WazzoMC/pyralis/releases/latest/download/appcast.xml
set -eo pipefail
cd "$(dirname "$0")/.."

VERSION="$(tr -d '[:space:]' < VERSION)"
ZIP="${1:?Usage: scripts/make-appcast.sh Pyralis-<version>.zip}"
TOOLS=".build/artifacts/sparkle/Sparkle/bin"
[ -x "$TOOLS/sign_update" ] || swift package resolve

if [ -n "$SPARKLE_PRIVATE_KEY" ]; then
  SIGNATURE="$(echo "$SPARKLE_PRIVATE_KEY" | "$TOOLS/sign_update" --ed-key-file - "$ZIP")"
else
  SIGNATURE="$("$TOOLS/sign_update" "$ZIP")"
fi
# SIGNATURE looks like: sparkle:edSignature="…" length="…"

RELEASE="https://github.com/WazzoMC/pyralis/releases/tag/v$VERSION"
cat > appcast.xml <<XML
<?xml version="1.0" encoding="utf-8"?>
<rss version="2.0" xmlns:sparkle="http://www.andymatuschak.org/xml-namespaces/sparkle">
  <channel>
    <title>Pyralis</title>
    <item>
      <title>Pyralis $VERSION</title>
      <pubDate>$(LC_ALL=C date -u "+%a, %d %b %Y %H:%M:%S +0000")</pubDate>
      <sparkle:version>$VERSION</sparkle:version>
      <sparkle:shortVersionString>$VERSION</sparkle:shortVersionString>
      <sparkle:minimumSystemVersion>14.0</sparkle:minimumSystemVersion>
      <description><![CDATA[<p>See what's new in <a href="$RELEASE">the release notes on GitHub</a>.</p>]]></description>
      <enclosure url="https://github.com/WazzoMC/pyralis/releases/download/v$VERSION/$(basename "$ZIP")"
                 type="application/octet-stream" $SIGNATURE/>
    </item>
  </channel>
</rss>
XML
echo "✅ Wrote appcast.xml for Pyralis $VERSION"
