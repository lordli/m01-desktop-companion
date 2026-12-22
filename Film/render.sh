#!/bin/bash
set -eu
cd "$(dirname "$0")/.."
tmp="$1"
mkdir -p "$tmp/sprites"
touch "$tmp/empty"
echo "{ 'version': 0, 'roots': [{ 'type': 'file', 'name': '/Library/Developer/CommandLineTools/usr/include/swift/module.modulemap', 'external-contents': '$tmp/empty' }] }" > "$tmp/overlay.yaml"
{
sed '/weak var owner/d;/override func acceptsFirstMouse/,$d' main.swift
echo '}'
sed -n '/^enum Phase/,/^}/p' Tasks.swift
sed -n '/^final class Props/,/^}/p' Desktop.swift
cat Film/render.swift
} > "$tmp/main.swift"
swiftc -vfsoverlay "$tmp/overlay.yaml" -Xcc -ivfsoverlay -Xcc "$tmp/overlay.yaml" -module-cache-path /private/tmp/m01-modules -target arm64-apple-macosx14.0 "$tmp/main.swift" Friends.swift -o "$tmp/render"
