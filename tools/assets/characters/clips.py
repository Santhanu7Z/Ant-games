"""Every animation, written once and coloured by each character's style."""
import numpy as np
from pose import NEUTRAL
from sculpt import rot, vec

TAU = 2 * np.pi

STYLE = dict(stoop=0, lean=6, bob=1.0, sway=1.0, swing=1.0, tempo=1.0, width=0.03, toe=14, stride=1.0, energy=1.0,
             head=0, chin=0, hold=None, low="hips", left="relaxed", idle_len=3.4, twitch=0.0, lift=1.0, stand={})

# How a character carries its right hand when it holds something.
HOLD = {
    "staff": dict(arm_r=(0.66, 0.16, -0.28), arm_r_f=(-0.62, 0.05, -0.78), arm_r_n=(-0.78, 0, 0.62), arm_r_p=(0.7, -1, 0.25), arm_r_c=0.0, grip_r=0.92),
    "tool": dict(arm_r=(0.34, -0.38, -0.60), arm_r_f=(-0.25, -0.15, -1), arm_r_n=(-1, 0.0, 0.25), arm_r_p=(0.5, -1, 0.4), arm_r_c=1.0, grip_r=0.92),
}
LEFT = {
    "relaxed": {},
    "hip": dict(arm_l=(0.36, -0.62, 0.02), arm_l_f=(-0.7, -0.7, -0.3), arm_l_n=(-0.7, -0.6, 0.2), arm_l_p=(1, 0.1, 0.4), grip_l=0.6),
    "chin": dict(arm_l=(-0.18, 0.10, -0.62), arm_l_f=(-0.4, 0.9, -0.1), arm_l_n=(0.1, 0.1, 1), arm_l_p=(0.5, -1, -0.1), grip_l=0.65),
    "behind": dict(arm_l=(-0.05, -0.68, 0.42), arm_l_f=(-0.9, -0.4, 0.1), arm_l_n=(0.1, 0, 1), arm_l_p=(1, 0, 0.6), grip_l=0.4),
    "fist": dict(arm_l=(0.52, -0.66, -0.16), arm_l_f=(-0.1, -1, -0.2), arm_l_n=(-0.4, 0, 1), arm_l_p=(1, 0, 0.5), grip_l=0.95),
}
LOW = {
    "hips": {},
    "crossed": {("low" + s + k): v for s in ("_r", "_l") for k, v in (("", (-0.30, -0.05, -0.62)), ("_f", (-1, 0.12, -0.15)), ("_n", (0.1, 0.1, 1)), ("_p", (1, -0.8, 0)))},
    "folded": {("low" + s + k): v for s in ("_r", "_l") for k, v in (("", (-0.12, -0.32, -0.62)), ("_f", (-1, -0.1, -0.3)), ("_n", (0.1, 0.2, 1)), ("_p", (1, -0.7, 0.1)))},
    "behind": {("low" + s + k): v for s in ("_r", "_l") for k, v in (("", (0.06, -0.62, 0.46)), ("_f", (-0.9, -0.4, 0.1)), ("_n", (0.1, 0, 1)), ("_p", (1, 0, 0.6)))},
    "loose": {("low" + s + k): v for s in ("_r", "_l") for k, v in (("", (0.48, -0.60, -0.22)), ("_f", (0.1, -1, -0.3)), ("_n", (-1, 0, 0.1)), ("_p", (1, 0, 0.6)))},
}


def ease(t):
    t = np.clip(t, 0, 1)
    return t * t * (3 - 2 * t)


def add(pose, key, delta):
    pose[key] = tuple(np.asarray(pose.get(key, NEUTRAL[key]), float) + np.asarray(delta, float))


LAG = {"head": 0.035, "neck": 0.02, "low": 0.045, "ant": 0.08, "grip": 0.0}


def lag(key):
    return next((v for k, v in LAG.items() if key.startswith(k)), 0.0)


# Extra hip height through each roll (forward -1, back +1), at even steps of u:
# just what keeps Pip's joints above the floor, measured on his baked clips.
ROLL_LIFT = {
    -1: [0, 0, .01, .04, .09, .18, .31, .29, .25, .14, .04, .03, .01, 0, 0, 0, 0, 0, 0, 0, 0],
    1: [0, 0, 0, 0, 0, .01, .04, .03, .11, .23, .27, .32, .21, .07, .02, 0, 0, 0, 0, 0, 0],
}

class Clips:
    def __init__(self, style, prop=True):
        self.y = dict(STYLE, **style)
        self.prop = prop

    def base(self, prop=None, stand=True):
        y = self.y
        p = dict(NEUTRAL)
        p.update(LEFT[y["left"]])
        p.update(LOW[y["low"]])
        if y["hold"] and (self.prop if prop is None else prop):
            p.update(HOLD[y["hold"]])
            if "match_grip" in y:
                p["grip_r"] = y["match_grip"]
            if y.get("salute"):
                # Leave room inside the fist for the bound nail shaft.
                p["grip_r"] = 0.46
            if "tool_reach" in y:
                p.update(arm_r=(y["tool_reach"], -0.22, -0.37), arm_r_f=(0.18, -0.22, -1), arm_r_n=(-1, 0, -0.18))
        elif y["left"] != "relaxed":
            for k in list(LEFT[y["left"]]):
                p[k.replace("_l", "_r")] = LEFT[y["left"]][k]
        st = y["stoop"]
        p["hips"] = (0, -0.022 - 0.0009 * st, -0.0010 * st)
        p["hips_r"] = (-0.30 * st, 0, 0)
        p["chest"] = (-0.70 * st, 0, 0)
        p["neck"] = (0.40 * st + y["head"], 0, 0)
        p["head"] = (0.45 * st + y["chin"], 0, 0)
        w = y["width"]
        for s in ("_r", "_l"):
            p["foot" + s] = (w, 0, 0.0)
            p["foot" + s + "_a"] = (0, -y["toe"])
        if stand:
            # The lead's own resting stance.
            for k, v in y["stand"].items():
                if k.startswith("+"):
                    add(p, k[1:], v)
                else:
                    p[k] = v
        return p

    # -- loops -----------------------------------------------------------
    def _glaive(self, p, phase):
        # Hold the thorn beyond the right shoulder, with the off hand lower
        # on the shaft and his fingers clear of the face.
        p.update(self.shaft((0.137, -0.042 + 0.043*phase, -0.225),
                            (0.88, 0.44 + 0.09*phase, -0.14), (-0.44, 0.57, -0.78), at=-0.39))
        p["both_f"] = (0.33, -0.45, -0.91)
        p["grip_l"] = p["grip_r"] = 0.98

    def _weave(self, p, phase):
        # Alternate tension in the upper hands while the lower pair hold the map.
        for side, sign in (("_r", 1), ("_l", -1)):
            pull = sign * np.sin(phase)
            p["arm"+side] = (0.28 + 0.075*pull, -0.14 + 0.095*pull, -0.61)
            p["arm"+side+"_f"] = (-0.43, 0.67, -0.54)
            p["arm"+side+"_n"] = (-0.4, 0.25, 0.82)
            p["arm"+side+"_p"] = (1, -0.7, 0.2)
            p["grip"+side] = 0.22 + 0.12*pull
            p["low"+side] = (0.22 - 0.055*pull, -0.39 + 0.06*sign, -0.60)
            p["low"+side+"_f"] = (-0.68, 0.23, -0.55)
            p["low"+side+"_n"] = (-0.1, 0.50, 0.82)
            p["low"+side+"_p"] = (1, -0.7, 0.1)

    def idle(self, u):
        y, p = self.y, self.base()
        b = np.sin(u * TAU)
        slow = np.sin(u * TAU + 0.9)
        e = y["energy"]
        add(p, "hips", (0.010 * y["sway"], 0.0045 * b - 0.003, 0))
        add(p, "hips_r", (0.6 * b, 0, -1.8 * y["sway"]))
        add(p, "chest", (1.3 * b, 1.5 * slow * e, 2.0 * y["sway"]))
        add(p, "head", (-0.9 * b, 2.4 * slow * e, 1.4 * np.sin(u * TAU + 2) * e - 1.0))
        if not y["stand"]:
            p["foot_l"] = tuple(np.asarray(p["foot_l"]) + (0.018, 0, -0.012))
            p["foot_l_a"] = (0, -y["toe"] * 1.4)
        for s, k in (("_l", 1), ("_r", 0 if p.get("arm_r_c", 1) < 0.5 else 1)):
            add(p, "arm" + s, (0.02 * b * k, 0.012 * b * k, 0.012 * slow * k))
        for s in ("_l", "_r"):
            add(p, "low" + s, (0.02 * b, 0.02 * b, 0))
        if self.prop and y.get("glaive"):
            self._glaive(p, b)
        if y.get("weaver"):
            self._weave(p, u * 3 * TAU)
        tw = y["twitch"]
        if tw:
            snap = np.exp(-((u - 0.30) / 0.018) ** 2) - np.exp(-((u - 0.62) / 0.02) ** 2) + 0.7 * np.exp(-((u - 0.68) / 0.02) ** 2)
            add(p, "head", (3 * tw * snap, 12 * tw * snap, 6 * tw * snap))
            p["jaw"] = 10 * tw * abs(snap)
        p["ant_r"] = (4 * np.sin(u * TAU * 2) + tw * 10 * np.sin(u * TAU * 5), 3 * slow)
        p["ant_l"] = (4 * np.sin(u * TAU * 2 + 1.3) + tw * 10 * np.sin(u * TAU * 5 + 2), 3 * b)
        if y.get("salute"):
            # Onyx acknowledges the crowd with a slow fist to the chest and a nod.
            lift = ease((u - 0.15) / 0.14) * ease((0.50 - u) / 0.12)
            nod = lift * np.sin((u - 0.23) * TAU * 3)
            add(p, "arm_l", (-0.18 * lift, 0.52 * lift, -0.24 * lift))
            add(p, "arm_l_f", (-0.60 * lift, 0.72 * lift, 0))
            add(p, "head", (11 * nod, 15 * lift, -4 * lift))
            add(p, "chest", (4 * nod, 7 * lift, 0))
            add(p, "ant_l", (12 * nod, -7 * lift))
        if self.prop and "tool_reach" in y:
            # Inspect the drill, roll it in the grip, then flick the antennae.
            lift = ease((u-0.32)/0.16) * ease((0.91-u)/0.15)
            roll = lift * np.sin((u-0.48)*TAU*2.5)
            listen = ease((u-0.56)/0.09) * ease((0.81-u)/0.11)
            add(p, "arm_r", (-0.31*lift, 0.47*lift, -0.31*lift))
            add(p, "arm_r_f", (-0.22*lift, 0.34*roll, 0))
            add(p, "arm_r_n", (0, 0.34*lift, 0.26*roll))
            add(p, "low_r", (-0.12*lift, 0.46*lift, -0.15*lift))
            add(p, "chest", (-4*lift, -9*lift, 4*lift))
            add(p, "head", (-13*lift+6*listen, -18*lift, -11*lift+7*roll))
            add(p, "ant_r", (-22*lift+34*listen, 13*roll))
            add(p, "ant_l", (-10*lift+27*listen, -8*roll))
        return p

    def _gait(self, u, L, duty, bob, lift, lean, swing, run):
        y, p = self.y, self.base(stand=False)
        driving = run and y.get("drive_knee", False)
        if driving:
            lean += 21 * run if run < 1 else 11
            lift *= 1.32
            swing *= 1.18
        L *= y["stride"]
        for s, off in (("_r", 0.0), ("_l", 0.5)):
            k = (u + off) % 1.0
            half = L * duty / 2
            if k < duty:
                z = -half + L * k
                h = 0.0
                a = 20 * ease(1 - k / (duty * 0.22)) - (30 + 14 * run) * ease((k / duty - 0.62) / 0.38)
            else:
                v = (k - duty) / (1 - duty)
                m = L * (1 - duty)
                # Hermite back to the front, matching ground speed at both ends.
                h0, h1 = 2 * v ** 3 - 3 * v ** 2 + 1, -2 * v ** 3 + 3 * v ** 2
                z = h0 * half - h1 * half + (v ** 3 - 2 * v ** 2 + v) * m * 0.9 + (v ** 3 - v ** 2) * m * 0.9
                h = lift * np.sin(np.pi * v ** (0.85 if run else 1.0)) ** 1.25
                a = -(30 + 14 * run) * (1 - ease(v / 0.65)) + 20 * ease((v - 0.45) / 0.55)
            p["foot" + s] = (y["width"] * (0.0 if not run else -0.5) - 0.022, h, z)
            p["foot" + s + "_a"] = (a, -y["toe"] * (0.4 if not run else 0.15))
        c, s1 = np.cos(u * TAU), np.sin(u * TAU)
        ph = np.cos((u - duty / 2) * 2 * TAU)  # +1 at each mid-stance
        add(p, "hips", (0.012 * y["sway"] * np.sin((u + 0.0) * TAU) * (1 - 0.5 * run), bob * (-ph if run else ph) * y["bob"] - (0.035 + 0.062 * run), -0.02 * run))
        add(p, "hips_r", (-lean * 0.45, 8 * c, 4.5 * y["sway"] * s1 * (1 - 0.4 * run)))
        add(p, "chest", (-lean * 0.55 + 2 * ph, -15 * c * swing, -5.0 * y["sway"] * s1 * (1 - 0.4 * run)))
        add(p, "neck", (lean * 0.45, 4 * c * swing, 0))
        add(p, "head", (lean * 0.45 - 2.5 * np.cos((u - duty / 2) * 2 * TAU - 0.8), 3.5 * c * swing, 2 * s1 * y["sway"]))
        sw = swing * y["swing"]
        held = self.prop and y["hold"]
        for s, k in (("_r", -1), ("_l", 1)):
            a = k * c * -1  # arm opposes the leg on its side
            if s == "_r" and held:
                if y["hold"] == "staff":
                    # Staff clears the ground and rocks with the step.
                    p.update(arm_r=(0.92, 0.10 + 0.03 * ph, 0.02 - 0.12 * a * sw), arm_r_c=0.75, arm_r_f=(-0.55, 0.06 + 0.10 * a * sw, -0.80), arm_r_n=(-0.80, -0.02, 0.55))
                    if driving:
                        # Extend the staff arm beyond the cheek and lead with the fork.
                        # Hold its pitch in the runner's frame through chest rotation.
                        p.update(arm_r=(0.59, -0.12 + 0.08 * ph, -0.78 + 0.05 * a),
                                 arm_r_c=0.48, arm_r_f=(-0.84, -0.50, 0.12),
                                 arm_r_n=(-0.36, 0.73, 0.58))
                    elif run:
                        # At speed the staff is levelled so its foot clears the ground.
                        for key in ("arm_r_f", "arm_r_n"):
                            p[key] = tuple(rot((1, 0, 0), -0.62 * run) @ np.asarray(p[key]))
                else:
                    add(p, "arm_r", (0, 0.10 * a * sw, 0.22 * a * sw))
                continue
            f = -a * sw
            if y.get("cape") and s == "_l":
                f = 0.42 + 0.45 * f  # keeps the elbow in front of the cape instead of through it
            bend = 0.18 + 0.30 * run
            p["arm" + s] = (0.30, -0.78 + bend * (0.75 + 0.5 * f), -0.16 - 0.10 * run - 0.52 * f)
            p["arm" + s + "_f"] = (-0.12, -0.9 + 0.9 * run * (0.6 + 0.4 * f), -0.35 - 0.6 * run)
            p["arm" + s + "_n"] = (-1, 0, 0.1)
            p["arm" + s + "_p"] = (0.55, -0.35, 1.0)
            if y.get("cape") and s == "_l":
                p["arm_l"] = (0.16, -0.62 + 0.14 * run + 0.05 * f, -0.52 - 0.10 * run - 0.12 * f)
                p["arm_l_p"] = (0.25, -1.0, -0.15)
            if driving and s == "_l":
                p["arm_l"] = (0.77, -0.12 + 0.16 * f, -0.23 - 0.15 * f)
                p["arm_l_p"] = (0.82, -0.55, 0.20)
            p["grip" + s] = 0.45 + 0.4 * run
        for s, k in (("_r", 1), ("_l", -1)):
            f = k * c * sw
            if run:
                p["low" + s] = (0.40, -0.30 + 0.10 * f, -0.42 - 0.38 * f)
                if driving:
                    # Stagger the lower fists below the upper elbows.
                    p["low" + s] = (0.42, -0.49 + 0.10 * f, -0.50 - 0.12 * f)
                p["low" + s + "_f"], p["low" + s + "_n"], p["low" + s + "_p"] = (-0.2, 0.1, -1), (-1, 0, 0), (0.7, -0.5, 1)
                if driving and s == "_l":
                    p["low_l"] = (0.78, -0.52 + 0.10 * f, 0.34)
                    p["low_l_f"] = (0.86, -0.26, 0.36)
                    p["low_l_p"] = (0.8, -0.65, 0.35)
            else:
                p["low" + s] = (0.36, -0.62, -0.28 - 0.36 * f)
                p["low" + s + "_f"], p["low" + s + "_n"], p["low" + s + "_p"] = (-0.1, -0.7, -0.6), (-1, 0, 0), (0.8, -0.1, 0.9)
        if y.get("scout"):
            # The pack rolls over the planted foot. Carry the lower fists
            # forward like a boxer, clear of the swinging upper arms.
            add(p, "chest", (0, -8*c, -4*s1))
            add(p, "head", (0, 3*c, 2*s1))
            add(p, "hips", (0.012*s1, 0, 0))
            for side, sign in (("_r", 1), ("_l", -1)):
                p["low" + side] = (-0.05, -0.22 + 0.15*sign*c, -0.68 - 0.14*sign*c)
                p["low" + side + "_f"] = (-0.60, 0.12, -0.67)
                add(p, "arm" + side, (0.14, 0, 0))
        if y.get("glaive") and held:
            self._glaive(p, c)
            add(p, "chest", (3*ph, -15*c, -5*s1))
            add(p, "head", (0, 4*c, 2*s1))
            add(p, "hips", (0.023*s1, 0, 0))
            add(p, "low_r", (0.14, 0.08, -0.28*c))
            add(p, "low_l", (0.14, 0.08, 0.28*c))
        if y.get("thistle"):
            # Keep both lower hands folded in front of the belled petals.
            for side in ("_l", "_r"):
                key = "low" + side
                p[key] = (0.06, -0.04, -0.85)
                p[key + "_f"] = (-0.95, 0.06, -0.35)
                p[key + "_p"] = (1, 0.16, 0.05)
            p["grip_r"] = 0.73
            add(p, "low_r", (0.05, 0.11, 0))
            add(p, "low_l", (0, -0.11, 0))
            if held:
                add(p, "arm_r", (0.12, -0.04, -0.05*c))
            add(p, "hips", (0.015*s1, -0.009, 0))
            add(p, "chest", (-9, 0, -5*c))
            add(p, "head", (5, 0, 2*c))
        if "match_grip" in y and not run:
            # Keep the lower fist folded in while the upper arm swings wide.
            add(p, "hips", (0.018 * s1, 0.005 * ph, 0))
            add(p, "chest", (1.5 * ph, -8 * c, -3 * s1))
            add(p, "head", (0, 5 * c, 1.5 * s1))
            p["arm_l"] = (0.56, -0.61 + 0.10 * c, -0.18 + 0.54 * c)
            p["grip_l"] = 0.84
            p["arm_l_f"] = (-0.22, -0.56, -0.72)
            p["low_l"] = (0.26, -0.18, -0.46 - 0.08 * c)
            p["low_l_f"] = (-0.68, 0.08, -0.42)
            p["low_r"] = (0.32, -0.41, -0.39 + 0.12 * c)
            p["low_r_f"] = (-0.38, -0.16, -0.84)
        if y.get("salute") and not run:
            p["low_l"] = (0.64, -0.42, -0.19 - 0.32 * c)
            p["low_r"] = (0.44, -0.46, -0.34 + 0.34 * c)
            # Let the nail lag the shoulder as the weight settles.
            add(p, "hips", (0.019 * s1, 0.006 * ph, 0))
            add(p, "chest", (3 * ph, -9 * c, -6 * s1))
            add(p, "head", (0, 5 * c, 2 * s1))
            if held:
                add(p, "arm_r_f", (0, 0.18 * c, 0))
                add(p, "arm_r", (0, 0.05 * ph, -0.17 * c))
        if "tool_reach" in y:
            # Keep the free upper hand outside the pair of shorter arms.
            p["arm_l"] = (0.51, -0.45 + 0.17 * c, -0.20 + 0.46 * c)
            p["arm_l_f"] = (0.18, -0.73, -0.63)
            p["grip_l"] = 0.18
            p["low_r"] = (0.17, -0.55, -0.42 + 0.19 * c)
            p["low_l"] = (0.28, -0.65, -0.29 - 0.23 * c)
            if not run:
                # Load the planted foot and counter-rotate the tool shoulder.
                add(p, "hips", (0.012*s1, 0.006*ph, 0))
                add(p, "hips_r", (0, 3*c, 2*s1))
                add(p, "chest", (2*ph, -15*c, -5*s1))
                add(p, "head", (0, 8*c, 1.5*s1))
                if held:
                    p["arm_r"] = (0.88, -0.16 + 0.13*s1, -0.17 + 0.14*c)
                    p["arm_r_c"] = 0.35
                    p["low_l"] = (0.29, -0.46+0.12*ph, -0.05-0.10*c)
                    p["low_l_f"] = (-0.42, -0.79, -0.17)
                    p["low_r"] = (0.26, -0.32+0.25*c, -0.42-0.18*c)
        if y.get("weaver") and not run:
            self._weave(p, u * TAU)
        q = np.sin((u - 0.12) * 2 * TAU)
        p["ant_r"] = (9 * (1 + run) * q + 14 * run, 4 * s1)
        p["ant_l"] = (9 * (1 + run) * np.sin((u - 0.16) * 2 * TAU) + 14 * run, -4 * s1)
        return p

    def walk(self, u):
        return self._gait(u, WALK_L, 0.60, 0.014, 0.075 * self.y["lift"], self.y["lean"], 0.75, 0.0)

    def run(self, u):
        return self._gait(u, RUN_L, 0.36, 0.034, 0.17 * self.y["lift"], self.y["lean"] * 2.4, 1.0, 0.8)

    def sprint(self, u):
        return self._gait(u, SPRINT_L, 0.29, 0.042, 0.22 * self.y["lift"], self.y["lean"] * 4.2, 1.25, 1.0)

    def jump(self, u):
        p = self.base(stand=False)
        b = np.sin(u * TAU)
        p.update(foot_r=(0.0, 0.20, -0.20), foot_l=(0.0, 0.10, 0.14), foot_r_a=(-18, 0), foot_l_a=(-42, 0), hips_r=(-8, 0, 0), chest=(4, 0, 0), head=(6, 0, 0),
                 arm_l=(0.85, 0.18 + 0.04 * b, -0.1), arm_l_f=(1, 0.2, -0.2), arm_l_n=(0, -1, -0.1), arm_l_p=(0.2, -0.3, 1), grip_l=0.15,
                 ant_r=(-20 + 4 * b, 6), ant_l=(-20 - 4 * b, 6))
        for s in ("_r", "_l"):
            p["low" + s], p["low" + s + "_f"], p["low" + s + "_n"] = (0.80, -0.05 - 0.04 * b, -0.15), (1, 0.1, -0.3), (0, -1, 0)
        if self.prop and self.y["hold"] == "staff":
            p.update(arm_r=(0.62, 0.22, -0.35), arm_r_c=1.0)
        elif not self.prop or not self.y["hold"]:
            p.update({k.replace("_l", "_r"): p[k] for k in ("arm_l", "arm_l_f", "arm_l_n", "arm_l_p", "grip_l")})
        return p

    def talk(self, u):
        p, e = self.idle(u), self.y["energy"]
        a, b = np.sin(u * TAU * 2), np.sin(u * TAU * 3 + 1)
        g = 0.5 - 0.5 * np.cos(u * TAU)
        p.update(arm_l=(0.36 + 0.08 * b * e, -0.42 + 0.22 * g * e + 0.05 * a, -0.62), arm_l_f=(0.15, 0.25 + 0.35 * g + 0.2 * a, -1), arm_l_n=(-0.45, 1, 0.3), arm_l_p=(0.8, -1, 0.3), grip_l=0.12 + 0.08 * a)
        add(p, "head", (4 * a * e, 4 * np.sin(u * TAU) * e, 3 * b * e))
        add(p, "chest", (-2 - 1.5 * a * e, 3 * np.sin(u * TAU + 0.5), 0))
        p.update(low_l=(0.42, -0.40 + 0.1 * b * e, -0.50), low_l_f=(0.1, 0.1, -1), low_l_n=(-0.3, 1, 0), low_l_p=(1, -0.5, 0.2))
        return p

    def carry(self, u):
        p = self.idle(u)
        for s in ("_r", "_l"):
            if s == "_r" and self.prop and self.y["hold"]:
                continue
            p["arm" + s], p["arm" + s + "_f"], p["arm" + s + "_n"], p["arm" + s + "_p"], p["grip" + s] = (0.10, -0.40, -0.72), (-0.35, 0.1, -1), (-0.4, 1, 0.1), (1, -0.8, 0.3), 0.30
        for s in ("_r", "_l"):
            p["low" + s], p["low" + s + "_f"], p["low" + s + "_n"], p["low" + s + "_p"] = (0.16, -0.10, -0.80), (-0.5, 0.1, -1), (-0.5, 1, 0.1), (1, -0.6, 0.2)
        add(p, "chest", (6, 0, 0))
        add(p, "neck", (-4, 0, 0))
        return p

    def pull(self, u):
        """Both arms trail behind on a rope or shaft; used with cart_attached."""
        p = self.idle(u)
        for s in ("_l", "_r"):
            p["low" + s], p["low" + s + "_f"], p["low" + s + "_n"], p["low" + s + "_p"] = (0.30, -0.45, 0.72), (0.1, -0.4, 0.9), (-1, 0, 0), (1, 0.4, 0)
        p.update(arm_l=(0.35, -0.60, 0.62), arm_l_f=(0, -0.5, 0.85), arm_l_n=(-1, 0, 0), arm_l_p=(1, 0.3, 0.3), grip_l=0.9)
        add(p, "chest", (-10, 0, 0))
        add(p, "head", (8, 0, 0))
        return p

    def _seated(self, u, drive):
        """Origin is the seat surface: the abdomen rests on y = 0 with the legs out in front."""
        p = self.base(False, False)
        b = np.sin(u * TAU)
        drop = self.seat_drop
        p.update(hips=(0, drop + 0.003 * b, 0.02), hips_r=(12 if not drive else 9, 0, 0), chest=(-6 - 6 * drive + 1.2 * b, 0, 0), neck=(-2, 0, 0), head=(0.5 * b, 0, 0),
                 foot_r=(0.03, 0.055, -0.40), foot_l=(0.05, 0.055, -0.36), foot_r_a=(38, -8), foot_l_a=(34, -10), knee=(0.35, 1.0, -0.2),
                 ant_r=(6 * b + 12 * drive, 0), ant_l=(6 * np.sin(u * TAU + 1) + 12 * drive, 0))
        for s in ("_r", "_l"):
            if drive:
                # Upper pair on the tiller; middle pair grips an upright peg on each side, well in front of any cape.
                w = 0.05 * np.sin(u * TAU * 2 + (0 if s == "_r" else 2))
                p["arm" + s], p["arm" + s + "_f"], p["arm" + s + "_n"], p["arm" + s + "_p"], p["grip" + s] = (0.16, -0.34 + w, -0.76), (-0.15, 0.05, -1), (-0.5, -1, 0), (1, -0.4, 0.4), 0.85
                p["low" + s], p["low" + s + "_f"], p["low" + s + "_n"], p["low" + s + "_p"] = (0.68, -0.38, -0.58), (-0.35, -0.05, -1), (-1, 0, 0.35), (0.8, -0.8, 0.0)
            else:
                p["arm" + s], p["arm" + s + "_f"], p["arm" + s + "_n"], p["arm" + s + "_p"], p["grip" + s] = (0.30, -0.80, -0.45), (-0.3, -0.5, -0.9), (-0.2, -1, 0), (1, -0.1, 0.5), 0.25
                p["low" + s], p["low" + s + "_f"], p["low" + s + "_n"], p["low" + s + "_p"] = (0.62, -0.62, 0.42), (0.4, -0.8, 0.4), (0, -0.6, -0.8), (1, 0.2, 0.8)
        return p

    def sit(self, u):
        return self._seated(u, 0)

    def drive(self, u):
        return self._seated(u, 1)

    def mourn(self, u):
        p = self.idle(u)
        b = np.sin(u * TAU)
        sob = 0.5 * np.sin(u * TAU * 4) * (0.5 + 0.5 * np.sin(u * TAU))
        add(p, "hips", (0, -0.03, 0.01))
        add(p, "hips_r", (-5, 0, 0))
        add(p, "chest", (-15 + 1.2 * b + sob, 0, 0))
        add(p, "neck", (-14, 0, 0))
        add(p, "head", (-19 + sob, 3 * b, 3))
        for s in ("_r", "_l"):
            p["low" + s], p["low" + s + "_f"], p["low" + s + "_n"], p["low" + s + "_p"] = (-0.22, -0.55, -0.50), (-0.6, -0.8, -0.2), (0.1, 0, 1), (1, -0.5, 0.2)
        p.update(arm_l=(-0.14, -0.34, -0.42), arm_l_f=(-0.8, 0.45, -0.1), arm_l_n=(0.1, 0.1, 1), arm_l_p=(0.9, -1, 0.1), grip_l=0.3, ant_r=(-34, 10), ant_l=(-30, 10))
        return p

    def celebrate(self, u):
        p, e = self.base(), self.y["energy"]
        hop = abs(np.sin(u * TAU)) ** 0.8
        crouch = np.exp(-((((u * 2) % 1) - 0.0) / 0.12) ** 2) + np.exp(-((((u * 2) % 1) - 1.0) / 0.12) ** 2)
        side = np.sin(u * TAU)
        air = 0.15 * e * hop
        add(p, "hips", (0, air - 0.09 * crouch, 0))
        p["foot_r"] = (0.03, max(0, air - 0.03), 0.06 * side)
        p["foot_l"] = (0.03, max(0, air - 0.03), -0.06 * side)
        for s in ("_r", "_l"):
            p["foot" + s + "_a"] = (-32 * hop, -10)
            p["low" + s], p["low" + s + "_f"], p["low" + s + "_n"], p["low" + s + "_p"] = (0.60, 0.05 + 0.25 * hop, -0.40), (0.3, 0.9, -0.2), (-0.6, 0, -0.7), (1, -0.8, 0)
        add(p, "chest", (5, 8 * side, 5 * side))
        add(p, "head", (9 * hop, -6 * side, -7 * side))
        p.update(arm_l=(0.74, 0.42 + 0.24 * hop, -0.10), arm_l_f=(0.25, 1, -0.05), arm_l_n=(-0.2, 0, -1), arm_l_p=(1, -0.2, 0.2), grip_l=0.8, ant_r=(16 * hop - 8, 5), ant_l=(16 * hop - 8, -5))
        if self.prop and self.y["hold"]:
            p.update(arm_r=(0.50, 0.42 + 0.22 * hop, -0.24), arm_r_c=1.0)
        else:
            p.update({k.replace("_l", "_r"): p[k] for k in ("arm_l", "arm_l_f", "arm_l_n", "arm_l_p", "grip_l")})
        return p

    # -- one-shots -------------------------------------------------------
    def keyed(self, keys, seconds):
        """Interpolates pose overrides; heads, lower arms and antennae trail slightly behind."""
        if callable(keys):
            return keys  # already a continuous function of 0..1
        base = self.base()
        full, cur = [], dict(base)
        for t, over in keys:
            if over is None:
                cur = dict(base)
            else:
                cur = dict(cur)
                for k, v in over.items():
                    if k.startswith("+"):
                        cur[k[1:]] = tuple(np.asarray(base[k[1:]], float) + np.asarray(v, float))
                    else:
                        cur[k] = v
            full.append((t, cur))

        def f(u):
            t, out = u * seconds, {}
            for k in base:
                at = np.clip(t - (lag(k) if t < seconds - 1e-6 else 0), 0, seconds)
                i = 0
                while i < len(full) - 2 and at > full[i + 1][0]:
                    i += 1
                (t0, a), (t1, b) = full[i], full[i + 1]
                w = ease((at - t0) / (t1 - t0))
                v = np.asarray(a[k], float) * (1 - w) + np.asarray(b[k], float) * w
                out[k] = float(v) if v.ndim == 0 else tuple(v)
            return out
        return f

    def wave(self):
        up = dict(arm_l=(0.62, 0.62, -0.18), arm_l_f=(0.05, 1, -0.05), arm_l_n=(0, 0, -1), arm_l_p=(1, -0.6, 0.1), grip_l=0.02)
        L, R = dict(up, arm_l_f=(0.55, 1, 0), arm_l=(0.72, 0.58, -0.18)), dict(up, arm_l_f=(-0.45, 1, 0), arm_l=(0.50, 0.66, -0.18))
        tilt = {"+head": (3, 3, 8), "+chest": (2, 5, 4), "+hips": (0.012, 0.0, 0)}
        return [(0, {}), (0.12, {"+hips": (0, -0.02, 0), "+chest": (-3, -3, -2)}), (0.42, dict(L, **tilt)), (0.64, R), (0.86, L), (1.08, R), (1.30, L), (1.75, None)]

    def point(self):
        aim = dict(arm_l=(0.10, 0.10, -0.96), arm_l_f=(-0.08, 0.05, -1), arm_l_n=(-0.4, -1, 0), arm_l_p=(1, -0.6, 0), grip_l=0.22)
        wind = dict(arm_l=(0.30, -0.12, -0.42), arm_l_f=(-0.1, 0.3, -1), arm_l_n=(-0.4, -1, 0), arm_l_p=(1, -0.6, 0.4), grip_l=0.8)
        return [(0, {}), (0.20, dict(wind, **{"+chest": (3, -8, 0), "+hips": (0, -0.012, 0.01)})), (0.42, dict(aim, **{"+chest": (-7, 11, 0), "+hips": (0, -0.02, -0.03), "+head": (3, -7, 0)})),
                (0.52, {"arm_l": (0.10, 0.07, -0.92)}), (1.55, {"arm_l": (0.10, 0.09, -0.94)}), (2.0, None)]

    def cheer(self):
        h = bool(self.prop and self.y["hold"])
        up = dict(arm_l=(0.72, 0.66, -0.12), arm_l_f=(0.2, 1, 0), arm_l_n=(-1, 0, -0.3), arm_l_p=(1, -0.2, 0.2), grip_l=0.95)
        up.update(dict(arm_r=(0.52, 0.62, -0.20), arm_r_c=1.0) if h else {k.replace("_l", "_r"): v for k, v in up.items()})
        lows = {"low_r": (0.55, 0.40, -0.30), "low_l": (0.55, 0.40, -0.30), "low_r_f": (0, 1, 0), "low_l_f": (0, 1, 0), "low_r_n": (-1, 0, -0.2), "low_l_n": (-1, 0, -0.2), "low_r_p": (1, -0.6, 0), "low_l_p": (1, -0.6, 0)}
        down = dict(up, arm_l=(0.74, 0.34, -0.28))
        return [(0, {}), (0.18, {"+hips": (0, -0.075, 0.01), "+chest": (-10, 0, 0), "+head": (-6, 0, 0)}),
                (0.40, dict(up, **lows, **{"+hips": (0, 0.010, 0), "+chest": (7, 0, 0), "+head": (13, 0, 0), "foot_r_a": (-24, -12), "foot_l_a": (-24, -12)})),
                (0.62, dict(down, **{"+hips": (0, -0.035, 0), "foot_r_a": (0, -14), "foot_l_a": (0, -14)})), (0.82, dict(up, **{"+hips": (0, 0.0, 0)})),
                (1.02, dict(down, **{"+hips": (0, -0.03, 0)})), (1.22, dict(up, **{"+hips": (0, 0.0, 0)})), (1.70, None)]

    @staticmethod
    def shaft(hand, along, fingers, at=-0.18, weight=1.0, **more):
        """Both hands on a staff. hand: offset of the right hand from the resting shoulder, in metres of the
        model, not turned by the chest. along: direction of the staff's head."""
        S = np.asarray(along, float) / np.linalg.norm(along)
        f = np.asarray(fingers, float)
        f = f - S * (f @ S)
        f /= np.linalg.norm(f)
        return dict(arm_r=tuple(np.asarray(hand, float) / 0.372), arm_r_f=tuple(f), arm_r_n=tuple(np.cross(S, f)), arm_r_p=(1, -0.6, 0.3), arm_r_c=0.0, grip_r=0.95,
                    both=weight, both_at=at, both_f=tuple(f), grip_l=0.95, arm_l_p=(1, -0.8, 0.2), **more)

    def attack(self):
        """Overhand blow from behind the right shoulder; it lands with the staff's head low and far in front."""
        if self.y["hold"] != "staff" or not self.prop:
            return self.stab() if self.prop and self.y["hold"] == "tool" else self.swat()
        guard = {"low_r": (0.42, -0.35, -0.45), "low_l": (0.42, -0.35, -0.45), "low_r_f": (-0.2, 0.2, -1), "low_l_f": (-0.2, 0.2, -1)}
        wind = dict(self.shaft((0.20, 0.03, 0.22), (0.20, 0.82, 0.60), (-0.3, 0.6, -0.75)), **guard, **{
            "+chest": (10, -40, -8), "+hips": (0.015, -0.05, 0.075), "+hips_r": (4, -16, 0), "+head": (-6, 40, 4), "+foot_r": (0, 0, 0.12), "+foot_l": (0, 0, -0.05)})
        over = dict(self.shaft((0.17, 0.13, -0.24), (0.24, 0.90, -0.30), (-0.3, -0.1, -1)), **{
            "+chest": (-6, -6, 0), "+hips": (0, -0.05, -0.05), "+hips_r": (-4, 0, 0), "+head": (0, 8, 0), "+foot_l": (0, 0.03, -0.20)})
        hit = dict(self.shaft((0.00, -0.35, -0.52), (-0.20, -0.17, -0.96), (-0.25, -1, -0.1)), **{
            "+chest": (-22, 14, 4), "+hips": (0, -0.125, -0.13), "+hips_r": (-9, 14, 0), "+head": (20, -14, 0), "+foot_l": (0, 0, -0.27), "+foot_r": (0, 0, 0.17), "foot_r_a": (-26, -20)})
        rest = dict(self.shaft((0.00, -0.38, -0.50), (-0.24, -0.20, -0.95), (-0.25, -1, -0.1)), **{"+hips": (0, -0.115, -0.12), "+chest": (-19, 16, 4)})
        return [(0, {}), (0.12, wind), (0.155, wind), (0.19, over), (0.23, hit), (0.38, rest), (0.72, None)]

    def attack2(self):
        """A straight two-handed thrust; chains after attack."""
        if self.y["hold"] != "staff" or not self.prop:
            return self.backhand()
        wind = dict(self.shaft((0.14, -0.30, 0.10), (-0.10, 0.00, -0.99), (-0.25, -1, 0)), **{
            "+chest": (-4, -34, 0), "+hips": (0.01, -0.07, 0.07), "+hips_r": (0, -12, 0), "+head": (3, 34, 0), "+foot_r": (0, 0, 0.10)})
        hit = dict(self.shaft((-0.01, -0.26, -0.55), (-0.16, -0.06, -0.98), (-0.25, -1, 0)), **{
            "+chest": (-18, 16, 0), "+hips": (0, -0.11, -0.13), "+hips_r": (-7, 14, 0), "+head": (14, -16, 0), "+foot_l": (0, 0, -0.26), "+foot_r": (0, 0, 0.16), "foot_r_a": (-26, -20)})
        return [(0, {}), (0.13, wind), (0.20, hit), (0.36, {}), (0.70, None)]

    def stab(self):
        """One-handed downward stab with the point below the fist, timed like the staff blow so each frame reads."""
        one = lambda hand, along, fingers: self.shaft(hand, along, fingers, weight=0.0)
        guard = {"arm_l": (0.30, -0.10, -0.72), "arm_l_f": (-0.2, 0.4, -1), "arm_l_n": (0, -1, -0.3), "arm_l_p": (1, -0.8, 0), "grip_l": 0.4}
        wind = dict(one((0.18, 0.24, 0.06), (0.10, 0.62, -0.70), (-0.6, -0.4, -0.5)), **guard, **{
            "+chest": (12, -34, -8), "+hips": (0.012, -0.04, 0.07), "+hips_r": (4, -14, 0), "+head": (-6, 34, 4), "+foot_r": (0, 0, 0.11), "+foot_l": (0, 0, -0.05)})
        over = dict(one((0.12, 0.20, -0.24), (0.05, 0.95, 0.10), (-0.5, 0, -1)), **guard, **{
            "+chest": (-4, -6, 0), "+hips": (0, -0.05, -0.05), "+head": (0, 8, 0), "+foot_l": (0, 0.03, -0.18)})
        hit = dict(one((-0.06, -0.20, -0.30), (0.06, 0.66, 0.75), (-0.7, -0.4, -0.4)), **{
            "+chest": (-24, 22, 6), "+hips": (0, -0.12, -0.12), "+hips_r": (-9, 14, 0), "+head": (18, -18, 0), "+foot_l": (0, 0, -0.25), "+foot_r": (0, 0, 0.16), "foot_r_a": (-26, -20),
            "arm_l": (0.42, -0.45, 0.35), "arm_l_f": (0.2, -0.6, 0.7)})
        rest = dict(hit, **{"+chest": (-20, 25, 6), "+hips": (0, -0.11, -0.11)})
        return [(0, {}), (0.12, wind), (0.155, wind), (0.19, over), (0.23, hit), (0.38, rest), (0.72, None)]

    def swat(self):
        """Overhand swing from the right shoulder, across the body."""
        g = dict(arm_r_c=1.0, grip_r=0.95)
        wind = dict(g, arm_r=(0.60, 0.62, 0.28), arm_r_f=(-0.1, 0.85, 0.55), arm_r_n=(-1, 0, 0), arm_r_p=(1, 0.2, 0.6))
        hit = dict(g, arm_r=(-0.10, -0.05, -0.94), arm_r_f=(-0.45, -0.25, -0.85), arm_r_n=(-0.75, -0.35, 0.45), arm_r_p=(1, -0.5, 0.2))
        end = dict(g, arm_r=(-0.46, -0.52, -0.58), arm_r_f=(-0.85, -0.5, -0.2), arm_r_n=(-0.3, 0.1, 0.9))
        return [(0, {}), (0.13, dict(wind, **{"+chest": (14, -38, -8), "+hips": (0.0, -0.03, 0.05), "+hips_r": (4, -12, 0), "+head": (-4, 22, 0), "+foot_r": (0, 0, 0.10), "+foot_l": (0, 0, -0.06), "arm_l": (0.55, -0.10, -0.60), "arm_l_f": (0.2, 0.3, -1)})),
                (0.21, dict(hit, **{"+chest": (-24, 30, 8), "+hips": (0, -0.115, -0.11), "+hips_r": (-7, 12, 0), "+head": (7, -18, 0), "+foot_l": (0, 0, -0.24), "+foot_r": (0, 0, 0.16), "foot_r_a": (-24, -20)})),
                (0.36, dict(end, **{"+chest": (-19, 38, 8), "+head": (9, -26, 0)})), (0.72, None)]

    def backhand(self):
        """Backhand thrust; chains after attack."""
        g = dict(arm_r_c=1.0, grip_r=0.95)
        wind = dict(g, arm_r=(0.10, -0.30, -0.36), arm_r_f=(-0.9, 0, -0.35), arm_r_n=(-0.35, 0, 0.9), arm_r_p=(1, -0.6, 0.4))
        hit = dict(g, arm_r=(0.72, 0.02, -0.66), arm_r_f=(0.55, 0.1, -0.85), arm_r_n=(-0.85, 0, -0.55), arm_r_p=(0.8, -0.9, 0.2))
        return [(0, {}), (0.14, dict(wind, **{"+chest": (-8, 32, 0), "+hips": (0, -0.05, 0.02), "+head": (3, -24, 0)})),
                (0.24, dict(hit, **{"+chest": (-8, -30, 0), "+hips": (0, -0.06, -0.09), "+hips_r": (-6, -14, 0), "+head": (3, 24, 0), "+foot_r": (0, 0, -0.16), "+foot_l": (0, 0, 0.12), "foot_l_a": (-24, -20)})),
                (0.38, {"+chest": (-6, -36, 0)}), (0.70, None)]

    def hurt(self):
        flinch = {"arm_l": (0.10, 0.10, -0.52), "arm_l_f": (-0.4, 1, 0), "arm_l_n": (0, 0, -1), "arm_l_p": (1, -0.6, 0), "grip_l": 0.4,
                  "low_r": (0.05, -0.15, -0.60), "low_l": (0.05, -0.15, -0.60), "ant_r": (-30, 14), "ant_l": (-34, 14)}
        return [(0, {}), (0.09, dict(flinch, **{"+hips": (0.01, -0.055, 0.075), "+hips_r": (11, 8, 0), "+chest": (15, 14, 6), "+head": (-19, -10, 9), "+foot_l": (0, 0.0, 0.0), "+foot_r": (0, 0.05, 0.12)})),
                (0.24, {"+hips": (0.0, -0.075, 0.06), "+chest": (-12, 8, 0), "+head": (-10, -6, 0), "+foot_r": (0, 0, 0.12)}), (0.62, None)]

    def dodge(self):
        """Low, quick sidestep-lunge; the game moves the body."""
        tuck = {"arm_l": (0.0, -0.18, -0.55), "low_r": (0.1, -0.2, -0.6), "low_l": (0.1, -0.2, -0.6), "ant_r": (34, 0), "ant_l": (34, 0)}
        return [(0, {}), (0.10, dict(tuck, **{"+hips": (0, -0.17, 0.0), "+hips_r": (-22, 0, 0), "+chest": (-26, 0, 0), "+head": (22, 0, 0), "+foot_r": (0, 0, -0.16), "+foot_l": (0, 0.03, 0.22), "foot_l_a": (-40, 0)})),
                (0.30, {"+hips": (0, -0.19, 0.0), "+foot_r": (0, 0, -0.12)}), (0.50, None)]

    def _roll(self, way):
        """A full tuck roll, continuous so the turn never stalls on a key. way: -1 forward, +1 back.
        The body is upright again by u = 0.8, ahead of the game's blend out of the clip."""
        base = self.base()
        staff = self.y["hold"] == "staff" and self.prop
        # Staff crosswise in both upper hands, parallel to the axis of the turn.
        arms = dict(arm_r=(0.10, -0.30, -0.62), arm_r_f=(0, 0, -1), arm_r_n=(0, -1, 0), arm_r_p=(1, -0.6, 0.3), arm_r_c=1.0, grip_r=0.95)
        arms.update(dict(both=1.0, both_at=0.42, both_f=(0, 0, -1), grip_l=0.95, arm_l_p=(1, -0.8, 0.2)) if staff else
                    dict(arm_l=(0.10, -0.30, -0.62), arm_l_f=(0, 0, -1), arm_l_n=(0, -1, 0), grip_l=0.8))
        tucked = dict(arms, chest=(-34, 0, 0), neck=(-22, 0, 0), head=(-26, 0, 0),
                      low_r=(0.05, -0.20, -0.55), low_l=(0.05, -0.20, -0.55),
                      foot_r=(0.03, 0.24, -0.20), foot_l=(0.03, 0.24, -0.12), foot_r_a=(-20, -10), foot_l_a=(-20, -10),
                      knee=(0.30, 0.2, -1), ant_r=(-55, 6), ant_l=(-55, 6))

        def f(u):
            curl = float(ease(u / 0.18) * (1 - ease((u - 0.62) / 0.34)))
            turn = float(ease((u - 0.06) / 0.74))
            p = dict(base)
            for key, value in tucked.items():
                v = np.asarray(base[key], float) * (1 - curl) + np.asarray(value, float) * curl
                p[key] = float(v) if v.ndim == 0 else tuple(v)
            table = ROLL_LIFT[way]
            lift = float(np.interp(u, np.linspace(0.0, 1.0, len(table)), table))
            p["hips"] = tuple(np.asarray(base["hips"], float) + (0, -0.20 * curl + lift, 0))
            p["hips_r"] = (way * 360.0 * turn, 0, 0)
            # Planted through the crouch, carried once the tuck has closed.
            p["feet_c"] = float(ease((curl - 0.45) / 0.45))
            return p
        return f

    def roll_forward(self):
        return self._roll(-1)

    def roll_back(self):
        return self._roll(1)

    def fall(self):
        """Staggers, drops to the knees, then settles on its side. Holds the last frame."""
        limp = {"arm_l": (0.55, -0.45, -0.52), "arm_l_f": (0.2, -0.3, -1), "grip_l": 0.25, "low_r": (0.55, -0.45, -0.55), "low_l": (0.2, -0.5, -0.65), "ant_r": (-38, 20), "ant_l": (-30, 24),
                "arm_r_c": 1.0, "arm_r": (0.55, -0.35, -0.60), "arm_r_f": (0.1, -0.2, -1), "arm_r_n": (-1, 0, 0), "grip_r": 0.75 if self.y["hold"] else 0.3}
        g = self.ground_lie
        return [(0, {}), (0.14, {"+hips": (0.0, -0.03, 0.05), "+hips_r": (8, 0, 0), "+chest": (14, 8, 0), "+head": (12, 0, 6)}),
                (0.42, dict(limp, **{"+hips": (0.02, -0.25, 0.02), "+hips_r": (-10, 10, 8), "+chest": (-20, 0, 8), "+head": (-22, 0, 8), "+foot_r": (0, 0, 0.14), "+foot_l": (0, 0, 0.18), "foot_r_a": (-50, 0), "foot_l_a": (-50, 0)})),
                (0.85, {"hips": (0.16, g - 0.01, 0.02), "hips_r": (-8, 14, -84), "chest": (-14, 0, -6), "neck": (-8, 0, -4), "head": (-6, 0, -10), "feet_c": 1.0, "foot_r": (0.0, 0.16, -0.10), "foot_l": (0.0, 0.10, 0.06), "foot_r_a": (-25, 0), "foot_l_a": (-30, 0)}),
                (0.98, {"hips": (0.16, g + 0.018, 0.02)}), (1.10, {"hips": (0.16, g, 0.02)}), (1.5, {"head": (-8, 0, -13)})]


WALK_L, RUN_L, SPRINT_L = 0.98, 1.85, 2.35

LOOPS = dict(idle=None, walk=1.0, run=1.0, sprint=1.0, jump=1.0, talk=2.6, carry=3.0, pull=3.0, sit=3.2, drive=1.6, mourn=4.2, celebrate=1.1)
SHOTS = dict(wave=1.75, point=2.0, cheer=1.70, attack=0.72, attack2=0.70, hurt=0.62, dodge=0.50, roll_forward=0.50, roll_back=0.46, fall=1.5)
