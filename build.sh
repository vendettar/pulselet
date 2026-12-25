#!/bin/bash
set -eu
export MACOSX_DEPLOYMENT_TARGET=13.0
cargo build --release --locked
app=target/Pulselet.app
mkdir -p "$app/Contents/MacOS"
cp app/Info.plist "$app/Contents/"
swiftc -swift-version 6 -warnings-as-errors -target arm64-apple-macos13.0 -O -whole-module-optimization -parse-as-library -import-objc-header include/Pulse.h app/*.swift app/*/*.swift target/release/libpulselet.a -framework IOKit -framework SystemConfiguration -framework CoreFoundation -framework Security -o "$app/Contents/MacOS/Pulselet"
codesign --force --sign - "$app"
codesign --verify --strict "$app"
ditto -c -k --keepParent "$app" target/Pulselet-arm64.zip
