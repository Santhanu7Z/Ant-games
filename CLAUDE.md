# Ant Games

Godot 4.3 third-person adventure. Read `docs/ARCHITECTURE.md` (ownership and contracts) `docs/STYLE_GUIDE.md` and `docs/ART_BIBLE.md` before changing anything. Current goal: a polished vertical slice, quality before features.

## Commands
```bash
tools/setup_toolchain.sh   # once per fresh Linux machine
godot --headless --editor --import --path . --quit   # after adding assets or scripts
godot --headless --path . --script tests/run_tests.gd -- --ant-game-test
tools/shoot.sh out=build/a.png cam=0,2,6 look=0,1,0   # look at the result
/opt/anttools/venv/bin/python tools/assets/<area>/<script>.py   # rebuild models (bpy)
```
Passing means `ANT GAMES TESTS: 0 failure(s)` and no `SCRIPT ERROR` in the log.

## Rules
- Visual work is not done until you have rendered it, looked at it and compared it with the concept image.
- No visual change merges without a PASS from the `visual-judge` agent.
- Tabs in GDScript. One purpose per file; split files that pass about 400 lines.
- Commit `.import` and generated `.glb`/`.ogg` files; never `.godot/` or `build/`.
- Delegate by area to the agents in `.claude/agents/`, one git worktree each.
