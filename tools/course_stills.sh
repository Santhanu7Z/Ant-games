#!/usr/bin/env bash
# Stills of builds and finds on the race course. See tests/dev/course_stills.gd for the options.
cd "$(dirname "$0")/.."
exec xvfb-run -a -s '-screen 0 1280x720x24' godot --audio-driver Dummy --fixed-fps 60 --path . --script tests/dev/course_stills.gd -- --ant-game-test "$@"
