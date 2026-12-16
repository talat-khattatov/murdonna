# Murdonna

A tiny pixel-art companion for macOS. Jude waves, jumps, and takes short runs around your desktop. He has absolutely no work to do.

## Install

On macOS 14 or later, paste this command into Terminal on an Apple silicon or Intel Mac.

```sh
curl -fsSL https://raw.githubusercontent.com/talat-khattatov/murdonna/main/install.sh | /bin/bash
```

The installer verifies the release checksum and app signature, installs Murdonna in `~/Applications`, and launches it. The app is ad hoc signed. It runs locally and includes Jude’s sprite sheet.

## Use

- Jude starts near the bottom-right corner. Drag him anywhere on the desktop, including onto another display. He stays near the spot where you drop him.
- He floats above desktop windows and hides while a full-screen app occupies his display.
- Click Jude’s face in the menu bar to see **Character → Jude**, **Size → Standard**, and **Quit Murdonna**.
- Standard follows Finder’s desktop icon size. After changing it in Finder, choose **Standard** again to refresh. Murdonna redraws at the destination display’s scale when you move Jude between screens.

To uninstall, quit Murdonna and move `~/Applications/Murdonna.app` to the Trash.

## Build from source

With the Xcode Command Line Tools installed, run these commands from the repository root.

```sh
./build.sh
open .build/Murdonna.app
```

The build produces a universal app and `.build/Murdonna.zip`. Character definitions and size presets live in [Sprites.swift](Sources/Sprites.swift). The app reads sprite sheets and localized menu strings from [Resources](Resources).
