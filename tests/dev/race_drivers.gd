extends SceneTree
## Races Pip with drivers of different skill and prints place, time and falls.
## A person sees late, and has two keys: left and right, all or nothing.
## godot --headless --path . --script tests/dev/race_drivers.gd -- --ant-game-test [first=1] [only=0,3] [better=1]
const Sim = preload("res://src/vehicles/race_sim.gd")
const Build = preload("res://src/build_design.gd")
const Course = preload("res://src/vehicles/race_course.gd")
const Driver = preload("res://src/vehicles/rival_driver.gd")
const DT := 1.0 / 60.0

func _initialize() -> void:
	var first := "first=1" in OS.get_cmdline_user_args()
	var only := []
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("only="):
			only = Array(arg.trim_prefix("only=").split(",")).map(func(n): return int(n))
	var rows := [["straight", 0.0, false], ["steady", -1.0, true], ["steady, never lifts", -1.0, false], ["good keys", 0.13, true], ["good keys, never lifts", 0.13, false], ["average keys", 0.22, true], ["average, never lifts", 0.22, false], ["slow keys", 0.32, true]]
	var design: Dictionary = load("res://tests/suites/course.gd")._rig("tin_lid", "button") if "better=1" in OS.get_cmdline_user_args() else Build.starter()
	for n in range(rows.size()):
		if not only.is_empty() and not n in only:
			continue
		var row: Array = rows[n]
		var sim := Sim.new(design, true, [] if first else ["onyx"])
		sim.ambush.armed = first
		var pip := sim.bodies[0]
		var driver := Driver.new("steady")
		var past: Array = []
		var tops := 0.0
		for tick in range(60 * 700):
			var turn := 0.0
			var brake := 0.0
			var throttle := 1.0
			if row[1] < 0.0:
				driver.think(sim.bodies, 0, sim.elapsed, 1, sim.open_gates(), 1.0)
				turn = driver.steering
				if row[2]:
					brake = driver.brake
					throttle = driver.throttle
			elif row[1] > 0.0:
				# Where the road goes a moment ahead, against where the cart points.
				var ahead := 4.0 + pip.speed * 0.45
				var bent := Course.curvature(pip.distance + ahead * 0.5) * ahead * 0.5
				var goal := -clampf(Course.curvature(pip.distance + pip.speed) * 40.0, -1.0, 1.0) * 3.0
				# Nectar if it is near his line, and round the gum.
				var gate := clampi(ceili(fposmod(pip.distance, Course.LENGTH) / Course.GATE_SPACING), 1, Course.GATES)
				var gap := Course.gate_distance(gate) - fposmod(pip.distance, Course.LENGTH)
				if gap > 0.0 and gap < 30.0:
					var there := Course.gate_lane(gate)
					if not Course.gate_is_gum(gate):
						goal = there
					elif absf(goal - there) < 2.4:
						goal = there + (2.6 if goal > there else -2.6)
				past.append([(goal - pip.lane) / ahead - pip.heading - bent, pip.speed > 0.95 * sqrt(9.8 * pip.CORNER * pip.traction * 0.9 / maxf(0.001, absf(Course.curvature(pip.distance + 3.0 + pip.speed * 0.6)))) ])
				var seen: Array = past[maxi(0, past.size() - 1 - int(row[1] * 60.0))]
				turn = 0.0 if absf(seen[0]) < 0.07 else signf(seen[0])
				if row[2] and seen[1]:
					throttle = 0.0
			sim.step(DT, turn, brake, throttle)
			tops = maxf(tops, pip.speed)
			if pip.finished_at >= 0.0:
				break
		print("%-24s place %d, %.0f s, %d falls, damage %.0f/%.0f, top %.1f | rivals %s falls %s" % [row[0], sim.rank_of(0), pip.finished_at, pip.falls, pip.damage, pip.toughness, tops,
			sim.bodies.slice(1).map(func(b): return "%s %.0f" % [b.rider, b.finished_at if b.finished_at > 0.0 else -b.distance]), sim.bodies.slice(1).map(func(b): return b.falls)])
	quit()
