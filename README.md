<div align="center">

<img src="docs/icon.png" width="112" alt="Menu Bar Cat icon">

# Menu Bar Cat

**A tiny pixel cat that lives in your Mac's menu bar.**

<img src="docs/chase.gif" width="630" alt="A grey cat stalks a mouse pointer along the menu bar, pounces, and gets petted">

### [⬇ Download for Mac](https://github.com/thisis-manan/MenuBarCat/releases/latest/download/MenuBarCat.zip)

Free and open source · macOS 14 or later · [How to install](#install)

</div>

## Meet your cat

**It hunts your cursor.** Wiggle your pointer near the menu bar and the cat looks up. If it's in the mood, it stalks and pounces. Click it to say well done.

**It has a bed.** The more it runs around, the sleepier it gets, until it trots home and curls up.

<img src="docs/demo.gif" width="630" alt="An orange cat grooms itself, trots along the menu bar, then falls asleep in its bed">

**It comes in seven coats and three sizes.**

<img src="docs/cats.png" width="800" alt="Orange Tabby, Grey Tabby, Black, White, Tuxedo, Siamese and Calico">

**It's a good guest.** No Dock icon, no special permissions, no internet connection, and about 1% CPU on an Apple silicon MacBook.

## Install

1. [Download the zip](https://github.com/thisis-manan/MenuBarCat/releases/latest/download/MenuBarCat.zip) and open it.
2. Drag **MenuBarCat** into your **Applications** folder and open it.
3. The first time, macOS will block it. Open **System Settings → Privacy & Security**, scroll down and click **Open Anyway**.

<details>
<summary>Why does macOS block it?</summary>

Apple charges developers a yearly fee to have apps checked and approved ("notarized"). This is a free hobby project, so it hasn't been through that. All the code is here to read, and you can [build it yourself](#build-it-yourself) instead.

</details>

## Controls

- **Click the cat** to pet it.
- **Click the bed** to open the menu. Right-clicking the cat opens it too.
- **Drag the bed** to move it along the menu bar.

| In the menu | What it does |
|---|---|
| **Go to Bed / Wake Up** | Sends the cat for a long nap, or ends one |
| **Hide Cat** | Leaves just the bed, for when you're sharing your screen |
| **Cat Color**, **Size** | Changes how it looks |
| **Chase Cursor** | Turn it off for a calmer cat that only watches |
| **Show in Full Screen** | Whether it follows you into full-screen apps |
| **Launch at Login** | Starts the cat with your Mac |

## Questions

**The cat is sitting on an icon I want to click.**
It blocks clicks on whatever is directly beneath it. Wait for it to wander off, or choose **Go to Bed**.

**Where did my cat go?**
It may be behind the notch. It also hides whenever the menu bar does, and it only appears on your main display.

**It vanished in full-screen apps and I can't reach the menu.**
**Show in Full Screen** is off. Go to a normal desktop and click the bed to turn it back on.

**How do I uninstall it?**
Turn off **Launch at Login**, choose **Quit Menu Bar Cat**, then move the app to the Trash.

## Build it yourself

You only need Apple's Command Line Tools (`xcode-select --install`), not the full Xcode. There are no other dependencies.

```sh
git clone https://github.com/thisis-manan/MenuBarCat.git
cd MenuBarCat
./build.sh
open build/MenuBarCat.app
```

`./build.sh --release` builds for both Apple silicon and Intel, and makes the zip.

<details>
<summary>How the code is organised</summary>

| File | What's in it |
|---|---|
| `CatBrain.swift` | Behaviour and movement |
| `Sprites.swift` | The pixel art, written as text grids |
| `Breed.swift` | Coat colours. Start here to add a cat |
| `CatWindow.swift` | The menu bar overlay, mouse handling and menu |
| `Checks.swift` | Behaviour checks, and the images on this page |

After a change, simulate 32 hours of cat life in about a second:

```sh
build/MenuBarCat.app/Contents/MacOS/MenuBarCat --self-check
```

</details>

## Ideas and bugs

Which cat should come next? [Open an issue](https://github.com/thisis-manan/MenuBarCat/issues) to suggest one or to report a problem. If it's a bug, include your Mac model and macOS version. So far it has only been tested on an Apple silicon MacBook with a notch, so reports from other Macs are especially useful.

## License

[MIT](LICENSE)
