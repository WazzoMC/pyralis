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
- [ ] **Circle-reveal wallpaper transition**: when you pick a wallpaper, the new one grows out of a
      circle from the centre (or from the card) over the old one, then becomes the real wallpaper.
      Plan: borderless window at desktop level (above desktop icons, below app windows) showing the
      new image, animate a circular mask from 0 to the screen diagonal (~0.6 s, ease-out),
      then call `setDesktopImageURL` and remove the window. One window per screen.
- [ ] App icon (`AppIcon.icns` in `Contents/Resources`, `CFBundleIconFile`) — Alex will design/choose it later

## v0.3 — a wallpaper library that comes with themes
- [ ] On first launch create `~/Pictures/Pyralis/` with one folder per theme
      (catppuccin, tokyo-night, gruvbox, everforest, nord, rose-pine, kanagawa, dracula, monolith),
      like Omarchy's per-theme backgrounds. The theme tab shows that theme's folder.
- [ ] Extra sources: keep showing other folders (e.g. `~/Pictures/Wallpapers`) as extra tabs via
      `extraFolders` in config.json. Never write to those folders.
- [ ] Base wallpapers for each theme (Alex picks them; only use images whose licence allows it).
      Download them on first run from a separate `pyralis-wallpapers` repo so the app stays small.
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
