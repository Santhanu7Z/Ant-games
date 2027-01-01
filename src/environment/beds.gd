extends Node
## The plants of one Scatter that are only drawn near the camera, or only far from it. A block is
## given to the graphics card shortly before it can be seen and taken back afterwards. All of them
## at once were some 18,000 pieces of graphics memory: more than a small chip allows (4096), which
## closed the game while loading, and hundreds of megabytes wasted on others.
const Self = preload("res://src/environment/beds.gd")
const SLACK := 10.0         # cm a block's own middle may lie from the middle of its plants' feet
const LEAD := 12.0          # cm before a block is needed that it is made, a few at a time
const FEW := 6
const KEEP := 24.0          # cm further than that before it is dropped again
const MOVED := 3.0          # cm the camera goes between looks
const TURNS := 4            # the beds look in different pictures: together it was a hitch in a race,
const LATE := 7.0           # unless the camera is this far on already
const BUCKET := 64.0
const GROUP := 4            # far blocks of this many squares a side, where all of them are far
const STRIDE := 16
const GONE_Y := -50.0
## Everything at once, as tests and measuring tools expect. Set before the yard is built.
static var whole: bool = "--ant-game-test" in OS.get_cmdline_user_args() and not "--beds" in OS.get_cmdline_user_args()
## Openings in the plants for the shot being shown: [[x, z, radius], ...].
static var openings: Array = []
## While the opening film plays nobody turns back, so no block waits behind the camera for that.
## The film holds more characters and places than the game ever does, and a small chip counts pieces.
static var film := false
## Places seen from by something other than the camera (the pond's one reflection), and since which
## drawn frame. Given up after ALSO pictures, or once the camera has gone far off: on a slow machine
## the opening was at the oak long before that, holding the pond's plants besides its own.
static var also: Dictionary = {}
const ALSO := 300
const ALSO_DONE := 20       # pictures in which a reflection in view is certainly finished
const ALSO_FAR := 100.0     # cm
var parent: Node3D
var slack := SLACK                        # for small squares the plants' middle cannot lie so far off
var keep := KEEP                          # short for what is only seen from close by
var dress: Callable                       # finishes a new MultiMeshInstance3D: ranges, shadow, detail
var _shapes: Array[Mesh] = []
var _data: Array[PackedFloat32Array] = []
var _origin: PackedVector3Array = []      # of the block's node
var _middle: PackedVector3Array = []      # of its plants
var _from: PackedFloat32Array = []        # needed between these distances from the camera
var _to: PackedFloat32Array = []
var _ranged: Array[bool] = []             # keeps the engine's own nearest distance
var _shared: Array[bool] = []             # takes turns with others drawing the same plants
var _buckets: Dictionary = {}
var _live: Dictionary = {}
var _spare: Array = []                    # dropped in this look: [node, _ranged]
var _seen := Vector3.INF
var _waiting := false
var _in_film := false
var _widest := 0.0
var _openings: Array = []
var _turn_of := 0
static var _count := 0

func _ready() -> void:
	name = "Beds"
	process_mode = Node.PROCESS_MODE_ALWAYS
	_count += 1
	_turn_of = _count % TURNS
	process_priority = 90          # after every camera, before the pond's mirror

static func buffer(poses: Array, tints: Array, centre: Vector3) -> PackedFloat32Array:
	var out := PackedFloat32Array()
	out.resize(poses.size() * STRIDE)
	var k := 0
	for i in poses.size():
		var t: Transform3D = poses[i]
		var c: Color = tints[i]
		for row in 3:
			out[k] = t.basis.x[row]
			out[k + 1] = t.basis.y[row]
			out[k + 2] = t.basis.z[row]
			out[k + 3] = t.origin[row] - centre[row]
			k += 4
		out[k] = c.r
		out[k + 1] = c.g
		out[k + 2] = c.b
		out[k + 3] = c.a
		k += 4
	return out

static func multimesh(shape: Mesh, data: PackedFloat32Array) -> MultiMesh:
	var batch := MultiMesh.new()
	batch.transform_format = MultiMesh.TRANSFORM_3D
	batch.use_colors = true
	batch.mesh = shape
	batch.instance_count = data.size() / STRIDE
	batch.buffer = data
	return batch

func add(shape: Mesh, data: PackedFloat32Array, origin: Vector3, from: float, to: float, ranged: bool, about: Vector3 = Vector3.INF) -> void:
	var low := Vector3.INF
	var high := -Vector3.INF
	for k in range(0, data.size(), STRIDE):
		var foot := Vector3(data[k + 3], data[k + 7], data[k + 11])
		low = low.min(foot)
		high = high.max(foot)
	var middle := origin + (low + high) * 0.5 if about == Vector3.INF else about
	var key := Vector2i(floori(middle.x / BUCKET), floori(middle.z / BUCKET))
	if not _buckets.has(key):
		_buckets[key] = PackedInt32Array()
	_buckets[key].append(_shapes.size())
	_shapes.append(shape)
	_data.append(data)
	_origin.append(origin)
	_middle.append(middle)
	_from.append(from)
	_to.append(to)
	_ranged.append(ranged)
	_shared.append(about != Vector3.INF)
	_widest = maxf(_widest, to)

func live() -> int:
	return _live.size()

func _process(_delta: float) -> void:
	# The burrow camera is hundreds of centimetres above the hidden lawn.
	# Keep the last exterior batches through the cut instead of tearing them down.
	if film and not parent.is_visible_in_tree():
		return
	if film != _in_film:
		_seen = Vector3.INF
		_in_film = film
	var eye := parent.get_viewport().get_camera_3d()
	if eye == null:
		return
	if openings != _openings:
		var before := _openings
		_openings = openings
		for i in _live:
			if _near(i, before) or _near(i, _openings):
				_fill(_live[i], i)
	var at := parent.global_transform.affine_inverse() * eye.global_position
	var gone := at.distance_squared_to(_seen)
	# Film shots can cut anywhere on any frame. Check each centimetre without
	# reserving the seven-centimetre stagger used by racing cameras.
	if film:
		if gone < 1.0:
			return
	elif not _waiting and (gone < MOVED * MOVED or (gone < LATE * LATE and Engine.get_process_frames() % TURNS != _turn_of)):
		return
	_seen = at
	var eyes: Array[Vector3] = [at]
	for place: Vector3 in also:
		var drawn: int = Engine.get_frames_drawn() - also[place]
		if drawn < ALSO_DONE or (drawn < ALSO and at.distance_to(place) < ALSO_FAR):
			eyes.append(place)
			_seen = Vector3.INF        # look again until that is over
	look(eyes)

## Makes and drops blocks for these points of view. Which of two that draw the same plants is
## shown goes by the first, the camera.
func look(eyes: Array[Vector3]) -> void:
	var hold := slack + (1.0 if film else LATE + LEAD + keep)
	for i: int in _live.keys():
		var wanted := false
		for eye in eyes:
			var d := _middle[i].distance_to(eye)
			if d < _to[i] + hold and d > _from[i] - hold:
				wanted = true
				break
		if not wanted:
			_spare.append([_live[i], _ranged[i]])
			_live.erase(i)
	var few := FEW
	_waiting = false
	for eye in eyes:
		var span := _widest + slack + LEAD + LATE
		for key: Vector2i in _around(eye, span):
			for i in _buckets[key]:
				if _live.has(i) or not _wants(i, eye, 0.0 if film else LEAD):
					continue
				if _wants(i, eye, 0.0):
					_make(i)
				elif film:
					continue
				elif few > 0:
					few -= 1
					_make(i)
				else:
					_waiting = true
	for old in _spare:
		old[0].queue_free()
	_spare.clear()
	for i: int in _live:
		if _shared[i]:
			_live[i].visible = _turn(i, eyes[0])

func _around(eye: Vector3, span: float) -> Array:
	if span > 900.0:
		return _buckets.keys()
	var out: Array = []
	for x in range(floori((eye.x - span) / BUCKET), floori((eye.x + span) / BUCKET) + 1):
		for z in range(floori((eye.z - span) / BUCKET), floori((eye.z + span) / BUCKET) + 1):
			if _buckets.has(Vector2i(x, z)):
				out.append(Vector2i(x, z))
	return out

func _wants(i: int, eye: Vector3, early: float) -> bool:
	var d := _middle[i].distance_to(eye)
	var margin := slack + (1.0 if film else LATE + early)
	return d < _to[i] + margin and d > _from[i] - margin

func _turn(i: int, eye: Vector3) -> bool:
	var d := _middle[i].distance_to(eye)
	return d < _to[i] and d >= _from[i]

func _make(i: int) -> void:
	var node := _reused(_data[i].size() / STRIDE, _ranged[i])
	if node == null:
		node = MultiMeshInstance3D.new()
		node.multimesh = multimesh(_shapes[i], _opened(i))
		node.position = _origin[i]
		dress.call(node, _ranged[i])
		node.add_to_group(&"beds")
		parent.add_child(node)
	else:                       # dressed already, and so is its shadow
		node.multimesh.mesh = _shapes[i]
		_fill(node, i)
		node.position = _origin[i]
		node.visible = true
	_live[i] = node

## A block dropped just now, with room for so many plants and not far more. The graphics card frees
## memory only some pictures later, so at a cut of the film old and new were held together.
func _reused(count: int, ranged: bool) -> MultiMeshInstance3D:
	var best := -1
	for k in _spare.size():
		var room: int = _spare[k][0].multimesh.instance_count
		if _spare[k][1] == ranged and room >= count and room <= (count * 16 + 64 if film else count * 3 + 4) and (best < 0 or room < _spare[best][0].multimesh.instance_count):
			best = k
			if room == count:
				break
	return _spare.pop_at(best)[0] if best >= 0 else null

## The block's plants into a node that may have room for more: the rest repeats the last one, unseen.
func _fill(node: MultiMeshInstance3D, i: int) -> void:
	var data := _opened(i)
	var count := data.size() / STRIDE
	var room := node.multimesh.instance_count
	if room > count:
		data = data.duplicate()
		var last := data.slice(data.size() - STRIDE)
		for k in room - count:
			data.append_array(last)
	node.multimesh.visible_instance_count = count if room > count else -1
	node.multimesh.buffer = data

func _near(i: int, zones: Array) -> bool:
	return zones.any(func(zone): return Vector2(_middle[i].x - zone[0], _middle[i].z - zone[1]).length() < zone[2] + 100.0)

## The block's plants, less those standing in an opening.
func _opened(i: int) -> PackedFloat32Array:
	if not _near(i, _openings):
		return _data[i]
	var frame := parent.global_transform * Transform3D(Basis.IDENTITY, _origin[i])
	var out := _data[i].duplicate()
	for k in range(0, out.size(), STRIDE):
		var p := frame * Vector3(out[k + 3], out[k + 7], out[k + 11])
		for zone: Array in _openings:
			if Vector2(p.x - zone[0], p.z - zone[1]).length_squared() < zone[2] * zone[2]:
				for n in 12:
					out[k + n] = 0.0
				out[k + 7] = GONE_Y
				break
	return out
