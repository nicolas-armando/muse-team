#!/bin/bash
set -eu
cd "$(dirname "$0")"
APP="Build/Muse Team.app"
mkdir -p "$APP/Contents/"{MacOS,Resources} Build/cache
compile() {
  swiftc -enable-bare-slash-regex -target "$(uname -m)-apple-macosx14.0" -module-cache-path Build/cache "$@"
}
if [ "$#" -gt 0 ]; then
  compile "$@"
  exit
fi
compile Sources/*.swift -O -o "$APP/Contents/MacOS/MuseTeam"
cp Info.plist "$APP/Contents/"
cp Sources/SideChat.js Sources/quota.js LICENSE LICENSE-reference.txt "$APP/Contents/Resources/"
compile Icon.swift -o Build/Icon
Build/Icon
cp Build/Team.icns "$APP/Contents/Resources/Team.icns"
codesign --force --sign - "$APP"
codesign --verify --strict --deep "$APP"
