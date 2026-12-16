#!/bin/bash
set -euo pipefail

install_murdonna() {
    if [[ $(uname -s) != Darwin ]] || (( $(sw_vers -productVersion | cut -d. -f1) < 14 )); then
        echo "Murdonna requires macOS 14 or later." >&2
        exit 1
    fi

    version=0.1.0
    sha256=f7c74df08383bdb1eca7f4b530d5435de80849108990ab5dacdf683037a3f410
    url="https://github.com/talat-khattatov/murdonna/releases/download/v$version/Murdonna.zip"
    applications="$HOME/Applications"
    app="$applications/Murdonna.app"
    mkdir -p "$applications"
    stage=$(mktemp -d "$applications/.murdonna.XXXXXXXX")
    trap 'rm -rf "$stage"' EXIT
    cd "$stage"

    echo "Downloading Murdonna ${version}..."
    curl --fail --silent --show-error --location --retry 3 --proto '=https' "$url" -o Murdonna.zip
    printf '%s  Murdonna.zip\n' "$sha256" | shasum -a 256 -c -
    ditto -x -k Murdonna.zip .
    codesign --verify --strict Murdonna.app

    if [[ -e "$app" || -L "$app" ]]; then
        if ! cmp -s Murdonna.app/Contents/MacOS/Murdonna "$app/Contents/MacOS/Murdonna" ||
            ! codesign --verify --strict "$app"; then
            echo "Move the existing $app aside and run the installer again." >&2
            exit 1
        fi
    else
        mv -n Murdonna.app "$applications/"
    fi
    open -g "$app"
    echo "Murdonna is in $applications. Look for Jude in the menu bar."
}

install_murdonna
