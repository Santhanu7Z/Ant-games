extends SceneTree
## Repeatable Forward+ judge fixtures; use isolated saves, no --ant-game-test (menu bypasses itself).
## godot --path . --script tests/dev/items_judge.gd -- --yard-quality=2
const Yard = preload("res://src/yard.gd")
const Race = preload("res://src/race.gd")
const Course = preload("res://src/vehicles/race_course.gd")
const Build = preload("res://src/build_design.gd")
const Ant = preload("res://src/ant_model.gd")
const GameOver = preload("res://src/ui/game_over.gd")
var cam: Camera3D
var race: Race
var wanted := PackedStringArray()

func _initialize() -> void:
	run.call_deferred()

func _shot(id: String) -> void:
	if not wanted.is_empty() and id not in wanted:
		return
	root.scaling_3d_scale = 0.5
	for i in 2:
		await process_frame
	root.scaling_3d_scale = 1.3 if id.begins_with("pip_cloth_") or id == "dropped_gum" else 1.0
	for i in 2:
		await process_frame
	await RenderingServer.frame_post_draw
	var frame := root.get_texture().get_image()
	var error := frame.save_png("res://build/items_judge/%s.png" % id)
	print("SHOT ", id, " ", error)

func _pose_race(at: float) -> void:
	race.countdown = 0.0
	for i in race.sim.bodies.size():
		var body = race.sim.bodies[i]
		body.distance = at - i * 5.0
		body.lane = [1.5, -3.2, 5.0, -5.5, 0.0][i]
		body.height = Course.height(body.distance, body.lane)
		body.speed = 17
	race._read()
	race._show(1.0 / 60.0, true)

func _look(at: Vector3, to: Vector3, fov: float = 55.0) -> void:
	cam.fov = fov
	cam.look_at_from_position(at, to)
	cam.make_current()

## The head must be wholly in frame: beak tip, both eyes and the crown.
func _check_face(id: String) -> void:
	# Camera coordinates use the stretched canvas. Measure margins in capture pixels.
	var pixels := Vector2(root.size) / root.get_visible_rect().size
	var inside := Rect2(Vector2(24, 24), Vector2(root.size) - Vector2(48, 48))
	var tips: Array[Vector3] = []
	for wing in race._pigeon._wings:
		var box: AABB = (wing as MeshInstance3D).get_aabb()
		for k in 8:
			tips.append(wing.to_global(box.get_endpoint(k)))
	var held := tips.filter(func(at): return Rect2(Vector2.ZERO, root.size).has_point(cam.unproject_position(at) * pixels)).size()
	print("FRAME ", id, " wing box corners in frame ", held, "/", tips.size())
	for local in [Vector3(0, 6.55, -15.4), Vector3(2.5, 8.2, -11.4), Vector3(-2.5, 8.2, -11.4), Vector3(0, 10.3, -11.0)]:
		var on := cam.unproject_position(race._pigeon.to_global(local)) * pixels
		print("FRAME ", id, " ", on.round(), " ", "ok" if inside.has_point(on) else "OUT")

func run() -> void:
	root.size = Vector2i(960, 540)
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("only="):
			wanted = arg.trim_prefix("only=").split(",")
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://build/items_judge"))
	if wanted.is_empty() or "main_menu" in wanted:
		var menu := load("res://menu.tscn").instantiate() as Control
		root.add_child(menu)
		await _shot("main_menu")
		menu.queue_free()
		await process_frame
		if wanted == PackedStringArray(["main_menu"]):
			quit()
			return

	var yard := Yard.new()
	yard.quality = 2
	root.add_child(yard)
	cam = Camera3D.new()
	cam.near = 0.05
	cam.far = 3000.0
	root.add_child(cam)
	if not wanted.is_empty() and Array(wanted).all(func(id): return id.begins_with("pip_cloth_")):
		await _cloth_views()
		quit()
		return
	race = Race.new()
	race.pigeon_due = true
	root.add_child(race)
	race.start(Build.starter())
	race.set_physics_process(false)

	_pose_race(1000.0)
	race.camera.make_current()
	await _shot("course_mid")
	var at := Course.point(1016.0, -1.0)
	_look(at + Vector3.UP * 2.1 - Course.tangent(1016.0) * 6.0, Course.point(1040.0, 0.0) + Vector3.UP, 62.0)
	await _shot("course_hill")

	_pose_race(Course.MIRE + 30.0)
	race.sabotage()
	var trap: Dictionary = race.sim.traps.down[0]
	var gum := Course.point(trap.distance, trap.lane)
	if wanted.is_empty() or "dropped_gum" in wanted:
		var previous_size := root.size
		root.size = Vector2i(1440, 810)
		var macro := CameraAttributesPractical.new()
		macro.exposure_multiplier = 0.64
		macro.dof_blur_far_enabled = true
		macro.dof_blur_far_distance = 3.17
		macro.dof_blur_far_transition = 2.4
		macro.dof_blur_amount = 0.24
		cam.attributes = macro
		_look(gum - Course.tangent(trap.distance) * 0.83 + Vector3.UP * 1.97 + Course.normal(trap.distance) * 2.81, gum - Course.tangent(trap.distance) * 0.109 + Vector3.UP * 0.049, 27.3)
		await _shot("dropped_gum")
		cam.attributes = null
		root.size = previous_size

	# Put the actual race state into the near-finish condition which triggers the ambush.
	_pose_race(Course.LENGTH - 32.0)
	race.sim.elapsed = 175.0
	race.sim.ambush.step(race.sim)
	race.sim.elapsed += 0.60
	race._show(1.0 / 60.0, true)
	# Two steps of the flight, so the bird faces the way it is travelling.
	race._pigeon.fly(0.55, race.drivers)
	race._pigeon.fly(0.60, race.drivers)
	var pip := race.drivers[0].global_position
	var pigeon := race._pigeon.global_position
	var ahead := -race._pigeon.global_basis.z
	ahead = Vector3(ahead.x, 0, ahead.z).normalized()
	var beside := ahead.cross(Vector3.UP)
	var focus := pigeon.lerp(pip, 0.40) + Vector3.UP * 5.0
	_look(focus + ahead * 29.0 + beside * 42.0 + Vector3.UP * 13.0, focus, 65.0)
	await _shot("pigeon_swoop")
	_check_face("pigeon_swoop")
	# Just before the flare, look across the upper surfaces of both wings.
	race._pigeon.fly(0.79, race.drivers)
	pigeon = race._pigeon.global_position
	focus = pigeon + Vector3.UP * 4.0
	_look(focus + ahead * 37.0 - beside * 18.0 + Vector3.UP * 18.0, focus, 60.0)
	await _shot("pigeon_full")
	_check_face("pigeon_full")
	var over := GameOver.new()
	root.add_child(over)
	await _shot("game_over")
	over.queue_free()
	race.queue_free()
	await process_frame

	await _cloth_views()
	quit()

func _cloth_views() -> void:
	# Real yard lighting, actual character rig and moving skinned cloth.
	var ant := Ant.new()
	root.add_child(ant)
	ant.position = Vector3(0, 0, 1.5)
	ant.rotation.y = 0.34
	# Use the yard's quality-2 supersampling for the fine wool and antennae.
	root.size = Vector2i(1440, 810)
	var soft := CameraAttributesPractical.new()
	soft.dof_blur_far_enabled = true
	soft.dof_blur_far_distance = 4.2
	soft.dof_blur_far_transition = 4.0
	soft.dof_blur_amount = 0.15
	soft.exposure_multiplier = 0.92
	cam.attributes = soft
	# Settle the springs under gravity before the first exposure.
	ant.look_at_point(ant.to_global(Vector3(-1.35, 1.28, -3.0)))
	RenderingServer.render_loop_enabled = false
	for i in 24:
		await process_frame
	RenderingServer.render_loop_enabled = true
	_look(ant.to_global(Vector3(-0.62, 1.12, -3.64)), ant.to_global(Vector3(0.02, 1.0, 0.0)), 39.0)
	await _shot("pip_cloth_idle")
	if wanted.is_empty() or "pip_cloth_run" in wanted:
		ant.look_at_point(ant.to_global(Vector3(-1.0, 1.45, -6.0)))
		ant.set_expression(&"determined")
		ant.set_locomotion(2.6)
		RenderingServer.render_loop_enabled = false
		for i in 24:
			ant.position -= ant.basis.z * 2.6 * ant.get_process_delta_time()
			await process_frame
		RenderingServer.render_loop_enabled = true
		_look(ant.to_global(Vector3(-2.46, 1.02, -2.48)), ant.to_global(Vector3(0, 0.90, -0.06)), 37.0)
		await _shot("pip_cloth_run")
