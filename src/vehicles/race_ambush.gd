extends RefCounted
## The first race belongs to Ember (docs/STORY.md). If Pip leads near the
## finish, a pigeon's wing gust throws him aside and it eats Onyx, the big black
## carpenter. He is dead and does not come back. Everybody else pulls up while
## Ember drives on. If Pip is not leading, no pigeon comes and she wins anyway.
const Course = preload("res://src/vehicles/race_course.gd")
const RANGE := 75.0         # cm short of the finish: room for the bird before the arch
## Seconds after the shadow appears. Pip drives on until the wings open.
const GUST_AT := 0.9
const TAKE_AT := 1.7
const FLIGHT := 0.65        # seconds Pip is in the air
const TOSS := 3.2           # cm up
const PREY := "onyx"
const WINNER := "ember"
const RUN_IN := 420.0       # cm short of the finish where rivals begin to make way for her
const TAIL := 14.0          # how close behind the leader Ember is content to sit
const PREY_TAIL := 6.0      # Onyx sits closer, to be in the picture
const LINE := 1.0           # nobody else gets closer to the finish than this before her

signal struck(victim: int)

var armed := false
var at := -1.0              # race time it happened
var victim := -1            # racer taken, or -1
var holds_pip := false
var _from := 0.0            # Pip's lane when it hit him
var _side := 1.0
var _done := false

## The bird has him; until then he drives.
func taken(sim) -> bool:
	return at >= 0.0 and sim.elapsed - at >= TAKE_AT

func removes(who: int) -> bool:
	return who == victim or (who == 0 and holds_pip)

## Ember has still to cross, so nobody else may.
func waits(sim, who: int) -> bool:
	if not armed or sim.bodies[who].rider == WINNER:
		return false
	return sim.bodies.any(func(b): return b.rider == WINNER and b.finished_at < 0.0)

## How hard a rival tries: 1 is his own pace.
func effort(sim, who: int) -> float:
	if not armed:
		return 1.0
	var body = sim.bodies[who]
	if body.rider == WINNER:
		if at >= 0.0:
			return 1.6
		# Over the second half she closes on whoever leads, to be right behind at the end.
		return 1.0 + 0.4 * clampf(_gap(sim, body) / 60.0, 0.0, 1.0)
	if at >= 0.0 and who != victim and waits(sim, who):
		return 0.0
	var ember = sim.bodies.filter(func(b): return b.rider == WINNER)
	if body.rider == PREY:
		return 1.0 + 0.3 * clampf(_gap(sim, body) / 60.0, 0.0, 1.0)
	var ahead: bool = not ember.is_empty() and body.distance > ember[0].distance
	return 0.72 if ahead and sim.goal - body.distance < RUN_IN else 1.0

## How far a cart is behind the leader, beyond a length or two.
func _gap(sim, body) -> float:
	if body.distance < sim.goal * 0.5:
		return 0.0
	return maxf(0.0, sim.bodies.map(func(b): return b.distance).max() - body.distance - (PREY_TAIL if body.rider == PREY else TAIL))

## What the carts cannot do by themselves: a push that brings Ember up to the
## leader, and Onyx too, so that the player sees what the pigeon does.
func chase(sim, who: int, dt: float) -> void:
	var body = sim.bodies[who]
	if not armed or body.down() or body.finished_at >= 0.0:
		return
	if at >= 0.0 and who == victim:
		# He overtakes the empty air where Pip was, in full view.
		var left := maxf(0.05, TAKE_AT - (sim.elapsed - at))
		var spot: float = minf(sim.bodies[0].distance + (17.0 if holds_pip else -4.0), sim.goal - 6.0)
		body.distance += clampf((spot - body.distance) / left - body.speed, -body.speed, 26.0) * dt
		body.lane = move_toward(body.lane, -_side * 3.0, 7.0 * dt)
		return
	if at >= 0.0 and body.rider == WINNER:
		body.lane = move_toward(body.lane, _side * 4.5, 7.0 * dt)    # round the bird
	if body.rider == WINNER or (body.rider == PREY and at < 0.0):
		var push := 9.0 if at >= 0.0 else (4.0 * clampf(_gap(sim, body) / 60.0, 0.0, 1.0) if body.rider == WINNER else 26.0 * clampf(_gap(sim, body) / 14.0, 0.0, 1.0))
		body.distance = minf(body.distance + push * dt, sim.goal)

## Called when a cart has moved: keeps it off the line until Ember is across.
func hold(sim, who: int) -> void:
	var body = sim.bodies[who]
	if body.distance > sim.goal - LINE and waits(sim, who):
		body.distance = sim.goal - LINE
		body.speed = 0.0

func step(sim) -> void:
	if at >= 0.0:
		if holds_pip and not waits(sim, 0):
			holds_pip = false
			sim.bodies[0].spilled = sim.bodies[0].SPILL_TIME    # up on his wheels again
		elif not holds_pip and not _done and sim.elapsed - at >= GUST_AT:
			_done = true
			holds_pip = true
			_from = sim.bodies[0].lane
			sim.bodies[0].jolt = 14.0
		return
	var pip = sim.bodies[0]
	if not armed or pip.finished_at >= 0.0 or sim.goal - pip.distance > RANGE or sim.rank_of(0) != 1 or pip.fallen > 0.0:
		return
	for i in range(1, sim.bodies.size()):
		if sim.bodies[i].rider == PREY:
			victim = i
	if victim < 0:
		return
	at = sim.elapsed
	_side = 1.0 if pip.lane >= 0.0 else -1.0
	struck.emit(victim)

## Pip's cart while the gust has it: picked up, turned over and dropped on its
## side against the kerb.
func pin(body, dt: float, elapsed: float) -> void:
	var u := clampf((elapsed - at - GUST_AT) / FLIGHT, 0.0, 1.0)
	body.distance += body.speed * (1.0 - u) * dt
	body.speed = move_toward(body.speed, 0.0, 60.0 * dt)      # stops short, clear of the feet
	body.slip = 0.0
	body.drifting = false
	body.lane = lerpf(_from, _side * Course.WALL, 1.0 - (1.0 - u) * (1.0 - u))
	body.heading = _side * 1.1 * u
	body.height = Course.height(body.distance, body.lane) + TOSS * sin(u * PI)
	body.tilt = u
	body.spilled = body.SPILL_TIME    # held there until Ember is across
	body.jolt = 14.0 if u < 0.08 or (u > 0.94 and u < 1.0) else 0.0
