# Pyralis settings (`config.jsonc`)

[← Back to the README](../README.md)

All settings live in one file:

```
~/.config/pyralis/config.jsonc
```

Open it from the flame menu (**Open Config File**), by pressing **,** while a picker is open, or from
Terminal with `open ~/.config/pyralis/config.jsonc`. Change a value, save the file, and the change applies **the
next time you open a picker**. No restart needed.

It's **JSONC**: JSON with comments. Every setting has a short note above it, and you can add your own
notes anywhere (see [the rules](#rules-for-editing-the-file)). This is the file with every setting at
its default:

```jsonc
// Pyralis settings. This is JSONC: JSON with comments.
// Lines starting with // are notes: Pyralis skips them, and you can write your own.
// Changes apply the next time you open a picker or the flame menu.
// Every setting explained: https://github.com/WazzoMC/pyralis/blob/main/docs/settings.md
{
  // ── Shortcuts ──
  // Like "option+b", "ctrl+cmd+w" or "hyper+b" (hyper = ctrl+option+cmd); "" = none.
  // Easiest to change with flame › Change Shortcuts…
  "wallpaperShortcut" : "option+b",
  "themeShortcut" : "option+shift+b",

  // ── The pickers ──
  // How the cards are laid out:
  //   "coverflow" → big cards, the ones beside the selected card turned sideways
  //   "strip"     → minimal: a wall of tall, narrow cards side by side, no names
  "pickerLayout" : "coverflow",
  // How round the card corners are, in points: 0 = square, bigger = rounder.
  // One for each layout.
  "coverflowRoundness" : 16,
  "stripRoundness" : 4,
  // How the picker opens: "pop", "fade" or "none".
  "pickerAnimation" : "pop",
  // true: hide the key hints and folder tabs until you need them.
  "minimalPicker" : false,
  // How much the picker blurs what's behind it: 0 = none, 12 = soft.
  "overlayBlur" : 12,
  // true: darken what's behind the picker.
  "overlayDim" : false,

  // ── Wallpapers ──
  // The folder with one folder of wallpapers per theme.
  "wallpaperRoot" : "~/Pictures/pyralis-wallpapers",
  // Show a picked wallpaper on every Space.
  "wallpaperAllSpaces" : true,
  // The transition: "shuffle", "grow-left", "grow-center", "wave", "circle" or "none".
  "transition" : "shuffle",
  // Only for "circle": where it starts ("left", "right", "top", "bottom", "center", "cursor")
  // and how many seconds it takes.
  "transitionFrom" : "left",
  "transitionDuration" : 0.8,

  // ── What a theme changes ──
  // true = on, false = off. Apps that aren't installed are skipped.
  "applyAppearance" : true,         // light or dark mode
  "applyMacColors" : true,          // accent, highlight and folder colour
  "applyBar" : true,                // OmniShell bar
  "applyBorders" : true,            // OmniWM window borders
  "applyGhostty" : true,
  "applyKitty" : true,
  "applyWezTerm" : true,
  "applyAlacritty" : true,
  "applyStarship" : true,
  "applyFzf" : true,
  "applyBat" : true,
  "applyBtop" : true,
  "applyEza" : true,
  "applyLazygit" : true,
  "applyTmux" : true,
  "applyVSCode" : true,             // also VSCodium and Cursor
  "applyNeovim" : true,
  "applyObsidian" : true,
  "applyZen" : false,               // Zen browser accent colour, the next time Zen starts
  "applyColorExports" : true,       // colour files any app can read, in ~/.config/pyralis/colors/
  "applySketchyBar" : true,         // reload SketchyBar when the colours change
  "applyJankyBorders" : true,       // JankyBorders window border colour, live

  // ── Your own commands ──
  // Commands to run after every theme change (and after Restore), in the background.
  // Like ["~/bin/my-script.sh", "sketchybar --trigger theme_changed"]. They get PYRALIS_ID, PYRALIS_NAME,
  // PYRALIS_LIGHT and PYRALIS_COLORS (the colour files' folder). More in docs/color-exports.md.
  "onThemeChange" : [],

  // ── Other ──
  // The flame icon in the menu bar (used the next time Pyralis starts).
  "showMenuBarIcon" : true,
  // Install updates quietly. false: the flame menu offers them instead.
  "installUpdatesAutomatically" : true
}
```

When a new version of Pyralis adds a setting, it's added to your file automatically, with its note and
default value. Your own values, notes and order are never changed.

**Coming from an older version?** It used `config.json`, without comments.
Pyralis moves your settings into `config.jsonc` by itself and keeps the old file as `config.json.old`,
which you can delete.

## Every setting

| Setting | Default | What it does |
| --- | --- | --- |
| `wallpaperRoot` | `"~/Pictures/pyralis-wallpapers"` | The folder with one folder of wallpapers per theme. `~` means your home folder. |
| `showMenuBarIcon` | `true` | Whether the flame icon shows in the menu bar. Used the next time Pyralis starts. Without it, opening Pyralis again (Spotlight, the Applications folder) while it's running opens the wallpaper picker, so there's always a way in. |
| `installUpdatesAutomatically` | `true` | New versions download and install by themselves, quietly: Pyralis restarts in about a second while none of its windows are open. `false`: nothing installs or pops up by itself; the flame menu says **Update to Pyralis x.y.z…** until you click it. |
| `wallpaperShortcut` | `"option+b"` | The shortcut for the wallpaper picker. See [Use different shortcuts](#use-different-shortcuts). `""` = no shortcut. |
| `themeShortcut` | `"option+shift+b"` | The shortcut for the theme picker. `""` = no shortcut. |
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
| `applyColorExports` | `true` | Whether applying a theme writes its colours to `~/.config/pyralis/colors/` (`colors.sh`, `.lua`, `.json`, `.css`), so any app or script can follow your themes. See [colour exports](color-exports.md). |
| `applySketchyBar` | `true` | Whether SketchyBar reloads (`sketchybar --reload`) when the colours change, if it's running. Your config only changes colour if it reads the colour file: [how](color-exports.md#sketchybar). |
| `applyJankyBorders` | `true` | Whether applying a theme sets JankyBorders' active window border to the theme's accent gradient, live, if it's running. Your inactive colour, width and style stay. (`applyBorders` is OmniWM's borders.) [More](color-exports.md#jankyborders). |
| `onThemeChange` | `[]` | Your own commands, run in the background after every theme change and after Restore, like `["~/bin/my-script.sh"]`. Each gets 10 seconds; one that fails shows as a warning in the flame menu. See [your own commands](color-exports.md#your-own-commands-onthemechange). |
| `overlayBlur` | `12` | How much the picker blurs what's behind it. `0` = no blur, `3` = barely there, `12` = soft, `30` = strong, maximum `100`. |
| `overlayDim` | `false` | Whether the picker darkens what's behind it. Off feels like part of the system; `true` makes the cards stand out more. |
| `minimalPicker` | `false` | `true` hides the key hints and the folder tabs until you need them: the hints show when you move the mouse to the bottom of the picker, the tabs for a moment after ↑ or ↓, or when the mouse comes near them. |
| `pickerKeys` | arrows + h j k l | The keys in the pickers: each action with a list of keys. See [change the picker's keys](#change-the-pickers-keys). |
| `pickerAnimation` | `"pop"` | How the picker opens and closes. `"pop"` grows it in with a little spring, `"fade"` just fades it, `"none"` shows it instantly. With Reduce motion on, `"pop"` becomes a fade. |
| `pickerLayout` | `"coverflow"` | How the pickers show their cards. `"coverflow"`: big cards, the ones beside the selected card turned sideways and stacked. `"strip"`: minimal, a wall of tall, narrow cards side by side, getting smaller toward the edges, with no names or outline (the one in the middle is the selected one). |
| `coverflowRoundness` | `16` | How round the card corners are in the cover flow, in points. `0` = square corners, higher = rounder. |
| `stripRoundness` | `4` | The same for the strip (`pickerLayout` `"strip"`). |
| `transition` | `"shuffle"` | Which wallpaper transition to use: `"shuffle"`, `"grow-left"`, `"grow-center"`, `"wave"`, `"circle"` or `"none"`. |
| `transitionFrom` | `"left"` | Only for `"circle"`: where the circle starts. `"left"`, `"right"`, `"top"`, `"bottom"`, `"center"` or `"cursor"` (wherever your mouse is). |
| `transitionDuration` | `0.8` | Only for `"circle"`: how many seconds it takes. Anything from `0.2` to `3`. |

## Rules for editing the file

The file is JSONC (JSON with comments), which is strict about a few things:

- Text goes in **double quotes**: `"wave"`, not `wave` or `'wave'`.
- Numbers and `true`/`false` have **no quotes**: `3`, `0.8`, `true`.
- Every setting except the last one inside `{ }` ends with a **comma**.
- **Comments** start with `//` and go to the end of the line, on a line of their own or after a
  setting: `"transition" : "wave",  // my favourite`. A longer note can go between `/*` and `*/`.
  (`#` doesn't work as a comment.)
- Putting `//` in front of a setting doesn't switch it off: Pyralis then uses its default value, and
  adds the setting back (with its default) at the end of the file the next time it reads it. To turn
  something off, change its value, like `true` → `false`.

If you make a mistake, nothing breaks. Pyralis keeps using your previous settings until the file
is valid again, and says what's wrong (with the line number) at the top of the flame menu and in
the picker. Click the warning in the menu to open the file.

**Start over:** delete `config.jsonc`, then quit and reopen Pyralis. It writes a fresh one, with all the notes.

## Recipes

Copy the line you need into `config.jsonc` and replace the existing line with the same name.

### Use different shortcuts

The easy way: flame → **Change Shortcuts…**. Click a shortcut, press the new keys, done. It's saved to
`config.jsonc` and works straight away. Esc cancels, Delete removes the shortcut (the flame menu still
opens that picker), and **Use the defaults** puts Option+B and Option+Shift+B back. If another app
already uses the keys you pressed, the window says so.

Or write them in `config.jsonc` yourself:

```json
"wallpaperShortcut" : "ctrl+option+w",
"themeShortcut" : "ctrl+option+t",
```

Write the keys joined with `+`:

- **Modifiers:** `hyper` (Control+Option+Command), `ctrl`, `option` (or `alt`), `cmd`, `shift`.
  At least one of `ctrl`, `option` or `cmd` is needed, so a shortcut never gets in the way of typing.
  (The recorder is a bit stricter: it also refuses ⌘ alone, like ⌘Q, because apps use those.)
- **Keys:** `a`–`z`, `0`–`9`, `f1`–`f12`, `space`, `return`, `tab`, and `, . / ; ' [ ] - =` and `` ` ``.

The defaults are Option+B and Option+Shift+B. While Pyralis runs, those keys open the pickers instead
of typing their special character (∫ on a US keyboard), and in a terminal where Option works as
Alt/Meta, Option+B no longer jumps back a word. Use another shortcut if you need those.

New shortcuts in `config.jsonc` work as soon as you open the menu bar menu or a picker (no restart
needed), and the menu shows them next to its items. A typo puts the default back, and the flame menu
shows a warning until it's fixed. Use `""` for no shortcut at all (the menu bar icon still opens both
pickers).

### Use Caps Lock (a Hyper key)

macOS treats Caps Lock as an on/off switch, so no app can use it as a shortcut key on its own. The
usual trick is a **Hyper key**: a small free app turns Caps Lock into Control+Option+Command
held together, a combination nothing else uses.

1. Install [Hyperkey](https://hyperkey.app) (simplest) or
   [Karabiner-Elements](https://karabiner-elements.pqrs.org) and set Caps Lock to Hyper.
2. flame → **Change Shortcuts…**, click a shortcut and press Caps Lock + B (and Caps Lock + Shift + B
   for the other one).

In `config.jsonc` that's written as:

```json
"wallpaperShortcut" : "hyper+b",
"themeShortcut" : "hyper+shift+b",
```

(Pyralis doesn't watch Caps Lock itself on purpose: that would mean seeing every key you type, all the
time, and asking for Input Monitoring permission.)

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

### A minimal strip of cards

```json
"pickerLayout" : "strip",
```

Instead of the cover flow (the default), the pickers show a calm wall of tall, narrow cards side by
side, flat, with nearly square corners, getting smaller toward the edges of the screen. No wallpaper
names and no outline: the card in the middle is the selected one. Put `"coverflow"` back for the big
cards.

### Rounder or squarer cards

```json
"coverflowRoundness" : 24,
"stripRoundness" : 12,
```

Each layout has its own setting, in points: `0` gives square corners, higher numbers rounder ones
(the defaults are `16` for the cover flow and `4` for the strip).

### A cleaner, minimal picker

```json
"minimalPicker" : true,
```

Only the cards stay on screen. The key hints at the bottom fade in when you move the mouse near
them, and the folder tabs show for a moment when you press ↑ or ↓ (or when the mouse comes near
them). Off by default, so the keys are easy to learn.

### Change the picker's keys

Each thing you can do in the picker has a list of keys. Out of the box it's the arrows plus Vim's
h j k l:

```jsonc
"pickerKeys" : {
  "left" : ["left", "h"],        // previous card
  "right" : ["right", "l"],      // next card
  "up" : ["up", "k"],            // folder before (wallpaper picker)
  "down" : ["down", "j"],        // next folder
  "apply" : ["return", "space"], // use the selected wallpaper or theme
  "switch" : ["tab"],            // wallpapers ⇄ themes
  "random" : ["r"],
  "close" : ["esc", "q"],
  "config" : [","]               // open this file
},
```

- A key is one letter or other character (`"h"`, `","`), or one of these names: `left`, `right`, `up`,
  `down`, `return`, `space`, `tab`, `esc`, `delete`, `home`, `end`, `pageup`, `pagedown`.
  Letters follow your keyboard layout.
- Keys with ⌘ ⌥ ⌃ or ⇧ don't work here, just single keys. ⌘Q always quits Pyralis.
- `[]` turns an action off. An action you leave out keeps its usual keys.
- The hints at the bottom show the **first** key of each action, so `["h", "left"]` shows **H**.
- A typo (or the same key in two places) shows up as a warning in the picker and the flame menu.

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

### Run a script every time you switch themes

```json
"onThemeChange" : ["~/bin/my-theme-script.sh"],
```

The script gets the theme's id, name and colour folder as `PYRALIS_ID`, `PYRALIS_NAME` and
`PYRALIS_COLORS`. Everything it can do, with examples: [colour exports](color-exports.md).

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
"applyColorExports" : false,
"applySketchyBar" : false,
"applyJankyBorders" : false,
```
