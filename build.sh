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
<key>CFBundleShortVersionString</key><string>4.1</string>
<key>CFBundleVersion</key><string>17</string>
<key>NSAppleEventsUsageDescription</key><string>啟用旗標郵件提醒時，只向 Mail 詢問收件匣有幾封未讀的旗標郵件。</string>
<key>NSCalendarsFullAccessUsageDescription</key><string>顯示今日行程和即將開始的行程提醒。只讀取，不修改或上傳。</string>
<key>NSRemindersFullAccessUsageDescription</key><string>在晨間簡報列出今天到期或逾期的未完成提醒事項。只在本機讀取。</string>
<key>LSUIElement</key><true/>
<key>NSHighResolutionCapable</key><true/>
</dict></plist>
PLIST
tmp=$(mktemp -d)
touch "$tmp/empty"
echo "{ 'version': 0, 'roots': [{ 'type': 'file', 'name': '/Library/Developer/CommandLineTools/usr/include/swift/module.modulemap', 'external-contents': '$tmp/empty' }] }" > "$tmp/overlay.yaml"
compiler=(swiftc -vfsoverlay "$tmp/overlay.yaml" -Xcc -ivfsoverlay -Xcc "$tmp/overlay.yaml" -module-cache-path /private/tmp/m01-modules -target arm64-apple-macosx14.0)
"${compiler[@]}" -import-objc-header Recap.h Relay.swift Topics.swift -o "$d/MacOS/m01-event"
"${compiler[@]}" -import-objc-header Notify.h Character.swift Language.swift Growth.swift Cottage.swift LocalAI.swift Claude.swift Memory.swift World.swift GitHub.swift Whimsy.swift Akane.swift Speech.swift WorkLog.swift Morning.swift Topics.swift Play.swift Companion.swift Dashboard.swift Tests.swift main.swift Friends.swift Tasks.swift Life.swift Desktop.swift -o "$d/MacOS/M-01"
for f in M-01 橘子 棉花 墨墨 阿栗 糰子 芽芽; do cp "$f.png" "$d/Resources/"; done
cp Akane/akane-*.heic "$d/Resources/"
cp Languages.txt local_ai.py akane_voice.py "$d/Resources/"
python3 voice.py
codesign --force --sign - M-01.app
