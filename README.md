<div align="center">

<img src="docs/icon.png" width="112" alt="Menu Bar Cat icon">

# Menu Bar Cat

**A tiny pixel cat that lives in your Mac's menu bar.**

<img src="docs/chase.gif" width="630" alt="A grey cat stalks a mouse pointer along the menu bar, pounces, and gets petted">

### [⬇ Download for Mac](https://github.com/thisis-manan/MenuBarCat/releases/latest/download/MenuBarCat.zip)

Free and open source · macOS 14 or later · Apple silicon and Intel

**macOS will block it the first time.** [Here's how to allow it](#3-allow-it-in-privacy--security)

</div>

## Meet your cat

**It hunts your cursor.** Wiggle your pointer near the menu bar and the cat looks up. If it's in the mood, it stalks and pounces. Click it to say well done.

**It has a bed.** The more it runs around, the sleepier it gets, until it trots home and curls up.

<img src="docs/demo.gif" width="630" alt="An orange cat grooms itself, trots along the menu bar, then falls asleep in its bed">

**It comes in seven coats and three sizes.**

<img src="docs/cats.png" width="800" alt="Orange Tabby, Grey Tabby, Black, White, Tuxedo, Siamese and Calico">

**It's a good guest.** No Dock icon, no special permissions, no internet connection, and about 1% CPU on an Apple silicon MacBook.

## Install

You need a Mac with **macOS 14 or later**. To check, open the Apple menu and choose **About This Mac**.

### 1. Put it in Applications

1. **[Download MenuBarCat.zip](https://github.com/thisis-manan/MenuBarCat/releases/latest/download/MenuBarCat.zip)**.
2. Open your **Downloads** folder and double-click the zip, unless your browser has already unzipped it.
3. Drag **MenuBarCat** into your **Applications** folder.

### 2. Try to open it

Double-click **MenuBarCat** in Applications. macOS will say it can't check the app and won't open it. **This is expected.** Click **Done**.

> [!IMPORTANT]
> Don't click **Move to Trash**, or you'll have to start again.

### 3. Allow it in Privacy & Security

You only need to do this once.

1. Open the Apple menu and choose **System Settings**.
2. Click **Privacy & Security** in the sidebar.
3. Scroll down to **Security**. You'll see a message that MenuBarCat was blocked.
4. Click **Open Anyway**.
5. Confirm that you want to open it. Your Mac may ask for your password or Touch ID.

> [!TIP]
> No **Open Anyway** button? It only appears after you've tried to open the app. Repeat step 2, then look again.

### 4. Say hello

No window opens, and nothing appears in the Dock. **Look up at your menu bar**: there's a small teal bed, just left of the notch if your Mac has one, and a cat somewhere nearby.

1. **Click the cat** to pet it.
2. **Click the bed** and pick your favourite under **Cat Color**.
3. **Drag the bed** wherever you like along the menu bar.
4. To see your cat every day, turn on **Launch at Login** in the same menu.

<details>
<summary><b>Why does macOS block it, and is it safe?</b></summary>

<br>

macOS blocks downloaded apps that haven't been checked by Apple, a process called notarization. It requires a paid yearly developer membership, and this is a free hobby project, so it hasn't been done. The warning doesn't mean that anything harmful was found.

You should still only allow apps you trust. All the code is here to read, the app asks for no special permissions, and it never connects to the internet. If you'd rather not run the download, you can [build it yourself](#build-it-yourself).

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

**I opened it and can't see anything.**
Look for the teal bed in the menu bar of your main display. If an app is hiding the menu bar, the cat is hidden too, so try a normal desktop.

**The cat is sitting on an icon I want to click.**
It blocks clicks on whatever is directly beneath it. Wait for it to wander off, or choose **Go to Bed**.

**The bed is covering an app's menus.**
Drag it somewhere clearer. It stays where you leave it.

**Where did my cat go?**
It may be walking behind the notch. If only the bed is there, click it and choose **Show Cat**.

**It vanished in full-screen apps and I can't reach the menu.**
**Show in Full Screen** is off. Go to a normal desktop and click the bed to turn it back on.

**How do I update it?**
Choose **Quit Menu Bar Cat**, download the latest zip and replace the app in Applications. Your cat and settings are kept. You may need to allow it in Privacy & Security again.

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
