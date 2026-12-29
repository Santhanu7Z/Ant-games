extends SceneTree
## Drives whole races with no pictures: every build, three kinds of driver.
## godot --headless --path . --script tests/dev/course_run.gd [-- race=1|2 only=starter]
## Prints lap time, place, gaps to the rivals, and any place a cart sticks.
## Several starts each, because one race is chaotic.
const Sim = preload("res://src/vehicles/race_sim.gd")
const Course = preload("res://src/vehicles/race_course.gd")
const Driver = preload("res://src/vehicles/rival_driver.gd")
const Build = preload("res://src/build_design.gd")
const Assembly = preload("res://src/vehicles/assembly.gd")
const Rivals = preload("res://src/vehicles/rival_builds.gd")
const DT := 1.0 / 60.0
const STARTS := 4
const LIMIT := 420.0
var stuck: Dictionary = {}

func _rig(base: String, wheel: String, drive: String) -> Dictionary:
	var out := Assembly.empty(base, "thread")
	for mount in ["axle_fl", "axle_fr", "axle_rl", "axle_rr"]:
		out = Assembly.attach(out, wheel, mount)
	return Assembly.attach(out, drive, "deck_rear")

func _initialize() -> void:
	var race := 2
	var only := ""
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("race="):
			race = int(arg.get_slice("=", 1))
		if arg.begins_with("only="):
			only = arg.get_slice("=", 1)
	var builds := {"starter": Build.starter(), "old default": Build.defaults(), "lid+treads": _rig("tin_lid", "tube_cap", "windup_motor"),
		"lid+buttons": _rig("tin_lid", "button", "windup_motor"), "leaf+buttons": _rig("leaf_hull", "button", "band_drive")}
	for id in ["onyx", "ember", "mint", "vale"]:
		builds["as " + id] = Rivals.design(id)
	for name in builds:
		if only != "" and name != only:
			continue
		for mode in ["good", "human", "careless"]:
			_report(name, builds[name], mode, race)
	print("STUCK PLACES (rider @ cm: times) ", stuck)
	quit()

func _report(name: String, design: Dictionary, mode: String, race: int) -> void:
	var places := []
	var times := []
	var gaps := {}
	var spills := 0
	for n in range(STARTS):
		var sim := Sim.new(design, true, [] if race == 1 else ["onyx"])
		sim.bodies[0].lane += (n - 1.5) * 0.3
		var tally := [0]
		sim.spilled.connect(func(who): tally[0] += int(who == 0))
		_drive(sim, mode)
		spills += tally[0]
		places.append(sim.rank_of(0))
		times.append(snappedf(sim.bodies[0].finished_at, 0.1))
		for i in range(1, sim.bodies.size()):
			var body = sim.bodies[i]
			var gap: float = body.finished_at - sim.bodies[0].finished_at if body.finished_at >= 0.0 else INF
			gaps[body.rider] = gaps.get(body.rider, []) + [snappedf(gap, 0.1)]
	print("%-13s %-9s place %s time %s spills %d  gaps %s" % [name, mode, places, times, spills, gaps])

func _drive(sim, mode: String) -> void:
	var driver := Driver.new("steady")
	var pip = sim.bodies[0]
	var held := 0.0
	var brake := 0.0
	var next := 0.0
	var slow := {}
	while sim.elapsed < LIMIT:
		var turn := 0.0
		var gas := 1.0
		driver.think(sim.bodies, 0, sim.elapsed, sim.laps, sim.open_gates(), 1.0)
		if mode == "good":
			turn = driver.steering
			brake = driver.brake
			gas = float(driver.throttle > 0.3)
		elif mode == "human":
			# Keys are all or nothing, and hands answer five times a second.
			if sim.elapsed >= next:
				next = sim.elapsed + 0.2
				held = signf(driver.steering) if absf(driver.steering) > 0.3 else 0.0
				brake = driver.brake
			turn = held
			gas = 1.0 - brake
		sim.step(DT, turn, brake, gas)
		var racing := false
		for i in range(sim.bodies.size()):
			var body = sim.bodies[i]
			if body.finished_at >= 0.0:
				continue
			racing = true
			slow[i] = slow.get(i, 0.0) + DT if body.speed < 1.5 and body.spilled <= 0.0 and sim.elapsed > 3.0 else 0.0
			if slow[i] > 1.5 and slow[i] < 1.5 + DT * 1.5:
				var key := "%s @ %d" % [body.rider, int(fposmod(body.distance, Course.LENGTH) / 20.0) * 20]
				stuck[key] = stuck.get(key, 0) + 1
		if not racing:
			break
