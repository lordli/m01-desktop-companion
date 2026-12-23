#!/bin/bash
set -eu
cd "$(dirname "$0")/.."
tmp="$1"
python3 Film/film.py "$tmp"
total=1920 step=320 jobs=()
: > "$tmp/list"
for ((n=0;n<total;n+=step)); do
    python3 Film/film.py "$tmp" "$n" $((n+step)) & jobs+=($!)
    echo "file 'clip$n.mp4'" >> "$tmp/list"
done
for job in "${jobs[@]}"; do wait "$job"; done
ffmpeg -loglevel error -y -f concat -safe 0 -i "$tmp/list" -c copy "$tmp/picture.mp4"
