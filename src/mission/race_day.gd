extends Node
## The race from the story's side: who starts, who came where, and what it costs.

const Look = preload("res://src/ui/look.gd")
const Colonies = preload("res://src/mission/colonies.gd")
const Places = preload("res://src/mission/places.gd")

var world: Node3D
var invited := ""
var last_place: int = 0
var last_time: float = 0.0
var _mood: Dictionary = {}
var _finish: Dictionary = {}

func setup(new_world: Node3D) -> void:
	world = new_world
	world.race.staged.connect(_on_staged)

func _process(delta: float) -> void:
	if world.state == "race" and world.race.active:
		world.hud.race.update(world.race, delta)

## The pigeon has the picture to itself: no readings, and bars above and below.
func _on_staged(on: bool) -> void:
	world.hud.race.visible = not on and world.race.active
	world.hud.dialogue.curtain(on, not on)

## The chase lens owns a copy with shorter haze and stronger contact shadows.
## Update its light from the yard without accumulating gain or replacing the lens.
func sync_lighting(yard: Environment, lens: Environment) -> void:
	if lens == null or lens == yard:
		return
	lens.ambient_light_color = yard.ambient_light_color
	lens.ambient_light_energy = yard.ambient_light_energy * 1.28
	lens.ambient_light_sky_contribution = yard.ambient_light_sky_contribution
	lens.fog_light_color = yard.fog_light_color
	lens.fog_light_energy = yard.fog_light_energy
	lens.volumetric_fog_albedo = yard.volumetric_fog_albedo
	lens.adjustment_saturation = yard.adjustment_saturation
	lens.adjustment_contrast = yard.adjustment_contrast

func start(friend := "") -> bool:
	if world.guide.busy():
		return false
	if friend != "" and not world.Games.accepts(world.campaign, friend):
		return false
	if not world.quest.built or world.state != "explore":
		return false
	var staged: bool = world.story.talking() and world.story.dialogue.scene_id in ["confront", "rematch"]
	invited = friend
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
	var first: bool = world.campaign.races == 0 and invited == ""
	world.race.pigeon_due = first
	world.race.laps = 1 if first else world.race.LAPS
	if invited == "":
		world.campaign.flags.erase("pigeon_now")
	world.race.absent = ["onyx"] if world.story.flag("onyx_dead") else []
	if invited != "":
		var loaner: String = invited if invited in ["onyx", "mint", "vale"] else "vale"
		world.race.absent = world.race.RACER_ROLES.filter(func(id): return id != loaner and id != "pip")
	world.race.start(world.quest.design)
	world.hud.race.invited = invited
	if invited != "":
		var cart = world.race.drivers[1]
		var mount = cart.rider_mount()
		var old = mount.get_node("Rider")
		old.name = "Loaner"
		old.hide()
		old.queue_free()
		var rider = _guest_rider()
		rider.name = "Rider"
		mount.add_child(rider)
		# The loaner already has its tiller and footrest.
		rider.position = cart.seat()
		if rider.has_method("play_action"):
			rider.play_action(&"drive")
			rider.set_prop_visible(false)
	world.Games.tune(world)
	world.hud.race.start()
	world._refresh_hud()
	world._capture_mouse(true)
	world._play(&"race")
	if staged and first:
		world.story.camera.grid(world)
	return true

func _guest_rider() -> Node3D:
	if invited == "vesper":
		return preload("res://src/mission/butterfly_guest.gd").new()
	var rider = world.race.AntModel.new()
	for entry in Places.PEOPLE + Places.GRID_LINE:
		if entry.id == invited:
			rider.role = entry.role
			break
	return rider

func finish(place: int, seconds: float) -> void:
	if world.story.camera.grid_index >= 0:
		world.story.camera.finish_grid(true)
	if invited != "":
		invited = ""
		world.race.reset()
		world.hud.race.hide()
		world.pip.show()
		world.pip.camera.make_current()
		world.trolley.show()
		world.board.finish(place == 1, 0)
		return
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
	world.campaign.flags.invite_now = place == 1 and world.campaign.wins == 1
	if world.campaign.flags.invite_now:
		world.campaign.flags.oak_invite = true
		world.campaign.note("Moss has work for me at Oak Commons. Look for M on the map.")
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
	world._record_news()
	world.hud.explore.hide()
	world.hud.result.open(last_place, last_time, _finish.best, world.campaign.land, _finish.change, world.campaign.colonies, _mood, _finish.news)
	world.quest.restock()
	world.campaign.flags.erase("stake")
	world._save()
