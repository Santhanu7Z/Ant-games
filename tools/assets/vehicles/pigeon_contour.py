"""The pigeon's contour feathers: head, neck, breast, back, belly and thighs.

Each is a real feather rooted on the skin, scattered evenly, pointing tailward
and lying on the ones behind it. They grow from scales on the face to broad
soft shields on the breast. Used by pigeon.py; lengths in the rig's units.
"""
import numpy as np
from pigeon_plumage import mix, step, unit, PALE

FACE = np.array([0.0, .092, .097])           # where the bill comes out
DENSE = 260000


def size_at(p):
    """Length of the feather rooted at each point."""
    z = p[:, 2]
    long = .0027 + .0041 * (1 - step(.046, .080, z))
    long = long + .0080 * (1 - step(.010, .046, z))
    long = long + .0016 * step(.026, .040, z) * (1 - step(.060, .078, z))      # the neck's hackles, longer and laid open
    return long * (.62 + .38 * step(.006, .026, np.linalg.norm(p - FACE, axis=1)))


def scatter(part, rng):
    """Points on the feathered skin: place, normal, weights, spacing kept by size."""
    tris = part["idx"].reshape(-1, 3)
    tris = tris[(part["uv2"][tris, 0] < .5).all(1)]
    a, b, c = (part["pos"][tris[:, k]] for k in range(3))
    area = np.linalg.norm(np.cross(b - a, c - a), axis=1)
    size = size_at((a + b + c) / 3)
    pick = rng.choice(len(tris), DENSE, p=area / size ** 2 / (area / size ** 2).sum())
    u = rng.random((DENSE, 2))
    u = np.where(u.sum(1, keepdims=True) > 1, 1 - u, u)
    share = np.c_[1 - u.sum(1), u]
    read = lambda v: np.einsum("nk,nk...->n...", share, v[tris[pick]])
    return read(part["pos"]), unit(read(part["nor"])), read(part["full"]), read(part["colour"])


def contour(coat, skins, eyes, thigh_bones):
    """skins: the body, then the bare skin of the wings, feathered only by the shoulder."""
    rng = coat.rng
    pos, nor, full, tints = (np.concatenate(v) for v in zip(*(scatter(skin, rng) for skin in skins)))
    arm = np.arange(len(pos)) >= DENSE
    size = size_at(pos) * np.where(np.arange(len(pos)) >= DENSE, .62, 1.0)
    size = size * (1 - .50 * step(.2, .9, full[:, thigh_bones].sum(1)))        # small and tight down the thigh
    size = size * (1 - .58 * step(-.020, -.045, pos[:, 2]))                    # and where the tail grows out
    leg = full[:, thigh_bones].sum(1) * (1 - step(.030, .044, pos[:, 1]))
    thigh = full[:, thigh_bones].sum(1)
    seam = np.clip(4 * thigh * (1 - thigh), 0, 1)           # where thigh meets belly: short, so none is dragged
    cell, grid = .006, {}
    for i, key in enumerate(map(tuple, np.floor(pos / cell).astype(int))):
        grid.setdefault(key, []).append(i)

    def near(p, r):
        lo, hi = np.floor((p - r) / cell).astype(int), np.floor((p + r) / cell).astype(int)
        out = [grid.get((x, y, z), ()) for x in range(lo[0], hi[0] + 1) for y in range(lo[1], hi[1] + 1) for z in range(lo[2], hi[2] + 1)]
        return np.array([i for g in out for i in g], int)

    dead = np.zeros(len(pos), bool)
    for eye in eyes:
        dead |= np.linalg.norm(pos - eye, axis=1) < .0066
    dead |= (np.linalg.norm(pos - FACE, axis=1) < .0042) | (leg > .5) & (pos[:, 1] < .012)
    dead |= arm & ((abs(pos[:, 0]) > .075) | (nor[:, 2] > .35) & (abs(pos[:, 0]) > .046))      # not on the leading edge
    base, neck = tints[:, :3], tints[:, 3]
    sleek = step(.030, .060, pos[:, 2])            # tight and narrow on head and neck, broad and loose behind
    laid = 0
    for i in range(len(pos)):
        if dead[i]:
            continue
        p, n, long = pos[i], nor[i], size[i] * rng.uniform(1.18, 1.32) * (1 + .22 * sleek[i]) * (1 - .42 * seam[i])
        around = near(p, size[i] * .42)
        dead[around[np.linalg.norm(pos[around] - p, axis=1) < size[i] * (.37 - .13 * seam[i])]] = True
        flow = mix(np.array([0.0, -.22, -1.0]), np.array([0.0, -1.0, -.25]), float(step(.45, 1.0, leg[i])))
        flow = flow + rng.normal(0, .022, 3)
        flow = flow - n * (flow @ n)
        if np.linalg.norm(flow) < .15:       # the very front, where they part
            flow = np.array([np.sign(p[0]) * .3, -1.0, 0]) - n * (np.array([np.sign(p[0]) * .3, -1.0, 0]) @ n)
        flow = unit(flow)
        lift = long * rng.uniform(.035, .06) * (.6 if arm[i] else 1.0) * (1.5 - .7 * sleek[i]) * (.35 if p[2] < -.018 else 1.0)
        end = p + flow * long
        there = near(end, .010)
        there = there[nor[there] @ n > .1] if len(there) else there
        if len(there):
            k = there[np.linalg.norm(pos[there] - end, axis=1).argmin()]
            drop, w_tip = np.clip((end - pos[k]) @ n, -long * .12, long * (.42 - .39 * seam[i])) - lift, full[k]
            if arm[i] or np.abs(full[i] - full[k]).sum() > (.25 if p[2] < -.010 or seam[i] > .15 else .7):       # its tip lies on something that moves on its own
                w_tip = full[i]
        else:
            if p[2] < .02:            # nothing under its tip: it would stand off the body by itself
                continue
            drop, w_tip = 0.0, full[i]
        tone, warm = rng.uniform(.97, 1.03), rng.uniform(-.015, .015)
        tint = base[i] * tone * (1 + np.array([warm, 0, -warm]))
        rim = mix(tint, PALE, .07 * (1 - neck[i]) * (1 - .6 * sleek[i]))
        colour = lambda t, x: mix(mix(tint * 1.05, tint, step(.3, .7, t)), rim, step(.80, .97, t + .10 * x * x))
        if p[2] < -.012 and np.linalg.norm(end - n * drop - pos[near(end, .006)], axis=1).min(initial=1) > .0026:
            continue                  # by the tail: its tip would hang in the air
        wide = long * rng.uniform(.78, .88) * (1 - .24 * sleek[i]) * (1 - .40 * float(step(-.022, -.046, p[2])))      # narrow and pointed over the tail
        fine = long > .012
        coat.feather(p + n * long * .012, end, n, np.array([1.0, 0, 0]), wide, full[i], w_tip, colour, curl=drop / long, camber=.08,
                     tilt=rng.normal(0, .008 + .02 * sleek[i]), blunt=1.8 - .4 * float(step(-.022, -.046, p[2])), deep=.62 - .40 * sleek[i] + 1.05 * neck[i], rows=10 if fine else 7, cols=7 if fine else 5)
        # Shaded mostly by the body under it, so the coat reads as one soft form.
        coat.out["nor"][-1] = unit(coat.out["nor"][-1] * (.38 - .24 * sleek[i] + .38 * neck[i]) * (1 - .9 * max(seam[i], thigh[i])) + n * (.62 + .24 * sleek[i] - .36 * neck[i]))
        coat.out["colour"][-1][:, 3] = np.clip(neck[i] * rng.uniform(.86, 1.04), 0, 1)
        coat.out["uv2"][-1][:, 0] = rng.uniform(.04, .44)          # marks a contour feather, and gives it its own number
        laid += 1
    print("contour feathers", laid)
