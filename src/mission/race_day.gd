extends Node
## The race from the story's side: who starts, who came where, and what it costs.

const Look = preload("res://src/ui/look.gd")
const Colonies = preload("res://src/mission/colonies.gd")
const Places = preload("res://src/mission/places.gd")

var world: Node3D
var last_place: int = 0
var last_time: float = 0.0
var _mood: Dictionary = {}
var _finish: Dictionary = {}

func setup(new_world: Node3D) -> void:
	world = new_world

func _process(delta: float) -> void:
	if world.state == "race" and world.race.active:
		world.hud.race.update(world.race, delta)

func start() -> bool:
	if not world.quest.built or world.state != "explore":
		return false
	world.state = "race"
	if world.story.talking():
		world.story.dialogue.stop()
	world.hud.result.hide()
	world.hud.hush()
	for id in Colonies.RIVALS:
		_mood[id] = world.campaign.colonies.relation("leafcutter", id)
	world.pip.can_move = false
	world.pip.hide()
	world.trolley.hide()
	world.encounters.gather(false)
	world.encounters.set_paused(true)
	world.scent.visible = false
	var first: bool = world.campaign.races == 0
	world.race.pigeon_due = first
	world.race.laps = 1 if first else world.race.LAPS
	world.campaign.flags.erase("pigeon_now")
	world.race.absent = ["onyx"] if world.story.flag("onyx_dead") else []
	world.race.start(world.quest.design)
	world.Games.tune(world)
	world.hud.race.start()
	world._refresh_hud()
	world._capture_mouse(true)
	world._play(&"race")
	return true

func finish(place: int, seconds: float) -> void:
	var order := _finishing_order(place)
	var taken: int = world.race.sim.ambush.victim if world.race.sim != null else -1
	if taken >= 0:
		world.campaign.flags.pigeon_now = true
		world.campaign.flags.onyx_dead = true
		world.campaign.colonies.fall("Onyx")
		world.campaign.note("I was winning the race when a pigeon landed on the track. Its wings blew me off the course, and it ate Onyx, the carpenter driver. He's dead.", "world")
	var land_before: int = world.campaign.land
	if world.campaign.races == 0:
		place = maxi(2, place)
	world.campaign.apply_result(place)
	world.campaign.flags.two_held = world.campaign.land == 2
	world.campaign.flags.oak_only = world.campaign.land == 1
	world._share_experience()
	last_place = place
	last_time = seconds
	var best: bool = world.campaign.best_time <= 0.0 or seconds < world.campaign.best_time
	if best:
		world.campaign.best_time = seconds
	world.campaign.flags.last_place = place
	world.campaign.flags.erase("talked_after")
	world.campaign.note("I finished the race in %s place, in %s." % [Look.ordinal(place), Look.clock(seconds)])
	_finish = {"best": best and world.campaign.races > 1, "change": world.campaign.land - land_before, "news": world.campaign.colonies.after_race(order, world.campaign.land - land_before)}
	world.campaign.note(_finish.news, "world")
	world.state = "explore"
	world.race.reset()
	world.hud.race.hide()
	world.pip.show()
	world.trolley.show()
	world._hitch()
	world._put_pip(Places.GRID_SIDE)
	world.trolley.position = world._on_ground(Places.GRID_SIDE + Vector3(-2.4, 0, 1.4))
	world._play(&"victory" if place == 1 else &"defeat")
	world.story.begin("result")

func _finishing_order(place: int) -> Array:
	var racers := range(world.race.positions.size())
	if racers.is_empty():
		return []
	var rank := func(i: int) -> float:
		if i == 0:
			return place - 0.5
		if world.race.sim != null and world.race.sim.ambush.victim == i:
			return 200000.0
		var time: float = world.race.finish_times[i] if world.race.finish_times.size() > i else -1.0
		return time if time >= 0.0 else 100000.0 - world.race.positions[i]
	var rivals := racers.slice(1)
	rivals.sort_custom(func(a, b): return rank.call(a) < rank.call(b))
	rivals.insert(clampi(place - 1, 0, rivals.size()), 0)
	return rivals.map(func(i): return Colonies.RACER_COLONY[world.race.RACER_ROLES.find(world.race.sim.bodies[i].rider)])

func reckon() -> void:
	if not world.story.flag("first_race") and not world.story.flag("carts_won"):
		# The cart is taken apart and built again that evening.
		world.campaign.flags.rebuild = "due"
		world.quest.built = false
	world.campaign.flags.first_race = true
	world._tell_news(false)
	world.hud.explore.hide()
	world.hud.result.open(last_place, last_time, _finish.best, world.campaign.land, _finish.change, world.campaign.colonies, _mood, _finish.news)
	world.quest.restock()
	world.campaign.flags.erase("stake")
	world._save()
