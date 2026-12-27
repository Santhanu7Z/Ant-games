extends RefCounted
## The first race's twist: if Pip leads near the finish, a pigeon's wing gust
## throws him aside and it eats Onyx, the big black
## carpenter. He is dead and does not come back. He cannot win after that.
const Course = preload("res://src/vehicles/race_course.gd")
const RANGE := 14.0         # cm short of the finish
const GUST := 7.0           # cm/s sideways
const PREY := "onyx"

signal struck(victim: int)

var armed := false
var at := -1.0              # race time it happened
var victim := -1            # racer taken, or -1
var holds_pip := false
var _side := 1.0

func removes(who: int) -> bool:
	return who == victim or (who == 0 and holds_pip)

func step(sim) -> void:
	if at >= 0.0:
		# Pip gets up only once somebody else has won.
		if holds_pip and range(1, sim.bodies.size()).any(func(i): return i != victim and sim.bodies[i].finished_at >= 0.0):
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
