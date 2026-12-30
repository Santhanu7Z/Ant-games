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
	campaign.apply_result(3)
	check(campaign.land == 1,"the first race leaves the leafcutters one plot")
	campaign.apply_result(1)
	check(campaign.land == 2,"one win restores the settlement")
	campaign.apply_result(1)
	check(campaign.land == 3,"another unlocks boats")
	for n in range(3):
		campaign.apply_result(1)
		campaign.apply_result(5)
	check(campaign.land == 3,"later cart races move no land")
	var lost = Campaign.new()
	lost.apply_result(2)
	lost.apply_result(2)
	check(lost.land == 0,"losing the last plot ends the game")
	await _play_mission()
	# Each file in tests/suites defines `func run(t, tree) -> void`; t.check(ok, text).
	for file in DirAccess.get_files_at("res://tests/suites"):
		if file.ends_with(".gd"):
			print("SUITE: " + file)
			var suite = load("res://tests/suites/" + file).new()
			await suite.run(self, self)
	print("ANT GAMES TESTS: %d failure(s)" % failures)
	quit(1 if failures else 0)

## Get to the end of a conversation, taking the last answer each time.
func _hush(world) -> void:
	for i in range(80):
		if not world.story.talking():
			return
		var options: Array = world.story.dialogue.options
		if options.is_empty():
			world.story.dialogue.advance()
		else:
			world.story.dialogue.choose(options.size() - 1)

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
	check(not world.trolley.visible, "no cart in the lane before Juniper hands it over")
	world.start_mission()
	check(world.trolley.visible and world.trolley.follow_enabled and world.pip.cart_attached,"Juniper gives physical collection cart")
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
	check(world.race._track._prizes.is_empty() and world.race._forage == null, "no race items in the yard")
	world.trolley.position = world.HOME
	world.pip.position = world.HOME + Vector3.RIGHT * 2
	world._interact()
	check(world.state == "drive" and world.ride.camera.current and not world.pip.visible, "interact mounts the built cart in exploration")
	for i in range(60):
		world.trolley.drive(1.0/60.0, Vector2.UP)
	check(world.trolley.position.z < world.HOME.z - 5 and not world.race.active, "drive through the open supply lane without starting a race")
	check(world.ride.dismount() and world.pip.visible and world.pip.camera.current and world.trolley.follow_enabled, "dismount restores walking and towing")
	check(world.start_race(),"race entered")
	check(not world.race._track._prizes.is_empty() and world.race._forage != null, "race items appear at the start")
	check(world.race.drivers.size() == 5,"four distinct rival racers")
	world.race.reset()
	check(world.race._track._prizes.is_empty() and world.race._forage == null, "race items clear at reset")
	world.end_race(2,41.5)
	_hush(world)
	check(world.campaign.land == 1 and not world.quest.built and world.campaign.flags.rebuild == "due","the first loss leaves one plot and a cart to rebuild")
	world.menus.on_key(KEY_E)
	world.story.begin("evening")
	_hush(world)
	check(world.state == "build" and world.evening.on,"the evening scene leads to the bench")
	check(world.commit_build() and world.story.dialogue.scene_id == "evening_late","building it leads to the late scene")
	_hush(world)
	check(not world.evening.on and world.quest.built,"and the day comes back")
	world.end_race(1,41.5)
	var land = world.campaign.land
	check(world.state == "explore" and world.campaign.races == 2,"result awarded exactly once")
	check(land == 2 and world.campaign.wins == 1,"the comeback wins back the settlement")
	check(world.story.talking(),"the leaders answer the result")
	check(world.start_race(),"can race again straight away")
	world.race.set_physics_process(false)
	for i in range(60 * 900):   # one long lap at a crawl
		if world.state != "race":
			break
		world.race.step(1.0/60.0,0.0,true,true)
	check(world.state == "explore","a braked race still finishes")
	check(world.campaign.races == 3 and world.campaign.land == land - 1 and world.campaign.wins == 1,"losing the decider returns Pip to the oak")
	world.queue_free()
	await process_frame
