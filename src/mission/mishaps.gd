extends Node
## Fights and falls: what happens when a creature is beaten, or beats Pip.

const Finds = preload("res://src/mission/finds.gd")
const Places = preload("res://src/mission/places.gd")
const HOME := Places.HOME

var world: Node3D
var down: bool = false

func setup(new_world: Node3D) -> void:
	world = new_world

func on_slain(species: StringName) -> void:
	world.campaign.xp += 15
	world.campaign.note("Fought off the %s." % species)
	world._share_experience()
	world._save()

## Let him fall before he wakes at home.
func on_defeated() -> void:
	if world.state != "explore" or down or world.story.talking():
		return
	down = true
	var lost: String = world.guide.fail()
	world.pip.can_move = false
	var dropped := _drop_load()
	await get_tree().create_timer(1.4, false).timeout
	down = false
	if world.state == "explore" and not world.story.talking():
		world.pip.can_move = true
		_send_home(lost if lost != "" else "I'm all right. I need to sit down.", dropped)

func on_caught(species: StringName) -> void:
	# When creatures wound Pip instead, `defeated` is what sends him home.
	if world.state != "explore" or down or world.story.talking() or world.pip.health < world.pip.max_health:
		return
	var lines := {&"scorpion": "That was too close.", &"spider": "I can't get this web off."}
	_send_home(lines.get(species, "It's faster than it looks."), _drop_load())

## Commit the loss before the fall timer so a restart cannot restore it.
func _drop_load() -> String:
	if world.quest.cargo.is_empty():
		return ""
	var kind := str(world.quest.cargo[-1])
	world.quest.remove(kind)
	world.quest.restock()
	world._save()
	return kind

func _send_home(line: String, dropped: String) -> void:
	if not dropped.is_empty():
		line += " I dropped the %s." % Finds.load_name(dropped)
	world.hud.blink()
	world._put_pip(HOME)
	world.pip.reset_vitals()
	world.hud.say("Pip", line)
	world._refresh_hud()
