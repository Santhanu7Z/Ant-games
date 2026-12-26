extends SceneTree
## Many character stills from one launch, tiled into a single sheet.
##   xvfb-run -a godot --fixed-fps 30 --audio-driver Dummy --path . --script tests/character_sheet.gd -- \
##     --ant-game-test out=build/sheet.png size=600x600 cols=3 "role=pip view=front" "role=pip view=back action=wave t=0.8"
## Shot options: role (comma list), view (front, back, left, right, q, bq, face, head), or cam=x,y,z look=x,y,z,
##   fov, action, mood, speed, t (seconds simulated), prop=0, gaze=x;y;z, ink=1 (black on white), space.
## yard=1 puts them in the real garden; at=x,z chooses where, and cameras are then relative to that spot.
const Studio = preload("res://src/characters/studio.gd")
const VIEWS := {
	"front": [Vector3(0, 0.95, -3.4), Vector3(0, 0.88, 0)], "back": [Vector3(0, 1.35, 3.4), Vector3(0, 0.88, 0)],
	"left": [Vector3(-3.4, 0.95, 0), Vector3(0, 0.88, 0)], "right": [Vector3(3.4, 0.95, 0), Vector3(0, 0.88, 0)],
	"q": [Vector3(-1.5, 1.0, -3.0), Vector3(0, 0.88, 0)], "bq": [Vector3(1.7, 1.45, 2.9), Vector3(0, 0.88, 0)],
	"face": [Vector3(-0.35, 1.38, -1.25), Vector3(0, 1.30, 0)], "head": [Vector3(0.9, 1.45, -0.9), Vector3(0, 1.3, 0)],
}

func _initialize() -> void:
	run.call_deferred()

func _v(text: String) -> Vector3:
	var p := text.split_floats(",")
	return Vector3(p[0], p[1], p[2])

func run() -> void:
	var glob := {"out": "build/sheet.png", "size": "600x600", "cols": "3", "yard": "0"}
	var shots: Array[Dictionary] = []
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--"):
			continue
		if " " not in arg and arg.split("=")[0] in glob:
			glob[arg.split("=")[0]] = arg.split("=")[1]
		elif "=" in arg:
			var shot := {}
			for pair in arg.split(" ", false):
				var kv := pair.split("=", true, 1)
				shot[kv[0]] = kv[1]
			shots.append(shot)
	var dims := str(glob.size).split("x")
	var size := Vector2i(int(dims[0]), int(dims[1]))
	var stage: Viewport = root
	if glob.yard == "0":
		stage = SubViewport.new()
		stage.own_world_3d = true
		stage.msaa_3d = Viewport.MSAA_4X
		stage.render_target_update_mode = SubViewport.UPDATE_ALWAYS
		root.add_child(stage)
		root.disable_3d = true
	else:
		# The garden's exposure and fog are tuned for the real window; use the project's own canvas.
		size = Vector2i(1280, 720)
		root.content_scale_mode = Window.CONTENT_SCALE_MODE_DISABLED
	stage.size = size
	var cols := mini(int(glob.cols), shots.size())
	var rows := ceili(float(shots.size()) / cols)
	var sheet := Image.create(size.x * cols, size.y * rows, false, Image.FORMAT_RGB8)
	var yard: Node3D
	if glob.yard != "0":
		yard = load("res://src/yard.gd").new()
		stage.add_child(yard)
	var cam := Camera3D.new()
	cam.far = 600.0
	cam.near = 0.03
	stage.add_child(cam)
	for i in shots.size():
		var s := shots[i]
		var set := Studio.new()
		set.roles = s.get("role", "pip")
		set.mood = s.get("mood", "")
		set.speed = float(s.get("speed", "0"))
		set.look = s.get("gaze", "")
		set.prop = s.get("prop", "1") != "0"
		set.steer = float(s.get("steer", "0"))
		set.black = s.get("ink", "0") == "1"
		set.spacing = float(s.get("space", "1.5"))
		var origin := Vector3.ZERO
		if yard:
			set.bare = true
			var at_xz := str(s.get("at", "0,1.5")).split_floats(",")
			origin = Vector3(at_xz[0], yard.ground_height(at_xz[0], at_xz[1]), at_xz[1])
			set.position = origin
		stage.add_child(set)
		# Named views were framed on Pip, so they grow with the tallest ant in the shot.
		var tall := 0.0
		for model in set.ants:
			tall = maxf(tall, model.height)
		var fit := tall / 1.472 if tall > 0.0 else 1.0
		var view: Array = VIEWS.get(s.get("view", "q"), VIEWS.q)
		var at: Vector3 = _v(s.cam) if s.has("cam") else view[0] * fit
		var look: Vector3 = _v(s.look) if s.has("look") else view[1] * fit
		cam.fov = float(s.get("fov", "32"))
		cam.look_at_from_position(at + origin, look + origin)
		cam.make_current()
		RenderingServer.render_loop_enabled = false
		# `t` is counted from the start of the action to the frame that is saved, drawn frames included.
		var act := str(s.get("action", ""))
		var late := 3 if yard == null else 9
		var span := roundi(float(s.get("t", "1.2")) * 30)
		var frames := maxi(24 + span, late + 6) if act else maxi(6, span) + late
		for f in frames:
			if act and f == frames - span:
				for model in set.ants:
					model.play_action(act)
			if f == frames - late:
				RenderingServer.render_loop_enabled = true
			await process_frame
		await RenderingServer.frame_post_draw
		var shot := stage.get_texture().get_image()
		shot.convert(Image.FORMAT_RGB8)
		sheet.blit_rect(shot, Rect2i(Vector2i.ZERO, size), Vector2i(i % cols, i / cols) * size)
		set.queue_free()
		await process_frame
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://" + str(glob.out).get_base_dir()))
	sheet.save_png("res://" + str(glob.out))
	print("SHEET: ", glob.out)
	quit()
