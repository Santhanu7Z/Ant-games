"""Run with Python + numpy. Swept profiles in centimetres, Y up, nose -Z.
PartKit supplies the shared grain, normal and roughness maps by material name.
"""
from collections import defaultdict
import json
import math
from pathlib import Path
import struct

import numpy as np

OUT = Path(__file__).resolve().parents[3] / "assets/models/vehicles"
rng = np.random.default_rng(7492)
surfaces = defaultdict(lambda: ([], []))
TAU = math.tau


def unit(v):
    return v / max(1e-10, np.linalg.norm(v))


def strand(path, radius, color, mat="thread", sides=10, rough=0):
    """Parallel transported sections with rolled ends, baked underside shading and arc UVs."""
    verts, faces = surfaces[mat]
    path = np.array(path, float)
    radii = np.broadcast_to(radius, len(path))
    tangent = unit(path[1] - path[0])
    up = np.eye(3)[np.argmin(abs(tangent))]
    length = 0
    for i, centre in enumerate(path):
        tangent = unit(path[min(i+1, len(path)-1)] - path[max(i-1, 0)])
        right = unit(np.cross(up, tangent))
        up = np.cross(tangent, right)
        if i:
            length += np.linalg.norm(centre - path[i-1])
        for j in range(sides + 1):
            a = TAU * j / sides
            n = math.cos(a)*right + math.sin(a)*up
            grain = math.sin(7*a + i*.28) * .5 + math.sin(11*a - i*.63) * .35
            xyz = centre + radii[i]*(1+rough*grain)*n
            normal = unit(n + tangent * (-2 if i == 0 else 2 if i == len(path)-1 else 0))
            shade = (.82+.16*n[1]+.07*grain)*rng.uniform(.94, 1.05)
            k = len(verts)
            verts.append([*xyz, *normal, *(np.array(color)*shade).clip(0,1), length*2, a*max(radii)*2])
            if i and j:
                l = k-sides-1
                faces.extend([l-1, l, k, l-1, k, k-1])


def rod(a,b,r,c,mat="thread",sides=12,rough=.03):
    p = np.linspace(a,b,14)
    strand(p, r*np.array([.001,.88]+[1]*10+[.88,.001]), c, mat, sides, rough)


def loop(x,y,z,r,wire,color,mat="thread",turns=1,pitch=0):
    t = np.linspace(0,TAU*turns, int(42*turns)+1)
    strand(np.column_stack((x+t*pitch/TAU,y+r*np.cos(t),z+r*np.sin(t))),wire,color,mat)


def write(name):
    data = bytearray()
    prim, views, access, mats = [], [], [], []
    def push(a, kind):
        views.append(dict(buffer=0,byteOffset=len(data),byteLength=a.nbytes))
        data.extend(a.tobytes())
        spec = dict(bufferView=len(views)-1, componentType=5125 if kind=="SCALAR" else 5126,
                    count=len(a), type=kind)
        if kind=="VEC3":
            spec.update(min=a.min(0).tolist(),max=a.max(0).tolist())
        access.append(spec)
        return len(access)-1
    for mat,(v,f) in surfaces.items():
        v = np.array(v,dtype="<f4")
        attr = dict(POSITION=push(v[:,:3],"VEC3"), NORMAL=push(v[:,3:6],"VEC3"),
                    COLOR_0=push(v[:,6:9],"VEC3"), TEXCOORD_0=push(v[:,9:],"VEC2"))
        prim.append(dict(attributes=attr,indices=push(np.array(f,dtype="<u4"),"SCALAR"),material=len(mats)))
        mats.append(dict(name=mat))
    doc = dict(asset={"version":"2.0"}, scenes=[dict(nodes=[0])], scene=0,
               nodes=[dict(name="Find",children=[1]),dict(name=name,mesh=0)],
               meshes=[dict(primitives=prim)], materials=mats, buffers=[dict(byteLength=len(data))],
               bufferViews=views, accessors=access)
    meta=json.dumps(doc,separators=(",",":")).encode()
    meta+=b" "*(-len(meta)%4)
    header=struct.pack("<4s4I",b"glTF",2,28+len(meta)+len(data),len(meta),0x4e4f534a)
    (OUT/f"part_{name}.glb").write_bytes(header+meta+struct.pack("<I4s",len(data),b"BIN\0")+data)
    surfaces.clear()


def bumper():
    # A 19 mm slice of cork with wine-stained end grain and two whipping knots.
    rod((-.95,.14,-.26),(.95,.14,-.26),.245,(.94,.56,.23),"cutwood",36,.075)
    for sign in [-1,1]:
        x=sign*.66
        loop(x-.074,.14,-.26,.25,.025,(.05,.47,.41),turns=4,pitch=.05)
        loop(x,.14,-.26,.274,.019,(1,.73,.26))
        rod((x,.22,-.28),(x,.02,.065),.037,(.21,.08,.035))
        rod((sign*.94,.14,-.26),(sign*.953,.14,-.26),.19,(.58,.15,.065),"cutwood",24)
    for _ in range(75):
        x=rng.uniform(-.86,.86)
        a=rng.uniform(-1,1)
        y=.14+.244*math.sin(a)
        z=-.26-.244*math.cos(a)
        rod((x,y,z),(x+.031,y,z),.011,(.24,.075,.02),"bark",6)
    write("cork_guard")


def brush():
    # A snapped strip of brush with uneven, splayed bundles and a brass ferrule.
    rod((-.69,.08,.11),(.69,.08,.11),.102,(.75,.12,.05),"paint",22)
    for i,x in enumerate(np.linspace(-.59,.59,13)):
        loop(x,.08,.11,.105,.022,(.96,.61,.18),"brass")
        for j in range(6):
            d=rng.uniform(-.04,.04)
            length=rng.uniform(.48,.65)
            t=np.linspace(0,1,8)
            strand(np.column_stack((x*(1+.15*t)+d,.07-.34*t+.1*t*t+j*.014,.15+length*t)),
                   [.004]+[.016]*6+[.002],(.99,.46+.06*j,.12),"matchwood",6)
    write("reed_brake")


def ratchet():
    # One centimetre nylon tie loop with a raised locking tongue and saw teeth.
    for x in np.linspace(-.115,.115,6):
        loop(x,.31,0,.273,.029,(.02,.47,.56),"rubber")
    for a in np.linspace(.15,5.95,22):
        y,z=.31+.303*math.cos(a),.303*math.sin(a)
        rod((-.107,y,z),(.107,y,z),.017,(.32,.92,.81),"rubber",8)
    for z in [-.23,.23]:
        rod((-.25,.06,z),(.25,.06,z),.058,(.78,.42,.15),"cutwood")
        for x in [-.174,.174]:
            rod((x,.06,z),(x,.31,0),.034,(.92,.58,.13),"brass")
    rod((-.26,.31,0),(.26,.31,0),.052,(.79,.4,.09),"brass")
    rod((-.17,.54,.23),(.17,.54,.23),.082,(.94,.24,.04),"paint")
    rod((0,.53,.22),(0,.78,.35),.045,(.06,.54,.58),"rubber")
    write("zip_ratchet")


if __name__ == "__main__":
    bumper()
    brush()
    ratchet()
    loop(-.23,.35,0,.31,.039,(.16,.66,.24),"rubber",7,.066)
    rod((-.24,.66,0),(-.41,.83,.25),.032,(.78,.82,.76),"steel")
    write("twist_tie")
    for i in range(19):
        loop(-.19+.021*i,.39,0,.35+.018*math.sin(i*2),.021,(.89,.91,1))
    loop(0,.39,0,.385,.018,(.47,.79,.95))
    write("spider_silk")
    for i in range(6):
        z=.119*(i-2.5)
        rod((-.55,.13,z),(.52,.13,z),.123,(.96,.22+.025*i,.36),"rubber",16,.21)
    loop(0,.14,0,.42,.027,(.94,.72,.29))
    write("gum")
