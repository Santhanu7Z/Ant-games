"""Build the Commons roof span and its foreground clover in Blender."""
import os
import sys
sys.path.insert(0, os.path.dirname(__file__))
from settlement import bunting
from foliage import clover
from kit import export
from craft import root_limb, Mesh, post, spool, rot, button, v3, mix, TAU, math, np
from rocks import dry_leaf


def lintel():
    """A second root beds the raised outer arch into the packed earth."""
    m = Mesh(122)
    root_limb(m, [v3(2.6, 1.4, 2.12), v3(2.4, 2.76, 1.51),
                  v3(2.15, 3.32, .64), v3(2.24, 3.43, -.27),
                  v3(2.33, 2.96, -1.43), v3(2.72, 1.51, -2.15)],
              [.24, .34, .53, .55, .43, .22], 22, 38, 92, "#71412c", "#352022")
    # Younger roots fork around the two shoulders.
    for side in (-1, 1):
        root_limb(m, [v3(2.78, 3.55, .41*side), v3(2.93, 3.15, 1.29*side),
                      v3(3.06, 2.74, 1.76*side), v3(3.14, 2.06, 1.87*side),
                      v3(3.4, 1.51, 1.99*side)], [.16, .15, .13, .092, .035],
                  43 + side, 16, 47)
    return m


def sprouts():
    m = Mesh(31)
    for seed, x, z, yaw, height in [(71, -.19, .08, .82, .35),
                                    (73, .13, .21, 2.1, .45),
                                    (79, .21, -.19, -.36, .28)]:
        m.add(clover(seed, height, .21, .23, 55, 41), (x, 0, z), yaw)
    return m


def tower():
    m = Mesh(517)
    spool(m, (0, 0, 0), 1.12, "#af3932")
    post(m, (0, 1.4, 0), (0, 5.22, 0), .135, (.08, .7, .93), ply=True)
    for side in (-1, 1):
        post(m, (.45 * side, 1.46, 0), (0, 3.36, 0), .062, (.15, .86))
    post(m, (0, 4.8, -.32), (0, 4.8, .65), .11, (.16, .6))
    return m


def sails():
    """Scooped petals stitched to five radial twig spars."""
    m = Mesh(44)
    for i in range(5):
        a = i * TAU / 5
        d, t = v3(math.cos(a), math.sin(a), 0), v3(-math.sin(a), math.cos(a), 0)
        post(m, d*.08, d*1.67, .04, (.22, .79))
        def point(u, v):
            w = (.15 + .72*v) * (1 - .29 * v**8)
            return d*(.3 + 1.44*v - .16*(2*u-1)**2*v**5) + t*(u-.08)*w + v3(0, 0, .07*math.sin(v*12)*u + .30*v*u**2 - .04)
        def dye(u, v):
            c = mix("#b82b22", "#ffae31", v**1.6)
            return np.append(mix(c, "#fff3b2", .74 if .71 < v < .8 or u < .06 else .08*math.sin(47*u)**2), .55)
        m.sheet(point, 22, 37, "plant", dye, lambda u,v: (.52 + u*.45, .02 + v*.94))
        for u in (.08, .98):
            m.tube([point(u,v) for v in np.linspace(0,1,11)], .014, "thread", "#eca24a", sides=6, segs=25)
    button(m, (0,0,.06), .31, rot("x", 90), "#2d9ca7")
    return m


def litter():
    m = dry_leaf(5, 2.4, "#c67427", "#e8b66b", 49, 79)
    # The midrib follows the curled blade, with the underside buried in it.
    m.tube([m.v[j*49+24] for j in range(0,79,3)], [.026,.009], "thread", "#e6b057", sides=7, segs=46)
    m.v = [v3(x, .1 + (y-.1)*1.6, z) for x,y,z in m.v]
    return m




def close_tips(mesh):
    """Turn the collapsed end row of a petal or leaf into triangles."""
    for i, face in enumerate(mesh.f):
        if len(face) != 4:
            continue
        for j, vertex in enumerate(face):
            if (mesh.v[vertex] == mesh.v[face[j - 1]]).all():
                mesh.f[i] = face[:j] + face[j + 1:]
                del mesh.uv[i][j]
                break
    return mesh


if __name__ == "__main__":
    export("commons", {
        "lintel": lintel(), "sprouts": close_tips(sprouts()),
        "tower": tower(), "sails": sails(), "curl": litter(),
        "garland": close_tips(bunting(5, 15.8, .76, {9: .76, 14: 1.18, 19: 1.04, 22: .73})),
        "clover_rim_c": close_tips(clover(53, 7.4, 2.9, .30, 143, 43)),
        "clover_rim_a": close_tips(clover(51, 6.2, 2.7, .42, 119, 41)),
        "clover_rim": close_tips(clover(52, 5.0, 2.3, .55, 119, 41, 4)),
    })
