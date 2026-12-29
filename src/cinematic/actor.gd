extends Node3D
## A performer: an AntModel on a moving mark. Position comes from timed path keys,
## and the walk cycle is fed the true ground speed, so nobody slides.
const AntModel = preload("res://src/ant_model.gd")
## How much of a character's own bounce light to keep. The film brings its own lamps.
const FILM_FILL := 0.16
const SMOOTH := [-0.24, -0.12, 0.0, 0.12, 0.24]

var role: String
var model: Node3D
## Feet to crown, in centimetres.
var height: float = 1.5
var gaze: Variant = null
var terrain
## Height above the ground, for standing on a prop.
var lift: float = 0.0
var _path: Array = []
var _turns: Array = []
var _yaw: float = 0.0
var _grounded: bool = true
var _held: Array[Node3D] = []
## Fighters start and stop on the instant; everybody else eases in and out of a walk.
var crisp := false
var _faces: Array = []
var _knocks: Array = []
## In a fight the clips are played by the clock instead of by gesture: [t, clip, from, speed, blend].
var _moves: Array = []
var _move := -1
## Laid out on one side, for somebody being carried.
var on_side := false
## The weapon levelled and the knees bent: the thrust, stopped just after it begins.
const GUARD := [&"attack2", 0.11, 0.0]

func setup(value: String) -> void:
	role = value
	model = AntModel.new()
	model.role = value
	add_child(model)

## The model has loaded by now, so its height and staff are known.
func _ready() -> void:
	height = model.height
	for mesh in model.find_children("*", "MeshInstance3D", true, false):
		mesh.set_instance_shader_parameter(&"self_fill", FILM_FILL)

func reset() -> void:
	_path.clear()
	_turns.clear()
	gaze = null
	lift = 0.0
	crisp = false
	on_side = false
	_faces.clear()
	_knocks.clear()
	_stand_easy()
	visible = true
	scale = Vector3.ONE
	rotation = Vector3.ZERO
	process_mode = Node.PROCESS_MODE_INHERIT
	gesture(&"idle")
	mood(&"neutral")
	model.look_at_point(null)
	model.set_prop_visible(true)
	wear("Scarf", true)

func retire() -> void:
	visible = false
	process_mode = Node.PROCESS_MODE_DISABLED
	for item in _held:
		if is_instance_valid(item):
			item.queue_free()
	_held.clear()

func gesture(action: StringName) -> void:
	_stand_easy()
	model.play_action(action)

## Fight by the clock. `moves` are [t, clip, from, speed, blend] in order of time.
func fight(moves: Array) -> void:
	_moves = moves
	_move = -1
	model._blend.tree.active = false

func fighting() -> bool:
	return not _moves.is_empty()

func _stand_easy() -> void:
	if _moves.is_empty():
		return
	_moves = []
	model._blend._player.stop(true)
	model._blend.tree.active = true

## The move for this moment. Between moves a fighter on his way somewhere runs.
func _play_moves(t: float, going: float, snap: bool) -> void:
	var now := 0
	for i in _moves.size():
		if _moves[i][0] <= t:
			now = i
	var player: AnimationPlayer = model._blend._player
	var stride: float = model._blend._stride[1]
	var running: bool = _moves[now][3] == 0.0 and going > 2.2
	var key := now * 2 + int(running)
	if running and key == _move:
		player.speed_scale = going / stride
	if key == _move and not snap:
		return
	_move = key
	player.speed_scale = 1.0
	var move: Array = _moves[now]
	var blend: float = 0.0 if snap else move[4]
	if running:
		player.play(&"run", blend, 1.0)
		player.speed_scale = going / stride
		return
	player.play(move[1], blend, maxf(0.001, move[3]))
	player.seek(minf(move[2] + (t - move[0]) * move[3], player.current_animation_length - 0.001), snap)
	if move[1] == &"fall":
		model.play_action(&"fall") # for the face; the tree is asleep

## Already down when the shot opens.
func lie() -> void:
	model.play_action(&"fall")
	model._blend.update(1.6)
	model._blend.tree.advance(0.01) # the clip rewinds on the first step
	model._blend.tree.advance(1.6)

func mood(look: StringName) -> void:
	model.set_expression(look)

## Give the actor something for this shot; `at` is relative to its feet.
func hold(item: Node3D, at: Vector3, tilt: Vector3 = Vector3.ZERO) -> Node3D:
	add_child(item)
	# Marks are written for an ant of 1.5; the hands of a taller one are higher.
	item.position = Vector3(at.x, at.y * height / 1.5, at.z)
	item.rotation = tilt
	_held.append(item)
	if role.begins_with("soldier_"):
		unarm()
	return item

## Without the spear, staff or tool the model is built with.
func unarm() -> void:
	model.set_prop_visible(false)

## Show or hide one part of the model, such as the Commander's scarf.
func wear(part: String, shown: bool) -> void:
	var node := model.find_child(part, true, false)
	if node != null:
		node.visible = shown

## Stand at (x, z) facing a yaw, point or node; on the ground unless y is given.
func at(x: float, z: float, facing: Variant = 0.0, y: float = INF) -> Node3D:
	_grounded = y == INF
	_path = [[0.0, Vector3(x, 0.0 if _grounded else y, z)]]
	_turns = [[-1.0, facing]]
	return self

## Keys are [t, x, z] to follow the ground, or [t, x, y, z] for a set height.
func walk(keys: Array) -> Node3D:
	_grounded = keys[0].size() == 3
	_path.clear()
	for k in keys:
		_path.append([float(k[0]), Vector3(k[1], 0.0, k[2]) if k.size() == 3 else Vector3(k[1], k[2], k[3])])
	return self

## Ride something: called every frame by the staging script.
func carry_to(where: Vector3) -> void:
	_grounded = false
	_path = [[0.0, where]]

## Face something while standing still, from time t.
func turn(t: float, facing: Variant) -> Node3D:
	_turns.append([t, facing])
	return self

## From time t keep facing somebody or a yaw whichever way the feet go; null lets go again.
func face(t: float, target: Variant) -> void:
	_faces.append([t, target])

## Rocked back on the heels by a blow at time t, by `lean` radians.
func knock(t: float, lean: float) -> void:
	_knocks.append([t, lean])

func _raw(t: float) -> Vector3:
	if _path.is_empty():
		return position
	if t <= _path[0][0]:
		return _path[0][1]
	for i in range(1, _path.size()):
		if t < _path[i][0]:
			var a: Array = _path[i - 1]
			return a[1].lerp(_path[i][1], (t - a[0]) / maxf(0.001, _path[i][0] - a[0]))
	return _path[-1][1]

func place(t: float) -> Vector3:
	var sum := Vector3.ZERO
	for offset in SMOOTH:
		sum += _raw(t + offset * (0.3 if crisp else 1.0))
	sum /= SMOOTH.size()
	if _grounded and terrain != null:
		sum.y = terrain.height(sum.x, sum.z)
	return sum + Vector3.UP * lift

func pose(t: float, dt: float, snap: bool) -> void:
	position = place(t)
	var step := (place(t + 0.05) - place(t - 0.05)) / 0.1
	var ground := Vector2(step.x, step.z)
	var want := _yaw
	var held: Variant = null
	for entry in _faces:
		if entry[0] <= t:
			held = entry[1]
	if held is Node3D and is_instance_valid(held):
		var to: Vector3 = held.place(t) - position
		want = atan2(-to.x, -to.z)
	elif held is float:
		want = held
	elif ground.length() > 0.25:
		want = atan2(-ground.x, -ground.y)
	else:
		var target: Variant = null
		for entry in _turns:
			if entry[0] <= t:
				target = entry[1]
		if target == null and snap:
			# Arrived earlier in the shot: keep the last heading of the walk.
			var leg: Vector3 = _raw(t) - _raw(t - 1.0)
			if leg.length() > 0.05:
				target = atan2(-leg.x, -leg.z)
		if target is Node3D:
			target = target.global_position
		if target is Vector3:
			var to: Vector3 = target - position
			target = atan2(-to.x, -to.z)
		if target != null:
			want = float(target)
	_yaw = want if snap else lerp_angle(_yaw, want, minf(1.0, dt * (14.0 if held != null else 7.0)))
	var lean := 0.0
	for blow in _knocks:
		if t >= blow[0]:
			var since: float = t - blow[0]
			lean += blow[1] * minf(1.0, since / 0.06) * exp(-maxf(0.0, since - 0.06) * 5.5)
	rotation = Vector3(lean, _yaw, PI * 0.5 if on_side else 0.0)
	# A lunge or a stagger is part of the blow, not a walk.
	if fighting():
		var forward := Vector2(-sin(_yaw), -cos(_yaw))
		_play_moves(t, ground.dot(forward), snap)
	var busy: bool = held != null and model.current_action() != &"idle"
	model.set_locomotion(0.0 if busy else ground.length() / model.scale.x, true)
	if gaze is Node3D and is_instance_valid(gaze):
		model.look_at_point(gaze.global_position + Vector3.UP * gaze.height * 0.85)
	else:
		model.look_at_point(gaze if gaze is Vector3 else null)
