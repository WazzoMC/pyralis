# Pyralis — notes for Claude (and anyone working on Pyralis)

Pyralis is a native macOS theme + wallpaper switcher (Swift Package, SwiftUI + AppKit, macOS 14+).
Previously named "Prism". The maintainer's personal preferences (how they like to work, their own setup)
live in `CLAUDE.local.md`, which isn't in git; Claude Code loads it automatically when it's there.

## Project rules
- **Resource efficiency is a top priority.** No timers, polling or background work while idle.
  Windows are created on open and destroyed on close. Measure (CPU, wakeups, memory) when in doubt.
- **People's pictures are sacred.** Wallpapers come from `~/Pictures/pyralis-wallpapers/<theme id>/`
  (`wallpaperRoot`). The app may only *create* missing folders there and add the starter set from
  `WazzoMC/pyralis-wallpapers` to a built-in theme's folder that's empty, once per theme (state.json
  `starterThemes`; on first start, and when an update brings a new theme), never replacing a file, and add a
  copy of the wallpaper on screen to a theme's folder when you save it into that theme (flame › Save Changes /
  Save as New Theme; also never replacing a file). Never change, move or delete a picture, there or anywhere else,
  with one exception the maintainer decided on: flame › Delete <theme>… (only your own themes) moves that theme's
  folder to the **Bin** (never deletes for good), after a confirmation that shows the number of pictures and has
  a tick to keep the folder.
- Before changing anyone's config file the first time, keep a `.pyralis-backup` copy next to it.
- Keep the Catppuccin / Hyprland-style look: clean, minimal, smooth animations.
- The maintainer runs git themselves: give them the commands, don't run git add/commit/push/tag. Never add
  a `Co-Authored-By` line or any other AI credit to commits, tags or release notes.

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
- `PyralisApp.swift` — entry point, accessory app, registers the shortcuts from config.jsonc (again when they change), welcome on first start.
- `HotKeys.swift` — Carbon `RegisterEventHotKey` / `UnregisterEventHotKey`.
- `Shortcuts.swift` — reads shortcut settings like "hyper+shift+b" (key codes, menu symbols).
- `Welcome.swift` — welcome window (first start, and flame › Welcome…; a normal movable window): shortcuts, apps a theme changes (ticks → applyX), Launch at Login.
- `MenuBar.swift` — flame icon + dropdown (About, warnings, pickers, Change Shortcuts…, Save Changes / Undo Changes / Save as New Theme / Undo to Original (ThemeSaver), wallpaper folder, themes folder, config file, Welcome…, Launch at Login via `SMAppService`, quit).
- `ShortcutRecorder.swift` — Change Shortcuts… window: click a shortcut, press keys → config.json. Local NSEvent monitor only while recording; Pyralis's hotkeys are unregistered meanwhile.
- `Updates.swift` — Sparkle 2.10.1 (pinned): check at start, after wake from sleep (at most once a day,
  NSWorkspace.didWakeNotification + one 60 s delay) and flame › Check for Updates…; never a repeating
  timer (SUEnableAutomaticChecks false, so SUAllowsAutomaticUpdates must be true in Info.plist).
  Automatic checks never show UI: `installUpdatesAutomatically` (default true) → silent download, then
  `willInstallUpdateOnQuit` installs + relaunches when nothing is on screen; false → `checkForUpdateInformation`
  only (no hidden window/WebKit) and the menu item becomes "Update to Pyralis x.y.z…". Only active when `packaging/sparkle-public-key.txt` exists
  (make-app.sh then adds SUFeedURL/SUPublicEDKey; Sparkle.framework goes into Contents/Frameworks).
- `DockIcon.swift` — Dock icon + small app menu only while a window is open (welcome, Sparkle, About);
  `AboutPanel`; `Action` (closure menu items).
- `Mover.swift` — "Move Pyralis to Applications?" when started from Downloads / a disk image (never for .build/).
- `Overlay.swift` — full-screen NSPanel (popUpMenu level), keyboard handling. While open, takes the keyboard
  back when another app grabs it with the mouse on the picker's screen (after a screenshot macOS hands it
  to the app behind); screenshot tools are left alone, other screens keep theirs.
- `PickerKeys.swift` — the pickers' keys from `pickerKeys` in config.jsonc (action → list of keys; arrows +
  h/j/k/l by default; special keys by key code, characters by what they type); mistakes → flame menu warnings.
- `PickerModel.swift` — tabs (current theme, other themes, macOS + System Settings card), selection, apply.
- `Views.swift` — SwiftUI: cards, folder tabs, hint bar.
- `Carousel.swift` — the pickers' carousel, `pickerLayout` in config.jsonc: `coverflow` (default; big cards,
  the side ones turned and stacked) or `strip` (minimal: tall, narrow, flat cards side by side, smaller toward
  the edges, no names/outline/shadow). SwiftUI only, so it can be rendered on its own (ImageRenderer) to tune.
- `Wallpapers.swift` — folder setup + starter download once per built-in theme (`WallpaperLibrary`, `starterThemes`), macOS's own picture
  wallpapers (`MacWallpapers`), scanning, ImageIO thumbnails with disk cache.
- `Transition.swift` — circle-reveal wallpaper transition (temporary desktop-level windows + Core Animation mask).
- `Themes.swift` — `ThemeDef` (what a theme is) + the macOS theme, the only one in code (`auto`: Apple's look,
  light/dark Auto, wallpapers from the picker's macOS tab = macOS's own + `<wallpaperRoot>/macos/`). Saved
  changes to it: `themes/macos.json` (only `macos` + apps omnishell/ghostty/vscode/obsidian, put on top by
  `ThemeLibrary.macOSWithChanges`; a saved Ghostty/VS Code theme turns `ghosttyFollowsMac`/`vscodeFollowsMac` off).
- `ThemeFiles.swift` — themes as files (`ThemeLibrary`): the 16 built-in ones in `Resources/themes/*.json`
  (copied into Contents/Resources/themes by make-app.sh; ids match OmniShell theme names), your own in
  `~/.config/pyralis/themes/` (same name replaces a built-in). Format: `docs/themes.md`; only `palette`
  is required, the rest has defaults. Every value is validated (hex colours; names without quotes,
  backslashes, newlines; repo/extension patterns) because it ends up in other apps' configs. Read at start
  and in `Store.reloadConfig` (picker/menu opening); mistakes → `ThemeLibrary.problems` → flame menu warnings.
  Extensions/Obsidian themes are only installed ahead of time for built-in themes (`builtIn`).
- `Applier.swift` — sets wallpaper; edits OmniShell `shell.toml`, OmniWM `settings.toml`, Ghostty config
  (a theme without a Ghostty theme gets `~/.config/ghostty/themes/pyralis-<id>` from its terminal colours).
- `AppThemes.swift` — overview of app theming + shared helpers (writeIfChanged, isInstalled, appInstalled, addOnce).
- `Terminals.swift` — Kitty / WezTerm / Alacritty colours.
- `TerminalTools.swift` — Starship palette, fzf colours file, bat config, btop theme, eza theme.yml,
  lazygit gui.theme block, tmux colours (skipped if a tmux theme plugin is loaded).
- `Editors.swift` — VS Code/VSCodium/Cursor theme (all theme extensions once per editor on start, on demand
  as backup), Neovim/LazyVim colorscheme, `prepareEditorThemes` (first-start installs).
- `Obsidian.swift` — community themes per vault (same hybrid install), `appearance.json`.
- `ColorExports.swift` — colour exports (`docs/color-exports.md`): `ExportColors`, the fixed 15-name colour
  contract (names may be added, never renamed/removed), written as `~/.config/pyralis/colors/colors.{sh,lua,json,css}`
  from `applyFixedColors`; SketchyBar `--reload` and JankyBorders' live active colour (only when running);
  what happens to them after Restore. Never edits sketchybarrc/bordersrc.
- `ThemeChanges.swift` — what differs on the Mac from the current theme (main screen's wallpaper, Appearance via
  `Appearance.current()`, OmniShell, Ghostty, VS Code & co. + their extension, Obsidian), only when the flame menu
  opens; `Pyralis --changes [id]` prints it and the file a save would write.
- `ThemeSaver.swift` — flame › Save Changes to <theme>… / Undo Changes to <theme> / Save as New Theme… / Undo to Original <theme>… / Delete <theme>… (own themes only, file + wallpaper folder to the Bin): theme
  file = the theme's own file + the changes (checked by loading it before writing), wallpaper copied into the
  theme's folder; `ThemeJSON` writes theme files in the documented order.
- `Hooks.swift` — `Commands` (background process with a time limit, result on the main thread, `ifRunning`)
  and `Hooks` (`onThemeChange` from config.jsonc only: after every theme change and after Restore, failures →
  flame-menu warnings).
- `Browsers.swift` — Zen accent colour via `user.js` (off by default; next start; spaces never touched). No Firefox/Chrome on purpose.
- `Store.swift` — `~/.config/pyralis/config.jsonc` and `state.json`; moves an older version's `config.json` over once
  (kept as `config.json.old`).
- `ConfigFile.swift` — config.jsonc is JSON with comments: written once with a note per setting (grouped),
  then only single values change in place (`set`), so people's own comments stay. Read with JSON5 on.
- `Restore.swift` — flame › Restore Mac to Before Pyralis… (was Restore Original Setup) (and `--restore`): backups back, created files
  (`created-files.json`) removed, macOS colours/light-dark/wallpaper back; `.pyralis-before-restore` safety copies.

## Gotchas of the apps Pyralis edits
- OmniWM 0.8: `~/.config/omniwm/settings.toml` is strict TOML. Edit values in place, line by line.
  A malformed file gets rejected and saved as `.corrupt`.
- OmniShell bar profile: `~/.config/omniwm/shell/<profile>/shell.toml` (profile name in
  `~/.config/omniwm/shell/shell.toml`). No inline comments in that file.
- Ghostty: `~/.config/ghostty/config` (or the other files it reads, see Applier.swift). Reload live with SIGUSR2.
- JankyBorders: `borders <settings>` changes a running instance, but starts a new one if none is running,
  so always check first (`pgrep -x borders`). Its config is `~/.config/borders/bordersrc`.
- Companion dotfiles: `WazzoMC/macos-dotfiles` (they install Pyralis).

## Tracking and docs
Plans and progress live in `ROADMAP.md`. Update it when something is done or decided.
User docs: `README.md` stays short and friendly (for regular Mac users); details go in `docs/`
(`settings.md`, `themes.md` (theme file reference), `make-a-theme.md` (step-by-step guide),
`what-pyralis-changes.md`, `troubleshooting.md`, `building.md`). When behaviour, a
setting or a file Pyralis touches changes, update the matching doc in the same change.
Work through its items **in the order they're listed**; if one is skipped, say so and why.

## Versions and releases (do this without being asked)
- The version number lives **only** in the `VERSION` file (`X.Y.Z`). Never write it anywhere else:
  `scripts/make-app.sh` puts it into Info.plist, the app reads it from there (flame › About Pyralis),
  and the release build and updates read the same file.
- Every milestone in ROADMAP.md (v0.5, v1.0, …) is a release. When its last item is ticked:
  1. Set `VERSION` to the milestone's version (e.g. `0.5.0`), run `./build.sh`, check About shows it.
     Offer to help write `.github/release-notes/vX.Y.Z.md` (a few friendly lines on what's new; optional),
     and show the maintainer the preview from `scripts/release-notes.sh`.
  2. Mark the milestone done in ROADMAP.md, with the date.
  3. Tell the maintainer it's ready to release and give them these commands to run (never run them):
     ```
     git add -A
     git commit -m "Pyralis X.Y.Z"
     git push
     git tag vX.Y.Z
     git push origin vX.Y.Z
     ```
  The tag is `v` + exactly what's in `VERSION` (`v0.4.0`, not `v0.4`). Pushing the tag publishes the
  release: `.github/workflows/release.yml` builds the app on GitHub (`scripts/make-app.sh`), zips it and
  creates the GitHub Release with the text from `scripts/release-notes.sh` (install steps from
  `.github/release-notes/install.md`, the optional handwritten `.github/release-notes/vX.Y.Z.md`, and the
  commit messages since the last tag; preview it with `scripts/release-notes.sh X.Y.Z`), then copies `packaging/homebrew/pyralis.rb` (the master cask; edit it there, never in the tap)
  into WazzoMC/homebrew-tap with the new version and sha256 (needs the `TAP_TOKEN` secret).
  Updates: the release build signs the zip with the `SPARKLE_PRIVATE_KEY` secret (`scripts/make-appcast.sh`)
  and attaches `appcast.xml`; Pyralis reads `releases/latest/download/appcast.xml`. The same private key
  is in the maintainer's login Keychain (+ a backup). Losing it means existing installs can't update any more.
  `TAP_TOKEN` is a fine-grained token (Contents: read and write on homebrew-tap only) that expires on
  29 Nov 2027. If the "Update the Homebrew cask" step fails with an authentication error, it has expired:
  make a new one the same way and run `gh secret set TAP_TOKEN -R WazzoMC/pyralis`. It refuses a tag that doesn't match `VERSION`. To test the build without publishing:
  `gh workflow run release.yml` (the zip ends up under that run's Artifacts).
- A bug-fix release between milestones bumps the last number (`0.5.0` → `0.5.1`), same steps.
- Released so far: v0.4.0 (28 Nov 2026), v0.5.0 (29 Nov 2026, the first release built and published by GitHub),
  v1.0.0 (30 Nov 2026, the public release: macOS theme, Restore Original Setup, Option+B),
  v1.1.0 (3 Dec 2026, Change Shortcuts…), v1.2.0 (8 Dec 2026, colour exports + onThemeChange, themes as files, strip layout),
  v1.3.0 (8 Dec 2026, 7 new themes + new starter wallpapers, openVSXExtension),
  v1.4.0 (11 Dec 2026, save your changes as a theme / undo / delete, scroll through the pickers, Vim keys).
