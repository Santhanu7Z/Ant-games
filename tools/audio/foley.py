"""Seeded miniature Foley. Times in seconds, resonances in Hz."""
import numpy as np


def recipes(s):
    bank = {}

    def add(name, fn, count=2, level=-25):
        bank[name] = (fn, count, level)

    def rush(a, b, d, peak=.4):
        return s.moving(s.noise(d), a, b, .95) * s.bump(d, peak)

    def knock(f):
        return s.wood_knock(f * s.R(.9, 1.1))

    def grit(f, d, rate=130):
        return s.grains(d, rate, lambda: s.click(f * s.R(.6, 1.5)) * s.R(.1, 1),
                        lambda p: (1-p)**.7)

    def drops(f, d):
        return s.grains(d, 48, lambda: s.bubble(f*s.R(.5, 1.8)) * s.R(.15, .6),
                        lambda p: 1-p)

    def contact(f, texture, length, wet=False):
        return s.lay(length+.12, (0, knock(f), .36), (.014, knock(f*1.6), .13),
                     (0, rush(texture, texture*.45, length, .19), 3),
                     (.006, drops(850, length) if wet else grit(texture, length, 245), .27))

    for name, args in dict(moss=(165, 1300, .105), dirt=(236, 3450, .085),
                           water=(275, 5150, .155, True), bark=(465, 2080, .055),
                           stone=(730, 4700, .042)).items():
        add('step_'+name, lambda a=args: contact(*a), 5, -32)

    add('sand', lambda: s.lay(.21, (0, rush(5600,2600,.19,.23),4), (0,grit(3400,.17,480),.13)), 3,-32)
    add('gravel', lambda: s.lay(.23, (0,grit(1310,.2,220),.8), (.01,knock(535),.35)), 3,-31)
    add('leaves', lambda: s.lay(.24, (0,rush(2600,5300,.16),3), (.03,grit(4600,.18,330),.31)), 3,-32)
    add('mud', lambda: s.lay(.3, (0,knock(123),.65), (.02,drops(295,.22),.75), (0,rush(850,350,.23),3)), 3,-31)
    add('roots', lambda: s.lay(.26,(0,knock(190),.7),(.064,knock(266),.6),(.025,grit(1800,.2),.24)), 3,-31)
    add('rope', lambda: s.lay(.29, (0,s.pluck(191,.22),.35), (.01,grit(880,.14,180),.35),
        (.04,rush(660,2180,.19),3)),3,-29)
    add('stagger', lambda: s.lay(.44,(0,knock(242),.58),(.035,grit(1470,.36),.55),
        (.065,rush(1440,260,.32),4)),3,-24)

    def tumble(f, d, beats):
        return s.lay(d+.22, (0, rush(2400, 320, d), 6),
                     *((d*t, knock(f*(1.2-t*.55)), 1-t*.65) for t in beats))

    add('leaf_roll', lambda: tumble(245, .36, [.08, .36, .79]), 3)
    add('scuff', lambda: s.lay(.29, (0, rush(4300, 680, .28, .2), 5), (0, grit(3100,.26,270), .42)), 3)
    add('winded', lambda: rush(1150, 390, .48, .21), 2, -24)
    add('hitch', lambda: s.lay(.34, (0, knock(510), .7), (.06, knock(320), 1), (.08, s.pluck(215,.22), .25)))
    add('cargo', lambda: tumble(410,.15,[0,.17,.6,.76]), 4, -31)
    add('axle', lambda: s.lay(.43, (0, rush(740,1900,.32), 2),
        *((.36*(i/9)**.65, knock(180+i*31), .42) for i in range(9))), 3, -27)
    add('brake', lambda: s.lay(.39, (0, rush(3200,690,.36,.22), 5),
        (0, s.sweep(980,260,.31)*s.bump(.31)*(.55+.4*np.sin(108*s.T(.31))), .26)))
    add('drift', lambda: s.lay(.41, (0,rush(870,3800,.38),4),(0,grit(2550,.38,260),.38)), 3,-28)
    add('wall_ride', lambda: s.lay(.48, (0, rush(750,2100,.47),3),
        *((i*.033, knock(320+i*15), s.R(.14,.48)) for i in range(13))), 3,-27)
    add('ramp', lambda: s.lay(.49,(0,knock(185),1),(.025,rush(420,3100,.41),6)))
    add('barrel', lambda: s.lay(.68,(0,rush(600,4500,.31),5),(.23,rush(3600,350,.39),7),
        (.12, grit(980,.28),.22),(.48,knock(360),.35)))
    add('touchdown', lambda: s.lay(.36,(0,knock(112),1),(.043,knock(162),.85),(.05,grit(1900,.24),.33)),3,-22)
    add('tip_over', lambda: tumble(180,.72,[0,.36,.54,.78,.91,.97]),3,-20)
    add('wreck', lambda: s.lay(.73,(0,knock(96),1),(.01,tumble(280,.45,[0,.12,.31,.69]),.75),
        (0,grit(2350,.63,260),.65),(.1,s.modes([615,1370,2810],[.2,.13,.07],[.5,.4,.25],.55),.5)),4,-19)

    def liquid(f, end, d):
        return s.lay(d+.21,(0,s.bubble(f,.09),.8),(.034,drops(f,d),.75),
                     (.03,s.sweep(f*.5,end,d)*s.bump(d),.33),(d*.82,s.bubble(end),.5))

    add('honey', lambda: s.lay(.56,(0,liquid(650,1180,.19),1),(.095,s.chime(1460),.32)),3,-21)
    add('gum', lambda: liquid(435,87,.38),3,-21)
    add('sap', lambda: s.lay(.48,(0,liquid(220,565,.23),1),(.04,rush(3900,520,.34),6)))
    add('burr', lambda: s.lay(.38,(0,grit(3800,.34,340),.6),(.03,s.pluck(176,.28),.55)))
    add('flint', lambda: s.lay(.41,(0,knock(560),1),(.014,s.chime(2670),.45),(.055,grit(2800,.3),.7)))
    add('pollen', lambda: s.lay(.56,(0,rush(1700,5400,.5,.16),4),(.01,grit(5600,.5),.17)))
    add('flyby', lambda: rush(5100,310,.57,.65))
    for name, f, end, d in [('link_two',1250,4650,.19),('finisher',4500,280,.37),
            ('heavy',2800,165,.52),('thrust',580,4900,.14),('vault',310,3300,.34),
            ('trip',1800,490,.39),('lunge',320,2200,.24),('plunge',4600,450,.31),
            ('counter',3500,870,.2),('evade',5900,610,.47)]:
        add(name, lambda a=f,b=end,t=d: s.lay(t+.16,(0,rush(a,b,t,.62),6),
            (t*.38,knock(115+t*350),t),(.008,grit(a*.6,t,70),.11)),3,-23)
    add('flare', lambda: s.lay(.48,(0,rush(3150,520,.25),5),(.15,rush(500,3900,.29),6)))
    add('charge',lambda: s.lay(.39,(0,s.pluck(480,.32),.55),(.05,rush(580,4100,.28),3)))
    add('brace',lambda: s.lay(.23,(0,knock(255),1),(.032,knock(650),.62)))
    add('deflect',lambda: s.lay(.51,(0,knock(365),1),(.009,knock(820),.9),(.02,s.chime(1950),.4)),3,-18)

    def hiss(f, pulses):
        t = s.T(.418)
        return rush(f,f*.45,.418,.31)*(.65+.35*np.cos(t*2*np.pi*pulses)) + grit(f,.418,95)*.055

    for species, f, pulses, beats in [('spider',5100,11,[.12,.25,.65]),
            ('scorpion',2850,32,[0,.55]),('centipede',1750,19,[0,.15,.29,.45,.63,.8])]:
        add(species+'_tell',lambda a=f,p=pulses: hiss(a,p),3,-19)
        add(species+'_strike',lambda a=f,b=beats: s.lay(.52,(0,tumble(a*.12,.31,b),.8),
            (.015,rush(a*.2,a,.19),5)),3,-21)
    add('sail',lambda: s.lay(.52,(0,rush(900,3850,.33),5),(.14,grit(2200,.28,240),.3),
        (.24,knock(297),.6),(.28,rush(2600,420,.21),4)),3,-25)
    add('debris',lambda: s.lay(.41,(0,knock(390),1),(.033,knock(680),.62),
        (.08,grit(1450,.31,150),.5),(.18,knock(480),.3)),3,-23)
    return bank
