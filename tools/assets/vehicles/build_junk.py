"""Build finds: python tools/assets/vehicles/build_junk.py [id ...]"""
import os
import sys
sys.path.insert(0, os.path.dirname(__file__))
import numpy as np
from kit import V, Part, reset
from build_parts import finish, place, simple
import junk as J
import parts as P


def two(name, seed, still, moving, node, at, **kw):
    """A fixed body and one object the game moves, by name."""
    a, b = Part(seed), Part(seed + 1)
    still(a)
    moving(b)
    a, b = a.object("static"), b.object(node)
    place([b], at)
    finish(name, [a, b], **kw)


def mast_sail(p):
    p.twig(V(0, -.05, 0), V(.02, 1.0, .01), .052, .014, .82, 14)
    p.lash(V(0, .08, 0), V(1, 0, 0), V(0, 0, 1), .09, .09, 5, .018)
    q = Part(5)
    J.sail_rig(q, .55)
    for v, f, u, m, c in q.chunks:
        p.chunks.append((v + V(0, .97, 0), f + p.n, u, m, c))
    p.n += q.n


def cap(p):
    P.cap_wheel(p)


BUILD = {
    "spoon": lambda: simple("part_spoon", 301, J.spoon, None),
    "fits": lambda: [simple("fit_spoon_r", 302, J.fit_spoon_rear, None), simple("fit_spoon_f", 303, J.fit_spoon_front, None), simple("fit_spoon_m", 304, J.fit_spoon_middle, None),
                     simple("fit_spoon_nose", 305, J.fit_spoon_nose, None), simple("fit_middle", 306, J.fit_middle, None),
                     simple("fit_tin_lid_f", 307, lambda p: J.fit_lid(p, -.86), None), simple("fit_tin_lid_r", 308, lambda p: J.fit_lid(p, .86), None), simple("fit_tin_lid_m", 309, lambda p: J.fit_lid(p, 0), None)],
    "tin_lid": lambda: simple("part_tin_lid", 310, J.tin_lid, None),
    "pencil": lambda: simple("part_pencil", 311, J.pencil_mast, None),
    "wrap_sail": lambda: [two("part_wrap_sail", 312, J.sail_rig, J.sail_cloth, "sail", V(0, -.05, -.17), reach=.25, strength=.6),
                          two("part_wrap_sail_mast", 314, mast_sail, lambda p: J.sail_cloth(p, .55, .72, .24, .20), "sail", V(0, .92, -.17), reach=.25, strength=.6)],
    "band_drive": lambda: two("part_band_drive", 316, J.band_frame, J.band_stub, "spin_x", V(0, .40, .15), reach=.25),
    "toy_wheel": lambda: simple("part_toy_wheel", 318, J.toy_wheel, None, reach=.12, strength=.8),
    "coin": lambda: [simple("part_coin", 319, lambda p: (J.coin(p), J.coin_strap(p)), None, reach=.08, strength=.7), simple("pickup_coin", 319, _flat_coin, 0.0, reach=.08, strength=.7)],
    "paperclip": lambda: [simple("part_paperclip", 321, J.clip_runner, None, reach=.15), simple("part_paperclip_side", 322, J.clip_outrigger, None, reach=.15)],
    "feather": lambda: simple("part_feather", 323, J.feather, None, reach=.08, strength=.4),
    "toy_brick": lambda: simple("part_toy_brick", 324, J.toy_block, None, reach=.2, strength=.6),
    "windup_motor": lambda: two("part_windup_motor", 325, J.motor_body, J.motor_key, "spin_x", V(.24, .25, .13), reach=.25),
    "honey": lambda: [simple("part_honey_coat", 327, J.honey_coat, None, strength=0.0), simple("part_honey", 328, J.honey_dab, None, reach=.15, strength=.5)],
    "burr": lambda: [simple("part_burr", 329, lambda p: J.burr(p), None, reach=.08), simple("part_burr_coat", 330, J.burr_coat, None, reach=.08)],
    "rubber_band": lambda: simple("part_rubber_band", 331, J.rubber_band, 0.0),
}


def _flat_coin(p):
    J.coin(p)
    p.chunks = [(np.stack([v[:, 1], v[:, 0] + .035, -v[:, 2]], 1), f, u, m, c) for v, f, u, m, c in p.chunks]


if __name__ == "__main__":
    reset()
    for id in sys.argv[1:] or BUILD:
        BUILD[id]()
        print("BUILT", id, flush=True)
