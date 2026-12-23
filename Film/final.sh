#!/bin/bash
set -eu
cd "$(dirname "$0")/.."
tmp="$1"
ffmpeg -v error -y -i "$tmp/picture.mp4" -i "$tmp/music.wav" -c:v copy -c:a aac -b:a 224k -movflags +faststart -metadata title="M-01｜你的 AI 桌面夥伴" -metadata comment="3D 角色與功能示範，行程與桌面內容為示例。" M-01-Companion-3.10.mp4
cp "$tmp/poster.jpg" M-01-Cover-3.10.jpg
