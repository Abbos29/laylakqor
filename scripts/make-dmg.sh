#!/bin/zsh
# Builds the app and packs it into dist/Laylakqor.dmg.
set -euo pipefail
cd "$(dirname "$0")/.."

./build.sh
folder=$(mktemp -d)
trap 'rm -rf "$folder"' EXIT
ditto build/Laylakqor.app "$folder/Laylakqor.app"
ln -s /Applications "$folder/Applications"
mkdir -p dist
hdiutil create -quiet -ov -fs HFS+ -format UDZO -volname Laylakqor -srcfolder "$folder" dist/Laylakqor.dmg
(cd dist && shasum -a 256 Laylakqor.dmg)
