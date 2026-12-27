extends RefCounted
## Sabotage: wads of gum a racer leaves on the course. Rivals and Pip have the
## same number and the same effect.
const Course = preload("res://src/vehicles/race_course.gd")
const CHARGES := 2
const STUCK := 0.9          # seconds the gum drags
const KEPT := 0.55          # share of speed left on hitting it
const REACH := 1.8          # sideways
const BEHIND := 2.5         # cm behind the cart that drops it
const ARM := 0.5            # seconds before it can catch anyone

signal dropped(id: int, who: int, distance: float, lane: float)
signal sprung(id: int, who: int)

var down: Array[Dictionary] = []
var _used: Dictionary = {}
var _rested: Dictionary = {}    # rival -> elapsed time it may drop again
var _next := 0

func left(who: int) -> int:
	return CHARGES - int(_used.get(who, 0))

func drop(who: int, body) -> bool:
	if left(who) <= 0 or body.finished_at >= 0.0 or body.spilled > 0.0:
		return false
	_used[who] = int(_used.get(who, 0)) + 1
	var trap := {"id": _next, "distance": body.distance - BEHIND, "lane": body.lane, "age": 0.0}
	_next += 1
	down.append(trap)
	dropped.emit(trap.id, who, trap.distance, trap.lane)
	return true

func cross(who: int, body, before: float) -> void:
	for trap in down.duplicate():
		if trap.age < ARM or absf(body.lane - trap.lane) > REACH:
			continue
		if Course.separation(before, trap.distance) > 0.0 and Course.separation(body.distance, trap.distance) <= 0.0:
			body.gum = STUCK
			body.speed *= KEPT
			down.erase(trap)
			sprung.emit(trap.id, who)

## Age the wads and let rivals drop theirs on whoever is close behind.
func step(dt: float, sim) -> void:
	for trap in down:
		trap.age += dt
	if sim.elapsed < 6.0:
		return
	for i in range(1, sim.bodies.size()):
		if sim.ambush.removes(i) or sim.elapsed < float(_rested.get(i, 0.0)):
			continue
		var me = sim.bodies[i]
		for j in range(sim.bodies.size()):
			var other = sim.bodies[j]
			var gap: float = Course.separation(other.distance, me.distance)
			if j != i and other.finished_at < 0.0 and gap > 3.0 and gap < 14.0 and absf(other.lane - me.lane) < REACH:
				if drop(i, me):
					_rested[i] = sim.elapsed + 8.0
				break
