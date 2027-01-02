extends Node
## Joins conversations to the game: answers their conditions, carries out
## their effects, and frames the speakers. Knows the world; nothing here is UI.
const Build = preload("res://src/build_design.gd")
const Finds = preload("res://src/mission/finds.gd")
const Dialogue = preload("res://src/mission/dialogue.gd")
const Places = preload("res://src/mission/places.gd")
const ConversationCamera = preload("res://src/mission/conversation_camera.gd")
const Audio = preload("res://src/audio/audio.gd")
const Look = preload("res://src/ui/look.gd")
const SCENES := [
	preload("res://src/mission/scenes_jobs.gd").SCENES,
	preload("res://src/mission/scenes_markets.gd").SCENES,
	preload("res://src/mission/scenes_commons.gd").SCENES,
	preload("res://src/mission/scenes_rivals.gd").SCENES,
	preload("res://src/mission/scenes_race.gd").SCENES,
	preload("res://src/mission/scenes_home.gd").SCENES,
]
## Conversations that happen in front of everyone on the grid.
const PUBLIC := ["confront", "rematch", "result"]
## Conversations by lantern light at the bench.
const EVENINGS := ["evening", "evening_late", "act_one"]

var world
var dialogue
var camera
var other: Node3D
var _headings := {}
var _speaker: Node3D
var _mark: Node3D
var _home: Transform3D
var _parked_offstage := false
var _listener: Node3D
var _gaze: Vector3
var _nod := 0.0
var _skipping := false
var _speech_left := 0.0

func setup(owner_world) -> void:
	set_process(false)
	world = owner_world
	dialogue = Dialogue.new()
	add_child(dialogue)
	for set in SCENES:
		dialogue.scenes.merge(set)
	dialogue.query = query
	dialogue.effect = effect
	dialogue.line.connect(_on_line)
	dialogue.closed.connect(_on_closed)
	camera = ConversationCamera.new()
	add_child(camera)

func talking() -> bool:
	return dialogue.active

## Which conversation a person has to offer at the moment.
func scene_for(id: String) -> String:
	match id:
		"juniper":
			if world.quest.started and rebuilding() and not flag("evening_told"):
				return "evening"
			return "juniper_parts" if world.quest.started else "juniper_meet"
		"moss":
			return "moss_after" if flag("met_moss") else "moss_meet"
		"burl":
			return "burl_after" if flag("patrol") and not flag("patrol=sneaked") else "patrol"
		"thistle":
			return grid_scene() if world.quest.built else "thistle"
	for entry in Places.PEOPLE:
		if entry.id == id:
			return entry.scene
	return ""

## Between the lost first race and the new cart.
func rebuilding() -> bool:
	return flag("rebuild=due")

func grid_scene() -> String:
	return "rematch" if flag("confronted") else "confront"

func begin(scene: String, with: String = "", values: Dictionary = {}) -> bool:
	if camera.grid_index >= 0:
		camera.finish_grid(true)
	if not dialogue.scenes.has(scene):
		return false
	if dialogue.active:
		dialogue.stop()
	camera.open(world)
	if scene in PUBLIC:
		world.encounters.gather(true, true)
		world.pip.position = Places.GRID_SIDE
		with = "ember"
	elif scene in EVENINGS:
		world.evening.fall(Places.LANTERN)
		world.encounters.sit(["juniper", "moss", "dock"] if scene == "act_one" else ["juniper"])
		world._put_pip(Places.EVENING.pip)
		with = "juniper"
	# The results circle shares the returning cart's parking spot.
	_parked_offstage = scene == "result" and world.trolley.visible
	if _parked_offstage:
		world.trolley.hide()
	if scene == "juniper_meet" or (scene == "result" and (flag("pigeon_now") or flag("invite_now"))):
		_mark = world.encounters.actor("moss")
		_home = _mark.global_transform
		_mark.global_position = world._on_ground(Vector3(3.7, 0, -3.05) if scene == "juniper_meet" else Vector3(14.2, 0, -7.4))
		_attend(_mark)
	if scene == "juniper_meet" and not world.quest.started:
		world.trolley.show()
	other = world.encounters.actor(with) if with != "" else null
	world.enter_conversation(other)
	if other != null:
		_attend(other)
	return dialogue.start(scene, values)

func flag(name: String) -> bool:
	return dialogue.holds(name)

func query(name: String) -> Variant:
	var quest = world.quest
	var campaign = world.campaign
	if name.begins_with("has:"):
		return quest.has(name.substr(4))
	match name:
		"mission_started": return quest.started
		"built": return quest.built
		"can_build": return quest.can_build()
		"spare": return quest.spares()
		"cargo": return quest.cargo.duplicate()
		"land": return campaign.land
		"place": return world.race_day.last_place
		"last_place": return campaign.flags.get("last_place", 0)
		"nth": return Look.ordinal(world.race_day.last_place)
		"time": return Look.clock(world.race_day.last_time)
		"frame", "wheels":
			var shown: Array = Build.Assembly.layout(quest.design).filter(func(p): return p.use.role in ["wheel", "skid"])
			var id: String = quest.design.get("base", "spoon") if name == "frame" or shown.is_empty() else shown[0].id
			return Finds.title(id) if name == "frame" else Finds.say(id)
		"rumour":
			for i in range(campaign.journal.size() - 1, -1, -1):
				if campaign.journal[i].kind == "world":
					return str(campaign.journal[i].text)
			return "I haven't got any news about the other colonies today."
		"scent_key": return "RB" if world.gamepad.in_use else "G"
		"tansy_line":
			if not campaign.flags.has("first_race"):
				return "Is my brother's pole on the cart yet? I'd like to come and see it."
			return "I saw my brother's pole on your cart when you won. He would have loved that. Thank you, Pip." if campaign.flags.get("carts_won", false) else "I saw my brother's pole on your cart. I'm sorry you lost. Please try again, Pip."
	return campaign.flags.get(name, "")

func effect(kind: String, value: Variant) -> void:
	var campaign = world.campaign
	match kind:
		"set":
			campaign.flags.merge(value, true)
		"rel":
			for shift in value:
				campaign.colonies.shift(shift[0], shift[1], int(shift[2]))
		"give":
			var item: Node3D = world.quest.pickup(str(value))
			if item != null:
				world.collect(item)
		"take":
			world.quest.remove(str(value))
			world.show_cargo()
		"note":
			campaign.note(str(value), "pip")
		"sfx":
			Audio.sfx(StringName(value))
		"call":
			if str(value).begins_with("job_"):
				world.guide.advance_job(str(value).trim_prefix("job_"))
				return
			world.story_call(str(value))

# Turn after Pip has been moved clear of the speaker. Keep patrol headings
# for the sight cones and formation when play resumes.
func _attend(actor: Node3D) -> void:
	if actor == world.pip:
		return
	if not _headings.has(actor):
		_headings[actor] = actor.rotation.y
	actor.set_locomotion(0.0, true)
	var direction: Vector3 = actor.get_parent().to_local(world.pip.global_position) - actor.position
	if Vector2(direction.x, direction.z).length_squared() > 0.0001:
		actor.rotation.y = atan2(-direction.x, -direction.z)
	actor.look_at_point(world.pip.global_position + Vector3.UP * 1.1)

func skip() -> void:
	if not dialogue.active:
		return
	var here: String = dialogue.scene_id
	_skipping = true
	for i in dialogue.scenes[here].size():
		if not dialogue.active or dialogue.scene_id != here or not dialogue.options.is_empty():
			break
		dialogue.advance()
	_skipping = false

func _finish_line() -> void:
	if is_instance_valid(_listener):
		_listener.look_at_point(_gaze)
	_listener = null
	if is_instance_valid(_speaker):
		_speaker.play_action(&"idle")
	_speaker = null
	set_process(false)

# Holding a subtitle open shouldn't loop the speaking gesture forever.
func _process(delta: float) -> void:
	if is_instance_valid(_listener) and _nod < 0.68:
		_nod = minf(_nod + delta, 0.68)
		_listener.look_at_point(_gaze - Vector3.UP * sin(_nod * PI / 0.68) * 0.38)
	_speech_left -= delta
	if _speech_left <= 0.0:
		_finish_line()

func _on_line(step: Dictionary, text: String, options: Array) -> void:
	_finish_line()
	if _skipping and options.is_empty():
		return
	world.hud.dialogue.show_line(step, text, options)
	var who := str(step.get("who", "pip"))
	var speaker: Node3D = world.encounters.actor(who)
	if speaker == null:
		return
	var model = world.pip.visual if who == "pip" else speaker
	if not text.is_empty() or step.has("act"):
		_speaker = model
		model.play_action(StringName(step.get("act", "talk")))
		_speech_left = clampf(text.length() / 16.0, 1.0, 8.0)
		set_process(true)
	model.set_expression(StringName(step.get("mood", "neutral")))
	if step.has("to_actor"):
		other = world.encounters.actor(step.to_actor)
		_attend(other)
	if who != "pip":
		other = speaker
		_attend(speaker)
	if other != null:
		world.face_pip(other.global_position)
		world.pip.visual.look_at_point(other.global_position + Vector3.UP * 1.2)
		_listener = other if who == "pip" else world.pip.visual
		_gaze = speaker.global_position + Vector3.UP * 1.16
		_nod = 0.0
	if step.get("shot") == "reaction" and _mark != null:
		_mark.set_expression(&"sad" if dialogue.scene_id == "result" else &"happy")
		_mark.look_at_point(_gaze)
		camera.frame(world.pip, _mark, _mark, {"shot": "close"})
	else:
		camera.frame(world.pip, other, speaker, step)

func _on_closed(scene: String) -> void:
	world.hud.dialogue.close()
	if _mark != null:
		_mark.global_transform = _home
		_mark.set_expression(&"neutral")
		_mark = null
	if _parked_offstage:
		world.trolley.show()
		_parked_offstage = false
	if scene == "juniper_meet" and not world.quest.started:
		world.trolley.hide()
	_finish_line()
	world.pip.visual.look_at_point(null)
	for actor in _headings:
		if is_instance_valid(actor):
			actor.rotation.y = _headings[actor]
			actor.look_at_point(null)
	_headings.clear()
	other = null
	world.leave_conversation(scene)
	camera.close(world.pip.camera if world.pip.camera.current else null, _skipping)
