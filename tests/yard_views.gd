extends SceneTree
## Renders several yard viewpoints in one run and reports draw calls and triangles.
## xvfb-run -a -s "-screen 0 1280x720x24" godot --path . --script tests/yard_views.gd -- --ant-game-test [views=home,wide] [size=960x540] [world=1]
## For the character views use world=1 views=pip,rear.
const Exposure = preload("res://tests/yard_exposure.gd")
const VIEWS = {
	"pip": [Vector3(-0.42,1.35,-1.07), Vector3(0,1.04,1.50), 40.0],
	"rear": [Vector3(0.29,1.75,4.25), Vector3(0,1.03,1.50), 39.0],
	"home": [Vector3(0,1.9,6), Vector3(0,1.6,-10), 68.0],
	"nest": [Vector3(-3.6,1.2,-2.6), Vector3(-11,1.6,-5.0), 60.0],
	"workshop": [Vector3(11.5,1.7,-1.5), Vector3(8,1.2,-5.5), 50.0],
	"hill": [Vector3(8.6,1.2,14.6), Vector3(18,5.4,6.5), 60.0],
	"pond": [Vector3(-19,1,-10.5), Vector3(-26,0.6,-20), 55.0],
	"icecream": [Vector3(-17,1.2,-25), Vector3(-25,3.2,-34), 55.0],
	"commons": [Vector3(3.7,1.83,-6.5), Vector3(4.4,1.82,-10), 34.0],
	"pads": [Vector3(-23,3.4,-15), Vector3(-26,0,-19), 50.0],
	"wake": [Vector3(-23,1.45,-15.5), Vector3(-24,-0.05,-17.5), 48.0],
	"waterline": [Vector3(-21.1,0.22,-15.7), Vector3(-27,0.35,-19), 60.0],
	"rise_a": [Vector3(5.5,1.3,19), Vector3(-0.5,2.6,-12), 60.0],
	"rise_b": [Vector3(3.6,4.6,14.5), Vector3(-0.5,2.6,-12), 60.0],
	"rise_c": [Vector3(2,8.5,17), Vector3(-0.5,1.8,-14), 58.0],
	# Along the cross-country course (course=1 lays the road): straight, S-bends, hairpin, clover, sand.
	"course_a": [Vector3(-40,3.2,329), Vector3(60,2.0,322), 62.0],
	"course_b": [Vector3(344,3.0,218), Vector3(312,1.5,160), 62.0],
	"course_c": [Vector3(262,3.2,-75), Vector3(185,2.0,-90), 62.0],
	"course_d": [Vector3(338,3.0,-190), Vector3(346,2.0,-250), 62.0],
	"course_e": [Vector3(-330,3.0,30), Vector3(-290,2.0,64), 62.0],
	"meadow": [Vector3(-120,1.9,120), Vector3(-200,3,180), 62.0],
	"race": [Vector3(28,1.1,-8.4), Vector3(16,1.2,-11), 55.0],
	"ground": [Vector3(3,0.35,1), Vector3(0.5,0.4,-4), 45.0],
	"mouth": [Vector3(-5,1,-2.8), Vector3(-9.5,1.3,-4.5), 50.0],
	"right": [Vector3(0,1.9,1.5), Vector3(10,1.4,1), 68.0],
	"left": [Vector3(0,1.9,1.5), Vector3(-10,1.6,2), 68.0],
	"cross": [Vector3(-1.5,1.2,-9), Vector3(6,1.4,-15), 60.0],
	"back": [Vector3(0,1,-8), Vector3(-8,3,2), 60.0],
	"wide": [Vector3(0,45,70), Vector3(0,0,-25), 55.0],
	"path": [Vector3(4.2,2.0,-0.6), Vector3(8.5,1.0,-6), 68.0],
	"east": [Vector3(30,1.9,-13.5), Vector3(48,2.6,-16), 60.0],
	"south": [Vector3(0,1.9,-3), Vector3(0,1.6,12), 68.0],
	"north": [Vector3(0,1.9,-22), Vector3(-3,3,-50), 68.0],
}

func _initialize() -> void:
	run.call_deferred()

func run() -> void:
	var opts := {}
	for arg in OS.get_cmdline_user_args():
		if "=" in arg:
			opts[arg.get_slice("=", 0)] = arg.get_slice("=", 1)
	var dims := str(opts.get("size", "960x540")).split("x")
	root.size = Vector2i(int(dims[0]), int(dims[1]))
	var began := Time.get_ticks_msec()
	var subject: Node = load("res://world.tscn").instantiate() if opts.has("world") else load("res://src/yard.gd").new()
	root.add_child(subject)
	if opts.has("course") and not opts.has("world"):
		subject.add_child(load("res://src/vehicles/race_track.gd").new())
	print("LOAD ms ", Time.get_ticks_msec() - began)
	await process_frame
	if subject.has_method("_set_hud_visible"):
		subject._set_hud_visible(false)
	var cam := Camera3D.new()
	cam.near = 0.05
	cam.far = 600.0
	root.add_child(cam)
	cam.make_current()
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://build"))
	for view in str(opts.get("views", ",".join(VIEWS.keys()))).split(","):
		# Exercise the same player-group contact and physics history as gameplay.
		var contact: Node3D
		if view == "wake" and not opts.has("world"):
			contact = Node3D.new()
			contact.position = Vector3(-24,-0.15,-17.5)
			contact.add_to_group(&"player")
			subject.add_child(contact)
			# Let the ring travel about half a centimetre before capturing it.
			for tick in 12:
				await physics_frame
		var v: Array = VIEWS[view]
		cam.fov = v[2]
		cam.look_at_from_position(v[0], v[1])
		for i in int(opts.get("wait", "5")):
			await process_frame
		await RenderingServer.frame_post_draw
		var frame := root.get_texture().get_image()
		if frame.save_png("res://build/v_%s.png" % view) != OK:
			push_error("Could not write yard view " + view)
			quit(1)
			return
		if contact:
			contact.free()
		var exposure := Exposure.measure(frame)
		print("EXPOSURE %s: %.3f%% pure black, %.3f%% near white" % [view, exposure.black, exposure.white])
		print("VIEW %s: %d draw calls, %d objects, %d triangles" % [view, RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME),
			RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_OBJECTS_IN_FRAME), RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME)])
	quit()
