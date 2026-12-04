#!/bin/zsh
# Redraws Resources/AppIcon.icns.
set -euo pipefail
cd "$(dirname "$0")/.."

folder=$(mktemp -d)
trap 'rm -rf "$folder"' EXIT
swift scripts/make-icon.swift "$folder/icon.png"
set="$folder/AppIcon.iconset"
mkdir "$set"
for size in 16 32 128 256 512; do
    sips -z $size $size "$folder/icon.png" --out "$set/icon_${size}x${size}.png" >/dev/null
    sips -z $((size * 2)) $((size * 2)) "$folder/icon.png" --out "$set/icon_${size}x${size}@2x.png" >/dev/null
done
iconutil -c icns "$set" -o Resources/AppIcon.icns
