"""Build mounted cart parts and pickups: python tools/assets/vehicles/build_parts.py"""
import math
import os
import sys
import numpy as np
import bpy
sys.path.insert(0, os.path.dirname(__file__))
from kit import V, Part, bake_ao, export, lin, reset
import parts as P

WHEEL_COLORS = ["#efe0bd", "#b23a2c", "#3a6f9c", "#d9983a"]


def finish(name, objs, floor=None, **kw):
    bpy.context.view_layer.update()
    bake_ao(objs, floor=floor, **kw)
    export(name, objs)
    reset()


def simple(name, seed, fn, floor=0.0, **kw):
    p = Part(seed)
    fn(p)
    finish(name, [p.object(name)], floor, **kw)


def button(name, color=None, r=.34):
    p = Part(5)
    P.button_wheel(p, r)
    ob = p.object(name)
    P.cut_holes(ob, r)
    if color is not None:
        for d in ob.data.color_attributes["Color"].data:
            d.color = (*(np.array(d.color[:3]) * lin(color)), 1)
    q = Part(6)
    P.button_thread(q, r, .045 * r / .34)
    return [ob, q.object(name + "_thread")]


def place(objs, loc, rotation=(0, 0, 0)):
    """Godot-space position; rotation is a Blender euler."""
    from mathutils import Euler, Matrix
    m = Matrix.Translation((loc[0], -loc[2], loc[1])) @ Euler(rotation).to_matrix().to_4x4()
    for o in objs:
        o.matrix_world = m


def wheels():
    finish("wheel_button", button("button"), reach=.12, strength=.8)
    simple("wheel_cap", 7, P.cap_wheel, None, reach=.12, strength=.8)
    simple("wheel_washer", 8, P.washer_wheel, None, reach=.12, strength=.8)


def drives():
    # Thread: a reel across the tail that unwinds to the rear axle.
    st, sp = Part(11), Part(12)
    P.spool(sp, .31, .215)
    c = V(0, .86, 1.16)
    for s in (-1, 1):
        st.twig(V(s * .37, .52, .86), V(s * .37, .90, 1.20), .044, .01, .9)
        st.twig(V(s * .37, .42, 1.02), V(s * .375, .97, 1.15), .040, .01, .9)
        st.lash(V(s * .37, .86, 1.155), V(0, 1, 0), V(0, 0, 1), .085, .085, 4, .014)
    st.twig(V(-.47, .86, 1.16), V(.47, .86, 1.16), .036, .004, .95)
    for x in (-.05, .02):
        st.tube([V(x, .70, 1.05), V(x, .55, .90), V(x, .40, .72), V(x, .345, .70)], .014, "thread", (1, 1, 1), 6, (1, 7))
    st.lash(V(-.01, .345, .66), V(0, 1, 0), V(0, 0, 1), .062, .062, 6, .015, tail=False)
    a, b = st.object("static"), sp.object("spin")
    place([b], c)
    finish("drive_thread", [a, b], 0.0)
    # Seed: two maple keys spinning on a forked mast.
    st, sp = Part(13), Part(14)
    st.twig(V(0, .42, .84), V(0, 1.36, 1.12), .054, .015, .8)
    st.twig(V(-.28, .50, .90), V(-.01, 1.02, 1.03), .036, .01, .85)
    st.twig(V(.28, .50, .90), V(.01, 1.00, 1.03), .036, .01, .85)
    st.lash(V(0, 1.02, 1.03), V(1, 0, 0), V(0, 0, 1), .085, .085, 5, .015)
    st.twig(V(0, 1.26, 1.00), V(0, 1.265, 1.30), .034, .003, .9)
    st.lash(V(0, 1.265, 1.10), V(1, 0, 0), V(0, 1, 0), .07, .07, 4, .014)
    for i in range(3):
        t = i / 3 * math.tau
        d = V(math.cos(t), math.sin(t), 0)
        P.samara(sp, d * .02, d + V(0, 0, .06), V(0, 0, 1) + np.cross(V(0, 0, 1), d) * .45, .56, .20, 1.0 - i * .05)
    sp.blob(V(0, 0, .02), V(.07, .07, .06), "bark", (1, 1, 1), 12, 8, .05)
    a, b = st.object("static"), sp.object("spin")
    place([b], V(0, 1.265, 1.33))
    finish("drive_seed", [a, b], 0.0)
    # Spring: a pen spring kicks a button plate against the tail.
    st, sp, pl = Part(15), Part(16), Part(17)
    st.twig(V(-.46, .70, .99), V(.46, .70, .99), .062, .008, .93)
    for s in (-1, 1):
        st.twig(V(s * .30, .46, .84), V(s * .30, .47, 1.62), .042, .01, .85)
        st.lash(V(s * .30, .585, .985), V(0, 1, 0), V(0, 0, 1), .19, .08, 4, .014)
    P.coil(sp, V(0, 0, 0), V(0, 0, .50), .205, .026, 6.5, "steel", lin("#e3e6e6"))
    a, b = st.object("static"), sp.object("coil")
    place([b], V(0, .72, 1.03))
    plate = button("plate", "#b23a2c", .27)
    for o in plate:
        o.rotation_mode = "XYZ"
    place(plate, V(0, .72, 1.56), (0, 0, -math.pi / 2))
    finish("drive_spring", [a, b] + plate, 0.0)


def pickups():
    def twig(p):
        for i, (x, y) in enumerate(((-.14, .085), (.02, .08), (.17, .09), (-.06, .215), (.10, .22), (.02, .345))):
            j = p.rng.uniform(-.06, .06)
            p.twig(V(x - j, y, .56 + j), V(x + j, y, -.56 + j), .078, .02, .84, 11, i % 2)
        for z in (-.24, .24):
            p.lash(V(.015, .20, z), V(1, 0, 0), V(0, 1, 0), .265, .235, 4, .018, .04)
    simple("pickup_twig", 21, twig)

    def leaf(p):
        P.leaf_surface(p, .78, .40, lambda s, t: .07 + .17 * abs(t) ** 2, curl=.16, nv=28, nu=16)
        p.tube([V(.02 * math.sin(k * 5), .22 + .12 * k, .77 + .26 * k) for k in np.linspace(0, 1, 6)], np.linspace(.022, .032, 6), "leafvein", lin("#b9c46a"), 7)
        for x, z, r in ((.12, -.2, .05), (-.10, .15, .036), (.05, .32, .026)):
            p.blob(V(x, .115 + r * .4, z), V(r, r * .75, r), "dew", (1, 1, 1), 12, 8)
    simple("pickup_leaf", 22, leaf)

    def matches(p):
        for i, (x, y) in enumerate(((-.15, .07), (0, .07), (.15, .07), (-.075, .20), (.075, .20))):
            P.match(p, V(x, y, .52 + .04 * math.sin(i * 3)), V(x * 1.25, y, -.46 + .05 * math.cos(i * 2)), .056, burnt=i == 3)
        p.lash(V(0, .13, .05), V(1, 0, 0), V(0, 1, 0), .24, .165, 5, .018, .04)
    simple("pickup_matchstick", 23, matches)

    objs = []
    spots = [(V(-.20, .075, -.06), (0, -math.pi / 2, .3)), (V(.27, .075, .12), (0, -math.pi / 2, 1.2)), (V(.02, .20, .05), (.05, -math.pi / 2 + .12, .9)), (V(.03, .29, -.30), (0, -.32, 1.25))]
    for i, (loc, r) in enumerate(spots):
        o = button(f"b{i}", WHEEL_COLORS[i], .27)
        place(o, loc, r)
        objs += o
    finish("pickup_button", objs, 0.0)

    def multi(name, seed, fn, where):
        objs = []
        for i, (loc, r) in enumerate(where):
            p = Part(seed + i)
            fn(p)
            o = p.object(f"{name}{i}")
            place([o], loc, r)
            objs.append(o)
        finish(name, objs, 0.0)
    multi("pickup_cap", 31, lambda p: P.cap_wheel(p, .30), [(V(-.27, .09, .02), (0, -math.pi / 2, 0)), (V(.22, .27, -.02), (0, -.25, .55))])
    multi("pickup_washer", 34, lambda p: p.lathe([(-.045, .13), (-.05, .14), (-.05, .28), (-.035, .30), (.035, .30), (.05, .28), (.05, .14), (.045, .13), (-.045, .13)], "steel", sides=40),
          [(V(-.16, .055, .05), (0, math.pi / 2, 0)), (V(-.08, .155, .0), (.04, math.pi / 2 + .05, 0)), (V(.25, .28, -.06), (0, .22, .6))])

    sp, st = Part(37), Part(38)
    P.spool(sp, .30, .23)
    st.tube([V(.10, .06 + .22 * (1 - k) ** 3, .22 + .45 * k) + V(.12 * math.sin(k * 6), 0, 0) - V(0, .03 * k, 0) for k in np.linspace(0, 1, 14)], .020, "thread", (1, 1, 1), 6, (1, 6))
    a, b = sp.object("spool"), st.object("tail")
    place([a], V(0, .245, 0))
    finish("pickup_thread", [a, b], 0.0)

    def seeds(p):
        P.samara(p, V(-.06, .10, .08), V(-.55, .10, -.8), V(.15, 1, 0), .62, .24)
        P.samara(p, V(.07, .10, .08), V(.75, .10, -.55), V(-.1, 1, .1), .62, .24, .92)
        P.samara(p, V(.05, .22, .12), V(.05, .30, .9), V(.3, 1, -.3), .50, .20, 1.08)
        p.tube([V(0, .12, .10), V(0, .20, .02), V(.03, .33, -.04)], .015, "samara", lin("#8f6a3a"), 6)
    simple("pickup_seed", 41, seeds)

    def spring(p):
        P.coil(p, V(-.42, .235, .06), V(.42, .235, -.06), .20, .031, 6.5, "steel", lin("#e3e6e6"))
    simple("pickup_spring", 42, spring)


def main(which):
    reset()
    if "chassis" in which or "twig" in which:
        simple("chassis_twig", 101, P.twig_chassis)
    if "wheel_button" in which:
        finish("wheel_button", button("button"), reach=.12, strength=.8)
    if "chassis" in which:
        simple("chassis_leaf", 102, P.leaf_chassis)
        simple("chassis_matchstick", 103, P.match_chassis)
    if "wheels" in which:
        wheels()
    if "drives" in which:
        drives()
    if "pickups" in which:
        pickups()


if __name__ == "__main__":
    main(sys.argv[1:] or ["chassis", "wheels", "drives", "pickups"])
