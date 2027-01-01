extends RefCounted
## One vehicle's physics, in course coordinates. Player and rivals use this
## same body, and nothing in it is random, so a race can be replayed exactly.
##
## Everything it knows about the vehicle comes from Assembly.stats(): engines
## and sails push, wheels roll and hold, weight sits where the parts are.
## Heading is measured from the course direction, but nothing turns the cart
## except its driver: hold the wheels straight and it leaves the road at the
## first bend, over the kerb and down the bank. Ask for more grip than the wheels have and it slides; ask for
## more than its width will bear and it lifts a wheel, then goes over.
const Course = preload("res://src/vehicles/race_course.gd")
const Assembly = preload("res://src/vehicles/assembly.gd")
const Balance = preload("res://src/vehicles/assembly_stats.gd")
const GRAVITY := 9.8
## Race feel. Engines, wheels and air are worked out at speed / PACE, so every
## build keeps its character and all of them move this much faster.
const PACE := 2.3
const CORNER := 1.25          # sideways hold beyond gravity: karts, not carts
## Drifting: brake while on the throttle and steering hard, at speed.
const DRIFT_FROM := 0.45     # share of top speed
const DRIFT_STEER := 0.45
const TURBO_AFTER := 0.45     # seconds of drift that earn a push on release
const SUPER_AFTER := 1.3
const CHASE := 4.5
const BRAKE := 9.0
const KERB_DRAG := 14.0      # cm/s lost each second on the pebbles
const BRAKED_PACE := 0.40    # brake and throttle together: a crawl
const HIKE := 0.22           # g of cornering the driver saves by leaning out
const SPILL_TIME := 0.9      # seconds to set it back on its wheels
const WORK := 0.8            # how much faster knots work loose than wood breaks
const NECTAR := 6.0          # extra push from a drop
const SLIDE := 12.0           # fastest it can go sideways
const KEEN := 0.95           # how sharply the wheels turn it
const FALL_TIME := 2.6       # seconds from leaving the road to standing on it again
const FALL_SET := 0.9        # ... the last of them spent being set back
const GRACE := 1.5           # seconds after that when nobody may ram it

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
const Items = preload("res://src/vehicles/race_traps.gd")
var item := Items.GUM
var site := 0
var refills := {}
var ready_at := 0.0
var armor := 0.0
var haze := 0.0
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
var fallen := 0.0            # seconds left of being off the road
var falls := 0
var grace := 0.0
var finished_at := -1.0
var side_off := 1.0              # the side it fell off
var drifting := false
var chase := 0.0
var drift_charge := 0.0
const ROLL_TIME := 0.54
var trick := 0.0
var trick_side := 1.0
var tricks := 0
var _braking := false
var wall_charge := 0.0
var wall_exits := 0
var cut_charge := 0.0
var cuts := 0
var draft := 0.0
var slingshots := 0
var launches := 0
var clean_landings := 0
var fouled := 0
var _jump_lane := INF
var _in_patch := 0
var _clear_at := 0.0
var turbos := 0              # how many drift pushes have been earned
var _loose := 0.0
var compression := 0.0
var _bounce := 0.0
var spin := 0.0
var _sag := Vector2.ZERO # lateral and longitudinal support lost
var _scrape := 0.0
var _pending := ""
var _shake := 0.0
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
	top = PACE * (stats.speed if not stats.drives.is_empty() else stats.wind_speed)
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

## Ground resistance on a surface, before the cart's weight is applied: soft
## going, shaking, and on hard ground the easy roll (and hum of deep treads).
func ground_drag(on: int, u: float) -> float:
	var soft: float = Course.DRAG[on] * (0.35 + stats.sink * 2.2) * (1.25 - 0.95 * stats.bite)
	var shake: float = Course.ROUGH[on] * (1.1 - stats.spring) * (1.4 - 0.5 * minf(stats.stability, 1.6))
	var hard: float = Course.HARD[on]
	return stats.roll * (1.0 - 0.6 * hard) + (soft + shake) * clampf(u / 6.0, 0.0, 1.2) + hard * stats.bite * stats.bite * 0.9

func air_drag(on: int) -> float:
	return stats.drag * (1.0 - 0.3 * Course.HARD[on])

## Full-throttle speed this cart settles at on level ground of one surface,
## in still air (a cart with only a sail gets a fair wind).
func cruise(on: int) -> float:
	var wind_now := Vector2.ZERO if not stats.drives.is_empty() else Vector2(Balance.FAIR_WIND, 0.0)
	var low := 0.0
	var high := 24.0
	var room := GRAVITY * traction * surface_grip(on) * mass * 0.80
	for i in range(24):
		var u := (low + high) * 0.5
		var push := maxf(0.0, Balance.LEGS * (1.0 - u / Balance.LEGS_CUT))
		for drive in stats.drives:
			push += drive.force * maxf(0.0, 1.0 - pow(u / drive.cut, 3.0))
		push = minf(push, room)
		for sail in stats.sails:
			push += Balance.sail_force(sail, u, wind_now, true).x
		if push - ground_drag(on, u) * mass - air_drag(on) * u * u > 0.0:
			low = u
		else:
			high = u
	return low * PACE

func grip_limit() -> float:
	var g: float = GRAVITY * CORNER * traction * surface_grip(surface) * load
	g *= 1.0 - 0.45 * tilt
	if lane > 5.0 and Course.fork(fposmod(distance, Course.LENGTH)) > 0.1:
		g *= 1.65
	return maxf(0.4, g * (1.0 - 0.30 * _loose))

func sliding() -> bool:
	return absf(slip) > 1.15 and spilled <= 0.0

## Sideways g it can take towards the outside of the bend.
func tip_limit() -> float:
	return stats.tip_out + HIKE

func step(dt: float, steering: float, brake: float, throttle: float) -> void:
	armor = maxf(0, armor - dt)
	haze = maxf(0, haze - dt)
	jolt = 0.0
	if _pending != "":
		_shake -= dt
		if _shake <= 0.0:
			_shed(_pending)
			_pending = ""
	heading += spin * dt
	spin *= exp(-6.0 * dt)
	surface = Course.surface(distance, lane)
	boost = maxf(0.0, boost - dt)
	gum = maxf(0.0, gum - dt)
	snagged = maxf(0.0, snagged - dt)
	grace = maxf(0.0, grace - dt)
	sail_set = move_toward(sail_set, 1.0 if sail_up else 0.0, dt * 2.2)
	var tapped := brake > 0 and not _braking
	_braking = brake > 0
	fouled = 0
	if down():
		trick = 0
		_jump_lane = INF
		wall_charge = 0
		cut_charge = 0
	if fallen > 0.0:
		_tumble(dt)
		return
	if spilled > 0.0:
		drifting = false
		drift_charge = 0.0
		_get_up(dt)
		return
	if tapped and can_roll():
		trick = dt
		trick_side = -1.0 if steering > 0 else 1.0
	elif trick > 0:
		trick = minf(ROLL_TIME, trick + dt)
	if trick > 0:
		brake = 0
	_drift(dt, steering, brake, throttle)
	var u := speed / PACE
	var grip := grip_limit()
	var before := speed

	# -- Along the cart. Engines work through the wheels, sails do not.
	var ground := 0.0
	var air := 0.0
	var effort := throttle * (1.0 - wear())
	ground += maxf(0.0, Balance.LEGS * (1.0 - u / Balance.LEGS_CUT)) * effort
	for drive in stats.drives:
		var pull: float = drive.force * maxf(0.0, 1.0 - pow(u / drive.cut, 3.0)) * effort
		if drive.air:
			air += pull
		else:
			ground += pull
	if boost > 0.0:
		air += NECTAR * throttle * clampf(1.6 - speed / (top * 1.45), 0.0, 1.0)
	if chase > 0.0:
		air += CHASE * chase * throttle * clampf(1.9 - speed / (top * 1.1), 0.0, 1.0)
	var side_wind := 0.0
	sail_fill = 0.0
	var over := 0.0              # how hard the sail tries to push it over
	for sail in stats.sails:
		var push := Balance.sail_force(sail, u, wind, true) * lerpf(0.04, 1.0, sail_set)
		air += push.x
		side_wind += push.y
		over += push.y * sail.height
		sail_fill = clampf(push.length() / (5.0 * sail.area) * signf(push.x + 0.01), -1.0, 1.0)
	var room := grip / CORNER * mass * 0.80
	spin_up = clampf((ground - room) / (4.0 * mass), 0.0, 1.0) if speed < top * 0.6 else 0.0
	ground = minf(ground, room)
	var resist: float = ground_drag(surface, u) * mass + air_drag(surface) * u * u
	if not airborne:
		resist += mass * _scrape * minf(u, 6.0)
	if gum > 0.0 and speed > top * 0.5:
		resist += 14.0 * mass
	if snagged > 0.0:
		resist += 3.0
	if throttle <= 0.0:
		resist += 0.6 * mass
	if drifting:
		resist += 0.25 * mass
	elif brake > 0.0 and (throttle <= 0.0 or speed > top * BRAKED_PACE):
		resist += brake * (1.0 + float(stats.bristles)) * minf(BRAKE, grip / CORNER * 0.95) * mass
	speed += PACE * (ground + air) / mass * dt
	speed = maxf(0.0, speed - PACE * resist / mass * dt)
	if not airborne:
		var grade := Course.grade(distance)
		if grade > 0.0:
			grade *= 1.0 - float(stats.clutch) * clampf(throttle, 0.0, 1.0)
		speed = maxf(0.0, speed - GRAVITY * grade * 0.55 * dt)
	dive = lerpf(dive, clampf((speed - before) / dt / 8.0, -1.0, 1.0), minf(1.0, dt * 9.0))

	# -- Turning. Weight on the front wheels sharpens it; weight off the back
	# lets the tail go, which is how a tap of the brake starts a drift.
	var sharp: float = (6.0 + handling * 2.2) * (1.0 - 0.45 * stats.spring)
	steer = move_toward(steer, clampf(steering, -1.0, 1.0), dt * sharp)
	var front := clampf(1.0 - dive * 0.42 * stats.transfer / stability, 0.72, 1.40)
	var lively: float = 0.6 + stats.loose * 0.7
	_loose = lerpf(_loose, clampf((-dive * 1.5 + spin_up * 0.7) * absf(steer) * lively, 0.0, 1.0), minf(1.0, dt * 7.0))
	var turn: float = steer * front * _swing(grip) + (stats.pull * 0.55 + side_wind / mass * 0.02) * clampf(speed / 3.0, 0.0, 1.0)
	if not airborne:
		turn += _sag.x * clampf(speed * 0.025, 0.0, 0.4)
	var scale := maxf(0.25, 1.0 + Course.curvature(distance) * lane)
	heading += (turn * (1.0 + _loose * 0.7) + Course.curvature(distance) * speed * cos(heading) / scale) * dt
	heading = clampf(heading, -1.3, 1.3)

	# -- Sideways. Wheels resist slip up to the grip limit; the bank helps.
	var yaw := -turn
	var bank := GRAVITY * Course.bank_slope(distance)
	var wall := Course.wall_slope(distance, lane)
	if wall != 0 and not airborne:
		# A slow cart slides down. At speed it can hold the face and pump out.
		slip -= wall * maxf(0, 14.0 - speed) * dt
	var sideways := speed * yaw - bank
	slip += (sideways + side_wind / mass * 0.6) * dt
	var hold := minf(absf(slip) * (1.0 - exp(-24.0 * dt)), grip * dt)
	slip = clampf(slip - signf(slip) * hold, -SLIDE, SLIDE)
	if absf(slip) > 0.6 and not drifting:
		speed = maxf(0.0, speed - (absf(slip) - 0.6) * 1.5 * dt)
	_topple(dt, clampf(sideways, -grip, grip) / (GRAVITY * CORNER) + over * 0.45 / (mass * GRAVITY * stats.balance.y))

	var start := distance
	var grounded := not airborne
	distance += (speed * cos(heading) - slip * sin(heading)) / scale * dt
	lane += (speed * sin(heading) + slip * cos(heading)) * dt
	if absf(lane) > Course.WALL:
		# Up on the pebbles: they shake and drag, but they do not turn it back.
		speed = maxf(0.0, speed - KERB_DRAG * minf(1.0, speed / 6.0) * dt)
		jolt = maxf(jolt, 2.0)
		drift_charge = 0.0
		if absf(lane) > Course.EDGE:
			_fall()
			return
	_suspend(dt, yaw)
	_crossing(start, grounded, dt)
	_stunt(dt, wall, throttle)

func can_roll() -> bool:
	return _jump_lane != INF and airborne and trick == 0 and rise > 1.2 and speed >= 15

func _stunt(dt: float, wall: float, throttle: float) -> void:
	var d := fposmod(distance, Course.LENGTH)
	if down() or absf(lane) > Course.WALL:
		wall_charge = 0
		cut_charge = 0
		return
	if absf(wall) > 0.85 and speed >= 13 and not airborne:
		wall_charge = minf(1.2, wall_charge + dt)
		speed += maxf(0, top * 1.27 - speed) * dt * 2.8 * throttle
	elif absf(wall) < 0.45:
		if wall_charge >= 0.6 and speed >= 12:
			boost = maxf(boost, 1.45)
			wall_exits += 1
		wall_charge = 0
	elif speed < 12:
		wall_charge = 0
	var split := Course.fork(d)
	if split > 0.1 and lane >= 5.1 and lane <= 8.65:
		if not airborne:
			cut_charge += speed * dt
		if cut_charge >= 8 and not airborne:
			speed += maxf(0, top * 1.16 - speed) * dt * 3.0 * throttle
	elif split > 0.1:
		cut_charge = maxf(0, cut_charge - dt * 32.0)
	elif cut_charge > 0:
		if cut_charge > 45 and lane > 4.5:
			cuts += 1
			boost = maxf(boost, 1.2)
		cut_charge = 0

func _crossing(start: float, grounded: bool, dt: float) -> void:
	var d := fposmod(distance, Course.LENGTH)
	var k := Course.kicker(d)
	var crossed := k.z > 0 and d >= k.x and d - (distance - start) < k.x
	# The front axle can lift a fraction of a centimetre before the lip.
	if crossed and absf(lane - k.y) <= 2.3 and speed >= 7 and (grounded or height - Course.height(d, lane) < 0.4):
		# Spring off the lip before the suspension tries to follow its back face.
		rise = clampf(speed * 0.30, 2.0, 6.2)
		airborne = true
		_jump_lane = k.y
		_clear_at = distance - d + k.x + 16.0
		launches += 1
	if airborne:
		return
	var hazard := Course.patch(d, lane)
	if hazard:
		if _in_patch == 0:
			fouled = hazard
			jolt = maxf(jolt, 3.0)
			speed *= 0.68 if hazard == Course.WATER else 0.54
		speed = maxf(0.0, speed - speed * dt * (0.6 if hazard == Course.WATER else 1.0))
	_in_patch = hazard
	if _jump_lane != INF:
		if distance > _clear_at and hazard == 0 and absf(lane - _jump_lane) < 2.4 and absf(heading) < 0.35 and not down():
			if trick >= ROLL_TIME:
				tricks += 1
				boost = maxf(boost, 2.1)
			else:
				boost = maxf(boost, 1.05)
			clean_landings += 1
		trick = 0
		_jump_lane = INF

## Radians a second the front wheels can turn it at full lock.
func _swing(grip: float) -> float:
	return KEEN * (1.3 if drifting else 1.0) * (0.42 + 0.30 * handling) * clampf(grip / (8.5 * CORNER), 0.25, 1.1) * clampf(speed / 3.0, 0.0, 1.0)

## The steering that would hold it on the bend it is in.
func steer_for_bend() -> float:
	var bend := Course.curvature(distance)
	return -bend * speed / maxf(0.25, 1.0 + bend * lane) / maxf(0.1, _swing(grip_limit()))

func sabotaged(kind: int, side: float) -> void:
	var kick: float = clampf(1.0 / mass, 0.45, 1.25) / Course.GRIP[surface]
	match kind:
		Items.GUM:
			speed *= 0.55
			gum = 0.9
		Items.BURR:
			spin += side * 2.4
			if speed >= 15.0:
				hurt(4.5, Vector3(-side, 0, -0.4))
			speed *= 0.7
			spilled = 0.32
		Items.STONE:
			slip += side * 5.8 * kick
			snagged = 0.38
			speed *= 0.79
		Items.POLLEN:
			haze = 0.9
			speed *= 0.78
			slip += (wind.y + side * 2.0) * kick
		Items.SAP:
			slip += side * 5.4 * kick
			spin += side * 0.85
			speed *= 0.68
	jolt = maxf(jolt, 3.0 if kind == Items.POLLEN else 6.0)

func _fall() -> void:
	armor = 0.0
	fallen = FALL_TIME
	falls += 1
	side_off = signf(lane)
	drifting = false
	drift_charge = 0.0
	boost = 0.0
	tilt = 0.0
	rise = 2.2
	slip = clampf(absf(speed * sin(heading) + slip), 4.0, 9.0) * side_off
	speed *= 0.6
	hurt(7.0, Vector3(side_off, 0.6, 0.0))

## Over the edge, down the bank on its side, and then its driver puts it back.
func _tumble(dt: float) -> void:
	fallen = maxf(0.0, fallen - dt)
	drifting = false
	spin = 0.0
	spin_up = 0.0
	airborne = false
	if fallen > FALL_SET:
		distance += speed * cos(heading) * dt
		lane += slip * dt
		speed = maxf(0.0, speed - 11.0 * dt)
		slip = move_toward(slip, 0.0, dt * 4.5)
		rise -= GRAVITY * 1.6 * dt
		height += rise * dt
		var ground := Course.bank_height(distance, lane)
		if height <= ground:
			if rise < -2.0:
				jolt = 6.0
			height = ground
			rise = maxf(0.0, -rise * 0.3)
		tilt = move_toward(tilt, 1.0, dt * 1.6)
		roll = lerpf(roll, 0.0, dt * 5.0)
		return
	if tilt > 0.0:
		tilt = 0.0
		speed = 0.0
		slip = 0.0
		steer = 0.0
		heading = 0.0
		pitch = 0.0
		roll = 0.0
		lane = side_off * 3.0
		height = Course.height(distance, lane) + 1.6
		rise = 0.0
		grace = GRACE + FALL_SET
	rise -= GRAVITY * dt
	height = maxf(Course.height(distance, lane), height + rise * dt)

## Off the road or being picked up: not driving.
func down() -> bool:
	return spilled > 0.0 or fallen > 0.0

## More sideways g than its width can bear lifts the inside wheels. There is
## time to steer out of it before it goes over.
func _topple(dt: float, g: float) -> void:
	var limit: float = tip_limit() if g > 0.0 else stats.tip_in + HIKE
	limit /= clampf(1.0 + stats.lean * signf(g) * 0.2 + (stats.transfer - 1.0) * 0.08, 0.85, 1.15)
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

## The spark colour and the release reward must agree on frame 27 and 78.
func drift_tier() -> int:
	if not drifting:
		return 0
	var held := drift_charge + 0.000001
	return 2 if held >= SUPER_AFTER else (1 if held >= TURBO_AFTER else 0)

## Hold a drift long enough and letting go throws the cart forward.
func _drift(dt: float, steering: float, brake: float, throttle: float) -> void:
	var held := brake > 0.0 and throttle > 0.5 and absf(steering) >= DRIFT_STEER and not airborne
	if held and speed > top * DRIFT_FROM * (0.7 if drifting else 1.0):
		drifting = true
		drift_charge += dt
		return
	var tier := drift_tier()
	if tier > 0 and brake <= 0.0:
		boost = maxf(boost, 1.6 if tier == 2 else 0.9)
		turbos += 1
	drifting = false
	drift_charge = 0.0

func _suspend(dt: float, yaw: float) -> void:
	var floor_y := Course.height(distance, lane)
	rise -= GRAVITY * dt
	height += rise * dt
	airborne = height > floor_y + 0.02
	if height <= floor_y:
		var span: float = stats.wheelbase * 0.18
		var ahead := Course.height(distance + span, lane)
		var climb := (ahead - floor_y) / span * speed
		var landing := climb - rise
		var soak: float = stats.spring
		load = clampf(1.0 + (landing - GRAVITY * dt) * 0.22 / PACE * (1.0 - 0.7 * soak), 0.55, 1.5)
		var hard := landing - (1.6 + soak * 1.3) * PACE
		if hard > 0.0:
			# Hard landing: an unsteady cart is thrown off line.
			hurt(hard * 2.5 / PACE, Vector3(0, -1, 0.3))
			var throw := hard / PACE * maxf(0.0, 1.35 - stability)
			speed = maxf(0.0, speed - throw * 1.1)
			slip += throw * 0.9 * (1.0 if lane >= 0.0 else -1.0)
		height = floor_y
		# A rearward load keeps the rear axle pushing up over the crest.
		rise = climb + maxf(climb, 0.0) * clampf(stats.rear_bias * 0.6 + (stats.transfer - 1.0) * 0.12, -0.2, 0.3)
	else:
		load = 0.42
	var arm: float = stats.wheelbase * 0.5
	var slope := atan2(Course.height(distance + arm, lane) - Course.height(distance - arm, lane), arm * 2.0)
	var squat: float = stats.transfer * (1.0 + stats.rear_bias)
	var target: float = slope + dive * 0.085 * squat + _sag.y * 0.09
	if airborne:
		target = atan2(rise, maxf(speed, 3.0)) + stats.rear_bias * 0.45
	pitch = lerpf(pitch, target, minf(1.0, dt * 13.0))
	var lean: float = speed * yaw * 0.017 / stability + stats.lean * 0.14 + _sag.x * 0.14
	roll = lerpf(roll, clampf(lean, -0.38, 0.38), minf(1.0, dt * 8.0))
	# Damped spring. Preserve a landing pulse after load returns to normal.
	_bounce += ((load - 1.0) * 0.26 - compression) * 320.0 * dt
	_bounce *= exp(-12.0 * dt)
	compression += _bounce * dt

## An impact. from points at where it came from, in vehicle space. The parts
## nearest take it, loosen, and in the end come off.
func hurt(points: float, from: Vector3 = Vector3.ZERO) -> void:
	if from.z < 0.0:
		points *= 1.0 - float(stats.cushion) * -from.normalized().z
	# RaceSim already weights the blow by closing speed, mass share and ram.
	if from.y == 0.0 and from != Vector3.ZERO:
		var kick := minf(points, 8.0)
		slip -= from.x * kick * 0.32
		spin += from.x * from.z * kick * 0.55
		_bounce += kick * 0.18
	damage = minf(toughness, damage + points)
	jolt = maxf(jolt, points)
	if _pending != "" or points < 1.0 or not lost.is_empty() or stats.bits.is_empty():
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
		_pending = worst
		_shake = 0.20

func looseness(key: String) -> float:
	for bit in stats.bits:
		if bit.key == key:
			return clampf(1.0 - _holds.get(key, bit.hold) / bit.hold, 0.0, 1.0)
	return 0.0

## Drops a part, unless the vehicle could not go on without it: that one
## hangs on by a thread.
func _shed(key: String) -> void:
	var rest := Assembly.detach(design, key)
	# Nor its last motor: on foot, the rest of the lap would take ten minutes.
	if not Assembly.is_legal(rest) or (stats.drives.size() > 0 and Assembly.stats(rest, rider).drives.is_empty()):
		_holds[key] = 6.0
		return
	for bit in stats.bits:
		if bit.key == key:
			var severity := 1.0 if bit.support else 0.24
			var at: Vector3 = bit.position
			_sag += Vector2(at.x / stats.track, at.z / stats.wheelbase).limit_length() * severity * 2.0
			_scrape += severity * 0.14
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
