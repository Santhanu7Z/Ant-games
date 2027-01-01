extends Node3D
## Coordinates the game: which state it is in, and who has the stage. The work
## is done by the scripts in src/mission/ (quest, story, encounters, territory)
## and src/ui/. States: intro, explore, build, race. A conversation, the result
## card, the journal and the pause menu all sit on top of a state.
const Player = preload("res://src/player.gd")
const Yard = preload("res://src/yard.gd")
const Cart = preload("res://src/cart.gd")
const Build = preload("res://src/build_design.gd")
const Race = preload("res://src/race.gd")
const Campaign = preload("res://src/progress.gd")
const Cinematic = preload("res://src/cinematic.gd")
const Colonies = preload("res://src/mission/colonies.gd")
const Workshop = preload("res://src/mission/workshop.gd")
const RaceDay = preload("res://src/mission/race_day.gd")
const Menus = preload("res://src/ui/menus.gd")
const Gamepad = preload("res://src/mission/gamepad.gd")
const Guide = preload("res://src/mission/guide.gd")
const Mishaps = preload("res://src/mission/mishaps.gd")
const Audio = preload("res://src/audio/audio.gd")
const Places = preload("res://src/mission/places.gd")
const Territory = preload("res://src/mission/territory.gd")
const Quest = preload("res://src/mission/quest.gd")
const Story = preload("res://src/mission/story.gd")
const Encounters = preload("res://src/mission/encounters.gd")
const Props = preload("res://src/mission/props.gd")
const ScentTrail = preload("res://src/mission/scent_trail.gd")
const Hud = preload("res://src/ui/hud.gd")
const Finds = preload("res://src/mission/finds.gd")
const Settings = preload("res://src/ui/settings.gd")
const HOME := Places.HOME
const BENCH := Places.BENCH
const GRID := Places.GRID
const REACH: float = 2.4
## The tow rope holds the trolley further off than arm's length.
const TROLLEY_REACH: float = 8.0
## Seconds of walking about between one quarrel among the rivals and the next.
const NEWS_EVERY: float = 170.0
const MENU := "res://menu.tscn"
const Evening = preload("res://src/mission/evening.gd")
const Saves = preload("res://src/saves.gd")
const GameOver = preload("res://src/ui/game_over.gd")
const Breath = preload("res://src/breath.gd")
const Loading = preload("res://src/ui/loading.gd")
const Report = preload("res://src/report.gd")
const Rehearsal = preload("res://src/rehearsal.gd")
const WarmUp = preload("res://src/warm_up.gd")
const Effects = preload("res://src/combat/effects.gd")
const Dust = preload("res://src/vehicles/race_dust.gd")
const Creature = preload("res://src/combat/creature_model.gd")
## Set by the main menu before the world loads: "new", "load", or "" when the
## world scene is run directly.
const Games = preload("res://src/mission/games.gd")
static var initial_difficulty := 1
static var boot: String = ""
## The save Load Game chose. Play from it writes to the usual save.
static var load_path: String = ""

var yard
var pip
var trolley
var race
var cinematic
var quest
var story
var encounters
var props
var scent
var hud
var settings := Settings.new()
var campaign = Campaign.new()
var board = preload("res://src/mission/games_board.gd").new()
var state: String = "intro"
var test_mode: bool = false
## All built; behind a loading screen, open() is then waited for.
var prepared: bool = false
var last_legal_position: Vector3 = HOME

var workshop := Workshop.new()
var ride := preload("res://src/mission/yard_drive.gd").new()
var race_day := RaceDay.new()
var guide := Guide.new()
var mishaps := Mishaps.new()
var menus := Menus.new()
var gamepad := Gamepad.new()
var evening := Evening.new()

var pickups: Array[Node3D]:
	get: return quest.pickups
var design: Dictionary:
	get: return quest.design
var inventory: Dictionary:
	get: return quest.inventory
var mission_started: bool:
	get: return quest.started
var built: bool:
	get: return quest.built

var _pending: Node3D
var _news: float = 60.0
var _music: StringName = &""
var _border: float = 0.0

func _ready() -> void:
	test_mode = "--ant-game-test" in OS.get_cmdline_user_args()
	if not test_mode:
		if boot == "new":
			campaign.difficulty = initial_difficulty
		else:
			campaign.load_campaign(load_path if boot == "load" and load_path != "" else Campaign.SAVE_PATH)
		settings.load_settings()
	yard = Yard.new()
	if "quality" in yard and not test_mode:
		yard.quality = settings.resolved(settings.values.quality)
	await Breath.add(self, yard)
	if Breath.due():
		await Breath.next(self)
	pip = Player.new()
	pip.can_move = false
	add_child(pip)
	pip.position = HOME
	quest = Quest.new()
	add_child(quest)
	quest.setup(campaign)
	for item in quest.pickups:
		item.position.y = ground(item.position)
	trolley = Cart.new()
	if "kit" in yard:
		trolley.contacts = yard.kit.contacts
	trolley.follow_enabled = false
	trolley.visible = quest.started
	add_child(trolley)
	trolley.position = _on_ground(HOME + Vector3.BACK * 7.0 if quest.started and quest.hitched else Vector3(8, 0, 1.5))
	props = Props.new()
	add_child(props)
	props.setup(ground, yard.get("workshop") != true)
	if Breath.due():
		await Breath.next(self)
	Report.note("race course")
	race = Race.new()
	await Breath.add(self, race)
	Breath.reach(0.56)
	race.finished.connect(end_race)
	scent = ScentTrail.new()
	add_child(scent)
	cinematic = Cinematic.new()
	add_child(cinematic)
	cinematic.completed.connect(_start_explore)
	if Breath.due():
		await Breath.next(self)
	Report.note("colony")
	story = Story.new()
	add_child(story)
	encounters = Encounters.new()
	add_child(encounters)
	hud = Hud.new()
	add_child(hud)
	story.setup(self)
	for part in [board, ride, workshop, race_day, guide, mishaps, menus, gamepad, evening]:
		add_child(part)
		part.setup(self)
	if Breath.due():
		await Breath.next(self)
	Report.note("creatures")
	encounters.setup(pip, ground, story.dialogue.holds)
	Games.tune(self)
	Breath.reach(0.62)
	if Breath.due():
		await Breath.next(self)
	_connect_parts()
	if not test_mode:
		WarmUp.show(self, _warm_up)
	props.peg.visible = not story.flag("peg")
	if quest.started:
		if quest.hitched:
			_hitch()
		else:
			_park()
	var film: bool = not (test_mode or boot == "load" or "--skip-intro" in OS.get_cmdline_user_args())
	if film:
		_set_hud_visible(false)
		encounters.show_all(false)
		Input.mouse_mode = Input.MOUSE_MODE_HIDDEN
	if Breath.on:
		await _prepare(film)
	elif film:
		cinematic.begin()
	if not test_mode:
		var steady := preload("res://src/steady.gd").new()
		steady.settings = settings
		add_child(steady)
	prepared = true
	if not film and not Breath.on:
		_start_explore()

## Behind the loading screen: everything built, and drawn once. open() then starts the game.
func _prepare(film: bool) -> void:
	var rehearsal := Rehearsal.new(self)
	if Loading.careful:
		# Only the first picture, for graphics that share the computer's memory.
		if film:
			Report.note("film")
			await cinematic.begin()
		Report.note("first drawing")
		rehearsal.open()
		await rehearsal.next(cinematic if film else null)
	else:
		rehearsal.open()
		Report.note(Report.REHEARSAL)
		await rehearsal.play(0.62, 0.80)
		if film:
			await cinematic.begin()
			await rehearsal.film(cinematic, 0.86, 1.0)
	Breath.reach(1.0)
	rehearsal.close()

func open() -> void:
	if cinematic.running:
		cinematic.roll()
	else:
		_start_explore()

## Fight and race effects, and the creatures, before they are first needed.
func _warm_up(stage: Node3D) -> void:
	var body := Node3D.new()
	stage.add_child(body)
	Effects.swing(body, Vector3.FORWARD, {"side": 1.0, "power": 1.0, "tilt": 0.0, "land": 0.0})
	Effects.chips(body, Vector3.ZERO, 1.0)
	Effects.tell(body, Vector3.ZERO, 1.0)
	var puff := MeshInstance3D.new()
	puff.mesh = Dust.puff()
	stage.add_child(puff)
	for entry in Places.HAZARDS:
		var creature := Creature.new()
		creature.species = entry.species
		stage.add_child(creature)

func _connect_parts() -> void:
	encounters.spotted.connect(_on_spotted)
	encounters.caught.connect(mishaps.on_caught)
	encounters.slain.connect(mishaps.on_slain)
	pip.health_changed.connect(hud.set_health)
	pip.stamina_changed.connect(hud.set_stamina)
	pip.defeated.connect(mishaps.on_defeated)
	if pip.has_signal("levelled_up"):
		pip.levelled_up.connect(func(_level, _abilities): hud.say("Pip", "I think I'm getting better at this."))
	_share_experience()
	hud.key_pressed.connect(menus.on_key)
	hud.dialogue.advanced.connect(story.dialogue.advance)
	hud.dialogue.chosen.connect(story.dialogue.choose)
	hud.pause.settings = settings
	hud.pause.show_quality = "quality" in yard
	hud.pause.campaign = campaign
	hud.pause.difficulty_changed.connect(func():
		Games.tune(self)
		_save())
	hud.pause.saves_wanted.connect(menus.open_saves)
	hud.pause.build()
	hud.pause.resumed.connect(menus.set_paused.bind(false))
	hud.pause.map_wanted.connect(menus.open_map)
	hud.pause.journal_wanted.connect(menus.open_journal)
	hud.pause.quit_wanted.connect(func():
		_save()
		get_tree().quit())
	settings.changed.connect(func():
		settings.apply(pip, yard, cinematic)
		if not test_mode:
			settings.save_settings())
	settings.apply(pip, null, cinematic)

## Height of the walkable ground, once the yard has any.
func ground(at: Vector3) -> float:
	return yard.ground_height(at.x, at.z) if yard.has_method("ground_height") else 0.0

func _on_ground(at: Vector3) -> Vector3:
	return Vector3(at.x, ground(at), at.z)

func _set_hud_visible(value: bool) -> void:
	hud.visible = value

func _refresh_hud() -> void:
	hud.explore.visible = state in ["explore", "drive"] and not get_tree().paused and not story.talking() and not hud.result.visible
	show_cargo()

func show_cargo() -> void:
	hud.trolley.visible = quest.started and not quest.built
	hud.set_cargo(quest.cargo)
	trolley.clear_cargo()
	for kind in quest.cargo:
		trolley.add_cargo(str(kind))

func _capture_mouse(value: bool) -> void:
	if DisplayServer.get_name() != "headless" and not test_mode:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED if value else Input.MOUSE_MODE_VISIBLE

func _play(id: StringName) -> void:
	if _music != id:
		_music = id
		Audio.music(id)

func can_save_slot() -> bool:
	return state == "explore" and pip.can_move and pip.is_on_floor() and not story.talking() and not mishaps.down and not hud.result.visible and campaign.land > 0

func save_slot(path: String) -> bool:
	if test_mode or not can_save_slot() or path.is_empty():
		return false
	quest.store()
	var preview: String = menus.preview if get_tree().paused else Saves.snapshot(get_viewport())
	var details := {"health": pip.health, "stamina": pip.stamina, "facing": pip.visual.rotation.y}
	if trolley.follow_enabled:
		var at: Vector3 = trolley.position
		details.tow = [at.x, at.y, at.z, trolley.rotation.y]
	return Saves.write_slot(campaign, path, preview, pip.position, details)

func quick_save() -> bool:
	return save_slot(Saves.quick_target())

func load_slot(path: String) -> void:
	if test_mode:
		return
	boot = "load"
	load_path = path
	Loading.enter(get_tree(), "res://world.tscn")

func _save() -> void:
	# A fallen colony is never written: Load Game returns to the last save before it.
	if not test_mode and campaign.land > 0:
		quest.store()
		if can_save_slot():
			campaign.mission.preview = menus.preview if get_tree().paused else Saves.snapshot(get_viewport())
		campaign.save_campaign()

# --- Exploring ---------------------------------------------------------------

## A save to come back to, taken before anything about the race is decided.
func _checkpoint() -> void:
	if not test_mode and campaign.land > 0:
		quest.store()
		campaign.mission.preview = Saves.snapshot(get_viewport())
		Saves.checkpoint(campaign)

# A day takes 24 minutes of active play. Story shots borrow the light rig.
var _sun_interval := 0.0

func _daylight(delta: float) -> void:
	if not prepared or cinematic.running or evening.on or story.talking() or hud.result.visible or state not in ["explore", "drive", "race"]:
		return
	campaign.hour = fposmod(campaign.hour + delta / 60.0, 24.0)
	_sun_interval -= delta
	if _sun_interval <= 0.0:
		_sun_interval = 0.1
		_set_hour()

func _set_hour() -> void:
	var sky = yard.parts.get("atmosphere")
	if sky != null and sky.has_method("set_hour"):
		sky.set_hour(campaign.hour)
		if state == "race" and is_instance_valid(race.camera):
			race_day.sync_lighting(sky.environment, race.camera.environment)

func _start_explore() -> void:
	var at = campaign.mission.get("resume_at")
	if boot == "load" and at is Array and at.size() == 3 and at.all(Campaign._number):
		var spot := Vector3(at[0], at[1], at[2])
		if spot.is_finite() and _allowed(spot) and spot.y >= -5 and spot.y <= 500:
			# Keep raised surfaces such as the oak stairs and lily pads.
			_put_pip(spot)
			pip.position.y = maxf(pip.position.y, spot.y)
			last_legal_position = pip.position
			_restore_travel(campaign.mission.get("travel"))
	_set_hour()
	state = "explore"
	encounters.show_all(true)
	encounters.gather(quest.built)
	pip.can_move = true
	pip.camera.make_current()
	_capture_mouse(true)
	_set_hud_visible(true)
	_refresh_hud()
	_play(&"explore")
	Audio.ambience(&"garden")

func _restore_travel(details: Variant) -> void:
	if not details is Dictionary:
		return
	if Campaign._number(details.get("health")):
		pip.health = clampf(details.health, 1.0, pip.max_health)
		pip.health_changed.emit(pip.health, pip.max_health)
	if Campaign._number(details.get("stamina")):
		pip.stamina = clampf(details.stamina, 0.0, pip.max_stamina)
		pip.stamina_changed.emit(pip.stamina, pip.max_stamina)
	if Campaign._number(details.get("facing")):
		pip.visual.rotation.y = wrapf(details.facing, -PI, PI)
	var tow = details.get("tow")
	if trolley.follow_enabled and tow is Array and tow.size() == 4 and tow.all(Campaign._number):
		var at := Vector3(tow[0], tow[1], tow[2])
		if at.is_finite() and _allowed(at) and at.distance_to(pip.position) < 20.0:
			trolley.position = at
			trolley.rotation.y = wrapf(tow[3], -PI, PI)

func _hitch() -> void:
	trolley.show()
	quest.hitched = true
	quest.parked = []
	trolley.target = pip
	trolley.follow_enabled = true
	pip.cart_attached = true
	if quest.built:
		trolley.set_design(quest.design)

## Put a saved, unhitched trolley back where it was left.
func _park() -> void:
	if quest.parked.size() == 2:
		trolley.position = _on_ground(Vector3(quest.parked[0], 0, quest.parked[1]))
	if quest.built:
		trolley.set_design(quest.design)

func trolley_in_reach() -> bool:
	return _flat(pip.position, trolley.global_position) <= TROLLEY_REACH

## Leave the trolley where it stands, or take it up again when beside it.
func toggle_trolley() -> bool:
	if state != "explore" or not quest.started or story.talking():
		return false
	if quest.hitched:
		quest.hitched = false
		quest.parked = [trolley.position.x, trolley.position.z]
		trolley.follow_enabled = false
		pip.cart_attached = false
	elif trolley_in_reach():
		_hitch()
	else:
		hud.say("Pip", "My trolley's back where I left it.")
		return false
	Audio.sfx(&"hitch", trolley.global_position, 0.0, 1.1 if quest.hitched else 0.78)
	_save()
	return true

func start_mission() -> void:
	if quest.started:
		return
	quest.started = true
	campaign.note("The first cart race of the Ant Games is today. If we lose it, the fire ants take some of our land. Juniper needs me to find parts for the cart: a base, wheels, and something to make it move.")
	_hitch()
	_refresh_hud()

func collect(item: Node3D) -> bool:
	if not quest.started or not is_instance_valid(item) or item not in quest.pickups:
		return false
	if not campaign.region_open(int(item.get_meta("land_required"))):
		hud.say("Pip", "I can't take that. It's on another colony's land.")
		return false
	if not quest.hitched and not trolley_in_reach():
		hud.say("Pip", "I need the trolley to carry that.")
		return false
	var kind := str(item.get_meta("part"))
	quest.pickups.erase(item)
	item.queue_free()
	quest.add(kind)
	show_cargo()
	Audio.sfx(&"honey" if kind == "honey" else &"pickup", item.global_position)
	Audio.sfx(&"cargo", trolley.global_position, 3.0, 1.0 / sqrt(trolley.load_mass()))
	if kind == "spoon" and not story.flag("patrol"):
		campaign.flags.patrol = "sneaked"
		campaign.note("Took a plastic spoon from the west trail while the carpenters weren't looking.")
	hud.say("Pip", Places.part(kind).get("find", ""))
	encounters.refresh()
	_save()
	return true

func _interact() -> void:
	var entry := guide.nearest()
	match str(entry.get("type", "")):
		"market":
			encounters.visit_market(entry.id)
			story.begin("market_" + entry.id, "host_" + entry.id)
		"job": guide.talk_job(entry.id)
		"tunnel":
			board.open()
			if state == "games":
				board.start(false)
		"retry":
			campaign.flags.erase("retry_story")
			hud.say("Juniper", "Ready for another try? We can carry on from here.")
			_save()
		"pickup":
			if not quest.started:
				hud.say("Pip", "I can't carry that by myself. I'll ask Juniper.")
			elif quest.cargo.size() >= Quest.CAPACITY:
				_pending = entry.node
				story.begin("full_trolley", "", {"found": Finds.load_name(entry.node.get_meta("part"))})
			elif entry.has("scene"):
				story.begin(entry.scene, entry.with)
			else:
				collect(entry.node)
		"person":
			if entry.id == "thistle" and guide.busy():
				return
			if entry.id == "thistle" and story.flag("carts_won"):
				board.open()
			else:
				story.begin(story.scene_for(entry.id), entry.id)
		"drive":
			ride.mount()
		"trolley":
			toggle_trolley()
		"bench":
			if story.rebuilding() and not story.flag("evening_told"):
				story.begin("evening")
			else:
				start_build()
		"race":
			if guide.busy():
				return
			if story.flag("carts_won"):
				board.open()
			else:
				_checkpoint()
				story.begin(story.grid_scene())
		"peg":
			campaign.flags.peg = true
			props.peg.hide()
			story.begin("peg_found")

## Named actions a conversation can ask for.
func story_call(action: String) -> void:
	match action:
		"start_mission": start_mission()
		"start_race": start_race()
		"scent": guide.breathe()
		"escort":
			encounters.escort()
			pip.position = _on_ground(Places.PATROL_EXIT)
			if quest.hitched:
				trolley.position = pip.position + Vector3(0.6, 0, 7.0)
			hud.blink()
		"swap_cargo":
			var kind := str(story.dialogue.values.part)
			var at := _pending.position
			quest.remove(kind)
			collect(_pending)
			quest.place(kind, at)
		"lose_spares":
			quest.lose_spares()

func enter_conversation(other: Node3D) -> void:
	pip.can_move = false
	pip.velocity = Vector3.ZERO
	encounters.set_paused(true)
	scent.visible = false
	hud.explore.hide()
	hud.hush()
	_capture_mouse(false)
	if other != null and _flat(pip.position, other.global_position) < 1.5:
		var away: Vector3 = (pip.position - other.global_position) * Vector3(1, 0, 1)
		pip.position = _on_ground(other.global_position + (away.normalized() if away.length() > 0.05 else Vector3.BACK) * 1.5)
	if other != null:
		face_pip(other.global_position)

func leave_conversation(scene: String) -> void:
	if scene == "dock":
		campaign.flags.met_dock = true
	campaign.award("knot" if scene == "match" else scene.get_slice("_", 0), 3)
	encounters.refresh()
	_save()
	if state != "explore":
		return
	pip.camera.make_current()
	if scene == "result":
		race_day.reckon()
		return
	evening.lift()
	_resume()
	match scene:
		"evening":
			start_build()
		"evening_late":
			hud.blink()
		"act_one":
			hud.blink()
			encounters.set_paused(true)
			pip.can_move = false
			hud.explore.hide()
			hud.result.close_act(campaign.land)

func _resume() -> void:
	encounters.gather(quest.built)
	encounters.set_paused(false)
	pip.can_move = true
	_capture_mouse(true)
	_refresh_hud()

func face_pip(at: Vector3) -> void:
	var line: Vector3 = at - pip.global_position
	pip.visual.rotation.y = atan2(-line.x, -line.z)

func _on_spotted() -> void:
	if mishaps.down:
		return
	if state == "explore" and quest.started and not story.talking() and not hud.result.visible and not story.flag("patrol"):
		Audio.sfx(&"horn", encounters.people.burl.global_position)
		story.begin("patrol", "burl")

func _share_experience() -> void:
	if pip.has_method("apply_xp"):
		pip.apply_xp(campaign.xp)

func _put_pip(at: Vector3) -> void:
	pip.position = _on_ground(at)
	pip.velocity = Vector3.ZERO
	last_legal_position = pip.position
	if trolley.follow_enabled:
		trolley.position = _on_ground(at + Vector3(0, 0, 7.0))

# --- The bench and the race ----------------------------------------------------

func start_build() -> bool:
	if guide.busy():
		return false
	if not quest.hitched and not quest.cargo.is_empty() and _flat(trolley.position, BENCH) > TROLLEY_REACH:
		hud.say("Pip", "The loads are still on my trolley. I should bring it to the bench.")
		return false
	return workshop.open()

func cycle_slot(slot_index: int) -> void:
	workshop.cycle(slot_index)

func commit_build() -> bool:
	return workshop.commit()

func start_race() -> bool:
	if not quest.hitched and not trolley_in_reach():
		hud.say("Pip", "I can't race without my cart. I left it behind.")
		return false
	return race_day.start()

## Every plot is gone. The screen offers only the way back to the main menu.
func game_over() -> void:
	state = "over"
	pip.can_move = false
	encounters.set_paused(true)
	scent.visible = false
	hud.explore.hide()
	_capture_mouse(false)
	_play(&"defeat")
	var screen := GameOver.new()
	screen.name = "GameOver"
	screen.leave.connect(func(): get_tree().change_scene_to_file(MENU))
	hud.add_child(screen)

func end_race(place: int, seconds: float) -> void:
	race_day.finish(place, seconds)

## The rivals quarrel or settle something among themselves.
func _record_news() -> void:
	var event: Dictionary = campaign.colonies.tick()
	if event.is_empty():
		return
	campaign.note(event.text, "world")

# --- Input, menus and the running of the day ------------------------------------------

func _allowed(p: Vector3) -> bool:
	return Territory.walkable(p)

func _physics_process(delta: float) -> void:
	if state != "explore" or story.talking():
		return
	_border = maxf(0.0, _border - delta)
	if pip.position.y < -6.0:
		_put_pip(HOME)
	elif _allowed(pip.position):
		last_legal_position = pip.position
	else:
		pip.position = Vector3(last_legal_position.x, pip.position.y, last_legal_position.z)
		if _border <= 0.0:
			_border = 8.0
			hud.say("Pip", "That's the edge of the yard.")

func _process(delta: float) -> void:
	_daylight(delta)
	if state == "explore" and not story.talking() and not hud.result.visible:
		guide.point()
		hud.set_prompt(str(guide.nearest().get("prompt", "")))
		if quest.started and story.flag("met_juniper"):
			_news -= delta
			if _news <= 0.0:
				_news = NEWS_EVERY
				_record_news()
		var near: bool = encounters.hazards.any(func(h): return h.visible and (h.is_hunting() if h.has_method("is_hunting") else _flat(h.global_position, pip.position) < 9.0))
		# The victory and defeat pieces lead back into `explore` by themselves.
		if near:
			_play(&"danger")
		elif _music == &"danger":
			_play(&"explore")

static func _flat(a: Vector3, b: Vector3) -> float:
	return Vector2(a.x - b.x, a.z - b.z).length()
