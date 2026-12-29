"""The shared parametric ant: skeleton, sculpted body, face, hands. Costumes live in costume.py."""
import copy
import numpy as np
from sculpt import *

BASE = dict(
    scale=1.0, detail=1.0, rank=False, gloss=False,
    head_y=1.31, head_r=(0.238, 0.190, 0.205), muzzle=(0.0, -0.055, -0.035, 0.205, 0.128, 0.185),
    thorax_y=0.955, thorax_r=(0.132, 0.158, 0.115),
    gaster_c=(0.0, 0.63, 0.055), gaster_r=(0.188, 0.190, 0.222), gaster_tilt=0.25, waist=0.042, nodes=1,
    hip=(0.088, 0.64, -0.035), leg=(0.297, 0.300), ankle=0.07, leg_r=1.0,
    arm=(0.180, 0.172), arm_r=1.0, shoulder=(0.118, 1.030, 0.0),
    arm2=(0.150, 0.150), shoulder2=(0.112, 0.915, 0.0), hand=1.0, foot=1.0, tone=0.0,
    eye=dict(x=0.098, y=0.022, r=0.150, a=0.084, up=0.058, dn=0.042, slant=0.10, iris="#b4541c", white="#efe2c4", lid=0.0),
    brow=dict(r=0.0125, len=0.066, y=0.088, drop=0.020, col="#17110f"),
    mouth=dict(y=-0.062, w=0.098, curve=0.026), mandible=0.0, spines=0,
    antenna=(0.150, 0.150, 0.170), ant_r=1.0,
    # Limb thickness at 0, 12, 50, 86 and 100 % of each segment.
    limbs=dict(arm1=(0.021, 0.0215, 0.022, 0.0235, 0.0225), arm2=(0.0205, 0.0205, 0.0195, 0.0185, 0.0175),
               leg1=(0.024, 0.0265, 0.030, 0.0335, 0.0300), leg2=(0.0225, 0.0245, 0.0250, 0.0235, 0.0220)),
    shell="#3b2f2b", face=None, dark="#1d1614", accent="#e8ae2c")


def spec(**over):
    s = copy.deepcopy(BASE)
    for k, v in over.items():
        if isinstance(v, dict) and isinstance(s.get(k), dict):
            s[k].update(v)
        else:
            s[k] = v
    return s


def lr(name):
    """Rename a right-hand bone for the mirrored left side."""
    return name[:-2] + "_l" if name.endswith("_r") else name


class Body:
    skin = "clay"          # which <skin>_detail.png dresses the SHELL kind

    def __init__(self, s):
        self.s = s
        self.body, self.eyes, self.mouth, self.prop = [], [], [], []
        self.bones = []
        self.chains = []   # springs simulated by src/characters/ant_life.gd
        self.balls = []    # (bone, centre in bone space, radius) that cloth may not enter
        self.morphs = {}
        self.kind = GLOSS if s["gloss"] else SHELL
        self.shell = srgb(s["shell"])
        self.face_col = srgb(s["face"] or s["shell"])
        self.dark = srgb(s["dark"])
        self.accent = srgb(s["accent"])
        self._skeleton()
        self._torso()
        self._head()
        self._limbs()
        if not s["rank"]:
            # Keep cloth out of the abdomen and chest.
            gc, gr, tilt = vec(*s["gaster_c"]), s["gaster_r"], rot((1, 0, 0), s["gaster_tilt"])
            for z, k in ((0.0, 1.06), (0.45, 0.96), (0.85, 0.66)):
                self.balls.append(("hips", gc + tilt @ vec(0, (z * gr[2]) ** 2, z * gr[2]) - self.pos("hips"), gr[1] * k))
            self.balls.append(("chest", vec(0, s["thorax_y"] + 0.03, 0) - self.pos("chest"), s["thorax_r"][2] * 1.05))

    # -- skeleton --------------------------------------------------------
    def bone(self, name, parent, pos):
        self.bones.append((name, parent, np.asarray(pos, float)))

    def spring(self, bones, tip, stiff=6.0, drag=3.0, weight=9.0, flutter=0.0, solid=True):
        self.chains.append(dict(bones=list(bones), tip=np.asarray(tip, float) - self.pos(bones[-1]), stiff=stiff, drag=drag, weight=weight, flutter=flutter, solid=solid))

    def pos(self, name):
        return next(b[2] for b in self.bones if b[0] == name)

    def _skeleton(self):
        s = self.s
        ty, tr = s["thorax_y"], s["thorax_r"]
        self.neck_y = ty + tr[1] * 0.88
        self.waist_y = ty - tr[1] * 0.96
        self.head_c = vec(0, s["head_y"], s.get("head_z", 0.0))
        b = self.bone
        b("root", None, (0, 0, 0))
        b("hips", "root", (0, s["hip"][1] + 0.02, 0))
        b("chest", "hips", (0, self.waist_y, 0))
        b("neck", "chest", (0, self.neck_y, 0))
        b("head", "neck", (0, s["head_y"] - s["head_r"][1] * 0.88, s.get("head_z", 0.0) * 0.6))
        self._eye_frames()
        for side, sx in (("_r", 1), ("_l", -1)):
            m = vec(sx, 1, 1)
            ant = self._antenna_points()
            b("ant1" + side, "head", ant[0] * m)
            b("ant2" + side, "ant1" + side, ant[1] * m)
            b("ant3" + side, "ant2" + side, ant[2] * m)
            if not s["rank"]:
                b("eye" + side, "head", self.eye_c * m)
                b("lid_u" + side, "head", self.eye_c * m)
                b("lid_d" + side, "head", self.eye_c * m)
                b("brow" + side, "head", self.brow_c * m)
            if s["mandible"]:
                b("jaw" + side, "head", self._jaw_root() * m)
            sh = vec(*s["shoulder"])
            b("arm1" + side, "chest", sh * m)
            b("arm2" + side, "arm1" + side, (sh - [0, s["arm"][0], 0]) * m)
            b("hand" + side, "arm2" + side, (sh - [0, sum(s["arm"]), 0]) * m)
            if not s["rank"]:
                h, k = sh - [0, sum(s["arm"]), 0], s["hand"]
                b("fing1" + side, "hand" + side, (h + vec(0, -0.078, 0) * k) * m)
                b("fing2" + side, "fing1" + side, (h + vec(0, -0.120, 0) * k) * m)
                b("thumb" + side, "hand" + side, (h + vec(-0.010, -0.030, -0.040) * k) * m)
            sh = vec(*s["shoulder2"])
            b("low1" + side, "chest", sh * m)
            b("low2" + side, "low1" + side, (sh - [0, s["arm2"][0], 0]) * m)
            b("lowhand" + side, "low2" + side, (sh - [0, sum(s["arm2"]), 0]) * m)
            hp = vec(*s["hip"])
            b("leg1" + side, "hips", hp * m)
            b("leg2" + side, "leg1" + side, (hp - [0, s["leg"][0], 0]) * m)
            b("foot" + side, "leg2" + side, (hp - [0, sum(s["leg"]), 0]) * m)

    # -- colouring -------------------------------------------------------
    def paint(self, base, top=1.18, bottom=0.72):
        """Hand-painted shading: warm lift on top, deeper below, soft mottling."""
        def f(p, n):
            lift = smooth(-0.7, 0.9, n[:, 1])
            k = bottom + (top - bottom) * lift + 0.07 * noise(p, 14) + 0.04 * noise(p, 40, 3)
            c = base * k[:, None]
            c[:, 0] *= 1 + 0.05 * lift
            return c
        return f

    # -- torso -----------------------------------------------------------
    def torso_sdf(self):
        s = self.s
        ty, tr = s["thorax_y"], vec(*s["thorax_r"])
        gc, gr = vec(*s["gaster_c"]), vec(*s["gaster_r"])
        tilt = rot((1, 0, 0), s["gaster_tilt"])
        wr, wy, neck_y = s["waist"], self.waist_y, self.neck_y

        def f(p):
            t = p - vec(0, ty, 0)
            # Egg: broad at the shoulders' base, narrowing to the neck.
            widen = 1 + 0.10 * np.clip(-t[:, 1] / tr[1], -1, 1)
            q = t.copy()
            q[:, 0] /= widen
            d = ellipsoid(q, vec(0, 0, 0), tr) * 0.95
            d = groove(d, t[:, 1] - 0.045 + t[:, 2] * 0.5 - 1.2 * np.maximum(t[:, 2], 0), 0.005, 0.0030)
            d = union(d, capsule(p, vec(0, neck_y - 0.05, 0), self.pos("head") + [0, 0.02, 0], 0.046 * s["arm_r"] ** 0.5, 0.040 * s["arm_r"] ** 0.5), 0.035)
            g = (p - gc) @ tilt
            e = ellipsoid(g, vec(0, 0, 0), gr)
            e = union(e, ellipsoid(g, vec(0, 0, gr[2] * 0.55), gr * [0.62, 0.62, 0.62]), 0.08)
            for z in (0.02, 0.10, 0.165):
                line = g[:, 2] - (z * gr[2] / 0.222) + 0.9 * (g[:, 0] ** 2 + g[:, 1] ** 2)
                e = groove(e, line, 0.0065, 0.006)
            # The round front plate from the concept.
            plate = np.sqrt((g[:, 0] / 0.82) ** 2 + (g[:, 1] - gr[1] * 0.42) ** 2) - gr[1] * 0.72
            e = np.where(g[:, 2] < 0, groove(e, plate, 0.005, 0.0055), e)
            top = gc[1] + gr[1] * 0.9
            n = s["nodes"]
            for i in range(n):
                y = top + (wy - top) * (i + 0.5) / n
                e = union(e, ellipsoid(p, vec(0, y, 0.012), vec(wr * 1.15, max(wr * 0.8, (wy - top) * 0.6 / n), wr * 1.1)), 0.016)
            return union(d, e, 0.014)
        return f

    def _torso(self):
        s = self.s
        gc, gr, tr = vec(*s["gaster_c"]), vec(*s["gaster_r"]), s["thorax_r"]
        f = self.torso_sdf()
        w = max(gr[0], tr[0]) * 1.12 + 0.02
        lo = vec(-w, gc[1] - gr[1] * 1.3 - 0.02, min(gc[2] - gr[2] * 1.15, -tr[2]) - 0.03)
        hi = vec(w, self.pos("head")[1] + 0.03, gc[2] + gr[2] * 1.3 + 0.03)
        wy, ny = self.waist_y, self.neck_y

        def weights(v):
            up = smooth(wy - 0.035, wy + 0.02, v[:, 1])
            nk = smooth(ny - 0.02, ny + 0.03, v[:, 1])
            return [("hips", 1 - up), ("chest", up * (1 - nk)), ("neck", up * nk)]
        rank = s["rank"]
        self.body.append(sculpt(f, lo, hi, 0.0145 if rank else 0.0058, 1200 if rank else s.get("torso_tris", int(13000 * s["detail"])),
                                self.paint(self.shell), self.kind, weights, ao=0.07))

    # -- head ------------------------------------------------------------
    def _eye_frames(self):
        e, r = self.s["eye"], vec(*self.s["head_r"])
        c = vec(0, self.s["head_y"], self.s.get("head_z", 0.0))
        k = 1 - (e["x"] / r[0]) ** 2 - (e["y"] / r[1]) ** 2
        p = vec(e["x"], e["y"], -r[2] * np.sqrt(max(k, 0.05)))
        n = p / (r * r)
        n /= np.linalg.norm(n)
        self.eye_yaw = np.arctan2(n[0], -n[2]) * 0.92
        self.eye_pitch = np.arcsin(n[1]) * 0.6
        self.eye_rot = rot((0, 1, 0), -self.eye_yaw) @ rot((1, 0, 0), self.eye_pitch)
        fwd = self.eye_rot @ vec(0, 0, -1)
        self.eye_c = c + p - fwd * (e["r"] + 0.010)
        b = self.s["brow"]
        self.brow_c = c + vec(e["x"] * 1.02, e["y"] + b["y"], 0)
        k = 1 - (self.brow_c[0] / r[0]) ** 2 - ((self.brow_c[1] - c[1]) / r[1]) ** 2
        self.brow_c[2] = c[2] - r[2] * np.sqrt(max(k, 0.03))

    def head_sdf(self, carve=True):
        s = self.s
        c, r, m, e = self.head_c, vec(*s["head_r"]), s["muzzle"], s["eye"]

        def f(p):
            q = p.copy()
            q[:, 0] = np.abs(q[:, 0])
            d = ellipsoid(q, c, r)
            d = union(d, ellipsoid(q, c + vec(*m[:3]), vec(*m[3:])), 0.06)
            if s.get("nose", True):
                d = union(d, ellipsoid(q, c + vec(0, -0.018, m[2] - m[5] * 0.93), vec(0.034, 0.026, 0.024)), 0.045)
            for extra in s.get("head_extra", ()):
                d = extra(d, q, c)
            if carve and not s["rank"]:
                l = (q - self.eye_c) @ self.eye_rot
                v = l[:, 1] - e["slant"] * l[:, 0]
                b = np.where(v > 0, e["up"], e["dn"])
                rim = ((np.abs(l[:, 0]) / e["a"]) ** 2.3 + (np.abs(v) / b) ** 2.1) ** (1 / 2.2)
                hole = (rim - 1) * min(e["up"], e["dn"]) * 0.95
                # A raised soft rim, then the opening itself.
                d = d - 0.006 * np.exp(-((hole - 0.012) / 0.013) ** 2) * (l[:, 2] < 0)
                d = cut(d, np.maximum(hole, l[:, 2] + e["r"] * 0.45), 0.007)
            return d
        return f

    def on_head(self, x, y, offset, sdf=None):
        """Points on the front of the face at head-space x, y."""
        f = sdf or self.head_sdf(False)
        p = np.stack([x, y + self.head_c[1], np.full(len(x), self.head_c[2] - 0.45)], 1)
        for _ in range(40):
            p[:, 2] += np.clip(f(p), -0.03, 0.05) * 0.8
        n = gradient(f, p)
        n /= np.linalg.norm(n, axis=1, keepdims=True)
        return p + n * offset, n

    def _antenna_points(self):
        s = self.s
        r = s["head_r"]
        a = vec(r[0] * 0.30, s["head_y"] + r[1] * 0.90, s.get("head_z", 0.0) - 0.03)
        l = s["antenna"]
        d = s.get("ant_dir", ((0.10, 1, -0.02), (0.55, 1.0, -0.30), (0.95, 0.12, -0.45)))
        out = [a]
        for i in range(3):
            v = np.array(d[i], float)
            out.append(out[-1] + v / np.linalg.norm(v) * l[i])
        return out

    def _jaw_root(self):
        s = self.s
        return vec(s["head_r"][0] * 0.42, s["head_y"] - s["head_r"][1] * 0.62, s.get("head_z", 0.0) - s["head_r"][2] * 0.72)

    def _head(self):
        s, e = self.s, self.s["eye"]
        c, r = self.head_c, vec(*s["head_r"])
        f = self.head_sdf()
        rank = s["rank"]
        base = self.paint(self.face_col, 1.15, 0.72)

        def colour(p, n):
            col = base(p, n)
            q = p.copy()
            q[:, 0] = np.abs(q[:, 0])
            l = (q - self.eye_c) @ self.eye_rot
            ring = np.sqrt((l[:, 0] / e["a"]) ** 2 + (l[:, 1] / e["up"]) ** 2)
            col = mix(col, srgb(e["socket"]) if "socket" in e else self.dark * 0.8, smooth(1.12, 0.93, ring) * (l[:, 2] < 0))
            front = smooth(0.0, -r[2] * 0.95, p[:, 2] - c[2])
            col = col * (1 + 0.16 * front)[:, None]
            if "head_paint" in s:
                col = s["head_paint"](col, q - c, n)
            return col
        pad = s.get("head_pad", 0.05)
        lo, hi = c - r - pad, c + r + pad
        lo[1] -= 0.03
        self.body.append(sculpt(f, lo, hi, 0.013 if rank else 0.0050, 950 if rank else s.get("head_tris", int(15000 * s["detail"])), colour, self.kind, "head", ao=0.045))
        if "socket" in e:
            # Baked shade pools in the socket and reads as tired rings; keep it light on a bright face.
            part = self.body[-1]
            q = part.rest.copy()
            q[:, 0] = np.abs(q[:, 0])
            l = (q - self.eye_c) @ self.eye_rot
            near = smooth(1.75, 1.25, np.hypot(l[:, 0] / e["a"], l[:, 1] / e["up"])) * (l[:, 2] < 0)
            part.c[:, 3] = np.maximum(part.c[:, 3], 0.86 * near)
        # Antennae: thin stalks ending in a club, each a separate rounded segment.
        pts, k = self._antenna_points(), s["ant_r"]
        for a, b, bone, rad in ((0, 1, "ant1_r", (0.0100, 0.0095, 0.0095)), (1, 2, "ant2_r", (0.0105, 0.0095, 0.0105)), (2, 3, "ant3_r", (0.0105, 0.0125, 0.0185))):
            p = [pts[a], pts[a] * 0.5 + pts[b] * 0.5, pts[b]]
            if a == 2 and not rank:
                # The club is beaded, as on a real ant.
                u = np.linspace(0, 1, 22)
                bead = np.abs(np.sin(np.pi * np.clip(u * 5.2 + 0.5, 0, 5.7))) ** 0.35
                p = [pts[a] + (pts[b] - pts[a]) * x for x in u]
                rad = (0.0098 + 0.0088 * smooth(0.1, 0.85, u)) * (0.78 + 0.22 * bead)
            self.both(sweep(p, [x * k for x in rad], self.shell * 0.9, self.kind, bone, sides=5 if rank else 9, caps=not rank or a == 2))
        if s["mandible"]:
            self._mandibles()
        if rank:
            self._plain_face()
            return
        self._eye_parts()
        # Brows: thick at the inner third, tapering outwards.
        b = s["brow"]
        t = np.linspace(-1, 1, 7)
        x = self.brow_c[0] + t * b["len"]
        y = self.brow_c[1] - c[1] - b["drop"] * (t * 0.9 + 0.15) ** 2 - b.get("tilt", 0.0) * t
        p, _ = self.on_head(x, y, b["r"] * 0.25)
        rad = b["r"] * np.array([0.62, 0.95, 1.0, 0.95, 0.82, 0.62, 0.32])
        brow = sweep(list(p), list(rad), srgb(b["col"]), CLOTH if b.get("bushy") else HUSK, "brow_r", sides=10, up=(0, 0, 1),
                        bump=(lambda u, a: 0.14 * np.sin(u * 40 + a * 3)) if b.get("bushy") else None)
        brow.c[:, 3] = 0.8
        if b.get("bristle"):
            self._bristle_brow(b)
        else:
            self.both(brow)
        self._mouth()

    def _bristle_brow(self, b):
        """A low shell ridge set with stiff setae that sweep outwards: an ant's eyebrow, not a man's."""
        n = 17
        t = np.linspace(-1, 1, n)
        rng = np.random.default_rng(5)
        line = lambda t: (self.brow_c[0] + t * b["len"], self.brow_c[1] - self.head_c[1] - b["drop"] * (t * 0.9 + 0.15) ** 2 - b.get("tilt", 0.0) * t)
        p, nn = self.on_head(*line(t), 0.0)
        full = np.interp(t, (-1, -0.7, 0, 0.6, 1), (0.55, 1.0, 1.0, 0.75, 0.35))
        ridge = sweep(list(p - nn * 0.002), list(b["r"] * 0.62 * full), self.shell * 0.55, HUSK, "brow_r", sides=7, up=(0, 0, 1))
        ridge.c[:, 3] = 0.6
        self.both(ridge)
        for row, lift in ((-0.55, 0.30), (0.10, 0.55), (0.65, 0.85)):
            for i in range(n):
                k = full[i] * rng.uniform(0.82, 1.18)
                o = p[i] + nn[i] * b["r"] * 0.30 + vec(0, row * b["r"] * full[i] * 0.75, 0)
                d = vec(0.95 + 0.25 * t[i], lift - 0.30 * t[i] + rng.uniform(-0.12, 0.12), 0) + nn[i] * 0.34
                d /= np.linalg.norm(d)
                ln = 0.027 * k
                self.both(sweep([o, o + d * ln * 0.55, o + d * ln + vec(0.002, -0.0035, 0)], [0.0034 * k, 0.0026 * k, 0.0005], srgb(b["col"]) * rng.uniform(0.8, 1.7), HUSK, "brow_r", sides=3, caps=False))

    def both(self, part):
        self.body += [part, part.mirrored(lr)]

    def _eye_parts(self):
        s, e = self.s, self.s["eye"]
        R = e["r"]
        # Eyeball cap. UV holds angles in units of the eye radius so the shader can draw the iris.
        nr, ns = (12, 34) if "lower_arc" in e else (9, 20)
        th = np.linspace(0, 0.98, nr)
        v, uv = [], []
        for t in th:
            for j in range(ns + 1):
                a = 2 * np.pi * j / ns
                v.append((np.sin(t) * np.cos(a), np.sin(t) * np.sin(a), -np.cos(t)))
                uv.append((t * np.cos(a) * R, t * np.sin(a) * R))
        v = np.array(v)
        f = []
        w = ns + 1
        for i in range(nr - 1):
            for j in range(ns):
                a, b = i * w + j, i * w + j + 1
                f += [(a, b, a + w), (b, b + w, a + w)]
        for side, sx in (("_r", 1), ("_l", -1)):
            Q = self.eye_rot if sx > 0 else np.diag([-1, 1, 1]) @ self.eye_rot @ np.diag([-1, 1, 1])
            p = Part(v * R, f, v, srgb(e["iris"]), 0, "eye" + side)
            p.uv = np.array(uv)
            p.c[:, 3] = 1.0 if sx > 0 else 0.0  # tells the shader which way is outwards
            p.move(Q, self.eye_c * [sx, 1, 1])
            self.eyes.append(p)
        lid_col = self.face_col * 0.80

        def lid(edge, span, rr, upper):
            az = np.linspace(-0.88, 0.88, 25 if "lower_arc" in e else 13)
            el = np.linspace(0, 1, 6)
            A, E = np.meshgrid(az, el, indexing="ij")
            sgn = 1 if upper else -1
            base = edge - sgn * (0.30 if upper else e.get("lower_arc", 0.24)) * A ** 2 + e["slant"] * A
            ang = base + sgn * E * span
            rad = rr + 0.0035 * np.exp(-(E * span / 0.045) ** 2) - (0.024 if upper else 0.010) * E ** 2
            p = np.stack([np.sin(A) * np.cos(ang), np.sin(ang), -np.cos(A) * np.cos(ang)], -1) * rad[..., None]
            # Fold the lash edge back towards the eyeball so the lid has thickness.
            tuck = p[:, :1] * ((R - 0.004) / rad[:, :1, None])
            p = np.concatenate([tuck, p], 1)
            m = p.shape[1]
            fs = []
            for i in range(len(az) - 1):
                for j in range(m - 1):
                    a, b = i * m + j, i * m + j + 1
                    q = [(a, a + m, b), (b, a + m, b + m)]
                    fs += [t[::-1] for t in q] if upper else q
            fs = np.array(fs)
            v2 = p.reshape(-1, 3)
            nn = grid_normals(v2, fs)
            if (nn * v2).sum() < 0:
                fs, nn = fs[:, ::-1], -nn
            col = np.tile(lid_col, (len(v2), 1))
            col[np.arange(len(v2)) % m <= 1] = self.dark * 0.6
            if not upper and "lower_arc" in e:
                col[np.arange(len(v2)) % m <= 1] = self.face_col * 0.62
            return Part(v2, fs, nn, col, self.kind, "lid_u_r" if upper else "lid_d_r").move(self.eye_rot, self.eye_c)
        self.lid_up, self.lid_dn = np.arcsin(e["up"] / R) - 0.05, -np.arcsin(e["dn"] / R)
        self.both(lid(self.lid_up, 0.66, R + 0.0045, True))
        self.both(lid(self.lid_dn, 0.45, R + 0.0030, False))
        # A rolled margin closes the socket, whatever the head mesh does beneath it.
        t = np.linspace(0, 2 * np.pi, 41)
        k = lambda v: np.sign(v) * np.abs(v) ** 0.90
        x = e["a"] * 0.985 * k(np.cos(t))
        y = np.where(np.sin(t) > 0, e["up"], e["dn"]) * 1.02 * k(np.sin(t)) + e["slant"] * x
        rr = R + 0.0050
        rim = np.stack([x, y, -np.sqrt(np.maximum(rr * rr - x * x - y * y, 1e-5))], 1)
        thick = np.where(np.sin(t) > 0, 0.0062, 0.0050) * e.get("rim", 1.0)
        part = sweep(rim, thick, self.face_col * e.get("rim_shade", 0.40), HUSK, "head", sides=7, caps=False)
        part.c[:, 3] = 0.6
        self.both(part.move(self.eye_rot, self.eye_c))

    def _mouth(self):
        m, c = self.s["mouth"], self.head_c
        f0 = self.head_sdf(False)
        nu, nv = (39, 9) if "lower_arc" in self.s["eye"] else (25, 7)
        S, T = [a.ravel() for a in np.meshgrid(np.linspace(-1, 1, nu), np.linspace(-1, 1, nv), indexing="ij")]

        def shape(w=1.0, curve=1.0, up=0.0, dn=0.0, dy=0.0, skew=0.0, s=S, t=T, off=0.0022, grow=0.0):
            arch = np.sqrt(np.clip(1 - s ** 2, 0, 1))
            thick = 0.0036 * (1 - 0.75 * s ** 2) + 0.0002
            # Dimples: the line hooks up a little at each corner. A resting smirk lifts one side.
            y = m["y"] + dy + m["curve"] * curve * (np.abs(s) ** 2.2) + (skew + m.get("smirk", 0.0) * max(curve, 0.0)) * s
            y = y + np.where(t > 0, t * (thick + grow + up * arch), t * (thick + grow + dn * arch))
            return self.on_head(s * (m["w"] * w + grow), y, off, f0)[0]
        fs = []
        for i in range(nu - 1):
            for j in range(nv - 1):
                a, b = i * nv + j, i * nv + j + 1
                fs += [(a, b, a + nv), (b, b + nv, a + nv)]
        fs = np.array(fs)
        # Lips: a rolled clay edge that follows the opening.
        nl, nr = 36, 6
        th = np.linspace(0, 2 * np.pi, nl + 1)
        ls, lt = np.cos(th), np.where(np.sin(th) >= 0, 1.0, -1.0)
        lr_ = m.get("lip", 0.0052)

        def lips(**kw):
            ring = shape(s=ls, t=lt, off=0.0005, grow=lr_ * 0.55, **kw)
            ring[-1] = ring[0]
            # Corners: collapse top and bottom rows together smoothly.
            tan = np.roll(ring[:-1], -1, 0) - np.roll(ring[:-1], 1, 0)
            tan = np.concatenate([tan, tan[:1]])
            tan /= np.maximum(np.linalg.norm(tan, axis=1, keepdims=True), 1e-9)
            nn = np.stack([ls * 0, ls * 0, -np.ones(nl + 1)], 1)
            x = np.cross(tan, nn)
            x /= np.maximum(np.linalg.norm(x, axis=1, keepdims=True), 1e-9)
            a = np.linspace(0, 2 * np.pi, nr + 1)
            rr = lr_ * (0.55 + 0.45 * np.sqrt(np.clip(1 - ls ** 2, 0, 1)))
            return (ring[:, None] + (x[:, None] * np.cos(a)[None, :, None] + nn[:, None] * np.sin(a)[None, :, None] * 0.7) * rr[:, None, None]).reshape(-1, 3)
        lf = []
        for i in range(nl):
            for j in range(nr):
                a, b = i * (nr + 1) + j, i * (nr + 1) + j + 1
                lf += [(a, b, a + nr + 1), (b, b + nr + 1, a + nr + 1)]
        lf = np.array(lf)

        def normals(v, f, flip):
            n = grid_normals(v, f)
            return -n if flip else n
        base, lbase = shape(), lips()
        flip = grid_normals(base, fs)[:, 2].sum() > 0
        ln = grid_normals(lbase, lf)
        lflip = ((lbase - np.repeat(lbase.reshape(nl + 1, nr + 1, 3)[:, :-1].mean(1), nr + 1, 0)) * ln).sum() < 0
        p1 = Part(base, fs[:, ::-1] if flip else fs, normals(base, fs, flip), srgb("#120a09"), 0, "head")
        p1.uv = np.stack([S, T], 1)
        lipcol = m.get("lip_col")
        p2 = Part(lbase, lf[:, ::-1] if lflip else lf, normals(lbase, lf, lflip), srgb(lipcol) if lipcol else self.face_col * 0.92, 1, "head")
        self.mouth = [p1, p2]
        unit = lambda n: n / np.maximum(np.linalg.norm(n, axis=1, keepdims=True), 1e-9)
        n1, n2 = unit(normals(base, fs, flip)), unit(normals(lbase, lf, lflip))
        for name, kw in dict(smile=dict(w=1.16, curve=1.8, dn=0.004, dy=-0.004), frown=dict(w=0.86, curve=-0.80, dy=0.012),
                             open=dict(w=0.95, curve=0.7, up=0.012, dn=0.052, dy=0.004), ooh=dict(w=0.42, curve=0.1, up=0.026, dn=0.032),
                             grit=dict(w=0.98, curve=-0.45, up=0.012, dn=0.015, dy=0.006)).items():
            if name == "grit" and m.get("snarl"):
                kw.update(curve=1.1, up=0.010, dn=0.009, skew=0.005)
            t, u = shape(**kw), lips(**kw)
            self.morphs[name] = (np.concatenate([t - base, u - lbase]), np.concatenate([unit(normals(t, fs, flip)) - n1, unit(normals(u, lf, lflip)) - n2]))

    def _plain_face(self):
        """Rank and file: painted eyes and a stern brow, no moving lids."""
        e = self.s["eye"]
        for side, sx in (("_r", 1), ("_l", -1)):
            Q = self.eye_rot if sx > 0 else np.diag([-1, 1, 1]) @ self.eye_rot @ np.diag([-1, 1, 1])
            v = [(0, 0)] + [(np.cos(a), np.sin(a)) for a in np.linspace(0, 2 * np.pi, 13)[:-1]]
            v = np.array(v) * [e["a"] * 0.88, 1]
            v[:, 1] *= np.where(v[:, 1] > 0, e["up"] * 0.8, e["dn"])
            z = -np.sqrt(e["r"] ** 2 - (v ** 2).sum(1))
            p3 = np.column_stack([v, z])
            f = [(0, i, i % 12 + 1) for i in range(1, 13)]
            p = Part(p3, np.array(f)[:, ::-1], p3, srgb(e["iris"]), 0, "head")
            p.uv = v.copy()
            p.move(Q, self.eye_c * [sx, 1, 1])
            p.v += p.n * 0.013
            self.eyes.append(p)
        b = self.s["brow"]
        t = np.linspace(-1, 1, 4)
        p, _ = self.on_head(self.brow_c[0] + t * b["len"], self.brow_c[1] - self.head_c[1] - 0.012 + 0.012 * t, 0.002)
        self.both(sweep(list(p), [b["r"] * k for k in (0.8, 1.1, 0.9, 0.4)], srgb(b["col"]), self.kind, "head", sides=5, caps=False))

    def _mandibles(self):
        k, root, rank = self.s["mandible"], self._jaw_root(), self.s["rank"]
        n = 5 if rank else 9
        t = np.linspace(0, 1, n)
        wide = self.s.get("mandible_open", 0.35)
        p = [root + vec(wide * k * np.sin(x * 2.4) * 0.55, -0.03 * k * np.sin(x * 3), -k * x) for x in t]
        rad = (0.020 * (1 - 0.55 * t) + 0.010 * np.sin(np.minimum(t * 5, np.pi))) * self.s.get("mandible_r", 1.0)
        col = srgb(self.s.get("mandible_col", self.s["dark"]))
        cols = lambda q: q
        self.both(sweep(p, list(rad), col, self.kind, "jaw_r", sides=6 if rank else 8, squash=(1.0, 0.75)))
        tip = p[-1]
        self.both(sweep([tip, tip + vec(-0.032, 0.0, -0.004), tip + vec(-0.05, 0, 0.006)], [rad[-1], 0.008, 0.002], col * 0.7, self.kind, "jaw_r", sides=5))
        if not rank:
            for x in (0.35, 0.5, 0.65, 0.8):
                q = root + vec(wide * k * np.sin(x * 2.4) * 0.55, -0.03 * k * np.sin(x * 3), -k * x)
                self.both(sweep([q, q + vec(-0.026, 0, 0)], [0.007, 0.0015], col * 0.8, self.kind, "jaw_r", sides=5))

    # -- limbs -----------------------------------------------------------
    def seg(self, a, b, r, bone, shade=1.0):
        """One hard-shelled limb segment, swelling and rounded where it meets the next."""
        rank = self.s["rank"]
        t = np.array((0, 0.06, 0.14, 0.26, 0.40, 0.56, 0.72, 0.86, 1)) if not rank else np.array((0, 0.5, 1))
        r = np.interp(t, (0, 0.12, 0.5, 0.86, 1), r) if not rank else (r[0], r[2], r[4])
        if not rank:
            r[1:-1] = (r[:-2] + 2 * r[1:-1] + r[2:]) / 4
        pts = [a + (b - a) * x for x in t]
        c = self.shell * shade
        part = sweep(pts, r, c, self.kind, bone, sides=6 if rank else 12)
        v = (part.v - a) @ (b - a) / ((b - a) @ (b - a))
        part.c[:, :3] *= (1 + 0.10 * noise(part.v, 30, 5))[:, None]
        part.c[:, 3] = 0.45 + 0.55 * smooth(-0.06, 0.12, v) * smooth(1.10, 0.95, v)
        self.both(part)

    def plated(self, a, b, prof, bone, spines=(), deep=1.12):
        """A limb like a real ant's: swollen where the muscle sits, narrow at the hinge, a lipped collar over the next joint."""
        t, r = np.array(prof, float).T
        u = np.unique(np.concatenate([np.linspace(0, 1, 13), t]))
        rr = np.interp(u, t, r)
        part = sweep([a + (b - a) * x for x in u], rr, self.shell, self.kind, bone, sides=16, squash=(1.0, deep))
        v = (part.v - a) @ (b - a) / ((b - a) @ (b - a))
        part.c[:, :3] *= (1 + 0.10 * noise(part.v, 30, 5))[:, None]
        # Rubbed lighter along the outer edge and on every raised lip.
        worn = 0.40 * smooth(0.35, 1.0, part.n[:, 0]) * smooth(0.05, 0.25, v)
        for x, y in prof[1:-1]:
            if y > np.interp(x - 0.07, t, r) + 0.004:
                worn = np.maximum(worn, 0.75 * np.exp(-((v - x) / 0.035) ** 2))
        part.c[:, :3] = mix(part.c[:, :3], srgb(self.s.get("worn", "#857a74")), worn)
        part.c[:, 3] = 0.40 + 0.60 * smooth(-0.06, 0.12, v) * smooth(1.10, 0.97, v)
        self.both(part)
        for x, side, back, ln in spines if self.s.get("setae", True) else ():
            o = np.array([side, 0, back], float)
            o /= np.linalg.norm(o)
            base = a + (b - a) * x + o * np.interp(x, t, r) * 0.9
            tip = base + (o * 0.8 + (b - a) / np.linalg.norm(b - a) * 0.6) * ln
            self.both(sweep([base, tip], [0.0036, 0.0008], srgb("#17110e"), HUSK, bone, sides=4, caps=False))

    def _limbs(self):
        s = self.s
        if "plates" in s:
            pl = s["plates"]
            for pre, sh, ln, hand, k in (("arm", "shoulder", "arm", "hand", 1.0), ("low", "shoulder2", "arm2", "lowhand", 0.88)):
                a = vec(*s[sh])
                b, c = a - [0, s[ln][0], 0], a - [0, sum(s[ln]), 0]
                self.plated(a, b - [0, 0.006, 0], [(t, r * k) for t, r in pl["arm1"]], pre + "1_r", ((0.45, 0.4, 1, 0.030), (0.66, 0.5, 1, 0.026)))
                self.plated(b, c + [0, 0.004, 0], [(t, r * k) for t, r in pl["arm2"]], pre + "2_r", () if pre == "arm" else ((0.35, 0.4, 1, 0.026), (0.6, 0.4, 1, 0.024)))
                self._hand(c, hand, k ** 0.5 * s["hand"] * (1.0 if pre == "arm" else 0.80))
            hp = vec(*s["hip"])
            kn, an = hp - [0, s["leg"][0], 0], hp - [0, sum(s["leg"]), 0]
            self.plated(hp, kn - [0, 0.008, 0], pl["leg1"], "leg1_r", ((0.50, 0.5, 1, 0.034), (0.66, 0.6, 1, 0.030), (0.80, 0.6, 1, 0.026)), 1.20)
            self.plated(kn, an, pl["leg2"], "leg2_r", ((0.18, 0.35, 1, 0.038), (0.33, 0.35, 1, 0.036), (0.48, 0.35, 1, 0.032), (0.62, 0.35, 1, 0.028)))
            self._claw_foot(an, s["ankle"], s["foot"])
            return
        for pre, sh, ln, hand, k in (("arm", "shoulder", "arm", "hand", 1.0), ("low", "shoulder2", "arm2", "lowhand", 0.88)):
            k *= s["arm_r"]
            a = vec(*s[sh])
            b, c = a - [0, s[ln][0], 0], a - [0, sum(s[ln]), 0]
            self.seg(a, b, np.array(s["limbs"]["arm1"]) * k, pre + "1_r")
            self.seg(b, c + [0, 0.004, 0], np.array(s["limbs"]["arm2"]) * k, pre + "2_r")
            self._hand(c, hand, k ** 0.5 * s["hand"] * (1.0 if pre == "arm" else 0.80))
        hp = vec(*s["hip"])
        kn, an = hp - [0, s["leg"][0], 0], hp - [0, sum(s["leg"]), 0]
        k = s["leg_r"]
        self.seg(hp, kn + [0, 0.016, 0], np.array(s["limbs"]["leg1"]) * k, "leg1_r")
        self.seg(kn - [0, 0.004, 0], an, np.array(s["limbs"]["leg2"]) * k, "leg2_r")
        fk = s["foot"]
        if not s["rank"]:
            self._claw_foot(an, s["ankle"], fk)
            return
        r = vec(0.046, 0.044, 0.094) * fk
        ankle = s["ankle"]
        foot = blob(vec(0, 0, 0), r, self.shell * 0.95, self.kind, "foot_r", *((8, 5) if s["rank"] else (18, 12)))
        # Slipper shape: flat sole, higher at the heel.
        z = foot.v[:, 2] / r[2]
        foot.v[:, 1] *= 1 + 0.18 * z
        foot.v[:, 0] *= 1 - 0.14 * z
        foot.v[:, 1] = np.maximum(foot.v[:, 1], -0.026 * fk)
        foot.n = grid_normals(foot.v, foot.f)
        foot.n /= np.maximum(np.linalg.norm(foot.n, axis=1, keepdims=True), 1e-9)
        foot.c[:, 3] = 0.45 + 0.55 * smooth(-0.03, 0.02, foot.v[:, 1])
        foot.move(None, vec(hp[0] + 0.004, an[1] - ankle + 0.026 * fk, hp[2] - 0.046 * fk))
        self.both(foot)

    def _claw_foot(self, an, ankle, k):
        """Two splayed toes and a heel spur, pressed flat where they bear his weight; each toe ends in a claw."""
        toe = np.array(self.s.get("toe", (0.034, 0.108)))

        def f(p):
            q = (p - an) / k
            g = q[:, 1] + ankle / k
            d = capsule(q, vec(0, 0.004, 0.002), vec(0, 0.034 - ankle / k, -0.012), 0.0195, 0.0270)
            for sx, ln in ((1, 0.92), (-1, 1.0)):
                a = vec(0.010 * sx, 0.026 - ankle / k, -0.018)
                b = vec(toe[0] * sx, 0.0200 - ankle / k, -toe[1] * ln * 0.62)
                c = vec(toe[0] * 1.12 * sx, 0.0165 - ankle / k, -toe[1] * ln)
                d = union(d, np.minimum(capsule(q, a, b, 0.0245, 0.0215), capsule(q, b, c, 0.0225, 0.0160)), 0.010)
                # A knuckle crease across each toe.
                d = groove(d, np.where(q[:, 0] * sx > 0.006, np.linalg.norm(q - b, axis=1) - 0.024, 1), 0.0035, 0.0030)
            d = union(d, capsule(q, vec(0, 0.022 - ankle / k, 0.010), vec(0, 0.014 - ankle / k, 0.052), 0.0215, 0.0130), 0.014)
            d = d * k + 0.0012 * noise(p, 40, 6)
            # Flat sole with a soft bulge where the clay spreads under him.
            d = d - 0.0035 * np.exp(-(g / 0.010) ** 2)
            return -union(-d, g * k, 0.004)

        def tint(p, n):
            low = smooth(0.030, 0.0, p[:, 1] - an[1] + ankle)
            return mix(self.shell * (0.92 + 0.10 * noise(p, 30, 2))[:, None], self.s.get("dust", srgb("#6b5140")), low * 0.45)
        lo, hi = an + vec(-0.075 * k, -ankle - 0.012, -0.150 * k), an + vec(0.075 * k, 0.035 * k, 0.085 * k)
        foot = sculpt(f, lo, hi, 0.0062, 850, tint, self.kind, "foot_r", ao=0.03)
        self.both(foot)
        horn = srgb(self.s.get("claw", "#1a1210"))
        for sx, ln in ((1, 0.92), (-1, 1.0)):
            c = an + vec(toe[0] * 1.12 * sx * k, 0.0175 * k - ankle, -toe[1] * ln * k)
            self.both(sweep([c + vec(0, 0.001, 0.010) * k, c + vec(0.002 * sx, 0.007, -0.016) * k, c + vec(0.004 * sx, 0.000, -0.034) * k, c + vec(0.005 * sx, -0.0145, -0.044) * k],
                            [0.0125 * k, 0.0115 * k, 0.0070 * k, 0.0012 * k], horn, GLOSS, "foot_r", sides=8))

    def _hand(self, w, bone, k):
        """Chunky mitten hand. Hanging pose: fingers down, palm facing the body, thumb forward."""
        s = self.s
        side = "_r"
        col, kind = self.shell * 0.95, self.kind
        if s["rank"]:
            self.both(blob(w + vec(0, -0.05, 0) * k, vec(0.040, 0.054, 0.046) * k, col, kind, bone + side, 8, 6))
            return
        upper = bone == "hand"
        palm = blob(w + vec(0, -0.043, 0) * k, vec(0.031, 0.052, 0.054) * k, col, kind, bone + side, 14, 9)
        self.both(palm)
        n1, n2 = ("fing1_r", "fing2_r") if upper else (bone + side, bone + side)
        curl = rot((0, 0, 1), 0) if upper else None
        for i, z in enumerate((-0.036, 0.0, 0.036)):
            r = (0.0205, 0.0215, 0.0195)[i] * k
            a = vec(0.003, -0.076, z) * k
            b = vec(0.0, -0.120, z * 1.02) * k
            c = vec(-0.004, -0.160 + 0.006 * abs(i - 1), z * 0.98) * k
            if not upper:
                # Permanently half-curled.
                b = a + vec(-0.018, -0.036, 0) * k
                c = b + vec(-0.034, -0.004, 0) * k
            for p, q, bn, r0, r1 in ((a, b, n1, 0.95, 1.0), (b, c, n2, 1.0, 0.86)):
                part = sweep([w + p, w + (p + q) / 2, w + q], [r * r0, r, r * r1], col, kind, bn, sides=8)
                part.c[:, 3] = 0.78
                self.both(part)
        th = [vec(-0.008, -0.026, -0.040), vec(-0.016, -0.056, -0.066), vec(-0.026, -0.090, -0.072)]
        self.both(sweep([w + p * k for p in th], [0.020 * k, 0.0205 * k, 0.0175 * k], col, kind, "thumb_r" if upper else bone + side, sides=8))
