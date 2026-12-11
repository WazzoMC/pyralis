# Building Pyralis from source

[← Back to the README](../README.md)

You don't need this to use Pyralis (download it from the [releases page](https://github.com/WazzoMC/pyralis/releases/latest)
instead). It's for trying changes to the code.

## What you need

- macOS 14 (Sonoma) or newer, Apple silicon or Intel.
- Apple's developer tools: run `xcode-select --install` in Terminal (or install Xcode).

## Build and install

```bash
git clone https://github.com/WazzoMC/pyralis.git
cd pyralis
./build.sh
```

`build.sh` builds Pyralis for both Apple silicon and Intel, puts it in `/Applications/Pyralis.app`
and starts it. Run it again after every change. Pull the latest code with `git pull && ./build.sh`.

## The other scripts

| Script | What it does |
| --- | --- |
| `scripts/make-app.sh` | Builds `.build/Pyralis.app` without installing it (`build.sh` and the release build use it). The version comes from the `VERSION` file. |
| `scripts/make-dmg.sh` | Makes `.build/Pyralis-<version>.dmg`, the "drag to Applications" disk image (installs the small `dmgbuild` tool into `.build/` the first time). |
| `scripts/make-appcast.sh` | Signs an update zip and writes `appcast.xml`, the file Pyralis reads to find updates. Needs the project's private signing key. |
| `scripts/release-notes.sh [version]` | Prints the text of a release page: install steps, "What's new" (from `.github/release-notes/v<version>.md`, if written) and every commit since the previous release. Run it to preview before releasing. |
| `swift scripts/dmg-background.swift` | Redraws the DMG window's background picture. |

A build made without `packaging/sparkle-public-key.txt` simply has no update checks.

## Launch options for testing

`open -a Pyralis --args <option>` (or `.build/Pyralis.app/Contents/MacOS/Pyralis <option>` for a build
that isn't installed):

| Option | What it does |
| --- | --- |
| `--themes`, `--wallpapers` | Opens that picker straight away |
| `--welcome` | Opens the welcome window |
| `--restore` | The same as flame → Restore Mac to Before Pyralis… |
| `--changes [theme id]` | Prints what's different on this Mac from the current theme (or the one named, like `ristretto`), the list flame → Save Changes uses, and how long comparing took, then quits without starting anything. Use the second form (the app's own file) to see what it prints. Add `--repeat 200` to compare that many times first and wait 8 s, to check its memory with `footprint <pid>` |

## How a release happens

1. The version goes into the `VERSION` file (for example `0.5.1`), and that change is committed.
2. A matching tag is pushed: `git tag v0.5.1` and `git push origin v0.5.1`.
3. GitHub Actions (`.github/workflows/release.yml`) builds the app, the DMG and the zip, signs the
   update, publishes the release with `appcast.xml`, and updates the Homebrew cask in
   [WazzoMC/homebrew-tap](https://github.com/WazzoMC/homebrew-tap).
4. Every installed Pyralis finds the new version at its next check and updates itself.

The code is a small Swift package (SwiftUI + AppKit) in `Sources/Pyralis`; `CLAUDE.md` has a map of
what each file does. Plans and progress are in [ROADMAP.md](../ROADMAP.md).
