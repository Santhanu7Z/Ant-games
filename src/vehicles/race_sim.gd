extends RefCounted
## The race with no pictures: five bodies, contact, nectar, gum and placings.
const Course = preload("res://src/vehicles/race_course.gd")
const Body = preload("res://src/vehicles/cart_body.gd")
const Driver = preload("res://src/vehicles/rival_driver.gd")
const Build = preload("res://src/build_design.gd")
const LAPS := 3
const SIZE := 0.80           # carts race at 80% of workshop scale
const CART_LENGTH := 1.85 * SIZE
const CART_WIDTH := 1.66 * SIZE
const REFILL := 4.0          # seconds before a nectar drop swells again
const BAND := 0.02           # most a rival's pace shifts with the gap to Pip
const RIVALS := [
	{"role": "onyx", "design": {"chassis": "Matchstick", "wheels": "Cap", "propulsion": "Thread"}, "colour": "#e9dcc0"},
	{"role": "ember", "design": {"chassis": "Twig", "wheels": "Washer", "propulsion": "Seed"}, "colour": "#d2452a"},
	{"role": "mint", "design": {"chassis": "Leaf", "wheels": "Button", "propulsion": "Spring"}, "colour": "#58d39b"},
	{"role": "vale", "design": {"chassis": "Leaf", "wheels": "Cap", "propulsion": "Thread"}, "colour": "#e39a2d"},
]
const GRID := [Vector2(0.0, 0.0), Vector2(4.6, -1.25), Vector2(4.6, 1.25), Vector2(2.4, 1.35), Vector2(2.4, -1.35)]

signal clash(a: int, b: int, strength: float)
signal took_gate(who: int, gate: int, gum: bool)

var bodies: Array[Body] = []
var drivers: Array[Driver] = []
var refill: Array[float] = []
var elapsed := 0.0
var goal := Course.LENGTH * LAPS

func _init(player_design: Dictionary, with_rivals: bool = true) -> void:
	refill.resize(Course.GATES + 1)
	refill.fill(0.0)
	_enter(player_design, 0)
	drivers.append(null)
	if with_rivals:
		for i in range(RIVALS.size()):
			_enter(RIVALS[i].design, i + 1)
			drivers.append(Driver.new(RIVALS[i].role))

func _enter(design: Dictionary, slot: int) -> void:
	var body := Body.new()
	body.distance = GRID[slot].x
	body.lane = GRID[slot].y
	body.setup(Build.stats(design))
	bodies.append(body)

func open_gates() -> Array:
	return refill.map(func(t): return t <= 0.0)

func step(dt: float, steering: float, brake: float, throttle: float) -> void:
	elapsed += dt
	for i in range(refill.size()):
		refill[i] = maxf(0.0, refill[i] - dt)
	var open := open_gates()
	for i in range(bodies.size()):
		var body := bodies[i]
		if body.finished_at >= 0.0:
			_roll_out(body, dt)
			continue
		var before := body.distance
		if i == 0:
			body.step(dt, steering, brake, throttle)
		else:
			var lead := body.distance - bodies[0].distance
			drivers[i].think(bodies, i, elapsed, LAPS, open, 1.0 - clampf(lead / 12.0, -1.0, 1.0) * BAND)
			body.step(dt, drivers[i].steering, drivers[i].brake, drivers[i].throttle)
		_gates(i, before)
		if body.distance >= goal:
			body.finished_at = elapsed - dt + dt * (goal - before) / maxf(0.001, body.distance - before)
	_contacts()

func _roll_out(body: Body, dt: float) -> void:
	body.step(dt, 0.0, 0.0, 0.0)

func _gates(who: int, before: float) -> void:
	var body := bodies[who]
	var lap := floorf(before / Course.LENGTH) * Course.LENGTH
	for gate in range(1, Course.GATES + 1):
		var at := lap + Course.gate_distance(gate)
		if before >= at or body.distance < at or absf(body.lane - Course.gate_lane(gate)) > 0.72:
			continue
		if Course.gate_is_gum(gate):
			body.gum = 0.55
			body.speed *= 0.62
			took_gate.emit(who, gate, true)
		elif refill[gate] <= 0.0:
			body.boost = 1.0
			refill[gate] = REFILL
			took_gate.emit(who, gate, false)

## Carts are blunt boxes; weight decides who moves.
func _contacts() -> void:
	for i in range(bodies.size()):
		for j in range(i + 1, bodies.size()):
			var a := bodies[i]
			var b := bodies[j]
			var along := b.distance - a.distance
			along -= roundf(along / Course.LENGTH) * Course.LENGTH
			var across := b.lane - a.lane
			var deep := CART_LENGTH - absf(along)
			var wide := CART_WIDTH - absf(across)
			if deep <= 0.0 or wide <= 0.0:
				continue
			var share := b.mass / (a.mass + b.mass)
			var force := 0.0
			if wide < deep * 0.9:
				var side := 1.0 if across >= 0.0 else -1.0
				a.lane -= side * wide * share
				b.lane += side * wide * (1.0 - share)
				var closing := maxf(0.0, side * (_sideways(a) - _sideways(b)))
				a.slip -= side * closing * 1.15 * share
				b.slip += side * closing * 1.15 * (1.0 - share)
				force = closing
			else:
				var front := 1.0 if along >= 0.0 else -1.0
				a.distance -= front * deep * share
				b.distance += front * deep * (1.0 - share)
				var closing := maxf(0.0, front * (a.speed - b.speed))
				a.speed = maxf(0.0, a.speed - front * closing * 1.2 * share)
				b.speed = maxf(0.0, b.speed + front * closing * 1.2 * (1.0 - share))
				# Glancing nose-to-tail contact slides off to the free side.
				var side := 1.0 if across >= 0.0 else -1.0
				a.slip -= side * minf(1.0, closing) * 0.6 * share
				b.slip += side * minf(1.0, closing) * 0.6 * (1.0 - share)
				force = closing
			a.lane = clampf(a.lane, -Course.WALL, Course.WALL)
			b.lane = clampf(b.lane, -Course.WALL, Course.WALL)
			if force > 0.5:
				a.hurt((force - 0.3) * 5.0 * share)
				b.hurt((force - 0.3) * 5.0 * (1.0 - share))
				clash.emit(i, j, force)

func _sideways(body: Body) -> float:
	return body.speed * sin(body.heading) + body.slip

func rank_of(who: int) -> int:
	var me := bodies[who]
	var place := 1
	for i in range(bodies.size()):
		if i == who:
			continue
		var other := bodies[i]
		if me.finished_at >= 0.0:
			if other.finished_at >= 0.0 and other.finished_at < me.finished_at:
				place += 1
		elif other.finished_at >= 0.0 or other.distance > me.distance:
			place += 1
	return place
