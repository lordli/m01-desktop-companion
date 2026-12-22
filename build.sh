#!/bin/bash
set -eu
cd "$(dirname "$0")"
d=M-01.app/Contents
mkdir -p "$d/MacOS" "$d/Resources"
cat > "$d/Info.plist" <<'PLIST'
<?xml version="1.0" encoding="UTF-8"?>
<plist version="1.0"><dict>
<key>CFBundleIdentifier</key><string>local.desktop.m01</string>
<key>CFBundleExecutable</key><string>M-01</string>
<key>CFBundleName</key><string>M-01</string>
<key>CFBundlePackageType</key><string>APPL</string>
<key>CFBundleVersion</key><string>1</string>
<key>NSAppleEventsUsageDescription</key><string>啟用旗標郵件提醒時，只向 Mail 詢問收件匣有幾封未讀的旗標郵件。</string>
<key>NSCalendarsFullAccessUsageDescription</key><string>在桌面顯示未來十分鐘內的行程標題與剩餘時間。只讀取，不修改或上傳。</string>
<key>LSUIElement</key><true/>
<key>NSHighResolutionCapable</key><true/>
</dict></plist>
PLIST
tmp=$(mktemp -d)
touch "$tmp/empty"
echo "{ 'version': 0, 'roots': [{ 'type': 'file', 'name': '/Library/Developer/CommandLineTools/usr/include/swift/module.modulemap', 'external-contents': '$tmp/empty' }] }" > "$tmp/overlay.yaml"
swiftc -import-objc-header Notify.h -vfsoverlay "$tmp/overlay.yaml" -Xcc -ivfsoverlay -Xcc "$tmp/overlay.yaml" -module-cache-path /private/tmp/m01-modules -target arm64-apple-macosx14.0 main.swift Friends.swift Tasks.swift Life.swift Desktop.swift -o "$d/MacOS/M-01"
python3 voice.py
codesign --force --sign - M-01.app
