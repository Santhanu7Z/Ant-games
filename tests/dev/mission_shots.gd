extends SceneTree
## --fixed-fps 60 --resolution 1440x810 --script tests/dev/mission_shots.gd
## -- --ant-game-test --beds --yard-quality=2
var w
var s

func _initialize() -> void:
	RenderingServer.render_loop_enabled = false
	run.call_deferred()

func snap(label: String, seconds := 1.25) -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("only=") and not label in arg.trim_prefix("only=").split(","):
			return
	w.hud.dialogue.finish_typing()
	w.hud.dialogue._tween.custom_step(0.5)
	s.camera._process(seconds)
	for i in 18 if label in ["appeal", "reply"] else 4:
		await process_frame
	RenderingServer.force_draw()
	var output := "user://cut-" + label + ".png"
	print(output, " ", s.camera.shot, " ", s.camera.global_position)
	root.get_texture().get_image().save_png(output)

func run() -> void:
	if not "--ant-game-test" in OS.get_cmdline_user_args():
		quit(1)
		return
	w = load("res://world.tscn").instantiate()
	root.add_child(w)
	await process_frame
	root.scaling_3d_scale = 1.0
	s = w.story
	if "victory" in OS.get_cmdline_user_args():
		w.quest.built = true
		w.quest.design = preload("res://src/build_design.gd").starter()
		w.campaign.flags.first_race = true
		w.campaign.land = 3
		w.race_day.last_place = 1
		w.trolley.set_design(w.quest.design)
		w.trolley.show()
		w.trolley.position = w._on_ground(Vector3(14.5, 0, -7.1))
		s.begin("result")
		s.dialogue.advance()
		s.dialogue.advance()
		await snap("appeal")
		s.dialogue.advance()
		await snap("reply")
		quit()
		return
	w.pip.position = Vector3(1, 0, -2.8)
	s.begin("juniper_meet", "juniper")
	await snap("workshop")
	s.dialogue.advance()
	await snap("bench")
	s.dialogue.advance()
	await snap("reverse")
	s.dialogue.stop()
	w.pip.position = Vector3(-4, 0, -7.8)
	s.begin("moss_meet", "moss")
	await snap("side")
	s.dialogue.stop()
	w.quest.built = true
	w.quest.design = preload("res://src/build_design.gd").starter()
	w.race_day.start()
	s.camera.grid(w)
	await snap("grid", 0.82)
	for i in 4:
		s.camera._next_grid()
		await snap(s.camera.shot, 0.34)
	s.camera.finish_grid(true)
	w.campaign.flags.pigeon_now = true
	w.end_race(2, 45.0)
	await snap("fall")
	for i in 4:
		s.dialogue.advance()
	await snap("oak")
	s.dialogue.advance()
	await snap("reaction")
	s.dialogue.stop()
	w.hud.result.hide()
	s.begin("act_one")
	await snap("party")
	s.skip()
	s.dialogue.choose(0)
	s.dialogue.advance()
	await snap("pond")
	s.dialogue.stop()
	w.hud.result.hide()
	quit()
