# Layout of the Pyralis DMG, read by dmgbuild (scripts/make-dmg.sh runs it).
# The window shows Pyralis on the left, an arrow, and a shortcut to Applications on the right,
# over assets/dmg/background.tiff (drawn by scripts/dmg-background.swift).
import os.path

app = defines.get("app", ".build/Pyralis.app")  # noqa: F821 (dmgbuild provides `defines`)
appname = os.path.basename(app)

format = "ULFO"                 # compressed with LZFSE: small, opens on macOS 10.11 and newer
files = [app]
symlinks = {"Applications": "/Applications"}
icon = "Resources/AppIcon.icns"  # the disk's own icon in Finder and on the desktop
background = "assets/dmg/background.tiff"

window_rect = ((200, 140), (640, 400))
default_view = "icon-view"
show_status_bar = False
show_tab_view = False
show_toolbar = False
show_pathbar = False
show_sidebar = False
icon_size = 128
text_size = 13
icon_locations = {appname: (160, 200), "Applications": (480, 200)}
