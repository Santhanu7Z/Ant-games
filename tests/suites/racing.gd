extends RefCounted
## Exercise the real race without models, input devices or wall-clock time.
const Sim = preload("res://src/vehicles/race_sim.gd")
const Build = preload("res://src/build_design.gd")
const Course = preload("res://src/vehicles/race_course.gd")
const Driver = preload("res://src/vehicles/rival_driver.gd")
const DT := 1.0 / 60.0

func run(t, _tree) -> void:
	_feel(t)
	_stunts(t)
	_routes(t)
	_roll(t)
	_wake(t)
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

func _stunts(t) -> void:
	for k: Vector3 in Course.KICKS:
		var b := Sim.new(Build.starter(), false).bodies[0]
		b.distance = k.x - 10
		b.speed = 18
		b.lane = k.y
		b.height = Course.height(b.distance, b.lane)
		var peak := 0.0
		var hits := 0
		for frame in 200:
			b.step(DT, Driver.hold(b, k.y), 0, 1)
			if Course.patch(b.distance, b.lane):
				peak = maxf(peak, b.height - Course.height(b.distance, b.lane))
			hits += b.fouled
			if b.clean_landings:
				break
		t.check(b.launches == 1 and peak > 1.5 and hits == 0 and b.clean_landings == 1 and b.boost > 0, "full speed clears %s and earns one landing kick (%.2f cm)" % [k, peak])
		var slow := Sim.new(Build.starter(), false).bodies[0]
		slow.distance = k.x + 6.0
		slow.lane = k.y
		slow.height = Course.height(slow.distance, k.y)
		slow.speed = 8
		slow.step(DT, 0, 0, 0)
		t.check(slow.fouled == k.z and slow.speed < 6 and Course.patch(slow.distance, -k.y) == 0, "short landing slows the cart once, bypass stays dry at %s" % k)
		slow.step(DT, 0, 0, 0)
		t.check(slow.fouled == 0 and slow.speed > 3, "no repeated entry penalty")
	var sim := Sim.new(Build.starter())
	var cut := Course.CUT
	var saved := 0.0
	for d in range(int(cut.x), int(cut.y)):
		saved -= Course.curvature(d) * cut.z
	t.check(saved > 3 and Course.surface(cut.x, cut.z) == Course.Surface.PLANK and Course.surface(cut.x, cut.z - 2) == Course.Surface.MUD, "inside bark saves %.1f cm with mud outside" % saved)
	var pip := sim.bodies[0]
	pip.speed = 18
	var lip: Vector3 = Course.KICKS[0]
	t.check(sim.drivers[2].route(pip, [], lip.x, 0) < 0 and sim.drivers[1].route(pip, [], lip.x, 0) > 0, "Ember attacks, Onyx takes the dry route")
	t.check(sim.drivers[4].route(pip, [], cut.x, 0) == cut.z, "Vale threads the inside line")

func _wake(t) -> void:
	var sim := Sim.new(Build.starter(), true, ["ember", "mint", "vale"])
	var pip := sim.bodies[0]
	var lead := sim.bodies[1]
	lead.speed = 18
	pip.speed = 18
	lead.lane = pip.lane
	for tick in 40:
		sim._draft(DT)
	t.check(pip.draft >= 0.55 and pip.boost == 0 and lead.draft == 0, "only the follower charges, no automatic pass")
	pip.lane += 3
	sim._draft(DT)
	t.check(pip.slingshots == 1 and pip.boost > 0 and pip.draft == 0, "pulling out spends the draft")
	sim.ambush.armed = true
	pip.distance = sim.goal - 74
	lead.distance = pip.distance - 7
	lead.draft = 0.8
	sim.step(DT, 0, 0, 1)
	t.check(sim.ambush.victim == 1 and lead.draft == 0 and lead.slingshots == 0, "draft cannot interrupt the first race shadow")
	var pair := Sim.new(Build.starter(), true, ["ember", "mint", "vale"])
	pip = pair.bodies[0]
	lead = pair.bodies[1]
	lead.lane = pip.lane
	lead.distance = pip.distance + 2.5
	pair.traps.use(pair, 1)
	pair.traps.down[0].age = 1.0
	pip.airborne = true
	pip.height = lead.height + 3.1
	var start := pip.distance
	pair._contacts(DT)
	pair.traps.step(DT, pair)
	t.check(pip.distance == start and pip.gum == 0, "clear the other cart and its gum in midair")
	pip.height = lead.height
	pip.airborne = false
	pair.traps.step(DT, pair)
	t.check(pip.gum > 0, "the same gum still catches wheels on the ground")

func _section(start: float, finish: float, line: float) -> Vector3:
	var b := Sim.new(Build.starter(), false).bodies[0]
	b.distance = start
	b.lane = line
	b.height = Course.height(start, line)
	b.speed = 18
	for tick in 1200:
		var turn := b.steer_for_bend() + clampf((line - b.lane) * 0.14 - b.heading * 2.5, -0.55, 0.55)
		b.step(DT, turn, 0, 1)
		if b.distance >= finish:
			return Vector3((tick + 1) * DT, b.cuts, b.wall_exits)
	return Vector3.ZERO

func _routes(t) -> void:
	for span in [Vector2(860, 1070), Vector2(2800, 3040)]:
		var main := _section(span.x, span.y, 0)
		var inside := _section(span.x, span.y, 6.8)
		t.check(inside.x > 0 and inside.y == 1 and main.y == 0 and main.x - inside.x > 2.0, "hairpin at %d saves %.2f s" % [span.x, main.x - inside.x])
	for start in [308, 1190, 1980, 2630]:
		var side := -1 if start == 1980 else 1
		var ride := _section(start, start + (260 if start == 1190 else 210), side * 6.8)
		t.check(ride.z >= 1 and absf(Course.wall_slope(start + 75, side * 6.0)) > 1.6, "ride and release the bank at %d" % start)
	var b := Sim.new(Build.starter(), false).bodies[0]
	b.distance = 390
	b.lane = 6
	b.height = Course.height(390, 6)
	b.speed = 7
	for tick in 60:
		b.step(DT, 0, 0, 0)
	t.check(b.wall_charge == 0 and b.wall_exits == 0 and b.speed < 7, "coasting cannot farm wall boosts")
	t.check(Course.patch(219, -3) == Course.WATER and Course.patch(214, 1) == 0, "a rounded dry shoulder beside the rain pool")

func _roll(t) -> void:
	for early in [true, false]:
		var b := Sim.new(Build.starter(), false).bodies[0]
		b.distance = 200
		b.lane = -3
		b.height = Course.height(200, -3)
		b.speed = 18
		var used := false
		for tick in 150:
			var tap := b.airborne and not used and (b.can_roll() if early else b.rise < -1.0)
			b.step(DT, Driver.hold(b, -3), float(tap), 1)
			used = used or tap
			if b.clean_landings == 1:
				break
		t.check(used and b.trick == 0 and b.tricks == int(early) and (b.boost > 2 if early else b.boost < 1.1), "only a rising brake tap earns a roll bonus (early %s)" % early)

func _feel(t) -> void:
	var body := Sim.new(Build.starter(), false).bodies[0]
	body.speed = body.top
	for frames in [26, 27, 77, 78]:
		body.boost = 0
		for i in frames:
			body._drift(DT, 1, 1, 1)
		body._drift(DT, 0, 0, 1)
		var expected := 1.6 if frames >= 78 else (0.9 if frames >= 27 else 0.0)
		t.check(is_equal_approx(body.boost, expected), "drift release after %d frames gives %.1fs" % [frames, expected])
	var race := preload("res://src/race.gd").new()
	race.add_child(race._lines)
	race.countdown = 3.0
	t.check(not race._launch(3.0, true), "holding through the whole count gives no rocket")
	race.countdown = 3.0
	race._launch(2.1, false)
	t.check(race._launch(0.9, true), "final beat grants a rocket")
	race.countdown = 0.5
	race._launch(0.4, true)
	t.check(not race._launch(0.1, false), "releasing before GO cancels launch")
	race._lines.feed(0.2, 1.0, false)
	t.check(race._lines.visible, "boost shows edge streaks")
	race._lines.feed(0.0, 0.0, true)
	t.check(not race._lines.visible, "streaks clear immediately on finish")
	race.free()
