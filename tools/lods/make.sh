#!/bin/bash
# Remakes the detail levels of every model (about two minutes). Run after a .glb changes, then
# commit tools/import/levels/. Name the changed files (make.sh edging meadow) to redo only those. Needs node; meshoptimizer comes from npm.
set -e
cd "$(dirname "$0")/../.."
work=$(pwd)/build/lods; mkdir -p "$work/dump" "$work/out"; rm -f "$work"/dump/*.bin "$work"/out/*.json
names=("${@:-*}")
fresh() { for n in "${names[@]}"; do find .godot/imported -name "$n.glb-*" -delete; done; godot --headless --editor --import --path . --quit; }
ANT_LODS_DUMP="$work/dump" fresh > "$work/dump.log" 2>&1
cp tools/lods/make.mjs tools/lods/strands.mjs "$work/"
(cd "$work" && [ -d node_modules/meshoptimizer ] || npm install --silent --prefix "$work" meshoptimizer@1.3.0)
(cd "$work" && node make.mjs dump out)
godot --headless --path . --script tools/lods/pack.gd -- "$work/out" 2>&1 | grep ERROR || true
fresh 2>&1 | grep 'levels.gd' || true
