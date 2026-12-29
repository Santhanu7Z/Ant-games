extends RefCounted
## Where the film is shot, beyond the commons: the leafcutters' oak and the race road.
## Everything here turns a mark on the set into a point in the world.
const Ground = preload("res://src/cinematic/ground.gd")
const Layout = preload("res://src/environment/layout.gd")
const Oak = preload("res://src/environment/great_tree.gd")
const Course = preload("res://src/vehicles/race_course.gd")

const FOOT := Vector3(Layout.TREE.x, 0, Layout.TREE.y)
const TOP := 174.4                       # the broad bough's walking height
const REACH := 62.0                      # how far out along it the film goes
static var _treads: Array = []
static var _bough
static var _lawn

## A point in the oak's own space: +z faces the yard, y is the height above the lawn.
static func tree(x: float, y: float, z: float) -> Vector3:
	return FOOT + Basis(Vector3.UP, atan2(-FOOT.x, -FOOT.z)) * Vector3(x, y, z)

## On the broad bough: `u` cm out from the fork, `h` above the bark, `w` across it.
static func bough(u: float, h: float, w: float) -> Vector3:
	var from: Vector3 = Oak.BROAD[0]
	var along: Vector3 = (Oak.BROAD[1] - from).normalized()
	var p := from + along * u + along.cross(Vector3.UP) * w
	return tree(p.x, TOP + h, p.z)

## On tread `i` of the stair that winds up the trunk; `across` runs from the bark to the rail.
static func stair(i: float, across: float = 0.5) -> Vector3:
	if _treads.is_empty():
		_treads = load(Oak.LEAVES).data.climb
	i = clampf(i, 0.0, _treads.size() - 1.001)
	var p := Vector3.ZERO
	# Evened out as the ramp over the treads is.
	for k in range(-2, 4):
		var c: Array = _treads[clampi(int(i) + k, 0, _treads.size() - 1)]
		var here := Vector3(c[0], c[1], c[2]).lerp(Vector3(c[3], c[4], c[5]), across)
		p += here * (lerpf(0.0, 0.2, 1.0 - fposmod(i, 1.0)) if k == -2 else (lerpf(0.0, 0.2, fposmod(i, 1.0)) if k == 3 else 0.2))
	return tree(p.x, p.y + 0.12, p.z)

## On the race road, `d` cm past the start line and `lane` to the driver's right.
static func road(d: float, h: float, lane: float) -> Vector3:
	var p := Course.flat_point(d, lane)
	p.y = Course.bank_height(d, lane) + h
	return p

# ---- surfaces ---------------------------------------------------------------
## The bark as it is modelled, felt for with rays.
static func bough_ground(world: World3D):
	if _bough != null:
		return _bough
	var box := Rect2(Vector2(bough(0, 0, 0).x, bough(0, 0, 0).z), Vector2.ZERO)
	for mark in [[-4, -12], [-4, 12], [REACH, -12], [REACH, 12]]:
		var p := bough(mark[0], 0, mark[1])
		box = box.expand(Vector2(p.x, p.z))
	var space := world.direct_space_state
	var root := bough(0, 0, 0)
	var out := bough(1, 0, 0) - root
	var side := bough(0, 0, 1) - root
	var found := [0]
	var feel := func(x: float, z: float) -> float:
		var p := Vector3(x, root.y, z) - root
		if absf(p.dot(side)) > 13.0 or p.dot(out) < -5.0 or p.dot(out) > REACH + 1.0:
			return TOP - 12.0
		var hit := space.intersect_ray(PhysicsRayQueryParameters3D.create(Vector3(x, TOP + 2.2, z), Vector3(x, TOP - 12.0, z)))
		if hit.is_empty():
			return TOP - 12.0
		found[0] += 1
		return hit.position.y
	var g = Ground.survey(box, feel, 0.5, TOP - 2.0)
	if found[0] < 100:
		# No solid tree in this world yet: a level bough, and try again next time.
		return Ground.survey(box, func(_x, _z): return TOP, 2.0, TOP - 2.0)
	_bough = g
	return g

## The lawn between the roots and the yard.
static func foot_ground(terrain):
	if _lawn == null:
		_lawn = Ground.survey(_box(tree(20, 0, 85), 72.0), terrain.height, 1.0)
	return _lawn

static func road_ground():
	var start := road(0, 0, 0)
	var ahead := Course.tangent(0.0)
	var right := Course.normal(0.0)
	return Ground.survey(_box(start, 46.0), func(x: float, z: float) -> float:
		var p := Vector3(x, 0, z) - Vector3(start.x, 0, start.z)
		return Course.bank_height(p.dot(ahead), p.dot(right)), 0.5)

static func _box(centre: Vector3, half: float) -> Rect2:
	return Rect2(centre.x - half, centre.z - half, half * 2.0, half * 2.0)

## Foliage gap for a shot, as `clear` wants it.
static func gap(p: Vector3, radius: float) -> Array:
	return [p.x, p.z, radius]
