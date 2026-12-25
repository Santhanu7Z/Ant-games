#!/usr/bin/env bash
# Render stills from the real engine. See tests/shoot.gd for the options.
#   tools/shoot.sh out=build/a.png cam=0,2,5 look=0,1,0 [node=res://src/x.gd] [skip=1]
cd "$(dirname "$0")/.."
exec xvfb-run -a -s '-screen 0 1280x720x24' godot --audio-driver Dummy --path . --script tests/shoot.gd -- --ant-game-test "$@"
