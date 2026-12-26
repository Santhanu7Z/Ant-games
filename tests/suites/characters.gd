extends RefCounted
## Every role loads, and the AntModel contract holds.
const AntModel = preload("res://src/ant_model.gd")
const Library = preload("res://src/characters/ant_library.gd")

func run(t, tree: SceneTree) -> void:
	var table := Library.table()
	t.check(not table.is_empty(), "character table loads")
	for role in AntModel.ROLES:
		var ant = _spawn(tree, role)
		t.check(ant.skeleton != null and ant.skeleton.get_bone_count() > 20, role + " has a skeleton")
		t.check(ant.height > 1.0 and ant.height < 3.6, role + " has a sensible height")
		if table.has(role):
			t.check(int(table[role].tris) < (12000 if table[role].rank else 115000), role + " stays within budget")
		ant.free()
	var odd = _spawn(tree, "no_such_role")
	t.check(odd.skeleton != null, "unknown roles fall back")
	odd.free()

	var pip = _spawn(tree, "pip")
	await tree.process_frame
	for action in AntModel.ACTIONS:
		pip.play_action(action)
		await tree.process_frame
		t.check(pip.current_action() == action, "action " + action)
	pip.play_action(&"idle")
	for mood in AntModel.EXPRESSIONS:
		pip.set_expression(mood)
		await tree.process_frame
	pip.look_at_point(Vector3(2, 1, -2))
	await tree.process_frame
	pip.look_at_point(null)
	t.check(pip.has_prop(), "Pip carries his staff")
	pip.set_prop_visible(false)
	t.check(not pip._prop.visible, "the staff can be hidden")
	pip.set_prop_visible(true)
	pip.play_action(&"drive")
	pip.set_steer(1.0)
	await tree.process_frame
	pip.set_steer(0.0)
	var seat: Dictionary = pip.seat_points()
	t.check(seat.grip.is_equal_approx(Vector3(0.147, 0.280, -0.333)), "driving grip is where carts expect it")
	pip.set_flash(1.0)
	pip.set_flash(0.0)
	t.check(pip.hand("l") != null, "hands accept attachments")
	_check_feet(t, pip)
	pip.animate = false
	pip.set_locomotion(3.0)
	await tree.process_frame
	pip.free()

func _spawn(tree: SceneTree, role: String) -> Node:
	var ant = AntModel.new()
	ant.role = role
	tree.root.add_child(ant)
	return ant

## In the walk clip a planted foot must travel back at exactly the clip's ground speed.
func _check_feet(t, ant) -> void:
	var player: AnimationPlayer = ant.find_children("*", "AnimationPlayer", true, false)[0]
	var sk: Skeleton3D = ant.skeleton
	ant._blend.tree.active = false
	var clip := player.get_animation(&"walk")
	var stride: float = Library.table()[Library.resolve(ant.role)].stride[0]
	var worst := 0.0
	var foot := sk.find_bone("foot_r")
	var last := NAN
	for i in 13:
		var time := clip.length * (0.14 + 0.02 * i)
		player.play(&"walk")
		player.seek(time, true)
		var z := sk.get_bone_global_pose(foot).origin.z
		if not is_nan(last):
			worst = maxf(worst, absf((z - last) - stride * 0.02))
		last = z
	t.check(worst < 0.006, "planted foot does not slide (%.4f)" % worst)
