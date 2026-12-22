#!/bin/bash
set -eu
cd "$(dirname "$0")/.."
tmp="$1"
python3 Film/film.py "$tmp"
python3 Film/film.py "$tmp" 0 420 &
a=$!
python3 Film/film.py "$tmp" 420 780 &
b=$!
python3 Film/film.py "$tmp" 780 1200
wait "$a"; wait "$b"
printf "file 'clip0.mp4'\nfile 'clip420.mp4'\nfile 'clip780.mp4'\n" > "$tmp/list"
ffmpeg -loglevel error -y -f concat -safe 0 -i "$tmp/list" -c copy "$tmp/picture.mp4"
