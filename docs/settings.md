# Pyralis settings (`config.json`)

[← Back to the README](../README.md)

All settings live in one file:

```
~/.config/pyralis/config.json
```

Open it from the flame menu (**Open Config File**), by pressing **,** while a picker is open, or from
Terminal with `open ~/.config/pyralis/config.json`. Change a value, save the file, and the change applies **the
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
  "minimalPicker" : false,
  "pickerAnimation" : "pop",
  "showMenuBarIcon" : true,
  "themeShortcut" : "option+shift+b",
  "transition" : "shuffle",
  "transitionDuration" : 0.8,
  "transitionFrom" : "left",
  "wallpaperAllSpaces" : true,
  "wallpaperRoot" : "~/Pictures/pyralis-wallpapers",
  "wallpaperShortcut" : "option+b"
}
```

When a new version of Pyralis adds a setting, it's added to your file automatically with its
default value. Your own values are never overwritten.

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
| `overlayBlur` | `12` | How much the picker blurs what's behind it. `0` = no blur, `3` = barely there, `12` = soft, `30` = strong, maximum `100`. |
| `overlayDim` | `false` | Whether the picker darkens what's behind it. Off feels like part of the system; `true` makes the cards stand out more. |
| `minimalPicker` | `false` | `true` hides the key hints and the folder tabs until you need them: the hints show when you move the mouse to the bottom of the picker, the tabs for a moment after ↑ or ↓, or when the mouse comes near them. |
| `pickerAnimation` | `"pop"` | How the picker opens and closes. `"pop"` grows it in with a little spring, `"fade"` just fades it, `"none"` shows it instantly. With Reduce motion on, `"pop"` becomes a fade. |
| `transition` | `"shuffle"` | Which wallpaper transition to use: `"shuffle"`, `"grow-left"`, `"grow-center"`, `"wave"`, `"circle"` or `"none"`. |
| `transitionFrom` | `"left"` | Only for `"circle"`: where the circle starts. `"left"`, `"right"`, `"top"`, `"bottom"`, `"center"` or `"cursor"` (wherever your mouse is). |
| `transitionDuration` | `0.8` | Only for `"circle"`: how many seconds it takes. Anything from `0.2` to `3`. |

## Rules for editing the file

The file is JSON, which is strict about a few things:

- Text goes in **double quotes**: `"wave"`, not `wave` or `'wave'`.
- Numbers and `true`/`false` have **no quotes**: `3`, `0.8`, `true`.
- Every line except the last one inside `{ }` ends with a **comma**.
- **No comments** allowed (`//` or `#` break the file).

If you make a mistake, nothing breaks. Pyralis keeps using your previous settings until the file
is valid again, and says what's wrong (with the line number) at the top of the flame menu and in
the picker. Click the warning in the menu to open the file.

**Start over:** delete `config.json`, then quit and reopen Pyralis. It writes a fresh one.

## Recipes

Copy the line you need into `config.json` and replace the existing line with the same name.

### Use different shortcuts

The easy way: flame → **Change Shortcuts…**. Click a shortcut, press the new keys, done. It's saved to
`config.json` and works straight away. Esc cancels, Delete removes the shortcut (the flame menu still
opens that picker), and **Use the defaults** puts Option+B and Option+Shift+B back. If another app
already uses the keys you pressed, the window says so.

Or write them in `config.json` yourself:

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

New shortcuts in `config.json` work as soon as you open the menu bar menu or a picker (no restart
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

In `config.json` that's written as:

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

### A cleaner, minimal picker

```json
"minimalPicker" : true,
```

Only the cards stay on screen. The key hints at the bottom fade in when you move the mouse near
them, and the folder tabs show for a moment when you press ↑ or ↓ (or when the mouse comes near
them). Off by default, so the keys are easy to learn.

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
