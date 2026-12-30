extends Node
## What Pip can reach, what he should do next, and the way there.

const Finds = preload("res://src/mission/finds.gd")
const Places = preload("res://src/mission/places.gd")
const REACH := 2.4
const BENCH := Places.BENCH
const GRID := Places.GRID

var world: Node3D
var goal_at := Vector3.ZERO
var _goal_text: String = ""

func setup(new_world: Node3D) -> void:
	world = new_world

func breathe() -> void:
	world.scent.breathe(world.pip.position, goal_at)

func nearest() -> Dictionary:
	var best: Dictionary = {}
	var distance := REACH
	for item in world.quest.pickups:
		var d: float = world._flat(world.pip.position, item.position)
		if d < distance:
			var kind := str(item.get_meta("part"))
			var entry := Places.part(kind)
			distance = d
			best = {"type": "pickup", "node": item, "prompt": "Pick up the %s" % Finds.load_name(kind)}
			if entry.has("scene") and not world.story.flag(entry.settled) and world.encounters.people[entry.scene if entry.scene != "match" else "knot"].visible:
				best.scene = entry.scene
				best.with = entry.scene if entry.scene != "match" else "knot"
				best.prompt = "Ask about the %s" % Finds.load_name(kind)
	var person: Dictionary = world.encounters.nearest(world.pip.position, distance)
	if not person.is_empty():
		distance = person.distance
		best = {"type": "person", "id": person.id, "prompt": person.prompt}
	if world._flat(world.pip.position, BENCH) < minf(REACH + 0.4, distance):
		best = {"type": "bench", "prompt": "Work at Juniper's bench"}
	if world.quest.built and world.quest.hitched and best.get("type", "") != "bench" and world._flat(world.pip.position, GRID) < 4.2:
		best = {"type": "race", "prompt": "Step up to the grid"}
	if not world.story.flag("peg") and world._flat(world.pip.position, Places.PEG) < REACH:
		best = {"type": "peg", "prompt": "Pull it out of the moss"}
	if best.is_empty() and world.quest.built and world.trolley_in_reach():
		return {"type": "drive", "prompt": "Drive your cart"}
	if best.is_empty() and world.quest.started and not world.quest.hitched and world.trolley_in_reach():
		best = {"type": "trolley", "prompt": "Take the trolley (R)"}
	return best

func point() -> void:
	var goal := _objective()
	if goal[0] != _goal_text:
		_goal_text = goal[0]
		goal_at = goal[1]
		world.scent.breathe(world.pip.position, goal_at)
	goal_at = goal[1]
	var line: Vector3 = (world.scent.heading(world.pip.position, goal_at) - world.pip.position).rotated(Vector3.UP, -world.pip.yaw)
	world.hud.set_objective(_goal_text, world._flat(world.pip.position, goal_at), atan2(line.x, -line.z))

func _objective() -> Array:
	if not world.quest.started:
		return ["Find Juniper", Places.PEOPLE[0].at]
	if world.story.rebuilding() and not world.quest.built and world.quest.can_build():
		return ["Rebuild the cart with Juniper", BENCH]
	if not world.quest.built:
		if world.quest.can_build():
			return ["Build the cart at Juniper's bench", BENCH]
		var names := {"base": "something to build on", "rolls": "things that roll", "goes": "something to make it go"}
		var wanted: Array = world.quest.gaps().map(func(gap): return names[gap])
		var text: String = wanted[0] if wanted.size() == 1 else "parts for the cart"
		var part: Node3D = world.quest.next_part(world.pip.position)
		return ["Find " + text, part.position if part != null else BENCH]
	if not world.story.flag("first_race"):
		return ["Go to the grid", GRID]
	if not world.story.flag("carts_won"):
		return ["Beat Ember at the grid", GRID]
	if not world.quest.has("seed_propeller") and world.campaign.region_open(4) and world.quest.pickup("seed_propeller") != null:
		return ["Bring back the winged seed", Places.part("seed_propeller").at]
	return ["Race for fun at the grid", GRID]
