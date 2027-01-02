extends Node
## Juniper's bench. Any find can be tied to any place on the cart that will
## hold it; drag it there, or use the keys. This script owns the hand, the
## camera and the rules of the bench. src/ui/bench_panel.gd does the drawing.
const Build = preload("res://src/build_design.gd")
const Assembly = Build.Assembly
const Quest = preload("res://src/mission/quest.gd")
const Finds = preload("res://src/mission/finds.gd")
const Juniper = preload("res://src/mission/juniper_builds.gd")
const BenchCamera = preload("res://src/mission/bench_camera.gd")
const Picker = preload("res://src/mission/bench_picker.gd")
const Audio = preload("res://src/audio/audio.gd")
const Places = preload("res://src/mission/places.gd")
const BENCH := Places.BENCH
## Carts are longer than the bench, so they are built on the ground before it.
const STAND := BENCH + Vector3(-7.0, 0, 0.6)
const SNAP := 74.0
const MIDDLE := Rect2(340, 60, 622, 600)

var world: Node3D
var camera := BenchCamera.new()
var _lamp := SpotLight3D.new()
var panel
var marine := preload("res://src/mission/boat_bench.gd").new()
## The part picked out on the cart, by key.
var chosen: String = ""
## What is in the hand: {id, slide, turn, riders, before} or empty.
var held: Dictionary = {}
var aim: String = ""

var _undo: Array = []
var _bare: Dictionary = {}
var _press := Vector2.INF
var _mouse := Vector2(646, 360)
var _orbiting: bool = false
var _by_keys: bool = false
var _pushing: bool = false
var _on_cart: bool = false

func setup(new_world: Node3D) -> void:
	world = new_world
	add_child(camera)
	_lamp.position = STAND + Vector3(-4.5, 5.5, 2.5)
	_lamp.light_color = Color("#ffd7a0")
	_lamp.light_energy = 7.0
	_lamp.spot_range = 16.0
	_lamp.spot_angle = 34.0
	_lamp.shadow_enabled = true
	add_child(_lamp)
	_lamp.look_at_from_position(_lamp.position, STAND + Vector3(0, 1.4, 0))
	_lamp.hide()
	panel = world.hud.workshop
	add_child(marine)
	marine.bench = self
	panel.pointer.connect(_pointer)
	panel.notes.wanted.connect(act)

func open() -> bool:
	var quest = world.quest
	if world.state != "explore" or not quest.started:
		return false
	var water_open := maxi(world.campaign.land,world.campaign.peak)>=3
	if not quest.can_build() and not water_open:
		var words := {"base": "something to build on", "rolls": "at least three things that roll", "goes": "something to make it go"}
		var missing := " and ".join(quest.gaps().map(func(gap): return words[gap]))
		var unloaded: bool = not quest.cargo.is_empty()
		quest.unload()
		world.show_cargo()
		world.hud.say("Juniper", ("Good, I can use those. " if unloaded else "") + "I still need %s." % missing)
		return false
	quest.fit_design()
	quest.unload()
	world.state = "build"
	world.hud.hush()
	world.scent.visible = false
	world.pip.can_move = false
	world.pip.hide()
	world.trolley.follow_enabled = false
	world.trolley.position = world._on_ground(STAND)
	world.trolley.rotation = Vector3(0, PI, 0)
	world.show_cargo()
	_lamp.show()
	if world.story.rebuilding():
		world.evening.fall(STAND + Vector3(2.4, 3.2, 1.6))
	world.encounters.stand_juniper(STAND + Vector3(2.7, 0, -2.2), STAND)
	_undo.clear()
	held = {}
	chosen = ""
	_on_cart = false
	camera.forget()
	camera.make_current()
	world.encounters.set_paused(true)
	world._capture_mouse(false)
	world._refresh_hud()
	panel.shelf.boat_tab.visible = water_open
	if not quest.can_build():
		marine.swap()
		world._play(&"workshop")
		return true
	panel.notes.open(quest.design)
	panel.shelf.group = 0
	_refresh()
	panel.show()
	if quest.design.parts.is_empty():
		panel.say("Put anything anywhere it'll hold. If you're not sure, I can start one off for you.")
	world._play(&"workshop")
	return true

func leave() -> void:
	if marine.active:
		marine.close_boat()
	_put_back()
	world.state = "explore"
	_lamp.hide()
	world.evening.lift()
	world.encounters.stand_juniper(Places.PEOPLE[0].at, Places.HOME)
	panel.hide()
	_glow("")
	world.pip.show()
	world.pip.camera.make_current()
	if world.quest.built and not Build.validate(world.quest.design, world.quest.cart_stock()):
		world.quest.built = false
	world.trolley.set_design(world.quest.design if world.quest.built else Build.starter())
	world.trolley.position = world._on_ground(world.pip.position + world.pip.global_basis.z * 7.0)
	# The bench faces the builder. Turn the hitch back towards Pip on departure.
	world.trolley.rotation = Vector3.ZERO
	world._hitch()
	world._resume()
	world._play(&"explore")
	if marine.dirty:
		world._save()
		marine.dirty = false

func commit() -> bool:
	if world.state != "build" or _pushing:
		return false
	_put_back()
	if world.quest.design.parts.is_empty():
		_change(world.quest.suggestion())
	var problems := Assembly.problems(world.quest.design)
	if not problems.is_empty() or not Build.validate(world.quest.design, world.quest.cart_stock()):
		panel.say(problems[0] if not problems.is_empty() else "We haven't got all of that any more.")
		Audio.sfx(&"ui_back")
		return false
	if not world.quest.built and world.campaign.races == 0:
		world.campaign.note("First Wheels complete. Juniper handed me the keys. Next up, hold three plots.")
	world.quest.built = true
	Audio.sfx(&"craft", BENCH)
	var said: Array = world.campaign.flags.get("remarks", [])
	var remark := Juniper.remark(world.quest.design, said)
	leave()
	world.hud.say("Juniper", remark.say)
	if remark.id not in said:
		world.campaign.flags.remarks = said + [remark.id]
	if world.story.rebuilding():
		world.campaign.flags.rebuild = "done"
		world.hud.hush()
		world.story.begin("evening_late")
	world._save()
	return true

## One step through the bases (0), the wheels (1) or the drives (2) in hand.
func cycle(slot: int) -> void:
	if world.state == "build" and slot >= 0 and slot < 3:
		var next := Juniper.swap(world.quest.design, world.quest.cart_stock(), ["base", "rolls", "goes"][slot])
		if not next.is_empty():
			_change(next)

func act(action: String) -> void:
	if marine.active:
		if action == "build":
			marine.key(KEY_B)
		elif action == "fit":
			marine.key(KEY_ENTER)
		elif action == "cart":
			marine.swap()
		return
	match action:
		"push": push()
		"build": world.commit_build()
		"undo": undo()
		"help":
			_put_back()
			_change(world.quest.suggestion())
			panel.say("That should roll. Change whatever you like.")

func undo() -> void:
	_put_back()
	if not _undo.is_empty():
		world.quest.design = _undo.pop_back()
		chosen = ""
		Audio.sfx(&"ui_back")
		_refresh()

func _change(next: Dictionary) -> void:
	if next.is_empty() or next == world.quest.design:
		return
	_undo.append(world.quest.design)
	world.quest.design = next
	_refresh()
	_discover()

func _refresh() -> void:
	world.trolley.set_design(world.quest.design)
	panel.shelf.refresh(world.quest)
	panel.notes.refresh(world.quest.design, not _undo.is_empty())
	_glow(chosen)

## Two finds doing something together for the first time go into the journal.
func _discover() -> void:
	for reaction in Assembly.reactions(world.quest.design):
		var flag := "pair_" + str(reaction.id)
		if not world.campaign.flags.has(flag):
			world.campaign.flags[flag] = true
			var words := Juniper.pair_words(reaction)
			world.campaign.note(words[1], "juniper")
			panel.say(words[0])
			Audio.sfx(&"ui_accept")

# --- The hand -------------------------------------------------------------------

func take(id: String) -> void:
	_put_back()
	if id == "" or world.quest.left(id) < 1:
		if id != "":
			panel.say("That's all of them on there already.")
		return
	held = {"id": id, "slide": 0, "turn": 0, "riders": [], "before": world.quest.design}
	_bare = world.quest.design
	chosen = ""
	panel.shelf.select(id)
	_aim_at("")
	Audio.sfx(&"ui_move")

## Pick a part up off the cart, with whatever is standing on it.
func lift(key: String) -> void:
	var design: Dictionary = world.quest.design
	var names := Assembly.keys(design)
	var index := names.find(key)
	if index < 0:
		return
	var riders: Array = []
	for rider in Assembly.with_children(design, key).slice(1):
		riders.append([rider, design.parts[names.find(rider)]])
	var entry: Dictionary = design.parts[index]
	held = {"id": entry.id, "slide": entry.slide, "turn": entry.turn, "riders": riders, "key": key, "before": design}
	_bare = Assembly.detach(design, key)
	panel.shelf.select(entry.id)
	chosen = ""
	_aim_at(str(entry.mount) if _by_keys else "")
	Audio.sfx(&"ui_move")

func _is_part() -> bool:
	return not Finds.is_base(held.id) and not Finds.is_lashing(held.id)

## The design with the held find put at a place.
func _with(mount: String) -> Dictionary:
	if Finds.is_base(held.id):
		return Quest.with_base(_bare, held.id)
	if Finds.is_lashing(held.id):
		var tied := _bare.duplicate(true)
		tied.lashing = held.id
		return tied
	var out := Assembly.attach(_bare, held.id, mount, held.slide, held.turn)
	if out.parts.size() == _bare.parts.size():
		return out
	var now := {held.get("key", ""): Assembly.keys(out)[-1]}
	for rider in held.riders:
		var on := str(rider[1].mount).split("/")
		if not now.has(on[0]):
			continue
		var count: int = out.parts.size()
		out = Assembly.attach(out, rider[1].id, "%s/%s" % [now[on[0]], on[1]], rider[1].slide, rider[1].turn)
		if out.parts.size() > count:
			now[rider[0]] = Assembly.keys(out)[-1]
	return out

func _aim_at(mount: String) -> void:
	aim = mount
	world.quest.design = _bare if aim == "" else _with(aim)
	_refresh()

func _put_back() -> void:
	if not held.is_empty():
		world.quest.design = held.before
		held = {}
		aim = ""
		_refresh()

func _let_go() -> void:
	var before: Dictionary = held.before
	var part := _is_part()
	var landed := aim != ""
	held = {}
	aim = ""
	if world.quest.design != before:
		var next: Dictionary = world.quest.design
		world.quest.design = before
		_change(next)
	else:
		_refresh()
	if landed:
		if part:
			chosen = _last_key()
			_glow(chosen)
		Audio.sfx(&"craft")
	else:
		Audio.sfx(&"ui_back")

func _last_key() -> String:
	var names := Assembly.keys(world.quest.design)
	return "" if names.is_empty() else names[-1]

func _adjust(slide: int, turn: int) -> void:
	if not held.is_empty():
		held.slide = clampi(held.slide + slide, -2, 2)
		held.turn = posmod(held.turn + turn, 8)
		_aim_at(aim)
	elif chosen != "":
		var entry: Dictionary = world.quest.design.parts[Assembly.keys(world.quest.design).find(chosen)]
		_change(Assembly.adjust(world.quest.design, chosen, int(entry.slide) + slide, int(entry.turn) + turn))
	Audio.sfx(&"ui_move")

func _remove() -> void:
	if chosen != "":
		var key := chosen
		chosen = ""
		_change(Assembly.detach(world.quest.design, key))
		Audio.sfx(&"ui_back")

func _glow(key: String) -> void:
	chosen = key
	Picker.highlight(world.trolley, key)

# --- Mouse ------------------------------------------------------------------------

func _pointer(event: InputEventMouse) -> void:
	if world.state != "build" or _pushing:
		return
	if marine.active:
		marine.pointer(event)
		return
	if panel.shelf.boat_tab.visible and panel.shelf.boat_tab.get_rect().has_point(event.position-panel.shelf.position):
		if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
			marine.swap()
		return
	_mouse = event.position
	_by_keys = false
	if event is InputEventMouseMotion:
		_moved(event)
	elif event is InputEventMouseButton:
		match event.button_index:
			MOUSE_BUTTON_LEFT:
				if event.pressed:
					_down()
				else:
					_up()
			MOUSE_BUTTON_RIGHT, MOUSE_BUTTON_MIDDLE:
				_orbiting = event.pressed
			MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN:
				if event.pressed:
					_wheel(-1 if event.button_index == MOUSE_BUTTON_WHEEL_UP else 1, event.shift_pressed)

func _moved(event: InputEventMouseMotion) -> void:
	if _orbiting:
		camera.orbit(Vector2(event.relative.x, event.relative.y) * 0.004)
	elif not held.is_empty():
		_aim_from_mouse()
	elif _press != Vector2.INF and _press.distance_to(_mouse) > 9.0 and chosen != "":
		lift(chosen)
		_aim_from_mouse()
	else:
		var card: int = panel.shelf.card_at(_mouse)
		if card >= 0 and card != panel.shelf.selected:
			panel.shelf.selected = card
			panel.shelf.show_note()

func _aim_from_mouse() -> void:
	var best := ""
	if not _is_part():
		best = "cart" if MIDDLE.has_point(_mouse) else ""
	elif MIDDLE.grow(40).has_point(_mouse):
		var near := SNAP
		for spot in Picker.spots(world.trolley, camera, _bare, held.id):
			if spot.at.distance_to(_mouse) < near:
				near = spot.at.distance_to(_mouse)
				best = spot.id
	if best != aim:
		_aim_at(best)

func _down() -> void:
	_press = _mouse
	if not held.is_empty():
		return
	var tab: int = panel.shelf.tab_at(_mouse)
	var card: int = panel.shelf.card_at(_mouse)
	if tab >= 0:
		panel.shelf.choose_group(tab)
		Audio.sfx(&"ui_move")
	elif card >= 0:
		panel.shelf.selected = card
		_on_cart = false
		take(panel.shelf.current())
	elif not panel.shelf.has_point(_mouse) and not panel.notes.has_point(_mouse):
		_glow(Picker.part_at(world.trolley, camera, _mouse))
		_on_cart = chosen != ""

func _up() -> void:
	var still := _press.distance_to(_mouse) < 9.0
	_press = Vector2.INF
	# A click on the shelf leaves the find in the hand; the next click ties it.
	if not held.is_empty() and not (still and panel.shelf.has_point(_mouse)):
		_let_go()

func _wheel(way: int, slide: bool) -> void:
	if panel.shelf.has_point(_mouse) and held.is_empty():
		panel.shelf.scroll(way * 60.0)
	elif not held.is_empty() or (chosen != "" and Picker.part_at(world.trolley, camera, _mouse) == chosen):
		_adjust(way if slide else 0, 0 if slide else way)
	else:
		camera.closer(way)

# --- Keys ----------------------------------------------------------------------------

func on_key(key: int) -> void:
	if _pushing:
		return
	if panel.shelf.boat_tab.visible and key == KEY_V:
		marine.swap()
		return
	if marine.active:
		marine.key(key)
		return
	match key:
		KEY_ESCAPE:
			if not held.is_empty():
				_put_back()
			elif chosen != "":
				_glow("")
				_on_cart = false
			else:
				leave()
			Audio.sfx(&"ui_back")
		KEY_T: act("push")
		KEY_B: act("build")
		KEY_H: act("help")
		KEY_Z: act("undo")
		KEY_Q: _adjust(0, 1)
		KEY_E: _adjust(0, -1)
		KEY_X, KEY_DELETE, KEY_BACKSPACE:
			if not held.is_empty():
				_aim_at("")
				_let_go()
			else:
				_remove()
		KEY_TAB:
			if held.is_empty():
				_on_cart = not _on_cart and not world.quest.design.parts.is_empty()
				_glow(_last_key() if _on_cart else "")
		KEY_ENTER, KEY_KP_ENTER, KEY_SPACE: _confirm()
		KEY_LEFT: _arrow(Vector2i(-1, 0))
		KEY_RIGHT: _arrow(Vector2i(1, 0))
		KEY_UP: _arrow(Vector2i(0, -1))
		KEY_DOWN: _arrow(Vector2i(0, 1))
		KEY_PAGEUP, KEY_PAGEDOWN:
			if held.is_empty():
				panel.shelf.choose_group(panel.shelf.group + (1 if key == KEY_PAGEDOWN else -1))
				Audio.sfx(&"ui_move")
		_:
			if key >= KEY_1 and key < KEY_1 + Finds.GROUPS.size() and held.is_empty():
				panel.shelf.choose_group(key - KEY_1)
				Audio.sfx(&"ui_move")

func _confirm() -> void:
	_by_keys = true
	if not held.is_empty():
		_let_go()
	elif _on_cart and chosen != "":
		lift(chosen)
	else:
		take(panel.shelf.current())
		if not held.is_empty():
			_arrow(Vector2i(1, 0))
			if aim == "":
				panel.say("There's nowhere left that'll hold it.")
				_put_back()

func _arrow(way: Vector2i) -> void:
	if not held.is_empty():
		var free: Array = Assembly.places_for(_bare, held.id) if _is_part() else ["cart"]
		if not free.is_empty():
			_aim_at(free[posmod(free.find(aim) + way.x + way.y, free.size())] if aim in free else free[0])
	elif _on_cart:
		if way.x != 0:
			_adjust(way.x, 0)
			return
		var names := Assembly.keys(world.quest.design)
		_glow(names[posmod(names.find(chosen) + way.y, names.size())])
	else:
		panel.shelf.move(way)
	Audio.sfx(&"ui_move")

# --- A push, and the camera ---------------------------------------------------------------

## Roll it along the bench and see what it does.
func push() -> void:
	if _pushing:
		return
	_put_back()
	_glow("")
	var problems := Assembly.problems(world.quest.design)
	var stats := Build.stats(world.quest.design)
	var cart = world.trolley
	var home: Transform3D = cart.transform
	_pushing = true
	var tween := create_tween()
	if not problems.is_empty():
		var over: float = 0.16 if "over" in problems[0] or "three" in problems[0] else 0.05
		tween.tween_property(cart, "rotation:x", -over, 0.22).set_trans(Tween.TRANS_QUAD)
		tween.tween_property(cart, "rotation:x", 0.0, 0.5).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)
	else:
		var ahead := -home.basis.z.normalized() * clampf(float(stats.speed) * 0.09, 0.35, 0.9)
		var lean := 0.10 if float(stats.tip) < 0.55 else 0.025
		tween.tween_property(cart, "position", home.origin + ahead, 0.95).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		tween.parallel().tween_property(cart, "rotation:y", cart.rotation.y - float(stats.pull) * 0.9, 0.95)
		tween.parallel().tween_property(cart, "rotation:z", lean, 0.3)
		tween.tween_property(cart, "rotation:z", 0.0, 0.45).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		tween.tween_property(cart, "position", home.origin, 0.8).set_trans(Tween.TRANS_SINE)
		tween.parallel().tween_property(cart, "rotation:y", cart.rotation.y, 0.8)
	Audio.sfx(&"cart_bump", STAND)
	panel.say(problems[0] if not problems.is_empty() else Juniper.push_words(world.quest.design))
	tween.finished.connect(func():
		if world.state == "build":
			cart.transform = home
		_pushing = false)

func _process(delta: float) -> void:
	if world.state != "build":
		return
	if marine.active:
		return
	camera.orbit(Vector2(
		float(Input.is_physical_key_pressed(KEY_D)) - float(Input.is_physical_key_pressed(KEY_A)),
		float(Input.is_physical_key_pressed(KEY_W)) - float(Input.is_physical_key_pressed(KEY_S))) * delta)
	camera.frame(world.trolley, held.is_empty() and not _pushing, delta)
	_draw_marks()

func _draw_marks() -> void:
	var marks: Array = []
	panel.tether = []
	if not held.is_empty() and _is_part():
		for spot in Picker.spots(world.trolley, camera, _bare, held.id):
			marks.append({"at": spot.at, "foot": spot.foot, "aimed": spot.id == aim, "near": false})
	if aim == "" and not marks.is_empty():
		marks.reduce(func(a, b): return a if a.at.distance_to(_mouse) < b.at.distance_to(_mouse) else b).near = true
	panel.places = marks
	var loose: bool = not held.is_empty() and aim == "" and not _by_keys
	panel.carry(held.id if loose else "", _mouse)
	if not held.is_empty():
		panel.show_keys("held", [["Q", ""], ["E", "Turn"], ["Enter", "Tie it on"], ["X", "Put it down"]])
	elif chosen != "":
		panel.show_keys("chosen", [["Q", ""], ["E", "Turn"], ["\u2190", ""], ["\u2192", "Slide"], ["X", "Take it off"]])
	else:
		if panel.shelf.boat_tab.visible:
			panel.show_keys("both", [["A",""],["D","Walk round"],["Enter","Pick up"],["Tab","The cart"],["V","Boat"],["Esc","Leave"]])
			return
		panel.show_keys("idle", [["A", ""], ["D", "Walk round"], ["Enter", "Pick up"], ["Tab", "The cart"], ["Esc", "Leave"]])
