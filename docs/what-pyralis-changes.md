# What Pyralis changes, and how to undo it

[← Back to the README](../README.md)

Everything a theme changes, app by app, every file Pyralis touches, and how to put it all back.
Pyralis only changes the specific lines listed here and leaves the rest of each file alone. **Before it
changes one of your config files for the first time, it saves a copy of the original next to it** as
`<file>.pyralis-backup`.

**On this page:** [What a theme changes](#what-a-theme-changes) · [Shell setup](#terminal-apps-shell-setup) ·
[Editors, Obsidian and Neovim](#editors-obsidian-and-neovim) · [Wallpapers](#wallpapers) ·
[Transitions](#transitions) · [Every file](#every-file-pyralis-touches) · [Undo everything](#undo-everything)

## What a theme changes

Catppuccin · Tokyo Night · Gruvbox · Everforest · Nord · Rosé Pine · Kanagawa · Dracula · Monolith · [macOS](#the-macos-theme)

Applying a theme changes:

| What | How | Turn off with |
| --- | --- | --- |
| Wallpaper | The last wallpaper you picked for that theme (or the first one in its folder) | — |
| OmniShell bar | Sets `theme = "..."` in your bar profile's `shell.toml` | `"applyBar": false` |
| OmniWM window borders | Sets the border gradient colours in `~/.config/omniwm/settings.toml` | `"applyBorders": false` |
| Ghostty | Sets `theme = ...` in your Ghostty config (starts `~/.config/ghostty/config` if you don't have one) and reloads Ghostty live | `"applyGhostty": false` |
| Kitty | Writes the colours to `~/.config/kitty/pyralis-theme.conf`, adds `include pyralis-theme.conf` to `kitty.conf` once, and reloads Kitty live | `"applyKitty": false` |
| WezTerm | Writes the colours to `~/.config/wezterm/pyralis-theme.lua` and adds three lines that load it just before `return config` in your `wezterm.lua` (once). WezTerm reloads by itself | `"applyWezTerm": false` |
| Alacritty | Writes the colours to `~/.config/alacritty/pyralis-theme.toml` and adds it to `import` in `alacritty.toml` (once). Alacritty reloads by itself | `"applyAlacritty": false` |
| Starship prompt | Writes a `[palettes.pyralis]` section in `~/.config/starship.toml` and sets `palette = 'pyralis'`. Open tabs change at their next prompt | `"applyStarship": false` |
| fzf | Writes its colours to `~/.config/pyralis/fzf-colors` (see [the shell setup](#terminal-apps-shell-setup)) | `"applyFzf": false` |
| bat | Sets `--theme=` in `~/.config/bat/config`. Themes bat doesn't ship use `ansi`, which takes Ghostty's colours | `"applyBat": false` |
| btop | Writes `~/.config/btop/themes/pyralis.theme`, sets `color_theme = "pyralis"`, and a running btop reloads | `"applyBtop": false` |
| eza | Writes `~/.config/eza/theme.yml` (yours, if you had one, is kept as `theme.yml.pyralis-backup`). eza reads it every time, so `ls` changes straight away | `"applyEza": false` |
| lazygit | Replaces only the `theme:` block under `gui:` in lazygit's `config.yml` (adds it the first time). Used the next time lazygit starts | `"applyLazygit": false` |
| tmux | Writes `~/.config/tmux/pyralis-theme.conf` and adds `source-file` for it to your `tmux.conf` once. A running tmux loads it straight away. Skipped if your tmux already uses a theme plugin (Catppuccin, Dracula, Nord, …), so the two don't fight | `"applyTmux": false` |
| VS Code, VSCodium, Cursor | Sets `"workbench.colorTheme"` in `settings.json`. The themes are installed on first start (see below); if one is still missing, it uses VS Code's default light or dark theme for a moment, installs it and then switches. The macOS theme uses VS Code's own Auto instead (`window.autoDetectColorScheme` + `workbench.preferredLight/DarkColorTheme`) | `"applyVSCode": false` |
| Obsidian | Sets the community theme in each vault's `.obsidian/appearance.json` (and light/dark mode, unless the vault already follows the system). Open vaults switch straight away | `"applyObsidian": false` |
| Zen browser (**off by default**) | Sets Zen's **accent colour** (selected tab, highlights, buttons) with one line in each profile's `user.js`. Shows up the **next time Zen starts**. Your spaces and their gradients are never touched, so custom spaces and mods like Transparent Zen keep working. While this is on, Zen's own accent setting is reset to the theme's at every start | Off already; turn on with `"applyZen": true` |
| Neovim (LazyVim) | Adds `~/.config/nvim/lua/plugins/pyralis.lua` (the theme plugins, loaded only when used) and writes the current theme to `~/.config/nvim/pyralis-theme.lua`. Open Neovim windows switch straight away | `"applyNeovim": false` |
| Colour files (for any app) | Writes the theme's colours to `~/.config/pyralis/colors/` as `colors.sh`, `colors.lua`, `colors.json` and `colors.css`, for configs and scripts that read them. No app's config is edited for this. See [colour exports](color-exports.md) | `"applyColorExports": false` |
| SketchyBar | Runs `sketchybar --reload` when the colours change (only if it's running), so a config that reads `colors.sh` or `colors.lua` follows. `sketchybarrc` is never edited | `"applySketchyBar": false` |
| JankyBorders | Runs `borders active_color="gradient(top_left=<accent>,bottom_right=<accent2>)"` (only if it's running), which changes the active window border live. Your inactive colour, width and style stay; `bordersrc` is never edited | `"applyJankyBorders": false` |
| Your own commands | Runs the commands in `onThemeChange` (from your config.jsonc, never from a theme), in the background, 10 seconds each | Leave `"onThemeChange"` empty: `[]` |
| Light / dark mode | **Light** for Rosé Pine and Kanagawa, **Auto** for macOS, **dark** for all the others, like System Settings › Appearance. A light or dark theme turns Auto off, so it doesn't flip back at sunset | `"applyAppearance": false` |
| macOS colours | System Settings › Appearance: **Color** (the closest of Apple's 8), **Text highlight color** (the theme's colour mixed into its background) and **Icon, widget & folder color** (the theme's exact colour). **Icon & widget style** becomes **Tinted** + **Auto**, because only Tinted shows the colour and Auto follows light/dark mode (your old style is in the backup). Open apps recolour straight away. A theme file can choose each of these itself, plus light/dark/Auto ([theme files](themes.md#more-of-system-settings--appearance)) | `"applyMacColors": false` |

Rosé Pine and Kanagawa are **light themes**: the apps get their light flavours (Rose Pine Dawn and
Kanagawa Lotus) so everything matches macOS's light mode.

Any app that isn't installed is skipped, quietly. Pyralis finds apps wherever they are (not only in
`/Applications`) and command-line tools installed with Homebrew, MacPorts, Nix, cargo, pipx or mise.

**Do I need eza, lazygit and tmux on?** Those tools use your terminal's 16 colours by default, so if
your terminal follows the theme (Ghostty, Kitty, WezTerm, Alacritty), they already change with it.
Pyralis's theme files only pick exact shades on top. They're most useful in a terminal that doesn't
switch themes. Turning a setting off stops updates but leaves that app on the last theme's colours:
delete the file listed under [Every file Pyralis touches](#every-file-pyralis-touches) to go back to its defaults.

## Terminal apps: shell setup

fzf and bat read settings from your shell first, so two things in your `~/.zshrc` (or a file it
loads) would stop them from following the theme:

```bash
# fzf: read colours from the file Pyralis keeps up to date (instead of putting them in FZF_DEFAULT_OPTS)
[ -f ~/.config/pyralis/fzf-colors ] && export FZF_DEFAULT_OPTS_FILE=~/.config/pyralis/fzf-colors
export FZF_DEFAULT_OPTS="--border=rounded"   # other fzf options are fine here, just no --color

# bat: don't set BAT_THEME, it would win over ~/.config/bat/config
```

After that, fzf and bat change in every open tab the next time you run them.

## Editors, Obsidian and Neovim

**VS Code themes** are installed once, in the background, the first time Pyralis starts: all the theme
extensions, in every editor you have (VS Code, VSCodium, Cursor). Pyralis does it with the editor's
own command-line tool, the same as running `codium --install-extension mvllow.rose-pine` yourself,
so the editor doesn't need to be open. VS Code gets them from Microsoft's marketplace, VSCodium and
Cursor from Open VSX; a few themes use a different extension there (Osaka Jade). It's remembered per editor in `state.json`:

- An editor you install **later** gets its themes the next time Pyralis starts (log in, or restart
  Pyralis). Until then, picking a theme installs just that one on the spot.
- If you were **offline**, it tries again at the next start, and picking a theme installs it on the spot.

**Obsidian** works the same way: on first start, every vault gets the 9 matching community themes
(Catppuccin, Tokyo Night, Obsidian gruvbox, Everforest Enchanted, Obsidian Nord, Rose Pine, Kanagawa,
Dracula Official, Minimal), downloaded from their GitHub pages like Obsidian's own theme browser does.
Themes you already have are never replaced, and your notes are never touched. A vault you add later
gets them the next time Pyralis starts (or the one theme you pick, on the spot).

**Your own themes** ([theme files](themes.md)) work the same, except nothing is installed ahead of time:
their VS Code extension, Obsidian theme or Neovim plugin is only fetched when you pick the theme.

**Neovim:** on first start (or once you set up LazyVim), Pyralis adds its plugin file so lazy.nvim
downloads the theme plugins (a few small ones) the next time Neovim starts. Your colour scheme stays
your own until you pick a theme in Pyralis; from then on, open Neovim windows switch live.

## The macOS theme

The Mac's own look, and the easy way back to Apple's colours after trying the other themes:

- **Light / dark: Auto**, so the Mac switches by itself during the day.
- **Color: Multicolor**, **text highlight: Automatic**, **icon & widget style: Default** (Auto) and
  **icon, widget & folder color: Automatic**, the way a new Mac comes.
- **Wallpaper:** one from the picker's **macOS** tab: macOS's own, plus any you put in the `macos` folder of
  your wallpaper folder. Sonoma until you pick another.
- Window borders (OmniWM) in Apple's blue and purple, and OmniShell's own **native** bar theme.
- **Terminals in Apple's system colours:** Ghostty gets `theme = light:Apple System Colors Light,dark:Apple System Colors`,
  so it switches by itself. Kitty, WezTerm, Alacritty, Starship, fzf, bat, btop, eza, lazygit and tmux
  only take one set of colours, so Pyralis writes the light or the dark one, and the other one when
  macOS switches (macOS tells Pyralis; nothing runs in between). Neovim too: the built-in `default`
  colour scheme, and open windows switch live.
- **VS Code, VSCodium, Cursor:** their own Auto (`"window.autoDetectColorScheme": true`) with the built-in
  **Default Light Modern** / **Default Dark Modern**. Picking another theme sets it back to `false`.
- **Obsidian:** its own default theme, set to **Adapt to system**.
- **Zen** (if on): Apple blue as the accent.

Changed some of this and saved it (flame → **Save Changes to macOS…**)? Then those changes come on top,
from `~/.config/pyralis/themes/macos.json` ([how](themes.md#save-your-changes-as-a-theme)).
**Undo to Original macOS…** moves that file to the Bin.

## Light/dark mode and wallpapers per theme

Light or dark mode only switches at the moment you apply a theme. You can switch it back in System
Settings afterwards and Pyralis leaves it alone until you apply a theme again.

Pyralis remembers a wallpaper **per theme**. Switch to Nord and you get your last Nord wallpaper.
Switch back to Catppuccin and your Catppuccin wallpaper comes back.

## Wallpapers

Your wallpapers live in **`~/Pictures/pyralis-wallpapers`**, with one folder per theme:

```
~/Pictures/pyralis-wallpapers/
├── catppuccin/
├── catppuccin-latte/
├── dracula/
├── everforest/
├── flexoki-dark/
├── flexoki-light/
├── gruvbox/
├── kanagawa/
├── kanagawa-wave/
├── monolith/
├── nord/
├── osaka-jade/
├── ristretto/
├── rose-pine/
├── rose-pine-moon/
└── tokyo-night/
```

**The first time Pyralis starts** (right after installing), it creates this folder and downloads
the starter wallpapers into it from
[github.com/WazzoMC/pyralis-wallpapers](https://github.com/WazzoMC/pyralis-wallpapers) (about
100 MB, once). If you're offline, the theme folders start empty and Pyralis tries again the next time
you open the picker. A theme folder that already has pictures in it gets nothing added.

**When an update brings a new theme**, Pyralis downloads the starter set once more, but only adds
pictures to the new themes' folders, and only if they're empty. Starter pictures you deleted from
another theme don't come back.

After that the folder is yours:

- **Add a wallpaper:** drop a picture into a theme's folder. It shows up the next time you open
  the picker. Subfolders inside a theme folder work too.
- **Remove one:** delete it or move it out of the folder.
- **Keep the folder names exactly as above.** That's how Pyralis knows which theme a wallpaper
  belongs to. If you delete a theme's folder, it comes back empty next time.

Supported formats: JPG, PNG, HEIC, WebP, TIFF, BMP and GIF. Pictures that aren't inside a theme
folder are ignored.

**Pyralis never changes, moves or deletes your pictures.** In this folder it only ever creates
missing theme folders and adds the starter wallpapers to empty ones, once per theme (never replacing a file).
To keep your wallpapers somewhere else, see
[Use a different wallpaper folder](settings.md#use-a-different-wallpaper-folder).

## Transitions

When you pick a wallpaper, it doesn't just snap in, it animates. There are three:

| Name | What it looks like | Length |
| --- | --- | --- |
| `grow-left` | A soft-edged circle grows in from the left edge | 0.8 s |
| `grow-center` | A circle grows from the middle of the screen, a bit slower | 1.25 s |
| `wave` | A curtain with a flowing, wavy edge falls from the top | 1.1 s |

By default Pyralis uses **`shuffle`**: each time it picks one of the three at random, and never
the same one twice in a row.

You can also lock it to one transition, make your own circle (where it starts and how long it
takes), or turn transitions off. See the [recipes](settings.md#recipes).

A few things worth knowing:

- The animation plays **on the desktop**, behind your app windows. You see it on an empty
  workspace, or in the gaps around your windows.
- If **Reduce motion** is on (System Settings → Accessibility → Display), Pyralis skips the
  animation and changes the wallpaper instantly.
- Picking the wallpaper you already have does nothing.

## Every file Pyralis touches

| File | When | What |
| --- | --- | --- |
| `~/.config/pyralis/config.jsonc` | You edit it (Pyralis only changes single values: the welcome window, Change Shortcuts…, new settings) | Your settings, as JSON with comments. An older version's `config.json` is moved into it once and kept as `config.json.old` |
| `~/.config/pyralis/state.json` | Automatically | Your current theme and the last wallpaper per theme |
| `~/.config/pyralis/themes/` | You add theme files, or flame → Save Changes / Save as New Theme | Your own themes ([theme files](themes.md)). Pyralis writes one only when you save changes into a theme (an existing one of yours is kept once as `<theme>.json.pyralis-backup`), Undo to Original … moves your version of a built-in theme to the Bin, and Delete … moves a theme of yours to the Bin |
| `~/.config/omniwm/shell/<profile>/shell.toml` | Applying a theme | The `theme = "..."` line |
| `~/.config/omniwm/settings.toml` | Applying a theme | The border colour values |
| `~/.config/ghostty/config` | Applying a theme | The `theme = ...` line |
| `~/.config/ghostty/themes/pyralis-<theme>` | Applying a theme Ghostty has no theme for (most of your own) | Written by Pyralis from the theme's terminal colours |
| `~/.config/kitty/kitty.conf`, `pyralis-theme.conf` | Applying a theme (if Kitty is installed) | One `include` line added once; the colours file is written by Pyralis |
| `~/.config/wezterm/wezterm.lua` (or `~/.wezterm.lua`), `pyralis-theme.lua` | Applying a theme (if WezTerm is installed) | Three loader lines added once before `return config`; the colours file is written by Pyralis |
| `~/.config/alacritty/alacritty.toml`, `pyralis-theme.toml` | Applying a theme (if Alacritty is installed) | The colours file added to `import` once; the colours file is written by Pyralis |
| `~/Library/Application Support/com.mitchellh.ghostty/config(.ghostty)` | Applying a theme, only if it has a `theme = ...` line | That line. Ghostty reads this file last, so its theme would otherwise win |
| `~/.config/starship.toml` | Applying a theme | The `palette = ...` line and the `[palettes.pyralis]` section (added the first time) |
| `~/.config/pyralis/fzf-colors` | Applying a theme | Written by Pyralis (fzf colours) |
| `~/.config/pyralis/colors/colors.{sh,lua,json,css}` | Applying a theme (and macOS switching light/dark, for the macOS theme) | Written by Pyralis: the theme's colours for any app to read ([colour exports](color-exports.md)) |
| `~/.config/bat/config` | Applying a theme | The `--theme=` line (the file is created if bat is installed and it's missing) |
| `~/.config/btop/btop.conf` | Applying a theme | The `color_theme = ...` line |
| `~/.config/btop/themes/pyralis.theme` | Applying a theme | Written by Pyralis (btop colours) |
| `~/.config/eza/theme.yml` | Applying a theme (if eza is installed) | Written by Pyralis (an existing one is backed up once first) |
| `~/Library/Application Support/lazygit/config.yml` | Applying a theme (if lazygit is installed) | Only the `gui:` → `theme:` block |
| `~/.tmux.conf` (or `~/.config/tmux/tmux.conf`), `~/.config/tmux/pyralis-theme.conf` | Applying a theme (if tmux is installed) | One `source-file` line added once; the colours file is written by Pyralis |
| `~/Library/Application Support/{Code,VSCodium,Cursor}/User/settings.json` | Applying a theme | The `"workbench.colorTheme"` line (added if it's missing) |
| `~/.vscode/extensions`, `~/.vscode-oss/extensions`, `~/.cursor/extensions` | Once per editor on start, or applying a theme whose extension is missing | The theme extensions are installed by the editor's own `code` / `codium` / `cursor` tool |
| `~/Library/Application Support/zen/Profiles/<profile>/user.js` | Applying a theme (only with `"applyZen": true` and Zen installed) | One `zen.theme.accent-color` line (added once, then updated) |
| `<vault>/.obsidian/appearance.json` | Applying a theme | `cssTheme` (and `theme`, light/dark, unless it's `system`) |
| `<vault>/.obsidian/themes/<theme>/` | Once per vault on start, or applying a theme that's missing | The community theme is added (`manifest.json`, `theme.css`); existing themes are never replaced |
| `~/.config/nvim/lua/plugins/pyralis.lua` | Applying a theme | Written by Pyralis (theme plugins for LazyVim) |
| `~/.config/nvim/pyralis-theme.lua` | Applying a theme | Written by Pyralis (the current Neovim colour scheme) |
| macOS's global settings (`defaults read -g`) | Applying a theme | `AppleAccentColor`, `AppleAquaColorVariant`, `AppleHighlightColor`, and through macOS's own icon settings `AppleIconAppearanceTheme` / `AppleIconAppearanceTintColor` / `AppleIconAppearanceCustomTintColor`. Your originals (and your light/dark setting) are saved once first to `~/.config/pyralis/macos-colors.pyralis-backup.json` |
| `~/.config/pyralis/original-wallpaper.pyralis-backup.json` | Setting a wallpaper the first time | The wallpaper you had before, for Restore |
| `~/.config/pyralis/created-files.json` | Creating a file that wasn't there | The list of files Pyralis created, so Restore can remove them again |
| `<file>.pyralis-before-restore` | Restore Mac to Before Pyralis | The file as it was just before restoring, in case you had edited it by hand |
| `~/Library/Application Support/com.apple.wallpaper/Store/Index.plist` | Setting a wallpaper, if another Space still has an old one (`wallpaperAllSpaces`) | macOS's own wallpaper settings: every Space is pointed at the new picture, then macOS's wallpaper process is restarted to reload them. The original is backed up once to `~/.config/pyralis/wallpaper-store.pyralis-backup.plist`. |
| `~/Pictures/pyralis-wallpapers` | First start | Created, and the starter wallpapers are downloaded into it once. Later only missing theme folders are added, plus the starter pictures for a new built-in theme whose folder is empty, and a copy of your wallpaper when you save it into a theme (Save Changes / Save as New Theme; never replacing a file). Your pictures are never touched, except when you delete a theme of yours and leave "Also move its wallpaper folder to the Bin" ticked: then that theme's folder goes to the Bin. |
| `~/Library/Caches/Pyralis/thumbnails` | Automatically | Small preview images, safe to delete |

Pyralis only changes those specific lines and leaves the rest of each file alone. **Before it
changes one of your app's config files for the first time, it saves a copy of the original next
to it** as `<file>.pyralis-backup`. To undo everything, copy the backup over the file.

## Undo everything

**The easy way: flame → Restore Mac to Before Pyralis…** (or `open -a Pyralis --args --restore`). After you
confirm, Pyralis:

- puts every `.pyralis-backup` copy back over its file (the copies stay, so you can restore again later),
- removes the files it created that weren't there before (`pyralis-theme.*` and friends; a shared one,
  like a Ghostty config it started for you, is moved aside instead),
- puts back macOS's colours, icon style and folder colour, light/dark mode and your wallpaper,
- removes the [colour files](color-exports.md) and reloads SketchyBar and JankyBorders (your own
  `bordersrc`), so configs that read the files go back to their own colours, then runs your
  `onThemeChange` commands once more with `PYRALIS_RESTORED=1`.

Before it overwrites a file you might have edited by hand since, it saves that version next to it as
`<file>.pyralis-before-restore`. Not undone, on purpose: the editor and Obsidian themes it installed
(they're just extra choices in those apps), your wallpaper folder and Pyralis's own settings. Pick a
theme any time to use Pyralis again.

(Light/dark mode and the wallpaper are only saved since the version that added Restore. If you
started with an older one, pick those yourself in System Settings.)

**By hand**, for example after deleting Pyralis without restoring first:

1. Quit Pyralis: flame icon in the menu bar → **Quit Pyralis** (or open a picker and press ⌘Q).
   If you turned Launch at Login on, turn it off first in the same menu.
2. Delete `/Applications/Pyralis.app`.
3. Optional: delete `~/.config/pyralis` (settings), `~/Library/Caches/Pyralis` (previews) and the
   update checker's small files: `~/Library/Caches/io.github.wazzomc.pyralis`,
   `~/Library/HTTPStorages/io.github.wazzomc.pyralis` and `~/Library/Preferences/io.github.wazzomc.pyralis.plist`.
   (Installed with Homebrew? `brew uninstall --cask --zap pyralis` does steps 2 and 3.)
   Your wallpapers in `~/Pictures/pyralis-wallpapers` are yours to keep or delete.
4. Optional: put your apps back the way they were.
   - Restore any `*.pyralis-backup` file by copying it over the file next to it.
   - Delete the files Pyralis wrote: `pyralis-theme.*` in `~/.config/kitty`, `~/.config/wezterm`,
     `~/.config/alacritty` and `~/.config/tmux`; `~/.config/btop/themes/pyralis.theme`;
     `~/.config/eza/theme.yml`; `~/.config/nvim/lua/plugins/pyralis.lua` and `~/.config/nvim/pyralis-theme.lua`;
     `pyralis-*` in `~/.config/ghostty/themes`; `~/.config/pyralis/colors` (the colour files).
   - Remove the lines Pyralis added (each is marked with a `Pyralis` comment): `include` in `kitty.conf`,
     `source-file` in `tmux.conf`, three lines in `wezterm.lua`, the `import` entry in `alacritty.toml`,
     and in `starship.toml` set `palette` back and delete `[palettes.pyralis]`.
   - VS Code and Obsidian themes are normal extensions and themes: remove them in those apps if you like.
   - Zen: delete the `zen.theme.accent-color` line (and its `Pyralis` comment) from `user.js` in your Zen
     profile, then pick an accent colour in Zen's settings.
   - macOS colours and light/dark mode: pick your own in System Settings › Appearance. Your original
     colours are saved in `~/.config/pyralis/macos-colors.pyralis-backup.json` (saved once, before
     Pyralis first changed them; `null` means macOS's default). A custom text highlight colour is the
     easiest to lose; put it back with the value from that file, for example:
     `defaults write -g AppleHighlightColor "0.347331 0.357260 0.438001 Other"`, then reopen your apps.
   - If you followed the [shell setup](#terminal-apps-shell-setup), `FZF_DEFAULT_OPTS_FILE` can stay or go; fzf just uses its defaults
     once the file is gone.
