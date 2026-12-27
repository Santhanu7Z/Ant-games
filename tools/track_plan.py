#!/usr/bin/env python3
"""Check the PLANNED cross-country course in docs/ARCHITECTURE.md. Not used by the game yet."""
import math

# (x, z) in cm, closed loop, driven in this order. Start/finish is the first point.
POINTS = [(0, 190), (110, 215), (215, 270), (305, 215), (275, 120), (320, 20), (255, -75),
          (305, -190), (215, -285), (95, -235), (-15, -300), (-130, -250), (-240, -295),
          (-315, -200), (-250, -95), (-325, 10), (-265, 105), (-310, 225), (-195, 285), (-95, 215)]
CENTRE_KEEP_OUT = 120.0   # the old yard: nest, pond, trails, mission
EDGE = 380.0
IDEAL_PACE = 14.0         # cm/s average; measured carts average 7.4-8.4

def spline(i, t):
    p0, p1, p2, p3 = (POINTS[(i + k - 1) % len(POINTS)] for k in range(4))
    return tuple(0.5 * (2 * b + (c - a) * t + (2 * a - 5 * b + 4 * c - d) * t * t + (3 * b - a - 3 * c + d) * t ** 3)
                 for a, b, c, d in zip(p0, p1, p2, p3))

path = [spline(i, s / 200) for i in range(len(POINTS)) for s in range(200)]
length = sum(math.dist(path[i - 1], path[i]) for i in range(len(path)))

def radius(a, b, c):
    cross = abs((b[0] - a[0]) * (c[1] - a[1]) - (b[1] - a[1]) * (c[0] - a[0]))
    return math.inf if cross < 1e-9 else math.dist(a, b) * math.dist(b, c) * math.dist(a, c) / (2 * cross)

tight = min(radius(path[i - 20], path[i], path[(i + 20) % len(path)]) for i in range(len(path)))
near = min(math.hypot(*p) for p in path)
far = max(max(abs(p[0]), abs(p[1])) for p in path)
print(f"length {length:.0f} cm, lap at {IDEAL_PACE} cm/s {length / IDEAL_PACE:.0f} s")
print(f"tightest radius {tight:.1f} cm, nearest to centre {near:.0f} cm, furthest axis {far:.0f} cm")
assert length / IDEAL_PACE >= 120, "lap too short"
assert near > CENTRE_KEEP_OUT and far < EDGE - 15, "leaves the outer meadow"
assert tight > 15, "corner too tight"
