extends SceneTree
## Adapted from d2eae29. Unwrapped 30 cm gap, full field, no scripted ambush.
const Sim = preload("res://src/vehicles/race_sim.gd")
const Build = preload("res://src/build_design.gd")
const Driver = preload("res://src/vehicles/rival_driver.gd")
const Games = preload("res://src/mission/games.gd")
const DT := 1.0 / 60.0

func _initialize() -> void:
	var level := 1
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("level="):
			level = int(arg.get_slice("=", 1))
	var design := Build.defaults()
	if "windup" in OS.get_cmdline_user_args():
		design = preload("res://tests/suites/course.gd")._rig("leaf_hull", "button")
	var sim := Sim.new(design)
	for i in range(1, sim.drivers.size()):
		var driver = sim.drivers[i]
		driver.style = driver.style.duplicate()
		driver.style.pace *= Games.FACTORS[level]
		driver.style.nerve *= Games.FACTORS[level]
	var me := Driver.new("steady")
	var pip := sim.bodies[0]
	var near := 0.0
	var alone := 0.0
	var longest := 0.0
	var leader := -1
	var changes := 0
	var passes := 0
	var rank := sim.rank_of(0)
	while pip.finished_at < 0 and sim.elapsed < 400:
		me.think(sim.bodies, 0, sim.elapsed, 1, sim.open_gates(), 1.0)
		sim.step(DT, me.steering, me.brake, me.throttle)
		var first := 0
		var gap := INF
		for i in range(1, sim.bodies.size()):
			var other := sim.bodies[i]
			if other.distance > sim.bodies[first].distance:
				first = i
			if other.finished_at < 0:
				gap = minf(gap, absf(other.distance - pip.distance))
		if gap < 30.0:
			near += DT
			alone = 0.0
		else:
			alone += DT
			longest = maxf(longest, alone)
		if leader >= 0 and leader != first:
			changes += 1
		leader = first
		if rank != sim.rank_of(0):
			passes += 1
			rank = sim.rank_of(0)
	for b in sim.bodies:
		print(b.rider, " distance ", roundi(b.distance), " falls ", b.falls, " top ", snappedf(b.top, 0.1))
	var percent := near * 100 / sim.elapsed
	print("%s %.1fs near %.1f%% longest alone %.1fs lead changes %d rank changes %d place %d top %.1f" % [Games.LEVELS[level], pip.finished_at, percent, longest, changes, passes, rank, pip.top])
	quit(0 if pip.finished_at > 0 else 1)
