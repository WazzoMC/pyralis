# Homebrew cask for Pyralis. This is the master copy: the release build (.github/workflows/release.yml)
# copies it into github.com/WazzoMC/homebrew-tap (Casks/pyralis.rb) with the new version and sha256
# filled in, so edit it here, never in the tap.
#   Install:  brew install --cask wazzomc/tap/pyralis
cask "pyralis" do
  version "0.4.0"
  sha256 "0000000000000000000000000000000000000000000000000000000000000000"

  url "https://github.com/WazzoMC/pyralis/releases/download/v#{version}/Pyralis-#{version}.dmg"
  name "Pyralis"
  desc "Theme and wallpaper switcher: pick a theme and your whole Mac follows"
  homepage "https://github.com/WazzoMC/pyralis"

  livecheck do
    url :url
    strategy :github_latest
  end

  depends_on macos: ">= :sonoma"

  app "Pyralis.app"

  uninstall quit: "io.github.wazzomc.pyralis"

  # `brew uninstall --zap` also removes Pyralis's settings and preview cache.
  # Never your wallpapers (~/Pictures/pyralis-wallpapers) or the apps' backups (*.pyralis-backup).
  zap trash: [
    "~/.config/pyralis",
    "~/Library/Caches/Pyralis",
  ]

  caveats <<~EOS
    Pyralis is free and open source, but not notarized by Apple yet, so macOS stops it the first time:
      1. Open Pyralis from Applications and click Done.
      2. System Settings › Privacy & Security › scroll down › Open Anyway.
    You only do this once per version.
  EOS
end
