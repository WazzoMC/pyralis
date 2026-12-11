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
      Alex, 29 Nov 2026: also the **dynamic** macOS wallpapers (the ones that change with the time of day
      or with light/dark mode). Later, after v1.0.

- [x] Base wallpapers for each theme: separate public repo `WazzoMC/pyralis-wallpapers`. On first start
      Pyralis creates `~/Pictures/pyralis-wallpapers` + theme folders and downloads the repo zip once
      (skipped if the folder already has pictures, retried on picker open if offline, never replaces files).
- [-] (I will not do this)"Add to theme" action in the picker (copy the selected wallpaper into a theme folder)
- [x] App icon ✅ — new "Ember v3" icon. `Resources/AppIcon.icns` is what `build.sh` puts in the app;
      the source `assets/AppIcon.svg` and `assets/AppIcon-1024.png` (shown at the top of the README) live in `assets/`.

## The road to v1.0 (planned 28 Nov 2026)
Order decided with Alex: **ready for strangers (v0.4) → installing + updates (v0.5) → v1.0 public release →
themes system (v1.x)**. Why this order: someone who isn't Alex needs a way to see, quit and restart Pyralis,
and shortcuts that work without a Hyper key, before an installer is any use. The themes system (themes as
files) is a big design job that can be added after 1.0 without breaking anyone.
Signing: **free first** (no paid Apple Developer account for now). Downloads are ad-hoc signed, so the
first open needs System Settings › Privacy & Security › "Open Anyway"; the README explains it. Everything
is set up so adding Developer ID signing + notarization later ($99/year) is one extra build step.

## v0.4 — ready for strangers
- [x] **Menu bar dropdown** (`MenuBar.swift`, an `NSStatusItem` with a template "flame" SF Symbol; the menu
      is built once, nothing runs while closed): version, Wallpaper Picker, Theme Picker (shortcuts shown),
      Open Wallpaper Folder, Open Config File, Launch at Login ✓, Quit. `showMenuBarIcon` (default true)
      hides it; reopening Pyralis while it runs opens the wallpaper picker, so there's always a way in.
      Still to add: Check for updates (v0.5).
- [x] **Launch at login** built in (`SMAppService.mainApp`, shows up in System Settings › General ›
      Login Items), toggled in the menu and offered in the welcome window.
- [x] **Changeable shortcuts** in config.json: `wallpaperShortcut` / `themeShortcut` ("hyper+b",
      "ctrl+option+space", "cmd+shift+f5" …; `""` = none; Shortcuts.swift). Needs ctrl, option or cmd so
      it can't steal normal typing; a typo falls back to the default and logs it. Re-registered whenever
      config.json is read again (menu or picker opens), and the menu shows the current ones. A shortcut
      recorder in a small settings window can come later (v1.x).
- [x] **Welcome window on first start** (Welcome.swift; created when shown, destroyed when closed): the
      shortcuts, the menu bar flame, the apps a theme will change (only ones on this Mac, a tick each →
      `applyX` via `Store.updateConfig`, which keeps unknown keys and never overwrites a broken config.json),
      Launch at Login (ticked by default). Starter wallpaper download and editor/Obsidian theme installs wait
      until "Start using Pyralis" (or Esc). `state.json` `welcomeShown` makes it show once on its own
      (existing users see it once too); flame › **Welcome…** opens it again any time (Launch at Login then
      shows the current state, and unticking it turns it off). A normal window: movable, resizable (the middle
      scrolls, the Start button stays at the bottom), minimisable; opens sized to its content. `--welcome`
      launch option opens it for testing.
      Tried a borderless always-on-top panel (so tiling WMs can't put it on another workspace) but Alex
      preferred a normal window, like other apps' welcome screens.
- [x] Works on any Mac setup: no errors or log spam without OmniWM, OmniShell, Ghostty, etc.
  Missing apps are skipped quietly (a normal start logs nothing). Apps are found anywhere (bundle id,
  not only /Applications); tools in Homebrew, MacPorts, Nix, ~/.local/bin, ~/.cargo/bin, mise.
  Ghostty without a config file gets one. Warnings that repeated on every theme change are logged
  once. A typo in config.json or a shortcut that didn't work shows as a warning at the top of the
  flame menu and in the picker (most people never read the log). An empty picker says if the
  starter download failed.

## v0.5 — installing and updates ✅ (done 29 Nov 2026, released as v0.5.0)
- [x] Universal build (Apple silicon + Intel). `scripts/make-app.sh` builds both in one go
  (`swift build --arch arm64 --arch x86_64`, ~8 s extra on a clean build) into `.build/Pyralis.app`
  without installing it, so the release build can use it; `build.sh` runs it, then installs. Both halves
  need macOS 14; the Intel half was tested under Rosetta.
- [x] Offer to move to /Applications when started from elsewhere (Downloads, the DMG): macOS runs
  quarantined apps from a hidden copy there, which breaks Launch at Login.
  `Mover.swift`: asks once at start (Move / Not Now, "Don't ask again" → `dontOfferMove` in state.json),
  copies to /Applications (~/Applications if not writable), removes the quarantine mark, restarts from
  there. Same or newer version already in Applications → opens that one, no question; older → replaced
  (old one to the Bin). The original isn't deleted (Downloads would trigger a permission popup).
  Builds inside .build/ are never moved.
- [x] One version number (in one place), shown in the menu's About.
  The `VERSION` file (now 0.4.0). build.sh writes it into Info.plist (both CFBundleShortVersionString
  and CFBundleVersion); the release build and Sparkle will read the same file. Flame › About Pyralis
  opens the standard Mac About window (icon, version, GitHub link, MIT licence line).
- [x] GitHub Actions builds the app on every version tag (`v0.5.0`, …) and attaches it to a GitHub Release,
      so users never need Xcode or the developer tools.
      `.github/workflows/release.yml` + `.github/release-notes.md` (install steps incl. Open Anyway).
      Tag → build with scripts/make-app.sh, zip with ditto, `gh release create`; manual "Run workflow" →
      build only (zip as artifact). First test run passed 29 Nov 2026 (macos-latest, Swift 6.3.3; the
      downloaded app: valid signature, arm64 + x86_64, macOS 14+). The tag-triggered publish runs for
      real with the v0.5.0 release.
- [x] DMG ("drag Pyralis to Applications") on the release page.
      Made (29 Nov 2026): `scripts/make-dmg.sh` with dmgbuild 1.6.5 (pinned, installed into
      .build/dmgbuild-venv, Alex OK'd the download) + `scripts/dmg-settings.py` (layout) +
      `assets/dmg/background.tiff` (drawn by `scripts/dmg-background.swift`). Light Catppuccin Latte
      background because Finder writes icon names in dark grey over a picture even in dark mode; the
      picture is 1920×1200 so tiled/resized windows stay filled. The release build attaches the DMG next
      to the zip. Test run on GitHub passed 29 Nov 2026: DMG 1.9 MB, checksum valid, same window layout,
      the app inside signed with arm64 + x86_64.
- [x] Homebrew tap `WazzoMC/homebrew-tap` with a cask: `brew install --cask wazzomc/tap/pyralis`
      (check how Homebrew handles unsigned apps by then).
      Checked 29 Nov 2026 (Homebrew 7): homebrew/cask refuses casks that fail Gatekeeper since 1 Sep 2026
      and `--no-quarantine` is gone, so a own tap it is. Taps must be trusted (`brew trust`), but
      `brew install --cask wazzomc/tap/pyralis` (fully qualified) trusts that cask by itself. We do NOT
      strip the quarantine flag in a postflight (bypasses the user's Gatekeeper approval; Homebrew calls
      it out): the cask's caveats explain Open Anyway instead. Notarization later removes that step.
      Done: master cask `packaging/homebrew/pyralis.rb` (passes `brew style`; installed + uninstalled
      fine from a temporary local tap with the local DMG); the release build copies it into the tap
      with the new version + sha256 (needs the `TAP_TOKEN` secret; without it, it just warns).
      Public repo WazzoMC/homebrew-tap created (README with install/update/uninstall), TAP_TOKEN added
      (expires 29 Nov 2027). Test run 29 Nov 2026: the token works and the generated cask is right (test
      runs show it but don't push). First real push: the v0.5.0 release. Works for other people only
      once WazzoMC/pyralis is public (Homebrew downloads the DMG from its release page).
- [x] Updates: Sparkle, with "Check for updates…" in the menu. Checks only when Pyralis starts and when
      clicked, never on a background timer. Homebrew users can also `brew upgrade`.
      Built 29 Nov 2026: Sparkle 2.10.1 (exact pin, SwiftPM) → `Updates.swift`, menu item, framework
      embedded by make-app.sh (verified `codesign --deep --strict`; runs, 11 MB footprint). Feed:
      `releases/latest/download/appcast.xml`, written + EdDSA-signed by `scripts/make-appcast.sh` in the
      release build (secret SPARKLE_PRIVATE_KEY). Cask: `auto_updates true` (so `brew upgrade` skips it;
      `brew upgrade --greedy` still works). Updates installed by Sparkle carry no quarantine, so no
      Open Anyway after the first install. Cask now passes `brew style` (desc without "Mac",
      `depends_on macos: :sonoma`). Signing key made by Alex (private: login Keychain + his backup +
      secret SPARKLE_PRIVATE_KEY; public: packaging/sparkle-public-key.txt).
      End-to-end test on this Mac (local feed via `defaults write … SUFeedURL`): 0.4.0 found a pretend
      0.4.1, showed it in front, downloaded it, "EdDSA signature is correct", installed, restarted as
      0.4.1 with no quarantine flag. Sparkle logs that the ad-hoc code signatures differ (they always do
      between ad-hoc builds) and relies on EdDSA; Developer ID signing later makes both match.
      Seen with OmniWM: after the download, the "Install and Relaunch" window stayed behind until the
      flame was clicked. Fixed for everyone: DockIcon.swift shows a Dock icon + app menu (About, Check for
      Updates…, Hide, Quit, ⌘M/⌘W) while any Pyralis window is open (welcome, Sparkle's, About), so ⌘Tab,
      the Dock and window managers find it; clicking it brings the window back. Verified: app type
      "UIElement" → "Foreground" while the welcome window is open.
      Alex: Macs mostly sleep, so start-only checks are too rare → also check after waking from sleep, at
      most once a day (didWakeNotification, 60 s later so Wi-Fi is back; no repeating timer).
      Uninstall/zap now also removes Sparkle's files (Caches + HTTPStorages + Preferences for the bundle id).
      Alex: no popups out of nowhere → automatic checks are silent. `installUpdatesAutomatically` (config +
      welcome tick, default true): Sparkle downloads quietly and Pyralis installs + restarts while nothing
      is on screen (tested: 0.4.0 → 0.4.1 in ~2 s, no window). Needed `SUAllowsAutomaticUpdates = true` in
      Info.plist (Sparkle disallows quiet downloads when its own timer checks are off). Off: only
      `checkForUpdateInformation` + "Update to Pyralis x.y.z…" in the menu (first try let Sparkle prepare a
      hidden window with WebKit: 12 → 23 MB; fixed, back to 12 MB).
      Measured idle (29 Nov 2026): 0.0% CPU, 0 energy impact, ~0 wakeups, 12 MB footprint; start-up incl.
      the update check: 0.11 s CPU in total.
      GitHub test run passed 29 Nov 2026: DMG + zip + appcast.xml; the zip's EdDSA signature verifies with
      the public key (`sign_update --verify`); the app inside has the feed, the key,
      SUAllowsAutomaticUpdates and Sparkle.framework, and passes `codesign --deep --strict`.
- [x] README rewritten for regular users: install (incl. "Open Anyway"), first start, what Pyralis changes
      and how to undo it, updates.
      Done 29 Nov 2026: README is now ~200 lines for regular users (what it is, install via DMG or
      Homebrew incl. the Open Anyway steps, first start, everyday use, what a theme changes, updates,
      resource use, privacy, settings, help, uninstall). Details moved to `docs/`: settings.md (every
      setting + recipes), what-pyralis-changes.md (per app, shell setup, every file, full undo),
      troubleshooting.md (+ Open Anyway, updates, Homebrew, checking resources), building.md (from
      source, scripts, how a release happens). All internal links checked. Fixed the old claim that the
      wallpaper download was the only time Pyralis goes online (Privacy section lists all three).
      Still to add: screenshots / a short GIF of the picker and a theme switch (Alex, with ⌘⇧5).
- [x] Dotfiles install script installs Pyralis via the tap (always the latest version)
      Done 29 Nov 2026 in WazzoMC/macos-dotfiles: `install.sh`, run with
      `curl -fsSL https://raw.githubusercontent.com/WazzoMC/macos-dotfiles/main/install.sh | bash`.
      Installs Homebrew if missing, clones/updates the dotfiles to ~/.local/share/macos-dotfiles,
      `brew bundle` (Brewfile = the rice incl. `cask "wazzomc/tap/pyralis", trusted: true` and Raycast;
      Alex's own tools moved to Brewfile.extras, asked; vorssaint dropped), copies config/* into ~/.config
      (backs up anything it replaces to ~/.config-backup/<date>/, skips identical ones), asks before:
      ~/.zshrc line, macos.sh, setup-low-power.sh. Ends with the manual steps and opens Pyralis.
      Tested twice in a fake home with a pretend brew (copies + backup, then "already the same").
      install-pyralis.sh (build from source) replaced. Repo cleaned: Pyralis's state.json and generated
      files, old backups and OmniWM's example profiles untracked; config.json (Alex's settings) stays.
      Works for strangers once both repos are public and v0.5.0 is released.
- [x] **Shell setup for fzf and bat in the installer.** Pyralis itself never edits shell config (trust).
      Solved without touching people's own lines: install.sh asks, then appends
      `source ~/.config/zsh/rice.zsh` at the END of ~/.zshrc, so rice.zsh runs last and wins: it already
      sets FZF_DEFAULT_OPTS_FILE (Pyralis's colours) and resets FZF_DEFAULT_OPTS (drops old --color),
      and now also `unset BAT_THEME` (29 Nov 2026), so bat reads ~/.config/bat/config.

## v1.0 — public release 🎉 ✅ (done 30 Nov 2026, released as v1.0.0)
- [x] Everything above done, tested on a fresh macOS user account, release notes written.
  Second fresh-account test, 30 Nov 2026 ("Pyralis Test", the 1.0.0 DMG from /Users/Shared with a
  quarantine flag): install + Open Anyway, welcome (mentions Restore), starter download, ⌥B/⌥⇧B, themes
  (icon style Tinted ✓), macOS theme, Restore twice with a theme in between, About 1.0.0, Launch at Login:
  all worked. Check for Updates said "error retrieving update information": the repo was still private,
  so releases/latest/download/appcast.xml gave anonymous users a 404. Fixed by making the repo public.
  Release notes: .github/release-notes/v1.0.0.md.
  Fresh-account test, 29 Nov 2026 (user "Alex2", real v0.5.0 DMG from /Users/Shared with a Safari
  quarantine flag): DMG window, drag to Applications, Open Anyway, welcome window, flame menu, both
  pickers, themes (light/dark + colours), About and Launch at Login all worked. Starter download and
  Check for Updates hung for ever: the log said the connections were waiting for NordVPN ("VPN is
  inactive", kill switch; Safari failed too), so not a Pyralis bug. Fixed anyway: the starter download
  gives up when nothing has arrived after 45 s, and the picker says it couldn't download (tested on a
  dead address + a real download). The window-focus glitches in that account happened with Pyralis quit
  too (something else on the Mac). Still to try on a plain Mac: Sparkle's windows coming to the front.
- [x] Release page: "What's new" came out empty for v0.5.0 (GitHub only lists pull requests; Alex commits
  straight to main) → have the release build list the commit messages since the last tag, or write a
  few lines per release. Also put the real version in the install steps instead of "x.y.z".
  Done 29 Nov 2026: `scripts/release-notes.sh [version]` prints the page: install steps
  (`.github/release-notes/install.md`, real version filled in), "What's new" from the optional
  `.github/release-notes/vX.Y.Z.md`, then every commit message since the previous tag (minus the
  "Pyralis X.Y.Z" release commit) + a compare link. The workflow checks out the full history
  (fetch-depth 0), writes the notes on every run (visible in test runs' logs) and publishes with them.
  Tested locally for 0.5.0 and a pretend 0.5.1, with and without a handwritten file.
- [x] Screenshots / a short GIF in the README (Alex, ⌘⇧5).
  29 Nov 2026: README top now has shields.io badges (release, downloads, stars: live once the repo is
  public; macOS 14+, Apple silicon + Intel, MIT: static), the theme picker as the big picture, and a
  Showcase section with the wallpaper picker (`assets/screenshots/`, 1600 px JPEGs, ~300 KB each).
  Still to do: a 10–15 s video of a theme switch (re-record with a neutral desktop: no GitHub profile,
  no Finder with project names; shrink under 10 MB, upload through GitHub's web editor so it plays
  inline) and "whole Mac follows" shots. The first rice shots showed Alex's profile/location, kept out.
- [x] Starter wallpapers: check they're OK to share before going public (some are anime/fan art by
  other people). Keep free-to-use ones, credit artists, or swap the rest (WazzoMC/pyralis-wallpapers).
  30 Nov 2026: README has a "Wallpaper credits" note (not Alex's; artists can ask for credit or
  removal through an issue on pyralis-wallpapers). Checking each picture is still to do.
- [x] **Option+B by default** (30 Nov 2026): new installs get `option+b` / `option+shift+b` instead of
  `hyper+b` / `hyper+shift+b` (most people have no Hyper key). Existing configs keep what they have.
  Docs say what it costs (Option+B no longer types ∫ or jumps a word back in a terminal) and how to
  use Hyper instead.
- [x] **Calmer picker** (30 Nov 2026, `"minimalPicker": true`; off by default so new people see the
  keys, and with it off everything shows as before): the key hints at the bottom only fade in when the mouse comes
  near them; the folder tabs only when you press ↑/↓ (gone 2.5 s after the last press, one sleeping
  Task, no timer) or move the mouse near them. Both keep their space, so the cards never move. Mouse
  tracking is `onContinuousHover` (only runs while the picker is open and the mouse moves). A config
  problem pill always shows.
- [x] **Bug (found in the fresh-account test, 29 Nov 2026):** applying a theme changed the accent colour
  (Orange) and the folder colour, but **Icon & widget style stayed on "Dark" (Auto)** instead of going to
  **Tinted**, so the icons never get the theme's colour. Alex: a theme should set **Tinted + Auto**.
  Also: this macOS's Appearance page has a new layout (Default / Dark / Clear / Tinted with an
  Always / Auto switch, and Folder color as its own row), so the style numbers `setIconTint` assumes
  (0–2 Default, 3–5 Clear, 6–8 Tinted, each Auto/Light/Dark) are probably out of date. Find the real
  values on this macOS (set each style by hand, read them back), then set Tinted + Auto, keeping the old
  numbering for older macOS. Screenshot: `/Users/Shared/Screenshot 2026-11-29 at 17.49.26.png`.
  Fixed 30 Nov 2026: the numbers were fine. macOS 27 still has exactly nine styles (saved as
  `RegularAutomatic/Light/Dark`, `ClearAutomatic/…`, `TintedAutomatic/…`; System Settings' "Default"
  and "Dark" buttons are both Regular), and Alex's Tinted + Auto read back as 6 = `TintedAutomatic`.
  The real bug: `setIconTint` kept your style family (Regular stayed Regular). It now always sets 6
  (Tinted + Auto), which means the same on older macOS. docs/what-pyralis-changes.md updated.
- [x] **A "macOS" theme: the Mac's own look** (Alex, 29 Nov 2026; done 30 Nov 2026):
  accent Multicolor (or Blue), text highlight Automatic, icon & widget style Default (Auto), folder colour
  Automatic, light/dark Auto, and macOS's own wallpapers (the picker's macOS tab). Doubles as the easy
  way back to Apple's colours after trying the other themes.
  Plan (30 Nov 2026): "looks like Apple made it", following light/dark on its own where an app can.
  - [x] Step 1, the Mac: `ThemeDef.auto` (id `macos` = the picker's macOS tab, no wallpaper folder; with
    it on, the macOS tab comes first). Light/dark Auto via `SLSSetAppearanceThemeSwitchesAutomatically`
    (the function Apple's Shortcuts uses; any other theme turns Auto off again). Accent/highlight keys
    removed (= Multicolor, Automatic), icon style 0 + folder colour 0 (Default Auto, Automatic).
    Wallpaper: last pick in the macOS tab, else Sonoma.heic. OmniWM borders Apple blue → purple.
  - [x] Step 2, terminals: Ghostty `theme = light:Apple System Colors Light,dark:Apple System Colors`
    (switches by itself). The rest take one set of colours, so the macOS theme has a light flavour
    (`ThemeDef.macOSLight`, id `macos-light`, `flavour(dark:)`): Kitty/WezTerm/Alacritty (TerminalColors
    `macos` / `macos-light`), Starship/fzf/bat (`ansi`)/btop/eza/lazygit/tmux get the current one, and
    the other when macOS switches: PyralisApp listens for `AppleInterfaceThemeChangedNotification`
    → `Applier.followAppearance` (only while the macOS theme is on; no timer). OmniShell bar: its own
    `native` theme.
  - [x] Step 3, editors: VS Code/VSCodium/Cursor `window.autoDetectColorScheme: true` +
    `workbench.preferredLight/DarkColorTheme` = Default Light/Dark Modern (any other theme sets it back to
    false; `Editors.setSetting` edits one line of settings.json). Neovim `default`, now in the fixed-colours
    group (follows each switch, open windows reload). Obsidian: own theme (`cssTheme` "") + "system".
    Zen accent Apple blue.
- [x] Before making the repo public: scan the files and the git history for secrets (old commits
  become public too). Personal notes are already split off (29 Nov 2026): `CLAUDE.local.md` (Alex's
  voice: mentor style, learning, git himself, his setup) is git-ignored; `CLAUDE.md` keeps the project
  rules. Older commits still contain the earlier personal lines (nothing secret); decide whether to
  rewrite history before going public.
  Scanned 30 Nov 2026 (all 49 commits, every ref, by hand: no gitleaks): **no secrets.** No private keys,
  tokens or passwords; `SPARKLE_PRIVATE_KEY` / `TAP_TOKEN` only as secret names; `sparkle-public-key.txt`
  is the public half (45 bytes). Images: only the icon, DMG background and 3 screenshots, no GPS data.
  The old CLAUDE.md lines are harmless ("Owner: Alex (beginner…)", his setup). The two commits with an
  AI credit line exist only in `refs/original/…` (a local filter-branch backup), not on GitHub.
  Email done 30 Nov 2026: GitHub's "keep my email private" + "block pushes that expose it" on, git's
  global user.email = the noreply address, and `git filter-repo --mailmap` rewrote all commits (files,
  messages and dates checked identical to a `--mirror` backup), then force-pushed `main` + both tags with
  the Release workflow disabled for the moment (no runs started; releases untouched).
  Old personal lines in CLAUDE.md kept (harmless). Delete `../pyralis-backup.git` once happy (it still
  has the old history with the gmail).
- [x] if people already have their own themes and setups installed, how can they easily back up everything and like when they install pyralis, they try some themes, they dont like it, how can they easily go back to how everything was before?
  Done 30 Nov 2026: **flame › Restore Original Setup…** (also `open -a Pyralis --args --restore`), `Restore.swift`.
  Confirms first, then: files Pyralis created (`created-files.json`, noted by `writeIfChanged`) are removed
  (Pyralis-only files) or moved aside (shared ones); every `.pyralis-backup` found in the places Pyralis
  edits (scanned on click, so older backups count too; symlinked folders followed) is copied back and kept,
  so restore → theme → restore works any number of times; macOS colours + icon style (names → numbers,
  order checked on macOS 27) + light/dark (now in the colours backup) and the wallpaper
  (`original-wallpaper.pyralis-backup.json`, saved before the first wallpaper change) come back. Files
  that might hold hand edits are saved as `.pyralis-before-restore` first. `state.restored` clears the
  picker's active mark and stops the Neovim plugin file coming back at start. The welcome window says it.
  Tested in a fake home (`CFFIXED_USER_HOME`) with the real app: every case as expected.

## v1.x — the themes system
- [x] Fix the glitch that happens when I use OPT instead of HYPR 
- [x] Themes as files instead of Swift code (a documented format: colours, wallpapers, per-app settings).
  Done 3 Dec 2026 (`ThemeFiles.swift`, format in `docs/themes.md`). One JSON file per theme, file name = id
  = wallpaper folder. Built-in: `Resources/themes/*.json` (exported from the old Swift code and checked
  identical field by field); your own: `~/.config/pyralis/themes/` (flame › Open Themes Folder; same name
  replaces a built-in). Only `palette` is required; card, terminal and macOS colours default from it, a
  missing app gets its own default look, and Ghostty gets a theme written from the terminal colours. Every
  value is validated (no quotes/backslashes/newlines, hex colours, repo patterns) since it lands in other
  apps' configs; mistakes skip the file and show as a flame menu warning. Comments allowed (JSON5).
  Read at start and when a picker or the menu opens (nothing while idle). VS Code extensions and Obsidian
  themes are only installed ahead of time for built-in themes. The macOS theme stays in Swift (behaviour,
  not colours). Theme picker order is now A–Z with macOS last, like the wallpaper tabs.
- [x] "Add to new theme" option (either in menu bar or theme selector" and basically you save the wallpaper that's on the main screen right now with all the settings in each app like: 1) all apps that Pyralis changes (Obsidian, code editors, etc... check what they currently are / how the user changed them and save it as a theme and also ig in that case a new folder gets added in the pyralis-wallpapers thingy) AND 2) all MacOS settings like appearance, folder color, highlight etc which pyralis changes!
  Plan (11 Dec 2026, with Alex): three flame-menu items. **Save Changes to <theme>…** writes your own
  `<id>.json` over the built-in one (theme + what you changed), **Reset <theme> to Original…** moves that
  file to the Bin, **Save as New Theme…** asks for a name and writes a new file + wallpaper folder. Spotting
  changes only when the flame menu opens (no watching). Steps:
  - [x] 1. Theme files can set all of System Settings › Appearance (11 Dec 2026): `macos.appearance`
    (light/dark/auto), `accent: "multicolor"`, `highlight`, `iconStyle` (the nine macOS styles,
    "tinted-auto"…), `iconColor`. `MacLook` + `ThemeDef.look` (Themes.swift) fill in the defaults; the
    built-in themes come out exactly as before (checked). docs/themes.md, make-a-theme.md updated.
  - [x] 2. Read back what's on the Mac and list what differs from the current theme (11 Dec 2026,
    `ThemeChanges.swift`): main screen's wallpaper (`desktopImageURL`, gives the real file), Appearance
    (`Appearance.current()`, through the same SkyLight object Pyralis writes with), OmniShell, Ghostty (last
    `theme =` line), VS Code/VSCodium/Cursor (`workbench.colorTheme` + the extension it comes from; not for the
    macOS theme, where the editor follows the Mac), Obsidian (last-used vault). Only `applyX` apps. Not read:
    palette-coloured apps, Neovim, bat. Test: `Pyralis --changes [theme id]` (docs/building.md). On Alex's
    Mac on the macOS theme it found exactly his four changes (wallpaper, Dark, Dark icons, Obsidian Minimal).
  - [x] 3. The three menu items (11 Dec 2026, `ThemeSaver.swift`, MenuBar.swift). Save Changes is greyed
    out while nothing differs (tooltip lists what does); Reset only shows over a saved version of a built-in
    theme (to the Bin, remembered wallpaper forgotten, original applied). The file = the theme's own file
    (yours → built-in → macOS from code via `ThemeJSON.dictionary`) + only the changed values, loaded with
    `ThemeLibrary.load` from a temporary folder before it's written; yours kept once as `.pyralis-backup`.
    Wallpaper: already in the folder → remembered, else copied in (" 2" for a different file with the same
    name). Ghostty's light/dark pair → the matching half. VS Code: your theme first, the theme's own as
    fallback, + the extension it comes from (read only when saving). Obsidian: repo from Pyralis's themes or
    Obsidian's community-css-themes.json (one download when saving); `apps.obsidian.repo` is now optional.
    Afterwards the theme is applied once (no wallpaper change) for the colour exports and hooks.
    Dry run: `Pyralis --changes [id]` also prints the file it would save.
    Alex's live test (11 Dec 2026): Save as New from the macOS theme worked, Save Changes greyed out right
    after (no false alarms). He found Restore Original Setup confusing next to them (sounds like it resets the
    theme). Decided with him: two buttons for two things: **Undo Changes to <theme>** (unsaved changes) (applies the theme again with its wallpaper, greyed
    out when nothing differs; also for the macOS theme) and **Undo to Original <theme>…** (was Reset … to
    Original…, back to the built-in one), and the whole-Mac one renamed **Restore Mac to Before
    Pyralis…**, moved down next to Quit, its dialog saying it's everything, not one theme.
  - [x] 4. The same for the macOS theme (11 Dec 2026). `themes/macos.json` holds only your changes:
    `macos` + the apps omnishell, ghostty, vscode, obsidian (anything else → a warning naming it); ThemeLibrary
    writes the macOS theme out as a theme file, puts them on top and reads it like any theme file. A saved
    Ghostty theme replaces the light/dark pair (`ghosttyFollowsMac`), a VS Code theme turns its Auto off
    (`vscodeFollowsMac`); the save window says what stops following the Mac. Saving the pair again removes
    the Ghostty entry. Alex: the wallpaper folder gets a `macos/` folder (made with the others), shown in the
    picker's macOS tab before macOS's own pictures; a non-Apple wallpaper saved into the macOS theme is
    copied there. Tested in a pretend home (`CFFIXED_USER_HOME`): good file → matching changes gone; extra
    keys and typos → warnings. `--changes` also prints theme-file warnings now.
  - [x] 5. Test, docs, roadmap (11 Dec 2026). Docs went in with each step (README, themes.md "Save your
    changes as a theme", what-pyralis-changes.md, building.md launch options, CLAUDE.md pictures rule + code
    map). Measured: the comparison when the flame menu opens takes ~7 ms (50 ms the first time); nothing runs
    while it's closed, no timers. On Alex's Mac right after saving Midnight Bloom: "No changes" (no false
    alarms with Ghostty, VS Code, Obsidian, wallpaper and Appearance all compared).
  - [x] Also asked for (11 Dec 2026): **Delete <theme>…** for your own themes (not built-in ones or macOS).
    Asks first; the theme file (+ its .pyralis-backup) and, ticked by default, its wallpaper folder go to the
    **Bin** (the window shows how many pictures); then the macOS theme is applied. A decided exception to the
    "never move a picture" rule, written into CLAUDE.md.
- [x] **Scroll through the pickers** (11 Dec 2026, asked for): two fingers left/right on a trackpad (or a
  mouse's scroll wheel) moves through the cards like ← →. A scroll monitor only while the picker is open
  (`Overlay.swift`, removed on close); trackpad steps add up, one card per 45 pt, following the fingers
  incl. the glide after a flick; up/down on a trackpad is ignored for now (diagonal swipes).
- [x] Resource check after the theme-saving work (11 Dec 2026, Alex asked): change detection only runs when
  the flame menu opens or a theme button is clicked (no timer, no watching). Idle: 0.00% CPU, 0 new wakeups
  (top's IDLEW is a running total), 0.01 s CPU in 30 s; fresh start 14 MB, 0.17 s CPU. 1, 20 or 200
  comparisons in a row all end at 10 MB (nothing kept). After a few minutes of real use the app was at
  77 MB (65 MB malloc), not from the comparison; still to find out which action keeps it (picker, theme +
  wallpaper switch) by measuring step by step with Alex.
- [x] add Janky borders, sketchy bar, etc... → done as **v1.2, colour exports** (below), 8 Dec 2026.
- [x] Docs: "how to make your own theme".
  Done 8 Dec 2026: `docs/make-a-theme.md`, a step-by-step guide for regular Mac users (text editor and
  TextEdit's plain text / smart quotes traps, the 13 palette colours explained, file name rules, wallpapers,
  optional fine-tuning and app names, common warnings, `.json.txt` files, sharing). `docs/themes.md` stays
  the full reference; README and themes.md link to the guide.
- [x] Picker layouts (8 Dec 2026, not planned, asked for): `pickerLayout` in config.jsonc, `Carousel.swift`.
  `"coverflow"` (default, as before) or `"strip"`: a minimal wall of tall, narrow, flat cards (172×460,
  corner radius 4) side by side, 6 pt apart, a staircase toward the edges (selected 1, neighbours 0.86, then ×0.9 per step, min 0.36), no
  names, outline or shadow; copied from a reference screenshot. Corner roundness per layout: `coverflowRoundness`
  (16) and `stripRoundness` (4); a new setting is added next to its neighbour in an existing config.jsonc. Tuned with an ImageRenderer preview.
- [x] Esc stopped working after a screenshot (8 Dec 2026): macOS gave the keyboard to the app behind the
  picker. While open, `Overlay.swift` takes it back when another app activates and the mouse is on the
  picker's screen (other screens keep theirs; screencaptureui/Screenshot/CleanShot/Shottr left alone).
- [x] Settings file with comments (8 Dec 2026): `config.json` → `config.jsonc` (JSONC), `ConfigFile.swift`.
  Written once with a note per setting, in groups; Pyralis then only changes single values in place, so
  your own comments stay. An older config.json is moved over once (kept as `config.json.old`).
- [ ] Official themes repo (like `WazzoMC/pyralis-wallpapers`) + a "Get more themes" button / menu item.
- [ ] Community themes.
- [ ] Settings window: shortcut recorder, wallpaper folder, which apps a theme changes.
- [ ] add bar and island modules to Pyralis in SwiftUI, like the power menu and dashboard already planned there. AeroSpace can tell it when you switch workspaces, so the workspace pills stay live. You'd get real SwiftUI animations, native performance, and full control. In effect it's "Quickshell for macOS," built the Mac way.
  - [x] Shortcut recorder (3 Dec 2026): flame › **Change Shortcuts…** (`ShortcutRecorder.swift`). Click a
        shortcut, press keys → saved to config.json and registered straight away. A local event monitor only
        while recording (no permission, nothing while idle); Pyralis's own hotkeys are off meanwhile. Esc
        cancels, Delete = none, "Use the defaults". Refuses keys without ⌃/⌥/⌘, ⌘-only combos (⌘Q…) and the
        other picker's shortcut; says so if another app has it. Caps Lock: via a Hyper key (Hyperkey /
        Karabiner), recorded as `hyper+…`; watching Caps Lock directly would need an always-on event tap.
- [x] Alex go and make more themes!! I want to make flexoki light, etc.. :)
  Done 8 Dec 2026 (asked for, ahead of the open items above), together with a new wallpaper set from
  Alex's `~/Pictures/7decwallpapers/wallpapers-by-theme` (204 pictures from wallhaven, 16 folders, credits
  in the wallpapers repo's `sources.md`; the old set is in the commit "Backup: wallpapers before the 7 Dec
  set" there). 7 new built-in themes, so every folder has a theme: Catppuccin Latte, Flexoki Dark,
  Flexoki Light, Kanagawa Wave, Osaka Jade, Ristretto (Monokai Pro Ristretto), Rosé Pine Moon. Colours
  from the official palettes (Ghostty's theme files for the terminal colours; Osaka Jade from Omarchy's
  old theme). Apps: Ghostty's own themes (Osaka Jade gets one written from its terminal colours), VS Code
  (catppuccin-vsc, RaillyHugo.one-hunter for Flexoki, kanagawa, rose-pine, Osaka Jade, Monokai Pro), Neovim (catppuccin-latte, kepano/flexoki-neovim, kanagawa-wave, rose-pine-moon,
  ribru17/bamboo.nvim, loctvl842/monokai-pro.nvim), Obsidian (Catppuccin, Flexoki, Kanagawa, Rose Pine,
  Osaka Jade, Monokai Ristretto). OmniShell has no Flexoki/Osaka Jade/Ristretto bar themes, so they use the
  closest: monolith, everforest, gruvbox. SketchyBar/JankyBorders follow through the colour exports.
  Starter set vs. Alex's own (8 Dec 2026, Alex's idea): his full set is copied to
  `~/Pictures/pyralis-wallpapers-personal` (no git; `wallpaperRoot` in his config.jsonc points there),
  and the `pyralis-wallpapers` repo keeps a small starter set: 59 pictures (3–4 per theme, at most 5 MB
  each, landscape and ≥2560 px where possible, no picture in two folders except one; a Marlboro F1 car
  swapped for koi), ~100 MB like the old ~70 MB. The starter zip only holds the latest files, not history.
  Same day, found by Alex: VSCodium stayed on Dark Modern for Osaka Jade. VSCodium and Cursor install from
  Open VSX, where Ocean Green and the shadesOfBuntu Flexoki extensions don't exist (and one missing id made
  the whole first-start install fail, retried every start). New optional `vscode.openVSXExtension` in theme
  files (`Editor.openVSX`, `extensionID(of:for:)`): Osaka Jade = tbcode-org.osaka-jade on Open VSX, Ocean
  Green in VS Code (no Osaka Jade on Microsoft's marketplace). Flexoki moved to One Hunter (on both).
  Monolith had no VS Code theme (Dark Modern): first Matte Black, then (Alex prefers black and white)
  Monochromator Dark Plain (beem.monochromator, on both stores): grey code, colour only for errors, diffs, debugging.

## v1.4 — make themes your own ✅ (done 11 Dec 2026, released as v1.4.0)
Everything ticked in the v1.x list since v1.3.0: saving your changes as a theme (Save Changes / Undo
Changes / Save as New Theme / Undo to Original / Delete, also for the macOS theme), theme files that set all
of System Settings › Appearance, Restore Original Setup renamed Restore Mac to Before Pyralis, scrolling
through the pickers, Vim keys + `pickerKeys`, starter wallpapers for new themes after an update, and the
config.jsonc hand-edit fix. Release notes: `.github/release-notes/v1.4.0.md`.

## v1.2 — colour exports ✅ (done 8 Dec 2026, released as v1.2.0)
A modular colour system, like pywal/matugen on Linux: Pyralis publishes the current theme's colours and
any app or script imports them, without Pyralis editing that app's config. Next to the per-app targets,
which stay as they are. Called v1.2 because v1.1.0 was already released (3 Dec 2026, shortcut recorder).
User docs: `docs/color-exports.md`.
Skipped in the v1.x list on purpose: "Add to new theme" is still open; Alex asked for this first.
- [x] **The colour contract** (`ExportColors` in `ColorExports.swift`): 15 fixed names, the same in every
  format: background, surface, overlay, text, subtext, accent, accent2, red, peach, yellow, green, blue,
  sapphire, lavender, mauve. From the theme (`colors.*`, then `palette.*`); new optional `colors.subtext`
  in theme files (default: text mixed 30% toward background, `mixHex`). Catppuccin and Rosé Pine got their
  official subtext (subtext0 `#A6ADC8`, Dawn's subtle `#797593`). Names may be added, never renamed or
  removed: a promise in `docs/themes.md` and `docs/color-exports.md`.
- [x] **Exports** to `~/.config/pyralis/colors/`: `colors.sh` (`export PYRALIS_ACCENT=0xffrrggbb`, plus
  `PYRALIS_ID/NAME/LIGHT`), `colors.lua` (`return { accent = 0xff…, id, name, light }`), `colors.json`
  (`#RRGGBB`, plus id/name/light and a `_note` key since JSON has no comments), `colors.css`
  (`--pyralis-accent`). Written in `applyFixedColors` (so also on macOS light/dark for the macOS theme) with
  `writeIfChanged`; names are quoted safely in every format because colors.sh gets *sourced* (a theme name
  like `$(…)` stays text; tested). `applyColorExports` (default true).
- [x] **Built-in reloads** (only if installed *and* running, checked with `pgrep -x`, nothing while idle):
  `sketchybar --reload` when the files changed (`applySketchyBar`); JankyBorders gets
  `borders active_color="gradient(top_left=<accent>,bottom_right=<accent2>)"` live (`applyJankyBorders`;
  `applyBorders` was taken by OmniWM). Only the active colour: inactive, width and style stay the user's.
  Never calls `borders` when it isn't running (that would start a second one). Not sent again if the same.
  No config is edited; configs opt in by sourcing the file with their own colours as fallback.
- [x] **`onThemeChange` hooks** (`Hooks.swift`): commands from config.jsonc only (never theme files), run
  with `/bin/sh -c` after **every** theme pick (Alex's choice, also when nothing changed) and light/dark
  switch, all in the background at once, 10 s limit each (terminate, SIGKILL 2 s later), PATH with the
  Homebrew & co. folders, env `PYRALIS_ID/NAME/LIGHT/COLORS`. stderr goes to a temp file (not a pipe, so
  `cmd &` can't hang it). Failures → NSLog + a flame-menu warning until it works again. Tested: success,
  exit codes, command not found, timeout, background job, env vars.
- [x] **Restore**: the colour files are in created-files.json, so Restore removes them (and the empty
  folder); then SketchyBar reloads, JankyBorders re-runs the user's own `bordersrc` (if running), and the
  hooks run once more with `PYRALIS_RESTORED=1`.
- [x] config.jsonc: new settings get the same layout as a fresh file (inline notes in "What a theme
  changes", a "Your own commands" group title). The line-by-line editor never changes a list setting or
  puts a comma after one (a multi-line `onThemeChange` stays intact; tested on a copy of Alex's config).
- [x] Docs: `docs/color-exports.md` (new), `settings.md`, `themes.md`, `what-pyralis-changes.md`,
  `troubleshooting.md`, README (short).
- [x] Found on the way: switching *to* the macOS theme applied the fixed-colour apps twice (macOS's
  light/dark notification arrives right after), which would have run the hooks twice: `followAppearance`
  now skips a flavour that's already applied. And an older bug: after Restore, a light/dark switch with the
  macOS theme active themed the apps again; now it waits until you pick a theme (`state.restored`).
- [x] Alex tested it for real (8 Dec 2026): his own SketchyBar colors.sh now reads the colour file and follows every theme. Released as **v1.2.0**.

## v1.3 — sixteen themes ✅ (done 8 Dec 2026, released as v1.3.0)
Not planned as a milestone: it grew out of "Alex go and make more themes!!" in the v1.x list (the details
are there). 7 new built-in themes (Catppuccin Latte, Flexoki Dark/Light, Kanagawa Wave, Osaka Jade,
Ristretto, Rosé Pine Moon), a new starter wallpaper set (59 pictures, ~100 MB), `vscode.openVSXExtension`
so VSCodium/Cursor get the right theme, and Monolith's black-and-white VS Code theme.
- [x] Follow-up: people updating from an older version didn't get the new starter wallpapers (they were only
      downloaded on the very first start), so the 7 new themes' folders started empty for them. Now state.json
      `starterThemes` lists the built-in themes that are done; a built-in theme not on it counts as done if its
      folder has pictures, otherwise one download fills only the empty themes' folders (never replacing a file,
      nothing else from the zip, like its README). An older state.json counts the 9 pre-1.3 themes as done, so
      starter pictures someone deleted there never come back. Your own themes are never filled.
- [x] Found on the way: `Store.updateConfig` wrote back every in-memory value that differed from
      config.jsonc, so a hand edit made since the last reload could be reverted when the shortcut recorder or
      welcome window saved a setting. Now it reads the file first, applies the change to that and writes only
      the settings the change touched (the in-memory settings then include your hand edits too).

## v1.4 — the picker your way (started 8 Dec 2026)
- [x] Vim keys in the pickers, and every picker key changeable: `pickerKeys` in config.jsonc, each action
      (left, right, up, down, apply, switch, random, close, config) with a list of keys, like
      `"left" : ["left", "h"]`. Arrows + h/j/k/l and q (close) by default. Special keys by name (matched
      by key code), anything else as one character (matched by what it types, so it follows the keyboard
      layout). The hint bar shows each action's first key. Typos, unknown actions, keys with modifiers and
      a key used twice → warnings. A group `{ }` is written one entry per line; one key may be a plain
      string (`"random" : "r"`), and the value is written back the way it was read so `updateConfig`
      leaves it alone.

## Later ideas
- [ ] **Templates**, like matugen: a file with `{{accent}}`-style placeholders that Pyralis fills in with
      the theme's colours (the same names as the colour exports) and writes to a path you choose, for
      apps that can't read the colour files themselves.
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



## SHIP (Alex's notes; all planned in "The road to v1.0" above, 28 Nov 2026)
- [ ] update readme for users with all info → v0.5
- [ ] why does one need apple developer tools / xcode to use the app? Can we make it so that its not needed?
      → v0.5: GitHub builds the app, users download it ready-made
- [ ] add Pyralis to background elements in menu bar by apple so you can change settings there as well!
      → v0.4 menu bar dropdown + launch at login (shows in Login Items)
- [ ] edit keybinds through pyralis menu bar → v0.4 in config.json (menu opens it), recorder in v1.x settings window
- [ ] how can users receive updates? → v0.5: Sparkle "Check for updates…" + `brew upgrade`
- [x] ask what else to do for it to be ready to be shipped → welcome window, launch at login, any-setup check

- [ ] make uninstaller / when you put the application app in the trash can does it also delete the plugins/dependencies it installed?
- [ ] 
