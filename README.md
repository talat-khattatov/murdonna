# Murdonna

A tiny pixel-art companion for macOS. Choose **Jude** in his number 10 kit, **Murdonna** the Siamese cat, or **Britney** with her yellow python.

## Install

For Apple silicon and Intel Macs running macOS 14 or later.

1. [Download Murdonna.dmg](https://github.com/talat-khattatov/murdonna/releases/latest/download/Murdonna.dmg) and open it. If Murdonna is running, quit it from the menu bar first.
2. Drag **Murdonna** onto the **Applications** folder and eject the disk image.
3. Open **Murdonna** from Applications. Look for a little face in the menu bar.

The app is ad hoc signed and has yet to be notarized by Apple. If macOS blocks the first launch, follow [Apple’s instructions for opening an app from a trusted source](https://support.apple.com/en-us/102445).

### Install from Terminal

```sh
curl -fsSL https://raw.githubusercontent.com/talat-khattatov/murdonna/main/install.sh | /bin/bash
```

The installer verifies the release checksum and app signature, installs Murdonna in Applications, and launches it. It uses `~/Applications` when the shared folder requires administrator permission. Quit Murdonna before upgrading.

## Use

- Click the face in the menu bar and choose **Character** to switch companions. The app remembers your choice.
- Your companion starts near the bottom-right corner. Drag them anywhere on the desktop, including onto another display. They wander near the spot where you drop them.
- Your companion floats above desktop windows and hides while a full-screen app occupies that display.
- **Size → Standard** follows Finder’s desktop icon size. After changing it in Finder, choose **Standard** again to refresh. Murdonna redraws at the destination display’s scale as you drag.

To uninstall, choose **Quit Murdonna** in the menu bar and move the app to the Trash.

## Build from source

With the Xcode Command Line Tools installed, run these commands from the repository root.

```sh
./build.sh
open .build/Murdonna.app
```

The build produces a universal app and `.build/Murdonna.zip`. Character definitions and size presets live in [Sprites.swift](Sources/Sprites.swift). The app reads sprite sheets and localized menu strings from [Resources](Resources).

To package the Finder installer with [dmgbuild](https://github.com/dmgbuild/dmgbuild), run `dmgbuild -s dmg.json Murdonna .build/Murdonna.dmg` after building the app.
