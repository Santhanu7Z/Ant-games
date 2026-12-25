extends SceneTree
## Render the real quest, workshop and race at desktop resolution.
## Run with a display (for example Xvfb + llvmpipe), never --headless:
## xvfb-run -a -s "-screen 0 1280x720x24" godot --path . --script tests/capture.gd -- --ant-game-test

const RESOLUTION := Vector2i(1280, 720)
const OUTPUT := "res://build/screenshots"
var failed: bool = false

func _initialize() -> void:
	run.call_deferred()

func _capture(file_name: String) -> void:
	# Synchronize simulation, spring-arm collision, UI layout, and the renderer.
	for i in range(4):
		await physics_frame
		await process_frame
	await RenderingServer.frame_post_draw
	var image: Image = root.get_texture().get_image()
	if image == null or image.is_empty():
		printerr("CAPTURE FAILED: viewport returned no pixels")
		failed = true
		return
	if image.get_size() != RESOLUTION:
		printerr("CAPTURE FAILED: expected %s, got %s" % [RESOLUTION, image.get_size()])
		failed = true
		return
	var path: String = ProjectSettings.globalize_path(OUTPUT.path_join(file_name))
	var result: Error = image.save_png(path)
	if result != OK:
		printerr("CAPTURE FAILED: %s (%s)" % [path, error_string(result)])
		failed = true
		return
	print("CAPTURED: " + path)

func _pose(world: Node3D, location: Vector3, angle: float, elevation: float, zoom: float = 4.2) -> void:
	var pip = world.get("pip")
	pip.can_move = false
	pip.position = location + Vector3.UP * 0.02
	pip.velocity = Vector3.ZERO
	pip.yaw = angle
	pip.pitch = elevation
	pip.pivot.rotation.y = angle
	pip.pitch_pivot.rotation.x = elevation
	pip.pitch_pivot.spring_length = zoom
	pip.visual.rotation.y = angle
	pip.camera.make_current()
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE

func run() -> void:
	if DisplayServer.get_name() == "headless":
		printerr("CAPTURE FAILED: a graphical display is required (use xvfb-run)")
		quit(1)
		return
	root.size = RESOLUTION
	var directory: String = ProjectSettings.globalize_path(OUTPUT)
	var created: Error = DirAccess.make_dir_recursive_absolute(directory)
	if created != OK:
		printerr("CAPTURE FAILED: cannot create output directory")
		quit(1)
		return
	var world = load("res://world.tscn").instantiate()
	root.add_child(world)
	await process_frame
	if world.state != "explore":
		printerr("CAPTURE FAILED: run with -- --ant-game-test so the save is isolated")
		quit(1)
		return

	# Four points from the actual 144-second in-world cinematic.
	world.state = "intro"
	world.pip.can_move = false
	world._set_hud_visible(false)
	world.cinematic.begin()
	world.cinematic.elapsed = 45.0
	world.cinematic._update_shot()
	await _capture("00a-flood.png")
	world.cinematic.elapsed = 66.0
	world.cinematic._update_shot()
	await _capture("00b-ferry.png")
	world.cinematic.elapsed = 90.0
	world.cinematic._update_shot()
	await _capture("01-crumb-war.png")
	world.cinematic.elapsed = 114.0
	world.cinematic._update_shot()
	await _capture("02-white-petal.png")
	world.cinematic.skip()

	# Begin at the settlement, on Pip's side of the camera.
	_pose(world, Vector3(-1.2, 0, 1.2), -0.40, -0.18)
	await _capture("03-explore.png")
	world.start_mission()

	# Collect actual components through the gameplay mission API.
	# The first scrap stays in the tow basket for the exploration shot.
	for item in world.pickups.duplicate():
		if item.get_meta("part") == "twig_frame":
			world.collect(item)
			break
	_pose(world, Vector3(7.8, 0, -12.0), -0.62, -0.22, 4.5)
	world.trolley.position = world.pip.position + Vector3(-1.75, -0.02, 1.52)
	world.trolley.rotation.y = -0.62
	await _capture("04-scavenge.png")
	for item in world.pickups.duplicate():
		if item.get_meta("part") != "seed_propeller":
			world.collect(item)

	# Use the real workshop UI. Alternate wheels are actually crafted.
	_pose(world, Vector3(10.8, 0, -0.9), 0.05, -0.28, 3.8)
	if not world.start_build():
		printerr("CAPTURE FAILED: could not enter workshop")
		quit(1)
		return
	world.cycle_slot(1)
	await _capture("05-workshop.png")
	world.trolley.rotate_y(PI*0.66)
	await _capture("05b-workshop-reverse.png")
	if not world.commit_build() or not world.start_race():
		printerr("CAPTURE FAILED: could not enter race")
		quit(1)
		return

	# Keep the starting grid stable, then advance the actual race simulation.
	world.race.set_physics_process(false)
	await _capture("06-starting-grid.png")
	for i in range(231):
		world.race.step(1.0 / 60.0, 0.0, false, true)
	await _capture("07-race.png")
	print("ANT GAMES SCREENSHOTS: " + ("FAILED" if failed else "PASS"))
	quit(1 if failed else 0)
