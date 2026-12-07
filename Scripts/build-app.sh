#!/bin/bash
set -euo pipefail

install=false
run=false
for arg in "$@"; do
    case "$arg" in
        --install) install=true ;;
        --run) run=true ;;
        *) echo "usage: build-app.sh [--install] [--run]" >&2; exit 2 ;;
    esac
done

root="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$root"

swift build -c release --product Pomodoro
bin_dir="$(swift build -c release --show-bin-path)"

app="$root/build/Pomodoro.app"
rm -rf "$app"
mkdir -p "$app/Contents/MacOS" "$app/Contents/Resources"
cp "$bin_dir/Pomodoro" "$app/Contents/MacOS/Pomodoro"
cp Resources/Info.plist "$app/Contents/Info.plist"
cp Resources/AppIcon.icns "$app/Contents/Resources/AppIcon.icns"
codesign --force --sign - "$app"
echo "$app"

if $install; then
    rm -rf /Applications/Pomodoro.app
    cp -R "$app" /Applications/Pomodoro.app
    echo "/Applications/Pomodoro.app"
fi

if $run; then
    if $install; then
        open /Applications/Pomodoro.app
    else
        open "$app"
    fi
fi
