extends RefCounted
## The race with no pictures: five bodies, contact, nectar, gum and placings.
const Course = preload("res://src/vehicles/race_course.gd")
const Body = preload("res://src/vehicles/cart_body.gd")
const Driver = preload("res://src/vehicles/rival_driver.gd")
const Build = preload("res://src/build_design.gd")
const Traps = preload("res://src/vehicles/race_traps.gd")
const Ambush = preload("res://src/vehicles/race_ambush.gd")
const Rivals = preload("res://src/vehicles/rival_builds.gd")
const LAPS := 1              # one lap of the long course is over two minutes
const SNUG := 0.86           # ragged shapes can overlap a little before they touch
const BUMP := 0.5            # damage for each m/s of closing speed
const SHOULDER := 2.4        # cm/s that carts nose to tail squeeze past each other
const SCRAPE := 0.7         # seconds a pair must part before rubbing counts as a new blow
const REFILL := 4.0          # seconds before a nectar drop swells again
const MATCH_SPEED := 20.9    # default cart at PACE 2.3
const CHASE_FROM := 14.0
const CHASE_RAMP := 22.0
const BAND := 0.30           # pace reduction for a rival ahead
const BAND_GAP := 30.0       # cm apart at which it shifts that far
const RIVALS := ["onyx", "ember", "mint", "vale"]
const GRID := [Vector2(6.0, 2.5), Vector2(13.0, -4.0), Vector2(13.0, 4.0), Vector2(6.0, -4.0), Vector2(0.0, 0.5)]   # Pip starts in the middle

signal clash(a: int, b: int, strength: float)
signal took_gate(who: int, gate: int, gum: bool)
signal shed(who: int, keys: Array, before: Dictionary)   # parts fell off; design as it was
signal spilled(who: int)
signal fell(who: int)                                    # over the edge of the road

var bodies: Array[Body] = []
var drivers: Array[Driver] = []
var refill: Array[float] = []
var debris := preload("res://src/vehicles/debris.gd").new()
var elapsed := 0.0
var _struck: Dictionary = {}    # pair of racers -> time of their last contact
var laps := LAPS
var goal := Course.LENGTH * LAPS
var traps := Traps.new()
var ambush := Ambush.new()

## absent: rivals who will never race again.
func _init(player_design: Dictionary, with_rivals: bool = true, absent: Array = []) -> void:
	refill.resize(Course.GATES + 1)
	refill.fill(0.0)
	_enter(player_design, 0, "pip")
	drivers.append(null)
	if with_rivals:
		for id in RIVALS:
			if id in absent:
				continue
			_enter(Rivals.design(id), bodies.size(), id)
			drivers.append(Driver.new(id))

func _enter(design: Dictionary, slot: int, rider: String) -> void:
	var body := Body.new()
	body.distance = GRID[slot].x
	body.lane = GRID[slot].y
	body.setup(Build.modern(design), rider)
	bodies.append(body)

func set_laps(value: int) -> void:
	laps = value
	goal = Course.LENGTH * value

func open_gates() -> Array:
	return refill.map(func(t): return t <= 0.0)

func step(dt: float, steering: float, brake: float, throttle: float) -> void:
	elapsed += dt
	for i in range(refill.size()):
		refill[i] = maxf(0.0, refill[i] - dt)
	_draft(dt)
	var open := open_gates()
	var crossings: Array[Dictionary] = []
	var pre_contact: Array[float] = []
	for i in range(bodies.size()):
		var body := bodies[i]
		pre_contact.append(body.distance)
		var upright := body.spilled <= 0.0
		var falls := body.falls
		body.wind = Course.wind_felt(body.distance, elapsed)
		if body.finished_at >= 0.0:
			_roll_out(body, dt)
			continue
		var before := body.distance
		var into := fposmod(before, Course.LENGTH)
		while body.site < traps.caches.size() and traps.caches[body.site].x < into - 1.3:
			body.site += 1
		if body.site == traps.caches.size():
			body.site = 0
		if i == ambush.victim and ambush.taken(self):
			body.speed = 0.0
			continue
		if i == 0 and ambush.holds_pip:
			ambush.pin(body, dt, elapsed)
		elif i == 0:
			body.step(dt, steering, brake, throttle)
		else:
			var lead := body.distance - bodies[0].distance
			var effort := ambush.effort(self, i)
			body.chase = clampf((-lead - CHASE_FROM) / CHASE_RAMP, 0.0, 1.0) if effort > 0.0 else 0.0
			var assist := (1.0 - clampf(lead / BAND_GAP, -1.8, 1.0) * BAND) * effort
			assist *= clampf(bodies[0].top / MATCH_SPEED, 0.82, 1.05)
			drivers[i].think(bodies, i, elapsed, laps, open, assist, traps if ambush.at < 0 else null)
			body.step(dt, drivers[i].steering, 1.0 if effort <= 0.0 else drivers[i].brake, drivers[i].throttle if effort > 0.0 else 0.0)
		ambush.chase(self, i, dt)
		ambush.hold(self, i)
		if not body.lost.is_empty():
			debris.drop(body, body.lost)
			shed.emit(i, body.lost.duplicate(), body.lost_from)
			body.lost.clear()
		if upright and body.spilled > 0.0:
			spilled.emit(i)
		if body.falls > falls:
			fell.emit(i)
		_collect_gates(i, before, crossings)

		pre_contact[i] = body.distance
		if body.distance >= goal:
			body.finished_at = elapsed - dt + dt * (goal - before) / maxf(0.001, body.distance - before)
	# Resolve the moving carts first. Contact displacement occurs at tick end.
	crossings.sort_custom(func(a, b): return a.fraction < b.fraction or (a.fraction == b.fraction and a.who < b.who))
	_apply_gates(crossings)
	crossings.clear()
	_contacts(dt)
	for i in range(bodies.size()):
		ambush.hold(self, i)
	for i in range(bodies.size()):
		if bodies[i].finished_at < 0.0 and bodies[i].distance > pre_contact[i]:
			_collect_gates(i, pre_contact[i], crossings)
	_apply_gates(crossings)
	debris.step(dt, bodies)
	ambush.step(self)
	traps.step(dt, self)
	# Contact correction can push a cart over the line at the end of the tick.
	# Record it now, before the next step interpolates from beyond the goal.
	for body in bodies:
		if body.finished_at < 0.0 and body.distance >= goal:
			body.finished_at = elapsed

# Read all positions before anyone moves. Charge behind one cart, cash out
# on the pass. No stacking from multiple noses in the same wake.
func _draft(dt: float) -> void:
	for b in bodies:
		if b.down() or b.finished_at >= 0 or b.boost > 0 or b.airborne or b.speed < 10 or ambush.at >= 0 or (ambush.armed and goal - b.distance <= ambush.RUN_IN):
			b.draft = 0
			continue
		var tucked := false
		var alongside := false
		for lead in bodies:
			if lead == b or lead.down() or lead.finished_at >= 0 or lead.airborne or lead.speed < 10:
				continue
			var gap := Course.separation(b.distance, lead.distance)
			var side := absf(lead.lane - b.lane)
			tucked = tucked or (gap >= 3 and gap <= 15 and side <= 1.65)
			alongside = alongside or (gap >= -2 and gap < 12 and side > 1.65 and side < 5)
		if b.draft >= 0.55 and alongside and not tucked:
			b.boost = maxf(b.boost, 0.75)
			b.slingshots += 1
			b.draft = 0
		elif tucked:
			b.draft = minf(0.8, b.draft + dt)
		else:
			b.draft = maxf(0, b.draft - dt * 0.65)

func _roll_out(body: Body, dt: float) -> void:
	body.step(dt, Driver.hold(body, clampf(body.lane, -6.0, 6.0)), 0.0, 0.0)

func _collect_gates(who: int, before: float, crossings: Array[Dictionary]) -> void:
	var body := bodies[who]
	var lap := floorf(before / Course.LENGTH) * Course.LENGTH
	for gate in range(1, Course.GATES + 1):
		var at := lap + Course.gate_distance(gate)
		if before >= at or body.distance < at or absf(body.lane - Course.gate_lane(gate)) > 1.4:
			continue
		crossings.append({"who": who, "gate": gate, "fraction": (at - before) / (body.distance - before)})

func _apply_gates(crossings: Array[Dictionary]) -> void:
	for hit in crossings:
		var who: int = hit.who
		var gate: int = hit.gate
		var body := bodies[who]
		if Course.gate_is_gum(gate):
			body.gum = 0.55
			body.speed *= 0.62
			took_gate.emit(who, gate, true)
		elif refill[gate] <= 0.0:
			body.boost = 1.0
			refill[gate] = REFILL
			took_gate.emit(who, gate, false)

## Carts are blunt boxes; weight decides who moves.
func _contacts(dt: float) -> void:
	# The shuffle off the line is forgiven: nobody loses a mast at the first post.
	var bump := BUMP * smoothstep(1.0, 6.0, elapsed)
	for i in range(bodies.size()):
		for j in range(i + 1, bodies.size()):
			var a := bodies[i]
			var b := bodies[j]
			if a.finished_at >= 0.0 or b.finished_at >= 0.0 or ambush.removes(i) or ambush.removes(j):
				continue
			if a.fallen > 0.0 or b.fallen > 0.0 or a.grace > 0.0 or b.grace > 0.0:
				continue
			if absf(a.height - b.height) > 2.8 and (a.airborne or b.airborne):
				continue
			var along := Course.separation(a.distance, b.distance)
			var across := b.lane - a.lane
			var deep: float = (a.stats.length + b.stats.length) * 0.5 * SNUG - absf(along)
			var wide: float = (a.stats.width + b.stats.width) * 0.5 * SNUG - absf(across)
			if deep <= 0.0 or wide <= 0.0:
				continue
			var share := b.mass / (a.mass + b.mass)
			if (a.armor > 0) != (b.armor > 0):
				share = 0.0 if a.armor > 0 else 1.0
				var victim := b if a.armor > 0 else a
				var sign_out := 1.0 if across >= 0 else -1.0
				victim.slip = sign_out * (7.0 if a.armor > 0 else -7.0)
				victim.jolt = maxf(victim.jolt, 4.0)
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
				a.speed = maxf(0.0, a.speed - front * closing * 1.05 * share)
				b.speed = maxf(0.0, b.speed + front * closing * 1.05 * (1.0 - share))
				# Glancing nose-to-tail contact slides off to the free side.
				var side := 1.0 if across >= 0.0 else -1.0
				a.lane -= side * SHOULDER * share * dt
				b.lane += side * SHOULDER * (1.0 - share) * dt
				force = closing
			# A shove may put a cart on the kerb; only its own way carries it over.
			a.lane = clampf(a.lane, -Course.EDGE, Course.EDGE)
			b.lane = clampf(b.lane, -Course.EDGE, Course.EDGE)
			force /= Body.PACE   # damage is judged as before the pace went up
			if force > 0.8:
				# Side by side they touch sixty times a second. That is one blow.
				var pair := i * 16 + j
				var fresh: bool = elapsed - float(_struck.get(pair, -9.0)) > SCRAPE
				_struck[pair] = elapsed
				if not fresh:
					continue
				var way := Vector3(across, 0, -along * 0.6).normalized()
				_knock(a, b, way, (force - 0.5) * bump * share)
				_knock(b, a, -way, (force - 0.5) * bump * (1.0 - share))
				clash.emit(i, j, force)

## One cart takes a hit from another; way points at the other. A lance or a
## burr on the other's nose makes it worse, but only if it is pointing here.
func _knock(body: Body, by: Body, way: Vector3, points: float) -> void:
	if body.armor > 0:
		return
	var aimed := way.z > 0.0 and absf(by.lane - body.lane) < 1.0
	if aimed:
		points *= 1.0 + float(by.stats.ram) * 1.2
	if by.stats.snag > 0.0:
		body.snagged = 0.7
	body.hurt(points, way)

func _sideways(body: Body) -> float:
	return body.speed * sin(body.heading) + body.slip

func rank_of(who: int) -> int:
	if who == ambush.victim:
		return bodies.size()
	var me := bodies[who]
	var place := 1
	for i in range(bodies.size()):
		if i == who or i == ambush.victim:
			continue
		var other := bodies[i]
		if me.finished_at >= 0.0:
			if other.finished_at >= 0.0 and other.finished_at < me.finished_at:
				place += 1
		elif other.finished_at >= 0.0 or other.distance > me.distance:
			place += 1
	return place
