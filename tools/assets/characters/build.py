#!/usr/bin/env python
"""Builds the cast: python tools/assets/characters/build.py [role ...]

Writes assets/models/characters/<role>.glb and refreshes cast.json, which AntModel reads
for eyelid angles and stride lengths.
"""
import json
import os
import sys
import time

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import numpy as np
import cast
import clips as C
from glb import Glb
from pose import Solver, bake

OUT = os.path.abspath(os.path.join(os.path.dirname(__file__), "../../../assets/models/characters"))
ARM = ["arm1_r", "arm2_r", "hand_r", "fing1_r", "fing2_r", "thumb_r"]


def seat_points(solver, body, clip, k):
    """Where the driving pose puts the right fists (grip: upper, rest: middle pair), right sole and the back of the abdomen."""
    q, hips = solver.solve(clip(0.0))
    X, W = {}, {}
    for n, p, _ in body.bones:
        r = np.eye(3)
        if n in q:
            x, y, z, w = q[n]
            r = np.array([[1 - 2 * (y * y + z * z), 2 * (x * y - z * w), 2 * (x * z + y * w)], [2 * (x * y + z * w), 1 - 2 * (x * x + z * z), 2 * (y * z - x * w)],
                          [2 * (x * z - y * w), 2 * (y * z + x * w), 1 - 2 * (x * x + y * y)]])
        X[n] = np.zeros(3) if p is None else (hips if n == "hips" else X[p] + W[p] @ (solver.rest[n] - solver.rest[p]))
        W[n] = r if p is None else W[p] @ r
    s = body.s
    at = lambda n, o: [round(float(c), 3) for c in (X[n] + W[n] @ np.array(o)) * k]
    back = 0.0
    for part in body.body:
        w = sum((np.broadcast_to(np.asarray(g, float), len(part.v)) for b, g in part.weights if b == "hips"), np.zeros(len(part.v)))
        v = part.v[w > 0.9]
        if len(v):
            back = max(back, float((((v / k - solver.rest["hips"]) @ W["hips"].T) + X["hips"])[:, 2].max()))
    low = (0.88 * s["arm_r"]) ** 0.5 * s["hand"] * 0.80
    return dict(rest=at("lowhand_r", (-0.052 * low, -0.080 * low, 0)), grip=at("hand_r", (-0.052 * s["hand"], -0.080 * s["hand"], 0)), sole=at("foot_r", (0, -s["ankle"], -0.05)), behind=round(back * k, 3))


def build(role):
    t0 = time.time()
    body = cast.make(role)
    style = body.style
    s = body.s
    k = s["scale"]
    g = Glb()
    mats = {n: g.material(n) for n in ("ant", "eye", "mouth")}
    solver = Solver(body)
    tris = {}
    bones = [(n, p, x * k) for n, p, x in body.bones]
    g.skeleton(bones)
    for name, parts, mat in (("Body", body.body, "ant"), ("Hair", getattr(body, "hair", []), "ant"), ("Whiskers", getattr(body, "whiskers", []), "ant"), ("Cape", getattr(body, "cape", []), "ant"), ("Scarf", getattr(body, "scarf", []), "ant"), ("Lenses", getattr(body, "lenses", []), "ant"), ("Eyes", body.eyes, "eye"), ("Mouth", body.mouth, "mouth"), ("Prop", body.prop, "ant")):
        if not parts:
            continue
        for p in parts:
            p.v = p.v * k
        morphs = {n: (d * k, e) for n, (d, e) in body.morphs.items()} if name == "Mouth" else None
        tris[name] = g.mesh(name, parts, mats[mat], morphs)

    def lib(prop):
        c = C.Clips(style, prop)
        lk = sum(s["leg"]) / 0.597
        gc, gr = s["gaster_c"], s["gaster_r"]
        c.seat_drop = -(gc[1] - gr[1] * 0.97 - 0.0) / lk
        c.ground_lie = -(s["hip"][1] + 0.02 - max(gr[0], 0.16) * 0.96) / lk
        return c
    main = lib(True)
    fps = 20 if s["rank"] else 30
    length = {}
    for name, sec in C.LOOPS.items():
        sec = sec or main.y["idle_len"]
        length[name] = sec
        solver.overreach = 0
        t, r, h = bake(solver, getattr(main, name), sec, fps if sec < 2 else 15)
        if solver.overreach > 0.012 and name in ("idle", "walk", "run", "sprint", "celebrate"):
            print(f"  note: {role}/{name} leg overreach {solver.overreach:.3f}")
        g.clip(name + "-loop", t, r, {b: v * k for b, v in h.items()})
    for name, sec in C.SHOTS.items():
        length[name] = sec
        t, r, h = bake(solver, main.keyed(getattr(main, name)(), sec), sec, fps)
        g.clip(name, t, r, {b: v * k for b, v in h.items()})
    if style.get("hold"):
        free = lib(False)
        only = [b for b in ARM if b in solver.names]
        for name in ("idle", "walk", "run"):
            sec = length[name]
            t, r, h = bake(solver, getattr(free, name), sec, 15, only)
            g.clip("free_" + name + "-loop", t, r, h)
    g.save(os.path.join(OUT, role + ".glb"))
    leg = sum(s["leg"]) / 0.597 * k * main.y["stride"]
    info = dict(height=round(float((s["head_y"] + s["head_r"][1]) * k), 3), tris=int(sum(tris.values())), rank=s["rank"], skin=body.skin, hold=style.get("hold"),
                stride=[round(leg * x, 4) for x in (C.WALK_L, C.RUN_L, C.SPRINT_L)], tempo=main.y["tempo"], iris=round(s["eye"].get("iris_size", 0.0405), 4))
    info["seat"] = seat_points(solver, body, main.drive, k)
    if getattr(body, "light", None):
        info["light"] = dict(body.light, at=[round(float(x) * k, 4) for x in body.light["at"]])
    info["chains"] = [dict(c, tip=[round(float(x) * k, 4) for x in c["tip"]]) for c in body.chains]
    info["balls"] = [dict(bone=b, at=[round(float(x) * k, 4) for x in at], r=round(r * k, 4)) for b, at, r in body.balls]
    if not s["rank"]:
        info["eye_height"] = round(float(body.eye_c[1] - body.pos("head")[1]) * k, 4)
        info.update(eye_yaw=round(float(body.eye_yaw), 4), eye_pitch=round(float(body.eye_pitch), 4), slant=s["eye"].get("scowl", 0.0), cock=s["eye"].get("cock", 0.0), lid_travel=round(float(body.lid_up - body.lid_dn), 4), lid=s["eye"]["lid"],
                    eye=dict(r=s["eye"]["r"], up=round(float(body.lid_up), 4), dn=round(float(body.lid_dn), 4), slant=s["eye"]["slant"], side=round(float(np.arcsin(s["eye"]["a"] / s["eye"]["r"])), 4)))
    if "lower_arc" in s["eye"] and not s["rank"]:
        info["eye"]["lower_arc"] = s["eye"]["lower_arc"]
    print(f"{role}: {info['tris']} tris {tris}, {os.path.getsize(os.path.join(OUT, role + '.glb')) // 1024} KB, {time.time() - t0:.1f}s")
    return info


if __name__ == "__main__":
    os.makedirs(OUT, exist_ok=True)
    path = os.path.join(OUT, "cast.json")
    table = json.load(open(path)) if os.path.exists(path) else {}
    for role in sys.argv[1:] or list(cast.ROLES):
        table[role] = build(role)
    json.dump(table, open(path, "w"), indent=1, sort_keys=True)
