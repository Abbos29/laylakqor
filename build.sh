#!/bin/zsh
# Builds build/Laylakqor.app for Apple silicon and Intel, signed ad hoc.
set -euo pipefail
cd "$(dirname "$0")"

flags=(-c release --arch arm64 --arch x86_64)
swift build "${flags[@]}"
products="$(swift build "${flags[@]}" --show-bin-path)"

app=build/Laylakqor.app
rm -rf "$app"
mkdir -p "$app/Contents/MacOS" "$app/Contents/Resources"
cp "$products/Laylakqor" "$app/Contents/MacOS/"
# Debug symbols carry the paths of whoever built it, and serve only a debugger.
strip -S -x "$app/Contents/MacOS/Laylakqor"
cp Resources/Info.plist "$app/Contents/"
cp Resources/AppIcon.icns LICENSE "$app/Contents/Resources/"
for strings in Resources/*.lproj(N); do cp -R "$strings" "$app/Contents/Resources/"; done
if [[ -d Resources/Sprites ]]; then cp -R Resources/Sprites "$app/Contents/Resources/"; fi

codesign --force --sign - "$app"
codesign --verify --strict "$app"
echo "Built $app"
