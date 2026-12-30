# Builds from source, so macOS doesn't treat the app as a blocked download.
class Menubarcat < Formula
  desc "Tiny pixel cat that lives in the menu bar"
  homepage "https://github.com/thisis-manan/MenuBarCat"
  url "https://github.com/thisis-manan/MenuBarCat/archive/refs/tags/v1.1.tar.gz"
  # Filled in after tagging: the release workflow prints it in its summary.
  sha256 "0000000000000000000000000000000000000000000000000000000000000000"
  license "MIT"
  head "https://github.com/thisis-manan/MenuBarCat.git", branch: "main"

  depends_on macos: :sonoma

  def install
    ENV["SWIFT_FLAGS"] = "--disable-sandbox" # Homebrew already runs the build in its own
    system "./build.sh"
    prefix.install "build/MenuBarCat.app"
    # Launch at Login needs the app at a path that doesn't change with each version.
    (bin/"menubarcat").write <<~SH
      #!/bin/zsh
      # Puts this version of the cat in Applications, if it isn't there yet, and opens it.
      set -e
      new="#{opt_prefix}/MenuBarCat.app"
      app="/Applications/MenuBarCat.app"
      if ! cmp -s "$new/Contents/MacOS/MenuBarCat" "$app/Contents/MacOS/MenuBarCat"; then
        pkill -x MenuBarCat && sleep 1 || true
        ditto "$new" "$app"
      fi
      open "$app"
    SH
  end

  def caveats
    <<~EOS
      To move the cat into Applications and open it, now and after each upgrade:
        menubarcat
    EOS
  end

  test do
    system prefix/"MenuBarCat.app/Contents/MacOS/MenuBarCat", "--self-check"
  end
end
