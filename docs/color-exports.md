# Colour exports: let any app follow your theme

Pyralis changes a lot of apps for you (Ghostty, Starship, VS Code, …). But you may use a bar, a border
tool or a script that Pyralis doesn't know. For those, Pyralis **publishes** the current theme's
colours, and your config **reads** them, the way Linux setups share pywal or matugen colours with
Waybar and Hyprland.

Every time you pick a theme, Pyralis writes the same colours in four formats to
`~/.config/pyralis/colors/`:

| File | Looks like | Handy for |
| --- | --- | --- |
| `colors.sh` | `export PYRALIS_ACCENT=0xffcba6f7` | SketchyBar, JankyBorders, shell scripts |
| `colors.lua` | `return { accent = 0xffcba6f7, … }` | SketchyBar configs written in Lua (SbarLua) |
| `colors.json` | `{ "accent": "#CBA6F7", … }` | Scripts (`jq`), anything that reads JSON |
| `colors.css` | `:root { --pyralis-accent: #CBA6F7; … }` | Web pages, widgets, user styles |

`colors.sh` and `colors.lua` write colours as `0xAARRGGBB` (`ff` = fully opaque), the way SketchyBar and
JankyBorders want them. `colors.json` and `colors.css` use `#RRGGBB`.

**Your configs stay yours.** Pyralis never edits `sketchybarrc`, `bordersrc` or any other config for
this. A config opts in by reading the file and keeps its own colours as a fallback. So if the file isn't
there (Pyralis isn't installed, or you used Restore Mac to Before Pyralis), everything still works, just in
your own colours.

## The names

The same 15 names in every file, always all there:

| Name | What it's for |
| --- | --- |
| `background` | The main background |
| `surface` | Slightly raised things: pills, panels, the selected line |
| `overlay` | Borders, separators, very dim text |
| `text` | Normal text |
| `subtext` | Dimmed text: labels, secondary info |
| `accent` | The theme's main colour (focused workspace, active border) |
| `accent2` | A second accent (the other end of a gradient) |
| `red`, `peach`, `yellow`, `green`, `blue`, `sapphire`, `lavender`, `mauve` | The theme's colours, named after Catppuccin's |

Next to the colours, each file also says which theme it is: `id` (`"nord"`), `name` (`"Nord"`) and
`light` (true for light themes). In `colors.sh` they're `PYRALIS_ID`, `PYRALIS_NAME` and `PYRALIS_LIGHT`
(`1` or `0`). The colours there are `PYRALIS_` + the name in capitals: `PYRALIS_ACCENT2`, `PYRALIS_SUBTEXT`, ….

**A promise:** these names stay. New ones may be added in later versions, but none is ever renamed or
removed. A config you write today keeps working.

For the macOS theme (light/dark on Auto), the files switch between its light and dark colours when
macOS does. How a theme file sets these colours: [theme files](themes.md#colours-other-apps-can-read).

## SketchyBar

When the colours change, Pyralis runs `sketchybar --reload` (only if SketchyBar is running). Your
config runs again and picks up the new colours, as long as it reads the file.

### A bash config (`sketchybarrc`)

Most SketchyBar configs keep their colours in one place, often a `colors.sh` next to `sketchybarrc`
that the bar and its plugins `source`. Add two lines at the top and use each Pyralis colour **with your
own colour as the fallback** (`${NAME:-fallback}` means "use NAME if it's set, otherwise fallback"):

```bash
# ~/.config/sketchybar/colors.sh
# Pyralis colours, if there are any. Your own colours below stay as the fallback.
PYRALIS="$HOME/.config/pyralis/colors/colors.sh"
[ -f "$PYRALIS" ] && source "$PYRALIS"

export BAR_COLOR=0x00000000                       # this one stays the same in every theme
export PILL=${PYRALIS_SURFACE:-0xff313244}
export TEXT=${PYRALIS_TEXT:-0xffcdd6f4}
export SUBTEXT=${PYRALIS_SUBTEXT:-0xffa6adc8}
export ACCENT=${PYRALIS_ACCENT:-0xffcba6f7}
export ON_ACCENT=${PYRALIS_BACKGROUND:-0xff1e1e2e}
```

Plugins that `source` your `colors.sh` get the theme colours too.

### A Lua config (SbarLua)

```lua
-- ~/.config/sketchybar/colors.lua
-- Pyralis colours, if there are any. Your own colours below stay as the fallback.
local ok, pyralis = pcall(dofile, os.getenv("HOME") .. "/.config/pyralis/colors/colors.lua")
if not ok then pyralis = {} end

return {
  bar       = 0x00000000,
  pill      = pyralis.surface    or 0xff313244,
  text      = pyralis.text       or 0xffcdd6f4,
  subtext   = pyralis.subtext    or 0xffa6adc8,
  accent    = pyralis.accent     or 0xffcba6f7,
  on_accent = pyralis.background or 0xff1e1e2e,
}
```

`pcall` means a missing file is fine: `pyralis` is then empty and every `or` falls back to your colour.

### A config you downloaded

A SketchyBar config from someone else (GitHub, Reddit, a dotfiles repo) has its own colours written in
it, so it won't change with your themes until you hook it up. Pyralis can't do this for you, because it
never edits your configs. You do it **once per config**:

1. **Find where it keeps its colours.** Almost every config has one file for that: `colors.sh` next to
   `sketchybarrc` in a bash config, `colors.lua` in a Lua config. (No such file? Search the config for
   `0xff`: those are its colours.)
2. **Add the lines that read Pyralis's colours** at the top of that file: the two bash lines or the
   two Lua lines shown above.
3. **Swap each colour for the Pyralis colour that means the same**, keeping the original after `:-`
   (bash) or `or` (Lua), so the config still works without Pyralis.
4. Save, and run `sketchybar --reload` once to see it. From then on, Pyralis reloads it every time you
   pick a theme.

Every config names its colours differently (`BG1`, `ITEM_BG_COLOR`, `MAGENTA`, …), so step 3 is the
part to think about. Which colour goes where:

| What the config's colour is for | Pyralis colour |
| --- | --- |
| The bar's background, or a big panel | `background` |
| Pills, boxes, item backgrounds | `surface` |
| Borders, separators, very dim things | `overlay` |
| Normal text and icons | `text` |
| Grey or dimmed text, labels | `subtext` |
| The highlight: focused workspace, active item | `accent` (a second highlight: `accent2`) |
| Text sitting on top of the highlight colour | `background` |
| A named colour: red, orange, yellow, green, blue, cyan, purple | `red`, `peach`, `yellow`, `green`, `blue`, `sapphire`, `mauve` (or `lavender`) |
| Something meant to be see-through, like `0x00000000` | Leave it as it is |

**Don't use one Pyralis colour for everything.** With `PYRALIS_ACCENT` on every line, the bar
background, the pills and the text all turn into the accent colour.

For example, a downloaded `colors.sh` with

```bash
export ITEM_BG_COLOR=0xff353c3f
export MAGENTA=0xffb39df3
```

becomes

```bash
PYRALIS="$HOME/.config/pyralis/colors/colors.sh"
[ -f "$PYRALIS" ] && source "$PYRALIS"

export ITEM_BG_COLOR=${PYRALIS_SURFACE:-0xff353c3f}
export MAGENTA=${PYRALIS_MAUVE:-0xffb39df3}
```

A colour that's partly see-through (it doesn't start with `0xff`, like `0x80353c3f`) would turn solid
with a Pyralis colour, because those are always solid. Leave those as they are.

Turn the reload off with `"applySketchyBar": false` in config.jsonc.

## JankyBorders

**Works without changing anything.** Restarting JankyBorders brings back your own colours until you
pick a theme again; to keep the theme colours then too, add two lines to `bordersrc` (below, optional).

Pyralis sets the **active** window border (the one around the window you're using) to the theme's
`accent` → `accent2` gradient, live, while JankyBorders is running. It does that the way JankyBorders
is meant to be changed: by calling `borders active_color=…`. If JankyBorders isn't running, Pyralis
doesn't start it.

Everything else stays yours: the **inactive** colour (the border around the other windows), the width,
the style. `bordersrc` is never edited.

That live change lasts until JankyBorders restarts (after a restart, or with `brew services restart
borders`); then it runs your `bordersrc` again. To keep the theme colours after a restart as well, let
`bordersrc` read the file:

```bash
#!/bin/bash
# ~/.config/borders/bordersrc
# Pyralis colours, if there are any. Your own colours below stay as the fallback.
PYRALIS="$HOME/.config/pyralis/colors/colors.sh"
[ -f "$PYRALIS" ] && source "$PYRALIS"

options=(
  style=round
  width=2.0
  hidpi=on
  active_color="gradient(top_left=${PYRALIS_ACCENT:-0xffcba6f7},bottom_right=${PYRALIS_ACCENT2:-0xff89b4fa})"
  inactive_color=0x00000000   # 00 at the start = fully see-through: no border on the other windows
)

borders "${options[@]}"
```

Turn it off with `"applyJankyBorders": false`. (`applyBorders` is a different setting: the OmniWM borders.)

## Anything else

- **A shell script:** `source ~/.config/pyralis/colors/colors.sh`, then use `$PYRALIS_ACCENT` and friends.
- **JSON:** `jq -r .accent ~/.config/pyralis/colors/colors.json` prints `#CBA6F7`.
- **CSS:** load `colors.css`, then `color: var(--pyralis-accent, #cba6f7);` (the second value is the fallback).

To have an app reload when the theme changes, add a command to `onThemeChange` (below).

## Your own commands: `onThemeChange`

A list of commands in `~/.config/pyralis/config.jsonc` that Pyralis runs after every theme change,
after the colour files are written:

```jsonc
"onThemeChange" : [
  "~/bin/my-theme-script.sh",
  "sketchybar --trigger theme_changed",
  "echo \"$(date): $PYRALIS_NAME\" >> ~/pyralis-themes.log"
]
```

- They run **after every theme pick** (also when you pick the theme you already have), and when macOS
  switches light/dark while you use the macOS theme.
- They run **in the background**, all at the same time, so the picker never waits for them. Need one
  after another? Put them in one command with `&&` between them.
- Each runs with `/bin/sh`, from your home folder, with the usual places for tools (Homebrew, MacPorts,
  Nix, `~/.local/bin`, …) in its `PATH`.
- Each gets **10 seconds**. A command that's still busy then is stopped. Something that should keep
  running (starting an app, say) can end with `&`.
- A command that fails (or is stopped) shows as a **warning at the top of the flame menu**, with the
  last line it printed as an error. It's also in the log
  (`log stream --predicate 'process == "Pyralis"'`). The warning goes away once it works again.
- They only come from **your own config.jsonc**. A theme file can never run commands.

Each command gets these environment variables:

| Variable | Value |
| --- | --- |
| `PYRALIS_ID` | The theme's id, like `nord` (`macos` for the macOS theme) |
| `PYRALIS_NAME` | Its name, like `Nord` |
| `PYRALIS_LIGHT` | `1` for a light theme (or the macOS theme in light mode), otherwise `0` |
| `PYRALIS_COLORS` | The folder with the colour files: `~/.config/pyralis/colors` |
| `PYRALIS_RESTORED` | `1` only after Restore Mac to Before Pyralis (see below) |

## Turning it off, and Restore

- `"applyColorExports": false` stops writing the files (the last ones stay until you delete them).
- **flame › Restore Mac to Before Pyralis…** removes the colour files (they're in Pyralis's list of files it
  created). Then SketchyBar reloads, JankyBorders runs your own `bordersrc` again, and your
  `onThemeChange` commands run one last time with `PYRALIS_RESTORED=1` and no colour files, so a script
  can switch back to its own colours too. A config that reads the files with a fallback is back on your
  own colours without you changing anything.
