extends Node
## Fights and falls: what happens when a creature is beaten, or beats Pip.

const Look = preload("res://src/ui/look.gd")
const Places = preload("res://src/mission/places.gd")
const HOME := Places.HOME

var world: Node3D
var down: bool = false

func setup(new_world: Node3D) -> void:
	world = new_world

func on_slain(species: StringName) -> void:
	world.campaign.xp += 15
	world.campaign.note("Fought off the %s. Moss will say he saw it coming." % species)
	world._share_experience()
	world._save()

## Let him fall before he wakes at home.
func on_defeated() -> void:
	if world.state != "explore" or down:
		return
	down = true
	world.pip.can_move = false
	await get_tree().create_timer(1.4, false).timeout
	down = false
	if world.state == "explore" and not world.story.talking():
		world.pip.can_move = true
		_send_home("I'm all right. I'm all right. ...Give me a minute.")

func on_caught(species: StringName) -> void:
	# When creatures wound Pip instead, `defeated` is what sends him home.
	if world.state != "explore" or down or world.story.talking() or world.pip.health < world.pip.max_health:
		return
	_send_home({&"scorpion": "Too close. Far, far too close.", &"spider": "I've got web on me. I've got web everywhere."}.get(species, "So many legs. Why does anyone need so many legs?"))

func _send_home(line: String) -> void:
	if world.state != "explore":
		return
	if not world.quest.cargo.is_empty():
		var kind := str(world.quest.cargo[-1])
		world.quest.remove(kind)
		world.quest.restock()
		line += " And I dropped the %s." % Look.PART_NAMES[kind].to_lower()
	world.hud.blink()
	world._put_pip(HOME)
	world.pip.reset_vitals()
	world.hud.say("Pip", line)
	world._refresh_hud()
