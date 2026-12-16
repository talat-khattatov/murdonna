#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")"

mkdir -p .build
stage=$(mktemp -d .build/package.XXXXXX)
trap 'rm -rf "$stage"' EXIT
app="$stage/Murdonna.app"
mkdir -p "$app/Contents/MacOS"
cp Info.plist "$app/Contents/"
rsync -r --exclude '.DS_Store' Resources/ "$app/Contents/Resources/"

minimum_os=$(plutil -extract LSMinimumSystemVersion raw Info.plist)
for arch in arm64 x86_64; do
    xcrun swiftc -O -whole-module-optimization -target "$arch-apple-macos$minimum_os" \
        -module-cache-path .build/modules -module-name Murdonna \
        Sources/*.swift -o "$stage/$arch"
done
xcrun lipo -create "$stage/arm64" "$stage/x86_64" -output "$app/Contents/MacOS/Murdonna"
codesign --force --sign - "$app"
codesign --verify --strict "$app"
ditto -c -k --norsrc --keepParent "$app" "$stage/Murdonna.zip"

if [[ -d .build/Murdonna.app ]]; then
    mv .build/Murdonna.app "$stage/previous.app"
fi
mv "$app" .build/
mv "$stage/Murdonna.zip" .build/
shasum -a 256 .build/Murdonna.zip
