extends RefCounted
const Player = preload("res://src/player.gd")
const Kit = preload("res://src/environment/kit.gd")
const Surface = preload("res://src/environment/surface_fx.gd")
const Step = preload("res://src/traversal.gd")
const DT := 1.0 / 60.0

func run(t, tree) -> void:
	var step := Step.new()
	var down := Vector3(0, 1, -0.5).normalized()
	for i in 40:
		step.tick(DT, true, true, down, Vector3.FORWARD)
	t.check(is_equal_approx(step.bonus, Step.MAX_BONUS), "running downhill builds bounded speed")
	step.jump(true, false)
	step.tick(DT, true, false, Vector3.ZERO, Vector3.FORWARD)
	t.check(is_equal_approx(step.bonus, Step.MAX_BONUS), "bank speed carries through takeoff")
	step.land()
	step.tick(0.19, true, true, down, Vector3.BACK)
	t.check(step.beat == 0 and step.bonus < Step.MAX_BONUS, "late jumps lose the beat and uphill travel sheds speed")
	step.tick(DT, false, true, down, Vector3.BACK)
	t.check(step.bonus == 0.0, "reversal stops carry")

	var arena := Node3D.new()
	tree.root.add_child(arena)
	Kit.block(arena, Vector3(20, 1, 100), Transform3D(Basis.IDENTITY, Vector3(0, -0.5, 0)))
	var pad := CylinderShape3D.new()
	pad.height = 0.5
	pad.radius = 1.42
	Kit.solid(arena, pad, Transform3D(Basis.IDENTITY, Vector3(4, 0.25, 0))).add_to_group(&"spring_pad")
	var pip := Player.new()
	arena.add_child(pip)
	pip.set_physics_process(false)
	await tree.physics_frame
	var pitches := []
	pip.cued.connect(func(id, _db, pitch):
		if id == &"jump":
			pitches.append(pitch))
	Input.action_press("move_forward")
	Input.action_press("sprint")
	for i in 22:
		pip._physics_process(DT)
	Input.action_press("jump")
	for beat in range(1, 5):
		if beat != 2:
			pip._buffered = Player.JUMP_BUFFER
		else:
			t.check(pip._buffered > 0.0, "a press just before touchdown survives contact")
		var breath := pip.stamina
		pip._physics_process(DT)
		if beat == 2:
			t.check(pip.stamina > breath + 2.5, "well-timed landing returns stamina")
		t.check(pip.stride.beat == mini(beat, 3) and not pip.is_on_floor(), "running jump %d starts off a foot" % beat)
		var start := pip.position
		for i in 75:
			if beat == 1 and pip.velocity.y < 0.0 and pip.position.y < 0.35 and pip._buffered == 0.0:
				pip._buffered = Player.JUMP_BUFFER
			pip._physics_process(DT)
			if pip.is_on_floor():
				break
		t.check(pip.is_on_floor() and pip.position.distance_to(start) > 4.5 and pip.stride.grace > 0, "skip lands with a fresh timing window")
	t.check(pitches.size() == 4 and pitches[2] > pitches[1] and pitches[1] > pitches[0] and pitches[3] == pitches[2], "three rising jump cues and a fixed ceiling")
	t.check(pip.camera.fov > 68 and pip.visual._life.airflow > 0, "camera and cloth react at speed")
	for i in 15:
		pip._physics_process(DT)
	t.check(pip.stride.beat == 0 and pip.is_on_floor(), "held jump cannot repeat")
	Input.action_release("move_forward")
	Input.action_press("move_right")
	var minimum := pip.sprint_speed
	for i in 13:
		pip._physics_process(DT)
		minimum = minf(minimum, pip.velocity.length())
	t.check(pip.velocity.x > 5.4 and minimum > 5.4 and absf(pip.pivot.run_bank) > 0.001, "quarter turn banks without stalling")
	Input.action_release("move_right")
	Input.action_press("move_left")
	for i in 6:
		pip._physics_process(DT)
	t.check(pip.stride.plant > 0.0 and pip.velocity.x < 2.0, "reversal plants one foot and brakes")
	pip._buffered = Player.JUMP_BUFFER
	pip._physics_process(DT)
	t.check(pip.stride.turn_jump and pip.velocity.y > pip.jump_speed and pip.velocity.x < -5.4, "push off the skid in the new direction")
	for i in 74:
		pip._physics_process(DT)
		if pip.is_on_floor():
			break
	t.check(not pip.stride.turn_jump and pip.is_on_floor(), "return leap ends on contact")
	Input.action_release("move_left")
	Input.action_press("move_forward")
	t.check(pip.attack(), "sprint attack still starts")
	pip._physics_process(DT)
	t.check(pip.stride.bonus == 0 and pip.staff.busy(), "attack takes movement priority")
	pip.staff.clear()
	pip.stride.jump(true, false)
	t.check(pip.dodge(Vector3.FORWARD), "roll remains available")
	pip._physics_process(DT)
	t.check(pip.stride.energy() == 0, "roll cancels carry")
	pip.staff.clear()
	pip.cart_attached = true
	pip._buffered = Player.JUMP_BUFFER
	pip._physics_process(DT)
	t.check(pip.sprinting, "Pip runs with the trolley on the rope")
	t.check(pip.velocity.y > 3.5 and pip.velocity.y < pip.jump_speed, "and hops, lower than when free")
	t.check(pip.stride.energy() == 0, "but does not skip")
	Input.action_release("move_forward")
	Input.action_release("sprint")
	pip.can_move = false
	pip.cart_attached = false
	pip.position = Vector3(4, 0.54, 0)
	pip.velocity = Vector3.ZERO
	pip.can_move = true
	for i in 10:
		pip._physics_process(DT)
	t.check(pip.is_on_floor() and pip._on_lily(), "the supporting leaf is solid")
	pip._buffered = Player.JUMP_BUFFER
	pip._physics_process(DT)
	t.check(pip.stride.spring and pip.velocity.y > pip.jump_speed and not pip._on_lily(), "a planted foot earns one higher lift")
	pip.can_move = false
	t.check(pip.stride.energy() == 0 and pip.pivot.run_energy == 0, "dialogue clears lift feedback")
	Input.action_release("jump")
	var fx := Surface.new()
	arena.add_child(fx)
	fx.set_physics_process(false)
	fx.emit_skip(Vector3(-25, 0, -17), Vector3.FORWARD, 1)
	fx.emit_skip(Vector3.ZERO, Vector3.FORWARD, 1)
	fx.emit_skip(Vector3(18, 4.4, 7.5), Vector3.FORWARD, 1)
	t.check(fx._tints[0].b > fx._tints[0].r and fx._tints[5] != fx._tints[10], "water, soil and pollen have different tints")
	for i in 20:
		fx.emit_skip(Vector3.ZERO, Vector3.RIGHT, 1)
	fx._advance(DT)
	t.check(fx.active == Surface.LIMIT and fx.multimesh.visible_instance_count == Surface.LIMIT * Surface.GRAINS, "skip bursts share the fixed surface pool")
	fx._advance(1.0)
	t.check(not fx.visible, "spray returns to idle")
	var feet := Surface.Track.new()
	fx.yard = FlatGround.new()
	arena.add_child(fx.yard)
	fx._footprint(feet, Vector3(1.55, 0, -1.1), 3.6)
	t.check(feet.wet_steps == 2, "walking into a puddle wets both feet")
	fx._footprint(feet, Vector3.ZERO, 3.6)
	fx._footprint(feet, Vector3.ZERO, 3.6)
	t.check(feet.wet_steps == 0 and fx.active == 3, "two damp steps trail the splash")
	fx._footprint(feet, Vector3(100, 0, 110), 3.6)
	t.check(fx.active == 4, "jogging through moss shakes off pollen")
	arena.free()

class FlatGround extends Node3D:
	func ground_height(_x: float, _z: float) -> float:
		return 0.0
