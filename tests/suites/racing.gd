extends RefCounted
## Exercise the real race without models, input devices or wall-clock time.
const Sim = preload("res://src/vehicles/race_sim.gd")
const Build = preload("res://src/build_design.gd")
const Course = preload("res://src/vehicles/race_course.gd")
const Driver = preload("res://src/vehicles/rival_driver.gd")
const DT := 1.0 / 60.0

func run(t, _tree) -> void:
	_gate_crossings(t)
	_traffic(t)
	_debris(t)
	var guided := _race(true)
	var straight := _race(false)
	t.check(guided.time > 0.0 and guided.place == 1, "starter can win on a good line %s" % [guided])
	t.check(straight.time > guided.time and straight.place > 1, "holding throttle alone loses %s" % [straight])
	t.check(_race(true) == guided, "fixed inputs reproduce finish time and place")

func _race(guided: bool) -> Dictionary:
	var sim := Sim.new(Build.starter())
	var pip := sim.bodies[0]
	var driver := Driver.new("steady")
	for tick in range(60 * 400):
		var turn := 0.0
		if guided:
			driver.think(sim.bodies, 0, sim.elapsed, sim.laps, sim.open_gates(), 1.0)
			turn = driver.steering
		sim.step(DT, turn, 0.0, 1.0)
		if sim.bodies[0].finished_at >= 0.0:
			break
	return {"time": sim.bodies[0].finished_at, "place": sim.rank_of(0)}

func _traffic(t) -> void:
	t.check(is_equal_approx(Course.separation(Course.LENGTH - 0.5, 0.25), 0.75), "lapped traffic just ahead")
	t.check(is_equal_approx(Course.separation(0.25, Course.LENGTH - 0.5), -0.75), "lapping traffic just behind")
	var sim := Sim.new(Build.starter())
	var pip := sim.bodies[0]
	var rival := sim.bodies[1]
	# The other three carts are far from the line.
	pip.distance = sim.goal - 0.01
	pip.sail_up = false     # only the contact may move him
	pip.sail_set = 0.0
	rival.distance = pip.distance - (pip.stats.length + rival.stats.length) * 0.5 * Sim.SNUG + 0.4
	rival.lane = pip.lane
	sim.step(DT, 0.0, 0.0, 0.0)
	t.check(pip.finished_at == sim.elapsed, "a push across the line counts on the contact tick")
	var finish := pip.finished_at
	rival.distance = pip.distance - 0.2
	rival.lane = pip.lane
	var before := rival.distance
	sim.step(DT, 0.0, 0.0, 0.0)
	t.check(pip.finished_at == finish and rival.distance >= before, "finished cart cannot hold up the next finisher")

func _debris(t) -> void:
	var sim := Sim.new(Build.starter(), false)
	var pip := sim.bodies[0]
	sim.debris.drop(pip, ["pencil"])
	for tick in range(240):
		sim.debris.step(DT, sim.bodies)
	var bit: Dictionary = sim.debris.pieces[0]
	pip.distance = bit.along + Course.LENGTH
	pip.lane = bit.lane
	pip.speed = 5.0
	sim.debris.step(DT, sim.bodies)
	t.check(pip.speed < 5.0 and bit.rise > 0.0, "a loose part on the next lap slows a cart without rendering")
	var after := pip.speed
	sim.debris.step(DT, sim.bodies)
	t.check(pip.speed == after, "airborne debris cannot hit twice in a row")

func _gate_crossings(t) -> void:
	var sim := Sim.new(Build.starter())
	var pip := sim.bodies[0]
	var rival := sim.bodies[1]
	var gate := Course.gate_distance(2)
	for body in [pip, rival]:
		body.speed = 8.0
		body.lane = Course.gate_lane(2)
	pip.distance = gate - 0.08
	rival.distance = gate - 0.02
	sim.step(DT, 0.0, 0.0, 0.0)
	t.check(rival.boost > 0.0 and pip.boost == 0.0, "earliest crossing wins nectar even when Pip updates first")

	sim = Sim.new(Build.starter())
	pip = sim.bodies[0]
	rival = sim.bodies[1]
	pip.distance = Course.gate_distance(3) - 0.01
	pip.lane = Course.gate_lane(3)
	rival.distance = pip.distance - (pip.stats.length + rival.stats.length) * 0.5 * Sim.SNUG + 0.4
	rival.lane = pip.lane
	sim.step(DT, 0.0, 0.0, 0.0)
	t.check(pip.distance >= Course.gate_distance(3) and pip.gum > 0.0, "a collision cannot push a cart past gum without touching it")
