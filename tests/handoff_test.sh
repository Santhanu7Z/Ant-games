#!/usr/bin/env bash
# Checks tools/handoff.py in throwaway repositories: two assistants, one remote.
set -euo pipefail
TOOL="$(cd "$(dirname "$0")/.." && pwd)/tools/handoff.py"
D="$(mktemp -d)"; trap 'rm -rf "$D"' EXIT
export HANDOFF_BASE=base GIT_AUTHOR_NAME=t GIT_AUTHOR_EMAIL=t@t GIT_COMMITTER_NAME=t GIT_COMMITTER_EMAIL=t@t
ok() { echo "PASS: $1"; }
no() { echo "FAIL: $1"; exit 1; }
A=audio-composer
git init -q --bare "$D/hub"; git init -q -b base "$D/c"; cd "$D/c"
mkdir -p docs/handoff/areas; echo '{}' > docs/handoff/claims.json; echo log > docs/handoff/LOG.md; echo note > docs/handoff/areas/$A.md; echo one > f; git add -A; git commit -qm one
git remote add origin "$D/hub"; git push -q origin base; git branch agent/$A
git worktree add -q "$D/cw" agent/$A; git clone -q -b base "$D/hub" "$D/a"
python3 "$TOOL" claim $A --as claude >/dev/null
echo draft > "$D/cw/new"; echo two > "$D/cw/f"
python3 "$TOOL" save --as claude | grep -q 'uncommitted files saved' && ok "uncommitted files are saved" || no save
[ "$(git -C "$D/cw" status --porcelain | wc -l)" = 2 ] && ok "working files and index are untouched" || no touched
python3 "$TOOL" save --as claude | grep -q 'snapshot is current' && ok "an unchanged tree is not saved twice" || no twice
cd "$D/a"
python3 "$TOOL" claim $A --as astra >/dev/null 2>&1 && no "claimed an active area" || ok "an active area cannot be taken"
python3 "$TOOL" claim $A --as astra --force | grep -q autosave && ok "the takeover points to unfinished files" || no point
git worktree add -q "$D/aw" agent/$A 2>/dev/null; git -C "$D/aw" merge -q "origin/autosave/$A" >/dev/null
[ "$(cat "$D/aw/new")$(cat "$D/aw/f")" = drafttwo ] && ok "the next assistant has every unfinished file" || no files
echo three > "$D/aw/f"; git -C "$D/aw" commit -qam three; python3 "$TOOL" save --as astra >/dev/null
cd "$D/c"; echo stray > "$D/cw/f"
python3 "$TOOL" save --as claude | grep -q 'held by astra' && ok "the old holder cannot overwrite the new one" || no overwrite
[ "$(git show origin/agent/$A:f)" = three ] && ok "the new holder's work is on the remote" || no remote
cd "$D/a"
python3 "$TOOL" release $A --as astra --note done >/dev/null 2>&1 && no "released with an old note" || ok "an area cannot be released with an outdated note"
echo "new note" > "$D/aw/docs/handoff/areas/$A.md"; git -C "$D/aw" commit -qam note
python3 "$TOOL" release $A --as astra --note done >/dev/null 2>&1 && no "released unpushed work" || ok "an area cannot be released with unpushed work"
python3 "$TOOL" save --as astra >/dev/null; python3 "$TOOL" release $A --as astra --note "finished three" >/dev/null; cd "$D/c"
git fetch -q; LOGGED="$(git show origin/base:docs/handoff/LOG.md)"; grep -q 'finished three' <<<"$LOGGED" && ok "the handover is written to the log" || no log
python3 "$TOOL" claim $A --as claude >/dev/null && ok "a released area can be claimed" || no reclaim
STATUS="$(python3 "$TOOL" status)"; grep -q 'claude, active' <<<"$STATUS" && ok "status shows the holder" || no status
python3 "$TOOL" claim lead --as claude >/dev/null & (cd "$D/a"; python3 "$TOOL" claim combat-designer --as astra >/dev/null) & wait
git fetch -q; [ "$(git show origin/base:docs/handoff/claims.json | grep -c 'claude\|astra')" = 3 ] && ok "simultaneous claims both survive" || no race
