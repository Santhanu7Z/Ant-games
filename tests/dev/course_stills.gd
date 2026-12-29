extends SceneTree
## Builds and finds photographed on the course itself, in race light.
##   tools/course_stills.sh out=build/s who=onyx at=60 "views=-4,2,-5>0,1,0>45;..."   a rival's build with its driver
##   ... finds=bottle_cap,pencil,seed_propeller,honey                                  finds lying in a row across the road
##   ... who=onyx,ember                                                                several, `gap` cm apart
##   ... driver=0 leaves the seat empty (Onyx, Mint and Vale have no model of their own here yet)
## views: from>to>fov, along the road, measured from the first subject (for finds, every find in turn).
const Track = preload("res://src/vehicles/race_track.gd")
const Course = preload("res://src/vehicles/race_course.gd")
const Cart = preload("res://src/cart.gd")
const Build = preload("res://src/build_design.gd")
const Rivals = preload("res://src/vehicles/rival_builds.gd")
const Seating = preload("res://src/vehicles/seating.gd")
const Visual = preload("res://src/vehicles/cart_visual.gd")
const Chase = preload("res://src/vehicles/race_camera.gd")
var opts := {"out": "build/still", "at": "60", "gap": "5.5", "views": "-4,2,-5>0,1,0>45", "size": "1280x720", "yaw": "0"}

func _initialize() -> void:
	run.call_deferred()

func _vec(text: String) -> Vector3:
	var p := text.split_floats(",")
	return Vector3(p[0], p[1], p[2])

func run() -> void:
	for arg in OS.get_cmdline_user_args():
		if "=" in arg:
			opts[arg.get_slice("=", 0)] = arg.get_slice("=", 1)
	var dims := str(opts.size).split("x")
	root.size = Vector2i(int(dims[0]), int(dims[1]))
	RenderingServer.render_loop_enabled = false     # needs --fixed-fps; on again for each picture
	root.add_child(preload("res://src/yard.gd").new())
	root.add_child(Track.new())
	await process_frame
	var d := float(opts.at)
	var ahead := Course.tangent(d)
	var turned := Basis(Course.normal(d), Vector3.UP, -ahead)
	var spots: Array[Transform3D] = []
	var ids := str(opts.get("finds", opts.get("who", "onyx"))).split(",")
	for i in range(ids.size()):
		var spot := Transform3D(turned, Course.point(d, (i - (ids.size() - 1) * 0.5) * float(opts.gap)))
		spots.append(spot)
		if opts.has("finds"):
			var item := Visual.lying(ids[i])
			root.add_child(item)
			item.global_transform = spot
			item.rotate_y(float(opts.yaw))
			continue
		var cart := Cart.new()
		cart.follow_enabled = false
		cart.design = Build.starter() if ids[i] == "starter" else Rivals.design(ids[i])
		cart.livery = Color("#c8402c") if ids[i] == "starter" else Color(Rivals.COLOURS[ids[i]])
		root.add_child(cart)
		cart.global_transform = spot
		cart.rotate_y(float(opts.yaw))
		cart.visual().run_drive(0.0, 0.0, 0.0, 1.0, 0.75)
		if opts.get("driver", "1") == "0":
			continue
		var ant = preload("res://src/ant_model.gd").new()
		ant.role = "pip" if ids[i] == "starter" else ids[i]
		cart.rider_mount().add_child(ant)
		Seating.settle(cart, ant)
	var cam := Camera3D.new()
	cam.near = 0.05
	cam.environment = Chase.graded(root.get_world_3d().environment)
	root.add_child(cam)
	cam.make_current()
	for i in range(40):
		await process_frame
	var n := 0
	for spot: Transform3D in (spots if opts.has("finds") else spots.slice(0, 1)):
		for view in str(opts.views).split(";"):
			var bits := view.split(">")
			cam.fov = float(bits[2])
			cam.look_at_from_position(spot * _vec(bits[0]), spot * _vec(bits[1]))
			RenderingServer.render_loop_enabled = true
			for k in range(5):
				await process_frame
			await RenderingServer.frame_post_draw
			DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://" + str(opts.out).get_base_dir()))
			root.get_texture().get_image().save_png("res://%s_%d.png" % [opts.out, n])
			RenderingServer.render_loop_enabled = false
			n += 1
	quit()
