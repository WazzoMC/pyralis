# Make your own theme

[← Back to the README](../README.md)

A Pyralis theme is one small text file with a list of colours. This guide walks you through making
one from scratch, step by step. It takes about ten minutes, and you don't need to know how to code.

Want every detail instead? [Theme files](themes.md) is the full reference.

**Steps:** [1. Get a text editor](#1-get-a-text-editor) · [2. Choose your colours](#2-choose-your-colours) ·
[3. Make the file](#3-make-the-file) · [4. Try it](#4-try-it) · [5. Add wallpapers](#5-add-wallpapers) ·
[6. Fine-tune it](#6-fine-tune-it-optional) · [7. Match your apps](#7-match-your-apps-optional)

**Also:** [Change a built-in theme](#change-a-built-in-theme) · [If it doesn't show up](#if-it-doesnt-show-up) ·
[Share your theme](#share-your-theme)

---

## 1. Get a text editor

Any app that saves **plain text** works:

- **VS Code** (or another code editor), if you have one. It's the easiest: it colours the text and
  points out typos.
- **TextEdit**, which comes with your Mac. Before you start, change two things, or your file won't
  work:
  - **Format › Make Plain Text** (TextEdit normally saves formatted text).
  - **Edit › Substitutions** → untick **Smart Quotes** (TextEdit otherwise turns `"` into `“ ”`, which
    a theme file can't read).

## 2. Choose your colours

A theme needs **13 colours**, written as `#` plus six letters and numbers, like `#1E1E2E` (that's a
*hex colour*; every colour picker can show one). Five are for the background and text, eight are
accents:

| Name | What it's for | Tip |
| --- | --- | --- |
| `base` | The main background | Your darkest colour (or lightest, in a light theme) |
| `crust` | Text on top of coloured blocks, like in your prompt | A bit darker than `base` (lighter in a light theme) |
| `surface` | Selected lines, cards | A bit lighter than `base` |
| `overlay` | Borders and dimmed text | Halfway between `base` and `text` |
| `text` | Normal text | Easy to read on `base` |
| `red` | Errors | |
| `peach` | Warnings, numbers | An orange |
| `yellow` | Highlights | |
| `green` | Things that worked | |
| `sapphire` | Cyan in the terminal | A blue-green |
| `blue` | Links, folders | Also the second window border colour |
| `lavender` | An extra accent | A soft purple or blue |
| `mauve` | **Your main accent** | The picker highlight, window borders and macOS accent colour |

**Not sure where to start?** Take the colours from a theme or picture you like. Colour palette websites
(search "colour palette generator") give you hex codes, and on your Mac, **Digital Color Meter**
(in Applications › Utilities) shows the colour of anything on screen.

Don't worry about getting it perfect: you can change any colour later and see the result straight away.

## 3. Make the file

1. Click the flame in the menu bar → **Open Themes Folder**. A Finder window opens (it's
   `~/.config/pyralis/themes/`, and it starts out empty).
2. In your text editor, make a new file and paste this. It's a dark blue theme called Night Owl. Change
   the name and the colours to yours:

   ```json
   {
     "name": "Night Owl",
     "palette": {
       "base": "#011627",
       "crust": "#010E1A",
       "surface": "#0B2942",
       "overlay": "#5F7E97",
       "text": "#D6DEEB",
       "red": "#EF5350",
       "peach": "#F78C6C",
       "yellow": "#FFCB8B",
       "green": "#22DA6E",
       "sapphire": "#7FDBCA",
       "blue": "#82AAFF",
       "lavender": "#C792EA",
       "mauve": "#C792EA"
     }
   }
   ```

3. Save it in the themes folder as **`night-owl.json`**. Some rules for the name:
   - Only **lowercase letters, numbers and dashes**: `night-owl.json` works, `Night Owl.json` doesn't.
   - It must end in **`.json`**. If TextEdit asks, choose **Use .json**.
   - `macos` and `macos-light` are taken (they belong to the macOS theme).

The file name is your theme's **id**: Pyralis uses it for the theme's wallpaper folder too. The
`"name"` inside the file is what the picker shows, and it can be anything.

## 4. Try it

Open the theme picker (**Option+Shift+B**). Your theme is there, in A–Z order, with your colours on
its card. Press Return to switch to it: your terminal, prompt, macOS accent colour and more change to
your colours.

That's a complete theme. Everything you didn't write down (the card, the terminal colours, the macOS
accent) is worked out from your 13 colours.

**Changing it:** edit the file, save, then open the picker again and pick the theme again. No restart
needed.

## 5. Add wallpapers

Pyralis made an empty wallpaper folder for your theme: `~/Pictures/pyralis-wallpapers/night-owl/`
(flame → **Open Wallpaper Folder**, then the folder with your theme's id). Drop some pictures in it.
Next time you open the wallpaper picker, your theme has its own tab with them, and picking the theme
also brings back the wallpaper you last used with it.

## 6. Fine-tune it (optional)

Add any of these next to `"palette"` in your file. Each one is optional, and you can leave out parts
of it: Pyralis fills in the rest.

**A light theme.** Add `"light": true,`. Then your Mac switches to light mode when you pick the theme,
and apps get their light look. Remember to use a light `base` and a dark `text`.

**A different accent on the picker card and window borders:**

```json
"colors": { "accent": "#7FDBCA", "accent2": "#82AAFF" },
```

**A specific macOS accent colour.** macOS only has eight: graphite, red, orange, yellow, green, blue,
purple and pink. Pyralis picks the closest one to your accent, but you can choose it yourself. The
`tint` is for icons, folders and text highlights, and can be any colour:

```json
"macos": { "accent": "blue", "tint": "#82AAFF" },
```

**More of the Mac's look:** light, dark or Auto, the icon style (Default, Dark, Clear or Tinted) and
more can go in `macos` too: see [the full list](themes.md#more-of-system-settings--appearance).

**Your own terminal colours** (`terminal`) and **the dots on the card** (`colors.swatches`) can be set
too: see [the format](themes.md#the-format).

Mind the commas: every line inside `{ }` ends with a comma, except the last one.

## 7. Match your apps (optional)

Without this part, your theme already colours your terminal (Ghostty, Kitty, WezTerm, Alacritty) and
your terminal tools. Other apps keep their own default look, in light or dark to match. If one of them
already has a theme you like, you can tell Pyralis its name:

```json
"apps": {
  "bat": "Nord",
  "vscode": { "themes": ["Night Owl"], "extension": "sdras.night-owl" },
  "neovim": { "colorscheme": "nightfly", "plugin": "bluz71/vim-nightfly-colors" }
}
```

How to find the names:

| App | Where to find the name |
| --- | --- |
| **VS Code** | `themes`: the name in VS Code's theme list (**Cmd+K, then Cmd+T**). `extension`: on the extension's marketplace page, the part after `itemName=` in the address. Pyralis installs it when you pick the theme. VSCodium and Cursor get extensions from [open-vsx.org](https://open-vsx.org): if yours isn't there, add `"openVSXExtension"` with one that is (and its theme name in `themes`). |
| **Ghostty** | `ghostty +list-themes` in Terminal. Leave it out and Pyralis makes a Ghostty theme from your colours. |
| **bat** | `bat --list-themes` in Terminal. |
| **Neovim** | `colorscheme`: what you'd type after `:colorscheme`. `plugin`: the GitHub repo it comes from (`owner/name`), if it isn't built into Neovim or LazyVim. |
| **Obsidian** | `"obsidian": { "name": "…", "repo": "owner/name" }`: any community theme, also little-known ones. `name` exactly as Obsidian's theme browser shows it (Settings › Appearance › Themes › Manage), `repo` the GitHub repo it comes from. |
| **OmniShell** | `"omnishell": "…"`: one of the bar's own themes (right now: catppuccin, dracula, everforest, gruvbox, kanagawa, monolith, nord, rose-pine, tokyo-night). Anything else: leave it out for the plain macOS look. |

### How the names connect

A name isn't a search: it has to match something real, or Pyralis can't use it.

- **Ghostty, bat and OmniShell** come with their own list of themes. The name must be on that list.
  (Ghostty also uses a theme you put in `~/.config/ghostty/themes/` yourself.)
- **VS Code, Neovim and Obsidian** can get a theme from the internet, so you give two things: *where it
  comes from* (`extension`, `plugin`, `repo`) and *its name* there. When you pick your theme, Pyralis
  downloads it first (for Obsidian: the theme's `manifest.json` and `theme.css` from that GitHub repo,
  into every vault), then switches to it.

**A light theme in an app** is often the same theme in light mode. With `"light": true`, Pyralis
switches Obsidian to light mode too. Here's Flexoki Light as an example. Obsidian has one "Flexoki"
theme for light and dark, while Ghostty and Neovim have a separate light one:

```json
"light": true,
"apps": {
  "ghostty": ["Flexoki Light"],
  "neovim": { "colorscheme": "flexoki-light", "plugin": "kepano/flexoki-neovim", "pluginName": "flexoki" },
  "obsidian": { "name": "Flexoki", "repo": "kepano/flexoki-obsidian" }
}
```

A typo doesn't break anything, but the app won't look the way you wanted: VS Code uses its default
theme, Ghostty gets one made from your colours, and Neovim and Obsidian stay as they were. For the bar,
stick to OmniShell's list above.

All the details are in [Apps](themes.md#apps).

## Change a built-in theme

Want Nord with a different accent? Copy the [built-in theme file](../Resources/themes/) into your
themes folder with the **same name** (`nord.json`) and change what you like. Yours replaces the
built-in one. Delete your file to get the original back.

## If it doesn't show up

**There's a warning at the top of the flame menu.** Your file has a mistake, and the warning says
which part. Fix it, save, and open the menu again. The most common ones:

| The warning says | What to do |
| --- | --- |
| `typo around line 7` | Look at that line and the one before it. Usually a missing comma, a comma too many, or curly quotes `“ ”` instead of straight ones `"` |
| `"palette.red" should be a colour like "#1E1E2E"` | Write the colour as `#` plus exactly six letters/numbers (`#FFF` is too short) |
| `"palette.green" is missing` | All 13 palette colours are needed |
| `use only lowercase letters, numbers and dashes in its name` | Rename the file, like `my-theme.json` |

**No warning, and no theme in the picker.** Pyralis didn't find a `.json` file:

- Check it's in the right folder (flame → **Open Themes Folder**).
- Check the name really ends in `.json`. Select the file in Finder and press **Cmd+I**: under
  **Name & Extension** it may say `night-owl.json.txt` or `night-owl.rtf`. Rename it to `night-owl.json`
  (and in TextEdit, use **Format › Make Plain Text**).

More help: [Troubleshooting](troubleshooting.md).

## Share your theme

Your theme is just that one file: send it to a friend, and they drop it in their own themes folder.
When you get a theme from someone else, keep in mind that it can name a VS Code extension, a Neovim
plugin or an Obsidian theme, which get downloaded when you pick it. So only use theme files from people
you trust ([why](themes.md#only-use-theme-files-you-trust)).
