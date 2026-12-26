"""Moss, the russet scout. Offsets are in the rig's unscaled rest space."""
import numpy as np
from body import Body, spec
from sculpt import blob, sweep, srgb, vec, union, ellipsoid, FUZZ, YARN, LEAF, HUSK, WOOD, GLOSS
from leads.juniper import torus


def cheek(d, p, c):
    return union(d, ellipsoid(p, c + vec(.17, -.05, -.08), vec(.114, .088, .115)), .04)


class Moss(Body):
    skin = "yarn"
    style = dict(lean=6, energy=.65, stride=.85, tempo=.85, sway=1.6, idle_len=4.2,
                 width=.083, stoop=6, stand={"+hips": (0,-.034,0), "+head": (0,7,-4),
                 "arm_r": (.61,-.46,-.14), "arm_r_f": (.04,-.86,-.68),
                 "arm_l": (.75,-.48,-.24), "arm_l_f": (-.39,.05,-.9)})

    def __init__(self):
        super().__init__(spec(scale=2.1/1.466, detail=.57, head_pad=.1, head_extra=[cheek],
            head_r=(.292, .156, .212), muzzle=(0, -.054, -.044, .215, .110, .19),
            gaster_r=(.188,.168,.222), thorax_r=(.16, .16, .134), shoulder=(.148,1.04,-.03), shoulder2=(.13,.91,-.037), arm_r=1.54, leg_r=2.05, foot=1.19,
            eye=dict(x=.113, y=.009, up=.045, dn=.036, lid=.26, iris="#789041", slant=.02),
            brow=dict(y=.066, tilt=.003, col="#562616"),
            mouth=dict(y=-.074, w=.083, curve=.015, smirk=.012),
            shell="#984223", face="#bc6236", dark="#502621", accent="#b7b44c"))
        add = self.body.append
        h = self.head_c
        green = srgb("#506d27")
        rng = np.random.default_rng(31)
        # A scalloped hood, open across the face, with uneven fleece at the rim.
        add(blob(h + vec(0,.012,.081), (.316,.196,.203), green, FUZZ, "head", 32, 18))
        # Short, curling fibres growing in clumps around the back of the hood.
        for _ in range(190):
            n = rng.normal(size=3)
            n[2] = abs(n[2])
            n /= np.linalg.norm(n)
            pos = h + vec(0,.012,.081) + n * vec(.31,.19,.20)
            tint = srgb(rng.choice(["#374b20","#69812c","#506820","#7d9339"]))
            for _ in range(5):
                base = pos + rng.normal(0,.007,3)
                tip = base + n*rng.uniform(.015,.035) + vec(.006,.009,0)
                add(sweep([base, (base+tip)/2 + vec(.003,0,.004), tip],
                          [.006,.004,.0005], tint, FUZZ,"head",5,caps=False))
        for a in np.linspace(-2, 2, 27):
            pos = h + vec(.287*np.sin(a), .171*np.cos(a), -.045)
            r = rng.uniform(.043,.064)
            add(blob(pos, (r,r,.095), srgb(rng.choice(["#688831","#486929","#819938"])), FUZZ, "head"))
            for _ in range(4):
                add(blob(pos + rng.normal(0,.021,3) - vec(0,0,.066), (.012,.018,.014),
                         srgb("#91aa45"), YARN, "head", 7, 4))
        for side in [-1,1]:
            for j in range(6):
                root = h + vec(side*(.19+.014*j), -.046, -.175+.012*j)
                add(sweep([root, root+vec(side*.042,-.047,0), root+vec(side*.067,-.123+.012*j,.023)],
                          [.022,.034,.002], srgb(["#722b15","#b45620","#943518"][j%3]), YARN,"head",8))
            root = h + vec(side*.19,.14,-.05)
            tip = root + vec(side*.048,.106 if side==1 else .065,.018)
            add(sweep([root,tip],[.009,.005],green,LEAF,"head"))
            for k in [-1,1]:
                add(blob(tip+vec(k*.022,.006,0),(.032,.012,.019),srgb("#acd048"),LEAF,"head"))
            add(blob(tip+vec(.026,.021,0),(.011,)*3,srgb("#abedef"),GLOSS,"head"))
        # Mantle fans down the back over the abdomen.
        for a in np.linspace(-1.44,1.44,19):
            ray = vec(np.sin(a),0,np.cos(a))
            hem = .65 + .05*np.cos(5*a) + rng.uniform(-.027,.031)
            for _ in range(14):
                root = vec(0,hem+rng.uniform(0,.071),0) + ray*.29 + rng.normal(0,.013,3)
                add(sweep([root, root+vec(.004,-.021,0)+ray*.012, root+vec(.011,-rng.uniform(.034,.076),0)+ray*.019],
                          [.009,.011,.001],srgb(rng.choice(["#758633","#596624","#435e24"])),FUZZ,"chest",6,caps=False))
            add(sweep([vec(0,y,0)+ray*r for y,r in [(1.14,.12),(1.03,.17),(.87,.19),(hem,.262)]],
                      [.055,.064,.057,.046],srgb(rng.choice(["#547621","#69852c","#435e24"])),FUZZ,"chest"))
        for side in (-1,1):
            # Twisted pack straps pass over each shoulder under the bandolier.
            for k in range(3):
                add(sweep([(side*(.081+.011*k),y,z) for y,z in
                           [(.8,-.099),(.97,-.126),(1.11,-.083),(1.15,.032),(1.09,.196)]],
                          [.008]*5,srgb("#724021" if k == 1 else "#ae753a"),HUSK,"chest"))
        pack = vec(0,.945,.273)
        shell = blob(pack,(.161,.202,.136),srgb("#884719"),HUSK,"chest",96,28)
        angle = np.arctan2(shell.v[:,0],shell.v[:,2]-pack[2])
        grooves = (.5+.5*np.sin(22*angle + 3*shell.v[:,1]))**3
        shell.c[:,:3] *= (1-.51*grooves[:,None])
        shell.v += shell.n * (.003*(1-grooves[:,None]))
        add(shell)
        add(blob(pack+vec(0,.124,0),(.181,.102,.153),srgb("#572e19"),WOOD,"chest",24,12))
        for j in range(3):
            for a in np.linspace(0,2*np.pi,21,endpoint=False)+j*.15:
                add(blob(pack+vec(.17*np.cos(a),.084+.036*j,.146*np.sin(a)),(.029,.031,.022),
                         srgb("#80502a"),HUSK,"chest",8,5))
        add(sweep([pack+vec(0,.21,0),pack+vec(.043,.263,0)],[.027,.016],green,WOOD,"chest"))
        for j in range(3):
            add(torus((.107,.893,.403+j*.003),(0,0,1),.083-j*.023,.007,srgb("#966431"),HUSK,"chest"))
        for t in np.linspace(-1,1,10):
            add(blob((.134*t,.964+.099*t,-.142+.049*t*t),(.016,.038,.019),srgb("#eabe66"),HUSK,"chest"))
