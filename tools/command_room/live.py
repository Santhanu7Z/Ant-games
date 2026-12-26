"""Read-only command room. Run python3 tools/command_room/live.py in the lead checkout."""
import json
import subprocess
import threading
import time
from http.server import BaseHTTPRequestHandler, ThreadingHTTPServer
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
BASE = "origin/claude/gifted-dirac-idorh5"
AREAS = ("lead", "character-artist", "environment-artist", "vehicle-engineer",
         "combat-designer", "mission-designer", "cinematic-director", "audio-composer")
REPORT = ROOT / "build" / "room"
snapshot = {"areas": {}, "synced": 0, "offline": True}


def git(*args):
    return subprocess.check_output(["git", *args], cwd=ROOT, timeout=40, text=True)


def refresh():
    global snapshot
    while True:
        try:
            git("fetch", "--quiet", "origin")
            claims = json.loads(git("show", BASE + ":docs/handoff/claims.json"))
            areas = {}
            for name in AREAS:
                branch = BASE if name == "lead" else "origin/agent/" + name
                log = []
                for line in git("log", "-6", "--format=%ct %h %s", branch).splitlines():
                    stamp, rev, title = line.split(" ", 2)
                    log.append(dict(t=int(stamp)*1000, now=title, result=rev))
                holder = claims[name]["holder"]
                areas[name] = dict(holder=holder or "Free", now=log[0]["now"], t=log[0]["t"],
                                   result=branch + " · " + log[0]["result"], log=log[::-1])
            snapshot = dict(areas=areas, synced=int(time.time()*1000), offline=False)
        except (subprocess.SubprocessError, ValueError, KeyError, IndexError):
            snapshot = dict(snapshot, offline=True)
        time.sleep(60)


def frames():
    return {p.name: p for p in REPORT.glob("*.png") if p.is_file() and not p.is_symlink()}


def state():
    data = snapshot
    areas = {k: dict(v) for k, v in data["areas"].items()}
    for role in ("visual-judge", "qa-reviewer"):
        areas[role] = dict(holder="Review", now="No live report")
    for role, item in areas.items():
        report = REPORT / (role + ".txt")
        if report.is_file() and time.time() - report.stat().st_mtime < 900:
            item["now"] = report.read_text()[:200]
            item["status"] = "working"
            item["t"] = int(report.stat().st_mtime*1000)
        for filename, path in sorted(frames().items(), key=lambda pair: pair[1].stat().st_mtime):
            if filename.startswith(role + "-"):
                t = int(path.stat().st_mtime*1000)
                item["img"] = "/_blob/" + str(t) + "/" + filename
                item["log"] = item.get("log", []) + [dict(t=t, now=path.stem[len(role)+1:], img=item["img"])]
    return json.dumps(dict(data, areas=areas)).encode()


class Room(BaseHTTPRequestHandler):
    def do_GET(self):
        if self.path == "/":
            body = Path(__file__).with_name("index.html").read_bytes().replace(b"<html ", b'<html data-live="1" ')
            mime = "text/html"
        elif self.path == "/state":
            body, mime = state(), "application/json"
        elif self.path.startswith("/_blob/") and (p := frames().get(self.path.split("/")[-1])):
            body, mime = p.read_bytes(), "image/png"
        else:
            return self.send_error(404)
        self.send_response(200)
        self.send_header("Content-Type", mime)
        self.send_header("Content-Length", str(len(body)))
        self.send_header("Cache-Control", "no-store")
        self.end_headers()
        self.wfile.write(body)


if __name__ == "__main__":
    threading.Thread(target=refresh, daemon=True).start()
    ThreadingHTTPServer(("0.0.0.0", 3000), Room).serve_forever()
