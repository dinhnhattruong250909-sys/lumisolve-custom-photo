#!/bin/bash
set -eu
cd "$(dirname "$0")"
build_dir=$(mktemp -d)
trap 'rm -rf "$build_dir"' EXIT
app="$build_dir/Payload/LumiBrowser.app"
mkdir -p "$app"
xcrun --sdk iphoneos clang -arch arm64 -miphoneos-version-min=16.5 -fobjc-arc -Os -fblocks \
  -isysroot "$(xcrun --sdk iphoneos --show-sdk-path)" -framework UIKit -framework CoreGraphics -framework PDFKit -framework Vision -framework ImageIO -framework QuartzCore -framework WebKit -framework Foundation -framework Security \
  main.m Bridge.m DocumentPages.m TabOverview.m GlassDock.m VisitHistory.m K12Account.m -o "$app/LumiBrowser"
cp Info.plist DayNightToggle.js ScrambleHeadline.js K12Autofill.js bridge.js menuhoanchib5.user.js *.css Home.html *.png "$app/"
output="$PWD/LumiSolve-Browser.ipa"
(cd "$build_dir" && zip -qr "$build_dir/app.ipa" Payload)
mv "$build_dir/app.ipa" "$output"
