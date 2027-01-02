"""Sorrel wears a braided silk headband and keeps a flower-shaped pin at the temple."""
import numpy as np
from leads.ranks import LeafcutterWorker
from craft import rope
from sculpt import blob, srgb, vec, CLOTH, METAL


class Sorrel(LeafcutterWorker):
    skin = "sorrel"
    base = dict(LeafcutterWorker.base, head_r=(0.197, 0.169, 0.175),
                muzzle=(0, -0.074, -0.057, 0.135, 0.097, 0.137),
                eye=dict(LeafcutterWorker.base["eye"], x=0.088, a=0.069, up=0.049,
                         dn=0.037, iris="#328077", lid=0.025),
                mouth=dict(LeafcutterWorker.base["mouth"], w=0.065, curve=0.017),
                detail=1.0, head_tris=17500, torso_tris=11000,
                shell="#753923", face="#985139", ant_r=1.18)

    def dress(self):
        super().dress()
        teal, corn, ink = map(srgb, ["#187873", "#f5b243", "#18484a"])
        a = np.linspace(0, 2*np.pi, 65)
        for i, colour in enumerate([ink, teal, corn]):
            path = np.array([0.173*np.sin(a), 0.099+0.014*i+0.012*np.sin(a),
                             -0.138*np.cos(a)+0.006]).T
            self.body.append(rope(path+self.head_c, 0.011 if i < 2 else 0.006,
                                  colour, "head", seed=i+3))
        pin = self.head_c + vec(-0.128, 0.106, -0.108)
        for angle in np.arange(6)*np.pi/3:
            at = pin + vec(0.022*np.sin(angle), 0.022*np.cos(angle), 0)
            self.body.append(blob(at, (0.015,0.015,0.008), srgb("#d45537"), CLOTH, "head"))
        self.body.append(blob(pin+vec(0,0,-0.008), (0.015,0.015,0.012), corn, METAL, "head"))
        for i in range(3):
            collar = np.array([0.093*np.sin(a), self.neck_y+0.012+i*0.014+0.008*np.sin(2*a),
                               -0.091*np.cos(a)]).T
            self.body.append(rope(collar, 0.010, teal if i != 1 else ink, "neck", seed=i+7))
