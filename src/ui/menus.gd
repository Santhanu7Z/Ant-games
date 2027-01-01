extends Node
## Keys, and the pause menu and journal that stop the game while they are open.

const Audio = preload("res://src/audio/audio.gd")

const YardMap = preload("res://src/ui/yard_map.gd")
var atlas := YardMap.new()
var mini := YardMap.new()
var from_pause := false
var world: Node3D
var browser
var preview := ""

func setup(new_world: Node3D) -> void:
	world = new_world
	mini.setup(world, false)
	world.hud.explore.add_child(mini)
	atlas.setup(world, true)
	world.hud.add_child(atlas)
	atlas.closed.connect(func(): set_paused(from_pause))

func open_map() -> void:
	from_pause = world.hud.pause.visible
	get_tree().paused = true
	world.hud.pause.hide()
	world.hud.explore.hide()
	world._capture_mouse(false)
	atlas.open()

func set_paused(value: bool) -> void:
	atlas.hide()
	preview = world.Saves.snapshot(get_viewport()) if value and world.can_save_slot() and not world.test_mode else ""
	get_tree().paused = value
	world.hud.race.modulate.a = 0.0 if value else 1.0
	world.hud.journal.hide()
	world.hud.pause.hide()
	if value:
		world.hud.pause.open()
		world.hud.explore.hide()
	else:
		world._refresh_hud()
	world._capture_mouse(not value and not world.story.talking() and not world.hud.result.visible and world.state != "build")

func open_saves() -> void:
	if browser != null:
		return
	var pause = world.hud.pause
	pause.paper.hide()
	browser = preload("res://src/ui/save_browser.gd").new()
	pause.add_child(browser)
	browser.closed.connect(func():
		browser.queue_free()
		browser = null
		pause.paper.show())
	browser.load_requested.connect(world.load_slot)
	browser.open(world)

func open_journal() -> void:
	get_tree().paused = true
	world.hud.pause.hide()
	world.hud.explore.hide()
	world.hud.journal.open(world.campaign)
	world._capture_mouse(false)

func on_key(key: int) -> void:
	if world.state in ["intro", "over"] or world.mishaps.down:
		return
	if browser != null:
		return
	if atlas.visible:
		atlas.handle_key(key)
	elif world.hud.pause.visible:
		world.hud.pause.handle_key(key)
	elif world.hud.journal.visible:
		if not world.hud.journal.handle_key(key):
			set_paused(false)
	elif world.story.camera.grid_index >= 0 and key in [KEY_ENTER, KEY_E, KEY_SPACE, KEY_BACKSPACE, KEY_KP_ENTER]:
		world.story.camera.finish_grid(true)
	elif world.story.talking():
		if key == KEY_ESCAPE:
			set_paused(true)
		elif key == KEY_BACKSPACE:
			world.story.skip()
		elif not world.hud.dialogue.handle_key(key):
			return
	elif world.hud.result.visible:
		if key in [KEY_E, KEY_ENTER, KEY_SPACE, KEY_ESCAPE]:
			world.hud.result.hide()
			if world.campaign.land <= 0:
				world.game_over()
			elif world.story.flag("carts_won") and not world.story.flag("act_one_told"):
				world.story.begin("act_one")
			else:
				world._resume()
	elif world.state in ["games", "event"]:
		world.board.key(key)
	elif world.state in ["explore", "drive"] and key == KEY_M:
		open_map()
	elif world.state == "explore" and key == KEY_F5:
		if not world.can_save_slot():
			world.hud.say("Pip", "I need to be on solid ground to save.")
		else:
			world.hud.say("Pip", "Quick saved." if world.quick_save() else "Could not quick save. Check locked files and disk space.")
	elif world.state == "explore" and key == KEY_B:
		world.board.open()
	elif world.state == "build":
		world.workshop.on_key(key)
	elif key == KEY_ESCAPE:
		set_paused(true)
	elif world.state == "drive" and key == KEY_E:
		world.ride.dismount()
	elif world.state == "explore" and key == KEY_E:
		world._interact()
	elif world.state == "explore" and key == KEY_R:
		world.toggle_trolley()
	elif world.state == "explore" and key == KEY_G:
		world.guide.breathe()
	elif world.state == "explore" and key == KEY_J:
		open_journal()
	else:
		return
	get_viewport().set_input_as_handled()
