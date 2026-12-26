#!/usr/bin/env bash
# Rebuild every audio file, then let Godot refresh its import data.
#   tools/audio/build.sh [folder holding the speech models listed in narration.py]
# Needs fluidsynth, fluid-soundfont-gm and ffmpeg (tools/setup_toolchain.sh).
# Pictures for checking (waveform, spectrum, loudness) go to build/audio/.
set -euo pipefail
cd "$(dirname "$0")/../.."
VENV=build/audio/venv
[ -x "$VENV/bin/python" ] || { mkdir -p build/audio; python3 -m venv "$VENV"; "$VENV/bin/pip" install -q -r tools/audio/requirements.txt; }
PY="$VENV/bin/python"
$PY tools/audio/compose.py
$PY tools/audio/effects.py
$PY tools/audio/ambiences.py
[ -n "${1:-}" ] && $PY tools/audio/narration.py "$1" final
$PY tools/audio/sheet.py build/audio/sfx.png
godot --headless --editor --import --path . --quit
