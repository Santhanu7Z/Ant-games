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
	# Campaign saves made before the invitation still have their win count.
	if world.campaign.wins > 0:
		world.campaign.flags.oak_invite = true

func breathe() -> void:
	if tracked() == "":
		return
	world.scent.breathe(world.pip.position, goal_at)

const TUNNEL := Vector3(-214, 0, -208)

func canal_open() -> bool:
	return world.story.flag("act_one_told") and world.campaign.land in [3,4,5] and current() == "" and not world.story.flag("retry_story")

func nearest() -> Dictionary:
	if canal_open() and world._flat(world.pip.position, TUNNEL) < REACH:
		return {"type":"tunnel", "prompt":"Follow Juniper to Lotus Landing"}
	if world.story.flag("retry_story") and world._flat(world.pip.position, world.encounters.people.juniper.position) < REACH:
		return {"type": "retry", "prompt": "Retry mission with Juniper"}
	for id in JOBS:
		if available(id):
			var job := _side(id)
			if world._flat(world.pip.position, job.at) < REACH:
				return {"type": "job", "id": id, "prompt": job.task}
	var market := Districts.nearby(world.pip.position, REACH)
	if market != "":
		return {"type": "market", "id": market, "prompt": "Visit " + Districts.TOWNS[market].shop}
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
	var active := tracked()
	if active == "":
		world.scent.hide()
		_goal_text = ""
		return
	var goal := _objective() if active == "story" else _side(active)
	if goal.task != _goal_text or goal.at != goal_at:
		_goal_text = goal.task
		goal_at = goal.at
		world.scent.breathe(world.pip.position, goal_at)

func _target(task: String, at: Vector3, mark: String) -> Dictionary:
	return {"id": "story", "task": task, "at": at, "mark": mark, "done": false}

func _objective() -> Dictionary:
	if canal_open():
		if not world.quest.seaworthy():
			if not Finds.Boats.HULLS.any(world.quest.has):
				var hull = world.quest.pickup("willow_shell")
				if hull:
					return _target("Collect the willow bark canoe", hull.position, "B")
			return _target("Fit a hull at Juniper's bench  ·  V", BENCH, "J")
		return _target("Take the Oak root tunnel", TUNNEL, "L")
	if world.story.flag("retry_story"):
		return _target("Retry with Juniper", world.encounters.people.juniper.position, "J")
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
	return _target("Secure three plots  ·  %d/3" % world.campaign.land, GRID, "R")

# Offers are separate from the accepted job. The map can point to an
# offer, but only a conversation with its owner can accept it.
const JOBS := {
	"moss": {"title": "Due Yesterday", "pay": 25, "reward": "25 marks · Moss +5 · Scout braid",
		"steps": ["Meet Moss at Oak Commons", "Bring leaf crafts and clothes to Ezra at Suncomb", "Take Ezra's receipt to Moss"]},
	"ezra": {"title": "Seal the Deal", "pay": 35, "reward": "35 marks · Juniper +5",
		"steps": ["Talk to Ezra at Suncomb", "Take the guard's beeswax to Juniper", "Return the sealed sample to Ezra"]},
	"dock": {"title": "Water Marks", "pay": 15, "reward": "15 marks · Dock +5",
		"steps": ["Speak with Dock", "Inspect the trail above the pond", "Report back to Dock"]}
}

func completed(id: String) -> bool:
	if id == "dock" and world.campaign.flags.get("errand_dock") in [3, 3.0]:
		return true
	return world.story.flag("paid_" + id)

func current() -> String:
	var id = world.campaign.flags.get("active_job", "")
	return id if id is String and JOBS.has(id) and not completed(id) else ""

func available(id: String) -> bool:
	if not JOBS.has(id) or completed(id) or world.story.flag("retry_story"):
		return false
	if current() != "":
		return current() == id
	if not world.quest.started or not world.quest.built:
		return false
	match id:
		"moss": return world.story.flag("oak_invite")
		"ezra": return completed("moss") and world.story.flag("met_ezra")
		"dock": return world.story.flag("met_dock") and world.story.flag("carts_won")
	return false

func busy() -> bool:
	if current() == "" and not world.story.flag("retry_story"):
		return false
	world.hud.say("Pip", "I've got a job to finish first." if current() != "" else "I should regroup with Juniper.")
	return true

func tracked() -> String:
	if current() != "":
		return current()
	var id = world.campaign.flags.get("waypoint", "")
	if id is String and available(id):
		return id
	if world.story.flag("carts_won"):
		if canal_open():
			return "story"
		for offer in JOBS:
			if available(offer):
				return offer
		return ""
	return "story"

func track(id: String) -> void:
	if current() == "" and (id == "story" or available(id)):
		world.campaign.flags.waypoint = id
		world._save()

func _stage(id: String) -> int:
	if current() != id:
		return 0
	return 2 if world.campaign.flags.get("job_step") in [2, 2.0] else 1

func _side(id: String) -> Dictionary:
	var stage := _stage(id)
	var contact := id
	if stage == 1:
		contact = {"moss":"ezra", "ezra":"juniper", "dock":"trail"}[id]
	var at: Vector3
	match contact:
		"ezra": at = Districts.counter("bee")
		"trail": at = Vector3(-19.5, 0, -29.5)
		_: at = world.encounters.people[contact].position
	return {"id":id, "task":JOBS[id].steps[stage], "title":JOBS[id].title, "reward":JOBS[id].reward,
		"mark":id.left(1).to_upper(), "at":at, "contact":contact, "done":false}

func missions() -> Array:
	if current() != "":
		return [_side(current())]
	var rows := []
	if canal_open():
		var water := _objective()
		water.title = "03   Beyond the Fence"
		water.reward = "Far bank · Plot %d" % (world.campaign.land + 1)
		rows.append(water)
	if not world.story.flag("carts_won"):
		var goal := _objective()
		goal.title = "01   First Wheels"
		goal.reward = "Your race cart · Grid access"
		if world.quest.built or world.campaign.races > 0:
			goal.title = "02   Hold Three Plots"
			goal.reward = "Pond bank · Boat races"
		rows.append(goal)
	for id in JOBS:
		if available(id):
			rows.append(_side(id))
	return rows

func talk_job(id: String) -> void:
	if not available(id):
		return
	var job := _side(id)
	if world._flat(world.pip.position, job.at) >= REACH:
		return
	if job.contact == "trail":
		advance_job(id)
		world.hud.say("Pip", "Dry all the way to the pond trail. I'll tell Dock.")
		return
	if job.contact == "ezra":
		world.encounters.visit_market("bee")
	world.story.begin("job_%s_%d" % [id, _stage(id)], job.contact)

func advance_job(id: String) -> void:
	if not available(id) or world._flat(world.pip.position, _side(id).at) >= REACH:
		return
	var stage := _stage(id)
	var flags: Dictionary = world.campaign.flags
	flags.erase("waypoint")
	if stage < 2:
		flags.active_job = id
		flags.job_step = stage + 1
		if stage == 1 and id == "moss":
			flags.met_ezra = true
		world.campaign.note(JOBS[id].title + " — " + _side(id).task)
	else:
		flags["paid_" + id] = true
		flags.erase("active_job")
		flags.erase("job_step")
		world.campaign.marks += JOBS[id].pay
		world.campaign.award("juniper" if id == "ezra" else id, 5)
		if id == "moss":
			world.quest.inventory.scout_braid = 1
		world.campaign.note(JOBS[id].title + " complete — " + JOBS[id].reward)
	world.quest.store()
	world._save()

func fail() -> String:
	var id := current()
	var flags: Dictionary = world.campaign.flags
	var title := ""
	if id != "":
		title = JOBS[id].title
		flags.erase("active_job")
		flags.erase("job_step")
	elif world.quest.started and not world.story.flag("carts_won") and not world.story.flag("retry_story"):
		title = missions()[0].title
		flags.retry_story = true
	else:
		return ""
	flags.erase("waypoint")
	var message := "Mission lost — " + title
	world.campaign.note(message)
	world._save()
	return message
