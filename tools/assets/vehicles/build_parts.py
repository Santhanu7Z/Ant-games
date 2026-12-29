"""Build mounted cart parts and pickups: python tools/assets/vehicles/build_parts.py"""
import math
import os
import sys
import numpy as np
import bpy
sys.path.insert(0, os.path.dirname(__file__))
from kit import UNIT, V, Part, bake_ao, export, lin, reset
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
    m = Matrix.Translation((loc[0] * UNIT, -loc[2] * UNIT, loc[1] * UNIT)) @ Euler(rotation).to_matrix().to_4x4()
    for o in objs:
        o.matrix_world = m


def wheels():
    finish("wheel_button", button("button"), reach=.12, strength=.8)
    simple("wheel_cap", 7, P.crown_cap, None, reach=.3, strength=.8)
    simple("wheel_washer", 8, lambda p: P.washer_wheel(p, .533), None, reach=.12, strength=.8)
    simple("part_tube_cap", 9, P.tube_cap, None, reach=.15, strength=.8)


def drives():
    # Thread: a reel across the tail that unwinds to the rear axle.
    st, sp = Part(11), Part(12)
    P.spool(sp, .31, .215)
    c = V(0, .86, 1.16)
    for s in (-1, 1):
        st.twig(V(s * .37, .52, .86), V(s * .37, .90, 1.20), .044, .01, .9)
        st.twig(V(s * .37, .42, 1.02), V(s * .375, .97, 1.15), .040, .01, .9)
        st.lash(V(s * .37, .86, 1.155), V(0, 1, 0), V(0, 0, 1), .11, .11, 4, .019, tail=False)
    st.twig(V(-.47, .86, 1.16), V(.47, .86, 1.16), .036, .004, .95)
    for x in (-.05, .02):
        st.cord([V(x, .70, 1.05), V(x, .55, .90), V(x, .40, .72), V(x, .345, .70)], .019)
    st.lash(V(-.01, .345, .66), V(0, 1, 0), V(0, 0, 1), .09, .09, 5, .019, tail=False)
    a, b = st.object("static"), sp.object("spin")
    place([b], c)
    finish("drive_thread", [a, b], 0.0)
    # Seed: two maple keys spinning on a forked mast.
    st, sp = Part(13), Part(14)
    st.twig(V(0, .42, .84), V(0, 1.90, 1.12), .060, .015, .8)
    st.twig(V(-.34, .40, 1.02), V(-.01, 1.02, 1.03), .036, .01, .85)
    st.twig(V(.34, .40, 1.02), V(.01, 1.00, 1.03), .036, .01, .85)
    st.lash(V(0, 1.02, 1.03), V(1, 0, 0), V(0, 0, 1), .12, .12, 5, .020)
    st.twig(V(0, 1.80, 1.00), V(0, 1.805, 1.30), .034, .003, .9)
    st.lash(V(0, 1.805, 1.10), V(1, 0, 0), V(0, 1, 0), .078, .078, 6, .015, tail=False, slack=.002)
    st.lash(V(0, 1.800, 1.10), V(1, 0, 0), V(0, .743, .669), .085, .085, 3, .015, tail=False, slack=.002)
    for i in range(2):
        t = i / 2 * math.tau + .3
        d = V(math.cos(t), math.sin(t), 0)
        P.samara(sp, d * .02, d + V(0, 0, .06), V(0, 0, 1) + np.cross(V(0, 0, 1), d) * .45, 1.45, .46, 1.0 - i * .05)
    sp.blob(V(0, 0, .02), V(.07, .07, .06), "bark", (1, 1, 1), 12, 8, .05)
    a, b = st.object("static"), sp.object("spin")
    place([b], V(0, 1.805, 1.33))
    finish("drive_seed", [a, b], 0.0)
    # Spring: a pen spring kicks a button plate against the tail.
    st, sp, pl = Part(15), Part(16), Part(17)
    st.twig(V(-.46, .70, .99), V(.46, .70, .99), .062, .008, .93)
    for s in (-1, 1):
        st.twig(V(s * .30, .46, .84), V(s * .30, .47, 1.62), .042, .01, .85)
        st.lash(V(s * .30, .585, .985), V(0, 1, 0), V(0, 0, 1), .22, .11, 4, .019, tail=s > 0)
    P.coil(sp, V(0, 0, 0), V(0, 0, .50), .150, .026, 7.5, "steel", lin("#e3e6e6"))
    a, b = st.object("static"), sp.object("coil")
    place([b], V(0, .72, 1.03))
    plate = button("plate", "#b23a2c", .27)
    for o in plate:
        o.rotation_mode = "XYZ"
    place(plate, V(0, .72, 1.56), (0, 0, -math.pi / 2))
    finish("drive_spring", [a, b] + plate, 0.0)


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


if __name__ == "__main__":
    main(sys.argv[1:] or ["chassis", "wheels", "drives"])
