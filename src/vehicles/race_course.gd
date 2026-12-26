extends RefCounted
## Shape of the course, shared by physics, rivals, visuals and the camera.
## A place on it is (distance along the lap, lane): lane 0 is the centre line,
## positive lanes are the outside of the bend and the driver's right.
const CENTER := Vector3(20, 0, -19.5)
const RX := 12.0
const RZ := 10.0
const LENGTH := 69.25
const HALF_WIDTH := 3.6      # driven surface; pebbles and moss beyond
const WALL := 3.2            # the middle of a cart goes no further: its wheels meet the kerb, 4.6 out
const TABLE := 720
## Gates every 9 cm: nectar drops, except each third one which is gum.
const GATE_SPACING := 9.0
const GATES := 7
const BUMP_START := 7.0
const BUMP_END := 13.0
const CREST := 34.6
const CREST_HALF := 5.0
const CREST_HEIGHT := 0.65
const BASE := 0.05

## The wind blows one way across the yard, so the course turns through it:
## behind you past the start, across the first bend, in your face on the back
## stretch where the hedge takes the worst of it, and across again.
const WIND := Vector3(1, 0, 0)

enum Surface { EARTH, MUD, DUST, MOSS }
const GRIP := [1.0, 0.70, 0.84, 0.72]
const DRAG := [0.0, 1.3, 0.35, 3.6]
const SURFACE_NAMES := ["packed earth", "mud", "dust", "moss"]

static var _angle := PackedFloat32Array()

## Ellipse angle at a distance, measured in cm along the centre line.
static func angle(distance: float) -> float:
	if _angle.is_empty():
		_measure()
	var f := fposmod(distance, LENGTH) / LENGTH * TABLE
	var i := int(f)
	return lerpf(_angle[i], _angle[i + 1], f - i)

static func _measure() -> void:
	const FINE := 7200
	var sums := PackedFloat32Array([0.0])
	var before := Vector2(0, RZ)
	for i in range(1, FINE + 1):
		var a := TAU * i / FINE
		var here := Vector2(RX * sin(a), RZ * cos(a))
		sums.append(sums[i - 1] + here.distance_to(before))
		before = here
	var j := 0
	for i in range(TABLE + 1):
		var want := sums[FINE] * i / TABLE
		while j < FINE - 1 and sums[j + 1] < want:
			j += 1
		var span := maxf(sums[j + 1] - sums[j], 0.000001)
		_angle.append(TAU * (j + clampf((want - sums[j]) / span, 0.0, 1.0)) / FINE)

static func normal(distance: float) -> Vector3:
	var a := angle(distance)
	return Vector3(RZ * sin(a), 0.0, RX * cos(a)).normalized()

static func tangent(distance: float) -> Vector3:
	var a := angle(distance)
	return Vector3(RX * cos(a), 0.0, -RZ * sin(a)).normalized()

static func flat_point(distance: float, lane: float) -> Vector3:
	var a := angle(distance)
	return CENTER + Vector3(RX * sin(a), 0.0, RZ * cos(a)) + normal(distance) * lane

static func point(distance: float, lane: float = 0.0) -> Vector3:
	var p := flat_point(distance, lane)
	p.y = height(distance, lane)
	return p

static func curvature(distance: float) -> float:
	var a := angle(distance)
	var c := cos(a)
	var s := sin(a)
	return RX * RZ / pow(RX * RX * c * c + RZ * RZ * s * s, 1.5)

## 1 in the middle of the two tight bends, 0 on the straighter halves.
static func bend(distance: float) -> float:
	var s := sin(angle(distance))
	return s * s

static func _window(d: float, start: float, end: float, soft: float) -> float:
	return smoothstep(start - soft, start + soft, d) * (1.0 - smoothstep(end - soft, end + soft, d))

static func bank_slope(distance: float) -> float:
	return 0.115 * smoothstep(0.45, 0.95, bend(distance))

static func height(distance: float, lane: float) -> float:
	var d := fposmod(distance, LENGTH)
	var y := BASE + bank_slope(d) * clampf(lane + 0.6, 0.0, 4.7)
	# A molehill across the back stretch.
	var c := absf(d - CREST)
	if c < CREST_HALF:
		y += CREST_HEIGHT * (0.5 + 0.5 * cos(c / CREST_HALF * PI))
	# Roots under the first stretch: three low ripples, staggered by lane.
	var w := _window(d, BUMP_START, BUMP_END, 0.6)
	if w > 0.0:
		y += w * 0.075 * (0.5 + 0.5 * sin((d + lane * 0.22) * 3.1))
	return y

static func surface(distance: float, lane: float) -> int:
	if absf(lane) > HALF_WIDTH - 0.15:
		return Surface.MOSS
	var d := fposmod(distance, LENGTH)
	if d > 43.0 and d < 49.0 and lane > 0.15 + 0.5 * sin(d * 1.7):
		return Surface.MUD
	if d > 20.5 and d < 28.0 and lane < -0.9 + 0.35 * sin(d * 1.3):
		return Surface.DUST
	return Surface.EARTH

## Signed separation along the track, including traffic a lap ahead or behind.
static func separation(start: float, other: float) -> float:
	var gap := other - start
	return gap - roundf(gap / LENGTH) * LENGTH

static func gate_distance(gate: int) -> float:
	return gate * GATE_SPACING

static func gate_lane(gate: int) -> float:
	return sin(gate * 2.31) * 2.1

static func gate_is_gum(gate: int) -> bool:
	return gate % 3 == 0

## Wind over the course in world space. Gusts come round every few seconds.
static func wind(distance: float, clock: float) -> Vector3:
	var along := fposmod(distance, LENGTH) / LENGTH * TAU
	var exposed := 0.5 + 0.5 * cos(along)          # 1 at the start line, 0 behind the hedge
	var strength := lerpf(5.0, 14.0, pow(exposed, 0.8))
	return WIND * strength * (1.0 + 0.14 * sin(clock * 1.3) + 0.07 * sin(clock * 3.1 + distance * 0.2))

## The same wind as the driver feels it: (from behind, towards the outside).
static func wind_felt(distance: float, clock: float) -> Vector2:
	var w := wind(distance, clock)
	return Vector2(w.dot(tangent(distance)), w.dot(normal(distance)))
