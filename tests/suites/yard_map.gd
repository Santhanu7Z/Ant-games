extends RefCounted

const Districts = preload("res://src/environment/district_plan.gd")
const TerritoryBounds = preload("res://src/mission/territory.gd")
const Assembly = preload("res://src/vehicles/assembly.gd")
const Campaign = preload("res://src/progress.gd")
const Quest = preload("res://src/mission/quest.gd")
const Places = preload("res://src/mission/places.gd")

func run(t, tree) -> void:
	var world = load("res://world.tscn").instantiate()
	tree.root.add_child(world)
	await tree.process_frame
	var guide = world.guide
	t.check(world.hud.vitals.position.y < 80 and world.menus.mini.position.y > 500, "vitals above and compass below on the left")
	var menus = world.menus
	menus.on_key(KEY_M)
	t.check(tree.paused and menus.atlas.visible and menus.atlas.rows.size() == 1 and menus.atlas.rows[0].mark == "J", "Juniper opens the story on a paused map")
	await tree.process_frame
	t.check(not menus.atlas.is_processing() and menus.atlas.zoom == menus.atlas.LOCAL, "compass updates cannot move the open chart")
	menus.on_key(KEY_H)
	t.check(not menus.mini.visible and menus.atlas.visible, "hide the compass without closing the chart")
	menus.on_key(KEY_H)
	var atlas = menus.atlas
	var cursor := Vector2(765, 401)
	var under: Vector2 = atlas.center + (cursor - atlas._middle()) / atlas.zoom
	var wheel := InputEventMouseButton.new()
	wheel.button_index = MOUSE_BUTTON_WHEEL_UP
	wheel.pressed = true
	wheel.position = cursor
	atlas._gui_input(wheel)
	t.check(atlas.zoom > 9 and atlas._project(under).distance_to(cursor) < 0.01, "zoom holds the point under the cursor")
	menus.on_key(KEY_SPACE)
	t.check(menus.atlas.overview, "zoom out to the whole yard")
	# Invert the chart shader at the actual marker pixels, including the off-centre north edge.
	var span: Vector2 = atlas.ink.get_shader_parameter("span")
	var origin: Vector2 = atlas.ink.get_shader_parameter("origin")
	for id in Districts.TOWNS:
		var counter := Districts.counter(id)
		var site := Vector2(counter.x, counter.z)
		var pixel: Vector2 = atlas._project(site)
		var uv: Vector2 = (pixel - atlas.chart.position) / atlas.chart.size
		var ground := origin + (uv - Vector2.ONE * 0.5) * span
		t.check(atlas.chart.get_rect().has_point(pixel) and ground.distance_to(site) < 0.01, "shop matches chart at " + id)
	menus.on_key(KEY_ESCAPE)
	t.check(not tree.paused and menus.mini.is_visible_in_tree(), "return to the minimap")
	var radar = menus.mini
	radar.yaw = PI / 2
	radar.zoom = 4
	var mid: Vector2 = radar._middle()
	t.check(radar._project(radar.center + Vector2.LEFT).is_equal_approx(mid + Vector2.UP * 4), "looking west keeps west ahead of Pip")
	t.check(radar._edge(mid + Vector2(340, 340)).distance_to(mid) <= radar.RADIUS - 16, "far icons stay in the circular bezel")
	world.quest.started = true
	menus.set_paused(true)
	world.hud.pause.map_wanted.emit()
	menus.on_key(KEY_ESCAPE)
	t.check(world.hud.pause.visible and tree.paused, "map remembers pause menu")
	menus.set_paused(false)
	t.check(guide.missions().size() == 1 and guide.missions()[0].title.begins_with("01"), "gathering opens no side jobs")
	t.check(not guide.available("moss") and not guide.available("ezra"), "hidden offers before the win")
	world.quest.inventory.scout_braid = 1
	# Earlier saves could earn a Dock wrap. Keep it usable.
	world.quest.inventory.dock_wrap = 1
	world.quest.lose_spares()
	t.check(world.quest.has("scout_braid") and world.quest.has("dock_wrap"), "losing loose parts keeps earned lashings")
	world.quest.inventory.merge({"twig_frame": 1, "button": 4, "band_drive": 1})
	t.check(guide.missions()[0].title.begins_with("01") and guide.missions()[0].at == Places.BENCH, "ready to assemble at Juniper's bench")
	var build: Dictionary = world.quest.suggestion()
	build.lashing = "scout_braid"
	var silk := Assembly.stats(build)
	build.lashing = "dock_wrap"
	var wrap := Assembly.stats(build)
	t.check(silk.spring > wrap.spring and wrap.durability > silk.durability, "earned ties trade suspension for durability")
	world.quest.built = true
	t.check(guide.missions()[0].title.begins_with("02") and guide.missions()[0].at == Places.GRID, "assembly leads to race")
	var stock_before: Dictionary = world.quest.inventory.duplicate(true)
	t.check(Districts.TOWNS.size() == 6, "five ant settlements and the apiary")
	for id in Districts.TOWNS:
		var approach := Districts.counter(id) + Vector3.BACK * 1.6
		t.check(TerritoryBounds.walkable(approach) and Districts.nearby(approach, 2.4) == id, "accessible shop " + id)
		t.check(Districts.nearby(Districts.square(id), 2.4) == "", "open plaza " + id)
		world.pip.position = approach
		world.encounters.visit_market(id)
		var tailor = world.encounters.actor("host_leafcutter")
		if id == "leafcutter":
			t.check(tailor != null and tailor.role == "sorrel" and tailor.has_clip(&"carry"), "Sorrel can work at the Cutting Table")
			var hand = tailor.hand("l")
			await tree.process_frame
			var start: Vector3 = hand.global_position
			for frame in 12:
				await tree.process_frame
			t.check(hand.global_position.is_finite() and hand.global_position.distance_to(start) > 0.00001, "Sorrel moves the bobbin during the working pose")
		else:
			t.check(tailor == null, "Sorrel leaves the active cast at " + id)
		world._interact()
		var talk = world.story.dialogue
		t.check(talk.active and talk.scene_id == "market_" + id and talk.options.size() == 3, "market conversation " + id)
		if talk.options.size() == 3:
			talk.choose(0)
			talk.advance()
		t.check(not talk.active and world.quest.inventory == stock_before, "visit leaves inventory alone " + id)
	t.check(not TerritoryBounds.walkable(Vector3(0, 0, -381)) and not TerritoryBounds.walkable(Vector3(621, 0, 0)), "patio and far fence remain closed")
	world.campaign.flags.first_race = true
	world.campaign.races = 1
	world.campaign.land = 1
	var celebration := []
	world.story.dialogue.line.connect(func(step, words, _opts):
		if step.get("who") == "moss" and "Oak" in words:
			celebration.append(words))
	world.end_race(1, 162.0)
	world.story.skip()
	world.menus.on_key(KEY_E)
	t.check(celebration.size() == 1 and world.campaign.wins == 1, "first win invites Pip to the Oak")
	world.quest.inventory.erase("scout_braid")
	var flags: Dictionary = world.campaign.flags
	var moss: Vector3 = world.encounters.people.moss.position
	t.check(moss.distance_to(Districts.square("leafcutter")) < 6 and guide.available("moss"), "Moss waits at Oak Commons")
	guide.track("moss")
	t.check(guide.current() == "" and guide.missions().size() == 2, "routing to Moss does not accept the job")
	world.pip.position = moss + Vector3.BACK
	world._interact()
	world.story.skip()
	world.story.dialogue.choose(1)
	t.check(guide.current() == "", "declining keeps the offer open")
	world._interact()
	world.story.skip()
	world.story.dialogue.choose(0)
	guide.track("story")
	t.check(guide.current() == "moss" and guide.tracked() == "moss" and guide.missions().size() == 1, "delivery locks other missions")
	t.check(guide.missions()[0].mark == "M" and guide.missions()[0].at == Districts.counter("bee"), "M follows the delivery until Ezra unlocks")
	t.check(not world.start_race() and not world.start_build(), "no competing race or workshop while delivering")
	world.mishaps.on_defeated()
	t.check(guide.current() == "" and world.campaign.marks == 0 and "Mission lost" in world.campaign.journal.back().text, "death clears job and pays nothing")
	await tree.create_timer(1.5).timeout
	world.pip.position = moss + Vector3.BACK
	world._interact()
	world.story.skip()
	world.story.dialogue.choose(0)
	world.pip.position = Districts.counter("bee") + Vector3.BACK * 1.7
	world._interact()
	world.story.skip()
	t.check(flags.get("met_ezra", false) and not guide.available("ezra") and guide.missions()[0].at == moss, "Ezra signs but waits for Moss's turn-in")
	var path := "user://map_test_%d.json" % Time.get_ticks_usec()
	var loaded := Campaign.new()
	t.check(world.campaign.save_campaign(path) and loaded.load_campaign(path) and loaded.flags.get("job_step") == 2, "save preserves signed receipt")
	world.pip.position = moss + Vector3.BACK
	world._interact()
	world.story.skip()
	guide.advance_job("moss")
	t.check(guide.completed("moss") and world.campaign.marks == 25 and world.campaign.bonds.get("moss") == 5 and world.quest.has("scout_braid"), "receipt pays once and earns Moss's trust")
	t.check(guide.available("ezra") and not guide.available("moss") and guide.missions()[1].mark == "E", "only Ezra opens next")
	world.pip.position = Districts.counter("bee") + Vector3.BACK * 1.7
	world._interact()
	world.story.skip()
	world.story.dialogue.choose(0)
	world.pip.position = world.encounters.people.juniper.position + Vector3.BACK
	world._interact()
	world.story.skip()
	world.pip.position = Districts.counter("bee") + Vector3.BACK * 1.7
	world._interact()
	world.story.skip()
	t.check(guide.completed("ezra") and world.campaign.marks == 60 and guide.missions().size() == 1, "sealed cuff delivered and E retired")
	t.check(world.campaign.save_campaign(path) and loaded.load_campaign(path) and loaded.marks == 60 and loaded.flags.get("paid_ezra", false), "pay and completion persist")
	DirAccess.remove_absolute(path)
	t.check(guide.fail().begins_with("Mission lost") and guide.missions()[0].mark == "J", "story loss points to Juniper to retry")
	world.pip.position = world.encounters.people.juniper.position + Vector3.BACK
	world._interact()
	t.check(not flags.has("retry_story") and guide.missions()[0].mark == "R", "Juniper resumes the plot objective")
	flags.carts_won = true
	world.campaign.land = 3
	t.check(guide.missions().is_empty(), "no completed or unmet contacts marked")
	menus.on_key(KEY_M)
	menus.atlas.handle_key(KEY_DOWN)
	menus.atlas.handle_key(KEY_ENTER)
	menus.on_key(KEY_ESCAPE)
	world.pip.position = world.encounters.people.dock.position + Vector3.BACK
	world._interact()
	world.story.skip()
	t.check(guide.available("dock"), "meeting Dock unlocks Water Marks after three plots")
	world._interact()
	world.story.skip()
	world.story.dialogue.choose(0)
	world.pip.position = guide.missions()[0].at
	world._interact()
	world.pip.position = world.encounters.people.dock.position + Vector3.BACK
	world._interact()
	world.story.skip()
	t.check(guide.completed("dock") and world.campaign.marks == 75 and guide.missions().is_empty(), "Dock pays once and leaves the map")
	world.queue_free()
	await tree.process_frame
