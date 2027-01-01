extends RefCounted
## Builds and drives the AnimationTree: locomotion that never slides, airborne pose,
## a free right arm when the prop is hidden, and actions layered over the upper or whole body.

signal finished(action: StringName)

const LOOPS: Array[StringName] = [&"talk", &"carry", &"sit", &"mourn", &"celebrate", &"drive", &"pull"]
const SHOTS: Array[StringName] = [&"wave", &"point", &"cheer", &"attack", &"attack2", &"hurt", &"dodge", &"fall"]
## Only some exports have these; each is offered when its clip is there.
const ROLLS: Array[StringName] = [&"roll_forward", &"roll_back"]
## Actions that may play on the arms alone while the legs keep walking.
const UPPER: Array[StringName] = [&"talk", &"carry", &"wave", &"point", &"cheer", &"attack", &"attack2", &"hurt", &"pull"]
const PICKS := ["act_up", "act_low"]
const LOWER_BONES := ["root", "hips", "leg1_r", "leg2_r", "foot_r", "leg1_l", "leg2_l", "foot_l"]
const ARM_BONES := ["arm1_r", "arm2_r", "hand_r", "fing1_r", "fing2_r", "thumb_r"]

var tree: AnimationTree
var action: StringName = &"idle"
var speed := 0.0
var grounded := true
var free_arm := false

var _player: AnimationPlayer
var _stride: Array
var _tempo := 1.0
var _shown_speed := 0.0
var _air := 0.0
var _free := 0.0
var _upper := 0.0
var _lower := 0.0
var _left := 0.0
var _has_free := false
var _shots: Array[StringName] = []

func setup(player: AnimationPlayer, skeleton: Skeleton3D, info: Dictionary) -> void:
	_player = player
	_stride = info.stride
	_tempo = info.get("tempo", 1.0)
	_has_free = player.has_animation(&"free_idle")
	_shots = SHOTS.duplicate()
	_shots.append_array(ROLLS.filter(func(n): return player.has_animation(n)))
	var root := AnimationNodeBlendTree.new()
	_clip(root, "idle", &"idle")
	_clip(root, "walk", &"walk")
	_clip(root, "run", &"run")
	_clip(root, "sprint", &"sprint")
	_clip(root, "jump", &"jump")
	_mix(root, "to_run", "walk", "run")
	_mix(root, "to_sprint", "to_run", "sprint")
	root.add_node("pace", AnimationNodeTimeScale.new())
	root.connect_node("pace", 0, "to_sprint")
	_mix(root, "move", "idle", "pace")
	_mix(root, "air", "move", "jump")
	var base := "air"
	var path := str(player.get_node(player.root_node).get_path_to(skeleton)) + ":"
	if _has_free:
		_clip(root, "free_idle", &"free_idle")
		_clip(root, "free_walk", &"free_walk")
		_clip(root, "free_run", &"free_run")
		_mix(root, "free_to_run", "free_walk", "free_run")
		root.add_node("free_pace", AnimationNodeTimeScale.new())
		root.connect_node("free_pace", 0, "free_to_run")
		_mix(root, "free_move", "free_idle", "free_pace")
		_mix(root, "free", "air", "free_move", ARM_BONES, path)
		base = "free"
	# A node can feed only one input, so the arms and the legs each get their own copy of the action list.
	for id in PICKS:
		var pick := AnimationNodeTransition.new()
		var names := LOOPS + _shots
		pick.input_count = names.size()
		pick.xfade_time = 0.16
		root.add_node(id, pick)
		for i in names.size():
			pick.set_input_name(i, names[i])
			pick.set_input_reset(i, true)
			_clip(root, id + names[i], names[i])
			root.connect_node(id, i, id + names[i])
		pick.allow_transition_to_self = true
	var above: Array[String] = []
	for i in skeleton.get_bone_count():
		if skeleton.get_bone_name(i) not in LOWER_BONES:
			above.append(skeleton.get_bone_name(i))
	_mix(root, "upper", base, "act_up", above, path)
	_mix(root, "lower", "upper", "act_low", LOWER_BONES, path)
	root.connect_node("output", 0, "lower")
	tree = AnimationTree.new()
	tree.name = "AnimationTree"
	tree.tree_root = root
	player.get_parent().add_child(tree)
	tree.anim_player = tree.get_path_to(player)
	tree.active = true
	# Stagger crowds so nobody breathes in unison.
	tree.advance(randf() * 3.0)

func _clip(root: AnimationNodeBlendTree, id: String, clip: StringName) -> void:
	var node := AnimationNodeAnimation.new()
	node.animation = clip
	root.add_node(id, node)

func _mix(root: AnimationNodeBlendTree, id: String, a: String, b: String, bones: Array = [], path := "") -> void:
	var node := AnimationNodeBlend2.new()
	node.sync = true
	if not bones.is_empty():
		node.filter_enabled = true
		for bone in bones:
			node.set_filter_path(path + bone, true)
	root.add_node(id, node)
	root.connect_node(id, 0, a)
	root.connect_node(id, 1, b)

func has_action(name: StringName) -> bool:
	return name == &"idle" or name in LOOPS or name in _shots

func play(name: StringName) -> void:
	if name == &"idle":
		action = name
		return
	action = name
	_left = _player.get_animation(name).length if name in _shots else INF
	# The cart places the rider's origin on the seat immediately. Blending
	# from a standing pose would leave the rider upright on top of the seat.
	var mount := name == &"drive"
	for id in PICKS:
		(tree.tree_root.get_node(id) as AnimationNodeTransition).xfade_time = 0.16 if not mount and _upper > 0.3 else 0.0
		tree.set("parameters/%s/transition_request" % id, String(name))
	if mount:
		_upper = 1.0
		_lower = 1.0
		update(0.0)
		tree.advance(0.0)

## Another clip on everything above the hips, over the one that goes on below.
func play_above(name: StringName) -> void:
	(tree.tree_root.get_node("act_up") as AnimationNodeTransition).xfade_time = 0.22
	tree.set("parameters/act_up/transition_request", String(name))

func update(delta: float) -> void:
	if is_finite(_left) and action != &"idle":
		_left -= delta
		if _left <= 0.14 and action != &"fall":
			var done := action
			action = &"idle"
			finished.emit(done)
	_shown_speed = lerpf(_shown_speed, speed, 1.0 - exp(-delta * 12.0))
	_air = move_toward(_air, 0.0 if grounded else 1.0, delta * (9.0 if grounded else 6.0))
	_free = move_toward(_free, 1.0 if free_arm else 0.0, delta * 4.0)
	var s := _shown_speed
	# Playback rate is speed divided by the stride of whatever is blended, so feet stay planted.
	var run := smoothstep(_stride[0] * 1.5, _stride[1] * 1.45, s)
	var sprint := smoothstep(_stride[1] * 2.05, _stride[2] * 2.2, s)
	var length := lerpf(lerpf(_stride[0], _stride[1], run), _stride[2], sprint)
	var start: float = _stride[0] * 0.75
	var moving := clampf(s / start, 0.0, 1.0)
	var rate := s / length if s > start else start / length
	_put("to_run", run)
	_put("to_sprint", sprint)
	_put("move", moving)
	_put("air", _air)
	tree.set("parameters/pace/scale", rate)
	if _has_free:
		_put("free_to_run", maxf(run, sprint))
		_put("free_move", moving)
		_put("free", _free)
		tree.set("parameters/free_pace/scale", rate)
	var on := action != &"idle"
	var on_legs := on and not (action in UPPER and (s > 0.35 or not grounded))
	_upper = move_toward(_upper, 1.0 if on else 0.0, delta * (12.0 if on else 6.0))
	_lower = move_toward(_lower, 1.0 if on_legs else 0.0, delta * (12.0 if on_legs else 6.0))
	_put("upper", smoothstep(0.0, 1.0, _upper))
	_put("lower", smoothstep(0.0, 1.0, _lower))

func _put(id: String, amount: float) -> void:
	tree.set("parameters/%s/blend_amount" % id, amount)
