"""Centimetre offcuts. Shared PartKit materials and deterministic sweep exporter."""
import numpy as np
from yard_finds import rod, strand, loop, write

gold = (1, .63, .12)
jade = (.02, .45, .39)
for name, mat, color, width, taper in [
    ("willow_shell", "bark", (.92,.46,.21), 1.12,.46),
    ("iris_fold", "leaf", (.51,.84,.11), .99,.79),
    ("rush_mat", "matchwood", (.97,.72,.29), 1.18,.21),
]:
    # Strakes turn up along both rails, gathered by transverse bindings.
    def point(u, v):
        return (width*u*(1-taper*v**4), .09+.34*u**6+.26*v**6, v*2.4)
    for i in range(-9,10):
        path = [point(i/9, v) for v in np.linspace(-1,1,41)]
        strand(path, [.001]+[.095]*39+[.001], np.array(color)*(.94+.06*np.cos(i*7)),
               mat, 14, .06)
    for sign in [-1,1]:
        strand([point(sign,v) for v in np.linspace(-1,1,48)],.103,jade,"thread")
        for v in [.64,.69,.88]:
            a = np.array([point(u,v*sign) for u in np.linspace(-1,1,36)])
            strand(a+[0,.092,0],.026,gold)
        for u in [-.96,.96]:
            rod(point(u,.62*sign),point(u,.94*sign),.056,gold)
    write(name)

# A flat-sided seed fin on a snapped petiole, bound at its head.
rod((0,.04,0),(0,1.22,0),.048,gold,"bark")
for i in range(12):
    t = i/11
    rod((0,.04+t*.77,0),(0,.13+t*.62,.08+.46*np.sin(np.pi*t)**.6),
        .051,(.94,.19+.39*t,.05),"samara")
for y in np.arange(.85,1.13,.06):
    rod((-.09,y,0),(.09,y,0),.053,jade)
write("seed_skeg")
# Air-filled stem cuttings with waxed ends.
for j in [-1,0,1]:
    y = .15+.22*(j==0)
    rod((-.84,y,j*.15),(.84,y,j*.15),.134,(.85,.69,.23),"matchwood",20)
for x in [-.59,.49]:
    loop(x,.23,0,.29,.03,jade,turns=3,pitch=.05)
write("rush_float")
# Springy paired quill vanes that catch the sluice jet.
for sign in [-1,1]:
    for i in range(14):
        t = i/14
        rod((sign*.65*t,.15,0),(sign*(.23+.68*t),.15+.24*t,.49*(1-t*t)),
            .04,(.06,.49+.34*t,.72),"feather")
rod((-.86,.15,0),(.86,.15,0),.054,gold,"cutwood")
loop(-.12,.15,0,.09,.027,jade,turns=5,pitch=.05)
write("quill_foil")
