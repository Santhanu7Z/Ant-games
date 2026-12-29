#!/usr/bin/env python3
"""Check the shape of the cross-country course. src/vehicles/race_course.gd holds the same points."""
import math

# (x, z) in cm, closed loop, driven in this order. Start/finish is the first point.
POINTS = [
    (-60, 325), (60, 325), (180, 325), (285, 322), (345, 280), (340, 210), (312, 160),
    (342, 103), (314, 46), (342, -10), (322, -60), (255, -72), (185, -75), (158, -108),
    (188, -140), (260, -148), (330, -165), (348, -240), (335, -320), (280, -350), (200, -340),
    (150, -300), (95, -300), (55, -343), (0, -345), (-30, -300), (-35, -210), (-62, -165),
    (-100, -165), (-125, -210), (-130, -300), (-170, -345), (-260, -350), (-335, -315), (-348, -230),
    (-340, -140), (-300, -95), (-305, -45), (-345, -5), (-345, 40), (-300, 62), (-215, 52),
    (-178, 80), (-200, 115), (-280, 125), (-340, 160), (-345, 240), (-310, 305), (-220, 325)]
CENTRE_KEEP_OUT = 120.0   # the old yard: nest, pond, trails, mission
EDGE = 380.0
IDEAL_PACE = 23.0         # cm/s average: the quickest build measured on this course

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
