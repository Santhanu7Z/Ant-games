extends RefCounted
## The first race belongs to Ember (docs/STORY.md). If Pip leads near the
## finish, a pigeon's wing gust throws him aside and it eats Onyx, the big black
## carpenter. He is dead and does not come back. Everybody else pulls up while
## Ember drives on. If Pip is not leading, no pigeon comes and she wins anyway.
const Course = preload("res://src/vehicles/race_course.gd")
const RANGE := 45.0         # cm short of the finish
const GUST := 18.0          # cm/s sideways
const PREY := "onyx"
const WINNER := "ember"
const RUN_IN := 420.0       # cm short of the finish where rivals begin to make way for her
const TAIL := 14.0          # how close behind the leader Ember is content to sit
const LINE := 1.0           # nobody else gets closer to the finish than this before her

signal struck(victim: int)

var armed := false
var at := -1.0              # race time it happened
var victim := -1            # racer taken, or -1
var holds_pip := false
var _side := 1.0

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
	if at >= 0.0 and waits(sim, who):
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
	return maxf(0.0, sim.bodies.map(func(b): return b.distance).max() - body.distance - TAIL)

## What the carts cannot do by themselves: a push that brings Ember up to the
## leader, and Onyx too, so that the player sees what the pigeon does.
func chase(sim, who: int, dt: float) -> void:
	var body = sim.bodies[who]
	if not armed or body.spilled > 0.0 or body.finished_at >= 0.0:
		return
	if body.rider == WINNER or (body.rider == PREY and at < 0.0):
		var push := 9.0 if at >= 0.0 else (4.0 if body.rider == WINNER else 24.0) * clampf(_gap(sim, body) / 60.0, 0.0, 1.0)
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
		return
	var pip = sim.bodies[0]
	if not armed or pip.finished_at >= 0.0 or sim.goal - pip.distance > RANGE or sim.rank_of(0) != 1:
		return
	for i in range(1, sim.bodies.size()):
		if sim.bodies[i].rider == PREY:
			victim = i
	if victim < 0:
		return
	at = sim.elapsed
	holds_pip = true
	_side = 1.0 if pip.lane >= 0.0 else -1.0
	struck.emit(victim)

## Pip's cart while the gust has it: shoved to the kerb and stopped.
func pin(body, dt: float) -> void:
	body.speed = 0.0
	body.slip = 0.0
	body.lane = move_toward(body.lane, _side * Course.WALL, GUST * dt)
	body.heading = move_toward(body.heading, _side * 0.85, dt * 3.0)
	body.height = Course.height(body.distance, body.lane)
	body.tilt = move_toward(body.tilt, 0.45, dt * 2.0)
