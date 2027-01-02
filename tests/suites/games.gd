extends RefCounted
const Games = preload("res://src/mission/games.gd")
const Campaign = preload("res://src/progress.gd")
const Contest = preload("res://src/mission/contest.gd")
const Build = preload("res://src/build_design.gd")

func run(t, tree) -> void:
	var c := Campaign.new()
	t.check(c.land == 2 and Games.PLOTS.size() == 10, "two initial holdings")
	c.apply_result(1)
	t.check(c.land == 1 and c.wins == 0 and Games.PLOTS[0] == "Great Oak", "scripted loss leaves the oak even on first place")
	var stages := []
	for i in range(1, 11):
		stages.append(Games.sport(c.land))
		c.compete(true)
	t.check(stages == [0,0,1,1,1,2,2,3,3,4] and c.land == 10, "current plots choose each event up to ten")
	t.check(not Games.accepts(c, "ember") and not Games.accepts(c, "cinder") and Games.accepts(c, "juniper"), "friends exclude fire ants")
	c.flags.onyx_dead = true
	c.award("onyx", 30)
	t.check(not Games.accepts(c, "onyx") and not Games.accepts(c, "dock"), "fallen friends and low bonds decline")
	c.award("dock", 3)
	c.land = 5
	c.hour = 21.75
	c.difficulty = 2
	c.glider = [2,1,1]
	var path := "user://games_%d.json" % Time.get_ticks_usec()
	var loaded := Campaign.new()
	t.check(c.save_campaign(path) and loaded.load_campaign(path) and loaded.hour == 21.75 and loaded.difficulty == 2 and loaded.glider == [2,1,1] and loaded.peak == 10 and loaded.land == 5 and Games.accepts(loaded, "dock"), "unlocks, bonds and difficulty persist independently of current land")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	for sport in [1,2,3]:
		for factor in Games.FACTORS:
			var game := Contest.new(sport)
			for frame in 3600:
				var target: float = game.GATES[mini(game.gates, 9)]
				var steer := clampf((target - game.lane - game.drift * 0.12) * 6, -1, 1)
				game.step(1.0/60, factor, steer, sport != 3 or game.cue() == "Counter!", game.cue() == "Guard!")
			t.check(game.result == 1, "guided %s can win at %.2f" % [Games.SPORTS[sport], factor])
		var idle := Contest.new(sport)
		for frame in 3600:
			idle.step(1.0/60, 1, 0, false, false)
		t.check(idle.result == -1, "idle loses " + Games.SPORTS[sport])
	await _integration(t, tree)

func _integration(t, tree) -> void:
	var world = load("res://world.tscn").instantiate()
	tree.root.add_child(world)
	await tree.process_frame
	var c = world.campaign
	world.start_mission()
	var initial_hour: float = c.hour
	world._daylight(60.0)
	t.check(is_equal_approx(c.hour, initial_hour + 1.0), "one minute advances the yard one hour")
	world.state = "games"
	world._daylight(60.0)
	t.check(is_equal_approx(c.hour, initial_hour + 1.0), "board holds time")
	world.state = "explore"
	world.quest.built = true
	world.quest.design = Build.starter()
	var h = world.encounters.hazards[0]
	var pace: float = h.data.chase
	world.hud.pause._level(1)
	t.check(h.data.chase > pace and h.data.chase == h.Species.of(h.species).chase and world.encounters.patrol_factor == 1, "Hard retains original Normal behaviour")
	world.hud.pause._level(-1)
	t.check(is_equal_approx(h.data.chase, pace), "Medium restores its gentler pace")
	world.menus.on_key(KEY_B)
	var board = world.board
	board.start(true)
	t.check(world.state == "race" and world.race.drivers.size() == 2 and world.race.drivers[1].rider_mount().get_node("Rider").role == "moss" and not world.race.pigeon_due, "friendly carts use the invited rider without the cutscene")
	await tree.process_frame
	var lens = world.race.camera.environment
	if lens != null:
		var air = world.yard.parts.atmosphere
		c.hour = 0.0
		world._set_hour()
		var moon: float = lens.ambient_light_energy
		c.hour = 12.0
		world._set_hour()
		t.check(lens.ambient_light_energy > moon and lens.adjustment_saturation == air.environment.adjustment_saturation and lens.fog_density < air.environment.fog_density, "race daylight follows the yard without losing track visibility")
	var driver = world.race.sim.drivers[1]
	var base: float = driver.style.pace
	world.hud.pause._level(-1)
	t.check(driver.style.pace < base, "Easy slows active rival")
	world.end_race(1, 38)
	t.check(world.state == "games" and c.land == 2 and c.races == 0 and c.bonds.moss == 1, "friendly cannot consume the opening result")
	c.land = 3
	c.peak = 3
	c.flags.act_one_told = true
	c.flags.carts_won = true
	board.close()
	world.pip.position = world.guide.TUNNEL
	t.check(world.guide.nearest().type == "tunnel","root entrance at Oak")
	board.open()
	board.start(false)
	board.key(KEY_ENTER)
	t.check(board.canals==null,"tunnel requires a bench boat")
	world.quest.inventory.iris_fold = 1
	world.quest.toggle_boat("iris_fold")
	board.start(false)
	board.key(KEY_ENTER)
	var map = board.canals
	t.check(map.run.end==1120 and map.river.june.visible and map.river.june.position.z-map.river.boats[0].get_child(0).position.z>1.75,"Pip and Juniper occupy separate thwarts for the trial")
	map.run.distance = map.run.WEB - 0.001
	board._physics_process(0.1)
	t.check(map.page == "web" and not c.flags.has("vesper"),"test run waits for rescue")
	board.key(KEY_ENTER)
	t.check(c.flags.vesper and c.bonds.vesper == 4 and c.land == 3,"rescue precedes plot four")
	board.key(KEY_ENTER)
	map.run.distance = map.run.end - 0.001
	board._physics_process(0.1)
	t.check(board.canals == null and c.land == 4 and world.state == "games","first far bank victory")
	board.start(false)
	board.key(KEY_ESCAPE)
	t.check(world.state == "explore" and world.pip.can_move,"return through roots")
	board.open()
	c.land = 6
	c.peak = 6
	board.start(false)
	t.check(world.state == "event" and board.match_game.sport == 2, "launch from oak")
	board.finish(false, 2)
	t.check(c.land == 5 and c.peak == 6 and board.sport == 1, "a defeat changes the competitive event")
	board.sport = 2
	board.start(true)
	board.finish(true, 2)
	t.check(c.land == 5 and c.bonds.moss == 2, "glider still available with a friend")
	c.land = 9
	board.start(false)
	board.finish(true, 3)
	t.check(c.land == 10 and board.chapter == 0, "celebration at ten")
	for i in 5:
		board.key(KEY_ENTER)
	t.check(c.flags.get("verdict") == "Spared" and board.chapter == -1, "ending resolves and returns to free play")
	c.flags.vesper = true
	c.award("vesper", 4)
	board.close()
	board.open()
	board.guest = board.guests.find("vesper")
	board.sport = 0
	board.start(true)
	t.check(world.state == "race" and world.race.drivers.size() == 2, "Vesper joins the grid after the rescue")
	world.race.step(1.0/60, 0, false, true)
	world.end_race(2, 48)
	board.close()
	world.queue_free()
	await tree.process_frame
