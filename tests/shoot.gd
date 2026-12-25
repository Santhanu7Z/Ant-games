extends SceneTree
## General-purpose engine still camera, for checking work by eye.
## Options (key=value user args):
##   out=build/shot.png  output path          size=1280x720
##   cam=x,y,z look=x,y,z fov=50              free camera (omit for the game's own camera)
##   node=res://a.tscn|a.gd                   subject; default is the whole game world
##   set=role:onyx                            property set on the subject before _ready (repeatable)
##   call=play_action:attack                  method called after _ready (repeatable)
##   light=1                                  add neutral studio light and floor
##   wait=30                                  frames to simulate before the shot
##   seconds=0,0.2,0.4                        several shots at these times (suffix _0, _1, ...)

var opts: Dictionary = {}

func _initialize() -> void:
	run.call_deferred()

func _vec(text: String) -> Vector3:
	var p := text.split_floats(",")
	return Vector3(p[0], p[1], p[2])

func run() -> void:
	var sets: Array[String] = []
	var calls: Array[String] = []
	for arg in OS.get_cmdline_user_args():
		var kv := arg.split("=", true, 1)
		if kv.size() < 2:
			continue
		if kv[0] == "set":
			sets.append(kv[1])
		elif kv[0] == "call":
			calls.append(kv[1])
		else:
			opts[kv[0]] = kv[1]
	var dims := str(opts.get("size", "1280x720")).split("x")
	root.size = Vector2i(int(dims[0]), int(dims[1]))
	var res: Resource = load(opts.get("node", "res://world.tscn"))
	var subject: Node = res.instantiate() if res is PackedScene else res.new()
	for entry in sets:
		var kv := entry.split(":", true, 1)
		subject.set(kv[0], str_to_var(kv[1]) if str_to_var(kv[1]) != null else kv[1])
	root.add_child(subject)
	if opts.has("light"):
		_studio()
	await process_frame
	for entry in calls:
		var kv := entry.split(":", true, 1)
		if kv.size() > 1:
			subject.call(kv[0], str_to_var(kv[1]) if str_to_var(kv[1]) != null else kv[1])
		else:
			subject.call(kv[0])
	if opts.has("cam"):
		if "hud" not in opts and subject.has_method("_set_hud_visible"):
			subject._set_hud_visible(false)
		var cam := Camera3D.new()
		cam.fov = float(opts.get("fov", "50"))
		cam.near = 0.03
		root.add_child(cam)
		cam.look_at_from_position(_vec(opts.cam), _vec(opts.get("look", "0,0,0")))
		cam.make_current()
	for i in range(int(opts.get("wait", "12"))):
		await process_frame
	var out := str(opts.get("out", "build/shot.png"))
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://" + out.get_base_dir()))
	if not opts.has("seconds"):
		await _save(out)
	else:
		var clock := 0.0
		var index := 0
		for mark in str(opts.seconds).split_floats(","):
			while clock < mark:
				await process_frame
				clock += root.get_process_delta_time()
			await _save(out.get_basename() + "_%d.png" % index)
			index += 1
	quit()

func _save(path: String) -> void:
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("res://" + path)
	print("SHOT: " + path)

func _studio() -> void:
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color("#8c958f")
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("#c3d0dc")
	env.ambient_light_energy = 0.55
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	var holder := WorldEnvironment.new()
	holder.environment = env
	root.add_child(holder)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-42, -150, 0)
	sun.light_color = Color("#fff0d6")
	sun.shadow_enabled = true
	root.add_child(sun)
	var plane := MeshInstance3D.new()
	plane.mesh = PlaneMesh.new()
	plane.mesh.size = Vector2(30, 30)
	root.add_child(plane)
