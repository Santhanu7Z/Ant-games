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
    and moves every contour feather as one piece, so none is stretched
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


BLUE, PALE, SLATE, BAR = lin("#6d7180"), lin("#918f97"), lin("#45464f"), lin("#1e1d22")
RUMP, CORAL, HORN, CERE = lin("#d6d6d2"), lin("#c2534c"), lin("#2e282a"), lin("#e2dad2")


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

# Leading and trailing edge of the open wing, by distance from the middle.
wing = np.concatenate([p["pos"] for p in parts if p["name"] in ("wing", "feeathers")])
wing = wing[(np.abs(wing[:, 0]) > .03) & (wing[:, 2] > -.075)]
EDGES = np.linspace(.03, .34, 14)
MIDS = (EDGES[1:] + EDGES[:-1]) / 2
LEAD, TRAIL = [], []
for lo, hi in zip(EDGES, EDGES[1:]):
    z = wing[(np.abs(wing[:, 0]) >= lo) & (np.abs(wing[:, 0]) < hi), 2]
    LEAD.append(np.percentile(z, 98) if len(z) else 0.0)
    TRAIL.append(np.percentile(z, 2) if len(z) else 0.0)


def wing_colour(p, whole=None):
    """Pale grey wing, two black bars across the inner half, dark flight feathers."""
    x = np.abs(p[:, 0])
    lead, trail = np.interp(x, MIDS, LEAD), np.interp(x, MIDS, TRAIL)
    f = np.clip((lead - p[:, 2]) / np.maximum(lead - trail, .01), 0, 1)
    c = mix(mix(BLUE, PALE, step(.05, .3, f)), SLATE, step(.20, .29, x))
    inner = 1 - step(.175, .215, x)
    if whole is not None:       # a feather is nearly all bar or not at all: clean bands
        x = np.abs(whole[:, 0])
        inner = 1 - step(.175, .215, x)
        lead, trail = np.interp(x, MIDS, LEAD), np.interp(x, MIDS, TRAIL)
        f = np.clip((lead - whole[:, 2]) / np.maximum(lead - trail, .01), 0, 1)
    bars = step(.40, .45, f) * (1 - step(.60, .65, f)) + step(.72, .77, f) * (1 - step(.91, .95, f))
    c = mix(c, BAR, bars * inner)
    return mix(c, BAR, step(.90, .99, f) * .8 + step(.245, .31, x) * .85)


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
        labels = components(part)
        for label in np.unique(labels):
            m = labels == label
            q = p[m]
            mid = q.mean(0)
            _, _, axes = np.linalg.svd(q - mid, full_matrices=False)
            along, across = (q - mid) @ axes[0], (q - mid) @ axes[1]
            # the root is the end nearer the breast
            ends = [q[along.argmin()], q[along.argmax()]]
            heart = np.array([mid[0] * .5, .07, .03])
            if np.linalg.norm(ends[0] - heart) > np.linalg.norm(ends[1] - heart):
                along = -along
            t = (along - along.min()) / max(np.ptp(along), 1e-6)
            uv[m] = np.c_[.5 + across / max(np.abs(across).max(), 1e-6) * .5, t]
            if abs(mid[0]) < .05 and mid[2] < -.05:      # tail
                c = mix(BLUE, SLATE, t)
                colour[m] = mix(c, BAR, step(.68, .76, t) * (1 - step(.93, .98, t)))
                neck[m] = 0
            elif abs(mid[0]) > .035:
                colour[m] = wing_colour(q, mid + (q - mid) * .3) * (.93 + .14 * ((label * 0.6180339) % 1.0)) * (.9 + .16 * t)[:, None]
                neck[m] = 0
            else:
                colour[m] *= (.92 + .16 * t)[:, None]
    elif name == "wing":
        arm = step(.045, .075, np.abs(p[:, 0]))
        colour = mix(colour, wing_colour(p), arm)
        neck *= 1 - arm
        uv = np.c_[np.abs(p[:, 0]) * 2.2 + .08, .30 + (.05 - p[:, 2]) * 2.0]
    elif name == "body":
        # plumage map: around the body's long axis, and from tail to head
        a = np.arctan2(p[:, 1] - (.06 + .5 * np.clip(p[:, 2], 0, None)), p[:, 0])
        uv = np.c_[(a + math.pi / 2) / math.tau % 1.0, np.clip((p[:, 2] + .10) / .21, 0, 1)]
        # The bill is the wedge under the blunt forehead; draw it out to a point.
        line = .0925 + (p[:, 2] - .089) * .75
        bill = (p[:, 2] > .0885) & (p[:, 1] < line) & (p[:, 1] > .075)
        colour[bill] = HORN
        cere = (p[:, 2] > .093) & (p[:, 1] >= line - .002) & (p[:, 1] < line + .0065) & (np.abs(p[:, 0]) < .0085) & (p[:, 1] > .08)
        colour[cere] = CERE
        out = np.array([0.0, -.62, .78])
        along = np.clip(((p - [0.0, .092, .09]) @ out) / .019, 0, 1)
        p[bill] += out * (along[bill] ** 2 * .007)[:, None]
        bill = bill | cere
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


def settle_feathers(part):
    """One weight for a whole feather. Those over the flank stay with the body
    when the wing lifts, instead of hanging from it."""
    labels = components(part)
    for label in np.unique(labels):
        m = labels == label
        mid = part["pos"][m].mean(0)
        if abs(mid[0]) < .048 and mid[2] > -.075 and mid[1] > .05:
            part["j"][m], part["w"][m] = [BONE["spine_004"], 0, 0, 0], [1, 0, 0, 0]
            continue
        total = np.zeros(len(NAMES))
        np.add.at(total, part["j"][m].ravel(), part["w"][m].ravel())
        top = np.argsort(-total)[:4]
        part["j"][m], part["w"][m] = top, total[top] / total[top].sum()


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
    elif part["name"] == "feeathers":
        settle_feathers(part)
write()
