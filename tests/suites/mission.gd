extends RefCounted
## Story data, choices and consequences, politics, saves, and the interface.
const Saves = preload("res://src/saves.gd")
const Campaign = preload("res://src/progress.gd")
const Colonies = preload("res://src/mission/colonies.gd")
const Dialogue = preload("res://src/mission/dialogue.gd")
const Places = preload("res://src/mission/places.gd")
const Story = preload("res://src/mission/story.gd")
const Quest = preload("res://src/mission/quest.gd")
const Finds = preload("res://src/mission/finds.gd")
const Territory = preload("res://src/mission/territory.gd")

func run(t, tree) -> void:
	await _traversal(t, tree)
	_story_data(t)
	_politics(t)
	_saves(t)
	_save_safety(t)
	await _defeat(t, tree)
	await _homecoming(t, tree)
	await _conversation(t, tree)
	await _choices(t, tree)
	await _playthroughs(t, tree)

## Every label exists, every speaker is known, every line fits its box.
func _story_data(t) -> void:
	var bad: Array = []
	for scenes in Story.SCENES:
		for id in scenes:
			var labels: Array = ["end"]
			for step in scenes[id]:
				labels.append(step.get("id", ""))
			for step in scenes[id]:
				for source in [step] + step.get("ask", []):
					if source.has("to") and source.to not in labels:
						bad.append("%s: no step %s" % [id, source.to])
					if str(source.get("say", "")).length() > (190 if source == step else 62):
						bad.append("%s: too long: %s" % [id, source.say])
					for shift in source.get("rel", []):
						if shift[0] not in Colonies.IDS or shift[1] not in Colonies.IDS:
							bad.append("%s: unknown colony" % id)
				if step.has("who") and not Places.SPEAKERS.has(step.who):
					bad.append("%s: unknown speaker %s" % [id, step.who])
	t.check(bad.is_empty(), "story data is sound %s" % ["\n".join(bad)])

func _politics(t) -> void:
	var one = Colonies.new()
	var two = Colonies.new()
	var ground := 0
	for id in Colonies.RIVALS:
		ground += one.holdings[id]
	var told := 0
	for i in range(40):
		told += 0 if one.tick().is_empty() else 1
		two.tick()
	t.check(told > 25 and one.relations != Colonies.START, "rivals fall out and settle without Pip")
	t.check(one.relations == two.relations, "the same season replays the same way")
	var after := 0
	for id in Colonies.RIVALS:
		after += one.holdings[id]
		t.check(one.holdings[id] >= 1, id + " keeps its nest")
	t.check(after == ground, "ground changes hands but is not invented")
	var third = Colonies.new()
	third.after_race(["fire", "carpenter", "weaver", "trapjaw", "leafcutter"], -2)
	t.check(third.holdings.fire == 11, "the fire ants take both plots Pip loses")
	third.after_race(["leafcutter", "fire", "weaver", "trapjaw", "carpenter"], 2)
	t.check(third.relation("leafcutter", "fire") < -45 and third.holdings.fire == 9, "and give them back when he wins")
	t.check(Territory.allowed(Vector3.ZERO, 1) and not Territory.allowed(Vector3(33, 0, 0), 3) and Territory.allowed(Vector3(33, 0, 0), 4), "borders follow plots")

func _saves(t) -> void:
	var path := "user://mission_test_%d.json" % Time.get_ticks_usec()
	var campaign = Campaign.new()
	campaign.apply_result(4)
	campaign.apply_result(1)
	campaign.flags.rue = "home"
	campaign.note("A note.")
	campaign.colonies.shift("fire", "weaver", 11)
	campaign.mission = {"started": true, "built": true, "inventory": {"Twig": 1}, "cargo": [], "design": {}}
	t.check(campaign.save_campaign(path), "version 3 writes")
	var again = Campaign.new()
	t.check(again.load_campaign(path) and again.land == 2 and again.wins == 1 and again.xp == 45, "version 3 keeps results")
	t.check(again.flags.rue == "home" and again.journal.size() == 3 and again.journal.back().text == "A note." and again.colonies.relation("fire", "weaver") == -14 and again.mission.started, "version 3 keeps choices, journal, relations and mission")
	var file := FileAccess.open(path, FileAccess.WRITE)
	file.store_string('{"version":1,"land":5,"races":4,"wins":3,"xp":115}')
	file.close()
	var old = Campaign.new()
	t.check(old.load_campaign(path) and old.land == 3 and old.races == 4 and old.wins == 3 and old.xp == 115 and old.flags.carts_won and old.flags.act_one_told, "version 1 still loads, past Act I")
	t.check(old.flags.get("first_race", false) and old.colonies.relation("fire", "trapjaw") == -70, "version 1 gains the new fields")
	for entry in [['{"version":2,"land":2,"races":1,"wins":0,"flags":{"first_race":true,"confronted":true}}', 1, false], ['{"version":2,"land":4,"races":1,"wins":1}', 3, true], ['{"version":2,"land":3,"races":0}', 2, false], ['{"version":3,"land":1,"races":1}', 1, false]]:
		file = FileAccess.open(path, FileAccess.WRITE)
		file.store_string(entry[0])
		file.close()
		var other = Campaign.new()
		t.check(other.load_campaign(path) and other.land == entry[1] and other.flags.has("carts_won") == entry[2], "loads as Act I: " + entry[0])
	for entry in Places.PARTS:
		if entry.id in Quest.Finds.Boats.NEW:
			t.check(entry.land == 3, entry.id + " opens with the water trial")
			continue
		t.check(int(entry.get("land", 1)) <= 1 or entry.id == "seed_propeller", "%s can be taken with one plot left" % entry.id)
	file = FileAccess.open(path, FileAccess.WRITE)
	file.store_string('{"version":9,"land":9}')
	file.close()
	t.check(not Campaign.new().load_campaign(path), "a save from the future is left alone")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	var from_slots: Dictionary = Quest.modernise({"started": true, "built": true, "inventory": {"Twig": 1, "Button": 1, "Thread": 1.0, "Junk": 4}, "cargo": ["Button"], "design": {"chassis": "Twig", "wheels": "Button", "propulsion": "Thread"}})
	t.check(from_slots.inventory == {"twig_frame": 1, "button": 4, "thread_reel": 1} and from_slots.cargo == ["button"], "a save from the three-slot workshop keeps its parts")
	t.check(Quest.Build.validate(from_slots.design, from_slots.inventory), "and its cart still races")

func _save_safety(t) -> void:
	var dir := "user://mission_safety_%d" % Time.get_ticks_usec()
	DirAccess.make_dir_absolute(dir)
	var path := Saves.latest(dir)
	var campaign := Campaign.new()
	var loaded := Campaign.new()
	campaign.save_campaign(path)
	campaign.note("Pip’s second save")
	campaign.xp = 45
	t.check(campaign.save_campaign(path) and not FileAccess.file_exists(path + ".tmp") and loaded.load_campaign(path) and loaded.xp == 45 and loaded.journal == campaign.journal, "atomic replacement round-trips UTF-8 and consumes temp")
	DirAccess.make_dir_absolute(path + ".tmp")
	campaign.xp = 90
	t.check(not campaign.save_campaign(path) and loaded.load_campaign(path) and loaded.xp == 45, "blocked staging leaves the last save intact")
	DirAccess.remove_absolute(path + ".tmp")
	Saves.checkpoint(campaign, dir)
	campaign.races = Saves.KEPT
	var blocked := Saves._before(campaign.races + 1, dir) + ".tmp"
	DirAccess.make_dir_absolute(blocked)
	Saves.checkpoint(campaign, dir)
	t.check(FileAccess.file_exists(Saves._before(1, dir)), "failed checkpoint keeps the oldest recovery point")
	DirAccess.remove_absolute(blocked)
	var skipped := true
	for text in ["", "{", '{"version":3,"land":', "[]", "null", "{}", '{"version":[]}', '{"version":2,"wins":{}}', '{"version":3,"xp":null}']:
		var file := FileAccess.open(path, FileAccess.WRITE)
		file.store_string(text)
		file.close()
		var listed := Saves.listed(dir)
		skipped = skipped and not loaded.load_campaign(path) and loaded.xp == 45 and listed.size() == 1 and listed[0].path != path
	t.check(skipped, "bad latest saves leave live progress and the valid checkpoint available")
	var file := FileAccess.open(path, FileAccess.WRITE)
	file.store_string(JSON.stringify({"version": 3, "extra": 1, "flags": {"remarks": 7}, "colonies": {"holdings": {"fire": []}}, "journal": [null, {"text": "OK", "race": {}}],
		"mission": {"inventory": {"button": 2, "removed": 1}, "cargo": ["button", "removed", null], "parked": [[], 0], "design": {"base": "twig_frame", "lashing": "thread", "parts": [{"id": "gone", "mount": "tail"}]}}}))
	file.close()
	t.check(loaded.load_campaign(path) and loaded.land == 2 and loaded.xp == 0 and loaded.journal[0].race == 0 and not loaded.flags.has("remarks"), "missing fields default and malformed optional data is isolated")
	var state := Quest.modernise(loaded.mission)
	t.check(state.inventory == {"button": 2} and state.cargo == ["button"] and state.design.is_empty() and state.parked.is_empty(), "retired parts and unsafe designs drop without losing good inventory")
	for version in [1, 2]:
		file = FileAccess.open(path, FileAccess.WRITE)
		file.store_string(JSON.stringify({"version": version, "races": 2, "wins": 1, "land": 4, "xp": 45}))
		file.close()
		var migrated := loaded.load_campaign(path) and loaded.save_campaign(path)
		var data = JSON.parse_string(FileAccess.get_file_as_string(path))
		t.check(migrated and data.version == 3 and data.land == 3 and data.flags.act_one_told and data.xp == 45, "v%d resaves as v3 with Act I complete" % version)
	for name in DirAccess.get_files_at(dir):
		DirAccess.remove_absolute(dir.path_join(name))
	DirAccess.remove_absolute(dir)

func _world(tree) -> Node:
	var world = load("res://world.tscn").instantiate()
	tree.root.add_child(world)
	await tree.process_frame
	return world

## Exercise the real autosave path without touching the player's campaign.
class TestCampaign extends Campaign:
	var path := "user://defeat_test_%d.json" % Time.get_ticks_usec()

	func save_campaign(_path: String = SAVE_PATH) -> bool:
		return super.save_campaign(path)

## The comeback: the workers come home, Act I closes once, and a restart in
## between does not lose the scene.
func _homecoming(t, tree) -> void:
	var world = await _world(tree)
	var campaign := TestCampaign.new()
	world.campaign = campaign
	world.quest.campaign = campaign
	world.test_mode = false
	world.start_mission()
	campaign.flags.stake = "captives"
	world.end_race(2, 44.2)
	_through(world)
	world.menus.on_key(KEY_E)
	t.check(campaign.land == 1 and not campaign.flags.has("stake") and not campaign.flags.has("captives_home"), "the first loss clears the wager and frees nobody")
	campaign.flags.rebuild = "done"
	world.end_race(1, 44.1)
	_through(world)
	t.check(campaign.land == 2 and not campaign.flags.has("captives_home"), "first win restores the settlement")
	world.menus.on_key(KEY_E)
	world.end_race(1, 43.1)
	_through(world)
	var saved := Campaign.new()
	t.check(saved.load_campaign(campaign.path) and saved.flags.get("captives_home", false) and saved.land == 3 and not saved.flags.has("act_one_told"), "the comeback saves the rescue and the land")
	var lines := []
	world.story.dialogue.line.connect(func(_step, words, _options): lines.append(words))
	world.menus.on_key(KEY_E)
	t.check(world.story.dialogue.scene_id == "act_one" and world.evening.on, "the act closes at home in the evening")
	_through(world)
	t.check(lines.any(func(words): return "seven workers are home" in words) and campaign.flags.act_one_told, "Juniper reports the workers' return")
	t.check(world.hud.result.visible and not world.evening.on, "the closing card follows")
	world.menus.on_key(KEY_E)
	t.check(world.pip.can_move and not world.hud.result.visible and not world.story.talking(), "and Pip is free to go on")
	world.end_race(4, 50.0)
	_through(world)
	world.menus.on_key(KEY_E)
	t.check(campaign.land == 3 and world.state == "explore" and not world.story.talking(), "a race for fun costs nothing and does not close the act again")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(campaign.path))
	world.queue_free()
	await tree.process_frame

func _defeat(t, tree) -> void:
	var world = await _world(tree)
	var campaign := TestCampaign.new()
	world.campaign = campaign
	world.quest.campaign = campaign
	world.test_mode = false
	world.start_mission()
	world.collect(world.quest.pickup("button"))
	world.collect(world.quest.pickup("twig_frame"))
	var saved := Campaign.new()
	t.check(saved.load_campaign(campaign.path) and saved.mission.cargo == ["button", "twig_frame"], "autosave has both loads before defeat")
	world.pip.health = 0.0
	world.pip.defeated.emit()
	world.encounters.caught.emit(&"spider")
	world.encounters.spotted.emit()
	t.check(world.mishaps.down and not world.story.talking(), "a patrol cannot interrupt recovery")
	t.check(saved.load_campaign(campaign.path) and saved.mission.cargo == ["button"], "reloading during the fall cannot undo the loss")
	await tree.create_timer(1.5).timeout
	t.check(world.pip.can_move and world.pip.health == world.pip.max_health and world.quest.cargo == ["button"], "defeated and caught together drop only the last load")
	var resumed := Quest.new()
	world.add_child(resumed)
	t.check(saved.load_campaign(campaign.path), "the defeat save reloads")
	resumed.setup(saved)
	t.check(resumed.cargo == ["button"] and resumed.inventory == {"button": 4} and resumed.pickup("twig_frame") != null, "the lost frame is available to collect after reload and four buttons remain")
	world.encounters.caught.emit(&"spider")
	t.check(saved.load_campaign(campaign.path) and saved.mission.cargo.is_empty() and saved.mission.inventory.is_empty(), "a catch at full health also saves the dropped load")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(campaign.path))
	world.queue_free()
	await tree.process_frame

func _say(world, wanted: String) -> bool:
	while world.story.talking() and world.story.dialogue.options.is_empty():
		world.story.dialogue.advance()
	for i in range(world.story.dialogue.options.size()):
		if wanted in world.story.dialogue.options[i].say:
			world.story.dialogue.choose(i)
			return true
	return false

func _finish(world) -> void:
	while world.story.talking() and world.story.dialogue.options.is_empty():
		world.story.dialogue.advance()

## To the end, taking the first answer each time.
func _through(world) -> void:
	for i in range(90):
		_finish(world)
		if not world.story.talking():
			return
		world.story.dialogue.choose(0)

func _conversation(t, tree) -> void:
	var world = await _world(tree)
	var story = world.story
	var patrol = world.encounters.patrol
	var burl = patrol[0]
	var heading: float = burl.rotation.y
	var start: Vector3 = burl.global_position
	world.pip.global_position = start + burl.global_basis.z.normalized() * 2.0
	for soldier in patrol:
		soldier.set_locomotion(1.5, true)
	story.begin("patrol", "burl")
	await tree.physics_frame
	await tree.physics_frame
	t.check(burl.global_position.is_equal_approx(start) and patrol.all(func(s): return s._blend.speed == 0.0), "both patrol members stop walking during the introduction")
	t.check(-burl.global_basis.z.normalized().dot((world.pip.global_position - start).normalized()) > 0.99, "Burl turns to face Pip approaching from behind")
	story.dialogue.advance()
	t.check(burl.current_action() == &"idle", "Burl stops gesturing when Pip answers")
	story.dialogue.advance()
	story.dialogue.advance()
	t.check(burl.current_action() == &"idle" and world.pip.visual.current_action() == &"idle", "neither ant loops speech over the choice menu")
	story.dialogue.stop()
	t.check(is_equal_approx(burl.rotation.y, heading) and not world.encounters.paused, "patrol resumes with original sight direction")
	world.campaign.flags.patrol = "bluff"
	story.begin("confront")
	var onyx = world.encounters.actor("onyx")
	for i in range(12):
		if story.other == onyx or not story.dialogue.options.is_empty():
			break
		story.dialogue.advance()
	t.check(story.other == onyx and onyx.current_action() == &"talk", "Onyx speaks on his turn at the grid")
	var eye: Vector3 = story.camera.global_position
	story._process(12.0)
	story.camera._process(60.0)
	t.check(onyx.current_action() == &"idle" and eye.distance_to(story.camera.global_position) < 0.15, "holding Onyx's line settles both speaker and camera")
	story.dialogue.stop()
	world.hud.hush()
	world._record_news()
	t.check(world.campaign.journal.back().kind == "world" and world.hud._bark_time == 0.0, "colony news reaches the journal without distant Moss dialogue")
	story.begin(story.scene_for("moss"), "moss")
	t.check(world.hud.dialogue.visible and story.other == world.encounters.actor("moss"), "Moss still talks in person")
	story.dialogue.stop()
	world.queue_free()
	await tree.process_frame

func _choices(t, tree) -> void:
	var world = await _world(tree)
	var flags: Dictionary = world.campaign.flags
	world.story.begin("juniper_meet", "juniper")
	t.check(world.hud.dialogue.visible and world.hud.dialogue.speaker_name.text == "Juniper", "the dialogue box names the speaker")
	t.check(not world.pip.can_move and _say(world, "What parts do you need"), "a conversation holds Pip and takes an answer")
	_finish(world)
	t.check(world.quest.started and world.pip.can_move and world.pip.camera.current, "Juniper hands over the trolley and lets Pip go")
	world.story.begin("lisle", "lisle")
	t.check(not _say(world, "trade you a feather"), "a feather cannot be offered before it is found")
	world.story.dialogue.stop()
	world.story.begin("lisle", "lisle")
	_say(world, "owe Vale a favour")
	_finish(world)
	t.check(world.quest.has("wrap_sail") and flags.thread_price == "favour", "a favour buys the plastic wrap and is remembered")
	world.story.begin("tansy", "tansy")
	_say(world, "mind if we used it")
	_finish(world)
	t.check(world.quest.has("twig_frame") and flags.tansy == "asked", "Tansy's answer is remembered")
	world.pip.position = Vector3(-14, 0, -20)
	world.encounters.patrol[0].position = Vector3(-14, 0, -16)
	world.encounters.patrol[0].rotation.y = 0.0
	t.check(world.encounters.sees(world.pip.position), "the patrol sees what is in front of it")
	world.encounters.patrol[0].rotation.y = PI
	world.encounters.patrol[1].position = Vector3(-14, 0, -14)
	world.encounters.patrol[1].rotation.y = PI
	t.check(not world.encounters.sees(world.pip.position), "and not what is behind it")
	world.story.begin("moss_meet", "moss")
	_say(world, "west trail")
	_say(world, "Thanks")
	_finish(world)
	world.story.begin("patrol", "burl")
	t.check(_say(world, "Whoever mends"), "the promise can be quoted once Moss has told it")
	_finish(world)
	t.check(flags.patrol == "promise", "Burl lets Pip pass")
	world.collect(world.quest.pickup("spoon"))
	t.check(flags.patrol == "promise", "a spoon taken with leave is not stolen")
	world.story.begin("mint", "mint")
	_say(world, "beat you")
	_finish(world)
	for id in ["pencil", "band_drive"]:
		world.collect(world.quest.pickup(id))
	t.check(world.quest.cargo.size() == 6, "the trolley is full at six")
	world.pip.position = world.quest.pickup("bottle_cap").position
	flags.rue = "home"
	world._interact()
	_say(world, "Leave the plastic spoon here")
	t.check(world.quest.has("bottle_cap") and not world.quest.has("spoon") and world.quest.pickup("spoon") != null, "a full trolley makes Pip choose what to haul")
	t.check(world.start_build(), "the bench opens")
	world.commit_build()
	t.check(world.encounters.gathered, "the rivals gather once there is a cart")
	world.story.begin("confront")
	t.check(_say(world, "I accept"), "Ember's wager can be taken")
	t.check(_say(world, "Start the race") and world.state == "race", "the confrontation leads into the race")
	world.race.reset()
	world.end_race(3, 50.0)
	t.check(_say(world, "get them back"), "a lost wager is answered")
	t.check(world.quest.inventory.keys().all(func(id): return world.quest.left(id) == 0) and Quest.Build.validate(world.quest.design, world.quest.inventory), "Ember takes the spares and leaves the cart")
	t.check(_say(world, "Open the letter") and _say(world, "[Tell Mint]"), "Vale calls in the favour")
	_finish(world)
	t.check(flags.letter == "told" and world.campaign.colonies.relation("weaver", "trapjaw") < -20, "telling Mint turns her against Vale")
	t.check(world.hud.result.visible and flags.first_race, "the reckoning is shown")
	world.menus.on_key(KEY_E)
	t.check(world.pip.can_move and not world.hud.result.visible, "and lets Pip go")
	t.check(world.campaign.journal.any(func(e): return e.kind == "world"), "the journal has news from elsewhere")
	world.menus.on_key(KEY_J)
	t.check(world.hud.journal.visible and tree.paused, "the journal opens and holds the world")
	world.menus.on_key(KEY_J)
	world.menus.on_key(KEY_ESCAPE)
	t.check(world.hud.pause.visible and tree.paused, "Escape pauses")
	world.menus.on_key(KEY_ESCAPE)
	t.check(not world.hud.pause.visible and not tree.paused, "and resumes")
	world.queue_free()
	await tree.process_frame
	t.check(world == null or not is_instance_valid(world) or world.is_queued_for_deletion(), "world closes")

## Answer at random, many times over. No path may hang, or leave Pip stuck.
func _playthroughs(t, tree) -> void:
	var stuck: Array = []
	var world = await _world(tree)
	for game in range(60):
		var rng := RandomNumberGenerator.new()
		rng.seed = game
		world.campaign.flags.clear()
		world.quest.inventory.clear()
		world.quest.cargo.clear()
		world.quest.started = false
		world.quest.built = false
		world.quest.restock()
		var place := rng.randi_range(1, 5)
		var order := ["moss_meet", "tansy", "rue", "mint", "lisle", "patrol", "match", "moss_after"]
		for i in range(order.size() - 1, 0, -1):
			var j := rng.randi_range(0, i)
			var swap = order[i]
			order[i] = order[j]
			order[j] = swap
		if game % 3 == 0:
			world.campaign.flags.peg = true
		for scene in ["juniper_meet"] + order + ["juniper_parts", "confront", "result", "juniper_parts", "moss_after", "dock", "thistle", "evening", "evening_late", "rematch", "result", "act_one", "dock", "moss_after", "rematch"]:
			if scene == "confront":
				while world.quest.next_part(Vector3.ZERO) != null:
					world.collect(world.quest.next_part(Vector3.ZERO))
				world.quest.design = world.quest.suggestion()
				world.quest.built = true
			if scene == "result":
				world.race_day.last_place = place
				world.campaign.flags.last_place = place
				world.race_day._finish = {"best": true, "change": 0, "news": ""}
			world.state = "explore"
			world.campaign.flags.onyx_dead = game % 2 == 0 and scene not in ["confront", "patrol", "match"]
			if scene == "evening_late":
				world.campaign.flags.first_race = true
			if scene == "act_one":
				world.campaign.flags.carts_won = true
			world.story.begin(scene, {"patrol": "burl", "match": "knot", "moss_meet": "moss", "moss_after": "moss"}.get(scene, scene if world.encounters.people.has(scene) else "juniper"))
			var steps := 0
			while world.story.talking() and steps < 90:
				steps += 1
				var options: Array = world.story.dialogue.options
				if options.is_empty():
					world.story.dialogue.advance()
				else:
					world.story.dialogue.choose(rng.randi_range(0, options.size() - 1))
			if steps >= 90:
				stuck.append("%s in game %d" % [scene, game])
				world.story.dialogue.stop()
			if world.state == "race":
				world.race.reset()
				world.state = "explore"
			if world.state == "build":
				world.workshop.leave()
			world.hud.result.hide()
		if not world.quest.can_build():
			stuck.append("no cart possible in game %d" % game)
	t.check(stuck.is_empty(), "sixty random playthroughs finish %s" % [stuck])
	world.queue_free()
	await tree.process_frame

func _solid(parent: Node, at: Vector3, size: Vector3) -> StaticBody3D:
	var solid := StaticBody3D.new()
	var collider := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = size
	collider.shape = box
	solid.add_child(collider)
	solid.position = at
	parent.add_child(solid)
	return solid

func _traversal(t, tree) -> void:
	const DT := 1.0 / 60.0
	var yard := Node3D.new()
	tree.root.add_child(yard)
	_solid(yard, Vector3(0, -0.5, 0), Vector3(20, 1, 32))
	_solid(yard, Vector3(20, -0.5, 0), Vector3(10, 1, 32)).rotation.x = -0.24
	_solid(yard, Vector3(5, 1, 0), Vector3(0.4, 2, 8))
	var pip := preload("res://src/player.gd").new()
	var cart := preload("res://src/cart.gd").new()
	yard.add_child(pip)
	yard.add_child(cart)
	pip.set_physics_process(false)
	cart.set_physics_process(false)
	cart.set_process(false)
	cart.target = pip
	pip.cart_attached = true
	pip.position = Vector3(0, 0, -cart._hitch - cart.ROPE - 0.6)
	await tree.physics_frame
	await tree.physics_frame
	cart._tow(DT)
	var empty := cart._speed
	var empty_drag := pip._tow_drag
	cart.position = Vector3.ZERO
	cart._speed = 0.0
	for kind in ["button", "pencil", "thread_reel"]:
		cart.add_cargo(kind)
	cart._tow(DT)
	t.check(cart._speed < empty and pip._tow_drag > empty_drag, "cargo slows pickup and pulls back on Pip")
	cart.position = Vector3(20, 0, 0)
	pip.position = Vector3(20, -1.3, -cart._hitch - 4.3)
	cart._speed = 1.0
	for tick in range(30):
		cart._tow(DT)
	cart._draw_rope()
	var slack := cart._sag
	t.check(cart._pitch < -0.15 and cart._speed > 1.0 and pip._tow_drag == 0, "wagon coasts down the slope on slack rope")
	pip.position.z -= 3.0
	var before := cart.position
	cart._tow(DT)
	cart._draw_rope()
	t.check(cart._sag < slack and pip._tow_drag > 0 and cart.position.distance_to(before) < 0.15, "rope takes up without snapping")
	cart.position = Vector3(1, 0, 0)
	cart._slide(Vector3(7, 0, 2))
	t.check(cart.position.x <= 4.8 - cart._clearance.radius + 0.01 and cart.position.x > 3 and cart.position.z > 1.9, "swept bed slides alongside a thin fence")
	cart._slide(Vector3(0, 0, 4))
	cart._slide(Vector3(4, 0, 0))
	t.check(cart.position.x > 6, "cart clears the fence end")

	# Straight into the fence with the cart off to one side. Pip should
	# slide toward the open end without going through the post.
	pip.position = Vector3(4.4, 0, 3.4)
	pip.yaw = -PI * 0.5
	pip.set_tow_drag(0.25, Vector3.BACK)
	Input.action_press(&"move_forward")
	for tick in range(100):
		pip._move(DT)
	Input.action_release(&"move_forward")
	t.check(pip.position.z > 4.0 and pip.position.x > 5.2, "tow line guides Pip around a corner on square contact")
	pip.cart_attached = false
	pip.position = Vector3(20, 0.1, 0)
	pip.velocity = Vector3.DOWN * 2
	pip.yaw = 0
	Input.action_press(&"move_forward")
	for tick in range(30):
		pip._move(DT)
	Input.action_release(&"move_forward")
	t.check(pip.is_on_floor() and pip.position.y < -0.15, "Pip follows a descending ramp without hopping")
	pip.position = Vector3(12, 2, 0)
	pip._move(DT)
	pip._buffered = pip.JUMP_BUFFER
	pip._move(DT)
	t.check(pip.velocity.y > 0 and pip._coyote == 0, "coyote jump consumes the window after leaving a ledge")
	pip.position = Vector3(0, 0.04, 0)
	pip.velocity = Vector3.DOWN * 4
	pip._buffered = pip.JUMP_BUFFER
	pip._move(DT)
	t.check(pip.is_on_floor() and pip._squash > 0, "landing absorbs the fall")
	pip._move(DT)
	t.check(pip.velocity.y > 0 and pip._buffered == 0, "jump buffered before landing fires on contact recovery")
	yard.queue_free()
	await tree.process_frame
