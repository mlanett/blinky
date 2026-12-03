#!/bin/sh
set -eu
cd "$(dirname "$0")"

app="$PWD/build/Blinky.app"
mkdir -p "$app/Contents/MacOS"
cp Info.plist "$app/Contents/Info.plist"
xcrun swiftc -module-cache-path "$PWD/build/ModuleCache" -O -swift-version 6 -target "$(uname -m)-apple-macosx13.0" \
    Sources/*.swift -o "$app/Contents/MacOS/Blinky"
codesign --force --sign - "$app"
printf '%s\n' "$app"
