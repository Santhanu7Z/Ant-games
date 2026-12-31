extends SceneTree
## --resolution 1440x810 --fixed-fps 60 --script tests/dev/traversal_shots.gd -- --ant-game-test --yard-quality=2
const Player = preload("res://src/player.gd")
var pip := Player.new()
var yard := preload("res://src/yard.gd").new()
var lens := Camera3D.new()

func _initialize() -> void:
	RenderingServer.render_loop_enabled = false
	run.call_deferred()

func shot(label: String) -> void:
	RenderingServer.force_draw()
	var path := "user://traverse_" + label + ".png"
	var frame := root.get_texture().get_image()
	print(path, frame.get_size(), "visible draws ", root.get_render_info(Viewport.RENDER_INFO_TYPE_VISIBLE, Viewport.RENDER_INFO_DRAW_CALLS_IN_FRAME), " calls ", RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME), " buffers ", RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_BUFFER_MEM_USED), " beat ", pip.stride.beat, " spring ", pip.stride.spring, " at ", pip.position)
	if frame.save_png(path) != OK:
		quit(1)

func run() -> void:
	root.add_child(yard)
	root.scaling_3d_scale = 1
	pip.position = Vector3(0.85, 0.03, 9)
	root.add_child(pip)
	root.add_child(lens)
	lens.fov = 46
	lens.near = 0.04
	lens.far = 65
	lens.make_current()
	lens.look_at_from_position(Vector3(5.1, 1.67, 3.55), Vector3(0.85, 1.47, 6.56))
	for i in 30:
		await physics_frame
	if "turns" in OS.get_cmdline_user_args():
		await turns()
		quit()
		return
	Input.action_press("move_forward")
	Input.action_press("sprint")
	for i in 23:
		await physics_frame
	for beat in 3:
		Input.action_press("jump")
		pip._buffered = Player.JUMP_BUFFER
		for i in 60:
			await physics_frame
			if i == 7 and beat == 0:
				shot("skip")
				if "skip-only" in OS.get_cmdline_user_args():
					quit()
					return
			if i == 12 and beat == 2:
				pip.camera.make_current()
				shot("follow")
			if i > 3 and pip.is_on_floor():
				break
		Input.action_release("jump")
	Input.action_release("move_forward")
	Input.action_release("sprint")
	pip.can_move = false
	pip.velocity = Vector3.ZERO
	pip.position = Vector3(-22.5, 0.1, -19.4)
	pip.face(Vector3.RIGHT)
	lens.make_current()
	lens.look_at_from_position(Vector3(-19.34, 1.97, -15.95), Vector3(-22.5, 1.28, -19.4))
	for i in 36:
		await physics_frame
	pip.can_move = true
	Input.action_press("jump")
	pip._buffered = Player.JUMP_BUFFER
	for i in 7:
		await physics_frame
	Input.action_release("jump")
	# Keep camera, lighting and pose fixed for a paired batch measurement.
	yard.surface_fx.hide()
	RenderingServer.force_draw()
	shot("control")
	yard.surface_fx.show()
	RenderingServer.force_draw()
	shot("spring")
	quit()

func turns() -> void:
	pip.position = Vector3(1.55, 0.01, 1.25)
	lens.look_at_from_position(Vector3(-2.1, 1.64, -3.42), Vector3(1.55, 1.06, -0.94))
	for i in 10:
		await physics_frame
	Input.action_press("move_forward")
	Input.action_press("sprint")
	for i in 31:
		await physics_frame
	Input.action_release("move_forward")
	Input.action_press("move_back")
	for i in 5:
		await physics_frame
	print("planted ", pip.stride.plant)
	shot("skid")
	pip._buffered = Player.JUMP_BUFFER
	Input.action_press("jump")
	for i in 8:
		await physics_frame
	print("return jump ", pip.stride.turn_jump)
	shot("return")
	Input.action_release("jump")
	for i in 46:
		await physics_frame
	lens.look_at_from_position(pip.position + Vector3(3.6, 1.3, 4.6), pip.position + Vector3(0.56, 1.0, 1.25))
	for i in 8:
		await physics_frame
	Input.action_release("move_back")
	Input.action_press("move_right")
	for i in 7:
		await physics_frame
	shot("corner")
	Input.action_release("move_right")
	Input.action_release("sprint")
