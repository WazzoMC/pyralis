# Pyralis

A small macOS app that switches **themes** and **wallpapers** for a riced Mac
(OmniWM + an OmniShell bar + Ghostty), with a 3D cover-flow picker.

> In old stories, the *pyralis* was a tiny winged creature that lived inside fire.
> This app is the little thing that keeps your setup lit.

| Shortcut | What it does |
| --- | --- |
| Hyper+B | Wallpaper picker |
| Hyper+Shift+B | Theme picker |
| ← → | Move |
| ↑ ↓ | Switch folder tab (wallpapers) |
| Return / Space / double-click | Apply |
| R | Random |
| Tab | Switch between wallpapers and themes |
| , | Open config.json |
| Esc / click outside | Close |
| ⌘Q (while open) | Quit Pyralis |

Hyper = Caps Lock set up as Control+Option+Command (OmniWM does this).

## Install

```bash
git clone https://github.com/WazzoMC/pyralis.git
cd pyralis
./build.sh
```

Needs macOS 14+ and Xcode (or the Xcode command line tools).
Installs to `/Applications/Pyralis.app` and starts it.
Start at login: System Settings → General → Login Items → + → Pyralis.

A Homebrew install is planned, see [ROADMAP.md](ROADMAP.md).

## Themes

Catppuccin, Tokyo Night, Gruvbox, Everforest, Nord, Rosé Pine, Kanagawa, Dracula, Monolith.

Applying a theme changes:

- the wallpaper (the last one you picked for that theme)
- the OmniShell bar theme (`theme = "..."` in your profile's `shell.toml`)
- the OmniWM window border gradient (`settings.toml`)
- the Ghostty theme (`theme = ...`, reloaded live)

Turn any of these off in `~/.config/pyralis/config.json` (`applyBar`, `applyBorders`, `applyGhostty`).
Before Pyralis first edits a file it saves a copy next to it as `<file>.pyralis-backup`.

## Wallpapers

Pyralis reads `~/Pictures/Wallpapers` (change `wallpaperRoot` in config.json) and never changes it.
A wallpaper belongs to a theme when its folder or file name contains the theme's name,
or when its folder is listed under `themeFolders` in config.json:

```json
{
  "themeFolders": {
    "catppuccin": ["catpuccin style"],
    "everforest": ["everforest walls"]
  }
}
```

## Resource use

No timers and no polling: while closed, Pyralis just waits for its hotkeys.
The picker window is created when you open it and destroyed when you close it.
Previews are cached in `~/Library/Caches/Pyralis/thumbnails`.

## License

MIT
