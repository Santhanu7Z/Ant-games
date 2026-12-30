extends SceneTree
## --fixed-fps 60 --script tests/dev/forage_shots.gd -- --yard-quality=2
const Course = preload("res://src/vehicles/race_course.gd")
const Items = preload("res://src/vehicles/race_traps.gd")
const Build = preload("res://src/build_design.gd")
var race
var hud

func _initialize() -> void:
	run.call_deferred()

func shot(id: String) -> void:
	await process_frame
	RenderingServer.render_loop_enabled = true
	await RenderingServer.frame_post_draw
	var path := "res://build/forage/" + id + ".png"
	root.get_texture().get_image().save_png(path)
	print("SHOT ", id, " draws ", RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME), " bytes ", RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_VIDEO_MEM_USED))
	RenderingServer.render_loop_enabled = false

func run() -> void:
	var profile := "profile" in OS.get_cmdline_user_args()
	RenderingServer.render_loop_enabled = false
	root.size = Vector2i(1280, 720)
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://build/forage"))
	var yard := preload("res://src/yard.gd").new()
	yard.quality = 2
	if profile:
		yard.free()
		root.size = Vector2i(320,180)
	else:
		root.add_child(yard)
	race = preload("res://src/race.gd").new()
	root.add_child(race)
	race.start(Build.starter())
	race.set_physics_process(false)
	race.countdown = 0
	var d: float = race.sim.traps.caches[0].x
	var row := Node3D.new()
	root.add_child(row)
	var pip := preload("res://src/ant_model.gd").new()
	row.add_child(pip)
	pip.position = Course.point(d)
	pip.look_at(pip.position - Course.tangent(d))
	for k in 8:
		var node = race._forage.model(k)
		row.add_child(node)
		var x: float = [-5.9,-3.6,-1.95,-0.89,5.8,2.2,3.74,3.72][k]
		node.position = Course.point(d,x) + Vector3.UP * [0.04,0.04,0.61,0.04,1.23,0.04,0.03,1.45][k]
	var cam := Camera3D.new()
	root.add_child(cam)
	cam.environment = race.camera.environment
	cam.look_at_from_position(pip.position - Course.tangent(d)*11 + Vector3.UP*4.7, pip.position + Vector3.UP*0.83)
	cam.fov = 42
	cam.make_current()
	race._forage.hide()
	if not profile:
		await shot("scale")
		if "lineup" in OS.get_cmdline_user_args():
			quit()
			return
	row.queue_free()
	race.camera.make_current()
	for i in race.sim.bodies.size():
		var b = race.sim.bodies[i]
		b.distance = d - 8 - i * 6
		b.lane = -2 if i == 0 else 2
		b.height = Course.height(b.distance,b.lane)
		b.speed = 16
	race._read()
	race._show(0.016,true)
	hud = preload("res://src/ui/race_readout.gd").new()
	root.add_child(hud)
	hud.show()
	var me = race.sim.bodies[0]
	me.item = Items.EMPTY
	hud.update(race,0.016)
	if not profile:
		await shot("baseline")
	race._forage.show()
	if not profile:
		await shot("parcel")
	me.refills[0] = 4.0
	me.item = Items.BURR
	me.haze = 0.58
	me.speed = 9
	var rival = race.sim.bodies[1]
	rival.distance = me.distance - 80
	rival.item = Items.SAP
	race.sim.traps.use(race.sim,1)
	race.sim.traps.down.back().age = 0.86
	rival = race.sim.bodies[2]
	rival.distance = me.distance + 8
	rival.lane = 1.35
	rival.height = Course.height(rival.distance,rival.lane)
	rival.item = Items.POLLEN
	race.sim.traps.use(race.sim,2)
	race.sim.traps.down.back().age = 0.78
	race._show(0.016,true)
	hud.update(race,0.016)
	if profile:
		paused = true
		RenderingServer.render_loop_enabled = true
		for tick in 6:
			await RenderingServer.frame_post_draw
		for toggle in [false, true, false, true]:
			race._forage.visible = toggle
			for frame in 3:
				await RenderingServer.frame_post_draw
			var rd := RenderingServer.get_rendering_device()
			print("Forage ", toggle, " calls ", RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME),
				" buffers ", rd.get_memory_usage(RenderingDevice.MEMORY_BUFFERS), " textures ", rd.get_memory_usage(RenderingDevice.MEMORY_TEXTURES))
	else:
		await shot("gust")
	quit()
