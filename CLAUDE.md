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
- The version lives only in the `VERSION` file (build.sh puts it into Info.plist; shown in flame › About Pyralis).
- `./build.sh` → `swift build -c release`, wraps the binary into `/Applications/Pyralis.app`
  (LSUIElement, ad-hoc signed, bundle id `io.github.wazzomc.pyralis`) and opens it.
- Always run `swift build` after changes and fix every error and warning you introduce.
- Logs: `log stream --predicate 'process == "Pyralis"'` (the app uses NSLog).

## Code map (Sources/Pyralis)
- `PyralisApp.swift` — entry point, accessory app, registers the shortcuts from config.json (again when they change), welcome on first start.
- `HotKeys.swift` — Carbon `RegisterEventHotKey` / `UnregisterEventHotKey`.
- `Shortcuts.swift` — reads shortcut settings like "hyper+shift+b" (key codes, menu symbols).
- `Welcome.swift` — welcome window (first start, and flame › Welcome…; a normal movable window): shortcuts, apps a theme changes (ticks → applyX), Launch at Login.
- `MenuBar.swift` — flame icon + dropdown (About, warnings, pickers, wallpaper folder, config file, Welcome…, Launch at Login via `SMAppService`, quit).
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
