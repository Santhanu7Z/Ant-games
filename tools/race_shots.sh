#!/usr/bin/env bash
# Stills from a race. See tests/dev/race_shots.gd for the options.
cd "$(dirname "$0")/.."
exec xvfb-run -a -s '-screen 0 1280x720x24' godot --audio-driver Dummy --fixed-fps 60 --path . --script tests/dev/race_shots.gd -- --ant-game-test "$@"
