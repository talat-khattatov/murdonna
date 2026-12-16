#!/bin/bash
set -euo pipefail

install_murdonna() {
    if [[ $(uname -s) != Darwin ]] || (( $(sw_vers -productVersion | cut -d. -f1) < 14 )); then
        echo "Murdonna requires macOS 14 or later." >&2
        exit 1
    fi

    version=0.2.0
    sha256=de55ad1ee93c1effce03179dda15db2ed93cd19ed7bd237247ac850c82a49658
    url="https://github.com/talat-khattatov/murdonna/releases/download/v$version/Murdonna.zip"
    applications=/Applications
    if [[ -d "$HOME/Applications/Murdonna.app" || ! -w "$applications" ]]; then
        applications="$HOME/Applications"
    fi
    app="$applications/Murdonna.app"
    mkdir -p "$applications"
    stage=$(mktemp -d "$applications/.murdonna.XXXXXXXX")
    cleanup() {
        if [[ -d "$stage/previous.app" && ! -e "$app" ]]; then
            mv "$stage/previous.app" "$app" || return
        fi
        rm -rf "$stage"
    }
    trap cleanup EXIT
    cd "$stage"

    echo "Downloading Murdonna ${version}..."
    curl --fail --silent --show-error --location --retry 3 --proto '=https' "$url" -o Murdonna.zip
    printf '%s  Murdonna.zip\n' "$sha256" | shasum -a 256 -c -
    ditto -x -k Murdonna.zip .
    codesign --verify --strict Murdonna.app

    if [[ -e "$app" || -L "$app" ]]; then
        if [[ -L "$app" ]] || ! codesign --verify --strict -R='identifier "com.talat-khattatov.murdonna"' "$app"; then
            echo "Move the existing $app aside and run the installer again." >&2
            exit 1
        fi
        if cmp -s Murdonna.app/Contents/MacOS/Murdonna "$app/Contents/MacOS/Murdonna"; then
            open -g "$app"
            return
        fi
        if pgrep -x Murdonna >/dev/null; then
            echo "Quit Murdonna in the menu bar and run the installer again." >&2
            exit 1
        fi
        mv "$app" "$stage/previous.app"
    fi
    mv -n Murdonna.app "$applications/"
    open -g "$app"
    echo "Murdonna is in $applications. Look for Jude in the menu bar."
}

install_murdonna
