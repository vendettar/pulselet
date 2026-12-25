#!/bin/bash
set -euo pipefail
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
ditto -x -k target/Pulselet-arm64.zip "$tmp"
app="$tmp/Pulselet.app"
bin="$app/Contents/MacOS/Pulselet"
test -x "$bin"
cmp app/Info.plist "$app/Contents/Info.plist"
cmp target/Pulselet.app/Contents/MacOS/Pulselet "$bin"
codesign --verify --strict "$app"
lipo -verify_arch arm64 "$bin"
otool -L "$bin" | awk 'NR>1 && $1 !~ /^\/(System|usr\/lib)\// {print "Unexpected dependency:", $1; bad=1} END {exit bad}'
