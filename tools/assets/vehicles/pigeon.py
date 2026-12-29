"""The first race's pigeon: assets/models/vehicles/pigeon.glb and its feather
maps, from the owner's skinned model in source/White_Pigeon.glb.

    python3 tools/assets/vehicles/pigeon.py          (needs numpy)

What it does to the source:
  * turns it to face -z, scales it to 33 cm bill to tail (1 unit = 1 cm), gives
    its wings a dove's span instead of a gull's, and puts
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

from pigeon_plumage import BLUE, PALE, SLATE, Coat, lin, mix, spread, step, tail, wing
from pigeon_contour import contour

HERE = os.path.dirname(__file__)
DIR = os.path.join(HERE, "../../../assets/models/vehicles")
SOURCE = os.path.join(HERE, "source/White_Pigeon.glb")
LENGTH = 33           # bill to tail. A rock dove is twice as wide as it is long; the source is 2.7 times
ARM, QUILL = .62, .815 # so its wing bones are shortened outward by this, its flight feathers less, and their breadth not at all
SHANK = .026          # added below the knee, rig units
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


def maps(name, height, value, rough, strength, each=None):
    dx = (np.roll(height, -1, 1) - np.roll(height, 1, 1)) * .5
    dy = (np.roll(height, -1, 0) - np.roll(height, 1, 0)) * .5
    n = np.stack([-dx * strength, dy * strength, np.ones_like(height)], -1)
    n /= np.linalg.norm(n, axis=-1, keepdims=True)
    png(name + "_n.png", n * .5 + .5)
    png(name + "_d.png", np.stack([value, rough, np.zeros_like(value) if each is None else each], -1))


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
    each = np.full_like(u, .5)               # one number per feather, for the sheen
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
        each[inside] = (rnd[..., 2] * .7 + .3 * t)[inside]
        done |= inside
    soft = (height + np.roll(height, 1, 0) + np.roll(height, -1, 0) + np.roll(height, 1, 1) + np.roll(height, -1, 1)) / 5
    maps("pigeon_body", soft, value, np.clip(.86 - .1 * value + .05 * height, 0, 1), 3.2, each)


def vane_maps(w=256, h=1024):
    v, u = np.mgrid[0:h, 0:w]
    u, v = u / w, v / h
    x = u * 2 - 1
    shaft = np.exp(-(x / (.075 * (1 - .60 * v))) ** 2)
    rng = np.random.default_rng(5)
    q = v * 400 - np.abs(x) * 60 + np.interp(v, np.linspace(0, 1, 40), rng.random(40)) * 2.5
    barbs = np.sin(q * math.tau / 2.6)
    height = .20 * barbs * np.clip(1 - np.abs(x) ** 4, 0, 1) + 1.3 * shaft 
    # Barbs cling together in locks of slightly different grey, with a dark line where two have parted.
    along = v * 46 - np.abs(x) * 7 + np.sign(x) * 3.7 + 60
    lock = np.interp(along, np.arange(140), rng.random(140))
    split = np.interp(along % 1, [0, .06, .94, 1], [1, 0, 0, 1]) * (rng.random(140)[along.astype(int)] > .72) * np.clip(np.abs(x) * 1.6 - .3, 0, 1)
    height = height + .5 * lock - .8 * split
    value = .90 + .06 * barbs + .32 * (lock - .5) - .34 * split - .30 * shaft - .14 * np.abs(x) ** 3
    maps("pigeon_vane", height, value, .78 - .2 * shaft, 1.6)



RUMP, CORAL, HORN, CERE = lin("#d6d6d2"), lin("#74332f"), lin("#2b2628"), lin("#9d9794")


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


HEADS = {str(NAMES[k]): (to_rig @ world(n))[:3, 3] for k, n in enumerate(joints)}


def shorten(p, side, by):
    """Draw points of one wing in toward its shoulder, along the wing only."""
    shoulder = HEADS["Wing_L" if side > 0 else "Wing_R"]
    out = np.array([side * .843, .538, 0.0])                  # from shoulder to wing tip in the rest pose
    along = np.maximum((p - shoulder) @ out, 0.0)
    return p - out * (along * (1 - by))[..., None]


def shorten_bones():
    """Move the joints of each wing the same way; every rotation stays as it was."""
    for node in joints:                                       # parents come before children
        name = NODES[node]["name"]
        if name.startswith(("Wing_0", "w_feather", "n_feather")):
            above = to_rig @ world(PARENT[node])
            head = shorten(HEADS[name], 1 if name.endswith("_L") else -1, ARM)
            NODES[node]["translation"] = [float(v) for v in (np.linalg.inv(above) @ np.r_[head, 1.0])[:3]]
        if name in ("foot_L", "foot_R"):                      # and give it a shank: its toes grew from its belly
            above = to_rig @ world(PARENT[node])
            head = HEADS[name] - np.array([0.0, SHANK, 0.0])
            NODES[node]["translation"] = [float(v) for v in (np.linalg.inv(above) @ np.r_[head, 1.0])[:3]]


parts = [load(p) for p in G["meshes"][0]["primitives"]]
for p in parts:
    if p["name"] == "wing":
        for side in (1, -1):
            m = p["pos"][:, 0] * side > 0
            p["pos"][m] = shorten(p["pos"][m], side, ARM)
shorten_bones()

def forehead(p):
    """The source's crown is a dome that overhangs the bill. A dove's brow slopes into the cere."""
    at, keep = np.array([.074, .082, .088, .094, .099, .104, .109, .114]), np.array([1, .95, .86, .67, .45, .29, .20, .18])
    s = np.mean([np.interp(p[:, 2] + d, at, keep) for d in np.linspace(-.004, .004, 9)], 0)
    h = np.clip(p[:, 1] - .0985, 0, None)
    out = p.copy()
    out[:, 1] -= h * (1 - s) * step(0, .012, h)                     # eased in just above the eye, so there is no crease
    # The brow is drawn back over the cere, the chin hardly at all.
    f = .80 - .62 * step(.086, .102, p[:, 1])
    out[:, 0] *= 1 - .20 * step(.086, .102, p[:, 2]) * step(.0985, .108, p[:, 1])      # rounded off in front, not a block
    ahead = np.clip(p[:, 2] - .0895, 0, None)
    out[:, 2] -= ahead ** 2 / (ahead + .004) * (1 - f)
    return out


def breast(p):
    """A pigeon is all breast: fuller and deeper there, slim again at the belly and the neck."""
    near = np.exp(-((p[:, 2] - .034) / .029) ** 2) * (1 - step(.066, .092, p[:, 1]))
    out = p.copy()
    out[:, 0] *= 1 + .33 * near
    out[:, 1] -= .26 * near * np.clip(.066 - p[:, 1], 0, None)
    out[:, 2] += .0095 * near * step(.02, .05, p[:, 2])
    return out


def bend(place, p, nor):
    """Move points by a function, and turn their normals with it."""
    d = 1e-5
    J = np.stack([(place(p + d * e) - place(p - d * e)) / (2 * d) for e in np.eye(3)], 2)
    n = np.linalg.solve(J.transpose(0, 2, 1), nor[..., None])[..., 0]
    return place(p), n / np.linalg.norm(n, axis=1, keepdims=True)


for p in parts:
    if p["name"] == "body":
        p["pos"], p["nor"] = bend(lambda q: breast(forehead(q)), p["pos"], p["nor"])
K = 109.0                                # rig units to cm, for LENGTH; checked in write()
D = np.diag([-K, K, -K, 1.0])            # half a turn: the rig faces +z
D[:3, 3] = -D[:3, :3] @ CENTRE

def body_colour(p, nor):
    x, y, z = p[:, 0], p[:, 1], p[:, 2]
    back = np.clip(nor[:, 1], 0, 1)
    c = mix(BLUE, PALE, np.clip(-nor[:, 1], 0, 1) * .5)
    c = mix(c, PALE, back * (1 - step(.0, .034, z)) * .55)
    c = mix(c, RUMP, back * np.exp(-((z + .055) / .02) ** 2))
    c = mix(c, SLATE * 1.35, step(.045, .08, z))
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
            # Seated in the head: turned to lie in the skin round it, a low dome.
            face, sign = next(q for q in parts if q["name"] == "body"), np.sign(mid[0])
            close = np.argsort(np.linalg.norm(face["pos"] - mid, axis=1))[:14]
            out = face["nor"][close].mean(0)
            out /= np.linalg.norm(out)
            along = np.array([0.0, 0.0, 1.0]) - out * out[2]
            along /= np.linalg.norm(along)
            above = np.cross(along, out) * sign
            above *= np.sign(above[1])
            seat = face["pos"][close].mean(0)
            seat = mid + out * ((seat - mid) @ out)
            tall = max(np.abs(off[:, 0]).max(), 1e-6)
            p[side] = seat + np.outer(off[:, 2] * 1.75, along) + np.outer(off[:, 1] * 1.75, above) + np.outer(off[:, 0] * sign / tall * .0008 + .0001, out)
            EYES.append((seat, out, along, above, r * 1.75))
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


HINGE = np.array([0.0, .0935, .0965])     # corner of the mouth; the same in race_pigeon.gd


# -- feathers and feet --------------------------------------------------------
BONE = {n: k for k, n in enumerate(NAMES)}
SOLE = np.array([(to_rig @ world(n))[:3, 3] for n in joints])


def refeather(part, skin):
    """Read each flat card for its axis and weights; pigeon_plumage lays the new feathers."""
    labels, old, full = components(part), [], spread(part, len(NAMES))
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
        old.append({"mid": mid, "root": root, "tip": tip, "up": axes[2] * (np.sign(axes[2][1]) or 1.0), "long": np.linalg.norm(tip - root), "w": full[m].mean(0),
                    "tail": any(d.startswith("t_feather") for d in dom) or (abs(mid[0]) < .05 and mid[2] < -.055 and mid[1] < .05)})
    for f in old:
        f["long0"], f["out0"] = f["long"], abs(f["root"][0])
        if not f["tail"]:
            side = np.sign(f["root"][0]) or 1.0
            vane = f["tip"] - f["root"]
            f["root"] = shorten(f["root"], side, ARM)
            axis = np.array([side * .843, .538, 0.0])
            f["tip"] = f["root"] + vane - axis * max(vane @ axis, 0) * (1 - QUILL)
    coat = Coat(12)
    skin_w = spread(skin, len(NAMES))
    for side in (1, -1):
        wing(coat, [f for f in old if not f["tail"]], skin["pos"], skin_w, side)
    tail(coat, [f for f in old if f["tail"] and f["long"] > .06])
    body_part = next(p for p in parts if p["name"] == "body")
    eye_part = next(p for p in parts if p["name"] not in ("body", "wing", "feeathers"))
    body_part["full"] = spread(body_part, len(NAMES))
    skin["full"] = skin_w
    contour(coat, [body_part, skin], [eye_part["pos"][eye_part["pos"][:, 0] * s > 0].mean(0) for s in (1, -1)],
            [k for k, n in enumerate(NAMES) if n.startswith(("thigh", "shin"))])
    # Where the thigh ends its feathers hang loose over the top of the shank.
    for s in ("_L", "_R"):
        knee, ankle, bone = SOLE[BONE["shin" + s]], SOLE[BONE["foot" + s]], np.eye(len(NAMES))[list(NAMES).index("shin" + s)]
        down = (ankle - knee) / np.linalg.norm(ankle - knee)
        mid = knee + (ankle - knee) * .60 * (1 - SHANK / np.linalg.norm(ankle - knee))
        one = np.cross(down, [0, 0, 1.0])
        one /= np.linalg.norm(one)
        two = np.cross(down, one)
        for lay, (back, r0, r1, long) in enumerate(((-.0030, .0040, .0028, .0135), (.0005, .0050, .0026, .0125), (.0035, .0062, .0036, .0110), (.0065, .0074, .0054, .0085))):
            for k in range(11):
                turn = (k + .5 * lay + coat.rng.uniform(-.2, .2)) / 11 * math.tau
                away, tone = one * math.cos(turn) + two * math.sin(turn), coat.rng.uniform(.9, 1.06)
                coat.feather(mid - down * back + away * r0, mid + down * (long * coat.rng.uniform(.8, 1.2) - back) + away * r1, away, np.cross(away, down), .0052, bone, bone,
                             lambda t, x: mix(BLUE, PALE, .45) * tone, 0.0, curl=.0, camber=.12, tilt=.05, blunt=1.6, rows=8, cols=5)
                coat.out["uv2"][-1][:, 0] = coat.rng.uniform(.04, .44)
    # Under the collar the skin sinks, so that none of it shows between the feathers.
    body_part["pos"] = body_part["pos"] - body_part["nor"] * (.0022 * np.clip(body_part["colour"][:, 3:4], 0, 1) * (body_part["uv2"][:, :1] < .5))
    for k, arrays in coat.out.items():
        part[k] = np.concatenate(arrays)
    part["idx"] = part["idx"].astype(int)
    print("feathers", len(coat.out["pos"]), "tris", len(part["idx"]) // 3)


EYES = []


def eye_rings(part):
    """The fleshy rim round each eye, heavier above, where it makes a brow."""
    for seat, out, along, above, r in EYES:
        turn = np.linspace(0, math.tau, 15) + 1.2
        line = [seat + out * (.0002 + .0003 * max(0, math.sin(t))) + along * math.cos(t) * r * .80 + above * math.sin(t) * r * (.78 - .13 * max(0, math.sin(t + .35))) for t in turn]
        thick = [.0004 + .0005 * max(0.0, math.sin(t + .35)) ** 1.5 for t in turn]
        tube(part, line, thick, ["head"] * len(line), lambda t: (lin("#2b272c") * (.92 + .16 * math.sin(t * 90)), 1.0), 60, 10)


def bill(part):
    """A slim dove's bill with a drooped tip, and the two chalky cushions over it."""
    dark = lambda t: (HORN * (.75 + .9 * t), 1.0)          # worn paler toward the point
    start = len(part["pos"])
    base, tip = np.array([0.0, .0965, .094]), np.array([0.0, .0868, .1245])
    line = tip - base
    tube(part, [base - line * .30 + [0, .0004, 0], base + line * .06, base + line * .45 + [0, .0010, 0], base + line * .82 + [0, .0010, 0], tip - [0, .0012, 0]], [.0038, .0057, .0043, .0031, .0006],
         ["beak_001_T", "beak_001_T", "beak_001_T", "beak_002_T", "beak_002_T"], dark, 26, 14, .92)
    low, end = base - [0, .0040, 0], tip - [0, .0002, .0028]
    line = end - low
    tube(part, [low, low + line * .5 - [0, .0006, 0], low + line * .85, end], [.0045, .0032, .0021, .0005],
         ["beak_001_B", "beak_001_B", "beak_002_B", "beak_002_B"], dark, 22, 14, .62)
    # The feathered chin runs forward under the root of the lower half and moves with it.
    mouth_end = len(part["pos"])
    tube(part, [[0, .0925, .0800], [0, .0900, .0895], [0, .0893, .0985], [0, .0893, .1050]], [.0044, .0062, .0050, .0008],
         ["head", "head", "beak_001_B", "beak_001_B"], lambda t: (mix(SLATE, BLUE, .15) * .85, 1.0), 24, 16, .72, bare=0.0)
    # The cheek is solid behind the corner of the mouth: open, no daylight shows through.
    tube(part, [[0, .0935, .0830], [0, .0932, .0895], [0, .0928, .0965], [0, .0918, .1035]], [.0050, .0064, .0054, .0008],
         ["head"] * 4, lambda t: (mix(SLATE, BLUE, .15) * .85, 1.0), 14, 16, .80, bare=0.0)
    # The line of the mouth runs on back into the cheek, as a thin fold.
    for sign in (1, -1):
        fold = []
        for t in np.linspace(0, 1, 7):
            y, z = .0930 - .0022 * t ** 1.5, .0985 - .0105 * t
            r = np.interp(z, [.083, .0895, .0965, .1035], [.0050, .0064, .0054, .0030])
            fold.append([sign * (math.sqrt(max(r * r - (y - .0932) ** 2, 1e-8)) + .0001), y, z])
        tube(part, fold, [.0008, .0009, .0008, .0007, .0006, .0004, .0001], ["head"] * 7, lambda t: (mix(lin("#2a2027"), SLATE * .72, min(1.0, t * 1.5)), 1.0), 24, 8, bare=0.0)
    # Inside the gape it is raw red.
    lips = mouth_end - start
    facing, p = part["nor"][start:mouth_end, 1], part["pos"][start:mouth_end]
    upper = np.arange(lips) < 26 * 14
    mouth = np.where(upper, facing < -.80, facing > .84) & (p[:, 2] < .1165)
    part["colour"][start:mouth_end][mouth, :3] = lin("#a8383a")
    for s in (-1, 1):
        a, b = np.array([s * .0018, .1006, .0950]), np.array([s * .0010, .0966, .1056])
        chalk = lambda t: (CERE * .36 * (.62 + .38 * math.sin(math.pi * min(1.0, t + .15))), math.sqrt(max(0.0, 1 - (2 * t - 1) ** 2)) + .02)
        tube(part, [a, a * .5 + b * .5 + [0, .0004, 0], b], [.0025, .0022, .0008], ["beak_001_T"] * 3, chalk, 22, 16, .62)
    tube(part, [low + [0, .0008, .003], low + line * .32 + [0, .0016, 0], low + line * .62 + [0, .0010, 0]], [.0016, .0019, .0004],
         ["beak_001_B"] * 3, lambda t: (lin("#a5484a"), 1.0), 14, 10, .5)       # tongue
    gape(part)


def gape(part):
    """The flesh that joins the two halves: a pocket from one corner of the mouth
    round the throat to the other. Its upper rim rides on the upper half and its
    lower rim on the jaw, so it opens and folds with them."""
    across, down = 25, 9
    a, v = [g.ravel() for g in np.meshgrid(np.linspace(-1, 1, across), np.linspace(0, 1, down), indexing="ij")]
    out = np.abs(a)
    wide = .0056 - .0024 * step(.35, 1, out)
    corner = .1085 - .0062 * np.sin(math.pi * v) ** .8           # a taut web, cut back between the halves
    z = HINGE[2] + (corner - HINGE[2]) * out ** 2.2
    top, low = .0955 - (z - .094) * .318, .0928 - (z - .094) * .21        # along the middle of each half
    pos = np.c_[np.sin(a * math.pi / 2) * wide, top * (1 - v) + low * v, z]
    deep, flesh, rim = lin("#4a1014"), lin("#a8383a"), lin("#6b4444")
    colour = mix(mix(deep, flesh, step(.25, .75, out)), rim, step(.90, 1.0, out))
    nor = np.c_[-np.sin(a * math.pi / 2) * .8, .5 - v, np.full(len(a), .7)]
    k = (np.arange(across - 1)[:, None] * down + np.arange(down - 1)[None]).ravel() + len(part["pos"])
    tris = np.stack([k, k + down, k + down + 1, k, k + down + 1, k + 1], 1)
    n, part["idx"] = len(a), np.concatenate([part["idx"], tris.ravel()])
    hold = step(0, 1, v)
    more = {"pos": pos, "nor": nor / np.linalg.norm(nor, axis=1, keepdims=True), "colour": np.c_[colour, np.zeros(n)], "uv": np.full((n, 2), .3),
            "uv2": np.tile([1.0, 0.0], (n, 1)), "j": np.tile([BONE["beak_001_T"], BONE["beak_001_B"], 0, 0], (n, 1)), "w": np.c_[1 - hold, hold, np.zeros((n, 2))]}
    for key, value in more.items():
        part[key] = np.concatenate([part[key], np.array(value, part[key].dtype)])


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
            return CORAL * (.90 + .11 * ring ** .4) * (1 + .10 * math.sin(t * 61 + 9 * math.sin(t * 17))), .992 + .01 * ring
        return at

    for s, sign in (("_L", 1.0), ("_R", -1.0)):
        knee, ankle, toe = SOLE[BONE["shin" + s]], SOLE[BONE["foot" + s]], SOLE[BONE["toe" + s]]
        mid = knee + (ankle - knee) * .60 * (1 - SHANK / np.linalg.norm(ankle - knee))
        feathered = mix(BLUE, PALE, .35)
        scales = plates(11)

        def shank(t):                 # feathered down to where it leaves the thigh, never a cut end
            tone, swell = scales(t)
            down = 1 - float(step(.12, .20, t + .018 * math.sin(t * 190)))
            return mix(tone, feathered * .9, down), swell * (1 - .75 * down)

        # a feathered thigh that closes round the bare shank
        tube(part, [knee + [0, .014, .004], knee, mid, mid + (ankle - knee) * .06], [.0135, .0112, .0058, .0029],
             ["thigh" + s, "shin" + s, "shin" + s, "shin" + s], lambda t: (feathered * (1 - .15 * t), 1.0), 14, 16, bare=0.0)
        tube(part, [knee + (ankle - knee) * (.60 * (1 - SHANK / np.linalg.norm(ankle - knee)) + .02), ankle + (knee - ankle) * .22, ankle, toe], [.0024, .0019, .0025, .0031],
             ["shin" + s, "shin" + s, "foot" + s, "toe" + s], shank, 45, 14)
        for name, splay, r in (("t_middle", 0.0, .0023), ("t_ring", .0040, .0021), ("t_index", -.0040, .0021), ("t_thumb", 0.0, .0019)):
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
            thick = [r * 1.15] + [r * f for f in np.linspace(1.0, .64, len(line) - 2)] + [r * .10]
            scutes, joints_n = plates(4.2 * len(line), 1 - .92 / (len(line) - 1)), len(line) - 1

            def knuckled(t, scutes=scutes, joints_n=joints_n):
                tone, swell = scutes(t)
                return tone, swell * (1 + .19 * math.cos(math.tau * t * joints_n)) * (1 if t < .75 else 1 - .1 * (t - .75))
            tube(part, line, thick, ["toe" + s] + chain + [chain[-1]] * 2, knuckled, 18 * len(line), 14, .82)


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
    bird = next(p for p in parts if p["name"] == "feeathers")["pos"]
    shoulder = shorten(HEADS["Wing_L"], 1, 1.0)
    reach = np.linalg.norm(bird[bird[:, 0] > 0] - shoulder, axis=1).max() + shoulder[0]
    long = np.linalg.norm(every[every[:, 2].argmax()] - every[every[:, 2].argmin()])
    print("spread flat", round(reach * 2 * K, 1), "bill to tail", round(long, 1), "ratio", round(reach * 2 * K / long, 2))
    assert abs(long - LENGTH) < 1.0, "adjust K"
    print("cm min", every.min(0).round(1), "max", every.max(0).round(1))


body_maps()
vane_maps()
for part in parts:
    paint(part)
    if part["name"] == "body":
        unwrap(part)
        feet(part)
        bill(part)
eye_rings(next(p for p in parts if p["name"] == "body"))
refeather(next(p for p in parts if p["name"] == "feeathers"), next(p for p in parts if p["name"] == "wing"))
write()
