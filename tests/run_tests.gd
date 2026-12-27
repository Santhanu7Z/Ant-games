extends SceneTree
## Exercises actual scene state transitions rather than relying on a scripted
## demo, then runs every suite in tests/suites.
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
	check(not Build.validate(Build.defaults(),{}),"missing materials cannot build")
	check(Build.validate(Build.defaults(),{"Twig":1,"Button":1,"Thread":1}),"basic parts make valid cart")
	var alternative = {"chassis":"Leaf","wheels":"Cap","propulsion":"Seed"}
	check(Build.stats(alternative).speed > Build.stats(Build.defaults()).speed,"component choice changes speed")
	check(Rules.finish_time(13,6) < Rules.finish_time(10,6),"faster build completes same course sooner")
	var campaign = Campaign.new()
	campaign.apply_result(1)
	check(campaign.land == 4 and campaign.region_open(4),"victory unlocks east trail")
	for n in range(12):
		campaign.apply_result(5)
	check(campaign.land == 0,"enough losses take every plot")
	await _play_mission()
	# Each file in tests/suites defines `func run(t, tree) -> void`; t.check(ok, text).
	for file in DirAccess.get_files_at("res://tests/suites"):
		if file.ends_with(".gd"):
			print("SUITE: " + file)
			var suite = load("res://tests/suites/" + file).new()
			await suite.run(self, self)
	print("ANT GAMES TESTS: %d failure(s)" % failures)
	quit(1 if failures else 0)

## The whole first mission through the calls other areas rely on.
func _play_mission() -> void:
	var world = load("res://world.tscn").instantiate()
	root.add_child(world)
	await process_frame
	check(world.state == "explore","intro skip opens third-person world")
	world.state = "intro"
	world.cinematic.begin()
	check(world.cinematic.running,"opening plays")
	world.cinematic.skip()
	check(world.state == "explore" and world.pip.camera.current,"opening returns control to Pip")
	check(world._allowed(Vector3(-14.5,0,-68)),"shared trail to the patio is open")
	check(world._allowed(Vector3(-45,0,-45)),"Pip may explore contested land without owning it")
	check(not world.start_build(),"must collect materials first")
	check(not world.start_race(),"cannot race without a cart")
	world.start_mission()
	check(world.trolley.follow_enabled and world.pip.cart_attached,"Juniper gives physical collection cart")
	for item in world.pickups.duplicate():
		if item.get_meta("part") == "seed_propeller":
			check(not world.collect(item),"locked territory material unavailable")
		else:
			check(world.collect(item),"collect "+str(item.get_meta("part")))
	check(world.start_build() and world.state == "build","haul complete; open workshop")
	var prior = world.design.duplicate(true)
	world.cycle_slot(1)
	check(world.design != prior,"swap wheels with collected materials")
	check(world.commit_build(),"assembled cart")
	check(world.start_race(),"race entered")
	check(world.race.drivers.size() == 5,"four distinct rival racers")
	world.race.reset()
	var land = world.campaign.land
	world.end_race(1,41.5)
	check(world.state == "explore" and world.campaign.races == 1,"result awarded exactly once")
	check(world.campaign.land == land+1 and world.campaign.wins == 1,"a win gains a plot")
	check(world.story.talking(),"the leaders answer the result")
	check(world.start_race(),"can race again straight away")
	world.race.set_physics_process(false)
	for i in range(60 * 900):   # one long lap at a crawl
		if world.state != "race":
			break
		world.race.step(1.0/60.0,0.0,true,true)
	check(world.state == "explore","a braked race still finishes")
	check(world.campaign.races == 2 and world.campaign.land == land and world.campaign.wins == 1,"a braked race loses the plot again")
	world.queue_free()
	await process_frame
