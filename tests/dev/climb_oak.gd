extends SceneTree
## Pip walks up the oak's stair with the ordinary controls, from the lawn to the top tread;
## then hops onto each lily pad. Prints where he ends up.
## godot --headless --fixed-fps 60 --path . --script tests/dev/climb_oak.gd -- --ant-game-test
var pip

func _initialize() -> void:
	go.call_deferred()

func oak_off(yard: Node, title: String) -> void:
	for body in yard.parts.great_tree.get_children():
		if body is StaticBody3D and str(body.name).begins_with(title):
			body.free()

func toward(p: Vector3) -> float:
	var gap: Vector3 = p - pip.global_position
	pip.yaw = atan2(-gap.x, -gap.z)
	return Vector2(gap.x, gap.z).length()

func go() -> void:
	var yard: Node = load("res://src/yard.gd").new()
	yard.quality = 0
	root.add_child(yard)
	for part in OS.get_cmdline_user_args():
		if part.begins_with("without="):
			oak_off(yard, part.get_slice("=", 1))
	pip = load("res://src/player.gd").new()
	root.add_child(pip)
	var oak: Node3D = yard.parts.great_tree
	var climb: Array = load("res://assets/models/environment/great_tree_leaves.json").data.climb
	var way: Array = climb.map(func(r): return oak.to_global(Vector3(r[0], r[1], r[2]).lerp(Vector3(r[3], r[4], r[5]), 0.55)))
	pip.global_position = way[0] + (way[0] - way[2]).normalized() * 5.0 + Vector3.UP
	print("foot ", way[0], " start ", pip.global_position, " top ", way[-1])
	Input.action_press(&"move_forward")
	var at := 0
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("from="):      # start further up
			at = int(arg.get_slice("=", 1))
			pip.global_position = way[at] + Vector3.UP * 0.5
	var ticks := 0
	while at < way.size() and ticks < 60 * 70:
		await physics_frame
		ticks += 1
		if toward(way[at]) < 0.5:
			at += 1
	if at < way.size():
		for i in 1:
			await physics_frame
			toward(way[at])
			print("moving ", pip.velocity, " at ", pip.global_position, " wall ", pip.is_on_wall(), " floor ", pip.get_floor_normal(), " hits ", range(pip.get_slide_collision_count()).map(func(k): return range(pip.get_slide_collision(k).get_collision_count()).map(func(m): return [pip.get_slide_collision(k).get_collider(m).name, pip.get_slide_collision(k).get_normal(m)])))
		for i in pip.get_slide_collision_count():
			var hit: KinematicCollision3D = pip.get_slide_collision(i)
			print("against ", hit.get_collider().name, " at ", oak.to_local(hit.get_position()), " normal ", hit.get_normal())
	print("tread %d of %d after %.0f s, Pip at %s, tread at %s, on floor %s" % [at, way.size(), ticks / 60.0, pip.global_position, way[mini(at, way.size() - 1)], pip.is_on_floor()])
	# Where does he get to from the last tread, carrying on inward and toward the broad branch?
	for goal: Vector3 in [Vector3(0, 0, 0), Vector3(10, 0, 42), Vector3(26, 0, 108)]:
		for i in 60 * 14:
			await physics_frame
			if toward(oak.to_global(goal)) < 1.0:
				break
		print("toward ", goal, ": ", oak.to_local(pip.global_position), " floor ", pip.is_on_floor())
	Input.action_release(&"move_forward")
	for pad: Vector3 in yard.parts.pond.PADS:
		pip.velocity = Vector3.ZERO
		pip.global_position = Vector3(pad.x, 1.5, pad.y)
		for i in 60:
			await physics_frame
		print("pad ", pad, " stands at ", snappedf(pip.global_position.y, 0.01), " floor ", pip.is_on_floor())
	quit()
