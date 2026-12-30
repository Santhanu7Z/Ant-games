# Ant Games: start here

For any AI assistant working on this repository. Two take turns: **Claude** (`claude`) and **ChatGPT Astra** (`astra`). Either can be cut off mid-task by a usage limit, without warning, so GitHub must always hold enough for the other to continue.

**Integration branch: `claude/gifted-dirac-idorh5`.** Not `main`, which is an old build. The name is historical; both assistants use it.

## Taking over
```bash
git fetch origin && git checkout claude/gifted-dirac-idorh5 && git pull
python3 tools/handoff.py status                    # who holds what, and unfinished files
python3 tools/handoff.py claim <area> --as astra   # then do what it prints
```
1. Read this file, `docs/handoff/DIRECTION.md` (what the owner wants and has rejected), `docs/STORY.md` and `docs/STORY_PLAN.md`, then `docs/ARCHITECTURE.md`.
2. Claim an area before touching its files. If it is refused, the other assistant is active: pick another area. Use `--force` only when the owner says the other one has stopped.
3. Run the commands that `claim` prints, in order. The autosave holds files the last holder had not committed; they may be half done, so look before building on them.
4. Read `docs/handoff/LOG.md` for what happened lately and `docs/handoff/areas/<area>.md` **on the area's branch** for state, next steps and traps. If a note disagrees with `DIRECTION.md`, the direction wins.

**If you cannot push to these branches** (some tools only open pull requests): make one pull request per area into `agent/<area>`, never into `main`, include the updated area note, and tell the owner. If you cannot run the handoff tool, say in the pull request which areas you worked on.

## While working
- One branch per area, `agent/<area>`, in its own worktree. Ownership of files is in `docs/ARCHITECTURE.md`; role briefs are in `.claude/agents/<area>.md` and are plain text for anyone.
- Keep `python3 tools/handoff.py watch --as <you>` running in the background: it pushes your areas and saves uncommitted files every 20 minutes. Without a background process, run `save` after each step.
- Commit at every working step. Update your area note in the same commit whenever the state or the next step changes, never only at the end.
- Decisions from the owner go into `docs/handoff/DIRECTION.md` the same day.
- Before resuming work you started earlier, run `status` again. If the other assistant has taken the area, it is theirs until released. If they released it, pull their commits first.

## Finishing
- Merging into the integration branch, and editing shared documents there, needs the `lead` claim. Merge finished areas only, with tests passing and, for anything visual, a PASS from the judge (`.claude/agents/visual-judge.md`, `docs/VISUAL_CALIBRATION.md`).
- Before you stop, or when the owner says to hand over: `save`, then `release <area> --as <you> --note "what changed, what is next"` for every area you hold. The tool refuses if files are uncommitted, commits are unpushed or the area note is older than the work. Leave the project as you would want to find it.
- If you were cut off instead, nothing special is needed: the autosave and the notes in your commits are the handover.
- Never force-push, rewrite the other's commits or push to `main`. No pull request unless the owner asks.

## Commands
```bash
tools/setup_toolchain.sh   # once per fresh Linux machine: Godot 4.3, Blender (bpy), software Vulkan, FluidSynth
godot --headless --editor --import --path . --quit   # after adding assets or scripts
godot --headless --path . --script tests/run_tests.gd -- --ant-game-test
python3 tools/check_scale.py   # sizes: 1 unit = 1 real centimetre
tests/handoff_test.sh      # after changing tools/handoff.py
tools/lods/make.sh   # after changing any .glb: remakes its detail levels
python3 tools/patch_windows.py build/windows/AntGames.exe   # after every Windows export: mends a DirectX 12 crash of Godot 4.3
tools/shoot.sh out=build/a.png cam=0,2,6 look=0,1,0   # look at the result
/opt/anttools/venv/bin/python tools/assets/<area>/<script>.py   # rebuild models
```
Passing means `ANT GAMES TESTS: 0 failure(s)` and no `SCRIPT ERROR` in the log. The narration model files are linked in `tools/audio/narration.py`.

## Rules
- Work in a cloud machine, never on the owner's computer.
- This repository is public: no secrets, personal details or reference pictures in it.
- Visual work is not done until you have rendered it, looked at it and compared it with the concept image. No visual change merges without a judge PASS.
- Everything is at true size, 1 unit = 1 cm, and nothing is rescaled to fit (`docs/SCALE.md`).
- Tabs in GDScript. One purpose per file; split files that pass about 400 lines.
- Commit `.import` and generated `.glb`/`.ogg` files; never `.godot/` or `build/`.
