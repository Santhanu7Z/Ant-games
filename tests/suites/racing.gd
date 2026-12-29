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
	_damage(t)
	_ram(t)
	_hump(t)
	_kerb(t)
	_debris(t)
	var guided := _race(true)
	var straight := _race(false)
	t.check(guided.time > 0.0 and guided.place == 1, "starter can win on a good line %s" % [guided])
	t.check(straight.place == 5 and (straight.time < 0.0 or straight.time > guided.time * 1.5), "holding throttle alone never wins %s" % [straight])
	_no_autosteer(t)
	_fall(t)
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
	return {"time": sim.bodies[0].finished_at, "place": sim.rank_of(0), "state": [pip.distance, pip.speed, pip.roll, pip.damage, pip.lane]}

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
	t.check(pip.spin != 0 and pip.slip != 0, "debris deflects the wheels")
	var after := pip.speed
	sim.debris.step(DT, sim.bodies)
	t.check(pip.speed == after, "airborne debris cannot hit twice in a row")

	# A trailing cart can strike the same piece while it is still tumbling.
	for tick in range(24):
		sim.debris.step(DT, [])
	var trailing := Sim.new(Build.starter(), false).bodies[0]
	trailing.distance = bit.along - 0.3
	trailing.lane = bit.lane
	trailing.height = Course.height(bit.along, bit.lane)
	trailing.speed = 15
	var moving: float = bit.speed
	sim.debris.step(DT, [trailing])
	t.check(moving > 0 and bit.speed > moving and trailing.speed < 15, "moving debris rebounds off trailing cart")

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

func _damage(t) -> void:
	for side in [-1.0, 1.0]:
		var body := Sim.new(Build.modern(Build.defaults()), false).bodies[0]
		var key := "button" if side < 0.0 else "button#2"
		body.hurt(200.0, Vector3(side, 0, -1))
		t.check(body.looseness(key) == 1.0 and body.lost.is_empty(), "wheel shudders before release")
		for tick in range(14):
			body.step(DT, 0, 0, 0)
		t.check(key in body.lost, "struck wheel comes off")
		body.spin = 0
		body.heading = 0
		body.slip = 0
		body.speed = 10
		for tick in range(12):
			body.step(DT, 0, 0, 0)
		t.check(body.heading * side > 0.005 and body.roll * side > 0.03, "pull and sag toward missing wheel")

func _ram(t) -> void:
	var sim := Sim.new(Build.starter())
	sim.elapsed = 8
	var heavy := sim.bodies[0]
	var light := sim.bodies[1]
	heavy.mass = 3
	light.mass = 1
	heavy.distance = 100
	light.distance = 100 + (heavy.stats.length + light.stats.length) * 0.5 * Sim.SNUG - 0.1
	heavy.lane = 0
	light.lane = 0.45
	heavy.speed = 16
	light.speed = 4
	sim._contacts(DT)
	t.check(light.speed > 12 and is_equal_approx(light.speed - 4, (16 - heavy.speed) * 3), "ram transfers momentum by mass")
	t.check(light.spin != 0 and light.slip > 0 and heavy.slip < 0, "offset impact kicks carts apart and spins")

func _hump(t) -> void:
	var body := Sim.new(Build.starter(), false).bodies[0]
	body.distance = Course.BRIDGE
	body.height = Course.height(body.distance, body.lane)
	body.speed = 32
	var flew := false
	var peak := 0.0
	for tick in range(120):
		body.distance += body.speed * DT
		body._suspend(DT, 0)
		flew = flew or body.airborne
		if flew and not body.airborne:
			peak = maxf(peak, body.compression)
	t.check(flew and peak > 0.005 and body.compression < peak, "bridge hump launches, compresses and rebounds")

## Nothing but the driver turns the cart: on any bend, wheels held straight leave the road.
func _no_autosteer(t) -> void:
	var stayed := []
	for start in [330.0, 800.0, 1150.0, 1480.0, 1900.0, 2500.0, 3000.0]:
		var body := Sim.new(Build.starter(), false).bodies[0]
		body.distance = start
		body.speed = 16.0
		for tick in range(60 * 14):
			body.step(DT, 0.0, 0.0, 1.0)
			if body.falls > 0:
				break
		if body.falls == 0:
			stayed.append(start)
	t.check(stayed.is_empty(), "wheels held straight run off every bend %s" % [stayed])

func _fall(t) -> void:
	var body := Sim.new(Build.starter(), false).bodies[0]
	body.distance = 100.0
	body.lane = Course.EDGE - 0.1
	body.speed = 18.0
	body.heading = 0.5
	var out := 0.0
	var turned := 0.0
	for tick in range(60 * 3):
		body.step(DT, 0.0, 0.0, 0.0)
		out = maxf(out, body.lane)
		turned = maxf(turned, body.tilt)
	t.check(body.falls == 1 and out > Course.EDGE + 1.0 and turned >= 1.0, "over the edge it rolls down the bank (%.1f)" % out)
	t.check(body.fallen <= 0.0 and absf(body.lane) < 4.0 and body.tilt == 0.0, "then stands on the road again")

func _kerb(t) -> void:
	var body := Sim.new(Build.starter(), false).bodies[0]
	body.distance = 100
	body.lane = Course.WALL + 0.2
	body.speed = 18
	var clear := Sim.new(Build.starter(), false).bodies[0]
	clear.distance = 100
	clear.speed = 18
	for tick in range(30):
		body.step(DT, 0, 0, 1)
		clear.step(DT, 0, 0, 1)
	t.check(body.speed < clear.speed - 2.0 and body.jolt > 0 and body.lane > Course.WALL and absf(body.heading) < 0.001, "kerb shakes and scrubs speed but does not steer")
