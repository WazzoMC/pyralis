# Troubleshooting

[← Back to the README](../README.md)

**macOS says Pyralis "can't be opened" or "Apple could not verify" it.**
That's expected the first time: Pyralis is free and open source, and not notarized by Apple yet.
Click **Done**, then open **System Settings › Privacy & Security**, scroll down and click
**Open Anyway** next to Pyralis. You only do this once per download; updates installed by Pyralis
itself don't ask again.

**The shortcut does nothing.**
Check that Pyralis is running: `pgrep Pyralis` in Terminal should print a number. If it doesn't,
open `/Applications/Pyralis.app`. If it is running, open the flame menu: a warning at the top says
if another app already uses that shortcut ([pick a different one](settings.md#use-different-shortcuts)) or if
Pyralis didn't understand how it's written in `config.jsonc`.

**I can't see the flame icon in the menu bar.**
If your menu bar hides itself (or a custom bar like OmniShell sits on top of it), move the mouse to
the very top of the screen to show it. On a crowded menu bar, macOS may hide icons that don't fit
behind the notch. Also check that `"showMenuBarIcon"` isn't `false`.

**My settings change didn't apply.**
Close the picker and open it again, because settings are read each time it opens. If that doesn't
help, there's probably a typo in `config.jsonc` (a missing comma or quote). The flame menu and the
picker show a warning with the line number.

**SketchyBar (or JankyBorders after a restart) didn't change colour.**
Pyralis never edits their configs: they follow the theme once they read Pyralis's colour file, a two-line
change shown in [colour exports](color-exports.md#sketchybar). Check the file is there with
`cat ~/.config/pyralis/colors/colors.sh` (it's written when you pick a theme, if `"applyColorExports"`
is on). The live JankyBorders change only happens while it's running.

**A warning says an `onThemeChange` command failed.**
It shows the last error line the command printed. Try the command in Terminal to see the whole message.
Pyralis runs it with `/bin/sh`, not your own shell, so aliases and functions from `.zshrc` aren't there;
use the full command or put it in a script. A command that needs more than 10 seconds is stopped: end it
with `&` to let it keep running in the background.

**Ghostty didn't change theme.**
Pyralis uses the theme's Ghostty theme if Ghostty has it (`ghostty +list-themes` shows them), and
otherwise writes one from the theme's terminal colours (`~/.config/ghostty/themes/pyralis-<theme>`).
Check that no other `theme = ...` line wins: Pyralis updates the ones in Ghostty's usual config files,
but not in files you `config-file =` include yourself.

**My own theme doesn't show up in the picker.**
Theme files go in flame → **Open Themes Folder**, end in `.json`, and have a name in lowercase letters,
numbers and dashes (`my-theme.json`). If the file has a mistake, the flame menu shows a warning at the
top that says what and where. See [theme files](themes.md).

**Zen's accent colour didn't change.**
It's off by default: set `"applyZen": true` in `config.jsonc` first. Then quit Zen completely (⌘Q) and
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
Check [the shell setup](what-pyralis-changes.md#terminal-apps-shell-setup), then open a new tab once (tabs opened before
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

**"Downloading the starter wallpapers…" and then "couldn't be downloaded".**
Pyralis gives up if nothing at all arrives within 45 seconds, and tries again the next time you open
the picker. Usually there's no internet, or a **VPN with a kill switch** (or a firewall app) is holding
every connection back: then Safari won't load pages either. Connect the VPN (or allow Pyralis in the
firewall) and open the picker again. Flame → **Check for Updates…** waits the same way; press Cancel.

**The theme folders are empty.**
The starter wallpapers download the first time Pyralis starts (and when an update brings a new theme). If you were offline, open the picker
once you're online and they'll download (the empty picker says so if the last try didn't work). You can also grab them yourself from
[pyralis-wallpapers](https://github.com/WazzoMC/pyralis-wallpapers) (Code → Download ZIP).

**An update didn't install.**
Updates install quietly when none of Pyralis's windows (or the picker) are open; if something was
open, it happens after your Mac next wakes up, or when Pyralis quits. Flame menu → **Check for
Updates…** shows what's going on. With `"installUpdatesAutomatically": false`, nothing installs by
itself: the flame menu says **Update to Pyralis x.y.z…** instead.

**Homebrew says Pyralis is up to date, but it isn't.**
Pyralis updates itself, so `brew upgrade` leaves it alone on purpose. Use the flame menu, or
`brew upgrade --cask --greedy pyralis`.

## Reading the log

Pyralis writes what it does (and anything that went wrong) to macOS's log. Run this in Terminal, then
use Pyralis. Press Ctrl+C to stop.

```bash
log stream --predicate 'process == "Pyralis"'
```

## Check how light Pyralis is yourself

While Pyralis is idle, run this in Terminal (press `q` to quit). CPU should be `0.0`, the wakeups
(`IDLEW`) shouldn't climb, and memory (`MEM`) should be around 12 MB:

```bash
top -pid $(pgrep -x Pyralis) -stats pid,cpu,mem,idlew,power
```
