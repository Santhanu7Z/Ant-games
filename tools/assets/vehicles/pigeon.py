"""The first race's pigeon: assets/models/vehicles/pigeon.glb and its feather
maps, from the owner's skinned model in source/White_Pigeon.glb.

    python3 tools/assets/vehicles/pigeon.py          (needs numpy)

What it does to the source:
  * turns it to face -z, scales its wingspan to 66 cm (1 unit = 1 cm) and puts
    the origin in the middle of the body; the 75-bone rig is kept
  * repairs metarigAction.004, whose keys were written as offsets from the rest
    pose instead of bone transforms (played as they are, the bird collapses to
    a point), and drops the flight path keyed on the armature itself
  * paints rock dove colours (vertex colour, alpha = neck iridescence), writes
    feather-map UVs, and marks bill and legs as bare in UV2.x
  * replaces the webbed legs with scaled toes and claws on the same toe bones,
    and every flat feather card with a cambered, rounded vane on the same axis
    that moves as one piece; new bill, nostril cushions and white underwing
  * drops the file's lights, empty and icosphere
"""
import json
import math
import os
import struct
import zlib
import numpy as np

HERE = os.path.dirname(__file__)
DIR = os.path.join(HERE, "../../../assets/models/vehicles")
SOURCE = os.path.join(HERE, "source/White_Pigeon.glb")
SPAN = 66.0             # a rock dove measures 62 to 72 cm
CENTRE = np.array([0.0, 0.065, 0.0])     # in the rig's own units


def spline(points, t):
    points = np.asarray(points, float)
    n = len(points) - 1
    x = min(max(t, 0.0), 1.0) * n
    i = min(int(x), n - 1)
    f = x - i
    p1, p2 = points[i], points[i + 1]
    p0 = points[i - 1] if i else 2 * p1 - p2
    p3 = points[i + 2] if i + 2 <= n else 2 * p2 - p1
    return 0.5 * (2 * p1 + (p2 - p0) * f + (2 * p0 - 5 * p1 + 4 * p2 - p3) * f * f + (3 * p1 - p0 - 3 * p2 + p3) * f ** 3)


PATH = [[0, 1.2, 11.5], [0, .5, 7.5], [0, -.4, 2.5], [0, -.2, -2.5], [0, 1.9, -6.0], [0, 4.9, -8.4], [0, 7.2, -10.1], [0, 7.75, -11.5], [0, 7.45, -12.9]]
RADII = [[1.3, .8], [3.3, 2.8], [4.9, 4.7], [4.95, 5.0], [3.5, 3.6], [2.45, 2.55], [2.25, 2.3], [1.95, 1.95], [.55, .55]]


# -- maps ---------------------------------------------------------------------
def png(name, rgb):
    h, w, _ = rgb.shape
    data = (np.clip(rgb, 0, 1) * 255 + .5).astype(np.uint8)
    raw = b"".join(b"\0" + data[y].tobytes() for y in range(h))
    chunk = lambda k, d: struct.pack(">I", len(d)) + k + d + struct.pack(">I", zlib.crc32(k + d))
    with open(os.path.join(DIR, name), "wb") as out:
        out.write(b"\x89PNG\r\n\x1a\n" + chunk(b"IHDR", struct.pack(">IIBBBBB", w, h, 8, 2, 0, 0, 0)) + chunk(b"IDAT", zlib.compress(raw, 9)) + chunk(b"IEND", b""))


def maps(name, height, value, rough, strength):
    dx = (np.roll(height, -1, 1) - np.roll(height, 1, 1)) * .5
    dy = (np.roll(height, -1, 0) - np.roll(height, 1, 0)) * .5
    n = np.stack([-dx * strength, dy * strength, np.ones_like(height)], -1)
    n /= np.linalg.norm(n, axis=-1, keepdims=True)
    png(name + "_n.png", n * .5 + .5)
    png(name + "_d.png", np.stack([value, rough, np.zeros_like(value)], -1))


def body_maps(size=1536):
    """Overlapping contour feathers, sized in centimetres over the body."""
    v, u = np.mgrid[0:size, 0:size] / size
    ts = np.linspace(0, 1, 400)
    pts = np.array([spline(PATH, t) for t in ts])
    s = np.concatenate([[0], np.cumsum(np.linalg.norm(np.diff(pts, axis=0), axis=1))])
    radii = np.array([spline(RADII, t) for t in ts])
    circ = math.pi * (radii[:, 0] + radii[:, 1])
    length = np.interp(ts, [0, .45, .62, .8, 1], [1.5, 1.35, .8, .5, .34])
    phase = np.concatenate([[0], np.cumsum(np.diff(s) / ((length[1:] + length[:-1]) / 2))])
    q = np.interp(v, ts, phase)
    rng = np.random.default_rng(3)
    noise = rng.random((4096, 3))
    height = np.zeros_like(u)
    value = np.full_like(u, .80)
    done = np.zeros(u.shape, bool)
    # Feathers lie tailward (falling q), each under its headward neighbour.
    for k in (2, 1, 0, -1):
        row = np.floor(q).astype(int) + k
        at = np.interp(row + .5, phase, ts)
        count = np.maximum(6, np.round(np.interp(at, ts, circ) / (np.interp(at, ts, length) * .72))).astype(int)
        col = u * count + .5 * (row % 2)
        cell = np.floor(col).astype(int)
        rnd = noise[(row * 131 + np.mod(cell, count) * 17) % 4096]
        x = (col - cell - .5 + (rnd[..., 0] - .5) * .25) * 2.0          # -1..1 across
        along = (row + 1 - q) + (rnd[..., 1] - .5) * .25               # 0 root, grows to the tip
        reach = 1.95 - .75 * np.abs(x) ** 2.2
        inside = (~done) & (along >= 0) & (along <= reach) & (np.abs(x) < 1.12)
        t = np.clip(along / np.maximum(reach, .1), 0, 1)
        barbs = np.sin((np.abs(x) * 2.2 - along * 3.4 + rnd[..., 2] * 3) * 7.0)
        shaft = np.exp(-(x / .07) ** 2) * (1 - t)
        height[inside] = (.25 + .75 * t + .10 * barbs * (1 - .5 * t) + .35 * shaft - .25 * np.abs(x) ** 3)[inside]
        shade = .72 + .26 * t + .04 * barbs + .14 * (rnd[..., 2] - .5) + .10 * np.exp(-((t - .93) / .07) ** 2)
        value[inside] = shade[inside]
        done |= inside
    soft = (height + np.roll(height, 1, 0) + np.roll(height, -1, 0) + np.roll(height, 1, 1) + np.roll(height, -1, 1)) / 5
    maps("pigeon_body", soft, value, np.clip(.86 - .1 * value + .05 * height, 0, 1), 3.2)


def vane_maps(w=256, h=1024):
    v, u = np.mgrid[0:h, 0:w]
    u, v = u / w, v / h
    x = u * 2 - 1
    shaft = np.exp(-(x / (.075 * (1 - .75 * v))) ** 2)
    rng = np.random.default_rng(5)
    q = v * 150 - np.abs(x) * 24 + np.interp(v, np.linspace(0, 1, 40), rng.random(40)) * 2.5
    barbs = np.sin(q * math.tau / 2.6)
    parted = np.zeros_like(u)
    for at in rng.uniform(.3, .9, 7):
        side = rng.choice((-1, 1))
        parted += np.exp(-((q - (at * 150 - 20)) / 1.1) ** 2) * np.clip((x * side - rng.uniform(.3, .6)) * 3, 0, 1)
    height = .22 * barbs * np.clip(1 - np.abs(x) ** 4, 0, 1) + 1.3 * shaft - .5 * parted
    value = .93 + .06 * barbs - .3 * parted + .12 * shaft - .10 * np.abs(x) ** 3
    maps("pigeon_vane", height, value, .78 - .2 * shaft, 1.6)



def lin(text):
    out = []
    for i in (1, 3, 5):
        c = int(text[i:i + 2], 16) / 255
        out.append(c / 12.92 if c <= 0.04045 else ((c + 0.055) / 1.055) ** 2.4)
    return np.array(out)


BLUE, PALE, SLATE, BAR = lin("#66748c"), lin("#94a0b2"), lin("#3a4152"), lin("#15161c")
RUMP, CORAL, HORN, CERE = lin("#d6d6d2"), lin("#74332f"), lin("#2b2628"), lin("#9d9794")


def step(a, b, x):
    t = np.clip((x - a) / (b - a), 0, 1)
    return t * t * (3 - 2 * t)


def mix(a, b, t):
    t = np.clip(np.asarray(t, float), 0, 1)
    return a + (b - a) * (t[..., None] if t.ndim else t)


# -- reading ------------------------------------------------------------------
raw = open(SOURCE, "rb").read()
jlen = struct.unpack("<I", raw[12:16])[0]
G = json.loads(raw[20:20 + jlen])
BIN = raw[20 + jlen + 8:]
NODES = G["nodes"]
TYPES = {5126: ("<f4", 4), 5123: ("<u2", 2), 5121: ("<u1", 1), 5125: ("<u4", 4)}
COUNT = {"SCALAR": 1, "VEC2": 2, "VEC3": 3, "VEC4": 4, "MAT4": 16}


def read(i):
    a = G["accessors"][i]
    view = G["bufferViews"][a["bufferView"]]
    n = COUNT[a["type"]]
    dtype, size = TYPES[a["componentType"]]
    start = view.get("byteOffset", 0) + a.get("byteOffset", 0)
    stride = view.get("byteStride", size * n)
    out = np.stack([np.frombuffer(BIN, dtype, n, start + k * stride) for k in range(a["count"])])
    if a.get("normalized"):
        out = out / np.iinfo(out.dtype).max
    return out


def qmul(a, b):
    ax, ay, az, aw = a
    bx, by, bz, bw = b
    return np.array([aw * bx + ax * bw + ay * bz - az * by, aw * by - ax * bz + ay * bw + az * bx,
                     aw * bz + ax * by - ay * bx + az * bw, aw * bw - ax * bx - ay * by - az * bz])


def matrix(t, q, s):
    x, y, z, w = q
    m = np.eye(4)
    m[:3, :3] = np.array([[1 - 2 * (y * y + z * z), 2 * (x * y - z * w), 2 * (x * z + y * w)],
                          [2 * (x * y + z * w), 1 - 2 * (x * x + z * z), 2 * (y * z - x * w)],
                          [2 * (x * z - y * w), 2 * (y * z + x * w), 1 - 2 * (x * x + y * y)]]) * np.asarray(s, float)
    m[:3, 3] = t
    return m


def rest(node):
    return (np.array(node.get("translation", [0, 0, 0]), float), np.array(node.get("rotation", [0, 0, 0, 1]), float),
            np.array(node.get("scale", [1, 1, 1]), float))


PARENT = {c: i for i, n in enumerate(NODES) for c in n.get("children", [])}
RIG = next(i for i, n in enumerate(NODES) if n.get("name") == "metarig")


def world(i, top=None):
    m = np.eye(4)
    while i is not None and i != top:
        m = matrix(*rest(NODES[i])) @ m
        i = PARENT.get(i)
    return m


# -- the new frame ------------------------------------------------------------
skin = G["skins"][0]
joints = skin["joints"]
NAMES = np.array([NODES[n]["name"] for n in joints])
ibm = read(skin["inverseBindMatrices"]).reshape(-1, 4, 4).transpose(0, 2, 1)
to_rig = np.linalg.inv(world(RIG))
posed = np.array([to_rig @ world(n) @ ibm[k] for k, n in enumerate(joints)])


def load(prim):
    a = prim["attributes"]
    pos = read(a["POSITION"]).astype(float)
    nor = read(a["NORMAL"]).astype(float)
    j = read(a["JOINTS_0"]).astype(int)
    w = read(a["WEIGHTS_0"]).astype(float)
    w /= w.sum(1, keepdims=True)
    m = np.einsum("vk,vkij->vij", w, posed[j])
    bind = np.einsum("vij,vj->vi", m, np.c_[pos, np.ones(len(pos))])[:, :3]
    nor = np.einsum("vij,vj->vi", m[:, :3, :3], nor)
    nor /= np.linalg.norm(nor, axis=1, keepdims=True) + 1e-12
    dom = NAMES[j[np.arange(len(j)), w.argmax(1)]]
    return {"pos": bind, "nor": nor, "j": j, "w": w, "dom": dom, "idx": read(prim["indices"]).ravel().astype(int),
            "name": G["materials"][prim["material"]]["name"]}


parts = [load(p) for p in G["meshes"][0]["primitives"]]
width = max(p["pos"][:, 0].max() for p in parts) - min(p["pos"][:, 0].min() for p in parts)
K = SPAN / width
D = np.diag([-K, K, -K, 1.0])            # half a turn: the rig faces +z
D[:3, 3] = -D[:3, :3] @ CENTRE

def body_colour(p, nor):
    x, y, z = p[:, 0], p[:, 1], p[:, 2]
    back = np.clip(nor[:, 1], 0, 1)
    c = mix(BLUE, PALE, np.clip(-nor[:, 1], 0, 1) * .5)
    c = mix(c, PALE, back * (1 - step(.02, .06, z)) * .55)
    c = mix(c, RUMP, back * np.exp(-((z + .055) / .02) ** 2))
    c = mix(c, SLATE, step(.045, .08, z))
    mottle = np.sin(x * 160 + z * 110) * np.sin(y * 170 - z * 230)
    neck = step(.022, .042, z) * (1 - step(.066, .084, z)) * step(.055, .08, y)
    return c * (1 + .09 * mottle)[:, None], neck


def components(part):
    key = {}
    weld = np.array([key.setdefault(tuple(np.round(p, 5)), len(key)) for p in part["pos"]])
    up = list(range(len(key)))

    def find(a):
        while up[a] != a:
            up[a] = up[up[a]]
            a = up[a]
        return a

    for tri in part["idx"].reshape(-1, 3):
        a, b, c = (find(weld[v]) for v in tri)
        up[b] = a
        up[find(c)] = a
    return np.array([find(weld[v]) for v in range(len(weld))])


def paint(part):
    p, nor, dom = part["pos"], part["nor"], part["dom"]
    n = len(p)
    colour, neck = body_colour(p, nor)
    uv, bare = np.zeros((n, 2)), np.zeros(n)
    name = part["name"]
    if name == "feeathers":
        pass                                             # refeather() replaces them all
    elif name == "wing":
        arm = step(.045, .075, np.abs(p[:, 0]))
        # Pale blue above, white below, like the coverts that lie on it.
        skin_tone = mix(lin("#bfc3c8"), PALE, step(-.25, .25, nor @ np.array([0.0, .85, .5])))
        colour = mix(colour, skin_tone, arm)
        neck *= 1 - arm
        uv = np.c_[np.abs(p[:, 0]) * 2.2 + .08, .30 + (.05 - p[:, 2]) * 2.0]
    elif name == "body":
        # plumage map: around the body's long axis, and from tail to head
        a = np.arctan2(p[:, 1] - (.06 + .5 * np.clip(p[:, 2], 0, None)), p[:, 0])
        uv = np.c_[(a + math.pi / 2) / math.tau % 1.0, np.clip((p[:, 2] + .10) / .21, 0, 1)]
        # The old bill, a thick wedge, is pulled back into the face; bill() makes the new one.
        line = .0925 + (p[:, 2] - .089) * .75
        bill = (p[:, 2] > .0885) & (p[:, 1] < line + .002) & (p[:, 1] > .070)
        p[bill] += (np.array([0.0, .099, .086]) - p[bill]) * np.clip((p[bill, 2:3] - .089) / .016, 0, 1) * .62
        bill[:] = False
        bare[bill] = 1
        neck[bill] = 0
    else:                                                # the two eyes
        for side in (p[:, 0] < 0, p[:, 0] >= 0):
            mid = p[side].mean(0)
            off = p[side] - mid
            r = max(np.hypot(off[:, 1], off[:, 2]).max(), 1e-6)
            uv[side] = np.c_[off[:, 2], off[:, 1]] / r * .5 + .5
            # a little larger and prouder than modelled, so it reads at race distance
            p[side] = mid + off * np.array([1.0, 2.15, 2.15]) + np.array([np.sign(mid[0]) * .0016, 0, 0])
        neck = np.zeros(n)
        bare[:] = 1
    part["colour"] = np.c_[np.clip(colour, 0, 1), np.clip(neck, 0, 1)]
    part["uv"] = uv
    part["uv2"] = np.c_[bare, np.zeros(n)]


def unwrap(part):
    """Cut the plumage map's seam so no triangle stretches across it."""
    idx = part["idx"].copy().reshape(-1, 3)
    extra, again = [], {}
    n = len(part["pos"])
    for tri in idx:
        u = part["uv"][tri, 0]
        if u.max() - u.min() <= .5:
            continue
        for k in range(3):
            if part["uv"][tri[k], 0] < .5:
                if tri[k] not in again:
                    again[tri[k]] = n + len(extra)
                    extra.append(tri[k])
                tri[k] = again[tri[k]]
    part["idx"] = idx.ravel()
    for key in ("pos", "nor", "j", "w", "colour", "uv", "uv2"):
        part[key] = np.concatenate([part[key], part[key][extra]])
    part["uv"][n:, 0] += 1.0


# -- feathers and feet --------------------------------------------------------
BONE = {n: k for k, n in enumerate(NAMES)}
SOLE = np.array([(to_rig @ world(n))[:3, 3] for n in joints])


def vane(out, root, tip, up, wide, weight, colour, pale, finger=0.0, curl=.10, camber=.22, sweep=0.0, tilt=.12, rows=17, cols=9):
    """One feather: a cambered blade with a rounded tip, seen from above as its front."""
    axis = tip - root
    length = np.linalg.norm(axis)
    axis = axis / length
    up = up - axis * (up @ axis)
    up /= np.linalg.norm(up)
    side = np.cross(axis, up)
    out_way = np.sign(root[0]) or 1.0
    side, up = side * math.cos(tilt) + up * math.sin(tilt) * out_way, up * math.cos(tilt) - side * math.sin(tilt) * out_way
    t = np.linspace(0, 1, rows)[:, None]
    x = np.linspace(-1, 1, cols)[None, :]
    half = .40 + .60 * step(0.0, .30, t)
    half = half * np.sqrt(np.clip(1 - (np.clip(t - .74, 0, 1) / .262) ** 2, 0, 1))
    half = half * (1 - finger * step(.38, .66, t))
    lead = np.where(x * side[0] * out_way > 0, 1 - .45 * finger, 1.0)         # the leading vane is the narrow one
    p = (root + axis * length * t[..., None] + side * (x * half * lead * wide * .5)[..., None]
         - up * (curl * length * t ** 2 + camber * wide * (x * half) ** 2)[..., None])
    p = p + np.array([0.0, 0.0, -1.0]) * (sweep * length * t ** 2)[..., None]
    du, dv = np.gradient(p, axis=1), np.gradient(p, axis=0)
    n = np.cross(du, dv)
    n /= np.linalg.norm(n, axis=-1, keepdims=True) + 1e-12
    flip = (n[rows // 2, cols // 2] @ up) < 0
    n = -n if flip else n
    n[-1] = n[-2]
    base = sum(len(k) for k in out["pos"])
    tt, xx = np.broadcast_to(t, (rows, cols)).ravel(), np.broadcast_to(x, (rows, cols)).ravel()
    a = (np.arange(rows - 1)[:, None] * cols + np.arange(cols - 1)[None, :]).ravel()
    tris = np.stack([a, a + 1, a + cols + 1, a, a + cols + 1, a + cols], 1)
    if flip:
        tris = tris[:, ::-1]
    m = rows * cols
    out["pos"].append(p.reshape(-1, 3))
    out["nor"].append(n.reshape(-1, 3))
    out["idx"].append((tris + base).ravel())
    out["colour"].append(np.c_[np.clip(colour(tt, xx), 0, 1), np.zeros(m)])
    out["uv"].append(np.c_[.5 + xx * .48, tt])
    out["uv2"].append(np.c_[np.zeros(m), np.full(m, pale)])
    out["j"].append(np.tile(weight[0], (m, 1)))
    out["w"].append(np.tile(weight[1], (m, 1)))


def refeather(part):
    """Read each flat card for its axis, width and weights, and lay a new vane there."""
    labels, old = components(part), []
    for label in np.unique(labels):
        m = labels == label
        q, dom = part["pos"][m], part["dom"][m]
        mid = q.mean(0)
        _, _, axes = np.linalg.svd(q - mid, full_matrices=False)
        along = (q - mid) @ axes[0]
        root, tip = q[along.argmin()], q[along.argmax()]
        heart = np.array([mid[0] * .5, .07, .03])
        if np.linalg.norm(root - heart) > np.linalg.norm(tip - heart):
            root, tip = tip, root
        total = np.zeros(len(NAMES))
        np.add.at(total, part["j"][m].ravel(), part["w"][m].ravel())
        top = np.argsort(-total)[:4]
        weight = (top, total[top] / total[top].sum())
        up = axes[2] * (np.sign(axes[2][1]) or 1.0)
        old.append({"mid": mid, "root": root, "tip": tip, "up": up, "long": np.linalg.norm(tip - root), "weight": weight,
                    "tail": any(d.startswith("t_feather") for d in dom) or (abs(mid[0]) < .05 and mid[2] < -.055 and mid[1] < .05)})
    out = {k: [] for k in ("pos", "nor", "idx", "colour", "uv", "uv2", "j", "w")}
    rng = np.random.default_rng(12)
    wing = [f for f in old if not f["tail"] and abs(f["mid"][0]) >= .048]
    for f in wing:       # neighbours agree on which way is up
        near = sorted(wing, key=lambda g: np.linalg.norm(g["mid"] - f["mid"]))[:14]
        f["n"] = np.mean([g["up"] for g in near], 0)
        # Above the quills, or below them? Compare with the flight feathers close by.
        quills = [g for g in wing if g["long"] > .083 and g["mid"][0] * f["mid"][0] > 0]
        ref = min(quills, key=lambda g: abs(g["root"][0] - f["root"][0]))
        f["over"] = (f["root"] - ref["root"]) @ f["n"]
    body = (np.array([BONE["spine_004"], 0, 0, 0]), np.array([1.0, 0, 0, 0]))
    for f in old:
        root, tip, x = f["root"], f["tip"], abs(f["mid"][0])
        tone = .94 + .12 * rng.random()
        if f["tail"]:
            tip = root + (tip - root) * 1.18
            wide = .030
            vane(out, root, tip, f["up"], wide, f["weight"], lambda t, u: mix(BLUE, BAR, step(.70, .80, t) * (1 - step(.95, 1.0, t))) * tone,
                 .12, curl=.03, camber=.12, tilt=.05)
        elif x < .048:
            vane(out, root, tip, f["up"], .030, body, lambda t, u: mix(PALE, BLUE, .4 + .4 * t) * (tone * (.82 + .24 * t))[:, None], .5, curl=.05, camber=.35, tilt=.06)
        elif f["long"] > .083:                                  # quills
            outer = float(step(.180, .235, x))
            reach = 1.0 + .20 * outer
            dark = .25 + .75 * float(step(.14, .20, x))
            vane(out, root, root + (tip - root) * reach, f["n"], .031 - .006 * outer, f["weight"],
                 lambda t, u: mix(mix(PALE, BLUE, .5), mix(SLATE, BAR, .55), np.clip(dark * .85 * step(.12, .5, t) + step(.72, .92, t) * .9, 0, 1)) * tone,
                 .22, finger=.42 * outer, curl=.05 + .05 * outer, camber=.16, sweep=.05 * outer)
        else:
            under = f["over"] < .0015 and f["long"] > .045
            bar = float(1 - step(.150, .172, x))
            if under:                                           # white lining
                drop = f["n"] * -.0045
                vane(out, root + drop, tip + drop, f["n"], .026, f["weight"], lambda t, u: (lin("#bfc3c8") * (tone * (.80 + .20 * t))[:, None]), 0.0, curl=-.04, camber=-.12)
            else:
                lift = f["n"] * .0015
                vane(out, root + lift, root + lift + (tip - root) * 1.12, f["n"], .027, f["weight"],
                     lambda t, u: mix(PALE * tone, BAR, bar * float(f["long"] > .034) * step(.55, .64, t) * (1 - step(.90, .97, t))) * (.86 + .16 * t)[:, None], .9, curl=.05, camber=.24)
    for k in out:
        part[k] = np.concatenate(out[k])
    part["idx"] = part["idx"].astype(int)


def bill(part):
    """A slim dove's bill with a drooped tip, and the two chalky cushions over it."""
    dark = lambda t: (HORN * (1.0 - .35 * t), 1.0)
    base, tip = np.array([0.0, .0965, .094]), np.array([0.0, .0868, .1245])
    line = tip - base
    tube(part, [base, base + line * .45 + [0, .0010, 0], base + line * .82 + [0, .0010, 0], tip - [0, .0012, 0]], [.0062, .0043, .0031, .0006],
         ["beak_001_T", "beak_001_T", "beak_002_T", "beak_002_T"], dark, 26, 14, .92)
    low, end = base - [0, .0040, 0], tip - [0, .0002, .0028]
    line = end - low
    tube(part, [low, low + line * .5 - [0, .0006, 0], low + line * .85, end], [.0052, .0032, .0021, .0005],
         ["beak_001_B", "beak_001_B", "beak_002_B", "beak_002_B"], dark, 22, 14, .62)
    for s in (-1, 1):
        a, b = np.array([s * .0024, .1022, .0955]), np.array([s * .0020, .0978, .1068])
        chalk = lambda t: (CERE * (.62 + .38 * math.sin(math.pi * min(1.0, t + .15))), math.sqrt(max(0.0, 1 - (2 * t - 1) ** 2)) + .02)
        tube(part, [a, a * .5 + b * .5 + [0, .0010, 0], b], [.0022, .0027, .0017], ["beak_001_T"] * 3, chalk, 12, 12, .8)


def tube(part, points, radii, bones, paint_at, rings, sides=12, flat=1.0, bare=1.0):
    """Skinned tube through `points`; `bones` holds one bone name for each."""
    n = len(points) - 1
    base = len(part["pos"])
    path = np.array([spline(points, i / (rings - 1)) for i in range(rings)])
    tangent = np.gradient(path, axis=0)
    tangent /= np.linalg.norm(tangent, axis=1, keepdims=True)
    side = np.cross([0.0, 1.0, 0.0] if abs(tangent[0][1]) < .8 else [0.0, 0.0, 1.0], tangent[0])
    pos, nor, col, uv, j, w = [], [], [], [], [], []
    for i in range(rings):
        t = i / (rings - 1)
        side = side - tangent[i] * (side @ tangent[i])
        side /= np.linalg.norm(side)
        up = np.cross(tangent[i], side)
        r = float(np.interp(t * n, range(n + 1), radii))
        shade, swell = paint_at(t)
        k = min(int(t * n), n - 1)
        blend = float(step(.25, .75, t * n - k))
        for s in range(sides):
            a = math.tau * s / sides
            d = side * math.cos(a) + up * math.sin(a)
            pos.append(path[i] + (side * math.cos(a) + up * math.sin(a) * flat) * r * swell)
            nor.append(d)
            # paler and padded below, darker plates on top
            col.append(np.r_[shade * (1.0 + .10 * math.sin(a) * bare), 0.0])
            uv.append([.2 + .25 * s / sides, .30 + .2 * t])
            j.append([BONE[bones[k]], BONE[bones[k + 1]], 0, 0])
            w.append([1 - blend, blend, 0, 0])
    tris = []
    for i in range(rings - 1):
        for s in range(sides):
            a, b = base + i * sides + s, base + i * sides + (s + 1) % sides
            tris += [[a, b, b + sides], [a, b + sides, a + sides]]
    pos, nor, tris = np.array(pos), np.array(nor), np.array(tris)
    first = tris[0] - base
    if np.cross(pos[first[1]] - pos[first[0]], pos[first[2]] - pos[first[0]]) @ nor[first[0]] < 0:
        tris = tris[:, ::-1]
    part["idx"] = np.concatenate([part["idx"], tris.ravel()])
    for key, more in (("pos", pos), ("nor", nor), ("colour", np.clip(col, 0, 1)), ("uv", uv), ("uv2", np.tile([bare, 0.0], (len(pos), 1))), ("j", j), ("w", w)):
        part[key] = np.concatenate([part[key], np.array(more, part[key].dtype)])


def feet(part):
    dom = np.r_[part["dom"], [""] * (len(part["pos"]) - len(part["dom"]))]
    old = np.array([d.startswith(("t_ring", "t_index", "t_middle", "t_thumb", "toe", "foot")) for d in dom])
    old |= np.array([d.startswith("shin") for d in dom]) & (part["pos"][:, 1] < .024)
    tris = part["idx"].reshape(-1, 3)
    part["idx"] = tris[~old[tris].any(1)].ravel()

    def plates(count, claw=2.0):
        def at(t):
            if t > claw:
                return HORN * 1.1, 1.0
            ring = .5 + .5 * math.cos(math.tau * t * count)
            return CORAL * (.72 + .34 * ring ** .5), .95 + .07 * ring
        return at

    for s, sign in (("_L", 1.0), ("_R", -1.0)):
        knee, ankle, toe = SOLE[BONE["shin" + s]], SOLE[BONE["foot" + s]], SOLE[BONE["toe" + s]]
        mid = knee + (ankle - knee) * .48
        feathered = mix(BLUE, PALE, .35)
        # a feathered thigh that closes round the bare shank
        tube(part, [knee + [0, .014, .004], knee, mid, mid + (ankle - knee) * .06], [.0135, .0115, .0052, .0022],
             ["thigh" + s, "shin" + s, "shin" + s, "shin" + s], lambda t: (feathered * (1 - .15 * t), 1.0), 14, 16, bare=0.0)
        tube(part, [knee + (ankle - knee) * .4, ankle + (knee - ankle) * .22, ankle, toe], [.0030, .0029, .0036, .0040],
             ["shin" + s, "shin" + s, "foot" + s, "toe" + s], plates(11), 45, 14)
        for name, splay, r in (("t_middle", 0.0, .0026), ("t_ring", .0040, .0024), ("t_index", -.0040, .0024), ("t_thumb", 0.0, .0022)):
            chain = [n for n in ("%s_00%d%s" % (name, k, s) for k in (1, 2, 3)) if n in BONE]
            line = [SOLE[BONE[n]].copy() for n in chain]
            run = line[-1] - line[-2]
            run[1] = 0.0
            run /= np.linalg.norm(run)
            pad = line[-1] + run * .0085
            claw = pad + run * .0055 - [0, .0036, 0]
            line = [toe] + line + [pad, claw]
            for k in range(len(line)):                  # spread, so no toe lies on another
                line[k] = line[k] + [sign * splay * k / (len(line) - 1), .0012 if 0 < k < len(line) - 1 else 0.0, 0]
            thick = [r * 1.15] + [r * f for f in np.linspace(1.06, .80, len(line) - 2)] + [r * .10]
            tube(part, line, thick, ["toe" + s] + chain + [chain[-1]] * 2, plates(2.6 * len(line), 1 - .92 / (len(line) - 1)), 12 * len(line), 12, .9)


# -- writing ------------------------------------------------------------------
def write():
    blob = bytearray()
    views, accessors = [], []

    def put(array, kind, ctype, bounds=False):
        array = np.ascontiguousarray(array, TYPES[ctype][0])
        while len(blob) % 4:
            blob.append(0)
        views.append({"buffer": 0, "byteOffset": len(blob), "byteLength": array.nbytes})
        blob.extend(array.tobytes())
        acc = {"bufferView": len(views) - 1, "componentType": ctype, "count": len(array), "type": kind}
        if bounds:
            flat = array.reshape(len(array), -1)
            acc["min"], acc["max"] = [float(v) for v in flat.min(0)], [float(v) for v in flat.max(0)]
        accessors.append(acc)
        return len(accessors) - 1

    turn = D[:3, :3] / K
    prims = []
    for i, part in enumerate(parts):
        pos = part["pos"] @ D[:3, :3].T + D[:3, 3]
        prims.append({"material": i, "indices": put(part["idx"], "SCALAR", 5125), "attributes": {
            "POSITION": put(pos, "VEC3", 5126, True), "NORMAL": put(part["nor"] @ turn.T, "VEC3", 5126),
            "TEXCOORD_0": put(part["uv"], "VEC2", 5126), "TEXCOORD_1": put(part["uv2"], "VEC2", 5126),
            "COLOR_0": put(part["colour"], "VEC4", 5126), "JOINTS_0": put(part["j"], "VEC4", 5121), "WEIGHTS_0": put(part["w"], "VEC4", 5126)}})

    keep = [RIG] + joints
    remap = {old: new for new, old in enumerate(keep)}
    nodes = []
    for old in keep:
        node = {"name": NODES[old]["name"]}
        t, q, s = rest(NODES[old])
        if old == RIG:
            t, q, s = D[:3, 3], np.array([0.0, 1.0, 0.0, 0.0]), np.full(3, K)
        node.update(translation=[float(v) for v in t], rotation=[float(v) for v in q], scale=[float(v) for v in s])
        kids = [remap[c] for c in NODES[old].get("children", []) if c in remap]
        if kids:
            node["children"] = kids
        nodes.append(node)
    nodes.append({"name": "body", "mesh": 0, "skin": 0})
    world_new = [D @ to_rig @ world(n) for n in joints]
    inverse = np.array([np.linalg.inv(m).T for m in world_new]).reshape(-1, 16)

    anim = G["animations"][0]
    channels, samplers = [], []
    for ch in anim["channels"]:
        old, path = ch["target"]["node"], ch["target"]["path"]
        if old == RIG or old not in remap:
            continue
        s = anim["samplers"][ch["sampler"]]
        keys = read(s["output"]).astype(float)
        t, q, scale = rest(NODES[old])
        if path == "rotation":
            out = np.array([qmul(q, k) for k in keys])
            out /= np.linalg.norm(out, axis=1, keepdims=True)
        elif path == "translation":
            out = t + (keys * scale) @ matrix((0, 0, 0), q, (1, 1, 1))[:3, :3].T
        else:
            out = keys * scale
        channels.append({"sampler": len(samplers), "target": {"node": remap[old], "path": path}})
        samplers.append({"input": put(read(s["input"]).ravel(), "SCALAR", 5126, True), "interpolation": "LINEAR",
                         "output": put(out, "VEC4" if path == "rotation" else "VEC3", 5126)})

    doc = {"asset": {"version": "2.0", "generator": "Ant Games tools/assets/vehicles/pigeon.py"}, "scene": 0,
           "scenes": [{"nodes": [0, len(nodes) - 1]}], "nodes": nodes,
           "meshes": [{"name": "body", "primitives": prims}],
           "materials": [{"name": p["name"], "doubleSided": True, "pbrMetallicRoughness": {"metallicFactor": 0.0, "roughnessFactor": 0.8}} for p in parts],
           "skins": [{"joints": [remap[n] for n in joints], "inverseBindMatrices": put(inverse, "MAT4", 5126), "skeleton": 0}],
           "animations": [{"name": anim["name"], "channels": channels, "samplers": samplers}]}
    doc["bufferViews"], doc["accessors"], doc["buffers"] = views, accessors, [{"byteLength": len(blob)}]
    text = json.dumps(doc, separators=(",", ":")).encode()
    text += b" " * (-len(text) % 4)
    blob.extend(b"\0" * (-len(blob) % 4))
    with open(os.path.join(DIR, "pigeon.glb"), "wb") as out:
        out.write(struct.pack("<4sII", b"glTF", 2, 28 + len(text) + len(blob)))
        out.write(struct.pack("<I4s", len(text), b"JSON") + text)
        out.write(struct.pack("<I4s", len(blob), b"BIN\0") + blob)
    print("bones", len(joints), "channels", len(channels), "scale", round(K, 2))
    every = np.concatenate([p["pos"] for p in parts]) @ D[:3, :3].T + D[:3, 3]
    print("cm min", every.min(0).round(1), "max", every.max(0).round(1))


body_maps()
vane_maps()
for part in parts:
    paint(part)
    if part["name"] == "body":
        unwrap(part)
        feet(part)
        bill(part)
    elif part["name"] == "feeathers":
        refeather(part)
write()
