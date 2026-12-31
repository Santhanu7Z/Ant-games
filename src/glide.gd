extends Node
## Shows things that move on the game's own clock (60 steps a second) between two of its steps, so
## they travel evenly at any picture rate. Without it, at 40 pictures a second some showed one step
## and some two, and Pip, the carts and the view jerked however fast the machine was.
##
## The game never sees these places: each step starts from the true ones again. The picture is up to
## one step (a sixtieth of a second) behind.
const JUMP := 4.0              # cm in one step: put there, not moved
const Self = preload("res://src/glide.gd")
var things: Array[Node3D] = []   # parents before their children
var _true: Array = []          # where the game has them, seen from their parent
var _from: Array = []          # in the world, at the step before and at this one
var _to: Array = []
var _shown: Array = []         # what was last put there, or null when it is the true place

static func over(parent: Node, moved: Array[Node3D]) -> Self:
	var glide := Self.new()
	glide.name = "Glide"
	glide.things = moved
	parent.add_child(glide)
	return glide

func _ready() -> void:
	process_physics_priority = 1000      # after everything has moved
	process_priority = -1000             # before anything looks
	for list: Array in [_true, _from, _to, _shown]:
		list.resize(things.size())
	# Runs without a screen measure where things are.
	if DisplayServer.get_name() == "headless":
		set_physics_process(false)
		set_process(false)
	else:
		get_tree().physics_frame.connect(_put_back)

func _exit_tree() -> void:
	if get_tree().physics_frame.is_connected(_put_back):
		get_tree().physics_frame.disconnect(_put_back)

func _put_back() -> void:
	for i in things.size():
		var thing := things[i]
		# If somebody else has moved it since, that is its place now.
		if _shown[i] != null and is_instance_valid(thing) and thing.is_inside_tree() and thing.transform == _shown[i]:
			thing.transform = _true[i]
		_shown[i] = null

func _physics_process(_delta: float) -> void:
	note()

## The end of a step.
func note() -> void:
	for i in things.size():
		if not is_instance_valid(things[i]) or not things[i].is_inside_tree():
			_to[i] = null
			continue
		var now := things[i].global_transform
		var jumped: bool = _to[i] == null or _to[i].origin.distance_squared_to(now.origin) > JUMP * JUMP
		_from[i] = now if jumped else _to[i]
		_to[i] = now
		_true[i] = things[i].transform

func _process(_delta: float) -> void:
	show_at(Engine.get_physics_interpolation_fraction())

## The picture, this share of the way from the last step to the present one.
func show_at(share: float) -> void:
	for i in things.size():
		var thing := things[i]
		if _to[i] == null or not is_instance_valid(thing) or not thing.is_inside_tree():
			continue
		if _shown[i] != null and thing.transform != _shown[i] or _shown[i] == null and thing.transform != _true[i]:
			_to[i] = null           # moved by hand between steps
			_shown[i] = null
			continue
		thing.global_transform = between(_from[i], _to[i], clampf(share, 0.0, 1.0))
		_shown[i] = thing.transform

static func between(a: Transform3D, b: Transform3D, share: float) -> Transform3D:
	return a if a == b else a.interpolate_with(b, share)
