"""The honey find: a shard broken off a honeycomb, cells 5 mm across as bees
build them. Wax and honey are each remeshed into one soft continuous skin."""
import math
import bpy
import numpy as np
from kit import V, lin, smooth as ss

TAU = math.tau
APART = .345                        # centre to centre: .52 cm
CELLS = [((0, 0), .36), ((1, 0), .30), ((0, -1), .42), ((1, -1), .38), ((-1, 0), .33), ((-1, 1), .20), ((0, 1), .24)]
EMPTY, SEALED, RUNS = (-1, 1), (0, -1), (0, 1)


def at(cell):
    q, r = cell
    return np.array([q * APART * .866 - .02, (r + q * .5) * APART - .06])


def hexagon(c, r, y, soft, n=48, wave=0.0):
    a = np.arange(n) / n * TAU
    k = math.cos(math.pi / 6) / np.cos(a % (TAU / 6) - math.pi / 6)
    k = k * (1 - soft) + soft
    return np.stack([c[0] + r * k * np.cos(a), np.broadcast_to(y, n) + wave, c[1] + r * k * np.sin(a)], 1)


def shell(rings):
    """Closed surface through rings, fanned shut at both ends."""
    n = len(rings[0])
    v = np.concatenate(rings + [rings[0].mean(0)[None], rings[-1].mean(0)[None]])
    f = []
    for i in range(len(rings) - 1):
        for s in range(n):
            a, b = i * n + s, i * n + (s + 1) % n
            f += [[a, b, b + n], [a, b + n, a + n]]
    e = len(rings) * n
    for s in range(n):
        f += [[(s + 1) % n, s, e], [e - n + s, e - n + (s + 1) % n, e + 1]]
    return v, f


def fuse(shells, voxel, rounds, keep=.85):
    """Union, by voxels, then relaxed."""
    v, f, base = [], [], 0
    for a, b in shells:
        v.append(a)
        f += [[i + base for i in t] for t in b]
        base += len(a)
    me = bpy.data.meshes.new("fuse")
    me.from_pydata(np.concatenate(v).tolist(), [], f)
    ob = bpy.data.objects.new("fuse", me)
    bpy.context.scene.collection.objects.link(ob)
    m = ob.modifiers.new("r", "REMESH")
    m.mode, m.voxel_size = "VOXEL", voxel
    m = ob.modifiers.new("s", "SMOOTH")
    m.iterations, m.factor = rounds, .5
    ob.modifiers.new("d", "DECIMATE").ratio = keep
    out = bpy.data.meshes.new_from_object(ob.evaluated_get(bpy.context.evaluated_depsgraph_get()))
    out.calc_loop_triangles()
    v = np.array([q.co[:] for q in out.vertices])
    f = np.array([t.vertices[:] for t in out.loop_triangles])
    bpy.data.objects.remove(ob)
    # Outward faces: the signed volume must be positive.
    if np.einsum("ij,ij->i", v[f[:, 0]], np.cross(v[f[:, 1]], v[f[:, 2]])).sum() < 0:
        f = f[:, ::-1]
    return v, f


def lumps(v, scale, seed):
    """Smooth pseudo-noise, -1..1."""
    rng = np.random.default_rng(seed)
    out = np.zeros(len(v))
    for k in range(7):
        d = rng.normal(0, 1, 3)
        out += np.sin(v @ (d / np.linalg.norm(d)) * scale * (1 + .35 * k) + rng.uniform(0, 6)) / 7
    return out * 1.7


def add(p, v, f, mat, colour):
    n = np.zeros_like(v)
    face = np.cross(v[f[:, 1]] - v[f[:, 0]], v[f[:, 2]] - v[f[:, 0]])
    for k in range(3):
        np.add.at(n, f[:, k], face)
    n = n / (np.linalg.norm(n, axis=1, keepdims=True) + 1e-12)
    uv = np.stack([v[f][..., 0] * 1.6 + v[f][..., 2] * .4, v[f][..., 1] * 1.6 + v[f][..., 2] * 1.3], -1)
    p.add(v, f, uv, mat, colour(v, n))


def honeycomb(p):
    out = APART / math.sqrt(3) + .020
    walls = []
    a = np.arange(48) / 48 * TAU
    for (cell, h), ph in zip(CELLS, range(9)):
        c, inner = at(cell), out - .046
        torn = .022 * np.sin(a * 2 + ph) + .014 * np.sin(a * 5 + ph * 2) - .034 * np.clip(np.sin(a * 3 + ph * 4) - .72, 0, 1) / .28      # bitten, not sawn
        walls.append(shell([hexagon(c, out * .95, 0, .15), hexagon(c, out, .06, .04), hexagon(c, out, h - .02, .04, wave=torn), hexagon(c, out - .012, h, .2, wave=torn),
                            hexagon(c, inner + .010, h, .3, wave=torn), hexagon(c, inner, h - .03, .3, wave=torn), hexagon(c, inner, .05, .35), hexagon(c, .02, .045, .35)]))
        if cell == SEALED:
            walls.append(shell([hexagon(c, inner + .02, h - .07, .3)] + [hexagon(c, max((inner + .01) * k, .004), h - .035 + .035 * (1 - k * k), .4) for k in (1, .8, .55, .3, .02)]))
    v, f = fuse(walls, .0095, 4)
    bump = lumps(v, 34, 5) * .5 + lumps(v, 80, 6) * .3
    v = v + np.stack([lumps(v, 13, 1), lumps(v, 13, 2) * .5, lumps(v, 13, 3)], 1) * .006 * np.clip(v[:, 1:2] / .05, 0, 1)
    v = v + (np.stack([lumps(v, 62, 11), lumps(v, 57, 12) * .6, lumps(v, 66, 13)], 1) * .0046 + np.stack([lumps(v, 120, 14), lumps(v, 126, 15), lumps(v, 118, 16)], 1) * .0012)      # kneaded by mandibles
    pale, amber, old = lin("#f0d79c"), lin("#dcb468"), lin("#8a5a28")

    def wax(q, n):
        t = np.clip(q[:, 1] / .34 + bump * .16, 0, 1)[:, None]
        c = (old * (1 - ss(t, 0, .30)) + amber * ss(t, 0, .30)) * (1 - ss(t, .25, .95)) + pale * ss(t, .25, .95)
        grime = ss(lumps(q, 21, 8), .25, .8)[:, None] * .45
        c = c * (1 - grime) + old * grime
        c = c * (1 + .16 * lumps(q, 75, 17)[:, None])
        soil = ss(.085 + .03 * lumps(q, 30, 18) - q[:, 1], 0, .06)[:, None] * .6
        return c * (1 - soil) + lin("#4a3320") * soil
    add(p, v, f, "wax", wax)
    rng = np.random.default_rng(23)
    for _ in range(9):      # crumbs of wax round the break
        t, far, s = rng.uniform(.2, 2.9), rng.uniform(.62, .92), rng.uniform(.010, .030)
        p.blob(V(math.cos(t) * far * .8, s * .5, math.sin(t) * far), V(s * rng.uniform(.8, 1.6), s * .7, s), "wax", (pale if rng.random() < .6 else amber) * rng.uniform(.8, 1.0), 9, 6, .25)
    # Each filled cell: its own pool, tucked into the wax all round and swollen in the middle.
    amberlight = lambda q, n: np.ones_like(q)
    inner = out - .030
    pools = []
    for cell, h in CELLS:
        if cell in (EMPTY, SEALED):
            continue
        c, level = at(cell), h - .030
        dome = [hexagon(c, inner, level - .06, .35), hexagon(c, inner, level - .012, .35)]
        dome += [hexagon(c, max(inner * k, .003), level + .030 * (1 - k ** 2.6) + .020 * k ** 9, .35 + .65 * (1 - k)) for k in (.93, .82, .66, .48, .3, .14, .01)]
        if cell == RUNS:
            pools.append(shell(dome))
        else:
            q, g = fuse([shell(dome)], .011, 4)
            add(p, q, g, "honey", amberlight)
    # The one that has run over: a sheet down the broken face, spreading where it lands.
    c, h = at(RUNS), dict(CELLS)[RUNS]
    path = [(.0, h - .035, .110, .016), (.10, h + .006, .112, .020), (.170, h + .012, .106, .021), (.226, h - .05, .084, .027), (.240, h - .13, .058, .031), (.250, .07, .050, .032), (.280, .030, .105, .026), (.33, .012, .15, .024)]
    path = np.array(path)
    t = np.linspace(0, len(path) - 1, 40)
    path = np.stack([np.interp(t, np.arange(len(path)), path[:, k]) for k in range(4)], 1)
    for _ in range(3):
        path[1:-1] = (path[:-2] + path[1:-1] * 2 + path[2:]) / 4
    rings = []
    b = np.arange(28) / 28 * TAU
    step = np.gradient(path[:, :2], axis=0)
    step /= np.linalg.norm(step, axis=1, keepdims=True)
    for (z, y, w, th), (dz, dy) in zip(path, step):
        rings.append(np.stack([c[0] + np.cos(b) * w, y + np.sin(b) * th * dz, c[1] + z - np.sin(b) * th * dy], 1))
    pools.append(shell(rings))
    ragged = 1 + .10 * np.sin(b * 3 + 1) + .07 * np.sin(b * 7) + .04 * np.sin(b * 11 + 2)      # it runs into the cracks
    for dx, dz, rx, rz, y in ((0, .40, .27, .15, .045), (.17, .34, .15, .13, .036), (-.19, .36, .15, .10, .032), (.07, .50, .15, .09, .030)):
        pools.append(shell([np.stack([c[0] + dx + np.cos(b) * rx * k * ragged, np.full(28, hh), c[1] + dz + np.sin(b) * rz * k * ragged], 1) for k, hh in ((.98, .0), (1.06, .004), (.98, y * .34), (.82, y * .74), (.5, y), (.02, y * 1.05))]))
    v, f = fuse(pools, .0105, 7)
    v[:, 1] = np.maximum(v[:, 1], .001)
    add(p, v, f, "honey", amberlight)


# Parts are drawn at two thirds and enlarged on export: cells here are 5 mm across in the game,
# as in the shard, so six go round a button. RADIUS .34 is the .51 wheel the game measures from.
ROUND = 6
RADIUS = .34
SPREAD = TAU * RADIUS / ROUND / APART
HALF = .112          # half the width of the strip, cut to fit a tyre


def round_wheel(v):
    """From flat comb, laid along z and standing up y, to a tyre of it."""
    turn = v[:, 2] / RADIUS
    r = RADIUS - .012 + v[:, 1]
    return np.stack([v[:, 0], r * np.cos(turn), r * np.sin(turn)], 1)


def coat(p):
    """A strip of the same comb pressed round a tyre: most cells full, honey run over the edge."""
    out = (APART / math.sqrt(3) + .014) * SPREAD
    rng = np.random.default_rng(31)
    a = np.arange(96) / 96 * TAU
    walls, pools = [], []
    for i in range(ROUND):
        z = i * APART * SPREAD
        h, inner = rng.uniform(.055, .078), out - .034
        torn = .007 * np.sin(a * 2 + i) + .005 * np.sin(a * 5 + i * 2)

        def cell(r, y, soft, wave=0.0):
            q = hexagon((0, 0), r, y, soft, n=96, wave=wave)
            side = HALF - (out - r)                   # the knife went through the outer corners
            q[:, 0] = np.clip(q[:, 0], -max(side, .002), max(side, .002))
            q[:, 2] = np.clip(q[:, 2], -r * .87, r * .87) + z
            return q
        s, f = shell([cell(out - .006, 0, .1), cell(out, .012, .04), cell(out, h - .012, .04, torn), cell(out - .007, h, .1, torn), cell(inner + .006, h, .15, torn), cell(inner, h - .014, .2, torn), cell(inner, .022, .2), cell(.12, .016, .3)])
        walls.append((round_wheel(s), f))
        if i == 4:
            continue                                   # an empty cell
        lid = out - .024
        s, f = shell([cell(lid, .010, .2), cell(lid, h - .014, .2)] + [cell(out - (out - lid) - (1 - k) * .10, h - .010 + .016 * (1 - k ** 2.4), .2 + .5 * (1 - k)) for k in (.93, .8, .6, .35, .1)])
        pools.append((round_wheel(s), f))
        if i % 2 == 0:
            side = 1 if i % 4 else -1                  # a run down the side of the tyre
            b = np.arange(20) / 20 * TAU
            at = z + rng.uniform(-.05, .05)
            rings = [np.stack([side * x + np.cos(b) * .013, y + np.sin(b) * w * .4, at + np.sin(b + .5) * w], 1) for x, y, w in ((.060, h, .050), (.095, h + .003, .046), (.118, h - .018, .036), (.124, h - .050, .024), (.123, h - .085, .023), (.121, h - .102, .012))]
            s, f = shell(rings)
            pools.append((round_wheel(s), f))
    v, f = fuse(walls, .0075, 3, .45)
    pale, amber, old = lin("#f0d79c"), lin("#dcb468"), lin("#8a5a28")
    away = np.hypot(v[:, 1], v[:, 2]) - RADIUS
    v = v + np.stack([lumps(v, 13, 1), lumps(v, 13, 2), lumps(v, 13, 3)], 1) * .003

    def wax(q, n):
        t = np.clip(away / .07 + .18 * lumps(q, 34, 5), 0, 1)[:, None]
        c = (old * (1 - ss(t, 0, .30)) + amber * ss(t, 0, .30)) * (1 - ss(t, .25, .95)) + pale * ss(t, .25, .95)
        grime = ss(lumps(q, 21, 8), .3, .9)[:, None] * .35     # it has been on the road
        return c * (1 - grime) + old * grime
    add(p, v, f, "wax", wax)
    v, f = fuse(pools, .0075, 4, .45)
    add(p, v, f, "honey", lambda q, n: np.ones_like(q))
