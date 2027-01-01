"""The pigeon, from the size of an ant: slow, low and enormous. Times in seconds, resonances in Hz."""
import numpy as np


def recipes(s):
    bank = {}

    def add(name, fn, count=1, level=-18):
        bank[name] = (fn, count, level)

    def rush(a, b, d, peak=.4):
        return s.moving(s.noise(d), a, b, .9) * s.bump(d, peak)

    def boom(f, d):
        return s.sweep(f, f * .55, d) * s.env(d, .006, d * .3)

    def grit(d, rate=130):
        return s.grains(d, rate, lambda: s.click(2100 * s.R(.5, 1.6)) * s.R(.1, 1), lambda p: (1 - p) ** .8)

    def down(d, pitch=1.0):
        """One down-stroke: air squeezed out under the wing, the quills rattling after it."""
        quills = rush(2600, 900, d * .6, .5) * (.6 + .4 * np.sign(np.sin(2 * np.pi * 34 * s.T(d * .6))))
        return s.lay(d + .3, (0, rush(95 * pitch, 420 * pitch, d, .55), 6), (d * .25, boom(74 * pitch, d), .9),
                     (d * .3, quills, .8))

    add('wing_beat', lambda: down(.62, s.R(.9, 1.1)), 3, -19)
    add('wing_gust', lambda: s.lay(2.9, (0, down(1.0, .8), 1.2), (.3, rush(160, 1500, 1.9, .2), 6),
                                   (.45, rush(3200, 500, 2.0, .2), 3), (.5, grit(2.0, 190), .5), (.28, boom(48, 1.2), 1.3)), 1, -13)
    add('claw_land', lambda: s.lay(1.1, (0, boom(62, .6), 1.5), (.01, s.wood_knock(140), .9), (.03, grit(.8, 240), .6),
                                   (.05, rush(900, 250, .7, .15), 3)), 2, -15)
    add('claw_step', lambda: s.lay(.7, (0, boom(70, .4), 1.1), (.02, s.wood_knock(260), .5), (.05, grit(.4, 170), .5)), 2, -21)

    def throat(f, d, flutter):
        t = s.T(d)
        pitch = f * (1 + .07 * np.sin(np.pi * t / d))
        wave = np.sin(2 * np.pi * np.cumsum(pitch) / s.SR)
        return (wave + .32 * wave ** 3) * (.55 + .45 * np.sin(2 * np.pi * flutter * t)) * s.bump(d, .45)

    add('coo', lambda: s.lay(2.5, (0, throat(118, .55, 21), .7), (.5, throat(141, 1.25, 24), 1), (.5, throat(70.5, 1.25, 24), .7),
                             (.1, rush(300, 220, 1.7, .5), .6)), 2, -20)
    add('bill_snap', lambda: s.lay(.9, (0, s.wood_knock(310), 1.2), (.004, s.wood_knock(720), .9), (.012, s.click(1500), .9),
                                   (0, boom(88, .4), 1)), 1, -12)
    add('heartbeat', lambda: s.lay(.8, (0, boom(58, .2), 1), (.24, boom(49, .25), .8)), 1, -22)
    return bank
