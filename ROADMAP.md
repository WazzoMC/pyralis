# Pyralis roadmap

Source of truth for what's done and what's next. Tick things off as they land.

## v0.1 — first working version (27 Nov 2026) ✅
- [x] Background app with Hyper+B (wallpapers) and Hyper+Shift+B (themes)
- [x] 3D cover-flow picker, folder tabs, random, keyboard + mouse
- [x] 9 themes: wallpaper + OmniShell bar + OmniWM borders + Ghostty (live reload)
- [x] Thumbnail cache, no idle CPU use

## v0.2 — its own app (in progress)
- [x] Renamed Prism → **Pyralis** (Prism Launcher exists); config moves to `~/.config/pyralis` automatically
- [x] Own repo instead of living inside the dotfiles
- [x] Cleaner picker: no title top-left, no "Close" top-right, light dim instead of heavy blur
- [x] Installs to `/Applications` so Finder and Spotlight find it
- [x] **Circle-reveal wallpaper transition** (`Transition.swift`): the new wallpaper grows out of a
      soft-edged circle over the old one, then becomes the real wallpaper. One borderless window per
      screen just above the wallpaper (below icons and apps), image decoded at screen size, circle
      mask scaled up by Core Animation, then `setDesktopImageURL`, short hold, fade, window destroyed.
      Skipped when "Reduce motion" is on or the picture is already the wallpaper.
- [x] **Three transitions + shuffle**: `grow-left` (0.8 s), `grow-center` (1.25 s) and `wave`
      (a curtain with a flowing sine-wave edge falling from the top, 1.1 s). Default `"transition":
      "shuffle"` picks a random one but never the same twice in a row. Also `"circle"` (custom, uses
      `transitionFrom` + `transitionDuration`) and `"none"`.
- [x] **No dim by default** (`overlayDim`, default false): the picker feels built-in instead of an
      overlay. Tab and hint pills got their own dark base so they stay readable on bright wallpapers.
- [x] **Wallpaper on all Spaces** (`wallpaperAllSpaces`, default true): `setDesktopImageURL` only
      changes the current Space, so other Spaces with their own saved wallpaper kept the old one.
      Pyralis now points every Space/display entry in `com.apple.wallpaper/Store/Index.plist` at the
      new picture (only when something is stale), backs the file up once, restarts WallpaperAgent and
      holds the transition window ~1.3 s to hide the redraw.
- [x] **Cover flow**: the 3 cards on each side of the selected one are fully opaque and in full colour;
      fading starts at the 4th. Folder tabs moved down to sit just above the cards.
- [x] **Picker opening animation** (`pickerAnimation`: "pop" default, "fade", "none"): Hyprland-style
      pop-in (92% → 100% with a small spring + fade), reversed on close. Pop becomes fade with Reduce motion.
- [x] **Readable pills**: tabs, hint bar and key caps use solid colours that follow the system theme
      (dark pill + light text in dark mode, light pill + dark text in light mode).
- [x] **Soft blur behind the picker** (`overlayBlur` in config.json, default 12, 0 = off). Uses the
      same private `CGSSetWindowBackgroundBlurRadius` as Ghostty/iTerm2, looked up at runtime so it
      quietly does nothing if macOS removes it.
- [x] config.json gets new settings added automatically (defaults, never overwriting user values)
- [x] README rewritten as user documentation: every setting, recipes, files touched, troubleshooting
- [x] opening animation hyprland style
- [x] App icon (`Resources/AppIcon.icns`, copied into `Contents/Resources` by `build.sh`, `CFBundleIconFile`)

## v0.3 — a wallpaper library that comes with themes
- [x] Wallpapers come from `~/Pictures/pyralis-wallpapers/<theme id>/` (created on first start, missing theme
      folders re-created). Picker tabs: current theme first, then the other themes A–Z. Name guessing,
      the "All" tab and `themeFolders` are gone.
- [x] Default wallpaper for a theme is picked automatically at first in the most resource efficient way possible, but still the same for every user (so, f.e, if that is alphabetical order then every user getting the same stock wallpapers with pyralis will have the same default wallpaper in a theme). But, once you picked another wallpaper in that theme, then the last used wallpaper (the one you jut picked) becomes thee default one. So, now, if you switch to another theme and then back to this one, the wallpaper that youll auto get for this theme is the last one you picked!
      → Done: first picture in the theme folder (A–Z) until you pick one, then your last pick.
- [x] Based on theme, it autochanges dark mode / light mode system-wide (only when you apply a theme).
      Light: Rosé Pine, Kanagawa. Dark: the rest. Hidden `SLSSetAppearanceThemeLegacy`, no permission
      prompt; `applyAppearance` setting to turn it off.

- [x] macOS tab (last, after a second divider): Apple's wallpapers that are real pictures on this Mac
      (`/System/Library/Desktop Pictures/*.heic` + downloaded ones in
      `/System/Library/AssetsV2/com_apple_MobileAsset_DesktopPicture/*/AssetData`), plus a
      "More in System Settings" card that opens System Settings › Wallpaper.
- [ ] Experiment: set live/video wallpapers (Sequoia, Macintosh, Tahoe, aerials) straight from Pyralis by
      writing macOS's wallpaper store like System Settings does. Needs Alex to pick Tahoe Day once in
      System Settings so we can see what it writes. Undocumented, may break on macOS updates.

- [x] Base wallpapers for each theme: separate public repo `WazzoMC/pyralis-wallpapers`. On first start
      Pyralis creates `~/Pictures/pyralis-wallpapers` + theme folders and downloads the repo zip once
      (skipped if the folder already has pictures, retried on picker open if offline, never replaces files).
- [ ] "Add to theme" action in the picker (copy the selected wallpaper into a theme folder)
- [x] App icon ✅ — new "Ember v3" icon. `Resources/AppIcon.icns` is what `build.sh` puts in the app;
      the source `assets/AppIcon.svg` and `assets/AppIcon-1024.png` (shown at the top of the README) live in `assets/`.

## v0.4 — easy to install for other people
- [ ] Version number + GitHub Releases (zip of the built app)
- [ ] Homebrew tap `WazzoMC/homebrew-tap`: start with a formula that builds from source
      (`brew install wazzomc/tap/pyralis`) so no paid Apple notarization is needed;
      move to a signed + notarized cask later if Alex gets an Apple Developer account
- [ ] Dotfiles install script installs Pyralis via the tap (always the latest version)
- [ ] Launch at login built in (`SMAppService.mainApp.register()`)
- [ ] Small settings window: hotkeys, wallpaper folders, what a theme changes
- [ ] **Shell setup for fzf and bat in the installer.** Pyralis itself never edits shell config (trust:
      an app silently changing `.zshrc` is bad, and every setup is different). Until this exists, new users
      have to do it by hand from the README's "Terminal apps: shell setup" section, or fzf and bat won't
      follow the theme. Alex's own `~/.config/zsh/rice.zsh` is already fixed (27 Nov 2026), and so is
      the copy in `WazzoMC/macos-dotfiles` (`config/zsh/rice.zsh`, commit 0486889).
      Why it's needed: fzf and bat read settings from the shell first, so variables there win over the
      files Pyralis writes.
      What the installer (Homebrew formula caveats / dotfiles install script) should do:
      1. Look in `~/.zshrc` (and files it sources) for `export BAT_THEME=...` and `--color` options in
         `FZF_DEFAULT_OPTS`. If found, show them and ask before changing anything.
      2. Remove `export BAT_THEME=...` (bat then reads `~/.config/bat/config`, which Pyralis keeps up to date).
      3. Move fzf colours out of `FZF_DEFAULT_OPTS` and add, once, with a comment saying Pyralis added it:
         ```bash
         # Pyralis: fzf colours follow your theme
         [ -f ~/.config/pyralis/fzf-colors ] && export FZF_DEFAULT_OPTS_FILE=~/.config/pyralis/fzf-colors
         ```
         Other fzf options (like `--border=rounded`) stay in `FZF_DEFAULT_OPTS`.
      4. Never add the line twice (check for `FZF_DEFAULT_OPTS_FILE` first), keep a backup of the file,
         and tell the user to open a new terminal tab.

## Later ideas
- [x] Theme more apps: Starship palette, btop, bat, fzf AND VS CODE!! (`AppThemes.swift`, one
      `applyX` setting each). Light themes (Rosé Pine, Kanagawa) now use their light flavours in
      Ghostty and every app (Rose Pine Dawn, Kanagawa Lotus). fzf reads `~/.config/pyralis/fzf-colors`
      via `FZF_DEFAULT_OPTS_FILE`, bat reads `~/.config/bat/config` (no `BAT_THEME` in the shell), btop
      reloads on SIGUSR2, VS Code only gets themes whose extension is installed.
      Fix: Ghostty also reads `~/Library/Application Support/com.mitchellh.ghostty/config.ghostty` (last,
      so it wins). It had a leftover `theme = Catppuccin Mocha`, so Pyralis now updates the theme line in every Ghostty config file.
- [x] VS Code / VSCodium / Cursor: hybrid install. On start, every installed editor not yet in
      `state.json` `editorThemes` gets all 8 theme extensions in one background `--install-extension`
      call (works with the editor closed). Editors installed later get it next start; meanwhile, and
      when offline, a picked theme's extension is installed on demand (default light/dark until done).
- [x] Neovim (LazyVim): `lua/plugins/pyralis.lua` adds the theme plugins (lazy-loaded) and points
      LazyVim's colorscheme at `~/.config/nvim/pyralis-theme.lua`; running Neovims reload it over
      their socket (`nvim --server … --remote-expr`). First start only adds the plugin file (downloads
      early); the colour scheme is only taken over once `pyralis-theme.lua` exists, i.e. after you pick a
      theme, so a new user's own Neovim theme isn't replaced behind their back.
- [x] Obsidian: per vault (vault list from Obsidian's `obsidian.json`), community themes downloaded once
      on start (`raw.githubusercontent.com/<repo>/HEAD/{manifest.json,theme.css}`, never replacing a theme
      folder), `cssTheme` set in `appearance.json`; Obsidian reloads that file live. Everforest uses
      "Everforest Enchanted" (the plain "Everforest" repo has no theme.css), Monolith uses "Minimal".
- [x] macOS colours per theme (`MacColors` in Themes.swift, `Appearance.setColors` in Applier.swift):
      accent = `AppleAccentColor` (-1 graphite, 0 red … 6 pink, Apple's 8 only), highlight =
      `AppleHighlightColor` "r g b Other" (tint mixed 35% into the theme background), then the
      `AppleColorPreferencesChangedNotification` + `AppleAquaColorVariantChanged` distributed notifications
      so open apps update. Icons: SkyLight's `SLSIconAppearanceConfiguration` (fetchCurrent…, set…, save):
      style 0–2 Default / 3–5 Clear / 6–8 Tinted (Auto/Light/Dark each), tint name 10 = "Other" + exact CGColor.
      Pyralis keeps the user's style and sets it to Auto.
- [x] Kitty, WezTerm, Alacritty: colours from `TerminalColors.swift` (generated once from the matching
      Ghostty themes, so no Ghostty needed) written to a Pyralis-owned file each terminal loads; the loader
      line is added once (Kitty `include` + SIGUSR1, Alacritty `[general] import` (live reload),
      WezTerm three lines before `return config` + `add_to_config_reload_watch_list`). Tested on fake
      configs only; Kitty to be tested for real once Alex installs it.
- [x] eza (`~/.config/eza/theme.yml`, read on every run), lazygit (only the `gui:` → `theme:` block in
      `~/Library/Application Support/lazygit/config.yml`, used on next start), tmux (`pyralis-theme.conf`
      + `source-file` once, `tmux source-file` reloads a running server). eza + lazygit tested for real
      (eza drew the theme colours; lazygit YAML valid, keys checked against `lazygit --config`); tmux only
      against a fake tmux (not installed).
- [x] Clash check: tmux is skipped when tmux.conf loads a theme plugin (`@plugin` with catppuccin/dracula/
      nord/…/theme in it), so they don't fight over the status bar. README explains eza/lazygit/tmux mostly
      follow the terminal anyway, that turning one off leaves the last colours, and a full Uninstall list.
      Alex turned eza/lazygit/tmux off for himself (28 Nov 2026) and the files they had written were removed.
- [x] macOS colours are backed up once before the first change (`macos-colors.pyralis-backup.json`;
      Alex's real originals were written by hand since his first change happened before this existed).
- [x] Picker cards and OmniWM borders for Rosé Pine / Kanagawa now use their light flavours (Dawn / Lotus),
      matching what the apps switch to.
- [x] AppThemes.swift split by kind of app: AppThemes (overview + shared helpers), Terminals, TerminalTools,
      Editors, Obsidian. No behaviour change (same 41 functions/properties).
- [x] Browsers, decided 28 Nov 2026: Zen gets only its accent colour (`zen.theme.accent-color` in each
      profile's user.js, read at start; Browsers.swift). Zen spaces are never touched: they live in
      `zen-sessions.jsonlz4`, which Zen rewrites while running, so outside edits get lost, and users may have
      custom gradients/mods (Alex uses Transparent Zen). Skipped: Firefox (restart-only userChrome.css, macOS
      blocks its profile folder → extra permission popup, Alex doesn't use it daily), Chrome (only the
      BrowserThemeColor policy, which shows "Managed by your organization"), Safari (no themes). A live
      option would be a small browser extension + native messaging; not worth it for now.
      Same day: `applyZen` is **off by default** (opt-in), for new installs and Alex's own config. Browser
      theming isn't a priority; the README says so ("What about browsers?").
- [ ] Later, low priority: more browser theming (maybe the live extension idea above). Not planned yet.
- [ ] yazi: wait until it's installed so it can be tested. Its theme format changed a lot between versions,
      so use ready-made flavors (`[flavor] dark/light` in theme.toml + `flavors/<name>.yazi/`). Official
      ones exist only for Catppuccin (mocha/latte) and Dracula (yazi-rs/flavors); others are small community
      repos (e.g. BennyOe/tokyo-night.yazi, bennyyip/gruvbox-dark.yazi, AdithyanA2005/nord.yazi).
- [x] README: new intro (every app a theme changes) and a measured "Resource use" section
      (28 Nov 2026, MacBook Air M5: 0.0% CPU, 0 energy, no wakeups, ~54 MB while idle).
- [ ] Live theme preview while browsing the theme picker (idk if I wanna do this tbh?)
- [ ] A way to make custom themes by getting the color palette from other places like the same way you do with a waybar in hyprland!
- [ ] Companion modules: power menu (Hyprland-style full-screen lock/sleep/restart/shut down),
      study mode (one hotkey: Do Not Disturb + study workspace + Pomodoro in the island),
      dashboard (calendar, weather, now playing, stats, to-dos)


## SHIP
- [ ] update readme for users with all info
- [ ] why does one need apple developer tools / xcode to use the app? Can we make it so that its not needed?
- [ ] add Pyralis to background elements in menu bar by apple so you can change settings there as well!
- [ ] edit keybinds through pyralis menu bar
- [ ] how can users receive updates?
- [ ] ask what else to do for it to be ready to be shipped
