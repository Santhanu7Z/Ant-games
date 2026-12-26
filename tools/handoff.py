#!/usr/bin/env python3
"""Share this repository between AI assistants without collisions.

    tools/handoff.py status                          who holds what, and what is unsaved
    tools/handoff.py claim <area> --as astra         take an area (refused if someone is active)
    tools/handoff.py claim <area> --as astra --force the owner said the other one has stopped
    tools/handoff.py release <area> --as astra --note "what changed, what is next"
                                                     hand it back (refused if the notes are out of date)
    tools/handoff.py save --as astra                 push work and snapshots of uncommitted files
    tools/handoff.py watch --as astra                run save every 20 minutes

Claims live in docs/handoff/claims.json on the integration branch. Claiming is a
normal push, so if two assistants race, GitHub accepts one and the other retries.
Nothing here ever force-pushes or touches your index or working files.
"""
import argparse, json, os, subprocess, sys, tempfile, time

BASE = os.environ.get("HANDOFF_BASE", "claude/gifted-dirac-idorh5")
CLAIMS = "docs/handoff/claims.json"
LOG = "docs/handoff/LOG.md"
AREAS = ["lead", "character-artist", "environment-artist", "vehicle-engineer", "combat-designer",
         "mission-designer", "cinematic-director", "audio-composer"]
STALE = 60 * 60
TRAILER = os.environ.get("HANDOFF_TRAILER", "")


def git(*args, cwd=None, env=None, check=True, stdin=None):
    r = subprocess.run(["git", *args], cwd=cwd, env={**os.environ, **(env or {})}, input=stdin,
                       capture_output=True, text=True)
    if check and r.returncode:
        raise RuntimeError(f"git {' '.join(args)}: {r.stderr.strip()}")
    return r.stdout.strip() if check else r


def ok(*args, cwd=None):
    return git(*args, cwd=cwd, check=False).returncode == 0


def tip(ref):
    r = git("rev-parse", "-q", "--verify", ref + "^{commit}", check=False)
    return r.stdout.strip() or None


def fetch():
    git("fetch", "-q", "--prune", "origin", "+refs/heads/*:refs/remotes/origin/*")


def message(text):
    return text + ("\n\n" + TRAILER.replace("\\n", "\n") if TRAILER else "")


def claims():
    return json.loads(git("show", f"origin/{BASE}:{CLAIMS}"))


def branch(area):
    return BASE if area == "lead" else f"agent/{area}"


def pending(area):
    """The snapshot commit if it holds work that the area's branch lacks."""
    snap, head = tip(f"origin/autosave/{area}"), tip(f"origin/{branch(area)}")
    if snap and snap != head and (not head or ok("merge-base", "--is-ancestor", head, snap)):
        return snap
    return None


def last_active(area, claim):
    times = [claim.get("since", 0)]
    for ref in (f"origin/agent/{area}", f"origin/autosave/{area}"):
        if tip(ref):
            times.append(int(git("log", "-1", "--format=%ct", ref)))
    return max(times)


def note_lag(area, ref):
    """Commits by the area since its note was last edited. Merges do not count."""
    note = f"docs/handoff/areas/{area}.md"
    last = git("log", "-1", "--format=%H", ref, "--", note, check=False).stdout.strip()
    if not last:
        return None
    out = git("rev-list", "--no-merges", "--first-parent", ref, f"^{last}", f"^origin/{BASE}")
    return len(out.split())


def commit_claims(change, text, log=None):
    """Edit claims.json straight on the remote branch, retrying if someone else pushed."""
    for _ in range(5):
        fetch()
        data = claims()
        change(data)
        parent = tip(f"origin/{BASE}")
        files = {CLAIMS: json.dumps(data, indent=2) + "\n"}
        if log:
            files[LOG] = git("show", f"{parent}:{LOG}") + f"\n- {time.strftime('%Y-%m-%d %H:%M', time.gmtime())} {log}\n"
        blobs = {f: git("hash-object", "-w", "--stdin", stdin=text_) for f, text_ in files.items()}
        with tempfile.TemporaryDirectory() as d:
            env = {"GIT_INDEX_FILE": os.path.join(d, "index")}
            git("read-tree", parent, env=env)
            for f, blob in blobs.items():
                git("update-index", "--add", "--cacheinfo", f"100644,{blob},{f}", env=env)
            tree = git("write-tree", env=env)
        new = git("commit-tree", tree, "-p", parent, "-m", message(text))
        r = git("push", "-q", "origin", f"{new}:refs/heads/{BASE}", check=False)
        if r.returncode == 0:
            return
        if "rejected" not in r.stderr:
            sys.exit(r.stderr)
        time.sleep(2)
    sys.exit("Could not record the claim after 5 tries. Run status and try again.")


def status():
    fetch()
    data, now = claims(), time.time()
    for area in AREAS:
        c = data.get(area, {})
        who, age = c.get("holder"), int((now - last_active(area, c)) / 60)
        state = f"{who}, active {age} min ago" if who else "free"
        if who and age * 60 >= STALE:
            state += " (stale: may be claimed)"
        print(f"{area:20} {state}")
        print(f"{'':20} branch {branch(area)}: {git('log', '-1', '--format=%h %s', 'origin/' + branch(area)) if tip('origin/' + branch(area)) else 'not pushed'}")
        if area != "lead" and pending(area):
            print(f"{'':20} unfinished files: git merge origin/autosave/{area}")
        if area != "lead" and tip("origin/" + branch(area)):
            lag = note_lag(area, "origin/" + branch(area))
            if lag is None or lag >= 3:
                print(f"{'':20} NOTE OUT OF DATE by {lag if lag is not None else 'all'} commits: read the git log too")
    known = {branch(a) for a in AREAS} | {f"autosave/{a}" for a in AREAS} | {"main", "HEAD"}
    refs = git("for-each-ref", "--format=%(refname:lstrip=3)", "refs/remotes/origin").split()
    extra = [r for r in refs if r not in known]
    if extra:
        print("\nOther branches, perhaps work waiting to be merged: " + ", ".join(extra))
    print("\nNext steps for an area: git show origin/agent/<area>:docs/handoff/areas/<area>.md")


def claim(area, who, force):
    def change(data):
        c = data.get(area, {})
        other = c.get("holder")
        if other and other != who and not force:
            idle = time.time() - last_active(area, c)
            if idle < STALE:
                sys.exit(f"{other} was active on {area} {int(idle / 60)} min ago. Work on something else, "
                         "or use --force only if the owner told you that they stopped.")
        data[area] = {"holder": who, "since": int(time.time())}
    commit_claims(change, f"Handoff: {who} takes {area} [skip ci]", f"**{who}** took {area}")
    print(f"{who} now holds {area}.")
    if area == "lead":
        return
    print(f"  git worktree add ../ant-{area} {branch(area)}   (or pull it, if you already have one)")
    if pending(area):
        print(f"  git -C ../ant-{area} merge origin/autosave/{area}   (the last holder's uncommitted files)")
    print(f"  git -C ../ant-{area} merge origin/{BASE}   (newest direction from the owner)")
    print(f"  then read docs/handoff/areas/{area}.md there. If it disagrees with docs/handoff/DIRECTION.md, DIRECTION wins.")


def release(area, who, note, force):
    if not note:
        sys.exit('Say what changed and what is next: --note "..."')
    if area != "lead" and not force:
        fetch()
        ref = f"origin/{branch(area)}"
        problems = []
        if pending(area):
            problems.append("files are still uncommitted (only in the autosave)")
        local = tip(f"refs/heads/{branch(area)}")
        if local and not ok("merge-base", "--is-ancestor", local, ref):
            problems.append("commits are not pushed: run save")
        if note_lag(area, ref) != 0:
            problems.append(f"docs/handoff/areas/{area}.md is older than the work: update and commit it")
        if problems:
            sys.exit(f"Not released, the next assistant would be missing something:\n  - " + "\n  - ".join(problems))
    def change(data):
        if data.get(area, {}).get("holder") != who:
            sys.exit(f"{who} does not hold {area}.")
        data[area] = {"holder": None, "since": int(time.time())}
    commit_claims(change, f"Handoff: {who} releases {area} [skip ci]", f"**{who}** released {area}: {note}")
    print(f"{area} is free.")


def snapshot(area, path):
    """Copy uncommitted files to autosave/<area> through a temporary index."""
    head = git("rev-parse", "HEAD", cwd=path)
    old = tip(f"origin/autosave/{area}")
    with tempfile.TemporaryDirectory() as d:
        env = {"GIT_INDEX_FILE": os.path.join(d, "index")}
        git("read-tree", "HEAD", cwd=path, env=env)
        for attempt in range(5):   # a build may delete a temporary file while git reads it
            r = git("add", "-A", cwd=path, env=env, check=False)
            if r.returncode == 0:
                break
            time.sleep(2)
        else:
            raise RuntimeError("could not read the files: " + r.stderr.strip()[-200:])
        tree = git("write-tree", cwd=path, env=env)
    base = old if old and ok("merge-base", "--is-ancestor", head, old) else head
    if tree == git("rev-parse", base + "^{tree}"):
        return "nothing uncommitted" if base == head else "snapshot is current"
    parents = [x for p in dict.fromkeys(filter(None, [head, old])) for x in ("-p", p)]
    new = git("commit-tree", tree, *parents, "-m", message(f"Autosave {area}: unfinished files [skip ci]"))
    git("push", "-q", "origin", f"{new}:refs/heads/autosave/{area}")
    return "uncommitted files saved"


def save(who):
    fetch()
    data, bad = claims(), False
    entries = git("worktree", "list", "--porcelain").split("\n\n")
    for e in entries:
        f = dict(l.split(" ", 1) for l in e.splitlines() if " " in l)
        name = f.get("branch", "").removeprefix("refs/heads/")
        if not name.startswith("agent/"):
            continue
        area = name.removeprefix("agent/")
        holder = data.get(area, {}).get("holder")
        if holder != who:
            print(f"{area}: skipped, held by {holder or 'nobody'}")
            continue
        try:
            r = git("push", "-q", "origin", f"refs/heads/{name}:refs/heads/{name}", check=False)
            if r.returncode:
                raise RuntimeError("branch not pushed, merge origin first: " + r.stderr.strip()[-200:])
            print(f"{area}: pushed, {snapshot(area, f['worktree'])}")
        except RuntimeError as err:
            bad = True
            print(f"{area}: PROBLEM {err}")
    return not bad


def main():
    p = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    p.add_argument("command", choices=["status", "claim", "release", "save", "watch"])
    p.add_argument("area", nargs="?", choices=AREAS)
    p.add_argument("--as", dest="who", choices=["claude", "astra", "owner"])
    p.add_argument("--force", action="store_true")
    p.add_argument("--note", help="for release: what changed and what is next")
    p.add_argument("--minutes", type=float, default=20)
    a = p.parse_args()
    if a.command != "status" and not a.who:
        p.error("say who you are with --as")
    if a.command in ("claim", "release") and not a.area:
        p.error("name an area")
    if a.command == "status":
        status()
    elif a.command == "claim":
        claim(a.area, a.who, a.force)
    elif a.command == "release":
        release(a.area, a.who, a.note, a.force)
    elif a.command == "save":
        sys.exit(0 if save(a.who) else 1)
    else:
        while True:
            print(time.strftime("%H:%M:%S"), flush=True)
            try:
                save(a.who)
            except RuntimeError as err:
                print("PROBLEM", err)
            sys.stdout.flush()
            time.sleep(a.minutes * 60)


if __name__ == "__main__":
    main()
