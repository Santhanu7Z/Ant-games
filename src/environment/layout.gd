extends RefCounted
## Where everything in the yard goes. The ground shader, the planting and the tests all
## read the same trails and clearings, so foliage can never grow over a route.
## All coordinates are (x, z).
const YARD_HALF := 630.0
const HERO := Rect2(-38, -44, 76, 74)
const TRAILS = [
	[Vector2(0,24),Vector2(0,-12),4.7],
	[Vector2(0,-12),Vector2(0,-37),3.4],
	[Vector2(-19,12),Vector2(14,12),2.8],
	[Vector2(-6,-1),Vector2(12,0),3.2],
	[Vector2(-18,-13),Vector2(16,-13),2.55],
	[Vector2(-17,-26),Vector2(14,-26),2.35],
	[Vector2(-14,-12),Vector2(-14,-26),1.7],
	[Vector2(8,-3),Vector2(20,-9.5),2.4],
	[Vector2(-15,-26),Vector2(-19.5,-29.5),1.7],
	[Vector2(25.4,-6.2),Vector2(30,8),1.1],
	[Vector2(28,-15),Vector2(48,-15),2.5],
	[Vector2(42,-15),Vector2(34,-50),2.0],
	[Vector2(34,-50),Vector2(31,-99),2.0],
	[Vector2(0,-37),Vector2(-29,-99),2.0]
]
## The last trails are neutral rights of way and get paler gravel.
const NEUTRAL_FROM := 11
const CLEARINGS = [
	Vector3(0,-5,5.8), Vector3(8,-5,4.5), Vector3(0,4,6.2), Vector3(14,16,5.2), Vector3(-17,18,5.6),
	Vector3(-9,-14,2.0), Vector3(11,-14,2.0), Vector3(-3,-26,2.4),
	Vector3(-15,-26,2.4), Vector3(13,-26,2.4), Vector3(42,-15,3.0), Vector3(-7.2,-3.4,2.0), Vector3(46,-18,5.0), Vector3(33,-5,1.2),
	# Mission spots: caps and Rue, matchstick, washers, bridge peg, Tansy, Mint, rival line-up.
	Vector3(4.8,-28.3,2.0), Vector3(-1.2,-32.8,2.8), Vector3(18.5,-30.6,1.6), Vector3(-22.5,9.5,1.6),
	Vector3(-10.5,-14.9,1.8), Vector3(14,-17,1.6), Vector3(20.2,-8.7,2.6),
	# Loads Pip can collect.
	Vector3(-20,6.6,1.6), Vector3(-13.4,6.2,1.6), Vector3(-16.6,3.8,1.3), Vector3(9.4,-10.2,1.6), Vector3(1.4,-29.6,1.6), Vector3(9.6,-29.8,1.6),
	Vector3(25.4,-6.2,1.6), Vector3(35.4,-15.4,1.6), Vector3(19.5,-36,1.6), Vector3(30,8,1.8), Vector3(28.4,9.6,1.6)
]
## Moved loads from mission/places.gd. Keep the original clearings in the
## planting seed pass so moving one item does not reseed the entire garden.
const LOAD_RADIUS := 1.6
const LOADS := [
	Vector2(-2.4, -20.5), Vector2(15.2, -16.2), Vector2(6.2, -9.8),
	Vector2(2.8, -17.4), Vector2(4.2, -28), Vector2(-12.6, -27.8),
	Vector2(22, -36), Vector2(8.4, -31.6), Vector2(-16.6, 3.8), Vector2(25.4, -4.9)
]

# Remaining pickups already have terrain clearings or sit on a trail. Apply
# these only to plant footprints, without duplicating ground shader slots.
const TRAIL_LOADS := [
	Vector2(-9,-14), Vector2(-3,-26), Vector2(-1.2,-32.6), Vector2(1.4,-29.6),
	Vector2(-15,-26), Vector2(-2.4,-42), Vector2(30,8), Vector2(28.4,9.6),
	Vector2(-13.4,6.2), Vector2(-20,6.6), Vector2(37.4,-15.2), Vector2(42,-15)
]
const TRACK_EDGE := Vector2(33.5, -11)

# Index nearby loads once. Scatter and relief query this for every sample.
static var _find_cells := {}

static func find_distance(p: Vector2) -> float:
	if _find_cells.is_empty():
		for item in preload("res://src/mission/places.gd").PARTS:
			var at := Vector2(item.at.x, item.at.z)
			var cell := Vector2i((at / 8.0).floor())
			for x in range(-1, 2):
				for y in range(-1, 2):
					var key := cell + Vector2i(x, y)
					if not _find_cells.has(key):
						_find_cells[key] = []
					_find_cells[key].append(at)
	var nearest := INF
	var key := Vector2i((p / 8.0).floor())
	if _find_cells.has(key):
		for at: Vector2 in _find_cells[key]:
			nearest = minf(nearest, at.distance_squared_to(p))
	return sqrt(nearest) - 3.0

static func plant_clear(p: Vector2) -> bool:
	if p.distance_squared_to(TRACK_EDGE) < 2.25 or load_distance(p) <= 0.0 or find_distance(p) <= 0.0:
		return false
	for spot: Vector2 in TRAIL_LOADS:
		if p.distance_squared_to(spot) <= LOAD_RADIUS * LOAD_RADIUS:
			return false
	return true

static func load_distance(p: Vector2) -> float:
	var d := INF
	for load_at: Vector2 in LOADS:
		d = minf(d, p.distance_squared_to(load_at))
	return sqrt(d) - LOAD_RADIUS

## Fallen leaves that lead the eye along the first path: model, x, z, scale.
const BIG_LEAVES = [["leaf_dry_a", -5.9, 5.2, 0.95], ["leaf_dry_b", 6.5, 5.7, 0.8], ["leaf_dry_b", -5.9, -2.6, 0.6], ["leaf_dry_a", 3.3, -7.6, 0.7], ["leaf_dry_a", -5.3, 9.0, 0.9]]
const Course = preload("res://src/vehicles/race_course.gd")
## The cross-country course runs through the outer meadow. Plants there keep
## this far from its centre line.
const COURSE_CLEAR := Course.EDGE + Course.BANK_RUN_MAX + 2.0
const COURSE_CELL := 32.0
static var _course_cells: Dictionary = {}

## The leafcutters' oak: foot of the trunk (x, z) and the reach of its roots.
const TREE := Vector3(-220, -265, 54)

## Conservative sampled clearance, including the road bank and plant crown.
static func on_course(p: Vector2) -> bool:
	return p.length_squared() >= 100.0 * 100.0 and course_distance(p) < COURSE_CLEAR

## Distance to the middle of the road, true up to one cell (32 cm) and no less than that beyond.
static func course_distance(p: Vector2) -> float:
	if _course_cells.is_empty():
		var d := 0.0
		while d < Course.LENGTH:
			var at := Course.flat_point(d, 0.0)
			var q := Vector2(at.x, at.z)
			var key := Vector2i(floori(q.x / COURSE_CELL), floori(q.y / COURSE_CELL))
			if not _course_cells.has(key):
				_course_cells[key] = PackedVector2Array()
			_course_cells[key].append(q)
			d += 2.0
	var cell := Vector2i(floori(p.x / COURSE_CELL), floori(p.y / COURSE_CELL))
	var near := COURSE_CELL * COURSE_CELL
	for x in range(-1, 2):
		for z in range(-1, 2):
			for q: Vector2 in _course_cells.get(cell + Vector2i(x, z), []):
				near = minf(near, p.distance_squared_to(q))
	return sqrt(near)

## Rain left on the trodden earth: x, z, radius, phase of the outline.
const PUDDLES = [
	Vector4(1.55,-1.1,0.50,0.4), Vector4(-1.9,-3.4,0.62,2.1), Vector4(0.7,-8.6,0.95,4.0), Vector4(-1.4,-15.4,0.75,1.2), Vector4(6.2,-12.4,0.55,3.3),
	Vector4(1.8,-20.6,0.8,5.1), Vector4(-8.6,-25.4,0.7,0.9), Vector4(-13.8,-20.0,0.7,2.8), Vector4(1.3,12.4,0.75,4.6), Vector4(-1.7,16.6,0.55,1.9), Vector4(28.8,-14.2,0.7,3.9)
]
const POND_CENTER := Vector2(-25,-17)
const POND_RADII := Vector2(5.4,7.2)
## Models that plants must not grow through: x, z, radius.
const SOLIDS = [
	Vector3(-15.8,-6.7,1.1), Vector3(-11.6,-3.4,4.3), Vector3(14,16.5,2.0), Vector3(-19,18,2.0), Vector3(-16,20,1.5), Vector3(11,18.5,1.5),
	Vector3(-39,10,9.0), Vector3(-25,-34.5,7.5), Vector3(29,-37,7.0),
	Vector3(62,-2,9.0), Vector3(58,-34,9.0), Vector3(-60,16,9.0), Vector3(-72,-6,6.5), Vector3(-52,38,6.0), Vector3(8,-64,7.0), Vector3(-6,-80,5.0),
	Vector3(-52,-56,5.0)
]
## Sign posts: x, z, clear radius.
const SIGNS = [
	Vector3(4.4,-10,0.6), Vector3(-17.2,-9.8,0.9), Vector3(13.6,-3.6,0.9), Vector3(33.6,-11.4,0.9), Vector3(3.6,-36,0.9), Vector3(37.2,-51,0.9)
]

## Views kept open: from x, z, to x, z. Only low cover grows along them.
const VISTAS = [Vector4(7.4,15.8,17,8.6), Vector4(-17,-25,-24,-33), Vector4(-18.6,-10,-24,-16), Vector4(25.5,-5.8,22,-3)]

static func vista(p: Vector2) -> bool:
	for v: Vector4 in VISTAS:
		var a := Vector2(v.x, v.y)
		var b := Vector2(v.z, v.w)
		var q := Geometry2D.get_closest_point_to_segment(p, a, b)
		# The view widens away from the eye.
		if p.distance_to(q) < 1.5 + 0.22 * a.distance_to(q):
			return true
	return false

static func overlook(p: Vector2) -> bool:
	## Right at a viewpoint, where one stalk would fill the lens.
	for v: Vector4 in VISTAS:
		if p.distance_to(Vector2(v.x, v.y)) < 3.2:
			return true
	return false

static func wheel_distance(p: Vector2) -> float:
	var nearest := INF
	for trail in TRAILS:
		var line := Geometry2D.get_closest_point_to_segment(p, trail[0], trail[1])
		nearest = minf(nearest, absf(p.distance_to(line) - float(trail[2]) * 0.42))
	return nearest

static func trail_distance(p: Vector2) -> float:
	return minf(_original_trail_distance(p), minf(load_distance(p), find_distance(p)))

static func _original_trail_distance(p: Vector2) -> float:
	## Signed distance to the nearest walkable route or clearing; negative inside.
	var d := 1e9
	for t in TRAILS:
		d = minf(d, p.distance_to(Geometry2D.get_closest_point_to_segment(p, t[0], t[1])) - float(t[2]))
	for c: Vector3 in CLEARINGS:
		d = minf(d, p.distance_to(Vector2(c.x, c.y)) - c.z)
	return d

static func pond_distance(p: Vector2) -> float:
	var q := (p - POND_CENTER) / POND_RADII
	return (q.length() - 1.0) * 6.0

static func clearance(p: Vector2) -> float:
	## Distance from p to anything plants must stay off. Negative means blocked.
	return minf(planting_distance(p), load_distance(p))

static func planting_distance(p: Vector2) -> float:
	## The deterministic scatter pass excludes moved loads after sampling.
	var d := minf(_original_trail_distance(p), pond_distance(p) - 0.5)
	for s: Vector3 in SOLIDS:
		d = minf(d, p.distance_to(Vector2(s.x, s.y)) - s.z)
	for s: Vector3 in SIGNS:
		d = minf(d, p.distance_to(Vector2(s.x, s.y)) - s.z)
	return d

## Earth tinted by each colony: x, z, radius, kind (1 fire red, 2 sawdust, 3 dark litter, 4 worked earth).
const SOILS = [
	Vector4(-11.6,-3.4,6.2,4), Vector4(62,-2,17,2), Vector4(58,-34,15,2), Vector4(-60,16,18,1), Vector4(-72,-6,13,1),
	Vector4(-52,38,12,1), Vector4(8,-64,13,3), Vector4(-6,-80,10,3), Vector4(-39,10,11,4)
]
## Rises: x, z, radius, height. The first is dandelion hill.
const HILLS = [
	Vector4(18,7.5,9.5,4.4), Vector4(-15,15,9,2.6), Vector4(-19,-3,6,1.6), Vector4(9,24,8,1.8), Vector4(-10,-35,9,2.2), Vector4(15,-37,9,2.0), Vector4(41,-28,7,1.6)
]

static func relief(p: Vector2, lump: float, roll: float) -> float:
	## Terrain height. lump and roll are 0..1 noise values. Routes, clearings, the track
	## and building plots are exactly 0; banks rise away from them.
	var d := trail_distance(p)
	var pond := pond_distance(p)
	if pond < 0.4:
		return -1.25 * smoothstep(0.1, -2.6, pond)
	# A triangle touching a clearing can sample a vertex one grid diagonal away.
	if d <= 0.71 or p.distance_squared_to(TRACK_EDGE) < 2.25:
		return 0.0
	var room := d
	for s: Vector3 in SOLIDS:
		room = minf(room, p.distance_to(Vector2(s.x, s.y)) - s.z * 0.92)
	for s: Vector3 in SIGNS:
		room = minf(room, p.distance_to(Vector2(s.x, s.y)) - 0.3)
	if room <= 0.0:
		return 0.0
	var h := smoothstep(0.1, 1.6, room) * 0.22 * lump + smoothstep(0.6, 6.0, room) * (0.25 + 1.5 * roll)
	for hill: Vector4 in HILLS:
		var k := 1.0 - p.distance_to(Vector2(hill.x, hill.y)) / hill.z
		if k > 0.0:
			h += hill.w * k * k * (3.0 - 2.0 * k) * smoothstep(0.0, 3.5, room)
	h *= smoothstep(0.4, 4.0, pond)
	var rim := minf(minf(p.x - HERO.position.x, HERO.end.x - p.x), minf(p.y - HERO.position.y, HERO.end.y - p.y))
	return h * smoothstep(0.0, 5.0, rim) * smoothstep(0.71, 1.4, d)

## Hand-placed plants: model, x, z, size, optional yaw in radians and optional mesh variant.
const SPECIMENS = [
	["mound_b", -5.9, -11.9, 0.62], ["mound_a", -7.2, 2.6, 0.9], ["mound_b", 9.4, 1.0, 0.52], ["mound_a", 5.2, 14.4, 1.0], ["mound_c", 21.8, 16.7, 0.8],
	["mound_a", -6.2, 14.8, 1.1], ["mound_b", -11.2, -20.2, 0.7], ["mound_a", 20, -19, 1.0], ["mound_c", 17.4, -21, 1.0], ["mound_c", 23.3, -18, 1.1],
	["mound_a", 6.0, -31.0, 1.1], ["mound_b", 26.4, -4.0, 1.1], ["mound_a", 38.0, -10.0, 1.2], ["mound_b", 36.0, -21.5, 1.0],
	["mound_a", -17.0, 2.5, 1.2], ["mound_c", -16.6, -7.9, 0.9],
	["daisy_a", -9.6, 5.4, 1.0], ["daisy_b", -12.0, 7.0, 1.0], ["daisy_b", 10.8, 4.3, 0.61], ["daisy_a", 30.5, -31.0, 1.0],
	["daisy_b", -7.5, -32.0, 1.0], ["daisy_a", 38, 3, 1.2], ["daisy_a", -33, -6, 1.2], ["daisy_b", 19.0, -22.0, 0.62],
	["dandelion", 22.5, 2.0, 1.0], ["dandelion", -13.5, 12.0, 1.0], ["dandelion", 6.6, -34.4, 0.9], ["dandelion", 21.4, -17.0, 0.45],
	["daisy_b", 13.6, 11.8, 0.36], ["daisy_b", 15.6, 11.4, 0.43], ["daisy_a", 18.8, 12.0, 0.35], ["daisy_b", 12.2, 9.4, 0.34], ["violet", 11.6, 13.2, 0.84], ["violet", 12.5, 12.5, 0.61], ["violet", 14.6, 12.6, 0.65], ["violet", 16.8, 12.2, 0.72], ["violet", 13.2, 10.6, 0.68],
	# Fixed yaw on the hill keeps seed heads clear of their neighbours as they sway.
	["dandelion_puff", 17.5, 7.0, 0.72, 0.0], ["dandelion_puff", 19.0, 4.2, 1.04, 2.0],
	["dandelion_puff", 11.8, 6.55, 0.91, 2.2, "dandelion_harvest"], ["dandelion_puff", 21.0, 9.6, 1.06, 0.0],
	["dandelion_puff", 12.6, 8.6, 0.50, 2.0], ["dandelion_puff", 25.8, 11.6, 1.28, 0.0],
	["dandelion", 16.0, 4.4, 0.62], ["dandelion", 13.0, 6.0, 0.55],
	["dandelion_puff", -20.0, -3.4, 1.0], ["dandelion_puff", 24.5, -34.5, 1.0], ["dandelion_puff", 34.5, -5.6, 1.0],
	["shrooms_a", -18.6, -6.8, 0.62], ["plum_a", -3.6, -12.9, 0.7], ["plum_a", 4.9, -13.6, 0.8], ["shrooms_a", 22.5, 16.4, 0.7], ["broad_a", -5.4, 1.2, 0.8], ["plum_a", -23.2, 13.4, 0.8],
	["fern", -9.4, -21.2, 0.8], ["fern", 21.6, 14.0, 0.9], ["fern", -15.4, -32.2, 0.9], ["fern", -17.5, 7.0, 1.2], ["fern", 34.5, -31.5, 1.0], ["fern", 6.6, 20.0, 1.0],
	["mushroom_a", -6.5, -12.9, 0.9], ["mushroom_b", -7.6, -12.6, 1.0], ["mushroom_a", 10.8, 1.9, 1.1], ["mushroom_b", 11.7, 1.4, 1.2],
	["mushroom_a", -13.2, -21.2, 1.0], ["mushroom_b", -12.6, -22.0, 1.0], ["mushroom_b", 4.4, 14.0, 1.1], ["mushroom_a", 37.0, -9.0, 1.4], ["mushroom_a", 7.2, -30.0, 1.0], ["mushroom_b", 6.4, -29.4, 1.0]
]

static func on_big_leaf(p: Vector2) -> bool:
	## Stones would poke through the leaf.
	for l in BIG_LEAVES:
		if p.distance_to(Vector2(l[1], l[2])) < 1.7 * l[3]:
			return true
	return false

static func puddle_edge(q: Vector4, a: float) -> float:
	## Same outline as in ground.gdshader.
	return q.z * (1.0 + 0.20 * sin(a * 2.0 + q.w) + 0.10 * sin(a * 3.0 + q.w * 2.0) + 0.04 * sin(a * 5.0 + q.w))

static func in_puddle(p: Vector2, margin: float = 0.12) -> bool:
	for q: Vector4 in PUDDLES:
		var v := p - Vector2(q.x, q.y)
		# Bound the three sine terms before computing angles on dry ground.
		var reach := q.z * 1.34 + margin
		if v.length_squared() <= reach * reach and v.length() < puddle_edge(q, v.angle()) + margin:
			return true
	return false

static func in_soil(p: Vector2) -> bool:
	## Colony grounds have their own earth.
	for s in SOILS:
		if p.distance_to(Vector2(s.x, s.y)) < s.z * 0.9:
			return true
	return false
