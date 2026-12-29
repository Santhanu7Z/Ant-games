"""Mint: a dark enamelled tin toy, chipped, wound tight; jaws locked open, war paint, a jacket of beetle shell."""
import numpy as np
from sculpt import *
from body import Body, spec
from craft import *
from leads.pip import chain_weights

TIN, PAINT, INK = srgb("#8a8f92"), srgb("#58e0a6"), srgb("#15211f")
BEETLE, BANDAGE, SASH = srgb("#0f5a49"), srgb("#bfb194"), srgb("#2f9a5c")


class Mint(Body):
    skin = "tin"
    style = dict(low="hips", left="hip", idle_len=2.3, lean=11, energy=1.5, stride=0.94, tempo=1.22, sway=0.8, bob=1.2, swing=1.2, twitch=1.0, width=0.026, toe=16,
                 stand={"+hips": (0.016, -0.060, 0.020), "+hips_r": (-4, -14, 4), "+chest": (-8, 8, -3), "+neck": (4, 2, 0), "+head": (3, 6, 7),
                        "low_r": (0.42, -0.62, -0.24), "low_r_f": (0.1, -1, -0.3), "low_r_n": (-1, 0, 0.1), "low_r_p": (1, 0, 0.6),
                        "arm_r": (0.42, -0.50, -0.42), "arm_r_f": (-0.35, 0.55, -0.75), "arm_r_n": (-0.75, 0.10, 0.60), "arm_r_p": (1, -0.4, 0.4), "grip_r": 0.55,
                        "foot_r": (0.060, 0, 0.105), "foot_r_a": (-14, -26), "foot_l": (0.075, 0, -0.115), "foot_l_a": (0, -4)})

    def __init__(self):
        super().__init__(spec(scale=1.23, detail=0.66, torso_tris=8000, head_tris=12000, head_pad=0.10, nose=False,
            head_y=1.330, head_r=(0.190, 0.126, 0.148), muzzle=(0.0, -0.062, -0.052, 0.112, 0.072, 0.118),
            thorax_y=0.970, thorax_r=(0.112, 0.146, 0.088), waist=0.024, shoulder=(0.112, 1.045, 0.004), shoulder2=(0.088, 0.930, -0.004),
            gaster_c=(0.0, 0.735, 0.100), gaster_r=(0.098, 0.102, 0.240), gaster_tilt=-0.30,
            hip=(0.070, 0.755, -0.010), leg=(0.352, 0.338), arm=(0.196, 0.192), arm2=(0.152, 0.150), hand=1.04, foot=1.02,
            worn="#a9adb0", setae=True,
            plates=dict(arm1=((0, 0.0170), (0.12, 0.0220), (0.36, 0.0250), (0.66, 0.0165), (0.84, 0.0140), (0.93, 0.0215), (1, 0.0175)),
                        arm2=((0, 0.0150), (0.07, 0.0190), (0.24, 0.0225), (0.55, 0.0170), (1, 0.0145)),
                        leg1=((0, 0.0220), (0.10, 0.0330), (0.34, 0.0440), (0.68, 0.0265), (0.84, 0.0185), (0.93, 0.0295), (1, 0.0225)),
                        leg2=((0, 0.0190), (0.06, 0.0240), (0.20, 0.0300), (0.50, 0.0205), (0.80, 0.0160), (1, 0.0155))),
            eye=dict(x=0.092, y=0.006, r=0.132, a=0.066, up=0.045, dn=0.031, slant=0.30, iris="#58e0a6", white="#eef2e0", lid=0.06, scowl=0.10, cock=0.016, iris_size=0.034, socket="#17302b", rim_shade=0.55),
            brow=dict(r=0.0085, len=0.054, y=0.068, drop=0.008, tilt=-0.016, col="#58e0a6"),
            mouth=dict(y=-0.076, w=0.058, curve=0.016, smirk=0.013, lip=0.0046, lip_col="#4a5a57"),
            mandible=0.10,
            antenna=(0.120, 0.150, 0.150), ant_dir=((0.30, 1, 0.45), (0.45, 0.70, 0.95), (0.60, 0.30, 0.90)), ant_r=0.92, claw="#58e0a6",
            shell="#26302f", face="#2c3837", dark="#0f1716", accent="#58e0a6"))
        self.hair = self._trigger()
        self._jacket()
        self._sash()
        self._extras()

    # -- sculpt ----------------------------------------------------------
    def chest_sdf(self, grow=0.0):
        ny, head = self.neck_y, self.pos("head")

        def f(p):
            q = p.copy()
            q[:, 0] = np.abs(q[:, 0])
            d = ellipsoid(q, vec(0, 1.018, 0.002), vec(0.114, 0.084, 0.082) + grow)
            d = union(d, ellipsoid(q, vec(0.096, 1.046, 0.004), vec(0.038, 0.037, 0.042) + grow), 0.024)
            d = union(d, ellipsoid(q, vec(0, 0.892, 0.004), vec(0.054, 0.110, 0.050) + grow), 0.032)
            return union(d, capsule(p, vec(0, ny - 0.05, 0), head + [0, 0.02, 0], 0.034 + grow, 0.032 + grow), 0.026)
        return f

    def torso_sdf(self):
        chest, gc, tilt = self.chest_sdf(), vec(*self.s["gaster_c"]), rot((1, 0, 0), self.s["gaster_tilt"])

        def f(p):
            d = chest(p)
            for y in (0.940, 0.905, 0.870):
                d = groove(d, np.where(p[:, 1] < 0.96, p[:, 1] - y - 0.3 * np.abs(p[:, 0]), 1), 0.0045, 0.006)
            g = (p - gc) @ tilt
            g[:, 1] -= 0.9 * np.maximum(g[:, 2], 0) ** 2
            t = np.where(g[:, 2] < 0, -g[:, 2] / 0.115, g[:, 2] / 0.300)
            rad = np.hypot(g[:, 0], g[:, 1])
            e = np.where(t < 1, (rad - 0.100 * np.clip(1 - np.clip(t, 0, 1) ** 2, 0, 1) ** 0.68) * 0.82, 9.0)
            e = np.minimum(e, np.linalg.norm(g - [0, 0, 0.300], axis=1))
            e = np.where(g[:, 2] < 0, ellipsoid(g, vec(0, 0, 0), vec(0.098, 0.100, 0.115)), e)
            # Pressed tin: rolled seams between the plates, and one folded lengthwise where the halves meet.
            for z in (0.000, 0.066, 0.132, 0.196):
                e = e - 0.0050 * np.exp(-((g[:, 2] - z) / 0.0060) ** 2) + 0.0040 * np.exp(-((g[:, 2] - z - 0.012) / 0.0050) ** 2)
            e = e - 0.0040 * np.exp(-(g[:, 1] / 0.0055) ** 2) * (np.abs(g[:, 0]) > 0.02)
            return union(union(d, ellipsoid(p, vec(0, 0.828, 0.022), vec(0.034, 0.024, 0.036)), 0.010), e, 0.012)
        return f

    def head_sdf(self, carve=True):
        base, c = super().head_sdf(carve), self.head_c

        def f(p):
            q = p - c
            a = np.abs(q * [1, 0, 0]) + q * [0, 1, 1]
            d = base(p)
            # A hammer seen from above: wide flat bar in front, narrow handle of a skull behind, notched at the nape.
            d = union(d, ellipsoid(a, vec(0.118, 0.020, -0.030), vec(0.094, 0.066, 0.092)), 0.035)
            d = union(d, ellipsoid(a, vec(0.050, 0.020, 0.110), vec(0.074, 0.082, 0.130)), 0.040)
            d = d + 0.022 * np.exp(-(a[:, 0] / 0.026) ** 2) * smooth(0.10, 0.20, q[:, 2])
            top = q[:, 1] - 0.112 - 0.10 * np.maximum(-q[:, 2], 0)
            d = -union(-d, -top, 0.030)
            d = union(d, capsule(a, vec(0.024, 0.056, -0.142), vec(0.168, 0.058, -0.072), 0.010, 0.007), 0.022)
            # Housing of the jaw hinge under each cheek.
            d = union(d, ellipsoid(a, vec(0.120, -0.064, -0.086), vec(0.044, 0.036, 0.046)), 0.022)
            d = groove(d, np.where(q[:, 1] > 0.04, a[:, 0] - 0.012 - 0.18 * np.maximum(q[:, 2] + 0.10, 0), 1), 0.0040, 0.0045)
            d = d - 0.0036 * np.exp(-((q[:, 2] - 0.030 + 0.2 * q[:, 1]) / 0.0050) ** 2) * (a[:, 0] > 0.05)
            return d
        return f

    def paint(self, base, top=1.18, bottom=0.72):
        g, c = super().paint(base, 1.14, 0.80), self.head_c

        def f(p, n):
            col = g(p, n)
            q = p - c
            a = np.abs(q * [1, 0, 0]) + q * [0, 1, 1]
            # War paint: a bar across both eyes, broken over the nose, and three claw strokes on the abdomen.
            rough = 0.0050 * noise(p, 60, 2) + 0.0035 * noise(p, 150, 6)
            bar = smooth(0.0030, -0.0030, np.abs(q[:, 1] - 0.004 - 0.22 * (a[:, 0] - 0.09)) - 0.024 - 0.10 * np.maximum(a[:, 0] - 0.10, 0) + rough) * (a[:, 0] > 0.024) * (a[:, 0] > 0.140)
            under = smooth(0.0030, -0.0030, capsule(a, vec(0.052, -0.042, -0.150), vec(0.128, -0.026, -0.110), 0.0075, 0.0040) + rough)
            crown = smooth(0.0030, -0.0030, np.abs(q[:, 0] - 0.030) - 0.012 + rough) * (q[:, 1] > 0.06) * (q[:, 2] > -0.12)
            h = (p - vec(*self.s["gaster_c"])) @ rot((1, 0, 0), self.s["gaster_tilt"])
            claw = np.zeros(len(p))
            for k in range(3):
                claw = np.maximum(claw, smooth(0.0030, -0.0030, np.abs(h[:, 2] - 0.060 - 0.040 * k - 0.6 * h[:, 1]) - 0.0085 + rough) * (h[:, 1] > -0.01) * (p[:, 1] < 0.92) * (h[:, 2] > 0.01))
            col = mix(col, PAINT, np.clip(bar + under + crown + claw, 0, 1) * 0.92)
            # Enamel chipped to bare tin, a rusty halo round each chip.
            e = noise(p, 13, 4) + 0.6 * noise(p, 34, 8)
            col = mix(col, srgb("#5a3320"), smooth(0.72, 0.80, e) * 0.8)
            return mix(col, TIN, smooth(0.80, 0.84, e))
        return f

    def _mandibles(self):
        """The trap: two long bars cocked straight out to the sides, teeth at the ends, clear of the face."""
        c = self.head_c
        a = c + vec(0.128, -0.072, -0.116)
        t = np.linspace(0, 1, 14)
        pts = np.stack([a[0] + 0.330 * t, a[1] + 0.030 * np.sin(np.pi * t) - 0.008 * t, a[2] - 0.020 * np.sin(np.pi * t) - 0.050 * t ** 3], 1)
        rad = np.interp(t, (0, 0.10, 0.5, 0.85, 1), (0.0250, 0.0265, 0.0185, 0.0170, 0.0130))
        part = sweep(list(pts), list(rad), self.shell * 0.9, self.kind, "jaw_r", sides=12, up=(0, 1, 0), squash=(0.80, 1.15))
        reach = np.repeat(np.concatenate([[0] * 3, t, [1] * 3]), 13)[:len(part.v)]
        part.c[:, :3] = mix(part.c[:, :3], PAINT, smooth(0.62, 0.66, reach) * smooth(0.80, 0.76, reach) * 0.9)
        self.both(part)
        # Two hooked teeth, and a row of small ones along the leading edge.
        for d, ln, r in ((vec(0.10, 0.10, -1.0), 0.090, 0.0150), (vec(0.42, -0.35, -0.90), 0.062, 0.0110)):
            d = d / np.linalg.norm(d)
            o = pts[-1]
            self.both(sweep([o - d * 0.010, o + d * ln * 0.5, o + d * ln + vec(-0.022, 0, 0)], [r, r * 0.75, 0.0010], srgb("#d6dbd2"), HUSK, "jaw_r", sides=9))
        for x in (0.42, 0.52, 0.62, 0.72, 0.82):
            o = np.array([np.interp(x, t, pts[:, k]) for k in range(3)])
            self.both(sweep([o, o + vec(-0.004, 0, -0.036)], [0.0070, 0.0010], srgb("#aeb5ae"), HUSK, "jaw_r", sides=6))
        # The hinge: a rivet, and a coiled spring that says it is loaded.
        self.both(sweep([a + [0.012, 0.022, 0], a + [0.012, 0.034, 0], a + [0.012, 0.038, 0]], [0.0200, 0.0190, 0.0110], TIN, METAL, "head", sides=14))
        k = np.linspace(0, 1, 80)
        self.both(sweep(np.stack([a[0] + 0.034 + 0.080 * k, a[1] + 0.028 * np.cos(k * 2 * np.pi * 7) + 0.030 * np.sin(np.pi * (k * 0.24)), a[2] + 0.030 * np.sin(k * 2 * np.pi * 7) - 0.010 * k], 1), [0.0036] * 80, srgb("#b98a3e"), METAL, "jaw_r", sides=5))

    def _trigger(self):
        """Trigger hairs: a low stiff crest down the flat head, dipped in paint."""
        rng, f, t, out = np.random.default_rng(4), self.head_sdf(False), np.linspace(0, 1, 7), []
        for z in np.linspace(-0.070, 0.165, 12):
            s = (z + 0.070) / 0.235
            for x in np.linspace(-0.013, 0.013, 5) + rng.normal(0, 0.0015, 5):
                p = vec(x, self.head_c[1] + 0.30, self.head_c[2] + z + rng.normal(0, 0.005))
                for _ in range(50):
                    p[1] -= np.clip(f(p[None])[0], -0.02, 0.03) * 0.8
                ln = (0.075 + 0.055 * np.sin(np.pi * s)) * rng.uniform(0.85, 1.1)
                d = vec(x * 14, 0.62, 0.80)
                d /= np.linalg.norm(d)
                path = p - d * 0.005 + np.outer(t * ln, d) + np.outer(t ** 2 * ln, vec(0, 0.16, 0.05))
                part = sweep(list(path), list(0.0052 * (1 - t ** 2) + 0.0005), INK, HUSK, "head", sides=6, caps=False)
                v = part.suv[:, 1] / part.suv[:, 1].max()
                part.c[:, :3] = mix(np.tile(INK, (len(v), 1)), PAINT, smooth(0.52, 0.60, v))
                out.append(part)
        return out

    # -- kit -------------------------------------------------------------
    def around(self, phi, y, off):
        f = self.chest_sdf()
        d = np.stack([np.sin(phi), np.zeros(len(phi)), -np.cos(phi)], 1)
        q = d * 0.28 + np.stack([np.zeros(len(phi)), y, np.zeros(len(phi))], 1)
        for _ in range(60):
            q = q - d * np.clip(f(q) - off, -0.02, 0.02)[:, None] * 0.8
        return q, d

    def _jacket(self):
        """Cropped racing jacket: two beetle wing-cases for a back, shoulder caps to match, quilted moss-cloth front, left open."""
        chest = self.chest_sdf()

        def coat(p):
            d = np.abs(chest(p) - 0.0125) - 0.0060
            quilt = np.abs(np.sin((p[:, 1] + 0.35 * np.abs(p[:, 0])) * np.pi / 0.030))
            d = d - 0.0030 * quilt ** 0.5
            opening = np.where(p[:, 2] < 0, 0.030 + 0.10 * np.maximum(1.05 - p[:, 1], 0) - np.abs(p[:, 0]), -1)
            return np.maximum.reduce([d, p[:, 1] - 1.108 + 0.25 * np.maximum(-p[:, 2], 0), 0.935 + 0.05 * np.abs(p[:, 0]) - p[:, 1], opening]) * 0.85

        def dye(p, n):
            quilt = np.abs(np.sin((p[:, 1] + 0.35 * np.abs(p[:, 0])) * np.pi / 0.030))
            c = mix(np.tile(srgb("#1c2b2c"), (len(p), 1)), srgb("#344a48"), quilt)
            edge = np.exp(-((np.abs(p[:, 0]) - 0.030 - 0.10 * np.maximum(1.05 - p[:, 1], 0)) / 0.007) ** 2) * (p[:, 2] < 0)
            return mix(c, PAINT * 0.8, edge * 0.9)
        self.body.append(sculpt(coat, vec(-0.17, 0.92, -0.13), vec(0.17, 1.13, 0.13), 0.0044, 6500, dye, CLOTH, "chest", ao=0.02))

        def wing(p):
            q = p - vec(0.056, 1.018, 0.072)
            q = q @ rot((0, 0, 1), -0.16)
            d = np.linalg.norm(q / [0.064, 0.116, 0.046], axis=1) - 1
            rib = 0.045 * np.cos(q[:, 0] * 2 * np.pi / 0.021)
            return np.maximum((d - rib * smooth(0.9, 0.5, np.abs(q[:, 1]) / 0.116)) * 0.042, 0.0035 - p[:, 0])

        def shine(p, n):
            c = mix(np.tile(BEETLE, (len(p), 1)), srgb("#2c8f52"), smooth(0.2, 0.9, n[:, 1]))
            c = mix(c, srgb("#5a3f8a"), smooth(0.1, 0.9, n[:, 0]) * 0.45)
            return mix(c, TIN, smooth(0.62, 0.70, noise(p, 20, 5) + 0.3 * noise(p, 60, 1)))
        self.both(sculpt(wing, vec(-0.01, 0.88, 0.0), vec(0.15, 1.16, 0.15), 0.0046, 2600, shine, GLOSS, "chest", ao=0.02))
        # Racing number painted across the wing-cases: one tally stroke for each win.
        for i in range(5):
            y = 1.055 - 0.020 * i
            o = vec(0.034, y, 0.0)
            z = np.linspace(0.16, 0.06, 60)
            w = np.array([wing(np.array([[0.050, y, k]]))[0] for k in z])
            j = int(np.argmax(w < 0.002))
            o[2] = z[j] + 0.0010
            self.body.append(sweep([vec(0.030, y, o[2] - 0.004), vec(0.052, y + 0.004, o[2]), vec(0.074, y + 0.002, o[2] - 0.004)], [0.0022, 0.0052, 0.0020], PAINT, GLOSS, "chest", sides=6))
        sh = self.pos("arm1_r")
        self.both(husk(sh + vec(0.020, 0.012, 0), (0.070, 0.052, 0.078), frame(vec(0.70, 0.71, 0), (0.70, -0.71, 0)), BEETLE * 1.3, srgb("#0a3a30"), "chest", ridges=9, point=0.12, tris=1500, hollow=False))
        q, _ = self.around(np.linspace(0.25, 2 * np.pi - 0.25, 34), np.full(34, 1.098), 0.020)
        self.body.append(sweep(q, [0.0135] * 34, srgb("#344a48"), CLOTH, "chest", sides=9))

    def _sash(self):
        """One ragged green sash, tied at the left hip, with foil streamers cut from a sweet wrapper."""
        phi = np.linspace(0, 2 * np.pi, 46)
        q, _ = self.around(phi, 0.872 + 0.016 * np.sin(phi), 0.016)
        self.body.append(sweep(q, [0.0165] * 46, SASH, CLOTH, "hips", sides=9, caps=False, up=(0, 1, 0), squash=(0.55, 1.4)))
        k = q[int(46 * 0.70)] + vec(-0.010, 0, 0.004)
        self.body.append(blob(k, vec(0.022, 0.020, 0.020), SASH * 0.8, CLOTH, "hips", 12, 8))
        self.scarf = []
        for j, (dx, dz, ln, wd, kind) in enumerate(((-0.10, 0.10, 0.34, 0.036, "cloth"), (-0.03, 0.17, 0.27, 0.030, "cloth"), (-0.13, 0.04, 0.30, 0.012, "foil"), (-0.06, 0.13, 0.38, 0.011, "foil"), (-0.09, 0.19, 0.24, 0.010, "foil"))):
            t = np.linspace(0, 1, 20)
            path = k + np.stack([dx * smooth(0, 0.6, t), 0.020 * np.sin(np.pi * np.clip(t * 3, 0, 1)) - ln * t ** 1.15, dz * smooth(0, 0.7, t)], 1)
            names = ["streamer%d_%d" % (j + 1, i + 1) for i in range(3)]
            tops = (0.18, 0.46, 0.74)
            for i in range(3):
                self.bone(names[i], names[i - 1] if i else "hips", path[int(tops[i] * 19)])
            self.spring(names, path[-1], stiff=3.6, drag=2.2, weight=6.0 if kind == "cloth" else 3.0, flutter=5.0 if kind == "cloth" else 9.0)
            ch = chain_weights(["hips"] + names, (0.0,) + tops)

            def ribbon(u, v, path=path, wd=wd, j=j, kind=kind):
                s = u * 2 - 1
                c = np.stack([np.interp(v * 19, np.arange(20), path[:, i]) for i in range(3)], 1)
                w = wd * (0.5 + 0.5 * smooth(0, 0.3, v)) * (1 - (0.35 * np.abs(np.sin(u * 8 + j)) * smooth(0.8, 1.0, v) if kind == "cloth" else 0))
                tw = (0.6 + 2.2 * v) if kind == "foil" else 0.5 + 0.4 * v
                c[:, 0] += s * w * np.cos(tw + j)
                c[:, 2] += s * w * np.sin(tw + j)
                c[:, 1] -= 0.030 * v ** 5 * np.abs(np.sin(u * 7 + j)) if kind == "cloth" else 0
                return c
            tint = (lambda uv: SASH * (0.8 + 0.3 * uv[:, 1:2]) * [1, 1, 1]) if kind == "cloth" else (lambda uv: np.tile(srgb(("#c9ced0", "#d8b04a", "#58e0a6")[(uv.shape[0] + 0) % 3]), (len(uv), 1)))
            self.scarf.append(sheet(ribbon, 9 if kind == "cloth" else 4, 22, 0.0045 if kind == "cloth" else 0.0016, tint, CLOTH if kind == "cloth" else METAL, lambda uv, p, ch=ch: ch(uv[:, 1])))

    def _extras(self):
        # Bandaged feet, shins and fists.
        for side in ("_r", "_l"):
            a, b = self.pos("leg2" + side), self.pos("foot" + side)
            self.body += wrap(a + (b - a) * 0.52, a + (b - a) * 0.97, 0.0225, 0.0185, 9, 0.0068, BANDAGE, "leg2" + side, seed=5 if side == "_r" else 9)
            a, b = self.pos("arm2" + side), self.pos("hand" + side)
            self.body += wrap(a + (b - a) * 0.55, a + (b - a) * 0.98, 0.0195, 0.0165, 7, 0.0058, BANDAGE, "arm2" + side, seed=2 if side == "_r" else 7)
        # A wind-up key in the small of the back: the joke of a tin toy, and a warning.
        o = vec(0, 0.925, 0.062)
        self.body.append(sweep([o, o + [0, 0, 0.030], o + [0, 0, 0.052]], [0.0085, 0.0080, 0.0080], srgb("#b98a3e"), METAL, "chest", sides=10))
        for sx in (1, -1):
            k = np.linspace(0, 2 * np.pi, 22)
            c = o + vec(0.026 * sx, 0.012 * sx, 0.056)
            self.body.append(sweep(np.stack([c[0] + np.cos(k) * 0.024, c[1] + np.sin(k) * 0.018 + 0.4 * np.cos(k) * 0.024 * 1.0, np.full(22, c[2])], 1), [0.0062] * 22, srgb("#b98a3e"), METAL, "chest", sides=8, caps=False))
