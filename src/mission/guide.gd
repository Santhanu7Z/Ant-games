extends Node
## What Pip can reach, what he should do next, and the way there.

const Finds = preload("res://src/mission/finds.gd")
const Places = preload("res://src/mission/places.gd")
const Districts = preload("res://src/environment/district_plan.gd")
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
	var market := Districts.nearby(world.pip.position, REACH)
	if market != "":
		return {"type": "market", "id": market, "prompt": "Visit " + Districts.TOWNS[market].shop}
	var active := tracked()
	if active != "story":
		var job := _side(active)
		if world._flat(world.pip.position, job.at) < REACH:
			return {"type": "job", "id": active, "prompt": job.task}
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
		if world.quest.started and JOBS.has(person.id) and not completed(person.id):
			best.prompt += "   ·   M for side mission"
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
	var active := tracked()
	var goal := _objective() if active == "story" else _side(active)
	if goal.task != _goal_text or goal.at != goal_at:
		_goal_text = goal.task
		goal_at = goal.at
		world.scent.breathe(world.pip.position, goal_at)

func _target(task: String, at: Vector3, mark: String) -> Dictionary:
	return {"id": "story", "task": task, "at": at, "mark": mark, "done": false}

func _objective() -> Dictionary:
	if not world.quest.started:
		return _target("Find Juniper", world.encounters.people.juniper.position, "J")
	if not world.quest.hitched and world.state == "explore" and not world.story.flag("carts_won"):
		return _target("R  ·  Retrieve the trolley", world.trolley.position, "C")
	if not world.quest.built:
		if world.quest.can_build():
			if world.story.rebuilding():
				return _target("Rebuild the cart with Juniper", BENCH, "J")
			return _target("Build the cart at Juniper's bench", BENCH, "J")
		if world.quest.cargo.size() >= world.quest.CAPACITY:
			return _target("Unload the trolley at the bench", BENCH, "J")
		var item: Node3D = world.quest.next_part(world.pip.position)
		if not item:
			return _target("Ask Juniper about parts", BENCH, "J")
		var entry := Places.part(str(item.get_meta("part")))
		var part := Finds.load_name(entry.id)
		if entry.has("scene") and not world.story.flag(entry.settled):
			var person: String = "knot" if entry.scene == "match" else entry.scene
			if world.encounters.people[person].visible:
				return _target("Ask %s about the %s" % [person.capitalize(), part], item.position, person.left(1).to_upper())
		return _target("Collect the " + part, item.position, "P")
	if not world.story.flag("first_race"):
		return _target("Go to the grid", GRID, "R")
	if not world.story.flag("carts_won"):
		return _target("Beat Ember  ·  B for Games", GRID, "R")
	if world.campaign.land == 1:
		return _target("Defend the Great Oak  ·  B", GRID, "R")
	return _target("B  ·  %s  %d/10" % [world.Games.SPORTS[world.Games.sport(world.campaign.land)], world.campaign.land], GRID, "R")

# Each route begins and ends at the live character, even if they have moved.
const FRIENDSHIP_GAIN := 5
const JOBS := {
	"moss": {"title": "The eastern patrol", "reward": "scout_braid",
		"stops": [Vector3(30, 0, 8), Vector3(42, 0, -15)],
		"steps": ["Check the south bend", "Scout the eastern fork"],
		"brief": "Check both bends for patrols. Start south of the grid."},
	"dock": {"title": "Water marks",
		"stops": [Vector3(-19.5, 0, -29.5)],
		"steps": ["Inspect the trail above the pond"],
		"brief": "See how far the water came up the trail above the pond."}
}

func _stage(id: String) -> int:
	var value = world.campaign.flags.get("errand_" + id, 0)
	return int(value) if value is float or value is int else 0

func tracked() -> String:
	var id = world.campaign.flags.get("tracking", "story")
	if id is String and JOBS.has(id) and world.quest.started and not completed(id):
		return id
	return "story"

func completed(id: String) -> bool:
	return _stage(id) > JOBS[id].stops.size() + 1

func track(id: String) -> void:
	world.campaign.flags.tracking = id
	world._save()

func _side(id: String) -> Dictionary:
	var job: Dictionary = JOBS[id]
	var stage := _stage(id)
	var person: Node3D = world.encounters.people[id]
	var at := person.position
	var task := "Talk to " + id.capitalize()
	if stage > 0 and stage <= job.stops.size():
		at = job.stops[stage - 1]
		task = job.steps[stage - 1]
	elif completed(id):
		task = "Completed"
	elif stage > 0:
		task = "Report to " + id.capitalize()
	return {"id": id, "title": job.title, "task": task, "at": at, "mark": id.left(1).to_upper(),
		"done": completed(id)}

func missions() -> Array:
	var goal := _objective()
	goal.title = "01   Gather cart parts"
	if world.story.flag("carts_won"):
		goal.title = "The territory games"
	elif world.story.flag("first_race"):
		goal.title = "03   The comeback"
	elif world.quest.started and (world.quest.built or world.quest.can_build()):
		goal.title = "02   Assemble & race"
	var rows := [goal]
	if world.quest.started:
		for id in JOBS:
			rows.append(_side(id))
	return rows

func advance_job(id: String) -> void:
	if id != tracked() or id == "story" or world._flat(world.pip.position, _side(id).at) >= REACH:
		return
	var job: Dictionary = JOBS[id]
	var stage := _stage(id) + 1
	world.campaign.flags["errand_" + id] = stage
	var message: String = job.brief
	if completed(id):
		world.campaign.flags.tracking = "story"
		world.campaign.award(id, FRIENDSHIP_GAIN)
		message = "Thanks, Pip. I can send the workers down that trail again."
		if job.has("reward"):
			world.quest.inventory[job.reward] = 1
			message = "I left you a %s at Juniper's bench. Thanks, Pip." % Finds.Catalogue.title(job.reward).to_lower()
	elif stage > 1:
		message = _side(id).task + "."
		if id == "dock":
			message = "Dry all the way to the pond trail. I'll tell Dock."
		elif stage == 3:
			message = "Two clear bends. Time to report to Moss."
	world.hud.say(id.capitalize() if stage == 1 or completed(id) else "Pip", message)
	var entry: String = job.title + " — " + message
	if completed(id):
		entry += "  ·  %s +%d" % [id.capitalize(), FRIENDSHIP_GAIN]
	world.campaign.note(entry)
	world.quest.store()
	world._save()
