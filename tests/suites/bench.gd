extends RefCounted
## The bench: taking finds up, tying them on, moving them, undoing, and the
## carts Juniper suggests from whatever is in hand.
const Build = preload("res://src/build_design.gd")
const Assembly = Build.Assembly
const Finds = preload("res://src/mission/finds.gd")
const Juniper = preload("res://src/mission/juniper_builds.gd")
const Places = preload("res://src/mission/places.gd")
const Quest = preload("res://src/mission/quest.gd")

func run(t, tree) -> void:
	_finds(t)
	_suggestions(t)
	await _hands_on(t, tree)
	await _controller(t, tree)

func _finds(t) -> void:
	var bad: Array = []
	for id in Finds.Catalogue.all().keys() + Assembly.Catalogue.LASHINGS.keys():
		var lies: Node3D = preload("res://src/cart.gd").create_pickup(id)
		if lies.find_children("*", "MeshInstance3D", true, false).is_empty():
			bad.append(id + " has nothing to show on the bench")
		lies.free()
	for entry in Places.PARTS:
		if not Finds.known(entry.id):
			bad.append(entry.id + " is not in the catalogue")
		if not Finds.WORDS.has(entry.id):
			bad.append("Juniper has nothing to say about " + entry.id)
	for id in Finds.Catalogue.all():
		if Finds.groups_of(id).is_empty():
			bad.append(id + " is under no tab")
	t.check(bad.is_empty(), "every find placed in the yard is known and described %s" % [bad])

## Any three loads that fill the gaps must be enough for a cart.
func _suggestions(t) -> void:
	var loads := {}
	for entry in Places.PARTS:
		loads[entry.id] = int(entry.get("count", 1))
	var stuck: Array = []
	for base in loads.keys().filter(Finds.is_base):
		for goes in loads.keys().filter(func(id): return Quest.need_of(id) == "goes" and id != "wrap_sail"):
			for wheel in ["button", "toy_wheel"]:
				var owned := {base: 1, goes: loads[goes], wheel: loads[wheel]}
				var cart := Juniper.lay_out(owned)
				if cart.is_empty() or not Build.validate(cart, owned):
					stuck.append([base, goes, wheel])
	t.check(stuck.is_empty(), "Juniper can start a cart from any base, wheels and drive %s" % [stuck])
	var odd := 0
	for i in range(80):
		var cart := Assembly.random(i, 1)
		if not cart.is_empty() and (Juniper.remark(cart).say == "" or Juniper.push_words(cart) == ""):
			odd += 1
	t.check(not Juniper.lay_out({"spoon": 1, "button": 4, "wrap_sail": 1}).is_empty(), "a spoon can go by sail alone")
	t.check(odd == 0, "Juniper has something to say about any cart")

func _hands_on(t, tree) -> void:
	var world = load("res://world.tscn").instantiate()
	tree.root.add_child(world)
	await tree.process_frame
	world.start_mission()
	var q = world.quest
	t.check(Finds.Boats.NEW.all(func(id): return q.pickup(id)==null),"no marine salvage before Act II")
	world.campaign.compete(true)
	q.restock()
	for id in Finds.Boats.NEW:
		var item = q.pickup(id)
		t.check(item!=null and world.collect(item) and id in q.cargo and world.trolley.load_mass()>1.,id+" collectible at three plots")
	for item in world.pickups.duplicate():
		world.collect(item)
	t.check(world.start_build() and world.hud.workshop.visible, "the bench opens with a shelf of finds")
	var bench = world.workshop
	bench.on_key(KEY_V)
	bench.on_key(KEY_ENTER)
	t.check(bench.marine.active and q.seaworthy() and bench.marine.preview.get_child_count()==1,"bench fits actual canoe")
	bench.on_key(KEY_V)
	t.check(not bench.marine.active and q.boat.hull=="willow_shell","cart tab preserves boat")
	bench.act("help")
	t.check(Assembly.is_legal(world.design), "Juniper starts one off")
	var before: Dictionary = world.design.duplicate(true)
	bench.take("feather")
	t.check(not bench.held.is_empty(), "a find can be taken from the shelf")
	bench._aim_at("tail" if "tail" in Assembly.places_for(bench._bare, "feather") else Assembly.places_for(bench._bare, "feather")[0])
	bench._let_go()
	t.check(world.design.parts.size() == before.parts.size() + 1 and world.quest.left("feather") == 0, "and tied on")
	bench.on_key(KEY_Q)
	t.check(int(world.design.parts[-1].turn) == 1, "the chosen part turns")
	bench.on_key(KEY_X)
	t.check(world.design.parts.size() == before.parts.size(), "and comes off again")
	bench.undo()
	bench.undo()
	bench.undo()
	t.check(world.design == before, "undo goes back step by step")
	bench.lift("cocktail_stick")
	bench._aim_at("deck_front")
	bench._let_go()
	t.check(world.design.parts.any(func(p): return p.id == "wrap_sail") or not before.parts.any(func(p): return p.id == "wrap_sail"), "a mast that is moved keeps its sail")
	bench.on_key(KEY_ENTER)
	bench.on_key(KEY_ESCAPE)
	t.check(bench.held.is_empty() and world.state == "build", "Escape puts down what is in the hand")
	for find in world.quest.inventory.keys() + ["thread"]:
		bench.take(find)
		bench._put_back()
	bench.act("push")
	t.check(world.commit_build() == false, "nothing is built while the cart is rolling")
	await tree.create_timer(3.4).timeout
	t.check(world.commit_build() and world.built, "and then it is built")
	world.queue_free()
	await tree.process_frame

## Every button goes through the same keys as the keyboard, so press real ones.
func _controller(t, tree) -> void:
	var world = load("res://world.tscn").instantiate()
	tree.root.add_child(world)
	await tree.process_frame
	var pad = world.gamepad
	await _button(tree, JOY_BUTTON_START)
	t.check(world.hud.pause.visible and pad.place() == "menu", "Start pauses the game")
	await _button(tree, JOY_BUTTON_B)
	t.check(not world.hud.pause.visible, "B carries on")
	await _button(tree, JOY_BUTTON_BACK)
	t.check(world.hud.journal.visible, "Back opens the journal")
	await _button(tree, JOY_BUTTON_B)
	var hint = world.hud.prompt.find_child("Letter", true, false)
	t.check(hint.text == "Y", "the prompt shows the controller's button")
	world.start_mission()
	world.campaign.compete(true)
	world.quest.restock()
	for item in world.pickups.duplicate():
		world.collect(item)
	world.start_build()
	var bench = world.workshop
	await _button(tree, JOY_BUTTON_RIGHT_STICK)
	t.check(bench.marine.active, "R3 opens the boat page")
	await _button(tree, JOY_BUTTON_RIGHT_STICK)
	await _button(tree, JOY_BUTTON_LEFT_STICK)
	t.check(not world.design.parts.is_empty(), "the left stick asks Juniper to start one")
	var group: int = world.hud.workshop.shelf.group
	await _button(tree, JOY_BUTTON_RIGHT_SHOULDER)
	t.check(world.hud.workshop.shelf.group == group + 1, "the shoulder buttons turn to the next kind of find")
	await _button(tree, JOY_BUTTON_LEFT_SHOULDER)
	bench.take("coin")
	await _button(tree, JOY_BUTTON_DPAD_RIGHT)
	t.check(bench.aim != "", "the pad aims a find at a place")
	var before: int = world.design.parts.size()
	await _button(tree, JOY_BUTTON_A)
	t.check(bench.held.is_empty() and world.design.parts.size() == before, "A ties it on")
	pad.steer("bench", Vector2.RIGHT, Vector2.ZERO, 0.01)
	pad.steer("bench", Vector2.ZERO, Vector2.RIGHT, 0.5)
	await _button(tree, JOY_BUTTON_Y)
	t.check(world.built and world.state == "explore", "Y builds it")
	var key := InputEventKey.new()
	key.physical_keycode = KEY_F12
	key.pressed = true
	Input.parse_input_event(key)
	Input.flush_buffered_events()
	await tree.process_frame
	await tree.process_frame
	t.check(hint.text == "E", "touching the keyboard brings its keys back")
	world.queue_free()
	await tree.process_frame

func _button(tree, index: int) -> void:
	for down in [true, false]:
		var event := InputEventJoypadButton.new()
		event.button_index = index as JoyButton
		event.pressed = down
		Input.parse_input_event(event)
		for i in range(3):
			Input.flush_buffered_events()
			await tree.process_frame
