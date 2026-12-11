# Theme files

[← Back to the README](../README.md)

Every Pyralis theme is one small text file. The built-in ones ship inside the app, and you can add
your own, or change a built-in one, by putting a file in your **themes folder**:
flame → **Open Themes Folder** (that's `~/.config/pyralis/themes/`).

This page is the full reference. Making your first theme? The step-by-step guide,
[Make your own theme](make-a-theme.md), is the easier start.

**On this page:** [Quick start](#quick-start) · [How it works](#how-it-works) ·
[The format](#the-format) · [Apps](#apps) · [Defaults](#what-you-can-leave-out) ·
[Mistakes](#when-something-is-wrong) · [Safety](#only-use-theme-files-you-trust)

---

## Quick start

1. flame → **Open Themes Folder**.
2. Make a file called `night-owl.json` (any name in lowercase letters, numbers and dashes) and paste:

   ```json
   {
     "name": "Night Owl",
     "palette": {
       "base": "#011627", "crust": "#010E1A", "surface": "#0B2942", "overlay": "#5F7E97", "text": "#D6DEEB",
       "red": "#EF5350", "peach": "#F78C6C", "yellow": "#FFCB8B", "green": "#22DA6E",
       "sapphire": "#7FDBCA", "blue": "#82AAFF", "lavender": "#C792EA", "mauve": "#C792EA"
     }
   }
   ```

3. Open the theme picker. Night Owl is there, with its own (empty) wallpaper folder in
   `~/Pictures/pyralis-wallpapers/night-owl/`. Put some wallpapers in it and pick it.

That's a complete theme: everything not written down is worked out from the palette. Want to
start from a finished one instead? Copy one of the [built-in themes](../Resources/themes/) into the
folder under a new name and change it.

## How it works

- **The file name is the theme's id.** `night-owl.json` → `night-owl`, which is also its wallpaper folder
  name. Use lowercase letters, numbers and dashes.
- **Same name as a built-in theme?** Yours replaces it, so `nord.json` in your themes folder changes Nord.
  Delete the file to get the original back.
- **Changes show up** the next time you open a picker or the flame menu, no restart needed. Pick the
  theme again to apply a changed file.
- The theme picker lists every theme A–Z, with macOS last. The macOS theme isn't a file: it follows
  Apple's own look and light/dark Auto. Changes you save into it go in `macos.json` (see
  [below](#save-your-changes-as-a-theme)).
- The files are JSON. Comments (`// like this`) and a comma after the last item are fine.

## The format

Here is every part, with the built-in Catppuccin theme as the example. Only `palette` is required.

```jsonc
{
  "name": "Catppuccin",        // shown in the picker (default: from the file name)
  "light": false,              // a light theme: macOS light mode, light flavours in apps (default: false)

  // REQUIRED. The 13 colours terminal tools get (Starship, fzf, btop, tmux). Named after Catppuccin's,
  // because your Starship prompt may already use those names.
  "palette": {
    "base": "#1E1E2E",         // background
    "crust": "#11111B",        // text on coloured blocks (light in a light theme)
    "surface": "#313244",      // selected line
    "overlay": "#6C7086",      // borders, dimmed text
    "text": "#CDD6F4",
    "red": "#F38BA8", "peach": "#FAB387", "yellow": "#F9E2AF", "green": "#A6E3A1",
    "sapphire": "#74C7EC", "blue": "#89B4FA", "lavender": "#B4BEFE", "mauve": "#CBA6F7"
  },

  // The picker card, the window borders and Pyralis's own windows.
  "colors": {
    "background": "#1E1E2E",
    "surface": "#313244",
    "text": "#CDD6F4",
    "subtext": "#A6ADC8",      // dimmed text, for apps that read the colour exports (optional)
    "accent": "#CBA6F7",       // window border start colour, the picker's highlight
    "accent2": "#89B4FA",      // window border end colour
    "swatches": ["#F38BA8", "#FAB387", "#F9E2AF", "#A6E3A1", "#89B4FA", "#CBA6F7"]  // the dots on the card (1–8)
  },

  // Kitty, WezTerm and Alacritty, and Ghostty if it has no theme by that name (see Apps).
  "terminal": {
    "background": "#1E1E2E",
    "foreground": "#CDD6F4",
    "cursor": "#F5E0DC",
    "cursorText": "#1E1E2E",
    "selectionBackground": "#F5E0DC",
    "selectionForeground": "#1E1E2E",
    "ansi": [                  // exactly 16: black, red, green, yellow, blue, magenta, cyan, white, then the bright ones
      "#45475A", "#F38BA8", "#A6E3A1", "#F9E2AF", "#89B4FA", "#F5C2E7", "#94E2D5", "#BAC2DE",
      "#585B70", "#F7AEC2", "#C2ECBF", "#FCD682", "#AECCFC", "#F398DA", "#B1EAE1", "#A6ADC8"
    ]
  },

  // System Settings › Appearance. Only accent and tint are usually needed; the rest is optional.
  "macos": {
    "accent": "purple",        // graphite, red, orange, yellow, green, blue, purple or pink (macOS only has these), or multicolor
    "tint": "#CBA6F7",         // the theme's own colour: icon, widget & folder colour and the text highlight (any colour)
    "appearance": "dark",      // light, dark or auto (optional, see below)
    "highlight": "#5C4F7A",    // text highlight: a colour, or automatic (follows the accent) (optional)
    "iconStyle": "tinted-auto",// icon & widget style (optional, see below)
    "iconColor": "#CBA6F7"     // icon, widget & folder colour: a colour, automatic, hardware, or red … graphite (optional)
  },

  "apps": { … }                // see below
}
```

Every colour is written as `#` and six hex digits, like `#1E1E2E`.

### More of System Settings › Appearance

These are optional. Leave them out and the theme does what every built-in theme does: light or dark
to match `light`, a highlight mixed from the tint, and icons **Tinted** in the tint colour.

| Key | Values | Left out |
| --- | --- | --- |
| `appearance` | `light`, `dark` or `auto` (light by day, dark at night). Only macOS itself: apps still follow `light` | `light` → light, otherwise dark |
| `highlight` | A colour, or `automatic` (macOS picks one to match the accent) | The tint mixed 35% into the background |
| `iconStyle` | `regular-auto`, `regular-light`, `regular-dark`, `clear-auto`, `clear-light`, `clear-dark`, `tinted-auto`, `tinted-light`, `tinted-dark`. Regular is System Settings' "Default" and "Dark", Clear is "Clear", Tinted is "Tinted"; the second word is light, dark or auto (following light/dark mode). Only Tinted shows the icon colour | `tinted-auto` |
| `iconColor` | A colour, `automatic`, `hardware` (the colour of your Mac), or one of red, orange, yellow, green, blue, purple, pink, graphite | The tint |

`"accent": "multicolor"` is macOS's Multicolor: every app uses its own accent colour.

## Apps

The theme names other apps already know. **Leave an app out and it gets its own default look**, light or
dark to match `light`.

```json
"apps": {
  "omnishell": "catppuccin",
  "ghostty": ["Catppuccin Mocha"],
  "bat": "Catppuccin Mocha",
  "vscode": { "themes": ["Catppuccin Mocha"], "extension": "catppuccin.catppuccin-vsc" },
  "neovim": { "colorscheme": "catppuccin-mocha" },
  "obsidian": { "name": "Catppuccin", "repo": "catppuccin/obsidian" }
}
```

| Key | What it is | Left out |
| --- | --- | --- |
| `omnishell` | One of OmniShell's own bar themes (currently catppuccin, dracula, everforest, gruvbox, kanagawa, monolith, nord, rose-pine, tokyo-night) | `"native"` (the macOS look) |
| `ghostty` | Ghostty theme names to try, the first one Ghostty has wins (`ghostty +list-themes` shows them) | Pyralis writes a Ghostty theme from your `terminal` colours (`~/.config/ghostty/themes/pyralis-<id>`) |
| `bat` | A bat theme (`bat --list-themes`) | `"ansi"`: bat uses the terminal's colours |
| `vscode.themes` | VS Code colour theme names to try, the first one installed wins | VS Code's Default Dark Modern / Default Light Modern |
| `vscode.extension` | The extension with those themes (its id from the marketplace page), installed when you pick the theme | Nothing is installed |
| `vscode.openVSXExtension` | VSCodium and Cursor install extensions from [Open VSX](https://open-vsx.org), not Microsoft's marketplace. If your theme's extension isn't there, the id of one on Open VSX that is (put its theme name in `vscode.themes` too) | `vscode.extension` |
| `neovim.colorscheme` | A Neovim colour scheme | Neovim's own `default`, in light or dark |
| `neovim.plugin` | The GitHub repo with that colour scheme, added to LazyVim (loaded only when used) | None (for schemes built into Neovim or LazyVim, like `tokyonight` and `catppuccin`) |
| `neovim.pluginName` | A name for that plugin, if its repo name is unclear (`rose-pine/neovim` → `rose-pine`) | The repo's name |
| `obsidian.name` / `.repo` | Any Obsidian community theme: its name exactly as Obsidian's theme browser shows it (the `name` in its `manifest.json`), and the GitHub repo it comes from (without `repo`, only vaults that already have the theme use it). Its `manifest.json` and `theme.css` are downloaded into each vault's `.obsidian/themes/<name>/` when you pick the theme, and with `"light": true` Obsidian switches to light mode | Obsidian's own theme |

## What you can leave out

Everything but `palette` has a default, worked out from it:

| Part | Default |
| --- | --- |
| `name` | From the file name: `night-owl.json` → "Night Owl" |
| `light` | `false` |
| `colors` | `background` = base, `surface` = surface, `text` = text, `subtext` = text mixed 30% of the way toward background, `accent` = mauve, `accent2` = blue, `swatches` = red, peach, yellow, green, blue, mauve |
| `terminal` | background = base, foreground = text, cursor = text, cursor text = base, selection = surface with text; `ansi` from the palette (surface, red, green, yellow, blue, mauve, sapphire, text, then overlay and the same colours again) |
| `macos.tint` | The `colors.accent` colour |
| `macos.accent` | The closest of macOS's eight to the tint (greys become graphite) |
| `macos.appearance`, `.highlight`, `.iconStyle`, `.iconColor` | See [More of System Settings › Appearance](#more-of-system-settings--appearance) |
| `apps` | See [Apps](#apps) |

You can also leave out parts of a group: `"colors": { "accent": "#FF0000" }` only changes the accent.

## Save your changes as a theme

You don't have to write theme files by hand. Pick a theme, then change things the usual way: another
wallpaper, light or dark, the accent or highlight colour, the icon style in System Settings › Appearance,
another theme in Ghostty, VS Code or Obsidian, another OmniShell bar theme. The flame menu then offers:

- **Save Changes to <theme>…** (greyed out while nothing differs; hover it to see what does). It lists
  your changes and saves them into the theme, so picking it again gives you them. For a built-in theme this
  writes your own version, `<theme>.json` in your themes folder.
- **Undo Changes to <theme>** (also greyed out while nothing differs) undoes what you changed since picking
  the theme or since your last save, wallpaper included: the same as picking it again.
- **Save as New Theme…** asks for a name and makes a new theme: the current one with your changes, and the
  wallpaper on your main screen in its own new wallpaper folder. It's then your current theme and in the picker.
- **Undo to Original <theme>…** (once you've saved changes to a built-in theme) moves your version to the
  Bin, so the theme is back to how it came with Pyralis, with its first wallpaper.

- **Delete <theme>…** (only for themes you made, not the built-in ones or macOS) asks first, then moves
  the theme file to the Bin, and its wallpaper folder too unless you untick that (the window says how many
  pictures are in it). You can take them back out of the Bin. Pyralis then switches to the macOS theme.

Not the same as **Restore Mac to Before Pyralis…** at the bottom of the menu: that undoes everything
Pyralis ever changed on your Mac, for every theme ([what it does](what-pyralis-changes.md#undo-everything)).

What it notices: the wallpaper on the main screen (the one with the menu bar), everything on System
Settings › Appearance, and the OmniShell, Ghostty, VS Code / VSCodium / Cursor and Obsidian themes, for the
apps a theme changes (the [`applyX` settings](settings.md)). The apps Pyralis colours from the palette
(Kitty, WezTerm, Alacritty, Starship, fzf, btop, tmux…) keep the theme's colours, and so does Neovim.

Good to know:

- The wallpaper is **copied** into the theme's folder if it isn't there already. The original stays
  where it is, and a different picture with the same name is never replaced. Live and video wallpapers
  can't be saved.
- A theme you saved over that was your own file is kept once as `<theme>.json.pyralis-backup`. Its
  comments aren't kept in the new version.
- Ghostty's "light and dark" pair (`light:…,dark:…`) is saved as the half that matches the theme.
- An Obsidian theme is saved with the GitHub repo it comes from, looked up in Obsidian's list of community
  themes. If that can't be found (offline), the theme is only used in vaults that already have it.
- **The macOS theme** keeps your changes in `macos.json` in your themes folder: only what you changed, on
  top of the macOS theme, which keeps following the Mac otherwise. It can hold `macos` (everything above
  under [More of System Settings › Appearance](#more-of-system-settings--appearance)) and the apps
  `omnishell`, `ghostty`, `vscode` and `obsidian`; its colours stay Apple's. A Ghostty or VS Code theme
  saved into it is used all the time instead of switching with light/dark, and saving Light or Dark
  turns Auto off (the save window says so). A wallpaper that isn't one of macOS's own is copied into the
  `macos` folder of your wallpaper folder, which the picker's macOS tab shows next to Apple's pictures.

## Colours other apps can read

Every time you pick a theme, Pyralis also writes its colours to `~/.config/pyralis/colors/`
(`colors.sh`, `colors.lua`, `colors.json`, `colors.css`), so SketchyBar, JankyBorders or your own
scripts can follow your themes: see [colour exports](color-exports.md). They use 15 fixed names, taken
from your theme file:

| Name | From |
| --- | --- |
| `background`, `surface`, `text`, `accent`, `accent2` | `colors` (or their defaults above) |
| `subtext` | `colors.subtext`, or text mixed 30% toward background |
| `overlay`, `red`, `peach`, `yellow`, `green`, `blue`, `sapphire`, `lavender`, `mauve` | `palette` |

**A promise:** these names stay. New ones may be added in later versions, but none is ever renamed or
removed, so a config written for them keeps working.

## When something is wrong

A theme file with a mistake is skipped, and a **warning** at the top of the flame menu (and in the
picker) says what's wrong, like:

> Theme file "night-owl.json": "palette.red" should be a colour like "#1E1E2E"

Click the warning to open the themes folder. Fix the file and open the menu again: the warning goes
away and the theme is back.

## Only use theme files you trust

A theme file only holds colours and names, and Pyralis checks every value before using it: colours
must look like `#RRGGBB`, and names can't contain quotes, backslashes or line breaks, so a theme can't
sneak extra settings into your config files. But a theme can name a **VS Code extension**, a **Neovim
plugin** or an **Obsidian theme**, and those get installed from the internet when you pick it. They're
the same ones you'd install yourself, but only use theme files from people you trust. (For your own
themes, nothing is installed ahead of time: only when you pick one.)
