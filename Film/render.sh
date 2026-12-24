#!/bin/bash
set -eu
cd "$(dirname "$0")/.."
tmp="$1"
mkdir -p "$tmp/sprites"
touch "$tmp/empty"
echo "{ 'version': 0, 'roots': [{ 'type': 'file', 'name': '/Library/Developer/CommandLineTools/usr/include/swift/module.modulemap', 'external-contents': '$tmp/empty' }] }" > "$tmp/overlay.yaml"
# The whole app with its entry point swapped, so the film always shows the shipped animations.
{ sed '/^let app = NSApplication.shared/,$d' main.swift; cat Film/render.swift; } > "$tmp/main.swift"
files=$(ls ./*.swift | grep -v -e /main.swift -e /Relay.swift)
swiftc -vfsoverlay "$tmp/overlay.yaml" -Xcc -ivfsoverlay -Xcc "$tmp/overlay.yaml" -module-cache-path /private/tmp/m01-modules -target arm64-apple-macosx14.0 -import-objc-header Notify.h "$tmp/main.swift" $files -o "$tmp/render"
jobs=()
cp M-01.app/Contents/Resources/akane-*.heic "$tmp/"
python3 Film/voice.py "$tmp"
for group in 0 1,2 3,4 5,6 akane; do "$tmp/render" --preview "$tmp/sprites" $group & jobs+=($!); done
for job in "${jobs[@]}"; do wait "$job"; done
