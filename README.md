<p align="center">
  <img src="assets/AppIcon-1024.png" alt="Pyralis app icon" width="128">
</p>

<h1 align="center">Pyralis</h1>

<p align="center">
  <b>Pick a theme and your whole Mac follows.</b><br>
  <a href="https://github.com/WazzoMC/pyralis/releases/latest">Download</a> ·
  <a href="#install">Install</a> ·
  <a href="#everyday-use">How to use it</a> ·
  <a href="docs/make-a-theme.md">Make a theme</a> ·
  <a href="docs/settings.md">Settings</a> ·
  <a href="docs/troubleshooting.md">Help</a>
</p>

<p align="center">
  <a href="https://github.com/WazzoMC/pyralis/releases/latest"><img alt="Latest release" src="https://img.shields.io/github/v/release/WazzoMC/pyralis?style=for-the-badge&labelColor=1e1e2e&color=fab387&label=release"></a>
  <a href="https://github.com/WazzoMC/pyralis/releases"><img alt="Downloads" src="https://img.shields.io/github/downloads/WazzoMC/pyralis/total?style=for-the-badge&labelColor=1e1e2e&color=f38ba8"></a>
  <a href="https://github.com/WazzoMC/pyralis/stargazers"><img alt="Stars" src="https://img.shields.io/github/stars/WazzoMC/pyralis?style=for-the-badge&labelColor=1e1e2e&color=f9e2af"></a>
  <img alt="macOS 14 or newer" src="https://img.shields.io/badge/macOS-14%2B-cba6f7?style=for-the-badge&labelColor=1e1e2e&logo=apple&logoColor=cdd6f4">
  <img alt="Apple silicon and Intel" src="https://img.shields.io/badge/Apple_silicon_%2B_Intel-89b4fa?style=for-the-badge&labelColor=1e1e2e">
  <a href="LICENSE"><img alt="MIT licence" src="https://img.shields.io/badge/licence-MIT-a6e3a1?style=for-the-badge&labelColor=1e1e2e"></a>
</p>

<p align="center">
  <img src="assets/screenshots/theme-picker.jpg" alt="The Pyralis theme picker: theme cards in a 3D cover flow, each with its wallpaper and colours" width="100%">
</p>

Press a shortcut and your wallpapers fly in as a 3D cover-flow picker. Pick one and it sweeps in with
a smooth animation. Pick a **theme** instead, and in under a second your wallpaper, light/dark mode,
macOS's accent and folder colours, your terminal, your code editor and more all switch to match.

- **Sixteen themes:** Catppuccin (Mocha and Latte), Tokyo Night, Gruvbox, Everforest, Nord, Rosé Pine
  (Dawn and Moon), Kanagawa (Lotus and Wave), Flexoki (Dark and Light), Osaka Jade, Ristretto, Dracula and
  Monolith, each with its own wallpapers. Plus **macOS**, the Mac's own look, to go back any time.
- **Works on any Mac:** Pyralis changes the apps you have and quietly skips the rest.
- **Light as a feather:** while it waits, it uses 0% CPU and about 12 MB of memory, less than one
  browser tab. [The numbers](#light-as-a-feather).
- **Safe to try:** it never touches your own pictures, and keeps a copy of everything before it changes
  it. One click on **Restore Mac to Before Pyralis…** puts your Mac back the way it was, any time.
- **Free and open source** (MIT licence), and it updates itself, quietly.

> In old stories, the *pyralis* was a tiny winged creature that lived inside fire. This app is the
> little thing that keeps your setup lit 🔥.

## Showcase

<p align="center">
  <img src="assets/screenshots/wallpaper-picker.jpg" alt="The wallpaper picker: a tab per theme and the wallpapers in a 3D cover flow" width="100%">
</p>

<p align="center">
  <img src="assets/screenshots/theme-picker-monolith.jpg" alt="The theme picker with Monolith selected" width="100%">
</p>

https://github.com/user-attachments/assets/3d4acb82-9359-4e71-b8d9-ca36fa98b3d0

---

## Install

You need **macOS 14 (Sonoma) or newer**, on an Apple silicon or Intel Mac.

### Download (recommended)

1. Download **Pyralis-x.y.z.dmg** from the [latest release](https://github.com/WazzoMC/pyralis/releases/latest).
2. Open it and drag **Pyralis** onto the **Applications** folder in the window that appears.
3. Open Pyralis from your Applications folder.

**The first time, macOS stops it** with a message that Apple "could not verify" Pyralis. That's
expected: Pyralis is free and open source, and isn't paid-signed ("notarized") by Apple yet. To open it:

1. Click **Done** in that message.
2. Open **System Settings › Privacy & Security** and scroll down to Security.
3. Next to "Pyralis was blocked…", click **Open Anyway**, then confirm with your password or Touch ID.

You only do this once. Updates that Pyralis installs itself don't ask again.

### Homebrew

If you use [Homebrew](https://brew.sh):

```bash
brew install --cask wazzomc/tap/pyralis
```

The first start needs the same **Open Anyway** step as above. Want to build it yourself instead? See
[building from source](docs/building.md).

---

## First start

A welcome window shows your two shortcuts and lists the apps on your Mac that a theme will change.
Untick any you'd rather keep as they are, choose whether Pyralis starts when you log in and whether
it installs updates by itself, and press **Start using Pyralis**. Only then does it download the starter
wallpapers (about 100 MB, once; again only when an update brings a new theme) and the matching themes
for your code editors.

Pyralis has **no Dock icon**: it lives in the menu bar as a small **flame**. (A Dock icon appears only
while one of its windows is open.) You can open the welcome window again any time: flame → **Welcome…**.

---

## Everyday use

| Shortcut | What it does |
| --- | --- |
| **Option+B** | Open the wallpaper picker |
| **Option+Shift+B** | Open the theme picker |
| ← → (or H L) | Move between cards |
| Two fingers left/right on the trackpad (or the scroll wheel) | Move between cards too |
| ↑ ↓ (or K J) | Switch folder (wallpaper picker) |
| Return, Space or double-click | Use the selected wallpaper or theme |
| R | Jump to a random one |
| Tab | Switch between wallpapers and themes |
| Esc, Q or click outside | Close the picker |

The keys inside the picker can be changed too: [`pickerKeys`](docs/settings.md#change-the-pickers-keys).

Option is the **⌥** key, next to Command. Prefer something else? flame → **Change Shortcuts…**, click a
shortcut and press the new keys. Want Caps Lock? Turn it into a Hyper key first (Control + Option +
Command, [how](docs/settings.md#use-caps-lock-a-hyper-key)), then record Caps Lock + B.

Know the keys by heart? Turn on the [minimal picker](docs/settings.md#a-cleaner-minimal-picker) and the
key hints and folder tabs hide until you need them.

**The wallpaper picker** has a tab per theme (your current theme first) and a **macOS** tab with
Apple's own wallpapers (plus any you put in the `macos` folder). Its last card opens System Settings for the live and video wallpapers.

**The theme picker** shows each theme's colours. Press Return and everything switches, including the
wallpaper you last picked for that theme.

**The flame menu** in the menu bar has both pickers, plus:

- **Change Shortcuts…** to record new shortcuts by pressing them
- **Save Changes to <theme>…**, **Undo Changes to <theme>**, **Save as New Theme…** and **Undo to Original
  <theme>…** (and **Delete <theme>…** for themes you made): changed the wallpaper, light/dark, the icon style or an app's theme by hand? Keep it in the
  theme, undo it, or make a new theme of it ([more](docs/themes.md#save-your-changes-as-a-theme))
- **About Pyralis** and **Check for Updates…**
- **Open Wallpaper Folder**, **Open Themes Folder** (your own themes) and **Open Config File** (your settings)
- **Restore Mac to Before Pyralis…** (at the bottom) undoes everything Pyralis changed, not just one theme (see below)
- **Welcome…** to change which apps a theme changes
- **Launch at Login** and **Quit Pyralis**
- A **warning** at the top if something's wrong, like a typo in your settings or a shortcut another
  app already uses. Click it to open the settings file.

---

## What a theme changes

- **Your Mac:** the wallpaper (one per theme, remembered), light or dark mode, and macOS's accent,
  text highlight and icon & folder colours.
- **Terminals:** Ghostty, Kitty, WezTerm and Alacritty, live, in every open window.
- **Terminal tools:** Starship, fzf, bat, btop, eza, lazygit, tmux and Neovim (LazyVim). fzf and bat
  need [one line of shell setup](docs/what-pyralis-changes.md#terminal-apps-shell-setup).
- **Apps:** VS Code, VSCodium and Cursor, Obsidian, and (off by default) Zen browser's accent colour.
- **Tiling setups:** the OmniShell bar and OmniWM window borders, JankyBorders, and SketchyBar
  (once its config reads Pyralis's colours, two lines).
- **Anything else:** Pyralis writes each theme's colours to small files any bar, app or script can read,
  and can run your own commands when the theme changes: [colour exports](docs/color-exports.md).

Only apps that are on your Mac are touched, and you choose which ones in the welcome window. Before
Pyralis changes an app's settings file the first time, it keeps a copy next to it (`.pyralis-backup`).

**Changed your mind?** Flame → **Restore Mac to Before Pyralis…** puts back your apps' settings, macOS's
colours, light/dark mode and your wallpaper, the way they were before Pyralis. The copies stay, so you
can try themes again and restore again as often as you like. (A settings file you edited by hand in
the meantime is kept next to it as `.pyralis-before-restore`.)

Every detail, file by file: [what Pyralis changes, and how to undo it](docs/what-pyralis-changes.md).

**Your wallpapers** live in `~/Pictures/pyralis-wallpapers`, one folder per theme. Drop a picture into
a theme's folder and it shows up the next time you open the picker. Pyralis never changes, moves or
deletes your pictures. When you pick a wallpaper, it arrives with one of three
[transitions](docs/what-pyralis-changes.md#transitions) (or none, if you prefer).

---

## Updates

Pyralis checks for a new version when it starts and after your Mac wakes from sleep (at most once a
day). If there is one, it downloads it quietly and installs it at a moment when none of its windows
are open: it restarts in about a second, without interrupting you. Every update is signed, and
Pyralis refuses anything that isn't.

Prefer to decide yourself? Untick it in the welcome window (or set
`"installUpdatesAutomatically": false`): nothing installs or pops up by itself, and the flame menu
shows **Update to Pyralis x.y.z…** when there's one. Flame → **Check for Updates…** always works.

Installed with Homebrew? Pyralis updates itself, so `brew upgrade` leaves it alone.

---

## Light as a feather

Pyralis is built to disappear when you're not using it: no timers, nothing running in the background.
The picker only exists while it's open. Measured on a MacBook Air (M5), Pyralis 0.4:

| While Pyralis waits | |
| --- | --- |
| CPU | **0.0%** |
| Energy impact | **0** |
| Wakeups | **none** |
| Memory | **about 12 MB** |

Starting up, including the update check, takes 0.11 seconds of CPU in total. Picking a theme takes
under a second, then it's idle again. [Check it yourself](docs/troubleshooting.md#check-how-light-pyralis-is-yourself).

## Privacy

No account, no tracking, no analytics. Pyralis only goes online to check for updates (on GitHub), to
download the starter wallpapers (once, and again when an update brings a new theme), to download the themes for your code editors and Obsidian
once, and to look up where an Obsidian theme comes from when you save it into a theme. No personal information is sent.

---

## Settings

Everything can be changed in one small settings file: flame → **Open Config File**. Change a value,
save, and it applies the next time you open a picker. Popular changes:
[different shortcuts](docs/settings.md#use-different-shortcuts),
[your favourite transition](docs/settings.md#always-use-your-favourite-transition),
[only switch wallpapers](docs/settings.md#only-switch-wallpapers-dont-touch-my-other-apps) and
[a different wallpaper folder](docs/settings.md#use-a-different-wallpaper-folder).
All settings: [docs/settings.md](docs/settings.md).

**Make your own theme:** every theme is one small file. Drop yours in flame → **Open Themes Folder**
and it shows up in the picker. A palette of 13 colours is enough: follow the step-by-step guide,
[Make your own theme](docs/make-a-theme.md), or see every option in [docs/themes.md](docs/themes.md).

## Help

- **macOS won't open Pyralis:** see the [Open Anyway steps](#download-recommended).
- **A shortcut does nothing:** open the flame menu; a warning at the top says what's wrong.
- **An app didn't change:** check it's ticked in flame → **Welcome…**, then see
  [troubleshooting](docs/troubleshooting.md), which covers each app.

## Uninstall

1. Flame → **Restore Mac to Before Pyralis…** first, if you want your apps and colours back the way they were.
   (Otherwise they stay on the last theme.)
2. Flame → turn off **Launch at Login**, then **Quit Pyralis**.
3. Delete Pyralis from your Applications folder (Homebrew: `brew uninstall --cask --zap pyralis`).
4. Optional: delete the `~/.config/pyralis` folder (your settings).

Your wallpapers stay yours. Already deleted Pyralis without restoring? See
[undo everything](docs/what-pyralis-changes.md#undo-everything) to do it by hand.

## Wallpaper credits

The starter wallpapers are the work of many talented artists. I didn't make them, I just love them.
If one of them is yours and you'd like to be credited, or you'd rather it wasn't included, please
[open an issue](https://github.com/WazzoMC/pyralis-wallpapers/issues) and I'll sort it out right away. 💛

## License

MIT, see [LICENSE](LICENSE). Made by [WazzoMC](https://github.com/WazzoMC). Companion to
[macos-dotfiles](https://github.com/WazzoMC/macos-dotfiles), but works on its own.
