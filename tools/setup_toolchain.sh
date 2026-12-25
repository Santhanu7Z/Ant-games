#!/usr/bin/env bash
# Install the build toolchain on a disposable Linux machine (cloud session or CI).
# Provides: godot 4.3, headless Blender (bpy), software Vulkan and MIDI rendering.
set -euo pipefail
ROOT=/opt/anttools
mkdir -p "$ROOT"
if ! command -v godot >/dev/null; then
  curl -fsSL -o "$ROOT/godot.zip" https://github.com/godotengine/godot/releases/download/4.3-stable/Godot_v4.3-stable_linux.x86_64.zip
  unzip -oq "$ROOT/godot.zip" -d "$ROOT" && rm "$ROOT/godot.zip"
  ln -sf "$ROOT/Godot_v4.3-stable_linux.x86_64" /usr/local/bin/godot
fi
[ -x "$ROOT/venv/bin/python" ] || python3 -m venv "$ROOT/venv" --system-site-packages
"$ROOT/venv/bin/python" -c 'import bpy' 2>/dev/null || "$ROOT/venv/bin/pip" install -q bpy==5.3.1 numpy pillow
apt-get update -qq
apt-get install -y --no-install-recommends mesa-vulkan-drivers libvulkan1 xvfb xauth ffmpeg fluidsynth fluid-soundfont-gm
