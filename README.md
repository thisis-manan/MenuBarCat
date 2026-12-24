# Menu Bar Cat

A small pixel-art cat that lives in your Mac's menu bar. It strolls, naps, grooms, stretches, watches your cursor and sometimes pounces at it.

![Seven cats: orange tabby, grey tabby, black, white, tuxedo, siamese and calico](docs/cats.png)

- **Click the cat** to pet it.
- **Click its bed** for the menu: cat color, size, go to bed, hide, chase cursor, show in full screen, launch at login.
- **Drag the bed** to move it along the menu bar.

It needs no special permissions and doesn't use the network.

## Install

Requires macOS 14 or later.

1. Download `MenuBarCat.zip` from this repository's Releases page and unzip it.
2. Move `MenuBarCat.app` to your Applications folder and open it.
3. The app isn't notarized by Apple, so macOS will block it the first time. Go to **System Settings → Privacy & Security**, scroll down and choose **Open Anyway**.

## Build it yourself

You need Apple's Command Line Tools (`xcode-select --install`), not the full Xcode.

```sh
./build.sh             # for this Mac
./build.sh --release   # Apple silicon and Intel, plus a zip
open build/MenuBarCat.app
```

`build/MenuBarCat.app/Contents/MacOS/MenuBarCat --self-check` runs the behaviour checks.

## Good to know

- The cat appears only on the main display.
- It blocks clicks on whatever is directly beneath it, until it moves on.
