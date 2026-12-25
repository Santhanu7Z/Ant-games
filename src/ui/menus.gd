extends Node
## Keys, and the pause menu and journal that stop the game while they are open.

const Audio = preload("res://src/audio/audio.gd")

var world: Node3D

func setup(new_world: Node3D) -> void:
	world = new_world

func set_paused(value: bool) -> void:
	get_tree().paused = value
	world.hud.journal.hide()
	world.hud.pause.hide()
	if value:
		world.hud.pause.open()
		world.hud.explore.hide()
	else:
		world._refresh_hud()
	world._capture_mouse(not value and not world.story.talking() and not world.hud.result.visible and world.state != "build")

func open_journal() -> void:
	get_tree().paused = true
	world.hud.pause.hide()
	world.hud.explore.hide()
	world.hud.journal.open(world.campaign)
	world._capture_mouse(false)

func on_key(key: int) -> void:
	if world.state == "intro" or world.mishaps.down:
		return
	if world.hud.pause.visible:
		world.hud.pause.handle_key(key)
	elif world.hud.journal.visible:
		if not world.hud.journal.handle_key(key):
			set_paused(false)
	elif world.story.talking():
		if key == KEY_ESCAPE:
			set_paused(true)
		elif not world.hud.dialogue.handle_key(key):
			return
	elif world.hud.result.visible:
		if key in [KEY_E, KEY_ENTER, KEY_SPACE, KEY_ESCAPE]:
			world.hud.result.hide()
			world._resume()
	elif world.state == "build":
		if key >= KEY_1 and key <= KEY_3:
			world.cycle_slot(key - KEY_1)
		elif key == KEY_ENTER or key == KEY_KP_ENTER:
			world.commit_build()
		elif key == KEY_ESCAPE:
			Audio.sfx(&"ui_back")
			world.workshop.leave()
	elif key == KEY_ESCAPE:
		set_paused(true)
	elif world.state == "explore" and key == KEY_E:
		world._interact()
	elif world.state == "explore" and key == KEY_C:
		world.guide.breathe()
	elif world.state == "explore" and key == KEY_J:
		open_journal()
	else:
		return
	get_viewport().set_input_as_handled()
