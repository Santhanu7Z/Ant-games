"""Tileable painted textures shared by every cart part (albedo + normal)."""
import os
import numpy as np
from PIL import Image

OUT = os.path.join(os.path.dirname(__file__), "../../../assets/models/vehicles")
N = 512


def noise(fx, fy, seed, octaves=4, gain=0.5):
    """Periodic value noise, fx/fy cells across the tile."""
    rng = np.random.default_rng(seed)
    y, x = np.mgrid[0:N, 0:N] / N
    out, amp, total = np.zeros((N, N)), 1.0, 0.0
    for _ in range(octaves):
        g = rng.random((fy, fx))
        px, py = x * fx, y * fy
        ix, iy = px.astype(int), py.astype(int)
        u, v = px - ix, py - iy
        u, v = u * u * (3 - 2 * u), v * v * (3 - 2 * v)
        ix1, iy1 = (ix + 1) % fx, (iy + 1) % fy
        out += amp * ((g[iy, ix] * (1 - u) + g[iy, ix1] * u) * (1 - v) + (g[iy1, ix] * (1 - u) + g[iy1, ix1] * u) * v)
        total += amp
        amp *= gain
        fx, fy = fx * 2, fy * 2
    return out / total


def hexc(h):
    return np.array([int(h[i:i + 2], 16) for i in (1, 3, 5)]) / 255.0


def ramp(t, stops):
    t = np.clip(t, 0, 1)
    pos = [s[0] for s in stops]
    cols = np.array([hexc(s[1]) for s in stops])
    return np.stack([np.interp(t, pos, cols[:, c]) for c in range(3)], -1)


def save(name, rgb, height=None, strength=3.0):
    Image.fromarray((np.clip(rgb, 0, 1) * 255).astype(np.uint8)).save(f"{OUT}/{name}.png", optimize=True)
    if height is not None:
        dx = (np.roll(height, -1, 1) - np.roll(height, 1, 1)) * strength * 8
        dy = (np.roll(height, -1, 0) - np.roll(height, 1, 0)) * strength * 8
        n = np.stack([-dx, dy, np.ones_like(dx)], -1)
        n /= np.linalg.norm(n, axis=-1, keepdims=True)
        Image.fromarray(((n * 0.5 + 0.5) * 255).astype(np.uint8)).save(f"{OUT}/{name}_n.png", optimize=True)


def main():
    y, x = np.mgrid[0:N, 0:N] / N
    # Bark: long flakes running along v, split by dark fissures.
    warp = noise(4, 3, 1) * 0.10
    xi = ((x + warp) % 1 * N).astype(int) % N
    yi = (y * N).astype(int) % N
    long = noise(16, 3, 2, 4)[yi, xi]
    fine = noise(48, 10, 3, 3)[yi, xi]
    fiss = np.clip(1 - np.abs(long - 0.5) * 9, 0, 1) ** 1.5
    h = long * 0.5 + fine * 0.35 - fiss * 0.45
    col = ramp(0.50 + (long - 0.5) * 0.9 + (fine - 0.5) * 0.55 - fiss * 0.42,
               [(0, "#3c2819"), (0.3, "#694730"), (0.55, "#93694a"), (0.8, "#b98f68"), (1, "#d6b48a")])
    lichen = np.clip((noise(7, 7, 5) - 0.64) * 7, 0, 1)[..., None] * 0.4
    save("bark", col * (1 - lichen) + hexc("#8d9560") * lichen, h, 2.2)
    # Cut end: growth rings around the centre of the tile.
    r = np.hypot(x - 0.5, y - 0.5) * 2 + noise(5, 5, 7) * 0.12
    ring = 0.5 + 0.5 * np.sin(r * 44)
    crack = np.clip(1 - np.abs(np.arctan2(y - .5, x - .5) - 0.7 + noise(8, 8, 8) * .3) * 24, 0, 1) * (r < .8)
    save("cutwood", ramp(0.62 - ring * 0.25 + (noise(30, 30, 9) - .5) * .4 - crack * 0.6 - np.clip(r - .85, 0, 1) * 1.6,
                         [(0, "#5a3a20"), (0.4, "#b98852"), (0.7, "#dcb47c"), (1, "#f0d3a0")]), ring * 0.4 - crack, 0.8)
    # Thread: two-ply twist, diagonal strands.
    s = np.abs(np.sin((x * 1 + y * 6) * np.pi * 1)) ** 0.7
    fuzz = noise(40, 80, 11, 2)
    save("thread", ramp(s * 0.75 + fuzz * 0.3, [(0, "#8a5511"), (0.35, "#d2901c"), (0.7, "#f0b838"), (1, "#ffdb74")]), s * 0.6 + fuzz * .2, 1.6)
    # Leaf blade: u across, v along; mottled cells between fine veins.
    cells = noise(26, 26, 13, 3)
    vein = np.clip(1 - np.abs(((x - 0.5).__abs__() * 1.3 + y * 1.0) * 9 % 1 - 0.5) * 9, 0, 1)
    save("leaf", ramp(0.42 + (noise(5, 5, 14) - .5) * .7 + (cells - .5) * .45 + vein * .3,
                      [(0, "#3f6420"), (0.45, "#6f9634"), (0.8, "#a0c04c"), (1, "#c9dc7c")]), cells * .35 + vein * .35, 1.0)
    # Split poplar for matchsticks.
    g = noise(36, 2, 15, 4)
    save("matchwood", ramp(0.62 + (g - .5) * 1.1, [(0, "#a87a44"), (0.45, "#dcb47a"), (1, "#f5dfb0")]), g, 0.9)
    # Generic matte plastic/paint and scuffed steel; tinted by vertex colour.
    c = noise(9, 9, 17, 5)
    scratch = np.clip((noise(3, 90, 18, 3) - 0.62) * 8, 0, 1) * .5 + np.clip((noise(80, 3, 19, 3) - 0.64) * 8, 0, 1) * .4
    save("painted", np.clip(0.93 + (c - .5) * .28 - scratch[..., None][..., 0] * .10, 0, 1)[..., None] * np.array([1, .985, .95]), c * .2 - scratch * .15, 0.7)
    save("steel", np.clip(0.80 + (c - .5) * .5 - scratch * .22, 0, 1)[..., None] * np.array([1, .97, .91]), c * .12 - scratch * .3, 0.8)
    # Papery samara wing: fan of fine veins.
    f = noise(40, 2, 21, 3)
    save("samara", ramp(0.6 + (f - .5) * 1.2, [(0, "#8d5f2c"), (0.45, "#c99a52"), (1, "#f0d596")]), f, 0.9)
    # Stone.
    st = noise(6, 6, 23, 6, 0.6)
    save("stone", np.clip(0.80 + (st - .5) * .75 + np.clip((noise(60, 60, 24, 2) - .72) * 3, 0, 1) * .25, 0, 1)[..., None] * np.array([1, .97, .92]), st, 1.6)


if __name__ == "__main__":
    main()
