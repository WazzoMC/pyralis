# Pyralis — notes for Claude

Pyralis is a native macOS theme + wallpaper switcher (Swift Package, SwiftUI + AppKit, macOS 14+).
Owner: Alex (beginner programmer, learning as we go). Previously named "Prism".

## How Alex likes to work
- Explain things simply, step by step, especially git and terminal commands.
- Make sensible decisions yourself and say what you chose; ask only when it really matters.
- **Resource efficiency is a top priority.** No timers, polling or background work while idle.
  Windows are created on open and destroyed on close.
- Never modify, move or delete anything in `~/Pictures/Wallpapers` (read only).
- Wallpapers now come from `~/Pictures/pyralis-wallpapers/<theme id>/`. The app may only *create* missing
  folders there and, on first start, add the starter set downloaded once from the separate repo
  `WazzoMC/pyralis-wallpapers` (never replacing a file). Never change, move or delete pictures in it.
  Alex's own copy of that folder is a git clone of that repo.
- Keep the Catppuccin / Hyprland-style look: clean, minimal, smooth animations.

## Build and run
- `scripts/make-app.sh` → universal release build (Apple silicon + Intel, macOS 14+) wrapped into
  `.build/Pyralis.app` (Info.plist with the version from `VERSION`, LSUIElement, icon, ad-hoc signed,
  bundle id `io.github.wazzomc.pyralis`). Doesn't install anything: the GitHub release build uses it too.
- `./build.sh` → runs `scripts/make-app.sh`, copies the app into `/Applications/Pyralis.app` and opens it.
- `scripts/make-dmg.sh` → `.build/Pyralis-<version>.dmg` from `.build/Pyralis.app` (dmgbuild 1.6.5 in
  `.build/dmgbuild-venv`; layout `scripts/dmg-settings.py`; background `assets/dmg/background.tiff`, redraw
  with `swift scripts/dmg-background.swift`).
- Always run `swift build` after changes and fix every error and warning you introduce.
- Logs: `log stream --predicate 'process == "Pyralis"'` (the app uses NSLog).

## Code map (Sources/Pyralis)
- `PyralisApp.swift` — entry point, accessory app, registers the shortcuts from config.json (again when they change), welcome on first start.
- `HotKeys.swift` — Carbon `RegisterEventHotKey` / `UnregisterEventHotKey`.
- `Shortcuts.swift` — reads shortcut settings like "hyper+shift+b" (key codes, menu symbols).
- `Welcome.swift` — welcome window (first start, and flame › Welcome…; a normal movable window): shortcuts, apps a theme changes (ticks → applyX), Launch at Login.
- `MenuBar.swift` — flame icon + dropdown (About, warnings, pickers, wallpaper folder, config file, Welcome…, Launch at Login via `SMAppService`, quit).
- `Mover.swift` — "Move Pyralis to Applications?" when started from Downloads / a disk image (never for .build/).
- `Overlay.swift` — full-screen NSPanel (popUpMenu level), keyboard handling.
- `PickerModel.swift` — tabs (current theme, other themes, macOS + System Settings card), selection, apply.
- `Views.swift` — SwiftUI: cover-flow carousel, cards, folder tabs, hint bar.
- `Wallpapers.swift` — folder setup + one-time starter download (`WallpaperLibrary`), macOS's own picture
  wallpapers (`MacWallpapers`), scanning, ImageIO thumbnails with disk cache.
- `Transition.swift` — circle-reveal wallpaper transition (temporary desktop-level windows + Core Animation mask).
- `Themes.swift` — the 9 themes (ids match OmniShell theme names).
- `Applier.swift` — sets wallpaper; edits OmniShell `shell.toml`, OmniWM `settings.toml`, Ghostty config.
- `TerminalColors.swift` — 16 ANSI colours + bg/fg/cursor/selection per theme (generated from Ghostty themes)
  for Kitty, WezTerm and Alacritty.
- `AppThemes.swift` — overview of app theming + shared helpers (writeIfChanged, isInstalled, appInstalled, addOnce).
- `Terminals.swift` — Kitty / WezTerm / Alacritty colours.
- `TerminalTools.swift` — Starship palette, fzf colours file, bat config, btop theme, eza theme.yml,
  lazygit gui.theme block, tmux colours (skipped if a tmux theme plugin is loaded).
- `Editors.swift` — VS Code/VSCodium/Cursor theme (all theme extensions once per editor on start, on demand
  as backup), Neovim/LazyVim colorscheme, `prepareEditorThemes` (first-start installs).
- `Obsidian.swift` — community themes per vault (same hybrid install), `appearance.json`.
- `Browsers.swift` — Zen accent colour via `user.js` (off by default; next start; spaces never touched). No Firefox/Chrome on purpose.
- `Store.swift` — `~/.config/pyralis/config.json` and `state.json`.

## The rest of Alex's setup (things Pyralis touches)
- OmniWM 0.8: `~/.config/omniwm/settings.toml` is strict TOML. Edit values in place, line by line.
  A malformed file gets rejected and saved as `.corrupt`.
- OmniShell bar profile: `~/.config/omniwm/shell/<profile>/shell.toml` (profile name in
  `~/.config/omniwm/shell/shell.toml`, currently `mocha`). No inline comments in that file.
- Ghostty: `~/.config/ghostty/config`. Reload live with SIGUSR2.
- Dotfiles live in a separate repo (`WazzoMC/macos-dotfiles`); Pyralis is installed from here.

## Tracking
Plans and progress live in `ROADMAP.md`. Update it when something is done or decided.
Work through its items **in the order they're listed**; if one is skipped, say so and why.

## Versions and releases (do this without being asked)
- The version number lives **only** in the `VERSION` file (`X.Y.Z`). Never write it anywhere else:
  `scripts/make-app.sh` puts it into Info.plist, the app reads it from there (flame › About Pyralis),
  and the release build and updates read the same file.
- Every milestone in ROADMAP.md (v0.5, v1.0, …) is a release. When its last item is ticked:
  1. Set `VERSION` to the milestone's version (e.g. `0.5.0`), run `./build.sh`, check About shows it.
  2. Mark the milestone done in ROADMAP.md, with the date.
  3. Ask Alex once: "Shall I release vX.Y.Z?" On yes, run these (otherwise give them to him to run):
     ```
     git add -A
     git commit -m "Pyralis X.Y.Z"
     git push
     git tag vX.Y.Z
     git push origin vX.Y.Z
     ```
  The tag is `v` + exactly what's in `VERSION` (`v0.4.0`, not `v0.4`). Pushing the tag publishes the
  release: `.github/workflows/release.yml` builds the app on GitHub (`scripts/make-app.sh`), zips it and
  creates the GitHub Release (install steps from `.github/release-notes.md` + the commits since the last
  tag), then copies `packaging/homebrew/pyralis.rb` (the master cask; edit it there, never in the tap)
  into WazzoMC/homebrew-tap with the new version and sha256 (needs the `TAP_TOKEN` secret).
  `TAP_TOKEN` is a fine-grained token (Contents: read and write on homebrew-tap only) that expires on
  29 Nov 2027. If the "Update the Homebrew cask" step fails with an authentication error, it has expired:
  Alex makes a new one the same way and runs `gh secret set TAP_TOKEN -R WazzoMC/pyralis`. It refuses a tag that doesn't match `VERSION`. To test the build without publishing:
  `gh workflow run release.yml` (the zip ends up under that run's Artifacts).
- A bug-fix release between milestones bumps the last number (`0.5.0` → `0.5.1`), same steps.
- Released so far: v0.4.0 (28 Nov 2026).
