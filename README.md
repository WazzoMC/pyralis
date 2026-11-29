<p align="center">
  <img src="assets/AppIcon-1024.png" alt="Pyralis app icon" width="128">
</p>

# Pyralis

A small macOS app that switches **themes** and **wallpapers** for a riced Mac. Press a shortcut,
flick through your wallpapers in a 3D cover-flow picker, press Return, and the new wallpaper sweeps
in with a smooth transition.

Pick a theme and **your whole Mac follows**: wallpaper, light/dark mode, macOS's accent, highlight and
icon colours, the OmniShell bar and OmniWM borders, Ghostty, Kitty, WezTerm, Alacritty, Starship, fzf, bat, btop, eza, lazygit, tmux, Neovim,
VS Code / VSCodium / Cursor and Obsidian (plus Zen's accent colour, off by default). Nine themes: Catppuccin, Tokyo Night, Gruvbox, Everforest,
Nord, Rosé Pine, Kanagawa, Dracula and Monolith.

**Light as a feather:** while it waits for your shortcut, Pyralis uses 0% CPU, wakes up 0 times and
takes about 12 MB of memory, less than a single browser tab. No timers, nothing running in the
background; the picker only exists while it's open. Even checking for updates (at most once a day)
costs a fraction of a second. [The measurements](#resource-use).

It's the companion app for [WazzoMC/macos-dotfiles](https://github.com/WazzoMC/macos-dotfiles),
but it works on its own too, on any Mac: you don't need OmniWM, OmniShell, Ghostty or any of the
other apps. Pyralis changes the ones you have and quietly skips the rest.

> In old stories, the *pyralis* was a tiny winged creature that lived inside fire. This app is the little thing that keeps your setup lit and modern 🔥.

**Contents:** [Install](#install) · [Using Pyralis](#using-pyralis) · [Themes](#themes) ·
[Wallpapers](#wallpapers) · [Transitions](#transitions) · [Settings](#settings-configjson) ·
[Recipes](#recipes) · [Files Pyralis changes](#files-pyralis-changes) ·
[Resource use](#resource-use) · [Troubleshooting](#troubleshooting) · [Uninstall](#uninstall)

---

## Install

You need **macOS 14 (Sonoma) or newer** (Apple silicon or Intel) and Apple's developer tools. If you don't have the
developer tools yet, run `xcode-select --install` in Terminal first.

```bash
git clone https://github.com/WazzoMC/pyralis.git
cd pyralis
./build.sh
```

`build.sh` builds the app, puts it in `/Applications/Pyralis.app` and starts it. You won't see a
Dock icon. Pyralis runs quietly in the background, with a small flame icon in the menu bar, and
waits for its shortcuts.

Pyralis belongs in your Applications folder (Launch at Login needs that). If you ever open it from
somewhere else, like Downloads or a disk image, it offers to move itself there.

**The first time it starts**, a welcome window shows the shortcuts and lists the apps on your Mac
that a theme will change. Untick any you'd rather keep as they are, choose whether Pyralis starts when
you log in, and press **Start using Pyralis**. Only then does it download the starter wallpapers
and install the editor themes. Open it again any time from the menu bar: flame → **Welcome…**.

**Update:** go back into the `pyralis` folder and run `git pull && ./build.sh`.

**Start at login:** click the flame icon in the menu bar → **Launch at Login**.

A Homebrew install is planned, see [ROADMAP.md](ROADMAP.md).

---

## Using Pyralis

| Shortcut | What it does |
| --- | --- |
| **Hyper+B** | Open the wallpaper picker |
| **Hyper+Shift+B** | Open the theme picker |
| ← → | Move between cards |
| ↑ ↓ | Switch folder tab (wallpaper picker) |
| Return / Space / double-click | Apply the selected wallpaper or theme |
| R | Jump to a random card |
| Tab | Switch between the wallpaper and theme picker |
| , | Open the settings file (`config.json`) |
| Esc / click outside | Close the picker |
| ⌘Q (while the picker is open) | Quit Pyralis |

**Hyper** means Control+Option+Command pressed together. Most riced setups (including OmniWM and
the dotfiles above) turn Caps Lock into Hyper, so it's just **Caps Lock+B**. No Hyper key? Press
the three keys together, or [pick your own shortcuts](#use-different-shortcuts).

### The menu bar icon

Click the **flame** in the menu bar for:

- **About Pyralis**: which version you have, and a link to this page
- **Check for Updates…**: Pyralis also checks by itself when it starts and after your Mac wakes from
  sleep (at most once a day). Those checks never pop up anything: a new version downloads and installs
  quietly (Pyralis restarts in about a second while none of its windows are open). Prefer to decide
  yourself? Set `"installUpdatesAutomatically": false`: the menu then says **Update to Pyralis x.y.z…**.
- A **warning** at the top if something's wrong (a typo in `config.json`, a shortcut another app
  already uses). Click it to open the file.
- **Wallpaper Picker** and **Theme Picker** (the same as the shortcuts)
- **Open Wallpaper Folder** and **Open Config File**
- **Welcome…**: the welcome window again, to change which apps a theme changes
- **Launch at Login**: start Pyralis when you log in (it shows up in System Settings › General ›
  Login Items, where you can also turn it off)
- **Quit Pyralis**

Don't want the icon? Set `"showMenuBarIcon": false` in `config.json` and restart Pyralis. Opening
Pyralis again (from Spotlight or the Applications folder) while it's running always opens the
wallpaper picker, so there's still a way in.

### The wallpaper picker

The tabs along the top are:

1. **Your current theme** (for example "Catppuccin"), always first.
2. **The other themes**, A–Z, after a small divider, so you can borrow a Nord wallpaper while
   using Catppuccin.
3. **macOS**, after a second divider: Apple's own wallpapers that are on your Mac as pictures (the
   built-in ones like Sonoma and the Mac and iMac colours, plus any you've downloaded in System
   Settings). The last card, **More in System Settings**, opens System Settings › Wallpaper. Use it
   for the live and video wallpapers (Sequoia, Macintosh, Tahoe, the aerials), which aren't
   pictures, and for wallpapers you haven't downloaded yet. Once downloaded there, they show up in
   this tab too.

Each theme tab shows that theme's folder in [`~/Pictures/pyralis-wallpapers`](#wallpapers). Use
↑ ↓ to switch tabs and ← → to move between wallpapers.

Pick one and press Return. The wallpaper changes on every screen and every Space, and Pyralis
remembers it as the wallpaper for the current theme.

### The theme picker

Each card shows a theme's colours. Press Return to apply it. See [Themes](#themes) for what that
changes.

---

## Themes

Catppuccin · Tokyo Night · Gruvbox · Everforest · Nord · Rosé Pine · Kanagawa · Dracula · Monolith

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
| VS Code, VSCodium, Cursor | Sets `"workbench.colorTheme"` in `settings.json`. The themes are installed on first start (see below); if one is still missing, it uses VS Code's default light or dark theme for a moment, installs it and then switches | `"applyVSCode": false` |
| Obsidian | Sets the community theme in each vault's `.obsidian/appearance.json` (and light/dark mode, unless the vault already follows the system). Open vaults switch straight away | `"applyObsidian": false` |
| Zen browser (**off by default**) | Sets Zen's **accent colour** (selected tab, highlights, buttons) with one line in each profile's `user.js`. Shows up the **next time Zen starts**. Your spaces and their gradients are never touched, so custom spaces and mods like Transparent Zen keep working. While this is on, Zen's own accent setting is reset to the theme's at every start | Off already; turn on with `"applyZen": true` |
| Neovim (LazyVim) | Adds `~/.config/nvim/lua/plugins/pyralis.lua` (the theme plugins, loaded only when used) and writes the current theme to `~/.config/nvim/pyralis-theme.lua`. Open Neovim windows switch straight away | `"applyNeovim": false` |
| Light / dark mode | **Light** for Rosé Pine and Kanagawa, **dark** for all the others, like System Settings › Appearance | `"applyAppearance": false` |
| macOS colours | System Settings › Appearance: **Color** (the closest of Apple's 8), **Text highlight color** (the theme's colour mixed into its background) and **Icon, widget & folder color** (the theme's exact colour). Your icon style (Default, Dark, Clear, Tinted) is kept, set to Auto so it follows light/dark mode. Open apps recolour straight away | `"applyMacColors": false` |

Rosé Pine and Kanagawa are **light themes**: the apps get their light flavours (Rose Pine Dawn and
Kanagawa Lotus) so everything matches macOS's light mode.

Any app that isn't installed is skipped, quietly. Pyralis finds apps wherever they are (not only in
`/Applications`) and command-line tools installed with Homebrew, MacPorts, Nix, cargo, pipx or mise.

**Do I need eza, lazygit and tmux on?** Those tools use your terminal's 16 colours by default, so if
your terminal follows the theme (Ghostty, Kitty, WezTerm, Alacritty), they already change with it.
Pyralis's theme files only pick exact shades on top. They're most useful in a terminal that doesn't
switch themes. Turning a setting off stops updates but leaves that app on the last theme's colours:
delete the file listed under [Files Pyralis changes](#files-pyralis-changes) to go back to its defaults.

### Terminal apps: shell setup

fzf and bat read settings from your shell first, so two things in your `~/.zshrc` (or a file it
loads) would stop them from following the theme:

```bash
# fzf: read colours from the file Pyralis keeps up to date (instead of putting them in FZF_DEFAULT_OPTS)
[ -f ~/.config/pyralis/fzf-colors ] && export FZF_DEFAULT_OPTS_FILE=~/.config/pyralis/fzf-colors
export FZF_DEFAULT_OPTS="--border=rounded"   # other fzf options are fine here, just no --color

# bat: don't set BAT_THEME, it would win over ~/.config/bat/config
```

After that, fzf and bat change in every open tab the next time you run them.

**VS Code themes** are installed once, in the background, the first time Pyralis starts: all 8 theme
extensions, in every editor you have (VS Code, VSCodium, Cursor). Pyralis does it with the editor's
own command-line tool, the same as running `codium --install-extension mvllow.rose-pine` yourself,
so the editor doesn't need to be open. It's remembered per editor in `state.json`:

- An editor you install **later** gets its themes the next time Pyralis starts (log in, or restart
  Pyralis). Until then, picking a theme installs just that one on the spot.
- If you were **offline**, it tries again at the next start, and picking a theme installs it on the spot.

**Obsidian** works the same way: on first start, every vault gets the 9 matching community themes
(Catppuccin, Tokyo Night, Obsidian gruvbox, Everforest Enchanted, Obsidian Nord, Rose Pine, Kanagawa,
Dracula Official, Minimal), downloaded from their GitHub pages like Obsidian's own theme browser does.
Themes you already have are never replaced, and your notes are never touched. A vault you add later
gets them the next time Pyralis starts (or the one theme you pick, on the spot).

**Neovim:** on first start (or once you set up LazyVim), Pyralis adds its plugin file so lazy.nvim
downloads the theme plugins (a few small ones) the next time Neovim starts. Your colour scheme stays
your own until you pick a theme in Pyralis; from then on, open Neovim windows switch live.

Light or dark mode only switches at the moment you apply a theme. You can switch it back in System
Settings afterwards and Pyralis leaves it alone until you apply a theme again.

Pyralis remembers a wallpaper **per theme**. Switch to Nord and you get your last Nord wallpaper.
Switch back to Catppuccin and your Catppuccin wallpaper comes back.

---

## Wallpapers

Your wallpapers live in **`~/Pictures/pyralis-wallpapers`**, with one folder per theme:

```
~/Pictures/pyralis-wallpapers/
├── catppuccin/
├── dracula/
├── everforest/
├── gruvbox/
├── kanagawa/
├── monolith/
├── nord/
├── rose-pine/
└── tokyo-night/
```

**The first time Pyralis starts** (right after installing), it creates this folder and downloads
the starter wallpapers into it from
[github.com/WazzoMC/pyralis-wallpapers](https://github.com/WazzoMC/pyralis-wallpapers) (about
70 MB, once). If you're offline, the theme folders start empty and Pyralis tries again the next time
you open the picker. If the folder already has pictures in it, nothing is downloaded.

After that the folder is yours:

- **Add a wallpaper:** drop a picture into a theme's folder. It shows up the next time you open
  the picker. Subfolders inside a theme folder work too.
- **Remove one:** delete it or move it out of the folder.
- **Keep the folder names exactly as above.** That's how Pyralis knows which theme a wallpaper
  belongs to. If you delete a theme's folder, it comes back empty next time.

Supported formats: JPG, PNG, HEIC, WebP, TIFF, BMP and GIF. Pictures that aren't inside a theme
folder are ignored.

**Pyralis never changes, moves or deletes your pictures.** In this folder it only ever creates
missing theme folders and, the first time, adds the starter wallpapers (never replacing a file).
That one download is the only time Pyralis uses the internet. To keep your wallpapers somewhere else, see
[Use a different wallpaper folder](#use-a-different-wallpaper-folder).

---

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
takes), or turn transitions off. See [Recipes](#recipes).

A few things worth knowing:

- The animation plays **on the desktop**, behind your app windows. You see it on an empty
  workspace, or in the gaps around your windows.
- If **Reduce motion** is on (System Settings → Accessibility → Display), Pyralis skips the
  animation and changes the wallpaper instantly.
- Picking the wallpaper you already have does nothing.

---

## Settings (`config.json`)

All settings live in one file:

```
~/.config/pyralis/config.json
```

Open it by pressing **,** while a picker is open, or from Terminal with
`open ~/.config/pyralis/config.json`. Change a value, save the file, and the change applies **the
next time you open a picker**. No restart needed.

This is what the file looks like with every setting at its default (plus two example theme folders):

```json
{
  "applyAppearance" : true,
  "applyMacColors" : true,
  "applyBar" : true,
  "applyBat" : true,
  "applyBorders" : true,
  "applyBtop" : true,
  "applyEza" : true,
  "applyLazygit" : true,
  "applyTmux" : true,
  "applyFzf" : true,
  "applyGhostty" : true,
  "applyKitty" : true,
  "applyStarship" : true,
  "applyNeovim" : true,
  "applyObsidian" : true,
  "applyZen" : false,
  "applyVSCode" : true,
  "installUpdatesAutomatically" : true,
  "overlayBlur" : 12,
  "overlayDim" : false,
  "pickerAnimation" : "pop",
  "showMenuBarIcon" : true,
  "themeShortcut" : "hyper+shift+b",
  "transition" : "shuffle",
  "transitionDuration" : 0.8,
  "transitionFrom" : "left",
  "wallpaperAllSpaces" : true,
  "wallpaperRoot" : "~/Pictures/pyralis-wallpapers",
  "wallpaperShortcut" : "hyper+b"
}
```

When a new version of Pyralis adds a setting, it's added to your file automatically with its
default value. Your own values are never overwritten.

### Every setting

| Setting | Default | What it does |
| --- | --- | --- |
| `wallpaperRoot` | `"~/Pictures/pyralis-wallpapers"` | The folder with one folder of wallpapers per theme. `~` means your home folder. |
| `showMenuBarIcon` | `true` | Whether the flame icon shows in the menu bar. Used the next time Pyralis starts. |
| `installUpdatesAutomatically` | `true` | New versions download and install by themselves, quietly: Pyralis restarts in about a second while none of its windows are open. `false`: nothing installs or pops up by itself; the flame menu says **Update to Pyralis x.y.z…** until you click it. |
| `wallpaperShortcut` | `"hyper+b"` | The shortcut for the wallpaper picker. See [Use different shortcuts](#use-different-shortcuts). `""` = no shortcut. |
| `themeShortcut` | `"hyper+shift+b"` | The shortcut for the theme picker. `""` = no shortcut. |
| `wallpaperAllSpaces` | `true` | Show the wallpaper you pick on **every Space** (desktop), like "Show on all Spaces" in System Settings. Set to `false` to give each Space its own wallpaper. |
| `applyBar` | `true` | Whether applying a theme changes the OmniShell bar theme. |
| `applyBorders` | `true` | Whether applying a theme changes the OmniWM window border colours. |
| `applyGhostty` | `true` | Whether applying a theme changes the Ghostty theme. |
| `applyKitty` | `true` | Whether applying a theme changes Kitty's colours. |
| `applyWezTerm` | `true` | Whether applying a theme changes WezTerm's colours. |
| `applyAlacritty` | `true` | Whether applying a theme changes Alacritty's colours. |
| `applyStarship` | `true` | Whether applying a theme changes the Starship prompt colours. |
| `applyFzf` | `true` | Whether applying a theme changes the fzf colours. |
| `applyBat` | `true` | Whether applying a theme changes the bat theme. |
| `applyBtop` | `true` | Whether applying a theme changes the btop theme. |
| `applyEza` | `true` | Whether applying a theme changes eza's colours (`ls`). |
| `applyLazygit` | `true` | Whether applying a theme changes lazygit's colours. |
| `applyTmux` | `true` | Whether applying a theme changes tmux's colours. |
| `applyVSCode` | `true` | Whether applying a theme changes the VS Code / VSCodium / Cursor colour theme (installing its extension if needed). |
| `applyNeovim` | `true` | Whether applying a theme changes the Neovim (LazyVim) colour scheme. |
| `applyObsidian` | `true` | Whether applying a theme changes the Obsidian theme in your vaults (installing the community themes if needed). |
| `applyZen` | `false` | Whether applying a theme changes Zen browser's accent colour (seen the next time Zen starts). Off by default; set it to `true` to turn it on. |
| `applyAppearance` | `true` | Whether applying a theme switches macOS to light mode (Rosé Pine, Kanagawa) or dark mode (the others). |
| `applyMacColors` | `true` | Whether applying a theme changes macOS's accent colour, text highlight colour and icon, widget & folder colour. |
| `overlayBlur` | `12` | How much the picker blurs what's behind it. `0` = no blur, `3` = barely there, `12` = soft, `30` = strong, maximum `100`. |
| `overlayDim` | `false` | Whether the picker darkens what's behind it. Off feels like part of the system; `true` makes the cards stand out more. |
| `pickerAnimation` | `"pop"` | How the picker opens and closes. `"pop"` grows it in with a little spring, `"fade"` just fades it, `"none"` shows it instantly. With Reduce motion on, `"pop"` becomes a fade. |
| `transition` | `"shuffle"` | Which wallpaper transition to use: `"shuffle"`, `"grow-left"`, `"grow-center"`, `"wave"`, `"circle"` or `"none"`. |
| `transitionFrom` | `"left"` | Only for `"circle"`: where the circle starts. `"left"`, `"right"`, `"top"`, `"bottom"`, `"center"` or `"cursor"` (wherever your mouse is). |
| `transitionDuration` | `0.8` | Only for `"circle"`: how many seconds it takes. Anything from `0.2` to `3`. |

### Rules for editing the file

The file is JSON, which is strict about a few things:

- Text goes in **double quotes**: `"wave"`, not `wave` or `'wave'`.
- Numbers and `true`/`false` have **no quotes**: `3`, `0.8`, `true`.
- Every line except the last one inside `{ }` ends with a **comma**.
- **No comments** allowed (`//` or `#` break the file).

If you make a mistake, nothing breaks. Pyralis keeps using your previous settings until the file
is valid again, and says what's wrong (with the line number) at the top of the flame menu and in
the picker. Click the warning in the menu to open the file.

**Start over:** delete `config.json`, then quit and reopen Pyralis. It writes a fresh one.

---

## Recipes

Copy the line you need into `config.json` and replace the existing line with the same name.

### Use different shortcuts

```json
"wallpaperShortcut" : "ctrl+option+w",
"themeShortcut" : "ctrl+option+t",
```

Write the keys joined with `+`:

- **Modifiers:** `hyper` (Control+Option+Command), `ctrl`, `option` (or `alt`), `cmd`, `shift`.
  At least one of `ctrl`, `option` or `cmd` is needed, so a shortcut never gets in the way of typing.
- **Keys:** `a`–`z`, `0`–`9`, `f1`–`f12`, `space`, `return`, `tab`, and `, . / ; ' [ ] - =` and `` ` ``.

New shortcuts work as soon as you open the menu bar menu or a picker (no restart needed), and the
menu shows them next to its items. A typo puts the default back, and the flame menu shows a warning
until it's fixed. Use `""` for
no shortcut at all (the menu bar icon still opens both pickers).

### Always use your favourite transition

```json
"transition" : "wave",
```

Use `"grow-left"`, `"grow-center"` or `"wave"`. Put `"shuffle"` back to get variety again.

### Make your own circle transition

Set `transition` to `"circle"`, then choose where it starts and how long it takes:

```json
"transition" : "circle",
"transitionFrom" : "cursor",
"transitionDuration" : 1.5,
```

`transitionFrom` can be `"left"`, `"right"`, `"top"`, `"bottom"`, `"center"` or `"cursor"`.
`transitionDuration` is in seconds: lower is faster, higher is slower.

### Turn transitions off

```json
"transition" : "none",
```

### More, less, or no blur behind the picker

```json
"overlayBlur" : 20,
```

`0` turns the blur off. Higher numbers blur more. The default is `12`, a soft blur that calms the
background down while you can still tell what's behind it.

### Change how the picker opens

```json
"pickerAnimation" : "fade",
```

`"pop"` (default) grows the picker in with a small spring, `"fade"` is calmer, `"none"` is instant.

### Darken the screen behind the picker

```json
"overlayDim" : true,
```

Off by default, so the picker feels like part of macOS. Turn it on if you want the cards to stand
out more, for example on very bright or busy wallpapers.

### Use a different wallpaper folder

```json
"wallpaperRoot" : "~/Pictures/MyWalls",
```

Pyralis creates the theme folders (`catppuccin`, `nord`, …) inside it if they're missing.

### Only switch wallpapers, don't touch my other apps

```json
"applyAppearance" : false,
"applyMacColors" : false,
"applyBar" : false,
"applyBorders" : false,
"applyGhostty" : false,
"applyKitty" : false,
"applyWezTerm" : false,
"applyAlacritty" : false,
"applyStarship" : false,
"applyFzf" : false,
"applyBat" : false,
"applyBtop" : false,
"applyEza" : false,
"applyLazygit" : false,
"applyTmux" : false,
"applyVSCode" : false,
"applyNeovim" : false,
"applyObsidian" : false,
"applyZen" : false,
```

---

## Files Pyralis changes

| File | When | What |
| --- | --- | --- |
| `~/.config/pyralis/config.json` | You edit it | Your settings |
| `~/.config/pyralis/state.json` | Automatically | Your current theme and the last wallpaper per theme |
| `~/.config/omniwm/shell/<profile>/shell.toml` | Applying a theme | The `theme = "..."` line |
| `~/.config/omniwm/settings.toml` | Applying a theme | The border colour values |
| `~/.config/ghostty/config` | Applying a theme | The `theme = ...` line |
| `~/.config/kitty/kitty.conf`, `pyralis-theme.conf` | Applying a theme (if Kitty is installed) | One `include` line added once; the colours file is written by Pyralis |
| `~/.config/wezterm/wezterm.lua` (or `~/.wezterm.lua`), `pyralis-theme.lua` | Applying a theme (if WezTerm is installed) | Three loader lines added once before `return config`; the colours file is written by Pyralis |
| `~/.config/alacritty/alacritty.toml`, `pyralis-theme.toml` | Applying a theme (if Alacritty is installed) | The colours file added to `import` once; the colours file is written by Pyralis |
| `~/Library/Application Support/com.mitchellh.ghostty/config(.ghostty)` | Applying a theme, only if it has a `theme = ...` line | That line. Ghostty reads this file last, so its theme would otherwise win |
| `~/.config/starship.toml` | Applying a theme | The `palette = ...` line and the `[palettes.pyralis]` section (added the first time) |
| `~/.config/pyralis/fzf-colors` | Applying a theme | Written by Pyralis (fzf colours) |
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
| macOS's global settings (`defaults read -g`) | Applying a theme | `AppleAccentColor`, `AppleAquaColorVariant`, `AppleHighlightColor`, and through macOS's own icon settings `AppleIconAppearanceTheme` / `AppleIconAppearanceTintColor` / `AppleIconAppearanceCustomTintColor`. Your originals are saved once first to `~/.config/pyralis/macos-colors.pyralis-backup.json` |
| `~/Library/Application Support/com.apple.wallpaper/Store/Index.plist` | Setting a wallpaper, if another Space still has an old one (`wallpaperAllSpaces`) | macOS's own wallpaper settings: every Space is pointed at the new picture, then macOS's wallpaper process is restarted to reload them. The original is backed up once to `~/.config/pyralis/wallpaper-store.pyralis-backup.plist`. |
| `~/Pictures/pyralis-wallpapers` | First start | Created, and the starter wallpapers are downloaded into it once. Later only missing theme folders are added; your pictures are never touched. |
| `~/Library/Caches/Pyralis/thumbnails` | Automatically | Small preview images, safe to delete |

Pyralis only changes those specific lines and leaves the rest of each file alone. **Before it
changes one of your app's config files for the first time, it saves a copy of the original next
to it** as `<file>.pyralis-backup`. To undo everything, copy the backup over the file.

### Resource use

Pyralis is built to disappear when you're not using it. There are no timers, no file watching and
nothing running in the background: it sleeps until you press its shortcut (or, once a day at most,
your Mac wakes up and it asks GitHub for updates). The picker window only
exists while it's open, and each transition cleans up after itself.

Measured on a MacBook Air (M5) with macOS's own tools (`top`, `vmmap`), while Pyralis waits
(Pyralis 0.4, 29 Nov 2026):

| | Idle |
| --- | --- |
| CPU | **0.0%** |
| Energy impact | **0** |
| Wakeups | **none** (it isn't doing anything until you press the shortcut) |
| Memory | **about 12 MB** (its "physical footprint", what macOS counts against your RAM) |
| CPU time for a whole start-up, including the update check | **0.11 seconds**, then nothing more |

When it does do something:

| When | What happens | How long |
| --- | --- | --- |
| Pyralis starts | A few "is this app installed?" checks | Milliseconds |
| Pyralis starts, and the Mac wakes up (at most once a day) | Asks GitHub whether there's a newer version: one small file, nothing about you is sent | Under a second |
| You pick a theme | About 15 small files edited, Ghostty / btop / Neovim told to reload, macOS redraws its colours | Under a second, then idle again |
| Once per app, ever | Theme downloads for VS Code / VSCodium / Cursor and Obsidian, in the background | About 10 seconds, never again |

Check it yourself while Pyralis is idle (press `q` to quit):

```bash
top -pid $(pgrep -x Pyralis) -stats pid,cpu,mem,idlew,power
```

---

## Troubleshooting

**The shortcut does nothing.**
Check that Pyralis is running: `pgrep Pyralis` in Terminal should print a number. If it doesn't,
open `/Applications/Pyralis.app`. If it is running, open the flame menu: a warning at the top says
if another app already uses that shortcut ([pick a different one](#use-different-shortcuts)) or if
Pyralis didn't understand how it's written in `config.json`.

**I can't see the flame icon in the menu bar.**
If your menu bar hides itself (or a custom bar like OmniShell sits on top of it), move the mouse to
the very top of the screen to show it. On a crowded menu bar, macOS may hide icons that don't fit
behind the notch. Also check that `"showMenuBarIcon"` isn't `false`.

**My settings change didn't apply.**
Close the picker and open it again, because settings are read each time it opens. If that doesn't
help, there's probably a typo in `config.json` (a missing comma or quote). The flame menu and the
picker show a warning with the line number.

**Ghostty didn't change theme.**
Pyralis only uses Ghostty themes that are installed. The log will say "no matching Ghostty
theme". Run `ghostty +list-themes` to see which ones you have.

**Zen's accent colour didn't change.**
It's off by default: set `"applyZen": true` in `config.json` first. Then quit Zen completely (⌘Q) and
open it again: Zen only reads the new colour when it starts.

**What about browsers?** There isn't much browser theming yet: only that small, optional Zen accent
colour. Browser theming may grow in the future, but it isn't high on the to-do list right now.
Firefox and Zen can only be changed in a way that needs a restart, Firefox's profile is locked by
macOS (Pyralis would need extra permission), Chrome's only outside theme setting makes it say
"Managed by your organization", and Safari has no themes. All of them follow light/dark mode, which
Pyralis switches, and so do websites.

**WezTerm didn't change.**
Pyralis adds its three lines just before the last `return config` in your `wezterm.lua`. If your
config ends differently (for example `return { ... }`), add this yourself before it, using your own
config's name instead of `config`:

```lua
local pyralis_ok, pyralis = pcall(dofile, os.getenv("HOME") .. "/.config/wezterm/pyralis-theme.lua")
if pyralis_ok then pyralis(config) end
```

**Alacritty or Kitty kept some of my old colours.**
For Alacritty, imported files load first, so colours set in `alacritty.toml` itself win: remove them.
For Kitty, colours set *after* the `include pyralis-theme.conf` line win: move the include to the end.

**fzf or bat didn't change.**
Check [the shell setup](#terminal-apps-shell-setup), then open a new tab once (tabs opened before
the change still have the old settings).

**VS Code stayed on the plain default theme.**
The theme's extension couldn't be installed (usually because you were offline). The log says
"couldn't install". Apply the theme again once you're online.

**Neovim didn't change.**
Restart Neovim once after the first theme switch, so lazy.nvim can download the theme plugins.
Pyralis only does this for setups with a `~/.config/nvim/lua/plugins/` folder (LazyVim or lazy.nvim).

**I don't see the transition.**
It plays on the desktop, behind app windows, so try it on an empty workspace. Also check that
Reduce motion is off and that `transition` isn't `"none"`.

**The theme folders are empty.**
The starter wallpapers download the first time Pyralis starts. If you were offline, open the picker
once you're online and they'll download (the empty picker says so if the last try didn't work). You can also grab them yourself from
[pyralis-wallpapers](https://github.com/WazzoMC/pyralis-wallpapers) (Code → Download ZIP).

**Reading the log.** Run this in Terminal, then use Pyralis. Press Ctrl+C to stop.

```bash
log stream --predicate 'process == "Pyralis"'
```

---

## Uninstall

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
     `~/.config/eza/theme.yml`; `~/.config/nvim/lua/plugins/pyralis.lua` and `~/.config/nvim/pyralis-theme.lua`.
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
   - If you followed the shell setup, `FZF_DEFAULT_OPTS_FILE` can stay or go; fzf just uses its defaults
     once the file is gone.

---

## License

MIT, see [LICENSE](LICENSE).
