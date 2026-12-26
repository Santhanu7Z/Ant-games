extends RefCounted
## One vehicle's physics, in course coordinates. Player and rivals use this
## same body, and nothing in it is random, so a race can be replayed exactly.
##
## Everything it knows about the vehicle comes from Assembly.stats(): engines
## and sails push, wheels roll and hold, weight sits where the parts are.
## Heading is measured from the course direction. The cart follows most of the
## bend by itself (the ants lean and the rut guides the wheels); the rest is
## the driver's. Ask for more grip than the wheels have and it slides; ask for
## more than its width will bear and it lifts a wheel, then goes over.
const Course = preload("res://src/vehicles/race_course.gd")
const Assembly = preload("res://src/vehicles/assembly.gd")
const Balance = preload("res://src/vehicles/assembly_stats.gd")
const GRAVITY := 9.8
const FOLLOW := 0.86         # share of the bend taken without steering
const BRAKE := 9.0
const BRAKED_PACE := 0.40    # brake and throttle together: a crawl
const HIKE := 0.22           # g of cornering the driver saves by leaning out
const SPILL_TIME := 1.5      # seconds to set it back on its wheels
const WORK := 2.0            # how much faster knots work loose than wood breaks
const NECTAR := 6.0          # extra push from a drop

var design: Dictionary = {}
var rider := "pip"
var stats: Dictionary = {}
var top := 8.0
var handling := 2.5
var mass := 1.0
var toughness := 100.0
var traction := 1.0
var stability := 1.0

var distance := 0.0
var lane := 0.0
var heading := 0.0           # + towards the outside (driver's right)
var speed := 0.0
var slip := 0.0              # sideways speed, + outwards
var steer := 0.0
var height := 0.0
var rise := 0.0
var airborne := false
var load := 1.0              # wheel load, 1 = standing still
var roll := 0.0              # + leans to the outside
var pitch := 0.0             # + nose up
var dive := 0.0              # -1 braking .. +1 accelerating, smoothed
var damage := 0.0            # points taken off toughness
var boost := 0.0
var gum := 0.0
var snagged := 0.0           # someone's burr has hold of it
var spin_up := 0.0           # wheelspin 0..1
var surface := 0
var jolt := 0.0              # last impact strength, for camera, dust and sound
var wind := Vector2.ZERO     # along the course, and outwards
var sail_up := true
var sail_set := 1.0          # 0 furled .. 1 full, moves over half a second
var sail_fill := 0.0         # how hard the sail is drawing, -1..1
var tilt := 0.0              # 0 on its wheels .. 1 going over
var spilled := 0.0           # seconds left of picking it up
var lost: Array[String] = [] # keys that have come off, for the race to collect ...
var lost_from: Dictionary = {} # ... and the design they are keys of
var finished_at := -1.0
var _loose := 0.0
var _holds: Dictionary = {}

func setup(value: Dictionary, who: String = "pip") -> void:
	design = value
	rider = who
	_read(Assembly.stats(design, rider))
	_holds.clear()
	for bit in stats.bits:
		_holds[bit.key] = bit.hold
	height = Course.height(distance, lane)

func _read(value: Dictionary) -> void:
	stats = value
	top = stats.speed if not stats.drives.is_empty() else stats.wind_speed
	handling = stats.handling
	mass = stats.weight
	toughness = stats.durability
	traction = stats.traction
	stability = stats.stability

func condition() -> float:
	return clampf(1.0 - damage / toughness, 0.0, 1.0)

## A battered cart loses pull: nothing until a third gone, then up to 18%.
func wear() -> float:
	return 0.18 * smoothstep(0.35, 1.0, damage / toughness)

func surface_grip(on: int) -> float:
	return lerpf(Course.GRIP[on], 1.0, stats.bite * 0.85)

func grip_limit() -> float:
	var g: float = GRAVITY * traction * surface_grip(surface) * load
	g *= 1.0 - 0.45 * tilt
	return maxf(0.4, g * (1.0 - 0.30 * _loose))

func sliding() -> bool:
	return absf(slip) > 1.15 and spilled <= 0.0

## Sideways g it can take towards the outside of the bend.
func tip_limit() -> float:
	return stats.tip_out + HIKE

func step(dt: float, steering: float, brake: float, throttle: float) -> void:
	jolt = 0.0
	surface = Course.surface(distance, lane)
	boost = maxf(0.0, boost - dt)
	gum = maxf(0.0, gum - dt)
	snagged = maxf(0.0, snagged - dt)
	sail_set = move_toward(sail_set, 1.0 if sail_up else 0.0, dt * 2.2)
	if spilled > 0.0:
		_get_up(dt)
		return
	var grip := grip_limit()
	var curve := Course.curvature(distance) / (1.0 + Course.curvature(distance) * lane)
	var before := speed

	# -- Along the cart. Engines work through the wheels, sails do not.
	var ground := 0.0
	var air := 0.0
	var effort := throttle * (1.0 - wear())
	ground += maxf(0.0, Balance.LEGS * (1.0 - speed / Balance.LEGS_CUT)) * effort
	for drive in stats.drives:
		var pull: float = drive.force * maxf(0.0, 1.0 - pow(speed / drive.cut, 3.0)) * effort
		if drive.air:
			air += pull
		else:
			ground += pull
	if boost > 0.0:
		air += NECTAR * throttle * clampf(1.6 - speed / (top * 1.45), 0.0, 1.0)
	var side_wind := 0.0
	sail_fill = 0.0
	var over := 0.0              # how hard the sail tries to push it over
	for sail in stats.sails:
		var push := Balance.sail_force(sail, speed, wind, true) * lerpf(0.04, 1.0, sail_set)
		air += push.x
		side_wind += push.y
		over += push.y * sail.height
		sail_fill = clampf(push.length() / (5.0 * sail.area) * signf(push.x + 0.01), -1.0, 1.0)
	var room := grip * mass * 0.80
	spin_up = clampf((ground - room) / (4.0 * mass), 0.0, 1.0) if speed < top * 0.6 else 0.0
	ground = minf(ground, room)
	var soft: float = Course.DRAG[surface] * (0.35 + stats.sink * 2.2) * (1.25 - 0.75 * stats.bite)
	var resist: float = (stats.roll + soft * clampf(speed / 6.0, 0.0, 1.2)) * mass + stats.drag * speed * speed
	if gum > 0.0 and speed > top * 0.5:
		resist += 14.0 * mass
	if snagged > 0.0:
		resist += 3.0
	if throttle <= 0.0:
		resist += 0.6 * mass
	if brake > 0.0 and (throttle <= 0.0 or speed > top * BRAKED_PACE):
		resist += brake * minf(BRAKE, grip * 0.95) * mass
	speed += (ground + air) / mass * dt
	speed = maxf(0.0, speed - resist / mass * dt)
	dive = lerpf(dive, clampf((speed - before) / dt / 8.0, -1.0, 1.0), minf(1.0, dt * 9.0))

	# -- Turning. Weight on the front wheels sharpens it; weight off the back
	# lets the tail go, which is how a tap of the brake starts a drift.
	var sharp: float = (3.5 + handling * 1.6) * (1.0 - 0.45 * stats.spring)
	steer = move_toward(steer, clampf(steering, -1.0, 1.0), dt * sharp)
	var front := clampf(1.0 - dive * 0.42 / stability, 0.72, 1.40)
	var lively: float = 0.6 + stats.loose * 0.7
	_loose = lerpf(_loose, clampf((-dive * 1.5 + spin_up * 0.7) * absf(steer) * lively, 0.0, 1.0), minf(1.0, dt * 7.0))
	var bite := clampf(grip / 8.5, 0.25, 1.1)
	var turn: float = (steer * (0.42 + 0.30 * handling) * front * bite + stats.pull * 0.55 + side_wind / mass * 0.02) * clampf(speed / 3.0, 0.0, 1.0)
	var settle: float = heading * (2.7 if absf(steer) < 0.05 else 1.5) * (1.0 + 0.4 * maxf(0.0, stats.steady))
	var over_ground := speed * cos(heading) / (1.0 + Course.curvature(distance) * lane)
	heading += (turn * (1.0 + _loose * 0.7) - settle + Course.curvature(distance) * over_ground * (1.0 - FOLLOW)) * dt
	heading = clampf(heading, -0.85, 0.85)

	# -- Sideways. Wheels resist slip up to the grip limit; the bank helps.
	var yaw := curve * speed * FOLLOW - turn
	var bank := GRAVITY * Course.bank_slope(distance) * smoothstep(-0.8, 0.6, lane)
	var sideways := speed * yaw - bank
	slip += (sideways + side_wind / mass * 0.6) * dt
	var hold := minf(absf(slip) * (1.0 - exp(-24.0 * dt)), grip * dt)
	slip = clampf(slip - signf(slip) * hold, -4.5, 4.5)
	if absf(slip) > 0.6:
		speed = maxf(0.0, speed - (absf(slip) - 0.6) * 1.5 * dt)
	_topple(dt, clampf(sideways, -grip, grip) / GRAVITY + over * 0.45 / (mass * GRAVITY * stats.balance.y))

	var scale := 1.0 + Course.curvature(distance) * lane
	distance += (speed * cos(heading) - slip * sin(heading)) / scale * dt
	lane += (speed * sin(heading) + slip * cos(heading)) * dt
	if absf(lane) > Course.WALL:
		var hit := absf(speed * sin(heading) + slip)
		var side := signf(lane)
		lane = side * Course.WALL
		heading *= -0.25
		slip *= -0.25
		speed *= 1.0 - minf(0.22, hit * 0.07 + 0.007)   # the kerb also drags
		if hit > 0.8:   # leaning on the pebbles costs speed, not parts
			hurt(hit * 1.8, Vector3(side, 0, -0.6))
	_suspend(dt, yaw)

## More sideways g than its width can bear lifts the inside wheels. There is
## time to steer out of it before it goes over.
func _topple(dt: float, g: float) -> void:
	var limit: float = tip_limit() if g > 0.0 else stats.tip_in + HIKE
	var excess := absf(g) / limit - 1.0
	tilt = clampf(tilt + (excess * 5.0 if excess > 0.0 else -2.6) * dt, 0.0, 1.0)
	if tilt >= 1.0:
		spilled = SPILL_TIME
		sail_up = sail_up and stats.sails.size() > 0
		hurt(9.0, Vector3(signf(g), 0.6, 0))

func _get_up(dt: float) -> void:
	spilled = maxf(0.0, spilled - dt)
	var before := distance
	speed = maxf(0.0, speed - 9.0 * dt)
	slip = move_toward(slip, 0.0, dt * 6.0)
	heading = move_toward(heading, 0.0, dt)
	distance += speed * dt
	lane = clampf(lane + slip * dt, -Course.WALL, Course.WALL)
	height = Course.height(distance, lane)
	rise = 0.0
	tilt = clampf(spilled / SPILL_TIME * 2.0, 0.0, 1.0)
	pitch = lerpf(pitch, 0.0, dt * 6.0)
	spin_up = 0.0
	if distance < before:
		distance = before
	if spilled <= 0.0:
		tilt = 0.0
		steer = 0.0

func _suspend(dt: float, yaw: float) -> void:
	var floor_y := Course.height(distance, lane)
	rise -= GRAVITY * dt
	height += rise * dt
	airborne = height > floor_y + 0.02
	if height <= floor_y:
		var ahead := Course.height(distance + 0.2, lane)
		var climb := (ahead - floor_y) / 0.2 * speed
		var landing := climb - rise
		var soak: float = stats.spring
		load = clampf(1.0 + (landing - GRAVITY * dt) * 0.22 * (1.0 - 0.7 * soak), 0.55, 1.5)
		var hard := landing - 1.6 - soak * 1.3
		if hard > 0.0:
			# Hard landing: an unsteady cart is thrown off line.
			hurt(hard * 2.5, Vector3(0, -1, 0.3))
			var throw := hard * maxf(0.0, 1.35 - stability)
			speed = maxf(0.0, speed - throw * 1.1)
			slip += throw * 0.9 * (1.0 if lane >= 0.0 else -1.0)
		height = floor_y
		rise = climb
	else:
		load = 0.42
	var slope := atan2(Course.height(distance + 0.55, lane) - Course.height(distance - 0.55, lane), 1.1)
	pitch = lerpf(pitch, slope + dive * 0.075 / stability, minf(1.0, dt * 13.0))
	roll = lerpf(roll, clampf(speed * yaw * 0.017 / stability, -0.32, 0.32), minf(1.0, dt * 8.0))

## An impact. from points at where it came from, in vehicle space. The parts
## nearest take it, loosen, and in the end come off.
func hurt(points: float, from: Vector3 = Vector3.ZERO) -> void:
	damage = minf(toughness, damage + points)
	jolt = maxf(jolt, points)
	if points < 1.0 or not lost.is_empty() or stats.bits.is_empty():
		return
	var worst := ""
	var best := -INF
	for bit in stats.bits:
		var facing: float = from.normalized().dot((bit.position - stats.balance * Vector3(1, 0, 1)).normalized()) if from != Vector3.ZERO else 0.0
		var share := points * (0.25 + 0.75 * maxf(0.0, facing))
		_holds[bit.key] -= share * WORK
		if _holds[bit.key] <= 0.0 and facing > best:
			best = facing
			worst = bit.key
	if worst != "":
		_shed(worst)

func looseness(key: String) -> float:
	for bit in stats.bits:
		if bit.key == key:
			return clampf(1.0 - _holds.get(key, bit.hold) / bit.hold, 0.0, 1.0)
	return 0.0

## Drops a part, unless the vehicle could not go on without it: that one
## hangs on by a thread.
func _shed(key: String) -> void:
	var rest := Assembly.detach(design, key)
	if not Assembly.is_legal(rest):
		_holds[key] = 6.0
		return
	var names := Assembly.keys(design)
	var gone := Assembly.with_children(design, key)
	var kept := names.filter(func(n): return not n in gone)
	if lost.is_empty():
		lost_from = design
		lost = gone
	var holds := {}
	var fresh := Assembly.keys(rest)
	for i in range(kept.size()):
		if _holds.has(kept[i]):
			holds[fresh[i]] = _holds[kept[i]]
	design = rest
	_holds = holds
	_read(Assembly.stats(design, rider))

## Compass yaw for the model, including the angle it slides at.
func yaw_offset() -> float:
	return -heading + clampf(slip * 0.13, -0.5, 0.5) * clampf(speed / 4.0, 0.0, 1.0)
