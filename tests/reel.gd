extends SceneTree
## Renders stills of the opening for review.
##   tools/reel.sh out=build/reel size=640x360 [shots=pip,truce] [at=0.2,0.8] [times=84.0,84.1] [settle=8] [draw=4]
## `at` picks fractions of each shot; `times` picks exact seconds instead.
## With `run=1`, frames between consecutive `times` are simulated, to judge motion.

func _initialize() -> void:
	run.call_deferred()

func run() -> void:
	var opts := {"out": "build/reel", "size": "640x360", "at": "0.55", "settle": "8", "draw": "4"}
	for arg in OS.get_cmdline_user_args():
		var kv := arg.split("=", true, 1)
		if kv.size() == 2:
			opts[kv[0]] = kv[1]
	var dims: PackedStringArray = opts.size.split("x")
	root.size = Vector2i(int(dims[0]), int(dims[1]))
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://" + opts.out))
	var world = load("res://world.tscn").instantiate()
	root.add_child(world)
	await process_frame
	world.state = "intro"
	world.pip.can_move = false
	world._set_hud_visible(false)
	var film = world.cinematic
	var before := Time.get_ticks_msec()
	film.begin()
	if film.stages.size() != film.shots.size() or film.index < 0:
		printerr("REEL FAILED: the show did not start")
		quit(1)
		return
	print("BEGIN took %d ms" % (Time.get_ticks_msec() - before))
	var marks: Array = []
	if opts.has("times"):
		for t in opts.times.split_floats(","):
			marks.append([t, "t%06.2f" % t])
	else:
		var wanted: PackedStringArray = opts.get("shots", "").split(",", false)
		for i in range(film.shots.size()):
			if not wanted.is_empty() and film.shots[i].id not in wanted:
				continue
			var n := 0
			for f in opts.at.split_floats(","):
				marks.append([film.shot_start(i) + f * film.shots[i].len, "%02d_%s_%d" % [i, film.shots[i].id, n]])
				n += 1
	for m in range(marks.size()):
		if m == 0 or not opts.has("run"):
			# Start a little early so gestures, particles and focus are under way.
			var start: float = film.shot_start(film.shot_at(marks[m][0]))
			film.seek(maxf(start, marks[m][0] - float(opts.settle) / 20.0))
		# Nothing is drawn on the way there except the last few frames, which rain and dust
		# need to be in the air. This relies on the --fixed-fps that reel.sh passes.
		while film.elapsed < marks[m][0] - 0.001 and film.running:
			RenderingServer.render_loop_enabled = film.elapsed > marks[m][0] - 0.05 * float(opts.draw) - 0.001
			await process_frame
		RenderingServer.render_loop_enabled = true
		await RenderingServer.frame_post_draw
		printerr("FRAME %s at %d s" % [marks[m][1], Time.get_ticks_msec() / 1000])
		root.get_texture().get_image().save_jpg("res://%s/%s.jpg" % [opts.out, marks[m][1]], 0.92)
	print("REEL: %d frames" % marks.size())
	quit()
