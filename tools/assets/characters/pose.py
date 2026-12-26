"""Pose solver: readable pose parameters in, local bone rotations out.

Hand and foot goals are solved with two-bone IK so gestures and gaits transfer between body shapes.
Angles are degrees. Euler order is yaw, pitch, roll; +pitch looks up, +yaw turns to the ant's left.
Arm goals are measured from the shoulder in units of arm length, for the right side; the left is mirrored.
"""
import numpy as np
from sculpt import rot, vec

MIRROR = np.diag([-1.0, 1.0, 1.0])

NEUTRAL = dict(
    hips=(0, 0, 0), hips_r=(0, 0, 0), chest=(0, 0, 0), neck=(0, 0, 0), head=(0, 0, 0),
    # position, finger direction, palm direction, elbow pole
    arm_r=(0.30, -0.80, -0.20), arm_r_f=(-0.05, -1, -0.30), arm_r_n=(-1, 0, 0.1), arm_r_p=(0.6, -0.2, 0.9), arm_r_c=1.0,
    arm_l=(0.30, -0.80, -0.20), arm_l_f=(-0.05, -1, -0.30), arm_l_n=(-1, 0, 0.1), arm_l_p=(0.6, -0.2, 0.9), arm_l_c=1.0,
    low_r=(0.24, -0.50, -0.02), low_r_f=(-0.8, -0.5, -0.45), low_r_n=(-0.5, -0.8, 0.2), low_r_p=(1, 0.25, 0.35),
    low_l=(0.24, -0.50, -0.02), low_l_f=(-0.8, -0.5, -0.45), low_l_n=(-0.5, -0.8, 0.2), low_l_p=(1, 0.25, 0.35),
    grip_r=0.35, grip_l=0.35,
    # both: 1 puts the left hand on the shaft held in the right, both_at along it, fingers towards both_f
    both=0.0, both_at=-0.18, both_f=(0, -1, 0),
    # foot: x, y, z offsets from the standing point; pitch, yaw
    foot_r=(0.04, 0, 0), foot_r_a=(0, -14), foot_l=(0.04, 0, 0), foot_l_a=(0, -14), feet_c=0.0, knee=(0.18, 0, -1),
    ant_r=(0, 0), ant_l=(0, 0), jaw=0.0)


def euler(e):
    p, y, r = np.radians(np.asarray(e, float))
    return rot((0, 1, 0), y) @ rot((1, 0, 0), p) @ rot((0, 0, 1), r)


def quat(m):
    w = np.sqrt(max(0, 1 + m[0, 0] + m[1, 1] + m[2, 2])) / 2
    x = np.sqrt(max(0, 1 + m[0, 0] - m[1, 1] - m[2, 2])) / 2
    y = np.sqrt(max(0, 1 - m[0, 0] + m[1, 1] - m[2, 2])) / 2
    z = np.sqrt(max(0, 1 - m[0, 0] - m[1, 1] + m[2, 2])) / 2
    q = np.array([np.copysign(x, m[2, 1] - m[1, 2]), np.copysign(y, m[0, 2] - m[2, 0]), np.copysign(z, m[1, 0] - m[0, 1]), w])
    return q / np.linalg.norm(q)


def unit(v):
    return np.asarray(v, float) / max(np.linalg.norm(v), 1e-9)


def two_bone(a, b, goal, pole, l1, l2, sign):
    """World rotations for a limb hanging down -Y whose hinge is X. sign +1 elbows, -1 knees."""
    d = goal - a
    dist = np.clip(np.linalg.norm(d), abs(l1 - l2) + 1e-3, (l1 + l2) * 0.9995)
    short = np.linalg.norm(d) - dist
    d = unit(d)
    side = unit(pole - d * (pole @ d))
    ca = (l1 * l1 + dist * dist - l2 * l2) / (2 * l1 * dist)
    u1 = d * ca + side * np.sqrt(max(0, 1 - ca * ca))
    u2 = unit(d * dist - u1 * l1)
    h = np.cross(side, d) * -1
    h = unit(np.cross(u1, u2)) * sign if np.linalg.norm(np.cross(u1, u2)) > 1e-4 else unit(h) * sign

    def basis(u):
        y = -u
        x = unit(h - y * (h @ y))
        return np.stack([x, y, np.cross(x, y)], 1)
    return basis(u1), basis(u2), short


def hand_basis(f, n):
    """Right hand: rest fingers -Y, rest palm -X."""
    y = -unit(f)
    x = -unit(np.asarray(n, float) - y * (np.asarray(n, float) @ y))
    return np.stack([x, y, np.cross(x, y)], 1)


class Solver:
    def __init__(self, body):
        self.s = body.s
        self.names = [b[0] for b in body.bones]
        self.parent = {b[0]: b[1] for b in body.bones}
        self.rest = {b[0]: b[2] for b in body.bones}
        self.overreach = 0.0

    def solve(self, pose):
        P = dict(NEUTRAL)
        P.update(pose)
        s, rest = self.s, self.rest
        W, X = {}, {}
        lk = sum(s["leg"]) / 0.597
        W["root"], X["root"] = np.eye(3), vec(0, 0, 0)
        W["hips"], X["hips"] = euler(P["hips_r"]), rest["hips"] + np.asarray(P["hips"], float) * lk

        def child(b, local):
            p = self.parent[b]
            X[b] = X[p] + W[p] @ (rest[b] - rest[p])
            W[b] = W[p] @ local
        child("chest", euler(P["chest"]))
        child("neck", euler(P["neck"]))
        child("head", euler(P["head"]))
        base_chest = rest["chest"]
        for side, M in (("_r", np.eye(3)), ("_l", MIRROR)):
            for k, name in enumerate(("ant1", "ant2", "ant3")):
                a = P["ant" + side]
                if name + side in rest:
                    child(name + side, M @ euler((a[0] * (1, 0.6, 0.5)[k], 0, -a[1] * (1, 0.4, 0.3)[k])) @ M)
            if "jaw" + side in rest:
                child("jaw" + side, M @ euler((0, -P["jaw"], 0)) @ M)
            for pre, up, lo, hd, ln in (("arm", "arm1", "arm2", "hand", s["arm"]), ("low", "low1", "low2", "lowhand", s["arm2"])):
                u, l, h = up + side, lo + side, hd + side
                X[u] = X["chest"] + W["chest"] @ (rest[u] - rest["chest"])
                carry = P.get(pre + side + "_c", 1.0)
                local = rest[u] + M @ (np.asarray(P[pre + side], float) * sum(ln))
                moved = X["chest"] + W["chest"] @ (local - base_chest)
                goal = moved * carry + local * (1 - carry)
                on_shaft = P["both"] if u == "arm1_l" else 0.0
                Wc = W["chest"] if carry > 0.5 else np.eye(3)
                free = Wc @ M @ hand_basis(P[pre + side + "_f"], P[pre + side + "_n"]) @ M
                if on_shaft > 0:
                    k = s["hand"]
                    shaft = W["hand_r"] @ vec(0, 0, -1)
                    fing = np.asarray(P["both_f"], float)
                    fing = unit(fing - shaft * (fing @ shaft))
                    held = np.stack([np.cross(fing, shaft), -fing, -shaft], 1)
                    at = X["hand_r"] + W["hand_r"] @ vec(-0.052 * k, -0.080 * k, 0) + shaft * P["both_at"]
                    goal = goal * (1 - on_shaft) + (at - held @ vec(0.052 * k, -0.080 * k, 0)) * on_shaft
                    if on_shaft > 0.5:
                        free = held
                pole = Wc @ M @ np.asarray(P[pre + side + "_p"], float)
                W[u], W[l], _ = two_bone(X[u], None, goal, pole, ln[0], ln[1], 1)
                X[l] = X[u] + W[u] @ vec(0, -ln[0], 0)
                X[h] = X[l] + W[l] @ vec(0, -ln[1], 0)
                W[h] = free
            if "fing1" + side in rest:
                g = P["grip" + side]
                child("fing1" + side, M @ rot((0, 0, 1), -np.radians(95 * g)) @ M)
                child("fing2" + side, M @ rot((0, 0, 1), -np.radians(105 * g)) @ M)
                child("thumb" + side, M @ rot((1, 0, 0), np.radians(-25 * g)) @ rot((0, 0, 1), -np.radians(75 * g)) @ M)
            u, l, h = "leg1" + side, "leg2" + side, "foot" + side
            X[u] = X["hips"] + W["hips"] @ (rest[u] - rest["hips"])
            fp, fa = np.asarray(P["foot" + side], float) * lk, P["foot" + side + "_a"]
            Rf = rot((0, 1, 0), np.radians(fa[1])) @ rot((1, 0, 0), np.radians(fa[0]))
            # Pitching the foot lifts the ankle so the toe or heel stays on the ground.
            fk, pitch = s["foot"], np.radians(fa[0])
            up_ = max(0.0, np.sin(-pitch)) * 0.115 * fk + max(0.0, np.sin(pitch)) * 0.035 * fk
            local = rest[h] + M @ (fp + vec(0, up_, 0))
            moved = X["hips"] + W["hips"] @ (local - rest["hips"])
            c = P["feet_c"]
            goal = moved * c + local * (1 - c)
            Wc = W["hips"] if c > 0.5 else np.eye(3)
            pole = Wc @ M @ np.asarray(P["knee"], float)
            W[u], W[l], short = two_bone(X[u], None, goal, pole, s["leg"][0], s["leg"][1], -1)
            self.overreach = max(self.overreach, short)
            X[l] = X[u] + W[u] @ vec(0, -s["leg"][0], 0)
            X[h] = X[l] + W[l] @ vec(0, -s["leg"][1], 0)
            W[h] = Wc @ M @ Rf @ M
        out = {}
        for b in W:
            p = self.parent[b]
            out[b] = quat(W[p].T @ W[b]) if p else quat(W[b])
        return out, X["hips"] - X["root"]


def bake(solver, fn, seconds, fps, only=None):
    n = max(2, int(round(seconds * fps)) + 1)
    times = np.linspace(0, seconds, n)
    rots, hips = {}, []
    for t in times:
        q, h = solver.solve(fn(t / seconds))
        hips.append(h)
        for b, v in q.items():
            if only and b not in only:
                continue
            track = rots.setdefault(b, [])
            track.append(-v if track and track[-1] @ v < 0 else v)
    return times, rots, {} if only else {"hips": np.array(hips)}
