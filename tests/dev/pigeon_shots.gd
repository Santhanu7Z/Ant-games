extends SceneTree
## Stills of every shot of the pigeon scene, loading the yard once.
##   xvfb-run -a godot --audio-driver Dummy --fixed-fps 60 --path . --script tests/dev/pigeon_shots.gd -- --ant-game-test --beds out=build/pg at=0.1,0.9 only=3,4 size=960x540
## every=0.25 instead of at= takes a picture each quarter of a second, for a moving picture; from= and to=, in seconds,
## take part of it. CUE lines say when each sound starts.
const Build = preload("res://src/build_design.gd")
const Course = preload("res://src/vehicles/race_course.gd")
var opts := {"out": "build/pg", "at": "0.1,0.9", "size": "960x540", "only": "", "every": "0", "from": "0", "to": "999"}

func _initialize() -> void:
	run.call_deferred()

func run() -> void:
	for arg in OS.get_cmdline_user_args():
		if "=" in arg:
			opts[arg.get_slice("=", 0)] = arg.get_slice("=", 1)
	var dims := str(opts.size).split("x")
	root.size = Vector2i(int(dims[0]), int(dims[1]))
	RenderingServer.render_loop_enabled = false
	root.add_child(preload("res://src/yard.gd").new())
	var race = preload("res://src/race.gd").new()
	root.add_child(race)
	for k in 30:
		await process_frame
	race.pigeon_due = true
	race.start(Build.starter())
	race.set_physics_process(false)
	race.countdown = 0.0
	for i in race.sim.bodies.size():
		var body = race.sim.bodies[i]
		body.distance = race.sim.goal - 136.0 - [0.0, 16.0, 26.0, 40.0, 55.0][i]
		body.speed = 15.0
		body.height = Course.height(body.distance, body.lane)
	while race.scene == null:
		race.step(1.0 / 60.0, 0.0, false, true)
		await process_frame
	var scene = race.scene
	print("SCENE: %.1f s, %d shots" % [scene.length(), scene._shots.size()])
	var only := str(opts.only).split_floats(",", false)
	var every := float(opts.every)
	var total := 0.0
	var taken := 0
	var heard := {}
	while race.scene != null and total < float(opts.to):
		var shot: int = scene.shot
		var u: float = scene.time / scene._shots[shot][2]
		var want := false
		if every > 0.0:
			want = total >= taken * every and total < float(opts.to)
		else:
			for mark in str(opts.at).split_floats(","):
				var step: float = 1.0 / 60.0 / scene._shots[shot][2]
				want = want or (u >= mark and u - step < mark)
		var drew := want and total >= float(opts.from) and (only.is_empty() or only.has(float(shot)))
		if want and total >= float(opts.from) and (only.is_empty() or only.has(float(shot))):
			await _shoot("%s_%04d.png" % [opts.out, taken] if every > 0.0 else "%s_%02d_%02d.png" % [opts.out, shot, int(u * 100)], scene)
		for cue in scene.stage._done:
			if cue not in heard:
				heard[cue] = true
				print("CUE %s %.3f" % [cue, total])
		taken += 1 if want else 0
		total += 1.0 / 60.0
		await process_frame
		if drew:
			await process_frame      # the first one after a picture comes before anything has moved
	print("SCENE DONE: Ember %s, Pip %.0f cm short" % ["home" if race.finish_times[2] >= 0.0 else "not home", race.sim.goal - race.sim.bodies[0].distance])
	quit()

func _shoot(path: String, scene) -> void:
	paused = true
	RenderingServer.render_loop_enabled = true
	for k in (1 if float(opts.every) > 0.0 else 3):
		await process_frame
	if DisplayServer.get_name() != "headless":
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("res://" + path)
	print("SHOT %d %s: at %.2f" % [scene.shot, scene._shots[scene.shot][0], scene.stage.clock])
	RenderingServer.render_loop_enabled = false
	paused = false
