# Pyralis

A small macOS app that switches **themes** and **wallpapers** for a riced Mac
(OmniWM + an OmniShell bar + Ghostty). Press a shortcut, flick through your wallpapers in a 3D
cover-flow picker, press Return, and the new wallpaper sweeps in with a smooth transition.

It's the companion app for [WazzoMC/macos-dotfiles](https://github.com/WazzoMC/macos-dotfiles),
but it works on its own too.

> In old stories, the *pyralis* was a tiny winged creature that lived inside fire. This app is the little thing that keeps your setup lit and modern 🔥.

**Contents:** [Install](#install) · [Using Pyralis](#using-pyralis) · [Themes](#themes) ·
[Wallpapers](#wallpapers) · [Transitions](#transitions) · [Settings](#settings-configjson) ·
[Recipes](#recipes) · [Files Pyralis changes](#files-pyralis-changes) ·
[Troubleshooting](#troubleshooting) · [Uninstall](#uninstall)

---

## Install

You need **macOS 14 (Sonoma) or newer** and Apple's developer tools. If you don't have the
developer tools yet, run `xcode-select --install` in Terminal first.

```bash
git clone https://github.com/WazzoMC/pyralis.git
cd pyralis
./build.sh
```

`build.sh` builds the app, puts it in `/Applications/Pyralis.app` and starts it. You won't see a
Dock icon. Pyralis runs quietly in the background and waits for its shortcuts.

**Update:** go back into the `pyralis` folder and run `git pull && ./build.sh`.

**Start at login:** System Settings → General → Login Items → **+** → choose Pyralis.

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
the dotfiles above) turn Caps Lock into Hyper, so it's just **Caps Lock+B**.

### The wallpaper picker

The tabs along the top are:

1. **The current theme** (for example "Catppuccin"): wallpapers that belong to your active theme.
2. **All**: every wallpaper.
3. **One tab per folder** inside your wallpaper folder.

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
| Wallpaper | The last wallpaper you picked for that theme (or the first one that matches it) | — |
| OmniShell bar | Sets `theme = "..."` in your bar profile's `shell.toml` | `"applyBar": false` |
| OmniWM window borders | Sets the border gradient colours in `~/.config/omniwm/settings.toml` | `"applyBorders": false` |
| Ghostty | Sets `theme = ...` in `~/.config/ghostty/config` and reloads Ghostty live | `"applyGhostty": false` |

Pyralis remembers a wallpaper **per theme**. Switch to Nord and you get your last Nord wallpaper.
Switch back to Catppuccin and your Catppuccin wallpaper comes back.

---

## Wallpapers

Pyralis shows the images in **`~/Pictures/Wallpapers`**, including subfolders. You can use a
different folder with the `wallpaperRoot` setting. Supported formats: JPG, PNG, HEIC, WebP, TIFF,
BMP and GIF.

**Pyralis never changes, moves or deletes anything in your wallpaper folder.** It only reads it.

### How a wallpaper "belongs" to a theme

A wallpaper shows up in a theme's tab when **either**:

- its folder name or file name contains the theme's name, for example
  `Wallpapers/nord/lake.jpg` or `Wallpapers/gruvbox-forest.png`, **or**
- its folder is listed for that theme under `themeFolders` in the settings (see
  [Recipes](#give-a-theme-its-own-folders)).

Names Pyralis looks for:

| Theme | Name in settings | Matches folder/file names containing |
| --- | --- | --- |
| Catppuccin | `catppuccin` | catppuccin, catpuccin, mocha |
| Tokyo Night | `tokyo-night` | tokyo |
| Gruvbox | `gruvbox` | gruvbox |
| Everforest | `everforest` | everforest |
| Nord | `nord` | nord |
| Rosé Pine | `rose-pine` | rose-pine, rose pine, rosepine, rosé |
| Kanagawa | `kanagawa` | kanagawa |
| Dracula | `dracula` | dracula |
| Monolith | `monolith` | monolith, monochrome |

Upper and lower case don't matter. If a theme matches no wallpapers, its tab shows all of them.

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
  "applyBar" : true,
  "applyBorders" : true,
  "applyGhostty" : true,
  "overlayBlur" : 3,
  "overlayDim" : false,
  "pickerAnimation" : "pop",
  "themeFolders" : {
    "catppuccin" : [
      "catpuccin style"
    ],
    "everforest" : [
      "everforest walls"
    ]
  },
  "transition" : "shuffle",
  "transitionDuration" : 0.8,
  "transitionFrom" : "left",
  "wallpaperAllSpaces" : true,
  "wallpaperRoot" : "~/Pictures/Wallpapers"
}
```

When a new version of Pyralis adds a setting, it's added to your file automatically with its
default value. Your own values are never overwritten.

### Every setting

| Setting | Default | What it does |
| --- | --- | --- |
| `wallpaperRoot` | `"~/Pictures/Wallpapers"` | The folder Pyralis shows wallpapers from. `~` means your home folder. |
| `wallpaperAllSpaces` | `true` | Show the wallpaper you pick on **every Space** (desktop), like "Show on all Spaces" in System Settings. Set to `false` to give each Space its own wallpaper. |
| `themeFolders` | `{}` | Extra folders that count as a theme's wallpapers. See [Give a theme its own folders](#give-a-theme-its-own-folders). |
| `applyBar` | `true` | Whether applying a theme changes the OmniShell bar theme. |
| `applyBorders` | `true` | Whether applying a theme changes the OmniWM window border colours. |
| `applyGhostty` | `true` | Whether applying a theme changes the Ghostty theme. |
| `overlayBlur` | `3` | How much the picker blurs what's behind it. `0` = no blur, `3` = barely there, around `10` = noticeable, `30` = strong, maximum `100`. |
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
is valid again, and writes the reason to its log (see [Troubleshooting](#troubleshooting)).

**Start over:** delete `config.json`, then quit and reopen Pyralis. It writes a fresh one.

---

## Recipes

Copy the line you need into `config.json` and replace the existing line with the same name.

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
"overlayBlur" : 10,
```

`0` turns the blur off. Higher numbers blur more. The default is `3`, just enough to calm the
background down.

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

### Give a theme its own folders

Say your Kanagawa wallpapers live in a folder called `japan`, and your Nord ones in `cold` and
`winter`. Point those themes at them:

```json
"themeFolders" : {
  "kanagawa" : ["japan"],
  "nord" : ["cold", "winter"]
},
```

Folder names are relative to your wallpaper folder. The theme names on the left are the
"Name in settings" column from the [Themes table](#how-a-wallpaper-belongs-to-a-theme).

### Only switch wallpapers, don't touch my other apps

```json
"applyBar" : false,
"applyBorders" : false,
"applyGhostty" : false,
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
| `~/Library/Application Support/com.apple.wallpaper/Store/Index.plist` | Setting a wallpaper, if another Space still has an old one (`wallpaperAllSpaces`) | macOS's own wallpaper settings: every Space is pointed at the new picture, then macOS's wallpaper process is restarted to reload them. The original is backed up once to `~/.config/pyralis/wallpaper-store.pyralis-backup.plist`. |
| `~/Library/Caches/Pyralis/thumbnails` | Automatically | Small preview images, safe to delete |

Pyralis only changes those specific lines and leaves the rest of each file alone. **Before it
changes one of your app's config files for the first time, it saves a copy of the original next
to it** as `<file>.pyralis-backup`. To undo everything, copy the backup over the file.

### Resource use

Pyralis uses no CPU while you're not using it: no timers, nothing running in the background. The
picker window only exists while it's open, and each transition cleans up after itself.

---

## Troubleshooting

**The shortcut does nothing.**
Check that Pyralis is running: `pgrep Pyralis` in Terminal should print a number. If it doesn't,
open `/Applications/Pyralis.app`. If it is running, another app may already use Hyper+B. The log
will say "a hotkey could not be registered".

**My settings change didn't apply.**
Close the picker and open it again, because settings are read each time it opens. If that doesn't
help, there's probably a typo in `config.json` (a missing comma or quote). Check the log.

**Ghostty didn't change theme.**
Pyralis only uses Ghostty themes that are installed. The log will say "no matching Ghostty
theme". Run `ghostty +list-themes` to see which ones you have.

**I don't see the transition.**
It plays on the desktop, behind app windows, so try it on an empty workspace. Also check that
Reduce motion is off and that `transition` isn't `"none"`.

**Reading the log.** Run this in Terminal, then use Pyralis. Press Ctrl+C to stop.

```bash
log stream --predicate 'process == "Pyralis"'
```

---

## Uninstall

1. Quit Pyralis: open a picker and press ⌘Q.
2. Delete `/Applications/Pyralis.app`.
3. Optional: delete `~/.config/pyralis` (settings) and `~/Library/Caches/Pyralis` (previews).
4. Optional: restore any `*.pyralis-backup` files if you want your old app configs back.

---

## License

MIT, see [LICENSE](LICENSE).
