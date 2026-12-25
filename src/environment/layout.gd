extends RefCounted
## Where everything in the yard goes. The ground shader, the planting and the tests all
## read the same trails and clearings, so foliage can never grow over a route.
## All coordinates are (x, z).
const YARD_HALF := 120.0
const HERO := Rect2(-38, -44, 76, 74)
const TRAILS = [
	[Vector2(0,20),Vector2(0,-37),3.4],
	[Vector2(-18,-13),Vector2(16,-13),2.55],
	[Vector2(-17,-26),Vector2(14,-26),2.35],
	[Vector2(-14,-12),Vector2(-14,-26),1.7],
	[Vector2(8,-5),Vector2(18,-8),2.4],
	[Vector2(28,-15),Vector2(48,-15),2.5],
	[Vector2(42,-15),Vector2(34,-50),2.0],
	[Vector2(34,-50),Vector2(31,-99),2.0],
	[Vector2(0,-37),Vector2(-29,-99),2.0]
]
## The last trails are neutral rights of way and get paler gravel.
const NEUTRAL_FROM := 6
const CLEARINGS = [
	Vector3(0,-5,5.8), Vector3(8,-5,4.5), Vector3(0,1.5,3.8),
	Vector3(-9,-14,2.0), Vector3(11,-14,2.0), Vector3(-3,-26,2.4),
	Vector3(-15,-26,2.4), Vector3(13,-26,2.4), Vector3(42,-15,3.0), Vector3(-7.2,-3.4,2.0)
]
const TRACK_CENTER := Vector2(18,-18)
const TRACK_RADII := Vector2(12,10)
const TRACK_HALF := 2.8
const POND_CENTER := Vector2(-25,-17)
const POND_RADII := Vector2(5.4,7.2)
## Models that plants must not grow through: x, z, radius.
const SOLIDS = [
	Vector3(-11.6,-3.4,4.3), Vector3(7.0,4.6,2.0), Vector3(-7.4,10.2,2.0), Vector3(-6.0,5.6,1.5), Vector3(6.4,10.2,1.5),
	Vector3(-39,10,9.0), Vector3(-25,-34.5,7.5), Vector3(29,-37,7.0),
	Vector3(62,-2,9.0), Vector3(58,-34,9.0), Vector3(-60,16,9.0), Vector3(-72,-6,6.5), Vector3(-52,38,6.0), Vector3(8,-64,7.0), Vector3(-6,-80,5.0),
	Vector3(-52,-56,5.0)
]
## Sign posts: x, z, clear radius.
const SIGNS = [
	Vector3(-4.8,0,0.9), Vector3(-17.2,-9.8,0.9), Vector3(13.6,-3.6,0.9), Vector3(33.6,-11.4,0.9), Vector3(3.6,-36,0.9), Vector3(37.2,-51,0.9)
]

static func trail_distance(p: Vector2) -> float:
	## Signed distance to the nearest walkable route or clearing; negative inside.
	var d := 1e9
	for t in TRAILS:
		d = minf(d, p.distance_to(Geometry2D.get_closest_point_to_segment(p, t[0], t[1])) - float(t[2]))
	for c: Vector3 in CLEARINGS:
		d = minf(d, p.distance_to(Vector2(c.x, c.y)) - c.z)
	return minf(d, track_distance(p))

static func track_distance(p: Vector2) -> float:
	var q := (p - TRACK_CENTER) / TRACK_RADII
	var k := q.length()
	if k < 0.01:
		return 7.0
	# First-order distance to an ellipse is plenty for planting.
	var g := (q / TRACK_RADII).length() / k
	return absf(k - 1.0) / g - TRACK_HALF - 0.3

static func pond_distance(p: Vector2) -> float:
	var q := (p - POND_CENTER) / POND_RADII
	return (q.length() - 1.0) * 6.0

static func clearance(p: Vector2) -> float:
	## Distance from p to anything plants must stay off. Negative means blocked.
	var d := minf(trail_distance(p), pond_distance(p) - 0.5)
	for s: Vector3 in SOLIDS:
		d = minf(d, p.distance_to(Vector2(s.x, s.y)) - s.z)
	for s: Vector3 in SIGNS:
		d = minf(d, p.distance_to(Vector2(s.x, s.y)) - s.z)
	return d
