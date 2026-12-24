<div align="center">

<img src="docs/icon.png" width="128" alt="Menu Bar Cat icon">

# Menu Bar Cat

**A tiny pixel cat that lives in your Mac's menu bar.**

<img src="docs/demo.gif" width="630" alt="An orange cat wanders along a menu bar, then climbs into its bed and falls asleep">

[Install](#install) · [Controls](#controls) · [Build it yourself](#build-it-yourself)

</div>

It strolls about, grooms, stretches, and curls up in its bed when it gets tired. Move your pointer nearby and it will look up. Sometimes it will stalk it and pounce.

- **Moves like a cat.** It has its own energy level, so a busy cat gets sleepy and a rested one gets playful.
- **Stays in the menu bar.** No Dock icon and no windows. It even walks behind the notch.
- **Light and private.** It uses about 1% CPU on an Apple silicon MacBook, needs no special permissions, and never connects to the internet.

## Pick your cat

<img src="docs/cats.png" width="800" alt="Orange Tabby, Grey Tabby, Black, White, Tuxedo, Siamese and Calico">

Orange Tabby, Grey Tabby, Black, White, Tuxedo, Siamese or Calico, in three sizes.

## Install

You need **macOS 14 or later**, on Apple silicon or Intel.

1. Download **MenuBarCat.zip** from the [latest release](https://github.com/thisis-manan/MenuBarCat/releases/latest) and unzip it.
2. Drag **MenuBarCat** into your **Applications** folder and open it.
3. macOS will block it the first time, because the app isn't notarized by Apple. Open **System Settings → Privacy & Security**, scroll down and click **Open Anyway**.

## Controls

| Do this | To |
|---|---|
| Click the cat | Pet it |
| Click the bed | Open the menu |
| Right-click the cat | Open the same menu |
| Drag the bed | Move it along the menu bar |

| In the menu | What it does |
|---|---|
| **Go to Bed / Wake Up** | Sends the cat for a long nap, or ends one |
| **Hide Cat** | Leaves just the bed, for when you're sharing your screen |
| **Cat Color** and **Size** | Changes how it looks |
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

## License

[MIT](LICENSE)
