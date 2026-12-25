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
const Audio = preload("res://src/audio/audio.gd")
const Places = preload("res://src/mission/places.gd")
const Territory = preload("res://src/mission/territory.gd")
const Quest = preload("res://src/mission/quest.gd")
const Story = preload("res://src/mission/story.gd")
const Encounters = preload("res://src/mission/encounters.gd")
const Props = preload("res://src/mission/props.gd")
const ScentTrail = preload("res://src/mission/scent_trail.gd")
const Hud = preload("res://src/ui/hud.gd")
const Look = preload("res://src/ui/look.gd")
const Settings = preload("res://src/ui/settings.gd")
const HOME := Places.HOME
const BENCH := Places.BENCH
const GRID := Places.GRID
const REACH: float = 2.4
## Seconds of walking about between one quarrel among the rivals and the next.
const NEWS_EVERY: float = 170.0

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
var workshop_camera := Camera3D.new()
var state: String = "intro"
var test_mode: bool = false
var last_place: int = 0
var last_time: float = 0.0
var last_legal_position: Vector3 = HOME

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
var _grid_mood: Dictionary = {}
var _finish: Dictionary = {}
var _news: float = 60.0
var _goal_text: String = ""
var _goal_at := Vector3.ZERO
var _music: StringName = &""
var _border: float = 0.0
var _shown: bool = true

func _ready() -> void:
	test_mode = "--ant-game-test" in OS.get_cmdline_user_args()
	if not test_mode:
		campaign.load_campaign()
		settings.load_settings()
	yard = Yard.new()
	if "quality" in yard and not test_mode:
		yard.quality = settings.values.quality
	add_child(yard)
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
	trolley.follow_enabled = false
	add_child(trolley)
	trolley.position = Vector3(4.0, 0, -3.6)
	props = Props.new()
	add_child(props)
	props.setup(ground, yard.get("workshop") != true)
	workshop_camera.fov = 39.0
	add_child(workshop_camera)
	race = Race.new()
	add_child(race)
	race.finished.connect(end_race)
	scent = ScentTrail.new()
	add_child(scent)
	cinematic = Cinematic.new()
	add_child(cinematic)
	cinematic.completed.connect(_start_explore)
	story = Story.new()
	add_child(story)
	encounters = Encounters.new()
	add_child(encounters)
	hud = Hud.new()
	add_child(hud)
	story.setup(self)
	encounters.setup(pip, ground, story.dialogue.holds)
	_connect_parts()
	props.peg.visible = not story.flag("peg")
	if quest.started:
		_hitch()
	if test_mode or "--skip-intro" in OS.get_cmdline_user_args():
		_start_explore()
	else:
		_set_hud_visible(false)
		encounters.show_all(false)
		cinematic.begin()

func _connect_parts() -> void:
	encounters.spotted.connect(_on_spotted)
	encounters.caught.connect(_on_caught)
	encounters.slain.connect(func(species): campaign.note("Fought off the %s. Moss will say he saw it coming." % species))
	pip.health_changed.connect(hud.set_health)
	pip.stamina_changed.connect(hud.set_stamina)
	pip.defeated.connect(_send_home.bind("I'm all right. I'm all right. ...Give me a minute."))
	hud.key_pressed.connect(_on_key)
	hud.dialogue.advanced.connect(story.dialogue.advance)
	hud.dialogue.chosen.connect(story.dialogue.choose)
	hud.workshop.picked.connect(_pick_part)
	hud.pause.settings = settings
	hud.pause.show_quality = "quality" in yard
	hud.pause.build()
	hud.pause.resumed.connect(_set_paused.bind(false))
	hud.pause.journal_wanted.connect(_open_journal)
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
	_shown = value
	hud.visible = value

func _refresh_hud() -> void:
	hud.explore.visible = state == "explore" and not get_tree().paused and not story.talking() and not hud.result.visible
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

func _save() -> void:
	if not test_mode:
		quest.store()
		campaign.save_campaign()

# --- Exploring ---------------------------------------------------------------

func _start_explore() -> void:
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

func _hitch() -> void:
	trolley.target = pip
	trolley.follow_enabled = true
	pip.cart_attached = true
	if quest.built:
		trolley.set_design(quest.design)

func start_mission() -> void:
	if quest.started:
		return
	quest.started = true
	campaign.note("Juniper gave Pip the trolley. A frame, wheels and a drive, and the race is today.")
	_hitch()
	_refresh_hud()

func collect(item: Node3D) -> bool:
	if not quest.started or not is_instance_valid(item) or item not in quest.pickups:
		return false
	if not campaign.region_open(int(item.get_meta("land_required"))):
		hud.say("Pip", "That's past our line. The law says I'd need another plot first.")
		return false
	var kind := str(item.get_meta("part"))
	quest.pickups.erase(item)
	item.queue_free()
	quest.add(kind)
	show_cargo()
	Audio.sfx(&"pickup", item.global_position)
	if kind == "Leaf" and not story.flag("patrol"):
		campaign.flags.patrol = "sneaked"
		campaign.note("Took a leaf from behind the west patrol while they were looking the other way.")
	hud.say("Pip", Places.part(kind).get("find", ""))
	encounters.refresh()
	_save()
	return true

func _nearest() -> Dictionary:
	var best: Dictionary = {}
	var distance := REACH
	for item in quest.pickups:
		var d := _flat(pip.position, item.position)
		if d < distance:
			var kind := str(item.get_meta("part"))
			var entry := Places.part(kind)
			distance = d
			best = {"type": "pickup", "node": item, "prompt": "Pick up the %s" % Look.PART_NAMES[kind].to_lower()}
			if entry.has("scene") and not story.flag(entry.settled) and encounters.people[entry.scene if entry.scene != "match" else "knot"].visible:
				best.scene = entry.scene
				best.with = entry.scene if entry.scene != "match" else "knot"
				best.prompt = "Ask about the %s" % Look.PART_NAMES[kind].to_lower()
	var person: Dictionary = encounters.nearest(pip.position, distance)
	if not person.is_empty():
		distance = person.distance
		best = {"type": "person", "id": person.id, "prompt": person.prompt}
	if _flat(pip.position, BENCH) < minf(REACH + 0.4, distance):
		best = {"type": "bench", "prompt": "Work at Juniper's bench"}
	if quest.built and best.get("type", "") != "bench" and _flat(pip.position, GRID) < 4.2:
		best = {"type": "race", "prompt": "Step up to the grid"}
	if not story.flag("peg") and _flat(pip.position, Places.PEG) < REACH:
		best = {"type": "peg", "prompt": "Pull it out of the moss"}
	return best

func _interact() -> void:
	var entry := _nearest()
	match str(entry.get("type", "")):
		"pickup":
			if not quest.started:
				hud.say("Pip", "I'd need something to carry that in. Juniper will know.")
			elif quest.cargo.size() >= Quest.CAPACITY:
				_pending = entry.node
				story.begin("full_trolley", "", {"found": Look.PART_NAMES[entry.node.get_meta("part")].to_lower()})
			elif entry.has("scene"):
				story.begin(entry.scene, entry.with)
			else:
				collect(entry.node)
		"person":
			story.begin(story.scene_for(entry.id), entry.id)
		"bench":
			start_build()
		"race":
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
		"scent": scent.breathe(pip.position, _goal_at)
		"escort":
			encounters.escort()
			pip.position = _on_ground(Places.PATROL_EXIT)
			trolley.position = pip.position + Vector3(0.6, 0, 2.2)
			hud.blink()
		"swap_cargo":
			var kind := str(story.dialogue.values.part)
			var at := _pending.position
			quest.remove(kind)
			collect(_pending)
			quest.place(kind, at)
		"lose_spares":
			for kind in quest.inventory.keys():
				if not quest.design.values().has(kind):
					quest.remove(kind)
			quest.restock()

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
	encounters.refresh()
	_save()
	if state != "explore":
		return
	pip.camera.make_current()
	if scene == "result":
		_show_reckoning()
		return
	_resume()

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
	if state == "explore" and quest.started and not story.talking() and not hud.result.visible and not story.flag("patrol"):
		Audio.sfx(&"horn", encounters.people.burl.global_position)
		story.begin("patrol", "burl")

func _on_caught(species: StringName) -> void:
	# Once creatures wound Pip, being caught is a blow, and `defeated` sends him home.
	if state != "explore" or story.talking() or pip.health < pip.max_health:
		return
	_send_home({&"scorpion": "Too close. Far, far too close.", &"spider": "I've got web on me. I've got web everywhere."}.get(species, "So many legs. Why does anyone need so many legs?"))

func _send_home(line: String) -> void:
	if state != "explore":
		return
	if not quest.cargo.is_empty():
		var kind := str(quest.cargo[-1])
		quest.remove(kind)
		quest.restock()
		line += " And I dropped the %s." % Look.PART_NAMES[kind].to_lower()
	hud.blink()
	_put_pip(HOME)
	pip.reset_vitals()
	hud.say("Pip", line)
	_refresh_hud()

func _put_pip(at: Vector3) -> void:
	pip.position = _on_ground(at)
	pip.velocity = Vector3.ZERO
	last_legal_position = pip.position
	if trolley.follow_enabled:
		trolley.position = _on_ground(at + Vector3(0, 0, 2.3))

# --- The workshop --------------------------------------------------------------

func start_build() -> bool:
	if state != "explore" or not quest.started:
		return false
	if not quest.can_build():
		var names := {"chassis": "a frame", "wheels": "wheels", "propulsion": "a drive"}
		var missing := " and ".join(quest.missing_slots().map(func(slot): return names[slot]))
		var unloaded: bool = not quest.cargo.is_empty()
		quest.unload()
		show_cargo()
		hud.say("Juniper", ("Leave those with me. " if unloaded else "") + "We still need %s." % missing)
		return false
	quest.fit_design()
	quest.unload()
	state = "build"
	hud.hush()
	scent.visible = false
	pip.can_move = false
	pip.hide()
	trolley.follow_enabled = false
	trolley.position = BENCH + Vector3(0, 0.68, 0)
	trolley.rotation.y = PI / 2
	show_cargo()
	trolley.set_design(quest.design)
	workshop_camera.position = trolley.position + Vector3(2.6, 1.9, 3.1)
	workshop_camera.look_at(trolley.position + Vector3(0.1, 0.3, -0.1))
	workshop_camera.h_offset = 0.95
	workshop_camera.make_current()
	encounters.set_paused(true)
	_capture_mouse(false)
	_refresh_hud()
	hud.workshop.open(quest.design, quest.inventory)
	_play(&"workshop")
	return true

func cycle_slot(slot_index: int) -> void:
	if state == "build" and slot_index >= 0 and slot_index < Build.SLOTS.size() and quest.cycle(slot_index):
		_design_changed()

func _pick_part(slot_index: int, kind: String) -> void:
	if state == "build" and quest.has(kind):
		quest.design[Build.SLOTS[slot_index]] = kind
		_design_changed()

func _design_changed() -> void:
	trolley.set_design(quest.design)
	hud.workshop.refresh(quest.design, quest.inventory)
	Audio.sfx(&"ui_move")

func commit_build() -> bool:
	if state != "build" or not Build.validate(quest.design, quest.inventory):
		return false
	var first: bool = not quest.built
	quest.built = true
	Audio.sfx(&"craft", BENCH)
	_leave_workshop()
	if first:
		hud.say("Juniper", "It rolls. It actually rolls. Go on, they're gathering at the grid.")
	_save()
	return true

func _leave_workshop() -> void:
	state = "explore"
	hud.workshop.hide()
	pip.show()
	pip.camera.make_current()
	if quest.built:
		trolley.set_design(quest.design)
	trolley.position = _on_ground(pip.position + pip.global_basis.z * 2.0)
	_hitch()
	_resume()
	_play(&"explore")

# --- The race --------------------------------------------------------------------

func start_race() -> bool:
	if not quest.built or state != "explore":
		return false
	state = "race"
	if story.talking():
		story.dialogue.stop()
	hud.result.hide()
	hud.hush()
	for id in Colonies.RIVALS:
		_grid_mood[id] = campaign.colonies.relation("leafcutter", id)
	pip.can_move = false
	pip.hide()
	trolley.hide()
	encounters.gather(false)
	encounters.set_paused(true)
	scent.visible = false
	race.start(quest.design)
	hud.race.start()
	_refresh_hud()
	_capture_mouse(true)
	_play(&"race")
	return true

func end_race(place: int, seconds: float) -> void:
	var order := _finishing_order(place)
	var land_before: int = campaign.land
	campaign.apply_result(place)
	last_place = place
	last_time = seconds
	var best: bool = campaign.best_time <= 0.0 or seconds < campaign.best_time
	if best:
		campaign.best_time = seconds
	campaign.flags.last_place = place
	campaign.flags.erase("talked_after")
	campaign.note("Finished %s in %s." % [Look.ordinal(place), Look.clock(seconds)])
	_finish = {"best": best and campaign.races > 1, "change": campaign.land - land_before, "news": campaign.colonies.after_race(order)}
	campaign.note(_finish.news, "world")
	state = "explore"
	race.reset()
	hud.race.hide()
	pip.show()
	trolley.show()
	_put_pip(Places.GRID_SIDE)
	trolley.position = _on_ground(Places.GRID_SIDE + Vector3(-2.4, 0, 1.4))
	_play(&"victory" if place == 1 else &"defeat")
	story.begin("result")

func _finishing_order(place: int) -> Array:
	var racers := range(Colonies.RACER_COLONY.size())
	if race.positions.size() < racers.size():
		return []
	var rank := func(i: int) -> float:
		if i == 0:
			return place - 0.5
		var time: float = race.finish_times[i] if race.finish_times.size() > i else -1.0
		return time if time >= 0.0 else 100000.0 - race.positions[i]
	var rivals := racers.slice(1)
	rivals.sort_custom(func(a, b): return rank.call(a) < rank.call(b))
	rivals.insert(clampi(place - 1, 0, rivals.size()), 0)
	return rivals.map(func(i): return Colonies.RACER_COLONY[i])

func _show_reckoning() -> void:
	campaign.flags.first_race = true
	_tell_news(false)
	hud.explore.hide()
	hud.result.open(last_place, last_time, _finish.best, campaign.land, _finish.change, campaign.colonies, _grid_mood, _finish.news)
	quest.restock()
	campaign.flags.erase("stake")
	_save()

## The rivals quarrel or settle something among themselves.
func _tell_news(aloud: bool = true) -> void:
	var event: Dictionary = campaign.colonies.tick()
	if event.is_empty():
		return
	campaign.note(event.text, "world")
	if aloud:
		hud.say("Word along the trail", event.text)

# --- Input, menus and the running of the day ------------------------------------------

func _set_paused(value: bool) -> void:
	get_tree().paused = value
	hud.journal.hide()
	hud.pause.hide()
	if value:
		hud.pause.open()
		hud.explore.hide()
	else:
		_refresh_hud()
	_capture_mouse(not value and not story.talking() and not hud.result.visible and state != "build")

func _open_journal() -> void:
	get_tree().paused = true
	hud.pause.hide()
	hud.explore.hide()
	hud.journal.open(campaign)
	_capture_mouse(false)

func _on_key(key: int) -> void:
	if state == "intro":
		return
	if hud.pause.visible:
		hud.pause.handle_key(key)
	elif hud.journal.visible:
		if not hud.journal.handle_key(key):
			_set_paused(false)
	elif story.talking():
		if key == KEY_ESCAPE:
			_set_paused(true)
		elif not hud.dialogue.handle_key(key):
			return
	elif hud.result.visible:
		if key in [KEY_E, KEY_ENTER, KEY_SPACE, KEY_ESCAPE]:
			hud.result.hide()
			_resume()
	elif state == "build":
		if key >= KEY_1 and key <= KEY_3:
			cycle_slot(key - KEY_1)
		elif key == KEY_ENTER or key == KEY_KP_ENTER:
			commit_build()
		elif key == KEY_ESCAPE:
			Audio.sfx(&"ui_back")
			_leave_workshop()
	elif key == KEY_ESCAPE:
		_set_paused(true)
	elif state == "explore" and key == KEY_E:
		_interact()
	elif state == "explore" and key == KEY_C:
		scent.breathe(pip.position, _goal_at)
	elif state == "explore" and key == KEY_J:
		_open_journal()
	else:
		return
	get_viewport().set_input_as_handled()

func _allowed(p: Vector3) -> bool:
	return Territory.allowed(p, campaign.land)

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
			hud.say("Pip", "That's as far as our line goes. The pale gravel's neutral, and the rest has to be won.")

func _process(delta: float) -> void:
	if state == "race":
		if race.active:
			hud.race.update(race, delta)
	elif state == "build":
		trolley.rotate_y((float(Input.is_physical_key_pressed(KEY_D)) - float(Input.is_physical_key_pressed(KEY_A))) * delta * 2.1)
	elif state == "explore" and not story.talking() and not hud.result.visible:
		_guide()
		hud.set_prompt(str(_nearest().get("prompt", "")))
		if quest.started and story.flag("met_juniper"):
			_news -= delta
			if _news <= 0.0:
				_news = NEWS_EVERY
				_tell_news()
		var near: bool = encounters.hazards.any(func(h): return h.visible and _flat(h.global_position, pip.position) < 9.0)
		# The victory and defeat pieces lead back into `explore` by themselves.
		if near:
			_play(&"danger")
		elif _music == &"danger":
			_play(&"explore")

func _guide() -> void:
	var goal := _objective()
	if goal[0] != _goal_text:
		_goal_text = goal[0]
		_goal_at = goal[1]
		scent.breathe(pip.position, _goal_at)
	_goal_at = goal[1]
	var line: Vector3 = (scent.heading(pip.position, _goal_at) - pip.position).rotated(Vector3.UP, -pip.yaw)
	hud.set_objective(_goal_text, _flat(pip.position, _goal_at), atan2(line.x, -line.z))

func _objective() -> Array:
	if not quest.started:
		return ["Find Juniper", Places.PEOPLE[0].at]
	if not quest.built:
		if quest.can_build():
			return ["Build the cart at Juniper's bench", BENCH]
		var names := {"chassis": "a frame", "wheels": "wheels", "propulsion": "a drive"}
		var wanted: Array = quest.missing_slots().map(func(slot): return names[slot])
		var text: String = wanted[0] if wanted.size() == 1 else ", ".join(wanted.slice(0, -1)) + " and " + wanted[-1]
		var part: Node3D = quest.next_part(pip.position)
		return ["Find " + text, part.position if part != null else BENCH]
	if not story.flag("first_race"):
		return ["Meet the others at the grid", GRID]
	if not story.flag("talked_after"):
		return ["Talk to Juniper", Places.PEOPLE[0].at]
	if not quest.has("Seed") and campaign.region_open(4) and quest.pickup("Seed") != null:
		return ["Bring back the winged seeds", Places.part("Seed").at]
	return ["Race again when you're ready", GRID]

static func _flat(a: Vector3, b: Vector3) -> float:
	return Vector2(a.x - b.x, a.z - b.z).length()
