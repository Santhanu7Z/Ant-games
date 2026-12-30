"""blender -b -P tools/assets/vehicles/forage.py. Centimetres, vertex-painted, one surface per find."""
import bpy
import math as m
import random
from pathlib import Path
from mathutils import Vector

random.seed(710)
bpy.ops.wm.read_factory_settings(use_empty=True)
parts = []
TAU = m.tau
out = Path(__file__).resolve().parents[3] / "assets/models/vehicles"


def pod(at, axes, color, angle=0, detail=2, folds=0, stripe=False, pitch=0):
    bpy.ops.mesh.primitive_ico_sphere_add(subdivisions=detail, radius=1)
    ob = bpy.context.object
    parts.append(ob)
    mesh = ob.data
    paint = mesh.color_attributes.new(name='Color', type='FLOAT_COLOR', domain='POINT')
    for v in mesh.vertices:
        x, y, z = v.co
        a = m.atan2(y, x)
        ripple = folds * (m.sin(a*5+z) + .5*m.sin(9*a-z*3)+random.uniform(-.25,.25))
        v.co = Vector((x*axes[0], y*axes[1], z*axes[2])) * (1+ripple)
        c = '301b1a' if stripe and m.cos(y*11) > 0 else color
        light = (.78+.2*z+random.uniform(-.12,.13))*(1+1.7*ripple)
        paint.data[v.index].color = [min(1, (int(c[i:i+2],16)/255)**2.2*light) for i in (0,2,4)]+[1]
    ob.rotation_euler = (pitch, 0, angle)
    ob.location = at
    for poly in mesh.polygons:
        poly.use_smooth = detail > 2


def save(name, extent, rough=.78, floating=False):
    bpy.ops.object.select_all(action='SELECT')
    bpy.context.view_layer.objects.active = parts[0]
    bpy.ops.object.join()
    ob = bpy.context.object
    ob.name = 'forage_' + name
    bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)
    verts = ob.data.vertices
    lo = Vector([min(v.co[i] for v in verts) for i in range(3)])
    hi = Vector([max(v.co[i] for v in verts) for i in range(3)])
    center = (lo+hi)/2
    if not floating:
        center.z = lo.z
    for v in verts:
        v.co = (v.co-center)*(extent/max(hi-lo))
    mat = bpy.data.materials.new(name)
    mat.roughness = rough
    ob.data.materials.append(mat)
    bpy.ops.export_scene.gltf(filepath=str(out / (ob.name+'.glb')), export_format='GLB', export_vertex_color='ACTIVE')
    bpy.data.objects.remove(ob, do_unlink=True)
    parts.clear()


# A compressed, folded wad with wavy ridges and trapped particles.
pod((0,0,.15),(.65,.46,.19),'f57492',detail=4,folds=.09)
for i in range(5):
    pod((0,(i-2)*.12,.29),(.43-abs(i-2)*.06,.09,.07),'ff9aab',.15,3,.06)
for i in range(13):
    pod((random.uniform(-.34,.34),random.uniform(-.2,.2),.35),(.022,.018,.016),'803934',detail=1)
save('gum',1.4,.56)
pod((0,0,0),(.35,.30,.25),'70839a',detail=3,folds=.075)
for i in range(4):
    pod((0,.07*i-.14,.23-i*.004),(.13,.012,.008),'d6e4e4',.37)
save('flint',.70)
pod((0,0,0),(.37,.3,.065),'b51f35',detail=4,folds=.13)
for i in range(7):
    a=i*TAU/7
    pod((.2*m.cos(a),.14*m.sin(a),.045),(.05,.026,.022),'ffac4f',a)
save('sap',.8,.32)
# Wing, abdomen bands, compound eyes and six jointed leg silhouettes.
pod((0,-.19,0),(.23,.47,.21),'ffb827',detail=4,stripe=True)
pod((0,.19,.04),(.27,.27,.25),'714324',detail=3)
for s in [-1,1]:
    pod((.14*s,.45,.07),(.15,.16,.16),'6e201a',detail=3)
    pod((.5*s,-.08,.21),(.50,.19,.025),'dcebed',-.48*s,3)
    for i in range(3):
        pod((.26*s,.18-i*.17,-.14),(.22,.025,.025),'38201a',(1-i)*s*.57)
save('fly',1.8,.46,True)
for j in range(18):
    x,y,z=[random.uniform(-.85,.85) for _ in range(3)]
    for i in range(7):
        a=TAU*i/7
        pod((x+.09*m.cos(a),y+.09*m.sin(a),z+.06),(.016,.132,.014),'ffedbb',a-1.57,1,pitch=.55)
    pod((x,y,z-.06),(.03,.025,.068),'b17328',detail=1)
save('fluff',2.5,.93,True)
# Leaf boat, rolled margins, veins, amber beads and crossed bast ties.
pod((0,0,0),(1.2,.65,.21),'4c972c',detail=4,folds=.035)
for s in [-1,1]:
    pod((0,s*.44,.17),(1,.21,.17),'96cb39',detail=3,pitch=.36*s)
    for i in range(7):
        pod(((i-3)*.235,s*.38,.32),(.019,.23,.013),'d5e068',-.68*s,2)
for x,y in [(-.46,0),(.46,0),(0,0),(0,-.22),(0,.22)]:
    pod((x,y,.48),(.32,.27,.29),'ffad16',detail=3,folds=.025)
for s in [-1,1]:
    pod((0,0,.73),(.71,.047,.047),'ffdd92',.62*s)
    pod((.19*s,0,.88),(.072,.32,.035),'ed7130',-.91*s,pitch=.45)
save('cache',2.4)
