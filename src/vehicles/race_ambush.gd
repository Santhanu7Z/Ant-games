extends RefCounted
## The first race belongs to Ember (docs/STORY.md). If Pip leads near the
## finish, a pigeon's wing gust throws him aside and it eats Onyx, the big black
## carpenter. He is dead and does not come back. Everybody else pulls up while
## Ember drives on. If Pip is not leading, no pigeon comes and she wins anyway.
##
## This decides when it happens and how the race stands afterwards. In between, whoever
## runs the race shows it (pigeon_scene.gd), takes no steps, and then calls settle().
const Course = preload("res://src/vehicles/race_course.gd")
const RANGE := 135.0        # cm short of the finish: room for all of it before the arch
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
var over := false           # shown and settled

func removes(who: int) -> bool:
	return who == victim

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
	if at >= 0.0:
		return 0.0      # nobody has the heart to drive on, until Pip has come in
	if body.rider == WINNER:
		# Over the second half she closes on whoever leads, to be right behind at the end.
		return 1.0 + 0.4 * clampf(_gap(sim, body) / 60.0, 0.0, 1.0)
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
	if at < 0.0 and body.rider in [WINNER, PREY]:
		var push := (4.0 * clampf(_gap(sim, body) / 60.0, 0.0, 1.0) if body.rider == WINNER else 26.0 * clampf(_gap(sim, body) / 14.0, 0.0, 1.0))
		body.distance = minf(body.distance + push * dt, sim.goal)

## Called when a cart has moved: keeps it off the line until Ember is across.
func hold(sim, who: int) -> void:
	var body = sim.bodies[who]
	if body.distance > sim.goal - LINE and waits(sim, who):
		body.distance = sim.goal - LINE
		body.speed = 0.0

func step(sim) -> void:
	if at >= 0.0:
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
	struck.emit(victim)

## How the scene leaves them: Ember home, Onyx gone, Pip by the kerb with the line in
## sight, and the others standing where they stopped.
func settle(sim) -> void:
	if at < 0.0 or over:
		return
	over = true
	const SPOTS := {"mint": Vector2(-71.0, 4.6), "vale": Vector2(-75.8, -1.0), "onyx": Vector2(-59.9, -1.2), "pip": Vector2(-52.0, 7.6)}
	for body in sim.bodies:
		body.speed = 0.0
		body.slip = 0.0
		body.heading = 0.0
		body.tilt = 0.0
		body.spin_up = 0.0
		body.boost = 0.0
		body.drifting = false
		body.airborne = false
		if body.rider == WINNER:
			body.finished_at = sim.elapsed
			body.distance = sim.goal + 40.0
			body.lane = -2.0
		elif SPOTS.has(body.rider):
			body.distance = sim.goal + SPOTS[body.rider].x
			body.lane = SPOTS[body.rider].y
		body.height = Course.height(body.distance, body.lane)
	sim.bodies[0].spilled = sim.bodies[0].SPILL_TIME    # up on his wheels again
