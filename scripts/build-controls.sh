#!/bin/sh
# Builds the Control Center extension and embeds it in the app given as $1.
set -eu
app=$(cd "$(dirname "$1")" && pwd)/$(basename "$1")
cd "$(dirname "$0")/../Controls"
command -v xcodegen >/dev/null || brew install xcodegen
xcodegen generate
xcodebuild -project Controls.xcodeproj -target Ath10kControls -configuration Release \
  ARCHS=x86_64 ONLY_ACTIVE_ARCH=NO CODE_SIGNING_ALLOWED=NO SYMROOT="$PWD/build" build
mkdir -p "$app/Contents/PlugIns"
rm -rf "$app/Contents/PlugIns/Ath10kControls.appex"
ditto build/Release/Ath10kControls.appex "$app/Contents/PlugIns/Ath10kControls.appex"
codesign --force --sign - --entitlements Controls.entitlements "$app/Contents/PlugIns/Ath10kControls.appex"
