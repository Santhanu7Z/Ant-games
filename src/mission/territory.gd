extends RefCounted
## Colony ownership still follows plots, but Pip may explore the entire enclosed yard.
const Boundary = preload("res://src/environment/boundary.gd")
const NEUTRAL := [
	[Vector2(0, -37), Vector2(-29, -99)],
	[Vector2(31, -15), Vector2(42, -15)],
	[Vector2(42, -15), Vector2(34, -50)],
	[Vector2(34, -50), Vector2(31, -99)],
]

static func near_path(p: Vector2, a: Vector2, b: Vector2) -> bool:
	return p.distance_to(Geometry2D.get_closest_point_to_segment(p, a, b)) <= 2.2

static func bounds(land: int) -> Rect2:
	var expansion := maxi(0, land - 3)
	var contraction := maxi(0, 3 - land)
	var east := minf(115, 32.0 + 14.0 * expansion)
	var north := maxf(-115, -38.0 - 11.0 * expansion)
	var west := maxf(-115, -32.0 - 9.0 * expansion + 3.0 * contraction)
	var south := minf(115, 24.0 + 9.0 * expansion - 5.0 * contraction)
	return Rect2(west, north, east - west, south - north)

static func allowed(p: Vector3, land: int) -> bool:
	var flat := Vector2(p.x, p.z)
	if bounds(land).grow(0.001).has_point(flat):
		return true
	for path in NEUTRAL:
		if near_path(flat, path[0], path[1]):
			return true
	return false

## Physical exploration is independent of plot ownership.
static func walkable(p: Vector3) -> bool:
	return absf(p.x) < Boundary.EDGE and p.z > Boundary.NORTH and p.z < Boundary.EDGE
