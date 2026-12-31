extends RefCounted
## Shape of the course, shared by physics, rivals, visuals and the camera.
## A place on it is (distance along the lap, lane): lane 0 is the centre line,
## positive lanes are the driver's right.
##
## The line is a closed Catmull-Rom loop through POINTS, the same points as
## tools/track_plan.py, running round the outer meadow outside the old yard:
## a long main straight, S-bends, three hairpins that fold inward and a chicane.

## (x, z) in cm, driven in this order. Start and finish is the first.
const POINTS := [
	Vector2(-60, 325), Vector2(60, 325), Vector2(180, 325), Vector2(285, 322), Vector2(345, 280), Vector2(340, 210), Vector2(312, 160),
	Vector2(342, 103), Vector2(314, 46), Vector2(342, -10), Vector2(322, -60), Vector2(255, -72), Vector2(185, -75), Vector2(158, -108),
	Vector2(188, -140), Vector2(260, -148), Vector2(330, -165), Vector2(348, -240), Vector2(335, -320), Vector2(280, -350), Vector2(200, -340),
	Vector2(150, -300), Vector2(95, -300), Vector2(55, -343), Vector2(0, -345), Vector2(-30, -300), Vector2(-35, -210), Vector2(-62, -165),
	Vector2(-100, -165), Vector2(-125, -210), Vector2(-130, -300), Vector2(-170, -345), Vector2(-260, -350), Vector2(-335, -315), Vector2(-348, -230),
	Vector2(-340, -140), Vector2(-300, -95), Vector2(-305, -45), Vector2(-345, -5), Vector2(-345, 40), Vector2(-300, 62), Vector2(-215, 52),
	Vector2(-178, 80), Vector2(-200, 115), Vector2(-280, 125), Vector2(-340, 160), Vector2(-345, 240), Vector2(-310, 305), Vector2(-220, 325)]
const LENGTH := 3528.04
const HALF_WIDTH := 9.0      # driven surface; loose verge beyond
const WALL := 9.4            # the middle of a cart goes no further than the kerb
const BANK_RUN_MAX := 12.0
const EDGE := 11.2           # outermost ground the course covers
const STEP := 0.5            # cm between samples of the line
const BASE := 0.05
const BANK := 0.06

## Gates: nectar drops, except each third one which is gum.
const GATES := 54
const GATE_SPACING := LENGTH / (GATES + 1)

## Where each stretch begins, in cm along the lap. The long main straight is
## patio stone and runs through the start line.
const MEADOW := 345.0       # south-east sweeper
const ROOT_RUN := 492.0     # the S-bends
const GRAVEL_RUN := 800.0   # east hairpin
const CLOVER := 1176.0      # north-east corner
const MIRE := 1482.0        # chicane
const LITTER := 1900.0      # north hairpin
const BRIDGE := 2180.0
const BRIDGE_END := 2300.0
const SAND := 2500.0        # west chicane and hairpin
const RETURN := 2950.0
const PATIO := 3199.0

## The wind blows one way across the yard, so the course turns through it.
const WIND := Vector3(1, 0, 0)

enum Surface { EARTH, MUD, DUST, MOSS, GRAVEL, LEAVES, PLANK, STONE, GRASS, ROOTS }
const SURFACE_NAMES := ["packed earth", "mud", "sand", "moss", "gravel", "leaf litter", "bark bridge", "patio stone", "clover", "roots"]
## Sideways and driving hold. Above 1 only hard, smooth ground.
const GRIP := [1.0, 0.68, 0.82, 0.72, 0.84, 0.82, 1.03, 1.08, 0.80, 0.92]
## Soft ground: worse for narrow, heavy, smooth wheels.
const DRAG := [0.0, 2.2, 1.5, 2.0, 0.6, 0.7, 0.0, 0.0, 1.6, 0.0]
## Shaking: worse for stiff, unsteady carts.
const ROUGH := [0.0, 0.0, 0.0, 0.0, 0.8, 0.9, 0.0, 0.0, 0.0, 1.5]
## Hard and smooth: easy rolling and clean air, but treads hum.
const HARD := [0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.8, 1.0, 0.0, 0.0]

static var _pos := PackedVector2Array()
static var _dir := PackedVector2Array()
static var _bend := PackedFloat32Array()    # signed, + turning left

static func spline(i: int, t: float) -> Vector2:
	var n := POINTS.size()
	var a: Vector2 = POINTS[posmod(i - 1, n)]
	var b: Vector2 = POINTS[posmod(i, n)]
	var c: Vector2 = POINTS[posmod(i + 1, n)]
	var d: Vector2 = POINTS[posmod(i + 2, n)]
	return 0.5 * (2.0 * b + (c - a) * t + (2.0 * a - 5.0 * b + 4.0 * c - d) * t * t + (3.0 * b - a - 3.0 * c + d) * t * t * t)

static func _measure() -> void:
	const FINE := 600
	var line := PackedVector2Array([spline(0, 0.0)])
	var sums := PackedFloat64Array([0.0])
	for i in range(POINTS.size()):
		for s in range(1, FINE + 1):
			var p := spline(i, float(s) / FINE)
			sums.append(sums[-1] + p.distance_to(line[-1]))
			line.append(p)
	var count := int(round(LENGTH / STEP))
	var j := 0
	for i in range(count):
		var want: float = sums[-1] * i / count
		while sums[j + 1] < want:
			j += 1
		_pos.append(line[j].lerp(line[j + 1], (want - sums[j]) / maxf(sums[j + 1] - sums[j], 0.000001)))
	for i in range(count):
		_dir.append((_pos[(i + 1) % count] - _pos[posmod(i - 1, count)]).normalized())
	const SPAN := 12
	for i in range(count):
		# x right and z down: a left turn swings the heading negative.
		var turned := _dir[posmod(i - SPAN, count)].angle_to(_dir[(i + SPAN) % count])
		_bend.append(-turned / (2.0 * SPAN * sums[-1] / count))

## Index and blend for a distance round the lap.
static func _at(distance: float) -> Vector2:
	if _pos.is_empty():
		_measure()
	var f := fposmod(distance, LENGTH) / LENGTH * _pos.size()
	return Vector2(int(f) % _pos.size(), f - floorf(f))

static func tangent(distance: float) -> Vector3:
	var at := _at(distance)
	var i := int(at.x)
	var d := _dir[i].lerp(_dir[(i + 1) % _dir.size()], at.y).normalized()
	return Vector3(d.x, 0.0, d.y)

## The driver's right.
static func normal(distance: float) -> Vector3:
	var t := tangent(distance)
	return Vector3(-t.z, 0.0, t.x)

static func flat_point(distance: float, lane: float) -> Vector3:
	var at := _at(distance)
	var i := int(at.x)
	var p := _pos[i].lerp(_pos[(i + 1) % _pos.size()], at.y)
	return Vector3(p.x, 0.0, p.y) + normal(distance) * lane

static func point(distance: float, lane: float = 0.0) -> Vector3:
	var p := flat_point(distance, lane)
	p.y = height(distance, lane)
	return p

## Signed: positive where the road turns left.
static func curvature(distance: float) -> float:
	var at := _at(distance)
	var i := int(at.x)
	return lerpf(_bend[i], _bend[(i + 1) % _bend.size()], at.y)

## 1 in a tight bend, 0 on a straight.
static func bend(distance: float) -> float:
	return clampf(absf(curvature(distance)) * 40.0, 0.0, 1.0)

static func _window(d: float, start: float, end: float, soft: float) -> float:
	return smoothstep(start - soft, start + soft, d) * (1.0 - smoothstep(end - soft, end + soft, d))

static func bank_slope(distance: float) -> float:
	return BANK * clampf(curvature(distance) * 40.0, -1.0, 1.0)

## The big shape of the land along the lap, in cm: (distance, height).
const HILLS := [
	Vector2(0, 0.0), Vector2(345, 0.0), Vector2(420, 3.5), Vector2(495, 0.8), Vector2(800, 0.8), Vector2(930, 9.0), Vector2(1000, 9.0),
	Vector2(1110, 2.0), Vector2(1220, 5.0), Vector2(1350, 1.0), Vector2(1480, 0.0), Vector2(1900, 0.0), Vector2(2010, 3.0), Vector2(2110, 2.0),
	Vector2(2350, 2.0), Vector2(2500, 0.5), Vector2(2620, 0.5), Vector2(2700, 6.0), Vector2(2790, 1.0), Vector2(2950, 3.5), Vector2(3100, 0.5), Vector2(3200, 0.0)]

## Height of the land without ripples: what gravity pulls along.
static func land(distance: float) -> float:
	var d := fposmod(distance, LENGTH)
	var y := 0.0
	for i in range(HILLS.size()):
		var a: Vector2 = HILLS[i]
		var b: Vector2 = HILLS[i + 1] if i + 1 < HILLS.size() else Vector2(LENGTH, HILLS[0].y)
		if d >= a.x and d < b.x:
			y = lerpf(a.y, b.y, smoothstep(a.x, b.x, d))
			break
	# The bark bridge: a ramp up, a flat deck, a ramp down.
	return y + 2.5 * smoothstep(BRIDGE, BRIDGE + 16.0, d) * (1.0 - smoothstep(BRIDGE_END - 16.0, BRIDGE_END, d))

## Rise per cm along the road.
static func grade(distance: float) -> float:
	return land(distance + 0.5) - land(distance - 0.5)

# x = lip, y = centre lane, z = what lies behind the springy bark.
const WATER := 1
const RESIN := 2
const KICKS := [Vector3(210, -3, WATER), Vector3(1080, 3, RESIN),
	Vector3(1755, -3, WATER), Vector3(2455, 3, RESIN)]
const CUT := Vector3(1640, 1695, -6.3)

# Rolled bark lifts the outside of alternating turns. Signed side, soft ends.
static func curl(d: float) -> float:
	if d > 320 and d < 484:
		return _window(d, 347, 457, 26)
	if d > 1190 and d < 1440:
		return _window(d, 1220, 1410, 29)
	if d > 1980 and d < 2170:
		return -_window(d, 2010, 2140, 29)
	if d > 2630 and d < 2810:
		return _window(d, 2660, 2780, 29)
	return 0.0

static func wall_slope(distance: float, lane: float) -> float:
	var c := curl(fposmod(distance, LENGTH))
	return (1.0 - smoothstep(8.1, 9.5, absf(lane))) * c * smoothstep(3.4, 5.6, lane * signf(c)) * (1.75 - 0.8 * smoothstep(6.6, 8.0, absf(lane)))

static func fork(d: float) -> float:
	if d > 880 and d < 1060:
		return _window(d, 902, 1038, 21)
	if d > 2820 and d < 3030:
		return _window(d, 2845, 3005, 24)
	return 0.0

static func shoreline(x: float, z: float) -> float:
	# The shader uses the same lobes, in cm relative to each takeoff.
	var a := x + 0.67 * sin(z * 0.87) + 0.28 * sin(z * 2.2)
	var b := z - 9.5 + 0.58 * sin(x * 1.65)
	return Vector2(a / 4.55, b / 6.6).length() + 0.055 * sin(x * 2.5 + z * 1.5)

static func kicker(d: float) -> Vector3:
	for k: Vector3 in KICKS:
		if d >= k.x - 36.0 and d <= k.x + 20.0:
			return k
	return Vector3.ZERO

static func patch(d: float, lane: float) -> int:
	var k := kicker(d)
	if k.z > 0 and shoreline(lane - k.y, d - k.x) <= 1.0:
		return int(k.z)
	return 0

static func in_cut(d: float, lane: float) -> bool:
	return d >= CUT.x and d <= CUT.y and absf(lane - CUT.z) <= 1.65

static func height(distance: float, lane: float) -> float:
	var d := fposmod(distance, LENGTH)
	var slope := bank_slope(d)
	var y := BASE + land(d) + slope * lane + absf(slope) * EDGE
	var c := curl(d)
	if c * lane > 0:
		var x := absf(lane)
		var cap := clampf((x - 8.1) / 1.4, 0, 1)
		x -= 1.4 * cap*cap*cap * (1.0 - 0.5*cap) + maxf(x - 9.5, 0)
		# Integral of smoothstep gives a continuous tyre contact tangent.
		var u := clampf((x - 3.4) / 2.2, 0, 1)
		var v := clampf((x - 6.6) / 1.4, 0, 1)
		y += absf(c) * (1.75 * (2.2 * u*u*u * (1.0 - 0.5*u) + maxf(x - 5.6, 0)) - 0.8 * (1.4 * v*v*v * (1.0 - 0.5*v) + maxf(x - 8, 0)))
	var split := fork(d)
	if split > 0:
		y += split * (1.2 * smoothstep(4.0, 5.8, lane) * (1.0 - smoothstep(8.7, EDGE, lane)) + 0.85 * (1.0 - smoothstep(0, 1.6, absf(lane - 3.6))))
	var k := kicker(d)
	if k.z > 0:
		if k.z == WATER and d >= k.x + 1.0:
			var radius := shoreline(lane - k.y, d - k.x)
			var pool := 0.16 if k.x < 300 else 0.51
			y = lerpf(pool, y, smoothstep(0.96, 1.58, radius))
			y += 0.11 * (1.0 - smoothstep(0.0, 0.34, absf(radius - 1.18)))
		var ramp := clampf((d - k.x + 9.0) / 9.0, 0, 1)
		y += 1.35 * ramp * ramp * (1.0 - smoothstep(k.x, k.x + 2.8, d)) * (1.0 - smoothstep(2.3, 4.0, absf(lane - k.y)))
	var w := _window(d, ROOT_RUN + 20.0, GRAVEL_RUN - 30.0, 6.0)
	if w > 0.0:
		# Root ridges, lying a little askew.
		y += w * 0.16 * pow(0.5 + 0.5 * sin((d + lane * 0.3) * TAU / 7.0), 3.0)
	w = _window(d, LITTER + 10.0, BRIDGE - 10.0, 6.0) + _window(d, BRIDGE_END + 10.0, SAND - 10.0, 6.0)
	if w > 0.0:
		y += w * 0.07 * (1.0 + sin(d * 0.9 + lane * 0.7) * sin(d * 0.37 - lane * 0.45))
	return y

## Bank apron: keep the slope walkable and prevent inside offsets folding over tight turns.
static func bank_foot(distance: float, side: float) -> float:
	var h := height(distance, side * EDGE)
	var run := clampf(h * 1.55 + 0.22, 0.6, BANK_RUN_MAX)
	var bend_here := curvature(distance)
	if side * bend_here < 0.0:
		run = minf(run, maxf(0.6, 1.0 / absf(bend_here) - EDGE - 0.6))
	return EDGE + run

## Surface above the flat lawn at a lane outside the driven road.
static func bank_height(distance: float, lane: float) -> float:
	if absf(lane) <= EDGE:
		return height(distance, lane)
	var side := signf(lane)
	var t := clampf((absf(lane) - EDGE) / (bank_foot(distance, side) - EDGE), 0.0, 1.0)
	return maxf(0.0, lerpf(height(distance, side * EDGE), -0.1, t))

## Which stretch a distance is on, before patches and verges.
static func stretch(distance: float) -> int:
	var d := fposmod(distance, LENGTH)
	if d < MEADOW or d >= PATIO:
		return Surface.STONE
	if d < ROOT_RUN:
		return Surface.EARTH
	if d < GRAVEL_RUN:
		return Surface.ROOTS
	if d < CLOVER:
		return Surface.GRAVEL
	if d < MIRE:
		return Surface.GRASS
	if d < LITTER:
		return Surface.MUD
	if d >= BRIDGE and d < BRIDGE_END:
		return Surface.PLANK
	if d < SAND:
		return Surface.LEAVES
	if d < RETURN:
		return Surface.DUST
	return Surface.EARTH

static func surface(distance: float, lane: float) -> int:
	if absf(lane) > HALF_WIDTH - 0.15:
		return Surface.MOSS
	var d := fposmod(distance, LENGTH)
	if in_cut(d, lane) or (fork(d) > 0.05 and lane > 5.0) or curl(d) * lane > 3.8:
		return Surface.PLANK
	var on := stretch(d)
	# A firmer line wanders through the mire: worth finding on narrow wheels.
	if on == Surface.MUD and absf(lane - 4.5 * sin(d * TAU / 190.0)) < 2.2:
		return Surface.EARTH
	return on

## Signed separation along the track, including traffic a lap ahead or behind.
static func separation(start: float, other: float) -> float:
	var gap := other - start
	return gap - roundf(gap / LENGTH) * LENGTH

static func gate_distance(gate: int) -> float:
	return gate * GATE_SPACING

static func gate_lane(gate: int) -> float:
	return sin(gate * 2.31) * 6.0

static func gate_is_gum(gate: int) -> bool:
	return gate % 3 == 0

## Wind over the course in world space. Gusts come round every few seconds.
static func wind(distance: float, clock: float) -> Vector3:
	var along := fposmod(distance, LENGTH) / LENGTH * TAU
	var exposed := 0.5 + 0.5 * cos(along)          # 1 on the home straight
	var strength := lerpf(5.0, 14.0, pow(exposed, 0.8))
	return WIND * strength * (1.0 + 0.14 * sin(clock * 1.3) + 0.07 * sin(clock * 3.1 + distance * 0.2))

## The same wind as the driver feels it: (from behind, towards the right).
static func wind_felt(distance: float, clock: float) -> Vector2:
	var w := wind(distance, clock)
	return Vector2(w.dot(tangent(distance)), w.dot(normal(distance)))
