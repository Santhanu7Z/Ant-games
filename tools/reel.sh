#!/usr/bin/env bash
# Stills of the opening plus a contact sheet. Options: see tests/reel.gd; cols=5 sets the sheet.
cd "$(dirname "$0")/.."
OUT=build/reel; COLS=5
for a in "$@"; do case $a in out=*) OUT=${a#out=};; cols=*) COLS=${a#cols=};; esac; done
rm -rf "$OUT"; mkdir -p "$OUT"
xvfb-run -a -s '-screen 0 1920x1080x24' godot --audio-driver Dummy --path . --fixed-fps 20 --script tests/reel.gd -- --ant-game-test "$@" 2>&1 | grep -vE '^(Godot|Vulkan|OpenGL|$)' | head -"${LOGLINES:-40}"
N=$(ls "$OUT"/*.jpg | wc -l)
ffmpeg -loglevel error -y -pattern_type glob -i "$OUT/*.jpg" -vf "scale=384:-2,tile=${COLS}x$(( (N + COLS - 1) / COLS )):padding=4" -frames:v 1 "$OUT/sheet.png"
echo "$OUT/sheet.png ($N)"
