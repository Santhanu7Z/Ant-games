extends SceneTree
## Many stills from one race, loading the yard once.
##   tools/race_shots.sh out=build/c at=9,40,60            seconds into the race
##   ... at=0.4,0.9,1.7 pigeon=1                           seconds after the pigeon's shadow
##   ... d=60,700,1300                                      places on the lap, in cm; lead=100 frames driven up to each
##   yard=0 leaves the garden out; race=2 is without Onyx
##   driver=ember drives Pip's cart in that rival's manner, so he races in the pack
##   from=-6,4,3 to=0,1,0 fov=50                           free camera, measured from Pip
##   "views=30,5,30>0,0,0>40;-9,2,4>0,-3,0>30" about=bird  extra free cameras for every moment, from>to>fov,
##                                                         along the road, measured from the bird or Pip
## Nothing is drawn while it plays: RenderingServer.render_loop_enabled is off
## between shots, which needs --fixed-fps (the .sh passes it).
const Build = preload("res://src/build_design.gd")
const Driver = preload("res://src/vehicles/rival_driver.gd")
const Course = preload("res://src/vehicles/race_course.gd")
const DT := 1.0 / 60.0
var opts := {"out": "build/race", "yard": "1", "race": "2", "size": "1280x720", "build": "starter"}
var race: Node3D
var pip := Driver.new("steady")

func _initialize() -> void:
	run.call_deferred()

func _vec(text: String) -> Vector3:
	var p := text.split_floats(",")
	return Vector3(p[0], p[1], p[2])

func run() -> void:
	for arg in OS.get_cmdline_user_args():
		if "=" in arg:
			opts[arg.get_slice("=", 0)] = arg.get_slice("=", 1)
	if opts.has("driver"):
		pip = Driver.new(opts.driver)
	var dims := str(opts.size).split("x")
	root.size = Vector2i(int(dims[0]), int(dims[1]))
	RenderingServer.render_loop_enabled = false   # needs --fixed-fps 60; see above
	if opts.yard == "1":
		root.add_child(preload("res://src/yard.gd").new())
	race = preload("res://src/race.gd").new()
	root.add_child(race)
	if opts.race == "2":
		race.absent = ["onyx"]
	race.pigeon_due = opts.has("pigeon")
	race.start(Build.starter() if opts.build == "starter" else preload("res://src/vehicles/rival_builds.gd").design(opts.build))
	race.set_physics_process(false)
	await process_frame
	while race.countdown > 0.0:
		_play()
	if opts.has("pigeon"):
		_line_up()
		while race.sim.ambush.at < 0.0:
			_play()
			await process_frame
	var marks := str(opts.get("d", opts.get("at", "9"))).split_floats(",")
	for i in range(marks.size()):
		if opts.has("d"):
			_place(marks[i])
			for k in range(int(opts.get("lead", "100"))):
				_play()
				await process_frame
		else:
			var start: float = race.sim.ambush.at if opts.has("pigeon") else 0.0
			while race.sim.elapsed - start < marks[i]:
				_play()
				# Dust lives in real frames, so let the last second pass in them.
				if race.sim.elapsed - start > marks[i] - 1.0:
					await process_frame
		await _shoot("%s_%d.png" % [opts.out, i])
		if opts.has("views"):
			var race_eye := root.get_camera_3d()
			var n := 0
			for view in str(opts.views).split(";"):
				var bits := view.split(">")
				opts.from = bits[0]
				opts.to = bits[1]
				opts.fov = bits[2]
				await _shoot("%s_%d%s.png" % [opts.out, i, char(97 + n)])
				n += 1
			opts.erase("from")
			race_eye.make_current()
	quit()

func _play() -> void:
	pip.think(race.sim.bodies, 0, race.sim.elapsed, race.sim.laps, race.sim.open_gates(), 1.0)
	race.step(DT, pip.steering, pip.brake > 0.5, pip.throttle > 0.3)

func _place(d: float) -> void:
	for i in range(race.sim.bodies.size()):
		var body = race.sim.bodies[i]
		body.distance = d - 32.0 + [0.0, 7.0, -5.0, 12.0, 3.0][i]
		body.lane = [0.0, 4.5, -4.5, -2.0, -5.0][i]
		body.speed = 18.0
		body.height = Course.height(body.distance, body.lane)

## Pip leads into the last stretch, the others strung out behind him.
func _line_up() -> void:
	for i in range(race.sim.bodies.size()):
		var body = race.sim.bodies[i]
		body.distance = race.sim.goal - 130.0 - [0.0, 16.0, 26.0, 40.0, 55.0][i]
		body.lane = [0.5, 3.0, -3.0, 1.0, -2.0][i]
		body.speed = 18.0
		body.height = Course.height(body.distance, body.lane)

func _shoot(path: String) -> void:
	if opts.has("from"):
		var cam := root.get_node_or_null("Free") as Camera3D
		if cam == null:
			cam = Camera3D.new()
			cam.name = "Free"
			cam.near = 0.05
			cam.environment = race.camera.environment     # the same grade as the race itself
			root.add_child(cam)
		cam.fov = float(opts.get("fov", "50"))
		var me = race.sim.bodies[0]
		var ahead := Course.tangent(me.distance)
		var turned := Transform3D(Basis(Course.normal(me.distance), Vector3.UP, -ahead), Course.point(me.distance, me.lane))
		if opts.get("about", "") == "bird" and is_instance_valid(race._pigeon):
			turned.origin = race._pigeon.global_position
		cam.look_at_from_position(turned * _vec(opts.from), turned * _vec(opts.get("to", "0,1,0")))
		cam.make_current()
	paused = true
	RenderingServer.render_loop_enabled = true
	for k in range(5):
		await process_frame
	if DisplayServer.get_name() != "headless":   # headless checks the script only
		await RenderingServer.frame_post_draw
		DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://" + path.get_base_dir()))
		root.get_texture().get_image().save_png("res://" + path)
	var me = race.sim.bodies[0]
	print("SHOT: %s  t %.1f d %.0f place %d" % [path, race.sim.elapsed, me.distance, race.rank])
	RenderingServer.render_loop_enabled = false
	paused = false
