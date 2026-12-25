extends SceneTree
## Based on the supplied patch's direct simulation test. Exercises actual
## scene state transitions rather than relying on a scripted demo.
const Rules = preload("res://src/rules.gd")
const Build = preload("res://src/build_design.gd")
const Campaign = preload("res://src/progress.gd")
var failures: int = 0

func check(condition: bool, what: String) -> void:
	if not condition:
		failures += 1
		printerr("FAIL: "+what)
	else:
		print("PASS: "+what)

func _initialize() -> void:
	run.call_deferred()

func run() -> void:
	var empty = {}
	check(not Build.validate(Build.defaults(),empty),"missing materials cannot build")
	var basic = {"Twig":1,"Button":1,"Thread":1}
	check(Build.validate(Build.defaults(),basic),"basic parts make valid cart")
	var alternative = {"chassis":"Leaf","wheels":"Cap","propulsion":"Seed"}
	check(Build.stats(alternative).speed > Build.stats(Build.defaults()).speed,"component choice changes speed")
	check(Rules.finish_time(13,6) < Rules.finish_time(10,6),"faster build completes same course sooner")
	var campaign = Campaign.new()
	campaign.apply_result(1)
	check(campaign.land == 4 and campaign.region_open(4),"victory unlocks east trail")
	for n in range(12):
		campaign.apply_result(5)
	check(campaign.land == 1,"loss cannot destroy home territory")
	var world = load("res://world.tscn").instantiate()
	root.add_child(world)
	await process_frame
	check(world.state == "explore","intro skip opens third-person world")
	check(not world.start_build(),"must collect materials first")
	world.start_mission()
	check(world.trolley.follow_enabled and world.pip.cart_attached,"Juniper gives physical collection cart")
	for item in world.pickups.duplicate():
		if item.get_meta("part") == "Seed":
			check(not world.collect(item),"locked territory material unavailable")
		else:
			check(world.collect(item),"collect "+str(item.get_meta("part")))
	check(world.start_build(),"haul complete; open workshop")
	var prior = world.design.wheels
	world.cycle_slot(1)
	check(world.design.wheels != prior,"swap wheels with collected materials")
	check(world.commit_build(),"assembled cart")
	check(world.start_race(),"race entered")
	check(world.race.drivers.size() == 5,"four distinct rival racers")
	world.race.set_physics_process(false)
	# Compare a clean run with a low-speed run using deterministic simulation.
	for i in range(5400):
		if world.state != "race":
			break
		var lane = world.race.lateral
		world.race.step(1.0/60.0,0.0 if absf(lane)<0.03 else -signf(lane),false,true)
	check(world.state == "explore","race completes and returns to Pip")
	check(world.campaign.races == 1,"result awarded exactly once")
	check(world.campaign.land == 4 and world.campaign.wins == 1,"clean configured cart wins a plot")
	world.start_race()
	world.race.set_physics_process(false)
	for i in range(9000):
		if world.state != "race":
			break
		world.race.step(1.0/60.0,0.0,true,true)
	check(world.state == "explore","braked race completes")
	check(world.campaign.races == 2,"two results recorded")
	check(world.campaign.land == 3 and world.campaign.wins == 1,"braked race loses one plot")
	check(world.campaign.land >= 1 and world.campaign.land <= 9,"territory remains bounded")
	print("ANT GAMES TESTS: %d failure(s)" % failures)
	quit(1 if failures else 0)
