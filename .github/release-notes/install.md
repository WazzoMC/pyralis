## Install

1. Download **Pyralis-{{VERSION}}.dmg** below and open it.
2. Drag **Pyralis** onto the **Applications** folder in the window that opens, then eject the disk.
   (Or download the **.zip**, open it and drag Pyralis into Applications yourself.)
3. Open it. macOS says it can't check Pyralis for malware, because Pyralis isn't paid-signed by Apple
   (it's a free, open-source app). Click **Done**, then go to **System Settings › Privacy & Security**,
   scroll down and click **Open Anyway** next to Pyralis. You only do this once.

Prefer Terminal? `xattr -dr com.apple.quarantine /Applications/Pyralis.app` does the same as Open Anyway.
Or with Homebrew: `brew install --cask wazzomc/tap/pyralis`.

Needs macOS 14 (Sonoma) or newer, on Apple silicon or Intel. A welcome window explains the rest.
Already have Pyralis? It updates itself.
