extends RefCounted
## Draws what is coming once, small and behind the loading screen. A graphics driver prepares a
## shader the first time something is drawn with it, and the game stands still meanwhile:
## without this, the first frames, many cuts of the film and the start of the race all stalled.
const Report = preload("res://src/report.gd")
const Breath = preload("res://src/breath.gd")
const Cart = preload("res://src/cart.gd")
const AntModel = preload("res://src/ant_model.gd")
const Rivals = preload("res://src/vehicles/rival_builds.gd")
const Course = preload("res://src/vehicles/race_course.gd")
const Chase = preload("res://src/vehicles/race_camera.gd")
const Seating = preload("res://src/vehicles/seating.gd")
const SMALL := 0.25          # of the screen's height: shaders do not care about size
const REACH := [0.2, 2.0, 5.0, 10.0, 20.0, 40.0, 80.0, 150.0, 300.0, 4000.0]      # cm
const STOPS := 9             # looks along the race course
## What was prepared lasts only as long as something uses it: the carts' models and materials.
static var _kept: Dictionary = {}
var _world: Node3D
var _view: Viewport
var _scale: float

func _init(world: Node3D) -> void:
	_world = world
	_view = world.get_viewport()
	_scale = _view.scaling_3d_scale

func open() -> void:
	_view.disable_3d = false
	_view.scaling_3d_scale = SMALL

func close() -> void:
	_view.scaling_3d_scale = _scale

func _drawn() -> void:
	if DisplayServer.get_name() != "headless":
		await RenderingServer.frame_post_draw
	await Breath.next(_world)

## The places play begins and the whole race: carts, riders, road.
func play(from: float, to: float) -> void:
	var eye := Camera3D.new()
	eye.fov = 68.0
	_world.add_child(eye)
	eye.make_current()
	var looks: Array = []
	var home: Vector3 = _world.pip.position + Vector3.UP * 1.9
	for turn in 4:
		looks.append([home, home + Vector3.FORWARD.rotated(Vector3.UP, turn * PI * 0.5)])
	for i in STOPS:
		var d := Course.LENGTH * i / STOPS
		looks.append([Course.point(d) + Vector3.UP * 2.5, Course.point(d + 12.0) + Vector3.UP])
	var grid := _grid()
	# The race has its own light and haze, and with those the driver prepares everything afresh.
	var race_light: Environment = Chase.graded(_world.get_world_3d().environment)
	for i in looks.size():
		Report.note("rehearsal, look %d of %d" % [i + 1, looks.size()])
		eye.look_at_from_position(looks[i][0], looks[i][1])
		eye.environment = race_light if i >= 4 else null
		# The first look meets nearly every shader: a little further each time, so no picture waits long.
		for far: float in ([2.0, 6.0, 15.0, 40.0, 150.0, 4000.0] if i in [0, 4] else [4000.0]):
			eye.far = far
			await _drawn()
		Breath.reach(lerpf(from, to, float(i + 1) / looks.size()))
	# A rival in the way of the lens fades, and what fades is drawn in another way.
	eye.look_at_from_position(looks[4][0], looks[4][1])
	for part: GeometryInstance3D in grid.find_children("*", "GeometryInstance3D", true, false):
		part.transparency = 0.5
	await _drawn()
	_keep(grid)
	grid.free()
	eye.free()

## Every driver on a cart at the start of the course.
func _grid() -> Node3D:
	var grid := Node3D.new()
	_world.add_child(grid)
	var row := 0
	for role: String in Rivals.COLOURS:
		var cart := Cart.new()
		cart.follow_enabled = false
		cart.racing = true
		cart.livery = Color(Rivals.COLOURS[role])
		grid.add_child(cart)
		cart.set_design(Rivals.design(role))
		cart.position = Course.point(9.0 + row * 3.0, (row % 2) * 6.0 - 3.0)
		var model := AntModel.new()
		model.role = role
		cart.rider_mount().add_child(model)
		Seating.settle(cart, model)
		row += 1
	return grid

func _keep(grid: Node3D) -> void:
	for part: GeometryInstance3D in grid.find_children("*", "GeometryInstance3D", true, false):
		_kept[part.material_override] = true
		var mesh: Mesh = part.mesh if part is MeshInstance3D else null
		_kept[mesh] = true
		for i in mesh.get_surface_count() if mesh else 0:
			_kept[part.get_active_material(i)] = true

## Only what is on the screen next, for graphics that share the computer's memory: all of it at once
## is more than an ordinary laptop can hold. A little further each time: the system takes a card
## that is busy with one picture for two seconds to be hung, and closes the game.
func next(show: Node = null) -> void:
	if show != null:
		show.seek(0.0)
	else:
		_world.pip.camera.make_current()
	var real := _view.get_camera_3d()
	var eye := Camera3D.new()
	_world.add_child(eye)
	eye.fov = real.fov
	eye.near = real.near
	eye.cull_mask = real.cull_mask
	eye.attributes = real.attributes
	eye.environment = real.environment
	eye.global_transform = real.get_camera_transform()
	eye.make_current()
	for i in REACH.size():
		Report.note("first drawing, %d of %d" % [i + 1, REACH.size() + 1])
		eye.far = maxf(REACH[i], eye.near * 2.0)
		await _drawn()
		Breath.reach(lerpf(0.86, 0.99, float(i + 1) / REACH.size()))
	if show == null:
		# What the player meets on looking round.
		for turn in 3:
			eye.global_transform.basis = eye.global_transform.basis.rotated(Vector3.UP, PI * 0.5)
			Report.note("first drawing, looking round %d" % (turn + 1))
			await _drawn()
	real.make_current()
	eye.free()
	Report.note("first drawing, whole")
	await _drawn()

## Every shot of a film, half way through.
func film(show: Node, from: float, to: float) -> void:
	for i in show.shots.size():
		Report.note("rehearsal, film %d of %d" % [i + 1, show.shots.size()])
		show.seek(show.shot_start(i) + float(show.shots[i].len) * 0.5)
		await _drawn()
		Breath.reach(lerpf(from, to, float(i + 1) / show.shots.size()))
