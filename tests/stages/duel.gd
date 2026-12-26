extends SceneTree
## Plays a short scripted fight in the real yard and saves frames from Pip's own
## follow camera, so movement, camera and contact can be judged without a player.
##   xvfb-run -a godot --fixed-fps 60 --audio-driver Dummy --path . --script tests/stages/duel.gd -- \
##     --ant-game-test --yard-quality=0 species=spider xp=180 at=1.0,1.2,2.4 out=build/duel
const Player = preload("res://src/player.gd")
const Hazard = preload("res://src/hazard.gd")
var opts := {"species": "spider", "xp": "180", "at": "1.0,2.0,3.0", "out": "build/duel", "size": "960x540", "place": "46,0,-18", "passive": "0"}

func _initialize() -> void:
	_go.call_deferred()

func _go() -> void:
	for arg in OS.get_cmdline_user_args():
		if "=" in arg and not arg.begins_with("--"):
			opts[arg.get_slice("=", 0)] = arg.get_slice("=", 1)
	var dims: PackedStringArray = opts.size.split("x")
	root.size = Vector2i(int(dims[0]), int(dims[1]))
	RenderingServer.render_loop_enabled = false
	var where: PackedFloat64Array = opts.place.split_floats(",")
	var spot := Vector3(where[0], where[1], where[2])
	var stage := Node3D.new()
	root.add_child(stage)
	stage.add_child(load("res://src/yard.gd").new())
	var pip := Player.new()
	pip.position = spot + Vector3(-3.0, 0.1, 2.2)
	stage.add_child(pip)
	pip.apply_xp(int(opts.xp))
	pip.reset_vitals()
	var beast := Hazard.new()
	beast.species = StringName(opts.species)
	beast.origin = spot
	beast.position = spot
	beast.target = pip
	stage.add_child(beast)
	beast.look_at(pip.global_position)
	beast._heading = -beast.global_basis.z
	beast.awareness = 1.0
	var marks: PackedFloat64Array = opts.at.split_floats(",")
	var shot := 0
	var frame := 0
	while shot < marks.size():
		await physics_frame
		frame += 1
		var gap: Vector3 = beast.global_position - pip.global_position
		gap.y = 0.0
		pip.yaw = lerp_angle(pip.yaw, atan2(-gap.x, -gap.z) + 0.42, 0.08)
		if opts.passive == "0" and beast.state != Hazard.State.DEAD:
			if not pip.staff.busy():
				pip.face(gap)
			if beast.state == Hazard.State.WINDUP and beast.clock > beast.data.windup + beast.data.impact - 0.2:
				pip.dodge()
			elif beast.state in [Hazard.State.RECOVER, Hazard.State.STAGGER]:
				if gap.length() - beast.body_radius() > 1.5:
					pip.push(gap.normalized() * 3.6)
				else:
					pip.attack()
		if frame / 60.0 >= marks[shot]:
			RenderingServer.render_loop_enabled = true
			for i in range(2):
				await RenderingServer.frame_post_draw
			var path := "res://%s_%d.png" % [opts.out, shot]
			root.get_texture().get_image().save_png(path)
			print("SHOT %s t=%.2f creature=%s act=%d health=%.0f/%.0f" % [path, frame / 60.0, Hazard.State.keys()[beast.state], pip.staff.act, pip.health, beast.health])
			RenderingServer.render_loop_enabled = false
			shot += 1
	quit()
