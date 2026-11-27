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
- [x] **Soft blur behind the picker** (`overlayBlur` in config.json, default 3, 0 = off). Uses the
      same private `CGSSetWindowBackgroundBlurRadius` as Ghostty/iTerm2, looked up at runtime so it
      quietly does nothing if macOS removes it.
- [x] config.json gets new settings added automatically (defaults, never overwriting user values)
- [x] README rewritten as user documentation: every setting, recipes, files touched, troubleshooting
- [ ] opening animation hyprland style
- [ ] App icon (`AppIcon.icns` in `Contents/Resources`, `CFBundleIconFile`) — Alex will design/choose it later

## v0.3 — a wallpaper library that comes with themes
- [ ] On first launch create `~/Pictures/Pyralis/` with one folder per theme
      (catppuccin, tokyo-night, gruvbox, everforest, nord, rose-pine, kanagawa, dracula, monolith),
      like Omarchy's per-theme backgrounds. The theme tab shows that theme's folder.
- [ ] Base wallpapers for each theme (Alex picks them; only use images whose licence allows it).
      Download them on first run from a separate `pyralis-wallpapers` repo so the app stays small. (? ask Alex about this, maybe we only keep 1 example walllpaper per theme)
- [ ] "Add to theme" action in the picker (copy the selected wallpaper into a theme folder)

## v0.4 — easy to install for other people
- [ ] Version number + GitHub Releases (zip of the built app)
- [ ] Homebrew tap `WazzoMC/homebrew-tap`: start with a formula that builds from source
      (`brew install wazzomc/tap/pyralis`) so no paid Apple notarization is needed;
      move to a signed + notarized cask later if Alex gets an Apple Developer account
- [ ] Dotfiles install script installs Pyralis via the tap (always the latest version)
- [ ] Launch at login built in (`SMAppService.mainApp.register()`)
- [ ] Small settings window: hotkeys, wallpaper folders, what a theme changes

## Later ideas
- [ ] Theme more apps: Starship palette, btop, bat, fzf, macOS accent colour
- [ ] Live theme preview while browsing the theme picker
- [ ] Companion modules: power menu (Hyprland-style full-screen lock/sleep/restart/shut down),
      study mode (one hotkey: Do Not Disturb + study workspace + Pomodoro in the island),
      dashboard (calendar, weather, now playing, stats, to-dos)


## SHIP
- [ ] update readme for users with all info
- [ ] why does one need apple developer tools / xcode to use the app? Can we make it so that its not needed?
- [ ] ask what else to do for it to be ready to be shipped
