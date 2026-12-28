"""Build finds: python tools/assets/vehicles/build_junk.py [id ...]"""
import os
import sys
sys.path.insert(0, os.path.dirname(__file__))
import numpy as np
from kit import V, Part, reset
from build_parts import finish, place, simple
import comb as C
import junk as J
import parts as P


def two(name, seed, still, moving, node, at, also=None, **kw):
    """A fixed body and one object the game moves, by name."""
    a, b = Part(seed), Part(seed + 1)
    still(a)
    moving(b)
    a, b = a.object("static"), b.object(node)
    objs = [a, b]
    if also:       # a third object: (shapes, name)
        c = Part(seed + 2)
        also[0](c)
        objs.append(c.object(also[1]))
    place(objs[1:], at)
    finish(name, objs, **kw)


def mast_sail(p):
    p.twig(V(0, -.05, 0), V(.02, 1.16, .01), .060, .014, .82, 14)
    p.lash(V(0, .08, 0), V(1, 0, 0), V(0, 0, 1), .09, .09, 5, .018)
    q = Part(5)
    J.sail_rig(q, .70, .06)
    for v, f, u, m, c in q.chunks:
        p.chunks.append((v + V(0, 1.12, 0), f + p.n, u, m, c))
    p.n += q.n


BUILD = {
    "spoon": lambda: simple("part_spoon", 301, J.spoon, None),
    "fits": lambda: [simple("fit_spoon_r", 302, J.fit_spoon_rear, None), simple("fit_spoon_f", 303, J.fit_spoon_front, None), simple("fit_spoon_m", 304, J.fit_spoon_middle, None),
                     simple("fit_spoon_nose", 305, J.fit_spoon_nose, None), simple("fit_middle", 306, J.fit_middle, None), simple("fit_tail", 300, J.fit_tail, None),
                     simple("fit_tin_lid_f", 307, lambda p: J.fit_lid(p, -.86), None), simple("fit_tin_lid_r", 308, lambda p: J.fit_lid(p, .86), None), simple("fit_tin_lid_m", 309, lambda p: J.fit_lid(p, 0), None)],
    "tiller": lambda: [simple("fit_tiller", 334, J.tiller, None, reach=.1), simple("fit_footrest", 335, J.footrest, None, reach=.1), simple("fit_grab", 336, J.grab, None, reach=.1)],
    "tin_lid": lambda: simple("part_tin_lid", 310, J.tin_lid, None),
    "pencil": lambda: simple("part_pencil", 311, J.pencil_mast, None),
    "cocktail_stick": lambda: simple("part_cocktail_stick", 332, J.cocktail_stick, None),
    "wrap_sail": lambda: [two("part_wrap_sail", 312, J.sail_rig, J.sail_cloth, "sail", V(0, -.15, -.13), also=(J.sail_sheets, "sheets"), reach=.25, strength=.6),
                          two("part_wrap_sail_mast", 314, mast_sail, lambda p: J.sail_cloth(p, .70, .92, .32), "sail", V(0, .97, -.12), also=(lambda p: J.sail_sheets(p, .70, .92, .32, V(-.06, -.12, .34)), "sheets"), reach=.25, strength=.6)],
    "band_drive": lambda: two("part_band_drive", 316, lambda p: (J.band_frame(p), p.grow(1.3)), J.band_stub, "spin_x", V(0, .27, .10), reach=.25),
    "toy_wheel": lambda: simple("part_toy_wheel", 318, J.toy_wheel, None, reach=.12, strength=.8),
    "coin": lambda: [simple("part_coin", 319, lambda p: (J.coin(p), J.coin_strap(p)), None, reach=.08, strength=.7)],
    "paperclip": lambda: [simple("part_paperclip", 321, lambda p: (J.clip_runner(p), p.grow(1.3)), None, reach=.15), simple("part_paperclip_side", 322, J.clip_outrigger, None, reach=.15)],
    "feather": lambda: simple("part_feather", 323, lambda p: (J.feather(p), p.grow(2.1)), None, reach=.08, strength=.4),
    "cap_tub": lambda: simple("part_bottle_cap_seat", 333, P.cap_tub, None, reach=.3, strength=.8),
    "toy_brick": lambda: simple("part_toy_brick", 324, lambda p: J.toy_block(p, (1.0, .44, .93)), None, reach=.2, strength=.6),
    "windup_motor": lambda: two("part_windup_motor", 325, lambda p: (J.motor_body(p), p.grow(1.7)), lambda p: (J.motor_key(p), p.grow(2.0)), "spin_x", V(.42, .425, .22), reach=.25),
    "honey": lambda: [simple("part_honey_coat", 327, J.honey_coat, None, strength=0.0), simple("part_honey", 328, lambda p: (C.honeycomb(p), p.grow(.96)), None, reach=.15, strength=.5)],
    "tube_cap": lambda: simple("part_tube_cap", 9, P.tube_cap, None, reach=.15, strength=.8),
    "burr": lambda: [simple("part_burr", 329, lambda p: J.burr(p, r=.25), None, reach=.08)],
    "rubber_band": lambda: simple("part_rubber_band", 331, lambda p: (J.rubber_band(p), p.grow(V(2.2, 1.3, 2.2))), 0.0),
}


if __name__ == "__main__":
    reset()
    for id in sys.argv[1:] or BUILD:
        BUILD[id]()
        print("BUILT", id, flush=True)
