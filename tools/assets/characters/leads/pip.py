"""Pip: satin charcoal clay, knitted yellow scarf, leaf half-cape, amber-headed staff."""
import numpy as np
from sculpt import *
from body import Body, spec
from craft import *

YELLOW, TWINE, BONE = srgb("#e4c44a"), srgb("#987442"), srgb("#ead6a4")


def path_frames(points, out):
    """Resample a polyline and give each sample (position, across, outward)."""
    pts = np.asarray(points, float)
    s = np.concatenate([[0], np.cumsum(np.linalg.norm(np.diff(pts, axis=0), axis=1))])
    t = np.linspace(0, s[-1], 40)
    p = np.stack([np.interp(t, s, pts[:, k]) for k in range(3)], 1)
    for _ in range(12):
        p[1:-1] = (p[:-2] + 2 * p[1:-1] + p[2:]) / 4
    tan = np.gradient(p, axis=0)
    o = np.tile(np.asarray(out, float), (40, 1)) if np.ndim(out) == 1 else out(p)
    a = np.cross(o, tan)
    a /= np.linalg.norm(a, axis=1, keepdims=True)
    o = np.cross(tan, a)
    return p, a, o / np.linalg.norm(o, axis=1, keepdims=True)


def chain_weights(names, ts):
    def f(v):
        rest, out = np.ones(len(v)), []
        for i in range(len(names) - 1, 0, -1):
            half = (ts[i] - ts[i - 1]) * 0.5
            w = smooth(ts[i] - half, ts[i] + half, v) * rest
            out.append((names[i], w))
            rest = rest - w
        return out + [(names[0], rest)]
    return f


def woven_band(path, across, out, half, thick, ribs, weigh, seed, closed=False):
    """Continuous cords bound by a diagonal weft, with uninterrupted skin weights."""
    # Sample each cord from valley to valley. Keep the surface closed around
    # the narrow selvages so the reverse is woven when the tail twists.
    count = ribs * 3
    u = np.arange(count) / count
    v = np.linspace(0, 1, len(path))
    angle = 2 * np.pi * u
    c, s = np.cos(angle), np.sin(angle)
    ridge = (1 - np.cos(ribs * angle)) * 0.5
    distance = np.r_[0, np.cumsum(np.linalg.norm(np.diff(path, axis=0), axis=1))]
    twists = round(distance[-1] / 0.044)
    weft = np.sin(2 * np.pi * (distance[:, None] / distance[-1] * twists + u * ribs / 2))
    # Alternate the weft over and under neighboring cords.
    relief = 0.0025 * ridge + 0.0018 * weft
    # Flatten the broad faces, with rounded edges on each side.
    def section(x, radius):
        return (np.sign(x) * np.abs(x) ** 0.8 * radius[:, None] + x * relief)[..., None]
    # Recess the backing only slightly under the curved collar stitches.
    backing = thick + 0.003 if closed else thick
    pos = (path[:, None] + across[:, None] * section(c, half)
           + out[:, None] * section(s, backing))
    du = np.roll(pos, -1, axis=1) - np.roll(pos, 1, axis=1)
    normal = np.cross(du, np.gradient(pos, axis=0))
    index = np.arange((len(path) - 1) * count)
    nxt = index + 1 - (index % count == count - 1) * count
    faces = np.vstack([np.stack([index, nxt, index + count], 1),
                       np.stack([nxt, nxt + count, index + count], 1)])
    if np.sum(normal[:, 0] * across) < 0:
        faces = faces[:, ::-1]
        normal *= -1
    tone = 0.78 + 0.23 * ridge + 0.075 * weft
    t = np.repeat(v, count)
    band = Part(pos.reshape(-1, 3), faces, normal.reshape(-1, 3),
                YELLOW * tone.reshape(-1, 1), YARN, weigh(t))
    band.c[:, 3] = np.tile(0.46 + 0.49 * ridge, len(path))
    band.suv = np.stack([np.tile(u * ribs, len(path)), np.repeat(distance / 0.022, count)], 1)
    fibres = flyaways(band.v, band.n, 40, YELLOW * 0.72, weigh, t, np.random.default_rng(seed), 0.005)
    # Interlocking loops over a continuous backing. The two legs of each
    # stitch tuck under the next crown. Skin each sample along the loop
    # to the same bones as the fabric underneath, including across hinges.
    rows = round(distance[-1] / 0.043)
    cols = 3 if closed else 4
    face, row, col = np.meshgrid([1] if closed else [-1, 1], np.arange(rows), np.arange(cols))
    face, row, col = [x.ravel() for x in (face, row, col)]
    rng = np.random.default_rng(seed)
    shift = rng.uniform(-0.05, 0.05, len(row))
    def sample(values, at):
        return np.column_stack([np.interp(at, v, axis) for axis in values.T])
    loops, times = [], []
    # Coordinates in stitch widths, courses and radial lift respectively.
    for x, y, h in ((-.12, -.18, -.003), (-.28, .36, .006), (-.40, .88, .004),
                    (0, 1.08, -.001), (.40, .88, .004), (.28, .36, .006), (.12, -.18, -.003)):
        t = (row + y + shift) / rows
        t = t % 1 if closed else np.clip(t, 0, 1)
        a, o = sample(across, t), sample(out, t)
        u = (col + .5 + x + shift - cols / 2) * 1.86 / cols
        # Match the rounded section of the backing.
        depth = (1 - np.abs(u) ** 2.5) ** .4 * np.interp(t, v, thick)
        loops.append(sample(path, t) + a * (u * np.interp(t, v, half))[:, None]
                     + o * (face * (depth + h))[:, None])
        times.append(t)
    normals = sample(out, (row + .5) / rows) * face[:, None]
    tint = YELLOW * rng.uniform(.90, 1.08, (len(row), 1))
    stitch = strands(np.stack(loops, 1), np.array([.005, .008, .007, .006, .007, .008, .005]),
                     normals, tint, [], sides=4)
    stitch.weights = weigh(np.repeat(np.stack(times, 1).ravel(), 5))
    stitch.c[:, 3] = np.clip(.70 + .30 * (stitch.n * np.repeat(normals, 35, axis=0)).sum(1), .42, 1)
    return [band, stitch, fibres]


class Pip(Body):
    skin = "clay_knit"  # clay with matte wool; the child and the commander keep plain clay
    style = dict(hold="staff", cape=True, left="hip", low="hips", idle_len=3.6, lean=8, drive_knee=True, energy=0.8, stride=1.0,
                 stand={"+hips": (0.096, -0.149, 0.090), "+hips_r": (0, -16, 0), "+chest": (-7, 10, 0), "+neck": (3, 3, 0), "+head": (-2, 2, -5),
                        "arm_l": (0.72, -0.14, -0.43), "arm_l_p": (1, 0.28, -0.16),
                        "arm_l_f": (-0.56, -0.83, -0.2), "arm_l_n": (-0.82, 0.56, 0.1),
                        "low_l": (0.57, -0.57, -0.34), "low_l_f": (-0.88, -0.47, -0.15), "low_l_n": (-0.42, 0.84, 0.2), "low_l_p": (0.84, -0.68, 0.12),
                        "low_r": (0.30, -0.54, -0.38), "low_r_f": (-0.72, -0.62, -0.20), "low_r_n": (-1, 0.05, 0), "low_r_p": (1, 0.15, 0.24),
                        "arm_r": (0.99, 0.36, -0.26), "arm_r_f": (-0.55, 0.26, -0.80), "arm_r_n": (-0.80, -0.10, 0.52),
                        "foot_r": (0.105, 0, 0.115), "foot_r_a": (0, -34), "foot_l": (0.119, 0, -0.145), "foot_l_a": (0, -4)})

    def __init__(self):
        super().__init__(spec(detail=0.60, torso_tris=6500, head_tris=10500, head_pad=0.12,
            head_y=1.300, head_r=(0.218, 0.172, 0.208), muzzle=(0.0, -0.072, -0.045, 0.160, 0.104, 0.168),
            thorax_y=0.970, thorax_r=(0.140, 0.150, 0.108), waist=0.036, shoulder=(0.126, 1.040, 0.004), shoulder2=(0.100, 0.925, -0.004),
            gaster_c=(0.0, 0.712, 0.100), gaster_r=(0.145, 0.150, 0.270), gaster_tilt=0.10,
            hip=(0.080, 0.735, -0.015), leg=(0.330, 0.335), arm=(0.190, 0.182), hand=1.10, foot=1.08,
            plates=dict(arm1=((0, 0.0190), (0.12, 0.0240), (0.36, 0.0275), (0.66, 0.0185), (0.84, 0.0160), (0.93, 0.0245), (1, 0.0195)),
                        arm2=((0, 0.0165), (0.07, 0.0205), (0.24, 0.0245), (0.55, 0.0195), (1, 0.0165)),
                        leg1=((0, 0.0240), (0.10, 0.0345), (0.36, 0.0455), (0.68, 0.0290), (0.84, 0.0210), (0.93, 0.0330), (1, 0.0270)),
                        leg2=((0, 0.0215), (0.06, 0.0270), (0.20, 0.0335), (0.50, 0.0235), (0.80, 0.0185), (1, 0.0175))),
            limbs=dict(arm1=(0.0235, 0.0250, 0.0215, 0.0205, 0.0215), arm2=(0.0215, 0.0265, 0.0235, 0.0180, 0.0170),
                       leg1=(0.0270, 0.0350, 0.0365, 0.0290, 0.0270), leg2=(0.0245, 0.0310, 0.0265, 0.0200, 0.0190)),
            eye=dict(x=0.094, y=0.016, a=0.079, up=0.053, dn=0.037, slant=0.18, iris="#df8818", iris_size=0.044, lid=0.08, scowl=0.08, cock=0.010),
            brow=dict(r=0.0125, len=0.064, y=0.080, drop=0.014, tilt=-0.010, col="#15100f", bristle=True),
            mouth=dict(y=-0.082, w=0.074, curve=0.016, smirk=0.007),
            antenna=(0.165, 0.170, 0.135), ant_dir=((0.34, 1, 0.10), (0.39, 1.03, 0.30), (0.76, -0.12, -0.48)), ant_r=1.22,
            mandible=0.10, claw="#c9ad7c",
            shell="#403d43", face="#454248", dark="#15100f", accent="#f2ac12"))
        self.hair = self._hair()
        self._scarf()
        self._cape()
        self._kit()
        self._staff()

    def _hair(self):
        """A crest of setae growing along the seam of the crown. Shell-dark where it leaves the clay, amber only
        at the tips, and laid back so it follows the line of the skull instead of standing on it."""
        rng = np.random.default_rng(751)
        f, out = self.head_sdf(False), []
        t = np.linspace(0, 1, 9)
        # Seven rows from between the antennae towards the occiput; longest in the second and third.
        for row, (z, half, ln, rise) in enumerate(((-0.055, 0.020, 0.105, 0.95), (-0.028, 0.030, 0.165, 0.92), (0.004, 0.034, 0.185, 0.80), (0.036, 0.034, 0.170, 0.66),
                                                   (0.068, 0.030, 0.140, 0.54), (0.100, 0.025, 0.110, 0.46), (0.130, 0.018, 0.080, 0.42))):
            n = (9, 13, 15, 15, 13, 10, 7)[row]
            x = np.linspace(-1, 1, n) * half + rng.normal(0, 0.0022, n)
            p = np.stack([x, np.full(n, self.head_c[1] + 0.32), self.head_c[2] + z + rng.normal(0, 0.006, n)], 1)
            for _ in range(50):
                p[:, 1] -= np.clip(f(p), -0.02, 0.03) * 0.8
            for k in range(n):
                u = x[k] / half
                long = ln * (1 - 0.30 * abs(u)) * rng.uniform(0.80, 1.12)
                d = vec(0.30 * u + 0.22 + rng.normal(0, 0.05), rise + rng.normal(0, 0.05), 0.62)
                d /= np.linalg.norm(d)
                # Rises, then falls back under its own weight, combed a little to his right.
                path = p[k] - d * 0.006 + np.outer(t * long, d) + np.outer(t ** 2 * long, vec(0.12, -0.42 * rise, 0.34))
                thick = rng.uniform(0.0044, 0.0066)
                part = sweep(list(path), list(thick * (1 - t ** 1.8) + 0.0005), srgb("#1b1513"), HUSK, "head", sides=6, caps=False)
                v = part.suv[:, 1] / part.suv[:, 1].max()
                shade = rng.uniform(0.8, 1.25)
                col = mix(np.tile(srgb("#1b1513"), (len(v), 1)), srgb("#4a2414") * shade, smooth(0.15, 0.60, v))
                part.c[:, :3] = mix(col, srgb("#c9771f") * shade, smooth(0.62, 1.0, v) * (0.95 if k % 3 == 0 else 0.55))
                part.c[:, 3] = 0.45 + 0.55 * smooth(0.0, 0.35, v)
                out.append(part)
        return out

    # -- sculpt ----------------------------------------------------------
    def torso_sdf(self):
        s = self.s
        gc, tilt = vec(*s["gaster_c"]), rot((1, 0, 0), s["gaster_tilt"])
        ny, wy = self.neck_y, self.waist_y
        head = self.pos("head")

        def f(p):
            q = p.copy()
            q[:, 0] = np.abs(q[:, 0])
            # Broad shoulders over a narrow waist: two chest plates, lapped belly bands.
            chest = ellipsoid(q, vec(0, 1.012, 0.004), vec(0.140, 0.092, 0.098))
            chest = union(chest, ellipsoid(q, vec(0.060, 1.006, -0.060), vec(0.066, 0.056, 0.050)), 0.022)
            chest = union(chest, ellipsoid(q, vec(0.116, 1.040, 0.004), vec(0.048, 0.046, 0.052)), 0.026)
            chest = union(chest, ellipsoid(q, vec(0.062, 1.010, 0.066), vec(0.070, 0.066, 0.044)), 0.030)
            core = ellipsoid(q, vec(0, 0.892, 0.006), vec(0.068, 0.110, 0.060))
            line = q[:, 1] - (0.948 + 0.16 * q[:, 0] + 0.06 * p[:, 2])
            d = union(chest, core, 0.030) - 0.0100 * smooth(-0.003, 0.004, line)
            d = groove(d, line, 0.0050, 0.005)
            d = groove(d, np.where(p[:, 2] < 0, q[:, 0], 1), 0.0060, 0.0100)
            d = groove(d, np.where(p[:, 2] > 0, q[:, 0], 1), 0.0060, 0.0080)
            u = (0.945 - q[:, 1]) / 0.030 + 6 * q[:, 0] ** 2
            saw = u - np.floor(u)
            d = d - 0.0050 * (1 - saw) * smooth(0.10, 0.20, saw) * smooth(0.950, 0.935, q[:, 1]) * smooth(0.815, 0.835, q[:, 1])
            # Shoulder sockets.
            sh = np.linalg.norm(q - vec(*s["shoulder"]) - [0.012, 0, 0], axis=1)
            d = groove(d, sh - 0.034, 0.004, 0.004)
            d = union(d, capsule(p, vec(0, ny - 0.05, 0), head + [0, 0.02, 0], 0.044, 0.040), 0.03)
            # Tapered abdomen: a teardrop of overlapping bands with a lifted tip.
            g = (p - gc) @ tilt
            g[:, 1] -= 1.0 * np.maximum(g[:, 2], 0) ** 2
            front, back = 0.170, 0.315
            t = np.where(g[:, 2] < 0, -g[:, 2] / front, g[:, 2] / back)
            prof = np.clip(1 - np.clip(t, 0, 1) ** 2.2, 0, 1) ** 0.66
            rad = np.hypot(g[:, 0] / 0.97, g[:, 1])
            tail_ = np.where(t < 1, (rad - 0.150 * prof) * 0.86, 9.0)
            tail_ = np.minimum(tail_, np.linalg.norm(g - [0, 0, back], axis=1))
            tip = np.linalg.norm(g - [0, 0, back - 0.020], axis=1) - 0.012
            e = np.where(g[:, 2] < 0, ellipsoid(g, vec(0, 0, 0), vec(0.1455, 0.150, front)), tail_)
            e = union(e, tip, 0.02)
            saw = self.bands(g)
            shingle = np.where(saw < 0.15, 1 - saw / 0.15, (saw - 0.15) / 0.85)
            fade = smooth(-0.150, -0.110, g[:, 2]) * smooth(0.285, 0.24, g[:, 2])
            e = e - 0.0045 * shingle * fade
            e = e + 0.0060 * np.exp(-((saw - 0.02) / 0.075) ** 2) * fade + 0.0060 * np.exp(-((saw - 1.02) / 0.075) ** 2) * fade
            # Two waist nodes, the mark of a leafcutter.
            d = union(d, ellipsoid(p, vec(0, 0.846, 0.026), vec(0.050, 0.026, 0.052)), 0.014)
            d = union(d, e, 0.022) + 0.0016 * noise(p, 10, 4)
            near = np.abs(d) < 0.05
            if near.any():
                d[near] += 0.0038 * (dabs(p[near], 0.058, 9) - 0.5)
            return d
        return f

    @staticmethod
    def bands(g):
        """Phase 0..1 within each overlapping plate of the abdomen."""
        u = (g[:, 2] + 0.9 * np.minimum(g[:, 0] ** 2 + g[:, 1] ** 2, 0.02)) / 0.070 + 0.30
        return u - np.floor(u)

    def head_sdf(self, carve=True):
        base = super().head_sdf(carve)
        c = self.head_c

        def f(p):
            q = p - c
            a = q.copy()
            a[:, 0] = np.abs(a[:, 0])
            d = base(p)
            # Cranium sweeps back; brow ridge and jaw plates sharpen the front.
            d = union(d, capsule(q, vec(0, 0.022, 0.030), vec(0, 0.062, 0.218), 0.148, 0.050), 0.05)
            # Temples pressed flat between crest and cheek, so he is no ball from the front either.
            m = vec(0.93, 0.30, -0.22) / np.linalg.norm([0.93, 0.30, 0.22])
            d = -union(-d, -(a @ m - 0.186 - 0.06 * smooth(-0.045, -0.100, q[:, 2])), 0.022)
            # Two crests sweep from the brow corners and meet at the back of the skull.
            r1, r2 = vec(0.176, 0.082, -0.088), vec(0.126, 0.146, 0.040)
            crest = np.minimum(capsule(a, r1, r2, 0.0135, 0.0190), capsule(a, r2, vec(0.014, 0.078, 0.232), 0.0190, 0.016))
            d = union(d, crest, 0.020)
            d = groove(d, np.where(a[:, 1] < 0.135, crest - 0.018, 1), 0.0050, 0.0045)
            # Below them the back of the head is three lapped plates.
            lap = (q[:, 2] - 0.55 * q[:, 1] - 0.045) / 0.062
            step = lap - np.floor(lap)
            on = smooth(0.0, 0.25, lap) * smooth(3.0, 2.8, lap) * smooth(0.0, 0.016, crest) * (q[:, 1] < 0.09)
            d = d - on * 0.0085 * np.where(step < 0.16, step / 0.16, 1 - 0.85 * (step - 0.16) / 0.84)
            # Cheek plates stand proud behind the jaw.
            cheek = np.linalg.norm((a - vec(0.172, -0.045, -0.018)) / [1.0, 0.80, 0.92], axis=1) - 0.066
            d = d - 0.0075 * smooth(0.004, -0.004, cheek) * (a[:, 0] > 0.08)
            d = groove(d, np.where(a[:, 0] > 0.08, cheek - 0.002, 1), 0.0040, 0.0045)
            # Each cheek plate ends in a corner that breaks the outline.
            flange = union(capsule(a, vec(0.176, -0.012, -0.030), vec(0.212, -0.088, 0.000), 0.024, 0.017), capsule(a, vec(0.212, -0.088, 0.000), vec(0.216, -0.122, 0.030), 0.017, 0.007), 0.012)
            d = union(d, flange, 0.016)
            ridge = capsule(a, vec(0.030, 0.066, -0.196), vec(0.165, 0.092, -0.105), 0.010, 0.006)
            d = union(d, ridge, 0.030)
            jaw = ellipsoid((a - vec(0.088, -0.112, -0.092)) @ rot((0, 1, 0), 0.62) @ rot((1, 0, 0), -0.12), vec(0, 0, 0), vec(0.030, 0.040, 0.088))
            d = union(d, jaw, 0.010)
            # Seam over the crown and healed cuts across his left cheek and right temple.
            d = groove(d, np.where((q[:, 1] > 0.05) | (q[:, 2] > 0.02), q[:, 0], 1), 0.0045, 0.0045)
            # Pressed by hand: nothing is perfectly round.
            near = np.abs(d) < 0.05
            if near.any():
                face = smooth(-0.06, -0.14, q[near, 2]) * (np.abs(q[near, 1]) < 0.09)
                d[near] += 0.0046 * (dabs(p[near], 0.062, 3) - 0.5) * (1 - 0.75 * face)
            d = d + 0.0018 * noise(p, 8, 2)
            for u, v, w in SCARS:
                d = d + w * np.exp(-(capsule(q, u, v, 0.0) / 0.0042) ** 2)
            return d
        return f

    def paint(self, base, top=1.18, bottom=0.72):
        g = super().paint(base, 1.16, 0.78)
        c = self.head_c

        def f(p, n):
            col = g(p, n)
            worn = smooth(0.35, 0.8, noise(p, 9, 7)) * 0.16
            col = mix(col, col * 1.0 + 0.012, worn)
            # Rubbed pale along the lip of each abdominal plate.
            h = (p - vec(*self.s["gaster_c"])) @ rot((1, 0, 0), self.s["gaster_tilt"])
            h[:, 1] -= 1.0 * np.maximum(h[:, 2], 0) ** 2
            lip = smooth(0.80, 0.97, self.bands(h)) * smooth(-0.15, -0.11, h[:, 2]) * (p[:, 1] < 0.88)
            col = mix(col, srgb("#6a625f"), lip * np.where(h[:, 2] < 0.02, 0.85, 0.45))
            for u, v, w in SCARS:
                col = mix(col, srgb("#857a74"), np.exp(-(capsule(p - c, u, v, 0.0) / 0.0058) ** 2) * 0.85)
            return col
        return f

    def _jaw_root(self):
        p, _ = self.on_head(np.array([0.108]), np.array([-0.134]), -0.004)
        return p[0]

    def _mandibles(self):
        """Two short stout pincers low at the corners of the mouth. Anything that curves under the chin
        reads as an earring from the front and as a second smile from the side, so these do neither."""
        a = self._jaw_root()
        way = np.array([(0.004, 0.004, 0.016), (0.002, -0.010, -0.010), (-0.006, -0.026, -0.034), (-0.018, -0.040, -0.052)], float)
        t = np.linspace(0, 1, 10)
        pts = np.stack([np.interp(t, np.linspace(0, 1, 4), way[:, k]) for k in range(3)], 1)
        for _ in range(2):
            pts[1:-1] = (pts[:-2] + 2 * pts[1:-1] + pts[2:]) / 4
        rad = np.interp(t, (0, 0.25, 0.55, 0.85, 1), (0.0215, 0.0225, 0.0175, 0.0080, 0.0022))
        part = sweep(list(a + pts), list(rad), srgb("#2b2726"), HUSK, "jaw_r", sides=14, up=(1, 0, 0), squash=(1.0, 0.86))
        reach = np.repeat(np.concatenate([[0] * 3, t, [1] * 3]), 15)
        part.c[:, :3] = mix(part.c[:, :3], srgb("#c07a2c"), smooth(0.60, 0.88, reach))
        part.c[:, 3] = 0.8
        self.both(part)
        # A soft clay collar seats each one in the cheek.
        self.both(blob(a + vec(0.003, 0.003, 0.014), vec(0.030, 0.027, 0.022), self.shell * 0.95, self.kind, "head", 18, 11))

    # -- costume ---------------------------------------------------------
    def _scarf(self):
        yarn = 0.0112
        th = np.linspace(0, 2 * np.pi, 64)
        all_parts = []
        for i, (cy, rx, rz, half, thick, dip, tw) in enumerate(((1.108, 0.092, 0.086, 0.036, 0.026, 0.020, 0.3), (1.051, 0.120, 0.112, 0.040, 0.029, 0.034, -0.4))):
            # Starts and ends at the back; lower in front, a little askew.
            x, z = np.sin(th), np.cos(th)
            p = np.stack([x * rx, cy + dip * z * 0.6 + 0.012 * x * (1 if i else -1) + 0.004 * np.sin(th * 3), z * rz - 0.004], 1)
            # Bridge the cape shoulder above the moving arm socket.
            shoulder = np.maximum(-x, 0) ** 3
            p[:, 0] -= shoulder * (0.049 if i else 0.030)
            p[:, 1] += shoulder * (0.029 if i else 0.014)
            o = np.stack([x, np.full(64, 0.25 if i else 0.05), z], 1)
            o /= np.linalg.norm(o, axis=1, keepdims=True)
            tan = np.gradient(p, axis=0)
            a = np.cross(tan, o)
            a /= np.linalg.norm(a, axis=1, keepdims=True)
            lump = 1 + 0.05 * np.sin(th * 2 + i) + 0.07 * np.sin(th * 5 + 2 * i)
            all_parts += woven_band(p, a, o, half * lump + 0.006, thick * lump + 0.009 + shoulder * 0.007,
                                     14, lambda v: [("chest", np.ones(len(v)))], 3 + i, closed=True)
        # Two long tails leave the wrap behind his cape shoulder.
        for k, (pts, half, seed) in enumerate((
                ([(-0.020, 1.105, 0.112), (-0.045, 1.130, 0.215), (-0.085, 1.075, 0.300), (-0.185, 0.93, 0.390), (-0.265, 0.79, 0.402), (-0.302, 0.63, 0.395), (-0.335, 0.45, 0.385)], 0.064, 11),
                ([(-0.064, 1.115, 0.092), (-0.154, 1.140, 0.148), (-0.243, 1.125, 0.183), (-0.33, 1.04, 0.202), (-0.39, 0.93, 0.224), (-0.405, 0.83, 0.252)], 0.056, 12))):
            p, a, o = path_frames(pts, (0.35 if k else -0.45, 0.05, 1))
            n = 5 if k == 0 else 4
            ts = np.linspace(0.24, 0.86, n)
            names = ["tail%d_%d" % (k + 1, i + 1) for i in range(n)]
            for i in range(n):
                self.bone(names[i], names[i - 1] if i else "chest", p[int(ts[i] * 39)])
            self.spring(names, p[-1], stiff=7.0, drag=5.2, weight=10.0, flutter=3.6)
            weigh = chain_weights(["chest"] + names, np.concatenate([[0.0], ts]))
            v = np.linspace(0, 1, 40)
            wide = half * (0.82 + 0.25 * smooth(0.1, 0.6, v) - 0.16 * smooth(0.82, 1.0, v))
            # A rolling edge exposes the broad weave along the trailing length.
            roll = (1 if k else -1) * (0.54 * np.sin(v * 6) + 1.30 * v)
            cs, sn = np.cos(roll)[:, None], np.sin(roll)[:, None]
            a, o = a * cs + o * sn, o * cs - a * sn
            parts = woven_band(p, a, o, wide, np.full(40, 0.018), 12, weigh, seed)
            rng = np.random.default_rng(seed)
            m = 16
            root = p[-1] + a[-1] * (np.linspace(-1, 1, m) * wide[-1] * 0.9)[:, None] - (p[-1] - p[-2]) * rng.uniform(0, 1.5, m)[:, None]
            # Unravelling plies turn back on themselves at different lengths.
            t = np.linspace(0, 1, 7)[None, :, None]
            curl = rng.uniform(0.6, 4.1, (m, 1, 1))
            reach = rng.uniform(0.032, 0.078, (m, 1, 1)) / curl
            tangent = p[-1] - p[-4]
            tangent /= np.linalg.norm(tangent)
            side = a[-1] * rng.uniform(-.65, .65, (m, 1, 1)) + o[-1] * rng.choice([-1, 1], (m, 1, 1))
            fringe = root[:, None] + reach * (tangent * np.sin(curl*t) + side * (1 - np.cos(curl*t)))
            parts.append(strands(fringe, yarn * np.linspace(.57, .26, 7),
                                 rng.normal(size=(m, 3)), YELLOW * rng.uniform(.78, 1, (m, 1)),
                                 [(names[-1], np.ones(m))], 4))
            all_parts += parts
        self.scarf = all_parts

    def _cape(self):
        """Half-cape: a real leaf over the left shoulder, nibbled to shape. Nothing pinned on or near it."""
        n = 4
        tops = (0.16, 0.38, 0.60, 0.80)

        def place(s, v):
            y = 1.092 - 0.060 * v ** 0.7 - 0.555 * v ** 1.25
            r = 0.116 + 0.165 * smooth(0.0, 0.35, v) + 0.100 * v + 0.025 * smooth(0.0, 0.18, v) * smooth(0.9, 0.55, v)
            w = 0.293 * np.sin(np.pi * np.clip(v * 0.93 + 0.055, 0, 1) ** 0.62) ** 0.85 + 0.004
            az = 0.86 - 0.16 * v
            ang = az + s * w / np.maximum(r, 0.1)
            # Long curling waves and a lifted hem.
            wave = 0.016 * np.sin(s * 4.2 + v * 3.0) * smooth(0.15, 0.7, v) + 0.030 * np.abs(s) ** 3 * v
            rr = r + wave + 0.018 * smooth(0.82, 1.0, v)
            x, z = -rr * np.sin(ang), rr * np.cos(ang)
            return np.stack([x, y - 0.036 * s ** 2 * (1 - v) + 0.015 * s, z * 0.92 + 0.004 + 0.105 * smooth(0.0, 0.22, v) * smooth(0.95, 0.58, v)], 1)
        mid = place(np.zeros(5), np.array(tops + (1.0,)))
        names = ["cape%d" % (i + 1) for i in range(n)]
        for i in range(n):
            self.bone(names[i], names[i - 1] if i else "chest", mid[i])
        self.spring(names, mid[-1], stiff=9.0, drag=5.6, weight=10.0, flutter=1.3)
        ch = chain_weights(["chest"] + names, (0.0,) + tops)
        bites = ((1, 0.60, 0.083), (1, 0.72, 0.048), (-1, 0.50, 0.085), (-1, 0.82, 0.068), (1, 0.86, 0.040), (-1, 0.40, 0.035))
        self.cape = [leaf_panel(place, 25, 42, 0.011, srgb("#79a736"), lambda s, v: ch(v), veins=8, bites=bites, seed=2, rib=0.009)]
        a = place(np.zeros(2), np.array([0.0, 0.08]))
        self.cape.append(sweep([a[0] + [0.012, 0.030, 0.004], a[0] + [0.0, 0.014, 0.006], a[1]], [0.0085, 0.0095, 0.007], srgb("#9ab04a"), LEAF, "chest", sides=8))

    def on_torso(self, phi, y, off):
        f = self.torso_sdf()
        d = np.stack([np.sin(phi), np.zeros(len(phi)), -np.cos(phi)], 1)
        r = np.full(len(phi), 0.32)
        o = np.stack([np.zeros(len(phi)), y, np.zeros(len(phi))], 1)
        for _ in range(60):
            r -= np.clip(f(o + d * r[:, None]) - off, -0.02, 0.02) * 0.8
        return o + d * r[:, None], d

    def _kit(self):
        # Crossbody cord, left shoulder to right hip, with a carved bone toggle.
        phi = np.linspace(0, 2 * np.pi, 60)
        y = 0.930 - 0.130 * np.sin(phi) - 0.012 * np.cos(phi)
        p, _ = self.on_torso(phi, y, 0.0085)
        self.body.append(rope(p, 0.0088, srgb("#8d6a3f"), "chest", seed=1))
        t, d = self.on_torso(np.array([-0.30]), np.array([0.940]), 0.020)
        ax = vec(0.78, 0.55, -0.12)
        ax /= np.linalg.norm(ax)
        c = t[0]
        k = np.linspace(-1, 1, 13)
        prof = 0.0165 * (1 - 0.35 * np.abs(k) ** 3) * (1 - 0.22 * np.exp(-(k / 0.10) ** 2) - 0.13 * np.exp(-((np.abs(k) - 0.55) / 0.06) ** 2))
        self.body.append(sweep([c + ax * x * 0.052 for x in k], list(prof), BONE, HUSK, "chest", sides=12))
        self.body += wrap(c - ax * 0.007, c + ax * 0.007, 0.0095, 0.0095, 2.5, 0.0035, srgb("#8d6a3f"), "chest", spill=False)
        # Pouch at the right hip.
        w, _ = self.on_torso(np.array([1.75]), np.array([0.815]), 0.020)
        o = w[0] + vec(0.012, -0.020, 0)
        fr = rot((0, 1, 0), -0.18) @ rot((0, 0, 1), 0.10)

        def bag(q):
            a = np.abs(q) - vec(0.012, 0.030, 0.030) * (1 + 0.25 * np.clip(-q[:, 1:2] / 0.04, 0, 1))
            d = np.linalg.norm(np.maximum(a, 0), axis=1) + np.minimum(a.max(1), 0) - 0.014
            return d + 0.0022 * np.sin(q[:, 2] * 90 + q[:, 1] * 30) * smooth(0.03, -0.02, q[:, 1])
        body = sculpt(bag, vec(-0.05, -0.07, -0.07), vec(0.05, 0.06, 0.07), 0.0055, 900, srgb("#a98a57"), CLOTH, "hips", ao=0.02)
        body.suv = body.rest[:, [2, 1]] + body.rest[:, [0, 0]]
        self.body.append(body.move(fr, o))
        flap = sheet(lambda u, v: np.stack([0.028 * np.sin(np.pi * np.minimum(v * 1.15, 1.0) * 0.55) * 1.02 + 0.002, 0.050 - 0.072 * v ** 1.4 + 0.012 * (1 - np.abs(u * 2 - 1)) * -v, (u * 2 - 1) * (0.049 - 0.010 * v)], 1),
                     9, 9, 0.006, srgb("#7d5a35"), CLOTH, "hips")
        self.body.append(flap.move(fr, o))
        z = np.linspace(-0.034, 0.034, 6)
        q = np.stack([np.full(6, 0.0315), np.full(6, -0.004), z], 1)
        st = stitches(q, np.tile([1.0, 0.15, 0], (6, 1)), np.tile([0.0, 0.25, 1.0], (6, 1)), 0.0115, 0.0024, TWINE, [("hips", np.ones(6))])
        self.body.append(st.move(fr, o))
        # Thorn needle slung like a sword at his right hip, its point clear of the outline.
        n0, n1 = vec(0.095, 0.930, 0.125), vec(0.265, 0.700, 0.190)
        self.body.append(sweep([n0 + (n1 - n0) * x for x in (0, 0.08, 0.3, 0.7, 1.05, 1.35)], [0.0190, 0.0185, 0.0170, 0.0125, 0.0070, 0.0014], srgb("#a8391c"), GLOSS, "chest", sides=10))
        self.body += wrap(n0 + (n1 - n0) * 0.05, n0 + (n1 - n0) * 0.30, 0.0185, 0.0172, 5, 0.0058, TWINE, "chest", seed=4)
        # Three lapped seed husks guard the staff arm, like a leaf-roller's roof tiles.
        sh, el = self.pos("arm1_r"), self.pos("arm2_r")
        cream, dark = srgb("#ecd29a"), srgb("#a87b44")
        self.body.append(husk(sh + vec(0.020, 0.010, 0.0), (0.104, 0.080, 0.122), frame(vec(0.55, 0.84, 0), (0.80, -0.55, 0)), cream, dark, "chest", ridges=8, point=0.10, tris=2200, hollow=False))
        for i, (t, k) in enumerate(((0.34, 0.80), (0.62, 0.66))):
            c = sh + (el - sh) * t + vec(0.004, 0, 0)
            self.body.append(husk(c, vec(0.090, 0.070, 0.100) * k, frame(vec(0.94, 0.34, 0), (0.10, -1.0, 0)), cream, dark, "arm1_r", ridges=8, point=0.12, tris=1200, hollow=False))
        self.body += wrap(sh + (el - sh) * 0.70, sh + (el - sh) * 0.80, 0.0235, 0.0235, 3, 0.0050, TWINE, "arm1_r", seed=9)
        # Thread-bound forearms and ankles.
        for side, sx in (("_r", 1), ("_l", -1)):
            a, b = self.pos("arm2" + side), self.pos("hand" + side)
            self.body += wrap(a + (b - a) * 0.28, a + (b - a) * 0.90, 0.0238, 0.0180, 10 if sx > 0 else 8, 0.0058, TWINE, "arm2" + side, seed=6 + sx)
            a, b = self.pos("leg2" + side), self.pos("foot" + side)
            self.body += wrap(a + (b - a) * 0.70, a + (b - a) * 0.92, 0.0215, 0.0200, 4, 0.0070, TWINE, "leg2" + side, seed=8 + sx, spill=sx > 0)

    def _staff(self):
        from costume import stick, in_hand
        light, dark = srgb("#9c6a45"), srgb("#3f2415")
        y0, y1 = -1.10, 0.62
        trunk = [(-0.012, y0, 0.004), (0.020, y0 + 0.42, -0.012), (-0.010, -0.22, 0.008), (0.004, 0.06, 0), (-0.016, 0.36, 0.006), (0.0, y1, 0)]
        rad = [0.012, 0.030, 0.034, 0.031, 0.034, 0.042]
        fork = vec(0, y1, 0)
        branches = [([fork, fork + vec(-0.082, 0.070, 0.01), fork + vec(-0.112, 0.200, 0.012), fork + vec(-0.080, 0.315, 0.0)], (0.034, 0.029, 0.024, 0.017)),
                    ([fork, fork + vec(0.084, 0.080, -0.01), fork + vec(0.122, 0.220, -0.02), fork + vec(0.100, 0.395, -0.03)], (0.034, 0.028, 0.023, 0.016)),
                    ([vec(-0.012, 0.30, 0.0), vec(0.050, 0.350, 0.028), vec(0.078, 0.408, 0.040)], (0.022, 0.016, 0.012))]
        knots = [((0.026, -0.42, 0.0), 0.022), ((-0.030, -0.66, 0.01), 0.018), ((0.022, 0.20, -0.02), 0.019), ((-0.03, y1 - 0.06, 0.0), 0.020)]
        parts = [stick(trunk, rad, 3400, light, dark, "hand_r", branches, knots=knots, seed=4, step=0.0068)]
        # Amber: a rough lump caught in the fork, cradled by thread.
        a = fork + vec(0.004, 0.165, 0)

        def chip(p):
            q = p - a
            d = ellipsoid(q, vec(0, 0, 0), vec(0.074, 0.108, 0.060))
            for n, h in (((1, 0.4, 0.5), 0.052), ((-0.8, 0.7, 0.4), 0.055), ((0.3, -0.5, -1), 0.043), ((-0.6, -0.3, 0.9), 0.045), ((0.5, 1, -0.6), 0.062), ((0.9, -0.6, 0.1), 0.054), ((-0.9, -0.5, -0.5), 0.052)):
                m = np.array(n, float)
                h = h * 1.32
                m /= np.linalg.norm(m)
                d = -union(-d, -(q @ m - h), 0.007)
            return d
        parts.append(sculpt(chip, a - 0.13, a + 0.13, 0.0065, 700, srgb("#d18c08"), RESIN, "hand_r", ao=0))
        parts[-1].rest = parts[-1].rest - a  # the shader looks into the stone from its own centre
        for h, tilt in ((-0.045, 0.35), (0.030, -0.40)):
            t = np.linspace(0, 2 * np.pi, 24)
            ring = np.stack([a[0] + np.cos(t) * 0.086, a[1] + h + np.sin(t + 1) * tilt * 0.06, np.sin(t) * 0.066], 1)
            parts.append(rope(ring, 0.0058, TWINE, "hand_r", step=0.012))
        parts += wrap(vec(-0.003, -0.11, 0.003), vec(0.004, 0.10, 0), 0.031, 0.030, 11, 0.0055, srgb("#8b7048"), "hand_r", seed=2, spill=False)
        parts += wrap(vec(-0.012, y1 - 0.115, 0.002), vec(-0.002, y1 - 0.030, 0), 0.0375, 0.0405, 5, 0.0090, TWINE, "hand_r", seed=3)
        self.light = dict(bone="hand_r", color="#ffa544", energy=0.10, range=1.0, at=a)
        parts += wrap(vec(0.010, -0.80, -0.004), vec(0.016, -0.745, -0.008), 0.0245, 0.0270, 4, 0.0075, TWINE, "hand_r", seed=5, spill=False)
        # Grow the fork away from the antenna arc. Keep the grip, planted end
        # and two-handed contact untouched, and carry the amber light with it.
        bend = vec(.253, 0, .147)
        for part in parts:
            u = np.clip((part.v[:, 1] - .105) / .43, 0, 1)
            part.v += np.outer(u*u*(3 - 2*u), bend)
            part.n[:, 1] -= (part.n @ bend) * 6*u*(1-u) / .43
            part.n /= np.maximum(np.linalg.norm(part.n, axis=1, keepdims=True), 1e-9)
        self.light["at"] = a + bend
        in_hand(self, parts)


SCARS = [(vec(-0.150, 0.036, -0.160), vec(-0.118, -0.050, -0.180), 0.0060), (vec(-0.128, 0.026, -0.172), vec(-0.098, -0.044, -0.186), 0.0050), (vec(0.105, 0.128, -0.110), vec(0.150, 0.075, -0.120), 0.0035)]
