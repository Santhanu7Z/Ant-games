"""The queens of the other four colonies: the same grown build as the Leafcutter Queen, each in her own people's shell, head and mantle."""
import numpy as np
from sculpt import *
from leads.queen import Queen


class FireQueen(Queen):
    """Survivor of the flood: scorched red, a mantle of dead leaves, a crown of black thorns with embers at the tips."""
    skin = "rank_fire"
    LACE, TWIG, BUD, PETAL, BLOOM = srgb("#6b4a3c"), srgb("#1f100c"), srgb("#c2501a"), srgb("#d98a3a"), srgb("#8a1f10")
    GREEN, LIME, GOLD, RUST = srgb("#4a1f16"), srgb("#6b2a18"), srgb("#7d3416"), srgb("#2c1510")
    ring, rubbed = srgb("#8a3018"), srgb("#a8502a")
    over = dict(scale=2.12, shell="#5c1a10", face="#6e2214", dark="#1c0906", worn="#b0562c", head_r=(0.146, 0.148, 0.152),
                eye=dict(slant=0.24, up=0.036, dn=0.028, iris="#e6a11e", scowl=0.05, socket="#2c0e08"),
                brow=dict(r=0.0100, y=0.062, drop=0.008, tilt=-0.010, col="#1a0806"), mouth=dict(curve=-0.004, lip_col="#4c160c"))

    def head_shape(self, d, q, a):
        return union(d, capsule(a, vec(0.020, 0.052, -0.140), vec(0.120, 0.082, -0.050), 0.012, 0.008), 0.022)


class CarpenterQueen(Queen):
    """Black and broad, dressed in shed bark; her crown is pale splinters."""
    skin = "rank_carpenter"
    LACE, TWIG, BUD, PETAL, BLOOM = srgb("#c9b48c"), srgb("#b08d5c"), srgb("#8a6a42"), srgb("#e0cfa8"), srgb("#a8844e")
    GREEN, LIME, GOLD, RUST = srgb("#4b3828"), srgb("#6b5138"), srgb("#8a6c48"), srgb("#3a2a1e")
    ring, rubbed = srgb("#4c4540"), srgb("#6d635a")
    over = dict(scale=2.20, shell="#262321", face="#2f2b29", dark="#0e0c0b", worn="#7d7066", head_r=(0.172, 0.148, 0.154), muzzle=(0.0, -0.080, -0.044, 0.122, 0.092, 0.120),
                eye=dict(x=0.080, iris="#a8763a", slant=0.04, socket="#141110"), brow=dict(col="#0f0c0b", r=0.0100), mouth=dict(w=0.048, lip_col="#463e39"))

    def head_shape(self, d, q, a):
        return union(d, ellipsoid(a, vec(0.104, -0.070, -0.052), vec(0.050, 0.048, 0.064)), 0.030)


class WeaverQueen(Queen):
    """Tall amber, wrapped in violet silk leaf over leaf, silver thread at the collar."""
    skin = "rank_weaver"
    LACE, TWIG, BUD, PETAL, BLOOM = srgb("#b8b0c4"), srgb("#8a7450"), srgb("#8f80b8"), srgb("#d8cfe8"), srgb("#6c5a94")
    GREEN, LIME, GOLD, RUST = srgb("#43366a"), srgb("#5d4c8c"), srgb("#7f70a8"), srgb("#a397bd")
    ring, rubbed = srgb("#a8641c"), srgb("#c98a34")
    over = dict(scale=2.24, shell="#74430f", face="#865217", dark="#321a08", worn="#d8a050", head_r=(0.134, 0.156, 0.142), muzzle=(0.0, -0.092, -0.044, 0.080, 0.094, 0.104),
                eye=dict(x=0.064, a=0.056, slant=0.20, iris="#7a55b0", socket="#5a300f"), brow=dict(col="#3f220c", len=0.042), mouth=dict(w=0.036, y=-0.106, lip_col="#6b3a10"))


class TrapjawQueen(Queen):
    """Dark green-black with mint at the brow, a mantle of beetle-green leaves."""
    skin = "rank_trapjaw"
    LACE, TWIG, BUD, PETAL, BLOOM = srgb("#9fb8a8"), srgb("#28332e"), srgb("#3fbf94"), srgb("#a8ecd2"), srgb("#2f9f7a")
    GREEN, LIME, GOLD, RUST = srgb("#143a32"), srgb("#1f5648"), srgb("#2c7a62"), srgb("#10241f")
    ring, rubbed = srgb("#35564a"), srgb("#5c7d6c")
    over = dict(scale=2.06, shell="#272b26", face="#30342e", dark="#0f1210", worn="#6f7c6a", head_r=(0.170, 0.132, 0.150),
                eye=dict(x=0.080, slant=0.16, iris="#46d6a4", socket="#141a17"), brow=dict(col="#0f1210"), mouth=dict(y=-0.092, lip_col="#444a40"))

    def head_shape(self, d, q, a):
        return union(d, ellipsoid(a, vec(0.116, 0.024, 0.036), vec(0.078, 0.076, 0.088)), 0.035)
