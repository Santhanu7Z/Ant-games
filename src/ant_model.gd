extends Node3D
## A sculpted, skinned character. Faces local -Z with its feet at y = 0.
## Set role before adding this node to the scene. The parts live in src/characters/.
##
## Moving: call set_locomotion every frame. Acting: play_action, set_expression, look_at_point.
## In `sit` and `drive` the origin is the seat surface: put the node on the seat, legs reach forward.

signal action_finished(action: StringName)

const Library = preload("res://src/characters/ant_library.gd")
const Blender = preload("res://src/characters/ant_blender.gd")
const Life = preload("res://src/characters/ant_life.gd")

const ROLES: Array[String] = ["pip", "juniper", "moss", "elder", "ember", "onyx", "vale", "mint",
	"worker_leafcutter", "soldier_leafcutter", "soldier_fire", "soldier_carpenter", "soldier_weaver", "soldier_trapjaw"]
## The last three are extras beyond the contract: a second strike, an evade, and leaning into a cart rope.
const ACTIONS: Array[StringName] = [&"idle", &"talk", &"wave", &"point", &"cheer", &"attack", &"hurt", &"fall",
	&"carry", &"sit", &"mourn", &"celebrate", &"drive", &"attack2", &"dodge", &"pull"]
## roll_forward and roll_back play too, on models exported with them: see has_clip.
const EXPRESSIONS: Array[StringName] = [&"neutral", &"happy", &"sad", &"angry", &"determined", &"surprised", &"afraid", &"terrified"]

@export var role: String = "pip"
@export var animate: bool = true:
	set(value):
		animate = value
		if _blend:
			_blend.tree.active = value

## What the character stands at, head included, antennae and hats extra.
var height: float = 1.5
var skeleton: Skeleton3D

var _blend: Blender
var _life: Life
var _dozing := false
var _prop: MeshInstance3D
var _painted: Array[MeshInstance3D] = []
var _glow: OmniLight3D ## light carried in the prop, such as Pip's amber
var _hands: Dictionary = {}
var _appearance_parts: Dictionary = {}
var _appearance_sockets: Dictionary = {}
var _ankle := 0.07
var _feet: Array[int] = []
var _press: Array[Decal] = [] ## soft contact darkening under each foot

func _ready() -> void:
	var shown := Library.resolve(role)
	var info: Dictionary = Library.table()[shown]
	height = info.height
	_ankle = 0.07 * height / 1.47
	var body: Node3D = Library.scene(shown).instantiate()
	body.name = "Rig"
	add_child(body)
	skeleton = body.find_children("*", "Skeleton3D", true, false)[0]
	_feet = [skeleton.find_bone("foot_r"), skeleton.find_bone("foot_l")]
	var mouth: MeshInstance3D
	var eyes: MeshInstance3D
	for mesh: MeshInstance3D in body.find_children("*", "MeshInstance3D", true, false):
		match str(mesh.name):
			"Lenses":
				mesh.material_override = Library.material("juniper_lens")
				mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			"Eyes":
				mesh.material_override = Library.material("ant_eye")
				mesh.set_instance_shader_parameter(&"iris_size", info.iris)
				eyes = mesh
			"Mouth":
				mesh.material_override = Library.material("ant_mouth")
				mouth = mesh
			_:
				mesh.material_override = Library.material("ant", info.skin)
				_painted.append(mesh)
		if mesh.name == "Hair":
			mesh.set_instance_shader_parameter(&"crest", 1.0)
		if shown == "pip" and mesh.name in ["Body", "Hair", "Cape"]:
			_appearance_parts[str(mesh.name)] = mesh
		if mesh.name == "Prop":
			_prop = mesh
		# Own layer, so the contact shadow falls on the ground and not on the feet.
		mesh.layers = 2
		# Skinned bounds come from the rest pose; widen them for raised arms, staffs and capes.
		mesh.custom_aabb = AABB(Vector3(-1.1, -0.5, -1.3) * height, Vector3(2.2, 2.7, 2.6) * height)
	_blend = Blender.new()
	_blend.setup(body.find_children("*", "AnimationPlayer", true, false)[0], skeleton, info)
	_blend.finished.connect(func(action: StringName) -> void: action_finished.emit(action))
	_blend.tree.active = animate
	if info.has("light"):
		_glow = OmniLight3D.new()
		_glow.light_color = Color(info.light.color)
		_glow.light_energy = info.light.energy
		_glow.omni_range = info.light.range
		_glow.omni_attenuation = 0.9
		_glow.light_specular = 0.6
		_glow.shadow_enabled = false
		_glow.position = Vector3(info.light.at[0], info.light.at[1], info.light.at[2])
		hand("r").add_child(_glow)
	for side in ["r", "l"]:
		var decal := Decal.new()
		decal.texture_albedo = Library.contact()
		decal.size = Vector3(0.24, 0.30, 0.34) * height / 1.47
		decal.cull_mask = 1
		add_child(decal)
		_press.append(decal)
	_life = Life.new()
	_life.name = "Life"
	_life.prepare(skeleton, info, mouth)
	_life.eyes = eyes
	skeleton.add_child(_life)
	if shown == "vale":
		var threads := preload("res://src/characters/vale_map.gd").new()
		skeleton.add_child(threads)
		threads.setup(skeleton, _blend, _life)

## For bystanders: no face, springs or foot shading while no camera is near seeing them.
## Never for Pip, drivers or film actors. The clip itself goes on, so shadows that reach
## into the picture keep moving, unless he is further off than any shadow reaches.
const OUT_OF_MIND := 90.0   # cm
const SPECK := 300.0        # cm; in the picture or not, an ant is five dots tall here and stands still
var _bystander := false
var _unseen := false
func rest_unseen() -> void:
	if DisplayServer.get_name() == "headless":
		return
	_bystander = true
	var seen := VisibleOnScreenNotifier3D.new()
	# Much larger than the ant, so it is awake before it comes into the picture.
	seen.aabb = AABB(Vector3(-6, -3, -6), Vector3(12, 12, 12))
	seen.screen_entered.connect(func() -> void: _unseen = false)
	seen.screen_exited.connect(func() -> void: _unseen = true)
	add_child(seen)
	# The notifier only reports changes: whoever has never been in the picture is not in it.
	_unseen = true

func _doze(asleep: bool) -> void:
	_dozing = asleep
	_life.active = not asleep
	if not asleep:
		_blend.tree.active = animate
		_life.settle()

func _rest() -> void:
	var camera := get_viewport().get_camera_3d()
	var away := camera.global_position.distance_to(global_position) if camera else 0.0
	var gone := away > SPECK or not is_visible_in_tree()
	if (_unseen or gone) != _dozing:
		_doze(not _dozing)
	if _dozing:
		var moves := animate and not gone and away < OUT_OF_MIND
		if _blend.tree.active != moves:
			_blend.tree.active = moves

func _process(delta: float) -> void:
	if _bystander:
		_rest()
	if _dozing:
		_blend.update(delta)
		return
	if animate and _blend:
		_blend.update(delta)
		_life.step += delta
		_life.focused = _blend.action in [&"attack", &"attack2", &"dodge", &"roll_forward", &"roll_back"]
	for i in _press.size():
		var foot := global_transform.affine_inverse() * (skeleton.global_transform * skeleton.get_bone_global_pose(_feet[i]).origin)
		var lift := maxf(0.0, foot.y - _ankle) / height
		_press[i].position = Vector3(foot.x, 0.0, foot.z - 0.03 * height)
		_press[i].albedo_mix = clampf(0.85 - lift * 9.0, 0.0, 0.85)
		_press[i].visible = _press[i].albedo_mix > 0.02

## Ground speed in units per second; the gait matches it so feet do not slide.
func set_airflow(amount: float) -> void:
	if _life:
		_life.airflow = amount

func set_locomotion(speed_value: float, grounded: bool = true) -> void:
	if _blend:
		_blend.speed = speed_value
		_life.ground_speed = speed_value
		_blend.grounded = grounded

## Gesture: idle, talk, wave, point, cheer, attack, hurt, fall, carry, sit, mourn, celebrate, drive.
## wave, point, cheer, attack and hurt return to idle by themselves; fall holds; the rest loop until idle.
func play_action(action: StringName) -> void:
	if _blend == null:
		return
	if not _blend.has_action(action):
		push_warning("AntModel has no action '%s'" % action)
		return
	_blend.play(action)
	_life.talking = action == &"talk"
	_life.resting = 1.0 if action == &"fall" else 0.0

## A driver's arms and face act, and the legs stay in the seat. &"drive" takes the bar again.
func act_seated(action: StringName) -> void:
	if _blend != null and _blend.action == &"drive" and _blend.has_action(action):
		_blend.play_above(action)

## Whether this model was exported with the clip (the rolls may be missing).
func has_clip(action: StringName) -> bool:
	return _blend != null and _blend.has_action(action)

## Drive the dodge roll. progress: 0..1, or -1 when not rolling. tumble: pose it
## by hand because the model has no baked roll.
func set_roll(progress: float, backward: bool = false, tumble: bool = false) -> void:
	if _life == null:
		return
	_life.rolling = progress >= 0.0
	_life.tumble = progress if tumble else -1.0
	_life.tumble_back = backward

func current_action() -> StringName:
	return _blend.action if _blend else &"idle"

## Face: neutral, happy, sad, angry, determined, surprised, afraid.
func set_expression(mood: StringName) -> void:
	if _life:
		_life.mood = mood if mood in EXPRESSIONS else &"neutral"

## 1 is as sculpted; smaller when he is scared out of his wits.
func set_pupils(size: float) -> void:
	if _life and _life.eyes:
		_life.eyes.set_instance_shader_parameter(&"iris_size", _life.info.iris * size)

## Turn head and eyes to a world position; pass null to release.
func look_at_point(point: Variant) -> void:
	if _life:
		_life.target = point if point is Vector3 else null

## Shows or hides the staff or tool; the arm relaxes when it is gone.
## Cornering lean for seated drivers: -1 is hard left, 1 hard right, 0 upright.
func set_steer(value: float) -> void:
	if _life:
		_life.steer = clampf(value, -1.0, 1.0)

## Where a cart must meet this driver, from the seat surface at the model's origin:
## grip (right upper fist, on the tiller), rest (right middle fist, closed on an upright peg), sole (right foot), behind (how far the abdomen reaches back). Mirror x for the left.
func seat_points() -> Dictionary:
	var seat: Dictionary = Library.table()[Library.resolve(role)].seat
	return {"rest": Vector3(seat.rest[0], seat.rest[1], seat.rest[2]), "grip": Vector3(seat.grip[0], seat.grip[1], seat.grip[2]), "sole": Vector3(seat.sole[0], seat.sole[1], seat.sole[2]), "behind": float(seat.behind)}

func set_prop_visible(shown: bool) -> void:
	if _prop:
		_prop.visible = shown
		_blend.free_arm = not shown
		if _glow:
			_glow.visible = shown

func has_prop() -> bool:
	return _prop != null

## A node that follows a hand ("r" or "l"), for anything the game wants to put in it.
func hand(side: String = "r") -> BoneAttachment3D:
	if not _hands.has(side):
		var at := BoneAttachment3D.new()
		at.bone_name = "hand_" + side
		skeleton.add_child(at)
		_hands[side] = at
	return _hands[side]

## Tints the whole character briefly, e.g. when struck. amount 0..1.
func set_flash(amount: float, tint: Color = Color(1.0, 0.25, 0.12)) -> void:
	for mesh in _painted:
		mesh.set_instance_shader_parameter(&"flash", Color(tint, clampf(amount, 0.0, 1.0)))

## Pip-only, per-instance appearance. Default colours preserve the authored material;
## the shell tint does not recolour his scarf, eyes, staff or other crafted materials.
func set_appearance(shell: Color = Color.WHITE, crest: Color = Color.WHITE, cape: Color = Color.WHITE,
		show_crest: bool = true, show_cape: bool = true) -> void:
	if role != "pip" or not _appearance_parts.has("Body"):
		return
	_appearance_parts.Body.set_instance_shader_parameter(&"shell_tint", shell)
	for slot in [["Hair", crest, show_crest], ["Cape", cape, show_cape]]:
		if _appearance_parts.has(slot[0]):
			var part: MeshInstance3D = _appearance_parts[slot[0]]
			part.set_instance_shader_parameter(&"part_tint", slot[1])
			part.visible = slot[2]

## Bone-space mount for future alternative head or shoulder accessories.
## A replacement flexible cape must use the original cape1..cape4 skin, not a rigid socket.
func appearance_socket(slot: StringName) -> BoneAttachment3D:
	if role != "pip" or not skeleton or slot not in [&"crest", &"cape"]:
		return null
	if not _appearance_sockets.has(slot):
		var at := BoneAttachment3D.new()
		at.name = "Appearance_" + str(slot)
		at.bone_name = "head" if slot == &"crest" else "chest"
		skeleton.add_child(at)
		_appearance_sockets[slot] = at
	return _appearance_sockets[slot]
