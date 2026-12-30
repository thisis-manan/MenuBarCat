<div align="center">

<img src="docs/icon.png" width="112" alt="Menu Bar Cat icon">

# Menu Bar Cat

**Adopt a tiny pixel cat. It lives in your Mac's menu bar, and it has opinions.**

<img src="docs/chase.gif" width="630" alt="A grey cat stalks a mouse pointer along the menu bar, pounces, and gets petted">

### [Download your cat](https://github.com/thisis-manan/MenuBarCat/releases/latest/download/MenuBarCat.zip)

Free to a good home · macOS 14 or later · Apple silicon and Intel

[Meet the cat](#meet-the-cat) · [Choose yours](#choose-yours) · [Bring it home](#bring-it-home) · [Care guide](#care-guide) · [Cat problems](#cat-problems)

</div>

## Meet the cat

| Name | That's up to you |
|---|---|
| **Lives in** | Your menu bar, in a small bed of its own |
| **Likes** | Fish, yarn, being petted, your cursor |
| **Dislikes** | Low battery |
| **Job** | None. It's a cat |

### <img src="docs/icons/pointer.png" height="20" alt=""> It hunts

Wiggle your pointer near the menu bar. The cat may stalk it, wiggle its bottom and pounce. Or it may just stare at you. You don't get to decide.

### <img src="docs/icons/fish.png" height="16" alt=""> It eats

Put down a fish and it comes running. This is the only time it comes when called.

### <img src="docs/icons/yarn.png" height="20" alt=""> It plays

Throw the yarn and it will chase, pounce and bat it about, right up until it decides that yarn is boring.

<img src="docs/play.gif" width="630" alt="A tuxedo cat in a red bandana eats a fish, then chases and pounces on a ball of blue yarn">

### <img src="docs/icons/zed.png" height="16" alt=""> It naps

Doing nothing all day is exhausting. When it's worn out, it trots home and curls up in bed. If your battery runs low, it gets drowsy too, in solidarity.

<img src="docs/demo.gif" width="630" alt="An orange cat grooms itself, trots along the menu bar, then falls asleep in its bed">

### <img src="docs/icons/heart.png" height="18" alt=""> It secretly likes you

It remembers its name and counts every pet and every treat. The fonder it gets, the more often it wants to play. It will never admit this.

## Choose yours

**Ten cats are waiting.** Orange Tabby, Grey Tabby, Black, White and Tuxedo are in the front row. Siamese, Calico, Brown Tabby, Tortoiseshell and Russian Blue are behind them, pretending not to look at you.

<img src="docs/cats.png" width="640" alt="Ten pixel cats, one in each coat">

**Then dress it up and make its bed.** Pick a collar with a bell, a bow tie, a bandana or nothing at all, and a bed in teal, rose, navy or moss.

<img src="docs/outfits.png" width="512" alt="Four sitting cats wearing nothing, a collar, a bow tie and a bandana, above four cats asleep in teal, rose, navy and moss beds">

Changed your mind? Swap any of it from the menu, whenever you like. The cat won't mind. It wasn't listening.

## House rules

The cat has agreed to the following:

- **It minds its own business.** It never goes online and asks for no special permissions.
- **It doesn't eat much.** It uses about 1% CPU on an Apple silicon MacBook.
- **It hides when you have company.** Choose **Hide Cat** before you share your screen. It stays out of your Dock, too.

It has not agreed to stay off your menu bar icons.

## Bring it home

You need a Mac with **macOS 14 or later** (Apple menu → **About This Mac**). Then pick **one** way to install it.

### Option 1: Download

1. **[Download MenuBarCat.zip](https://github.com/thisis-manan/MenuBarCat/releases/latest/download/MenuBarCat.zip)** and double-click it to unzip.
2. Drag **MenuBarCat** into **Applications**, then double-click it.
3. macOS will say it can't check the app. **That's expected.** Click **Done**, not **Move to Trash**.
4. Open **System Settings → Privacy & Security**, scroll down to **Security** and click **Open Anyway**.
5. Confirm, with your password or Touch ID if asked. You only do this once per download.

<details>
<summary><b>Why does macOS block it, and is it safe?</b></summary>

<br>

macOS blocks downloaded apps that haven't been checked by Apple, a process called notarization. It requires a paid yearly developer membership, and this is a free hobby project, so it hasn't been done. The warning doesn't mean that anything harmful was found.

You should still only allow apps you trust. All the code is here to read. If you'd rather not run the download, use Homebrew or [build it yourself](#build-it-yourself).

</details>

### Option 2: Homebrew

This builds the cat on your own Mac, so there's no warning to click through.

```sh
brew tap thisis-manan/menubarcat https://github.com/thisis-manan/MenuBarCat
brew install thisis-manan/menubarcat/menubarcat
menubarcat
```

### Now look up

No window opens. Your cat has already moved into the **menu bar**, near a small teal bed. If your Mac has a notch, the bed is just to the left of it.

Click the cat to say hello.

## Care guide

Cats are low-maintenance. This is all you need to know:

| You | The cat |
|---|---|
| **Click the cat** | Gets petted. There are hearts |
| **Wiggle your pointer nearby** | Considers hunting it |
| **Click the bed** | Shows you the menu. Right-clicking the cat works too |
| **Drag the bed** | Has a new favourite spot |

<details>
<summary><b>The full menu</b></summary>

<br>

| In the menu | What it does |
|---|---|
| **Name Your Cat…** | Shows its name at the top of the menu, with its mood |
| **Give Treat**, **Throw Yarn** | Something to eat, or something to chase |
| **Go to Bed / Wake Up** | Sends the cat for a long nap, or ends one |
| **Hide Cat** | Leaves just the bed |
| **Cat Color**, **Accessory**, **Bed Color**, **Size** | Changes how it looks |
| **Display** | Which screen it lives on, if you have more than one |
| **Chase Cursor** | Turn it off for a calmer cat that only watches |
| **Show in Full Screen** | Whether it follows you into full-screen apps |
| **Launch at Login** | Starts the cat with your Mac |
| **Check for Updates…** | Opens the latest release in your browser |

</details>

## Cat problems

Most of these are just the cat being a cat.

<details>
<summary><b>I opened it and can't see anything</b></summary>
<br>

Look for the bed in the menu bar of your main display, or the one you picked under **Display**. If an app is hiding the menu bar, the cat is hidden too, so try a normal desktop.

</details>

<details>
<summary><b>There's no Open Anyway button</b></summary>
<br>

It only appears after you've tried to open the app. Double-click **MenuBarCat** in Applications, click **Done**, then look again.

</details>

<details>
<summary><b>The cat is sitting on something I want to click</b></summary>
<br>

Yes, it does that. It blocks clicks on whatever is directly beneath it, so wait for it to wander off, or choose **Go to Bed**. If it's the bed that's in the way, drag it somewhere clearer.

</details>

<details>
<summary><b>Where did my cat go?</b></summary>
<br>

It may be walking behind the notch, where it thinks you can't see it. It's right. If only the bed is there, click it and choose **Show Cat**.

</details>

<details>
<summary><b>It vanished in full-screen apps</b></summary>
<br>

**Show in Full Screen** is off. Go to a normal desktop and click the bed to turn it back on.

</details>

<details>
<summary><b>Can it live on my other screen?</b></summary>
<br>

Yes. Click the bed and choose a screen under **Display**. If you unplug that screen, the cat moves to your main one until it's back.

There's no **Display** menu if **Displays have separate Spaces** is off in System Settings, because then only one screen has a menu bar.

</details>

<details>
<summary><b>How do I update it?</b></summary>
<br>

**Check for Updates…** shows the latest version, and yours is listed just above it in the menu. Choose **Quit Menu Bar Cat** first. Your cat and settings are kept.

- **Download:** get the latest zip and replace the app in Applications. You may need to click **Open Anyway** again.
- **Homebrew:** run `brew update && brew upgrade menubarcat && menubarcat`.

</details>

<details>
<summary><b>How do I uninstall it?</b></summary>
<br>

Turn off **Launch at Login**, choose **Quit Menu Bar Cat**, then move the app to the Trash. If you used Homebrew, also run `brew uninstall menubarcat`. The cat will act like this was its idea.

</details>

## Build it yourself

For people who like to know how the cat works. You only need Apple's Command Line Tools (`xcode-select --install`), not the full Xcode. There are no other dependencies.

```sh
git clone https://github.com/thisis-manan/MenuBarCat.git
cd MenuBarCat
./build.sh
open build/MenuBarCat.app
```

<details>
<summary><b>Find your way around the code</b></summary>

<br>

| File | What's in it |
|---|---|
| `CatBrain.swift` | Behaviour and movement |
| `Sprites.swift` | The pixel art, written as text grids |
| `Breed.swift` | Coats, accessories and bed colours. Start here to add a cat |
| `CatLife.swift` | Battery, and what the cat remembers |
| `CatWindow.swift` | The menu bar overlay, mouse handling and menu |
| `Checks.swift` | Behaviour checks, and the images on this page |

After a change, simulate 32 hours of cat life in about a second:

```sh
build/MenuBarCat.app/Contents/MacOS/MenuBarCat --self-check
```

`./build.sh --release` builds for both Apple silicon and Intel, and makes the zip.

To release a version, update `VERSION`, commit, and push a matching tag such as `v1.1`. GitHub builds a draft release to publish. Then put the checksum from the workflow's summary into `Formula/menubarcat.rb`.

</details>

## Who should we adopt next?

[Open an issue](https://github.com/thisis-manan/MenuBarCat/issues) to suggest a cat or report a bug. For bugs, include your Mac model and macOS version. So far the cat has only been tested on an Apple silicon MacBook with a notch, so reports from other Macs are especially useful.

If yours has settled in nicely, a star helps other cats find homes.

<div align="center">

<img src="docs/icons/heart.png" height="18" alt="">

[MIT licensed](LICENSE), which the cat has not read

</div>
