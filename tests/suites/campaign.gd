extends RefCounted
## DIRECTION 17-21: unhitching, sabotage, the pigeon, game over and the menu.
const Sim = preload("res://src/vehicles/race_sim.gd")
const Traps = preload("res://src/vehicles/race_traps.gd")
const Build = preload("res://src/build_design.gd")
const Campaign = preload("res://src/progress.gd")
const Quest = preload("res://src/mission/quest.gd")
const Saves = preload("res://src/saves.gd")
const GameOver = preload("res://src/ui/game_over.gd")
const DT := 1.0 / 60.0

## "Not yet" before the first race must not bring up the last race's speech.
func _waits(t) -> void:
	var script: Array = preload("res://src/mission/scenes_race.gd").SCENES.rematch
	t.check(script[0].get("if", []) == ["!first_race", "!carts_won"] and script[0].to == "ready", "waiting at the first grid only repeats the start")

func run(t, tree) -> void:
	var game := Campaign.new()
	var file := "user://boat_slot_%d.json" % Time.get_ticks_usec()
	game.mission = {"inventory":{"rush_mat":1,"seed_skeg":1},"boat":{"hull":"rush_mat","stern":"seed_skeg","bow":"cork_guard"}}
	var saved := Campaign.new()
	t.check(Saves.write_slot(game,file,"",Vector3.ZERO) and saved.load_campaign(file) and saved.mission.boat=={"hull":"rush_mat","stern":"seed_skeg"},"slot keeps owned boat and rejects phantom fittings")
	t.check(Quest.modernise({"boat":42}).boat.is_empty() and Quest.modernise({}).boat.is_empty(),"legacy and malformed saves start without boat")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(file))
	_picture_quality(t)
	_waits(t)
	_sabotage(t)
	_pigeon(t)
	_saves(t)
	await _first_race(t, tree)
	await _world(t, tree)

func _sabotage(t) -> void:
	var sim := Sim.new(Build.defaults())
	var pip = sim.bodies[0]
	var rival = sim.bodies[1]
	pip.distance = 30.0
	pip.lane = 0.0
	t.check(sim.traps.use(sim, 0), "Pip can drop gum")
	var trap: Dictionary = sim.traps.down[0]
	trap.age = 1.0
	rival.lane = trap.lane
	rival.speed = 8.0
	rival.distance = trap.distance + 0.1
	sim.traps.step(DT, sim)
	t.check(rival.speed < 5.0 and rival.gum > 0.0 and sim.traps.down.is_empty(), "a rival is caught by Pip's gum, once")
	t.check(not sim.traps.use(sim, 0) and pip.item == Traps.EMPTY, "gum runs out")
	sim.elapsed = 20.0
	rival.distance = 40.0
	pip.distance = 36.0
	pip.lane = rival.lane
	sim.traps.step(DT, sim)
	t.check(rival.item == Traps.EMPTY, "a rival drops gum on Pip when he follows close")

func _lead_to_finish(sim) -> void:
	sim.bodies[0].distance = sim.goal - 13.0
	for i in range(1, sim.bodies.size()):
		sim.bodies[i].distance = sim.goal - 22.0 - i * 4.0

func _pigeon(t) -> void:
	var sim := Sim.new(Build.defaults())
	sim.ambush.armed = true
	_lead_to_finish(sim)
	sim.step(DT, 0.0, 0.0, 1.0)
	t.check(sim.ambush.victim == 1 and sim.bodies[0].finished_at < 0.0, "the shadow comes for a leading Pip, short of the line")
	sim.ambush.settle(sim)
	t.check(sim.bodies[2].finished_at >= 0.0 and sim.bodies[0].distance < sim.goal - 20.0, "afterwards Ember is home and Pip is not")
	for i in range(3600):
		if sim.bodies[0].finished_at >= 0.0:
			break
		sim.step(DT, 0.0, 0.0, 1.0)
	t.check(sim.bodies[0].finished_at >= 0.0 and sim.rank_of(0) > 1, "Pip still finishes, and has lost")
	t.check(sim.rank_of(1) == 5 and sim.bodies[1].finished_at < 0.0, "the taken rival is out of the race")
	var other := Sim.new(Build.defaults())
	other.ambush.armed = true
	other.set_laps(1)
	_lead_to_finish(other)
	other.bodies[3].distance = other.goal - 15.0
	other.step(DT, 0.0, 0.0, 1.0)
	t.check(other.ambush.victim == 1, "it is Onyx even with another rival nearer")
	var behind := Sim.new(Build.defaults())
	behind.ambush.armed = true
	_lead_to_finish(behind)
	behind.bodies[2].distance = behind.goal - 5.0
	behind.step(DT, 0.0, 0.0, 1.0)
	t.check(behind.ambush.victim < 0, "no pigeon when Pip is not leading")
	var chased := Sim.new(Build.defaults())
	chased.ambush.armed = true
	chased.set_laps(1)
	for i in range(1, chased.bodies.size()):
		chased.bodies[i].distance = chased.goal - [0, 300, 120, 20, 40][i]
	for i in range(3600):
		if chased.bodies[2].finished_at >= 0.0:
			break
		chased.step(DT, 0.0, 0.0, 0.0)
	t.check(chased.rank_of(2) == 1 and chased.bodies[2].finished_at > 0.0, "Ember wins the first race even from behind, with no pigeon")
	var later := Sim.new(Build.defaults())
	_lead_to_finish(later)
	later.step(DT, 0.0, 0.0, 1.0)
	t.check(later.ambush.victim < 0, "no pigeon after the first race")

func _saves(t) -> void:
	var dir := "user://test_saves"
	DirAccess.make_dir_recursive_absolute(dir)
	for file in DirAccess.get_files_at(dir):
		DirAccess.remove_absolute(dir.path_join(file))
	t.check(Saves.listed(dir).is_empty(), "no save, nothing to load")
	var campaign := Campaign.new()
	for races in 7:
		campaign.races = races
		Saves.checkpoint(campaign, dir)
	campaign.save_campaign(Saves.latest(dir))
	var found := Saves.listed(dir)
	t.check(found.size() == 1 + Saves.KEPT and found[0].name.begins_with("Latest") and found[1].name.begins_with("Before race 7"), "Load Game offers the latest save and recent races, newest first")
	campaign.races = 3
	Saves.checkpoint(campaign, dir)
	t.check(Saves.listed(dir)[1].name.begins_with("Before race 4"), "racing again from an old save drops the later ones")
	campaign.land = 0
	campaign.save_campaign(Saves.latest(dir))
	t.check(not Saves.listed(dir)[0].name.begins_with("Latest"), "a fallen colony is not offered")
	for file in DirAccess.get_files_at(dir):
		DirAccess.remove_absolute(dir.path_join(file))
	var kept := Quest.modernise({"started": true, "hitched": false, "parked": [3, -4]})
	t.check(not kept.hitched and kept.parked == [3.0, -4.0], "an unhitched trolley survives a save")
	t.check(Quest.modernise({}).hitched, "old saves come back hitched")

func _first_race(t, tree) -> void:
	var world = load("res://world.tscn").instantiate()
	tree.root.add_child(world)
	await tree.process_frame
	world.quest.built = true
	world.quest.design = Build.defaults()
	world.start_race()
	t.check(world.race.sim.laps == 1 and world.race.get_telemetry().laps == 1, "the first race is one lap")
	world.race.set_physics_process(false)
	world.race.countdown = 0.0
	_lead_to_finish(world.race.sim)
	for i in range(3600):
		if world.state != "race":
			break
		if world.race.scene != null:
			world.race.scene.skip()
		world.race.step(DT, 0.0, false, true)
	var said: Array = []
	for i in range(30):
		if not world.story.talking():
			break
		said.append(world.hud.dialogue.find_children("*", "Label", true, false).map(func(l): return l.text))
		world.story.dialogue.advance()
	t.check(world.campaign.flags.get("pigeon_now", false) and str(said).contains("ate Onyx") and world.campaign.land == 1, "people speak of Onyx being eaten")
	var encounters = world.encounters
	encounters.refresh()
	encounters.gather(true)
	t.check(encounters.leaders.burl.visible and not encounters.patrol[0].visible, "Burl leads the carpenters and his patrol is called in")
	world.quest.built = true
	t.check(not encounters.leaders.onyx.visible and encounters.leaders.ember.visible, "Onyx is gone from the grid")
	world.start_race()
	var riders: Array = world.race.sim.bodies.map(func(b): return b.rider)
	t.check(riders.size() == 4 and "onyx" not in riders and world.race.drivers.size() == 4, "and never races again")
	world.race.reset()
	world.end_race(1, 30.0)
	var saved := Campaign.new()
	saved.colonies.from_data(world.campaign.colonies.to_data())
	var named := false
	for i in range(60):
		named = named or "Onyx" in str(saved.colonies.tick().get("text", ""))
	t.check(world.campaign.flags.get("onyx_dead", false) and not named, "he stays dead and out of the news after saving")
	world.queue_free()
	await tree.process_frame

func _world(t, tree) -> void:
	var world = load("res://world.tscn").instantiate()
	tree.root.add_child(world)
	await tree.process_frame
	t.check(not world.toggle_trolley(), "no trolley to unhitch before the mission")
	world.start_mission()
	t.check(world.toggle_trolley() and not world.pip.cart_attached and not world.trolley.follow_enabled, "Pip unhitches the trolley")
	world.pip.position += Vector3(20, 0, 0)
	var item: Node3D = world.pickups[0]
	t.check(not world.collect(item) and item in world.pickups, "nothing is collected far from the trolley")
	t.check(not world.toggle_trolley(), "it cannot be taken up from across the yard")
	world.quest.built = true
	t.check(not world.start_race(), "no race with the cart left behind")
	world.pip.position = world.trolley.position
	t.check(world.toggle_trolley() and world.pip.cart_attached, "and hitches again beside it")
	world.quest.design = Build.defaults()
	world.race.finished.disconnect(world.end_race)
	world.race.pigeon_due = true
	world.race.set_physics_process(false)
	world.race.start(Build.defaults())
	world.race.countdown = 0.0
	_lead_to_finish(world.race.sim)
	t.check(world.race.sim.laps == world.race.LAPS, "a race started directly keeps the usual laps")
	t.check(world.race.sabotage(), "gum drops in a running race")
	world.race.step(DT, 0.0, false, true)
	var scene = world.race.scene
	t.check(scene != null and not world.hud.race.visible and world.hud.dialogue.bars.visible, "the pigeon takes the screen from the race")
	t.check(scene.length() > 30.0 and scene._shots.size() > 15, "and takes its time")
	while world.race.scene != null and scene.stage.clock < scene.Stage.CRASH - 0.2:
		scene.advance(DT)
	t.check(world.race.drivers[0].global_position.y > 2.0, "the gust lifts Pip's cart off the road")
	while world.race.scene != null and scene.stage.clock < scene.Stage.STRIKE + 1.0:
		scene.advance(DT)
	t.check(world.race.drivers[1].rider_mount().get_node_or_null("Rider") == null and scene.stage.bird.is_ancestor_of(scene.stage._onyx), "the pigeon lifts Onyx out of his cart")
	t.check(Engine.time_scale < 1.0, "slow motion while it is shown")
	while world.race.scene != null:
		scene.advance(DT)
	t.check(Engine.time_scale == 1.0 and world.race.sim.bodies[2].finished_at >= 0.0 and world.race.camera.current, "then the race is Pip's again, and lost")
	t.check(world.race.drivers[0].rider_mount().get_node_or_null("Rider") != null, "with him back in his seat")
	for i in range(1200):
		if not world.race.active:
			break
		world.race.step(DT, 0.0, false, true)
	t.check(world.race.finish_times[0] >= 0.0 and world.race.rank == 2, "he drives the last of it alone")
	world.state = "explore"
	world.race.reset()
	world.race.start(Build.defaults())
	world.race.countdown = 0.0
	_lead_to_finish(world.race.sim)
	world.race.step(DT, 0.0, false, true)
	var key := InputEventKey.new()
	key.physical_keycode = KEY_BACKSPACE
	key.pressed = true
	world.race._unhandled_input(key)
	t.check(world.race.scene == null and Engine.time_scale == 1.0 and world.race.drivers[1].rider_mount().get_node_or_null("Rider") == null, "Backspace skips it, and Onyx is gone all the same")
	world.race.reset()
	await tree.process_frame
	t.check(world.race.drivers.is_empty(), "the race clears away afterwards")
	world.campaign.land = 0
	world.hud.result.show()
	world.menus.on_key(KEY_ENTER)
	var screen = world.hud.get_node_or_null("GameOver")
	t.check(world.state == "over" and screen is GameOver and not world.pip.can_move, "closing the result with no land left shows Game Over")
	world.queue_free()
	await tree.process_frame

## Auto is the default; an old file's unchosen High becomes Auto, real choices stay.
func _picture_quality(suite) -> void:
	const Settings = preload("res://src/ui/settings.gd")
	var path := "user://quality_test.json"
	suite.check(Settings.new().values.quality == Settings.AUTO, "picture quality starts on Auto")
	for case in [['{"quality": 2}', Settings.AUTO], ['{"quality": 0}', 0], ['{"quality": 2, "auto": true}', 2]]:
		var file := FileAccess.open(path, FileAccess.WRITE)
		file.store_string(case[0])
		file.close()
		var settings = Settings.new()
		settings.load_settings(path)
		suite.check(settings.values.quality == case[1], "%s loads as %d" % case)
	var chosen = Settings.new()
	chosen.put("quality", 2)
	chosen.save_settings(path)
	var again = Settings.new()
	again.load_settings(path)
	suite.check(again.values.quality == 2, "a chosen High is remembered")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
