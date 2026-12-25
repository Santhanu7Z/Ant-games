extends Node
## Juniper's bench: choosing parts, turning the cart over, and building it.

const Build = preload("res://src/build_design.gd")
const Audio = preload("res://src/audio/audio.gd")
const Places = preload("res://src/mission/places.gd")
const BENCH := Places.BENCH

var world: Node3D
var camera := Camera3D.new()

func setup(new_world: Node3D) -> void:
	world = new_world
	camera.fov = 39.0
	add_child(camera)

func _process(delta: float) -> void:
	if world.state == "build":
		world.trolley.rotate_y((float(Input.is_physical_key_pressed(KEY_D)) - float(Input.is_physical_key_pressed(KEY_A))) * delta * 2.1)

func open() -> bool:
	if world.state != "explore" or not world.quest.started:
		return false
	if not world.quest.can_build():
		var names := {"chassis": "a frame", "wheels": "wheels", "propulsion": "a drive"}
		var missing := " and ".join(world.quest.missing_slots().map(func(slot): return names[slot]))
		var unloaded: bool = not world.quest.cargo.is_empty()
		world.quest.unload()
		world.show_cargo()
		world.hud.say("Juniper", ("Good, I can use those. " if unloaded else "") + "I still need %s." % missing)
		return false
	world.quest.fit_design()
	world.quest.unload()
	world.state = "build"
	world.hud.hush()
	world.scent.visible = false
	world.pip.can_move = false
	world.pip.hide()
	world.trolley.follow_enabled = false
	world.trolley.position = BENCH + Vector3(0, 0.68, 0)
	world.trolley.rotation.y = PI / 2
	world.show_cargo()
	world.trolley.set_design(world.quest.design)
	camera.position = world.trolley.position + Vector3(2.6, 1.9, 3.1)
	camera.look_at(world.trolley.position + Vector3(0.1, 0.3, -0.1))
	camera.h_offset = 0.95
	camera.make_current()
	world.encounters.set_paused(true)
	world._capture_mouse(false)
	world._refresh_hud()
	world.hud.workshop.open(world.quest.design, world.quest.inventory)
	world._play(&"workshop")
	return true

func cycle(slot_index: int) -> void:
	if world.state == "build" and slot_index >= 0 and slot_index < Build.SLOTS.size() and world.quest.cycle(slot_index):
		_design_changed()

func pick(slot_index: int, kind: String) -> void:
	if world.state == "build" and world.quest.has(kind):
		world.quest.design[Build.SLOTS[slot_index]] = kind
		_design_changed()

func _design_changed() -> void:
	world.trolley.set_design(world.quest.design)
	world.hud.workshop.refresh(world.quest.design, world.quest.inventory)
	Audio.sfx(&"ui_move")

func commit() -> bool:
	if world.state != "build" or not Build.validate(world.quest.design, world.quest.inventory):
		return false
	var first: bool = not world.quest.built
	world.quest.built = true
	Audio.sfx(&"craft", BENCH)
	leave()
	if first:
		world.hud.say("Juniper", "It rolls! It's a bit stiff on the left. Go on over to the grid, I'll bring the hammer.")
	world._save()
	return true

func leave() -> void:
	world.state = "explore"
	world.hud.workshop.hide()
	world.pip.show()
	world.pip.camera.make_current()
	if world.quest.built:
		world.trolley.set_design(world.quest.design)
	world.trolley.position = world._on_ground(world.pip.position + world.pip.global_basis.z * 2.0)
	world._hitch()
	world._resume()
	world._play(&"explore")
