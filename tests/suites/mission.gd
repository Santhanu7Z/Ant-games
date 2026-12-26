extends RefCounted
## Story data, choices and consequences, politics, saves, and the interface.
const Campaign = preload("res://src/progress.gd")
const Colonies = preload("res://src/mission/colonies.gd")
const Dialogue = preload("res://src/mission/dialogue.gd")
const Places = preload("res://src/mission/places.gd")
const Story = preload("res://src/mission/story.gd")
const Quest = preload("res://src/mission/quest.gd")
const Finds = preload("res://src/mission/finds.gd")
const Territory = preload("res://src/mission/territory.gd")

func run(t, tree) -> void:
	_story_data(t)
	_politics(t)
	_saves(t)
	await _defeat(t, tree)
	await _homecoming(t, tree)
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
	third.after_race(["leafcutter", "fire", "weaver", "trapjaw", "carpenter"])
	t.check(third.relation("leafcutter", "fire") < -45 and third.holdings.carpenter == 7, "a win costs the loser ground and sours second place")
	third.after_race(["fire", "carpenter", "weaver", "trapjaw", "leafcutter"])
	t.check(third.holdings.fire == 10, "whoever wins takes the Commons' plot")
	t.check(Territory.allowed(Vector3.ZERO, 1) and not Territory.allowed(Vector3(33, 0, 0), 3) and Territory.allowed(Vector3(33, 0, 0), 4), "borders follow plots")

func _saves(t) -> void:
	var path := "user://mission_test_%d.json" % Time.get_ticks_usec()
	var campaign = Campaign.new()
	campaign.apply_result(1)
	campaign.flags.rue = "home"
	campaign.note("A note.")
	campaign.colonies.shift("fire", "weaver", 11)
	campaign.mission = {"started": true, "built": true, "inventory": {"Twig": 1}, "cargo": [], "design": {}}
	t.check(campaign.save_campaign(path), "version 2 writes")
	var again = Campaign.new()
	t.check(again.load_campaign(path) and again.land == 4 and again.wins == 1 and again.xp == 35, "version 2 keeps results")
	t.check(again.flags.rue == "home" and again.journal.size() == 1 and again.colonies.relation("fire", "weaver") == -14 and again.mission.started, "version 2 keeps choices, journal, relations and mission")
	var file := FileAccess.open(path, FileAccess.WRITE)
	file.store_string('{"version":1,"land":5,"races":4,"wins":3,"xp":115}')
	file.close()
	var old = Campaign.new()
	t.check(old.load_campaign(path) and old.land == 5 and old.races == 4 and old.wins == 3 and old.xp == 115, "version 1 still loads")
	t.check(old.flags.get("first_race", false) and old.colonies.relation("fire", "trapjaw") == -70, "version 1 gains the new fields")
	file = FileAccess.open(path, FileAccess.WRITE)
	file.store_string('{"version":9,"land":9}')
	file.close()
	t.check(not Campaign.new().load_campaign(path), "a save from the future is left alone")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	var from_slots: Dictionary = Quest.modernise({"started": true, "built": true, "inventory": {"Twig": 1, "Button": 1, "Thread": 1.0, "Junk": 4}, "cargo": ["Button"], "design": {"chassis": "Twig", "wheels": "Button", "propulsion": "Thread"}})
	t.check(from_slots.inventory == {"twig_frame": 1, "button": 4, "thread_reel": 1} and from_slots.cargo == ["button"], "a save from the three-slot workshop keeps its parts")
	t.check(Quest.Build.validate(from_slots.design, from_slots.inventory), "and its cart still races")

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

## The wager is cleared on the result screen. What happened to the workers
## must still reach Juniper, including after a restart.
func _homecoming(t, tree) -> void:
	var world = await _world(tree)
	var campaign := TestCampaign.new()
	world.campaign = campaign
	world.quest.campaign = campaign
	world.test_mode = false
	world.start_mission()
	campaign.flags.stake = "captives"
	world.end_race(1, 44.2)
	_finish(world)
	world.menus.on_key(KEY_E)
	var saved := Campaign.new()
	t.check(saved.load_campaign(campaign.path) and saved.flags.get("captives_home", false) and not saved.flags.has("stake"), "the race saves the rescue and clears the wager")
	world.test_mode = true
	world.campaign = saved
	world.quest.campaign = saved
	t.check(world.story.flag("last_place=1"), "the winning place still matches story conditions after JSON reload")
	var lines := []
	world.story.dialogue.line.connect(func(_step, words, _options): lines.append(words))
	world.story.begin("juniper_parts", "juniper")
	_finish(world)
	t.check(lines.any(func(words): return "seven are home" in words), "Juniper reports the workers' return after reload")
	t.check(lines.any(func(words): return "east trail" in words), "Juniper points the winner to the newly opened trail")
	lines.clear()
	world.end_race(1, 43.1)
	_finish(world)
	world.menus.on_key(KEY_E)
	world.story.begin("juniper_parts", "juniper")
	_finish(world)
	t.check(not lines.any(func(words): return "seven are home" in words), "a rematch does not bring the same workers home twice")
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

func _choices(t, tree) -> void:
	var world = await _world(tree)
	var flags: Dictionary = world.campaign.flags
	world.story.begin("juniper_meet", "juniper")
	t.check(world.hud.dialogue.visible and world.hud.dialogue.speaker_name.text == "Juniper", "the dialogue box names the speaker")
	t.check(not world.pip.can_move and _say(world, "What do you need"), "a conversation holds Pip and takes an answer")
	_finish(world)
	t.check(world.quest.started and world.pip.can_move and world.pip.camera.current, "Juniper hands over the trolley and lets Pip go")
	world.story.begin("lisle", "lisle")
	t.check(not _say(world, "a feather, for the wrap"), "a feather cannot be offered before it is found")
	world.story.dialogue.stop()
	world.story.begin("lisle", "lisle")
	_say(world, "owe Vale")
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
	t.check(_say(world, "mends it"), "the promise can be quoted once Moss has told it")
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
	t.check(_say(world, "All seven"), "Ember's wager can be taken")
	t.check(_say(world, "Take your place") and world.state == "race", "the confrontation leads into the race")
	world.race.reset()
	world.end_race(3, 50.0)
	t.check(_say(world, "race for them again"), "a lost wager is answered")
	t.check(world.quest.inventory.keys().all(func(id): return world.quest.left(id) == 0) and world.quest.built and Quest.Build.validate(world.quest.design, world.quest.inventory), "Ember takes the spares and leaves the cart")
	t.check(_say(world, "Open it") and _say(world, "Mint. You need"), "Vale calls in the favour")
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
		for scene in ["juniper_meet"] + order + ["juniper_parts", "confront", "result", "juniper_parts", "moss_after", "rematch"]:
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
			world.hud.result.hide()
		if not world.quest.can_build():
			stuck.append("no cart possible in game %d" % game)
	t.check(stuck.is_empty(), "sixty random playthroughs finish %s" % [stuck])
	world.queue_free()
	await tree.process_frame
