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
	t.check(guide.missions().size() == 3 and guide.missions()[0].title.begins_with("01"), "gathering opens two optional jobs")
	for i in [1, 2]:
		menus.on_key(KEY_M)
		for n in i:
			menus.on_key(KEY_DOWN)
		menus.on_key(KEY_ENTER)
		var row: Dictionary = guide.missions()[i]
		var before: Dictionary = world.quest.inventory.duplicate()
		var bond: int = world.Games.points(world.campaign, row.id)
		t.check(guide.tracked() == row.id and not row.has("reward"), "track %s without previewing a prize" % row.id)
		for n in guide.JOBS[row.id].stops.size() + 2:
			guide.point()
			world.pip.position = guide.goal_at
			t.check(guide.nearest().type == "job" and world.quest.inventory == before, "visit each stop for " + row.id)
			world._interact()
			if n == 0:
				var next: Vector3 = guide.missions()[i].at
				guide.track("story")
				guide.track(row.id)
				t.check(guide.missions()[i].at == next and next != row.at, "switching missions keeps the next stop")
		t.check(guide.completed(row.id) and guide.tracked() == "story", "turn in once and resume story")
		guide.advance_job(row.id)
		t.check(world.Games.points(world.campaign, row.id) == bond + 5, "one relationship gain with " + row.id)
		if row.id == "moss":
			t.check(world.quest.has("scout_braid") and "scout_braid" not in world.quest.spares(), "Moss leaves a protected workshop part")
		else:
			t.check(world.quest.inventory == before, "Dock's favour grants no item")
		t.check(guide.nearest().type != "job", "regular dialogue restored")
	var path := "user://map_test_%d.json" % Time.get_ticks_usec()
	var loaded := Campaign.new()
	t.check(world.campaign.save_campaign(path) and loaded.load_campaign(path), "save and reload side jobs")
	var bag: Dictionary = Quest.modernise(loaded.mission).inventory
	t.check(loaded.flags.get("errand_moss") == 4 and bag.has("scout_braid") and not bag.has("dock_wrap"), "only the earned part persists")
	t.check(loaded.bonds.get("dock") == 5 and loaded.bonds.get("moss") == 5, "both friendships persist")
	DirAccess.remove_absolute(path)
	# Earlier saves could earn a Dock wrap. Keep it usable.
	world.quest.inventory.dock_wrap = 1
	world.quest.lose_spares()
	t.check(world.quest.has("scout_braid") and world.quest.has("dock_wrap"), "losing loose parts keeps earned lashings")
	world.quest.inventory.merge({"twig_frame": 1, "button": 4, "band_drive": 1})
	t.check(guide.missions()[0].title.begins_with("02") and guide.missions()[0].at == Places.BENCH, "ready to assemble at Juniper's bench")
	var build: Dictionary = world.quest.suggestion()
	build.lashing = "scout_braid"
	var silk := Assembly.stats(build)
	build.lashing = "dock_wrap"
	var wrap := Assembly.stats(build)
	t.check(silk.spring > wrap.spring and wrap.durability > silk.durability, "earned ties trade suspension for durability")
	world.quest.built = true
	t.check(guide.missions()[0].at == Places.GRID, "assembly leads to race")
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
	world.queue_free()
	await tree.process_frame
