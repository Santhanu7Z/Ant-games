extends SceneTree
## Stills of the interface in the real game, for checking by eye.
## xvfb-run -a -s '-screen 0 1280x720x24' godot --audio-driver Dummy --path . --script tests/shots_ui.gd -- --ant-game-test [hd] [explore dialogue ...]
var world

func _initialize() -> void:
	run.call_deferred()

func _shot(name: String, seconds: float = 0.9) -> void:
	# Nothing is drawn while waiting; then a few small frames settle the light and
	# only the picture itself is drawn at full size.
	while not world.hud.icons._queue.is_empty():
		await process_frame
	RenderingServer.render_loop_enabled = false
	var clock := 0.0
	while clock < seconds:
		await process_frame
		clock += minf(0.1, root.get_process_delta_time())
	world.hud.dialogue.finish_typing()
	RenderingServer.render_loop_enabled = true
	root.scaling_3d_scale = 0.25
	while not world.hud.icons._queue.is_empty():
		await process_frame
	for i in range(10):
		await process_frame
	root.scaling_3d_scale = 1.0
	for i in range(4):
		await process_frame
	await RenderingServer.frame_post_draw
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://build/ui"))
	root.get_texture().get_image().save_png("res://build/ui/%s.png" % name)
	print("SHOT: " + name)

func _at(where: Vector3, yaw: float) -> void:
	world.pip.position = where
	world.pip.yaw = yaw
	world.pip.pivot.rotation.y = yaw
	world.pip.visual.rotation.y = yaw

func run() -> void:
	var wanted := Array(OS.get_cmdline_user_args().slice(1))
	root.size = Vector2i(1920, 1080) if "hd" in wanted else Vector2i(1280, 720)
	wanted.erase("hd")
	world = load("res://world.tscn").instantiate()
	root.add_child(world)
	root.scaling_3d_scale = 0.25
	await process_frame
	for name in ["explore", "dialogue", "choices", "tow", "aside", "confront", "countdown", "race", "result", "journal", "pause", "workshop"]:
		if wanted.is_empty() or name in wanted:
			await call("_" + name)
	quit()

func _ready_to_race() -> void:
	world.start_mission()
	for item in world.pickups.duplicate():
		world.collect(item)
	if not world.quest.built:
		world.start_build()
		world.commit_build()

func _explore() -> void:
	_at(Vector3(0, 0, 1.5), 0.15)
	await _shot("explore", 1.6)

func _dialogue() -> void:
	_at(Vector3(0.6, 0, -3.4), -0.5)
	world.story.begin("juniper_meet", "juniper")
	await _shot("dialogue")
	world.story.dialogue.stop()

func _choices() -> void:
	_at(Vector3(0.6, 0, -3.4), -0.5)
	world.story.begin("juniper_meet", "juniper")
	while world.story.dialogue.options.is_empty():
		world.story.dialogue.advance()
	await _shot("choices")
	world.story.dialogue.stop()

func _tow() -> void:
	world.start_mission()
	for kind in ["twig_frame", "button", "pencil"]:
		if world.quest.pickup(kind) != null:
			world.collect(world.quest.pickup(kind))
	var feather: Vector3 = world.quest.pickup("feather").position
	var back := Vector3(sin(0.8), 0, cos(0.8))
	_at(feather + back * 1.6, 0.8)
	world.trolley.position = world.pip.position + back * 4.9
	world.trolley.rotation.y = 0.8
	world.pip.take_damage(30)
	world.hud.hush()
	await _shot("tow", 1.6)

func _workshop() -> void:
	world.start_mission()
	for item in world.pickups.duplicate():
		world.collect(item)
	world.start_build()
	world.workshop.act("help")
	world.workshop.panel._speech_time = 0.0
	await _shot("bench", 1.6)
	world.workshop.take("coin")
	world.workshop._mouse = Vector2(560, 420)
	await _shot("bench_hold", 0.8)
	world.workshop._put_back()
	world.workshop.push()
	await _shot("bench_push", 0.7)
	await create_timer(3.0).timeout
	world.commit_build()

func _aside() -> void:
	_at(Vector3(0, 0, -8.5), 0.0)
	world.trolley.position = Vector3(0, 0, -4.4)
	world.trolley.rotation.y = 0.0
	world.hud.say("Moss", "The carpenters have moved their line up to the drain. Nobody asked the weavers about it.")
	await _shot("aside", 0.8)
	world.hud.hush()

func _countdown() -> void:
	_ready_to_race()
	world.start_race()
	await _shot("countdown", 1.0)
	world.race.reset()
	world.state = "explore"

func _confront() -> void:
	_ready_to_race()
	world.story.begin("confront")
	world.story.dialogue.advance()
	await _shot("confront")
	world.story.dialogue.stop()

func _race() -> void:
	_ready_to_race()
	world.start_race()
	for i in range(420):
		world.race.step(1.0 / 60.0, 0.0, false, true)
	await _shot("race", 0.4)

func _result() -> void:
	if world.state != "race":
		_ready_to_race()
		world.start_race()
	world.end_race(1, 41.53)
	world.story.dialogue.stop()
	await _shot("result", 1.6)
	world.menus.on_key(KEY_E)

func _journal() -> void:
	if world.campaign.races == 0:
		await _result()
	for i in range(3):
		world._tell_news(false)
	world.menus.open_journal()
	await _shot("journal")
	world.menus.set_paused(false)

func _pause() -> void:
	world.menus.set_paused(true)
	await _shot("pause")
	world.menus.set_paused(false)
