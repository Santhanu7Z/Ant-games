"""Rank and file of the five colonies: real ants in their colony's shell and kit, plainer than any lead.

One adult build, five species. Each has its own head, chest, horn and gear, so a block of them
reads as a people and not as one ant in five colours.
"""
import numpy as np
from sculpt import *
from body import Body, spec
from costume import stick, in_hand, tail
from craft import *

TWINE = srgb("#654a2d")


def limbs(k, joint=1.0):
    """Muscle near the body, a narrow hinge, a lipped collar over the next joint."""
    j = lambda rows: tuple((t, r * k * (joint if t > 0.8 else 1.0)) for t, r in rows)
    return dict(arm1=j(((0, 0.0205), (0.12, 0.0270), (0.36, 0.0315), (0.66, 0.0215), (0.84, 0.0175), (0.93, 0.0265), (1, 0.0205))),
                arm2=j(((0, 0.0185), (0.07, 0.0235), (0.24, 0.0285), (0.55, 0.0215), (1, 0.0175))),
                leg1=j(((0, 0.0260), (0.10, 0.0380), (0.36, 0.0475), (0.68, 0.0305), (0.84, 0.0220), (0.93, 0.0345), (1, 0.0270))),
                leg2=j(((0, 0.0225), (0.06, 0.0285), (0.20, 0.0345), (0.50, 0.0240), (0.80, 0.0185), (1, 0.0180))))


class Rank(Body):
    tall = 2.2
    armed = True
    chest_w, chest_d = 0.140, 0.100
    neck_r = 0.044
    girdle, wood = srgb("#5a3d25"), (srgb("#a98256"), srgb("#5d3f28"))
    blade, blade_tip = srgb("#5a2a1c"), srgb("#d8b27c")
    base = {}

    def __init__(self):
        s = dict(detail=0.62, torso_tris=8000, head_tris=10500, head_pad=0.11, nose=False, setae=False,
                 head_y=1.365, head_r=(0.160, 0.148, 0.168), muzzle=(0.0, -0.072, -0.052, 0.108, 0.086, 0.130),
                 thorax_y=1.000, thorax_r=(0.150, 0.158, 0.106), waist=0.036, shoulder=(0.138, 1.082, 0.004), shoulder2=(0.106, 0.955, -0.004),
                 gaster_c=(0.0, 0.765, 0.125), gaster_r=(0.128, 0.132, 0.250), gaster_tilt=-0.16,
                 hip=(0.080, 0.780, -0.010), leg=(0.362, 0.348), arm=(0.200, 0.194), arm2=(0.158, 0.154), hand=1.06, foot=1.05,
                 plates=limbs(1.0), antenna=(0.140, 0.175, 0.135), ant_dir=((0.34, 1, 0.06), (0.62, 0.86, -0.34), (0.70, 0.16, -0.78)), ant_r=1.05,
                 mouth=dict(y=-0.094, w=0.050, curve=0.004, lip=0.0050))
        for k, v in self.base.items():
            s[k] = dict(s[k], **v) if isinstance(v, dict) and isinstance(s.get(k), dict) else v
        s["scale"] = self.tall / (s["head_y"] + s["head_r"][1])
        super().__init__(spec(**s))
        self.dress()
        if self.armed:
            self.spear()

    # -- body ------------------------------------------------------------
    def core_sdf(self, grow=0.0):
        ny, head, w, z = self.neck_y, self.pos("head"), self.chest_w, self.chest_d
        ty, sh = self.s["thorax_y"], vec(*self.s["shoulder"])
        r = self.neck_r

        def f(p):
            q = p.copy()
            q[:, 0] = np.abs(q[:, 0])
            d = ellipsoid(q, vec(0, ty + 0.052, 0.004), vec(w, 0.098, z) + grow)
            d = union(d, ellipsoid(q, vec(sh[0] - 0.012, sh[1], 0.004), vec(0.046, 0.044, 0.050) + grow), 0.026)
            d = union(d, ellipsoid(q, vec(w * 0.44, ty + 0.054, z * 0.55), vec(w * 0.50, 0.072, z * 0.50) + grow), 0.030)
            d = union(d, ellipsoid(q, vec(0, ty - 0.078, 0.006), vec(w * 0.52, 0.112, z * 0.66) + grow), 0.036)
            return union(d, capsule(p, vec(0, ny - 0.05, 0), head + [0, 0.02, 0], r + grow, r * 0.92 + grow), 0.03)
        return f

    def torso_sdf(self):
        core, gc, gr, tilt = self.core_sdf(), vec(*self.s["gaster_c"]), vec(*self.s["gaster_r"]), rot((1, 0, 0), self.s["gaster_tilt"])
        ty, wy, wr = self.s["thorax_y"], self.waist_y, self.s["waist"]

        def f(p):
            d = core(p)
            d = groove(d, np.where((p[:, 1] > ty) & (p[:, 2] > 0.01), np.abs(p[:, 0]) - self.chest_w * 0.36, 1), 0.005, 0.005)
            for k in (0.095, 0.132):
                d = groove(d, np.where(p[:, 1] < ty - 0.05, p[:, 1] - ty + k - 0.2 * np.abs(p[:, 0]), 1), 0.005, 0.006)
            g = (p - gc) @ tilt
            # A long abdomen of lapped plates, drawn to a point.
            t = np.clip((g[:, 2] + gr[2] * 0.2) / (gr[2] * 1.2), 0, 1)
            e = ellipsoid(g * np.column_stack([1 + 0.35 * t ** 2, 1 + 0.35 * t ** 2, np.ones(len(p))]), vec(0, 0, 0), gr)
            for k in range(5):
                line = g[:, 2] - gr[2] * (-0.40 + 0.29 * k) + 0.55 * (g[:, 0] ** 2 + g[:, 1] ** 2) / gr[0]
                e = groove(e, line, 0.0065, 0.0090) - 0.0055 * np.exp(-((line + 0.019) / 0.012) ** 2)
            d = union(d, ellipsoid(p, vec(0, (gc[1] + gr[1] * 0.8 + wy) / 2, 0.030), vec(wr * 1.3, 0.040, wr * 1.4)), 0.018)
            return union(d, e, 0.018)
        return f

    def head_shape(self, d, q, a):
        return d

    def head_sdf(self, carve=True):
        base, c = super().head_sdf(carve), self.head_c

        def f(p):
            q = p - c
            a = np.abs(q * [1, 0, 0]) + q * [0, 1, 1]
            d = self.head_shape(base(p), q, a)
            # Seams of the head capsule: down the crown, and round behind the cheek.
            d = groove(d, np.where((q[:, 1] > 0.05) & (q[:, 2] > -0.10), q[:, 0], 1), 0.0045, 0.0045)
            return groove(d, np.where(a[:, 0] > 0.05, q[:, 2] - 0.036 + 0.28 * q[:, 1], 1), 0.0050, 0.0055)
        return f

    def horn(self, d, a, x, y, z, r):
        """A cheekbone: hard, and part of the shell."""
        return union(d, ellipsoid(a, vec(x, y, z), vec(*r)), 0.030)

    def pincers(self, way, rad, tip, root=None):
        """A short curved pair of jaws from the corners of the mouth."""
        r = self.on_head(np.array([self.s["head_r"][0] * 0.50]), np.array([-0.118]), -0.004)[0][0] if root is None else root
        t = np.linspace(0, 1, 10)
        way = np.array(way, float)
        pts = np.stack([np.interp(t, np.linspace(0, 1, len(way)), way[:, k]) for k in range(3)], 1)
        part = sweep([r + x for x in pts], list(np.interp(t, (0, 0.25, 0.6, 0.88, 1), rad)), self.shell * 0.55, HUSK, "jaw_r", sides=11, up=(1, 0, 0), squash=(1.0, 0.86))
        v = np.repeat(np.concatenate([[0] * 3, t, [1] * 3]), 12)
        part.c[:, :3] = mix(part.c[:, :3], tip, smooth(0.40, 0.90, v))
        self.both(part)
        self.both(blob(r + vec(0.002, 0.003, 0.014), vec(0.032, 0.028, 0.024), self.shell * 0.9, self.kind, "head", 14, 9))

    def _jaw_root(self):
        r = self.s["head_r"]
        return vec(r[0] * 0.50, self.s["head_y"] - 0.120, -r[2] * 0.80)

    # -- gear ------------------------------------------------------------
    def around(self, phi, y, off):
        f = self.core_sdf()
        d = np.stack([np.sin(phi), np.zeros(len(phi)), -np.cos(phi)], 1)
        q = d * 0.34 + np.stack([np.zeros(len(phi)), y, np.zeros(len(phi))], 1)
        for _ in range(60):
            q = q - d * np.clip(f(q) - off, -0.02, 0.02)[:, None] * 0.8
        return q, d

    def belt(self, r=0.0105, col=None, rows=2):
        phi, wy = np.linspace(0, 2 * np.pi, 44), self.waist_y
        for i in range(rows):
            q, _ = self.around(phi, np.full(44, wy + 0.030 - 0.021 * i) + 0.003 * np.sin(phi * 2 + i), 0.013)
            self.body.append(rope(q, r, self.girdle if col is None else col, "chest", seed=i))

    def plate(self, rows, colour, edge, front=0.03, wide=0.13, kind=WOOD, tris=5200, off=0.010, grain=(1, 0.35, 1)):
        """Lapped lames over the chest. rows: (top, bottom) heights; each laps over the next."""
        core = self.core_sdf()

        def lames(p):
            y = p[:, 1] + 0.30 * np.abs(p[:, 0])
            d = np.full(len(p), 9.0)
            for i, (hi, lo) in enumerate(rows):
                t = np.clip((hi - y) / (hi - lo), 0, 1)
                shell = np.abs(core(p) - off - 0.015 * t) - 0.0062
                rag = 0.004 * noise(p * [1, 0.4, 1], 40, i)
                d = np.minimum(d, np.maximum.reduce([shell, y - hi, lo + rag - y, p[:, 2] - front + 0.25 * np.abs(p[:, 0]), np.abs(p[:, 0]) - wide + 0.012 * i]))
            return d * 0.8 - 0.002 + 0.0018 * noise(p * grain, 44, 3)

        def col(p, n):
            y = p[:, 1] + 0.30 * np.abs(p[:, 0])
            low = np.minimum.reduce([np.abs(y - r[1]) for r in rows])
            c = np.tile(colour, (len(p), 1)) * (1 + 0.28 * noise(p * grain, 30, 9))[:, None]
            return mix(c, edge, smooth(0.013, 0.003, low) * 0.8)
        self.body.append(sculpt(lames, vec(-0.21, rows[-1][1] - 0.05, -0.19), vec(0.21, rows[0][0] + 0.02, 0.07), 0.0056, tris, col, kind, "chest", ao=0.02))

    def neckcloth(self, colour, ln=0.15, side=1):
        """One turn of plain cloth with two short ends at the shoulder."""
        th, y = np.linspace(0, 2 * np.pi, 41), self.neck_y + 0.028
        x, z = np.sin(th), -np.cos(th)

        def f(u, v):
            a, s = u * 2 * np.pi, v * 2 * np.pi
            lump = 1 + 0.10 * np.sin(a * 5 + 1) + 0.12 * np.sin(s * 3 + a * 2)
            r = 0.026 * lump
            w = self.neck_r + 0.030
            return np.stack([np.sin(a) * (w + r * np.cos(s)), y - 0.014 * np.cos(a) + r * 0.95 * np.sin(s), -np.cos(a) * (w + r * np.cos(s))], 1)
        dye = lambda uv: np.tile(colour, (len(uv), 1)) * (0.80 + 0.22 * np.sin(uv[:, 1] * 6 * np.pi + uv[:, 0] * 25))[:, None]
        self.body.append(sheet(f, 38, 13, 0.003, dye, CLOTH, "chest"))
        root = vec(0.050 * side, y - 0.022, -self.neck_r - 0.050)
        self.body.append(blob(root, vec(0.024, 0.026, 0.020), colour * 0.95, CLOTH, "chest", 12, 8))
        for k, (dx, dl) in enumerate(((0.030, 1.0), (-0.020, 0.78))):
            q, _ = self.around(np.array([(0.5 + dx * 9) * side]), np.array([root[1] - ln * dl]), 0.026)
            b = "cloth%d" % (k + 1)
            self.bone(b, "chest", root)
            self.spring([b], q[0], stiff=8.0, drag=3.5, weight=7.0, flutter=1.5)
            tail(self, root, q[0], 0.028, colour * (1 - 0.08 * k), ("chest", b), (0, 0.25), seed=k, curl=0.012)

    def cap_plate(self, r, bone, off, up, colour, edge, rings=3, tris=2200, wavy=0.0):
        """A domed shoulder plate cut from wood, shell or husk."""
        o = self.pos(bone) + vec(*off)
        n = vec(*up)
        fr = frame(n / np.linalg.norm(n), (0, 0, 1))
        r = vec(*r)

        def f(p):
            q = (p - o) @ fr
            k = np.hypot(q[:, 0] / r[0], q[:, 2] / r[2])
            dome = r[1] * (1 - k ** 2)
            step = 0.0045 * np.cos(np.clip(k, 0, 1) * rings * 2 * np.pi)
            rim = (k - 1 + wavy * np.cos(np.arctan2(q[:, 0], q[:, 2]) * 9)) * min(r[0], r[2])
            return np.maximum(np.abs(q[:, 1] - dome - step) - 0.0075, rim) * 0.7

        def col(p, n_):
            q = (p - o) @ fr
            k = np.hypot(q[:, 0] / r[0], q[:, 2] / r[2])
            c = np.tile(colour, (len(p), 1)) * (1 + 0.14 * noise(p * [1, 0.5, 1], 40, 2))[:, None]
            c = mix(c, colour * 0.45, smooth(0.2, 0.9, np.cos(k * rings * 2 * np.pi)) * 0.55)
            return mix(c, edge, smooth(0.86, 0.97, k))
        m = r.max() * 1.15 + 0.02
        self.both(sculpt(f, o - m, o + m, 0.0062, tris, col, WOOD, bone, ao=0.03))

    def bindings(self, colour, where=(("arm2_r", "hand_r", 0.30, 0.80, 0.0250),)):
        for bone, end, t0, t1, r in where:
            a, b = self.pos(bone), self.pos(end)
            for part in wrap(a + (b - a) * t0, a + (b - a) * t1, r * 1.08, r * 0.86, int(20 * (t1 - t0)), 0.0072, colour, bone, seed=4, spill=False):
                self.both(part)

    def spear(self):
        y0, y1 = -1.10, 0.66
        parts = [stick([(0.006, y0, 0), (-0.007, -0.45, 0.004), (0.004, 0.15, 0), (0, y1, 0)], [0.017, 0.022, 0.023, 0.019], 1300, self.wood[0], self.wood[1], "hand_r", [], knots=[((0.018, -0.30, 0), 0.012)], seed=8, step=0.0072)]

        def head(p):
            q = p - vec(0, y1 - 0.02, 0)
            t = np.clip(q[:, 1] / 0.30, 0, 1)
            w = 0.040 * np.sin(np.pi * np.clip(0.16 + 0.84 * t, 0, 1)) ** 0.8 + 0.002
            d = (np.sqrt((q[:, 0] / (0.36 * w + 0.002)) ** 2 + (q[:, 2] / w) ** 2) - 1) * (0.36 * w + 0.002) * 0.8
            return np.maximum.reduce([d, -q[:, 1], q[:, 1] - 0.30])

        def dye(p, n):
            t = np.clip((p[:, 1] - y1) / 0.28, 0, 1)
            return mix(np.tile(self.blade, (len(p), 1)), self.blade_tip, smooth(0.45, 1.0, t)) * (1 + 0.15 * noise(p * [1, 0.3, 1], 40, 2))[:, None]
        parts.append(sculpt(head, vec(-0.05, y1 - 0.04, -0.07), vec(0.05, y1 + 0.30, 0.07), 0.0050, 900, dye, HUSK, "hand_r", ao=0.02))
        parts += wrap(vec(0, y1 - 0.09, 0), vec(0, y1 + 0.02, 0), 0.0225, 0.0250, 6, 0.0085, TWINE, "hand_r", seed=3, spill=False)
        in_hand(self, parts)


SOLDIER = dict(hold="staff", left="fist", low="hips", idle_len=4.2, lean=6, energy=0.6, stride=0.96, tempo=0.98, sway=0.7, width=0.030, toe=12)


class FireSoldier(Rank):
    """Raw red shell scorched at the edges, a crown of thorns laid flat, beetle-chip armour. Narrow and quick to anger."""
    tall, skin = 2.2, "rank_fire"
    girdle, wood = srgb("#2a1a15"), (srgb("#5a4030"), srgb("#2a1c15"))
    blade, blade_tip = srgb("#24110d"), srgb("#c65a2a")
    style = dict(SOLDIER, lean=9, tempo=1.05, stand={"+chest": (-3, 0, 0), "+head": (4, 0, 0), "foot_l": (0.060, 0, -0.060), "foot_r": (0.065, 0, 0.050), "foot_r_a": (0, -22)})
    base = dict(head_r=(0.146, 0.140, 0.172), muzzle=(0.0, -0.074, -0.066, 0.088, 0.078, 0.128),
                shell="#6a2114", face="#782917", dark="#1e0b08", worn="#d06a35",
                eye=dict(x=0.071, y=0.006, r=0.118, a=0.054, up=0.030, dn=0.024, slant=0.32, iris="#e6a11e", lid=0.18, scowl=0.10, socket="#2c0e08", rim_shade=0.45),
                brow=dict(r=0.0125, len=0.050, y=0.052, drop=0.004, tilt=-0.016, col="#1a0a07"),
                mouth=dict(curve=-0.006, lip_col="#5c1c10"), mandible=0.10, claw="#1c0c08")

    def head_shape(self, d, q, a):
        d = self.horn(d, a, 0.108, -0.052, -0.076, (0.034, 0.020, 0.048))
        # Brow plate swept back into two low ridges.
        d = union(d, capsule(a, vec(0.022, 0.050, -0.168), vec(0.128, 0.086, -0.050), 0.013, 0.009), 0.022)
        return union(d, ellipsoid(q, vec(0, -0.142, -0.112), vec(0.042, 0.030, 0.050)), 0.030)

    def paint(self, base, top=1.18, bottom=0.72):
        g = super().paint(base, 1.20, 0.66)

        def f(p, n):
            col = g(p, n)
            # Soot from the nest fires sits on the crown, the back and the tip of the abdomen.
            soot = smooth(0.28, 0.50, p[:, 2] + 0.07 * noise(p, 16, 3)) + 0.6 * smooth(1.46, 1.54, p[:, 1] + 0.03 * noise(p, 20, 6))
            return mix(col, srgb("#2a0f0a"), np.clip(soot, 0, 1) * 0.85)
        return f

    def dress(self):
        self.pincers([(0.004, 0.004, 0.016), (0.012, -0.010, -0.016), (0.002, -0.026, -0.052), (-0.026, -0.034, -0.078)], (0.0205, 0.0215, 0.0165, 0.0085, 0.0020), srgb("#d07a35"))
        f = self.head_sdf(False)
        for i, (x, z, ln) in enumerate(((0.0, -0.090, 0.075), (0.034, -0.045, 0.095), (0.0, -0.010, 0.110), (0.044, 0.040, 0.100), (0.0, 0.085, 0.105))):
            p = np.array([[x, self.head_c[1] + 0.30, z]])
            for _ in range(50):
                p[:, 1] -= np.clip(f(p), -0.02, 0.03) * 0.8
            d = vec(0.5 * x / 0.04, 0.75 - 0.10 * i, 0.55 + 0.12 * i)
            d /= np.linalg.norm(d)
            t = np.linspace(0, 1, 7)
            path = p[0] - d * 0.010 + np.outer(t * ln, d) + np.outer(t ** 2 * ln, vec(0, -0.10, 0.22))
            part = sweep(list(path), list(0.0165 * (1 - t) ** 0.85 + 0.0008), srgb("#1c0b08"), HUSK, "head", sides=9)
            v = part.suv[:, 1] / part.suv[:, 1].max()
            part.c[:, :3] = mix(part.c[:, :3], srgb("#a8401c"), smooth(0.55, 1, v) * 0.7)
            if x:
                self.both(part)
            else:
                self.body.append(part)
        ty = self.s["thorax_y"]
        self.plate(((ty + 0.128, ty + 0.034), (ty + 0.050, ty - 0.032), (ty - 0.016, ty - 0.090)), srgb("#33211b"), srgb("#a4552a"), kind=HUSK)
        self.cap_plate((0.074, 0.040, 0.088), "arm1_r", (0.012, 0.012, 0), (0.80, 0.60, 0), srgb("#3a241c"), srgb("#a4552a"), rings=2, wavy=0.05)
        self.neckcloth(srgb("#3f1a13"), 0.13, -1)
        self.belt()
        self.bindings(srgb("#2c1712"))


class CarpenterSoldier(Rank):
    """Broad, blunt, near black; pale carved wood on the shoulders and a square jaw for cutting beams."""
    tall, skin = 2.3, "rank_carpenter"
    chest_w, chest_d, neck_r = 0.172, 0.122, 0.058
    girdle, blade, blade_tip = srgb("#66502f"), srgb("#6a635a"), srgb("#c9c3b4")
    style = dict(SOLDIER, lean=4, tempo=0.92, sway=1.3, width=0.050, toe=16, stand={"+hips": (0, -0.018, 0), "+head": (2, 0, 0), "foot_l": (0.085, 0, -0.030), "foot_l_a": (0, 20), "foot_r": (0.085, 0, 0.030), "foot_r_a": (0, -20)})
    base = dict(head_y=1.330, head_r=(0.186, 0.152, 0.170), muzzle=(0.0, -0.074, -0.040, 0.146, 0.092, 0.140), thorax_y=0.980, shoulder=(0.172, 1.066, 0.004), shoulder2=(0.134, 0.935, -0.004),
                gaster_c=(0.0, 0.735, 0.140), gaster_r=(0.158, 0.156, 0.250), hip=(0.098, 0.740, -0.006), leg=(0.342, 0.328), waist=0.048, hand=1.20, foot=1.18, plates=limbs(1.26),
                shell="#2b2725", face="#322d2a", dark="#0f0d0c", worn="#7d7066",
                eye=dict(x=0.090, y=0.014, r=0.122, a=0.047, up=0.031, dn=0.026, slant=0.02, iris="#a8763a", lid=0.20, scowl=0.04, socket="#161210", rim_shade=0.6),
                brow=dict(r=0.0150, len=0.054, y=0.056, drop=0.006, tilt=-0.004, col="#0f0c0b"),
                mouth=dict(y=-0.100, w=0.058, curve=-0.002, lip_col="#4a423c"), mandible=0.10, antenna=(0.115, 0.150, 0.130), ant_r=1.30, claw="#6b5c4a")

    def head_shape(self, d, q, a):
        # An anvil: flat across the brow, square at the jaw.
        d = union(d, ellipsoid(a, vec(0.118, -0.064, -0.060), vec(0.060, 0.058, 0.074)), 0.030)
        d = union(d, ellipsoid(a, vec(0.080, 0.078, -0.030), vec(0.092, 0.060, 0.110)), 0.035)
        d = union(d, capsule(a, vec(0.020, 0.062, -0.158), vec(0.146, 0.062, -0.096), 0.016, 0.012), 0.022)
        return union(d, ellipsoid(q, vec(0, -0.150, -0.096), vec(0.082, 0.028, 0.054)), 0.026)

    def dress(self):
        pale, line = srgb("#b99a6c"), srgb("#5f4527")
        self.pincers([(0.004, 0.006, 0.018), (0.014, -0.014, -0.020), (0.004, -0.028, -0.054), (-0.026, -0.030, -0.074)], (0.0300, 0.0310, 0.0270, 0.0180, 0.0070), srgb("#8c7252"))
        self.cap_plate((0.108, 0.050, 0.124), "arm1_r", (0.022, 0.028, 0), (0.62, 0.78, 0), pale, line, rings=3, tris=3000)
        self.cap_plate((0.080, 0.036, 0.096), "arm1_r", (0.030, -0.050, 0), (0.88, 0.48, 0), pale * 0.88, line, rings=2, tris=1700)
        ty = self.s["thorax_y"]
        self.plate(((ty + 0.130, ty + 0.030), (ty + 0.046, ty - 0.060)), pale * 0.92, line, wide=0.135, tris=4600)
        # A carved collar: a thick pale ring under the jaw.
        phi = np.linspace(0, 2 * np.pi, 48)
        ring = np.stack([np.sin(phi) * 0.104, self.neck_y + 0.016 - 0.016 * np.cos(phi), -np.cos(phi) * 0.100], 1)
        self.body.append(sweep(ring, 0.0230 + 0.0018 * np.cos(phi * 12), pale, WOOD, "chest", sides=11, caps=False, up=(0, 1, 0)))
        self.belt(0.0135, rows=3)
        self.bindings(srgb("#6d5434"), (("arm2_r", "hand_r", 0.30, 0.72, 0.0320), ("leg2_r", "foot_r", 0.40, 0.76, 0.0310)))


class WeaverSoldier(Rank):
    """Tall and thin, honey shell the light gets into, silk wound from shoulder to hip."""
    tall, skin = 2.3, "rank_weaver"
    chest_w, chest_d, neck_r = 0.112, 0.086, 0.034
    girdle, wood = srgb("#d9d0bd"), (srgb("#c2a878"), srgb("#7d6238"))
    blade, blade_tip = srgb("#5a4a7a"), srgb("#dcd2ea")
    style = dict(SOLDIER, lean=3, tempo=0.96, energy=0.45, sway=0.5, width=0.020, toe=8, stand={"+chest": (2, 0, 0), "+head": (1, 0, 3)})
    base = dict(head_y=1.430, head_r=(0.126, 0.150, 0.146), muzzle=(0.0, -0.082, -0.048, 0.078, 0.092, 0.108), thorax_y=1.050, shoulder=(0.112, 1.130, 0.004), shoulder2=(0.088, 1.000, -0.004),
                gaster_c=(0.0, 0.830, 0.120), gaster_r=(0.104, 0.108, 0.245), gaster_tilt=-0.34, hip=(0.068, 0.850, -0.010), leg=(0.398, 0.382), arm=(0.218, 0.214), waist=0.028, hand=0.98, foot=0.96, plates=limbs(0.82, 1.08),
                shell="#7d4a17", face="#8c591c", dark="#3a1f0a", worn="#e6b45c",
                eye=dict(x=0.062, y=0.002, r=0.112, a=0.052, up=0.040, dn=0.030, slant=0.22, iris="#7a55b0", lid=0.06, scowl=0.02, socket="#5a300f", rim_shade=0.5),
                brow=dict(r=0.0085, len=0.044, y=0.062, drop=0.012, tilt=-0.012, col="#3f220c"),
                mouth=dict(y=-0.104, w=0.036, curve=0.002, lip_col="#7d4313"), mandible=0.08, antenna=(0.160, 0.230, 0.170), ant_r=0.88, claw="#5a3512")

    def head_shape(self, d, q, a):
        # A long mask of a face: high crown, narrow chin.
        d = union(d, ellipsoid(a, vec(0.052, 0.088, 0.024), vec(0.072, 0.080, 0.100)), 0.045)
        d = self.horn(d, a, 0.082, -0.058, -0.074, (0.024, 0.018, 0.034))
        return union(d, ellipsoid(q, vec(0, -0.166, -0.076), vec(0.028, 0.030, 0.034)), 0.035)

    def dress(self):
        silk, shade = srgb("#5d4c8c"), srgb("#9d93ad")
        self.pincers([(0.002, 0.004, 0.012), (0.006, -0.008, -0.012), (0.000, -0.022, -0.034), (-0.014, -0.034, -0.048)], (0.0135, 0.0140, 0.0110, 0.0060, 0.0016), srgb("#4a270c"))
        ty = self.s["thorax_y"]

        def sash(off, width, colour, lift):
            def f(u, v):
                a = u * 2 * np.pi
                y = ty + 0.012 + 0.098 * np.cos(a - 0.95) + (v - 0.5) * width
                q, d = self.around(a, y, lift + 0.004 * np.sin(v * 5 * np.pi) + 0.003 * np.sin(a * 3 + v * 6))
                return q
            self.body.append(sheet(f, 40, 9, 0.004, lambda uv: np.tile(colour, (len(uv), 1)) * (0.78 + 0.30 * np.abs(np.sin(uv[:, 1] * 2.5 * np.pi)))[:, None], CLOTH, "chest"))
        sash(0, 0.105, silk, 0.012)
        sash(0, 0.026, shade, 0.021)
        self.neckcloth(silk * 0.9, 0.20, -1)
        self.belt(0.0085, shade, 3)
        # Loose silk skirt panels fore and aft, each on its own thread of bones.
        wy = self.waist_y
        for k, (phi, ln, w) in enumerate(((0.0, 0.230, 0.062), (np.pi, 0.200, 0.070))):
            q, d = self.around(np.array([phi]), np.array([wy + 0.006]), 0.024)
            b1, b2 = "sash%d_1" % k, "sash%d_2" % k
            out = d[0] * vec(1, 0, 1)
            tip = q[0] + vec(0, -ln, 0) + out * (0.050 if k == 0 else 0.13)
            self.bone(b1, "hips", q[0])
            self.bone(b2, b1, (q[0] + tip) / 2)
            self.spring([b1, b2], tip, stiff=6.0, drag=3.0, weight=8.0, flutter=1.0)
            tail(self, q[0], tip, w, silk * (0.92 if k else 1.0), ("hips", b1, b2), (0, 0.16, 0.55), out=out, seed=k + 3, point=k == 0, curl=0.018)
        self.bindings(shade, (("arm2_r", "hand_r", 0.22, 0.86, 0.0215), ("leg2_r", "foot_r", 0.46, 0.84, 0.0240)))


class TrapjawSoldier(Rank):
    """Small, dark and coiled; a flat hammer of a head with the long jaws cocked wide, and mint paint."""
    tall, skin = 2.0, "rank_trapjaw"
    chest_w, chest_d = 0.132, 0.096
    girdle, blade, blade_tip = srgb("#2c6a56"), srgb("#1f2a26"), srgb("#5fcfa6")
    style = dict(SOLDIER, lean=11, tempo=1.12, energy=0.9, sway=0.6, stand={"+hips": (0, -0.050, 0), "+chest": (-7, 0, 0), "+head": (8, 0, 0), "foot_l": (0.080, 0, -0.080), "foot_r": (0.080, 0, 0.060), "foot_r_a": (0, -24)})
    base = dict(head_y=1.340, head_r=(0.176, 0.118, 0.158), muzzle=(0.0, -0.046, -0.060, 0.104, 0.074, 0.120),
                shell="#2f322d", face="#383b34", dark="#101311", worn="#7a8472",
                eye=dict(x=0.092, y=0.012, r=0.122, a=0.052, up=0.032, dn=0.026, slant=0.16, iris="#46d6a4", lid=0.12, scowl=0.06, socket="#141a17", rim_shade=0.6),
                brow=dict(r=0.0105, len=0.048, y=0.050, drop=0.004, tilt=-0.010, col="#0f1210"),
                mouth=dict(y=-0.076, w=0.042, curve=0.002, lip_col="#4a4f45"), mandible=0.10, antenna=(0.130, 0.160, 0.130), claw="#6a7060")

    def head_shape(self, d, q, a):
        # Hammer-wide at the temples where the jaw muscles sit.
        d = union(d, ellipsoid(a, vec(0.118, 0.022, 0.044), vec(0.084, 0.080, 0.092)), 0.035)
        return union(d, ellipsoid(a, vec(0.058, -0.082, -0.128), vec(0.042, 0.030, 0.040)), 0.024)

    def _paint_bars(self, q, col):
        a = np.abs(q[:, 0])
        bar = np.exp(-((a - 0.128 + 0.20 * (q[:, 1] + 0.02)) / 0.009) ** 2) + np.exp(-((a - 0.156 + 0.20 * (q[:, 1] + 0.02)) / 0.007) ** 2)
        chin = np.exp(-(q[:, 0] / 0.010) ** 2) * (q[:, 1] < -0.085)
        on = (np.clip(bar, 0, 1) * (np.abs(q[:, 1] + 0.012) < 0.062) + chin) * (q[:, 2] < -0.01)
        return mix(col, srgb("#4fd0a4"), np.clip(on, 0, 1) * 0.85)

    def paint(self, base, top=1.18, bottom=0.72):
        g, c = super().paint(base, 1.18, 0.70), self.head_c

        def f(p, n):
            col = g(p, n)
            head = p[:, 1] > c[1] - 0.14
            return np.where(head[:, None], self._paint_bars(p - c, col), col)
        return f

    def dress(self):
        root = self._jaw_root() + vec(-0.016, 0.014, -0.004)
        # Held open at almost a straight line; the ends hook and carry two teeth.
        way = [(0, 0, 0.012), (0.050, -0.004, -0.030), (0.112, -0.012, -0.082), (0.160, -0.016, -0.128), (0.158, -0.018, -0.164)]
        self.pincers(way, (0.0230, 0.0200, 0.0150, 0.0135, 0.0050), srgb("#57c9a0"), root)
        for x, z, ln in ((0.124, -0.094, 0.022), (0.146, -0.114, 0.026)):
            o = root + vec(x, -0.013, z)
            self.both(sweep([o, o + vec(-ln, -0.002, -0.006)], [0.0085, 0.0014], self.dark * 2, HUSK, "jaw_r", sides=7))
        ty = self.s["thorax_y"]
        self.plate(((ty + 0.124, ty + 0.020), (ty + 0.036, ty - 0.056)), srgb("#234c40"), srgb("#7fc7a6"), kind=GLOSS, wide=0.12, tris=4200, grain=(1, 1, 1))
        self.cap_plate((0.076, 0.036, 0.090), "arm1_r", (0.012, 0.012, 0), (0.80, 0.60, 0), srgb("#2a5a4a"), srgb("#7fc7a6"), rings=1)
        self.neckcloth(srgb("#2f9474"), 0.17)
        self.belt()
        self.bindings(srgb("#827b68"), (("arm2_r", "hand_r", 0.30, 0.84, 0.0255), ("leg2_r", "foot_r", 0.34, 0.86, 0.0290)))


class LeafcutterWorker(Rank):
    """Pip and Juniper's people: a chestnut heart of a head, a mustard neckcloth, a leaf apron and a sparse brow tuft."""
    tall, skin, armed = 2.0, "rank_leafcutter", False
    chest_w = 0.128
    style = dict(left="relaxed", low="loose", idle_len=4.0, lean=5, energy=0.7, stride=0.96, tempo=1.0, sway=0.9, width=0.028, toe=12)
    base = dict(head_y=1.335, head_r=(0.172, 0.150, 0.164), muzzle=(0.0, -0.082, -0.050, 0.100, 0.086, 0.130),
                shell="#6b3a22", face="#7a4528", dark="#24110a", worn="#b0764a",
                eye=dict(x=0.080, y=0.002, r=0.126, a=0.060, up=0.041, dn=0.032, slant=0.10, iris="#7a8c2e", lid=0.10, scowl=-0.01, socket="#3c1e10", rim_shade=0.5),
                brow=dict(r=0.0115, len=0.052, y=0.070, drop=0.016, tilt=0.002, col="#221009", bristle=True),
                mouth=dict(y=-0.102, w=0.052, curve=0.010, lip_col="#5a2c18"), mandible=0.09, claw="#3a2216")

    def head_shape(self, d, q, a):
        # Heart-topped, with the small temple spines every leafcutter grows.
        d = union(d, ellipsoid(a, vec(0.086, 0.060, 0.030), vec(0.098, 0.092, 0.114)), 0.045)
        d = d + 0.018 * np.exp(-(a[:, 0] / 0.034) ** 2) * smooth(0.07, 0.15, q[:, 1]) * smooth(0.02, -0.06, q[:, 2])
        d = union(d, capsule(a, vec(0.142, 0.092, 0.044), vec(0.176, 0.136, 0.064), 0.018, 0.003), 0.018)
        d = self.horn(d, a, 0.106, -0.040, -0.086, (0.036, 0.022, 0.036))
        return union(d, ellipsoid(q, vec(0, -0.152, -0.100), vec(0.034, 0.026, 0.036)), 0.030)

    def shoulders(self):
        ty = self.s["thorax_y"]
        green, vein = srgb("#3f5a1e"), srgb("#8a9a44")

        def place(u, v):
            s = u * 2 - 1
            w = 1.05 * np.sin(np.pi * np.clip(0.20 + 0.80 * v ** 0.9, 0, 1)) ** 0.62
            y = ty + 0.105 - 0.400 * v + 0.030 * s ** 2 - 0.010 * np.abs(np.sin(s * 7)) * smooth(0.3, 0.8, v)
            q, d = self.around(s * w, np.maximum(y, self.waist_y - 0.004), 0.013)
            q[:, 1] = y
            return q + d * (0.010 + 0.006 * (1 - s ** 2) + 0.42 * np.maximum(self.waist_y - y, 0))[:, None]

        def dye(uv):
            s, v = uv[:, 0] * 2 - 1, uv[:, 1]
            rib = np.exp(-(s / 0.05) ** 2) + 0.6 * np.clip(np.cos((v - 0.30 * np.abs(s)) * 14 * np.pi), 0, 1) ** 8
            return mix(np.tile(green, (len(uv), 1)) * (0.85 + 0.3 * v)[:, None], vein, np.clip(rib, 0, 1) * 0.6)
        wy = self.waist_y

        def weigh(uv, p):
            up = smooth(wy - 0.03, wy + 0.03, p[:, 1])
            return [("hips", 1 - up), ("chest", up)]
        self.body.append(sheet(place, 19, 15, 0.005, dye, LEAF, weigh))

    def dress(self):
        self.pincers([(0.004, 0.004, 0.014), (0.004, -0.012, -0.012), (-0.004, -0.030, -0.036), (-0.018, -0.044, -0.056)], (0.0195, 0.0205, 0.0165, 0.0085, 0.0022), srgb("#c08040"))
        self.shoulders()
        self.neckcloth(srgb("#c78a1c"), 0.14)
        self.belt()
        self.bindings(srgb("#684e30"))


class LeafcutterSoldier(LeafcutterWorker):
    """The same people under arms: lapped bark, a seed husk on each shoulder, the spear Pip will not take."""
    armed = True
    style = dict(SOLDIER)

    def shoulders(self):
        ty, cream, dark = self.s["thorax_y"], srgb("#cfae72"), srgb("#83592f")
        self.plate(((ty + 0.128, ty + 0.034), (ty + 0.050, ty - 0.028), (ty - 0.012, ty - 0.086)), srgb("#5a3e2c"), srgb("#a88256"))
        sh = self.pos("arm1_r")
        for i, (off, r, bone) in enumerate((((0.018, 0.018, 0), (0.092, 0.066, 0.108), "chest"), ((0.022, -0.046, 0), (0.074, 0.056, 0.090), "arm1_r"))):
            up = vec(0.62 + 0.18 * i, 0.78 - 0.24 * i, 0)
            self.both(husk(sh + vec(*off), r, frame(up / np.linalg.norm(up), vec(0.8 - 0.25 * i, -0.6 - 0.2 * i, 0)), cream * (1 - 0.08 * i), dark, bone, ridges=8, point=0.10, tris=(1900, 1300)[i], hollow=False))
