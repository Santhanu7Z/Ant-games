extends RefCounted
## Every role loads, and the AntModel contract holds.
const AntModel = preload("res://src/ant_model.gd")
const Library = preload("res://src/characters/ant_library.gd")

func run(t, tree: SceneTree) -> void:
	var table := Library.table()
	t.check(table.has("moss") and is_equal_approx(table.moss.height, 2.1), "Moss has a dedicated 2.1 cm sculpt")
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

	_check_riding(t, tree)
	_check_tuft(t, tree)
	_check_appearance(t, tree)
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
	t.check(seat.rest.z < -0.1 and seat.rest.x > 0.1 and seat.rest.y > 0.05, "middle hands hold a peg in front of him, clear of the cape")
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

## A queued action alone can still leave the rider standing on the seat.
func _check_riding(t, tree: SceneTree) -> void:
	for role in ["pip", "juniper", "ember", "moss"]:
		var rider := _spawn(tree, role) as AntModel
		var sk := rider.skeleton
		var hips := sk.find_bone("hips")
		var foot := sk.find_bone("foot_r")
		rider.play_action(&"drive")
		var seated := sk.get_bone_global_pose(hips).origin
		var toes := sk.get_bone_global_pose(foot).origin
		t.check(seated.y < 0.3 and toes.z < seated.z - 0.3, role + " sits with feet forward before the first frame")
		rider.play_action(&"wave")
		rider._blend.update(0.3)
		rider._blend.tree.advance(0.3)
		rider.play_action(&"drive")
		t.check(sk.get_bone_global_pose(hips).origin.is_equal_approx(seated) and sk.get_bone_global_pose(foot).origin.is_equal_approx(toes), role + " mounts immediately from a gesture")
		rider.free()

func _check_tuft(t, tree: SceneTree) -> void:
	var pip := _spawn(tree, "pip") as AntModel
	var other := _spawn(tree, "pip") as AntModel
	var tuft := pip.find_child("Hair", true, false) as MeshInstance3D
	t.check(tuft != null and tuft.skin != null, "Pip's hair is skinned in the GLB")
	if tuft:
		var shared := other.find_child("Hair", true, false) as MeshInstance3D
		t.check(tuft.mesh == shared.mesh and tuft.mesh.get_surface_count() == 1, "shared hair in one skinned surface")
		var arrays := tuft.mesh.surface_get_arrays(0)
		var head_only := true
		for i in arrays[Mesh.ARRAY_WEIGHTS].size():
			if arrays[Mesh.ARRAY_WEIGHTS][i] > 0:
				head_only = head_only and tuft.skin.get_bind_name(arrays[Mesh.ARRAY_BONES][i]) == &"head"
		t.check(head_only, "all hair vertices follow the animated head")
		var bounds := tuft.mesh.get_aabb()
		var tip := pip.skeleton.get_bone_global_rest(pip.skeleton.find_bone("ant3_r")).origin
		t.check(bounds.end.y > pip.height + 0.06 and bounds.end.y < tip.y - 0.04, "hair clears the shell and stays below the antenna tips")
		var verts: PackedVector3Array = tuft.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
		_check_hair_motion(t, pip, verts)
	for role in ["ember", "juniper", "moss"]:
		var ant := _spawn(tree, role) as AntModel
		t.check(ant.find_child("Hair", true, false) == null, role + " does not inherit Pip's tuft")
		ant.free()
	pip.free()
	other.free()

## Transform the animated antenna segments back into the head's bind space.
func _check_hair_motion(t, pip: AntModel, verts: PackedVector3Array) -> void:
	var player: AnimationPlayer = pip.find_children("*", "AnimationPlayer", true, false)[0]
	pip._blend.tree.active = false
	var sk := pip.skeleton
	var head := sk.find_bone("head")
	for clip in [&"idle", &"walk", &"run"]:
		var gap := INF
		player.play(clip)
		for frame in 16:
			player.seek(player.current_animation_length * frame / 16.0, true)
			var bind := sk.get_bone_global_rest(head) * sk.get_bone_global_pose(head).affine_inverse()
			for side in ["r", "l"]:
				var a := bind * sk.get_bone_global_pose(sk.find_bone("ant1_" + side)).origin
				var b := bind * sk.get_bone_global_pose(sk.find_bone("ant2_" + side)).origin
				for v in verts:
					gap = minf(gap, v.distance_to(Geometry3D.get_closest_point_to_segment(v, a, b)))
		t.check(gap >= 0.012, "hair clears both antenna stems during %s (%.4f cm)" % [clip, gap])

func _check_appearance(t, tree: SceneTree) -> void:
	var a := _spawn(tree, "pip") as AntModel
	var b := _spawn(tree, "pip") as AntModel
	var cape := a.find_child("Cape", true, false) as MeshInstance3D
	var crest := a.find_child("Hair", true, false) as MeshInstance3D
	var body := a.find_child("Body", true, false) as MeshInstance3D
	t.check(cape != null and cape.skin != null, "Pip's cape is a separate skinned mesh")
	var scarf := a.find_child("Scarf", true, false) as MeshInstance3D
	t.check(scarf != null and scarf.skin != null and scarf.skeleton == body.skeleton, "separate scarf still follows the original rig")
	if cape and crest:
		a.set_appearance(Color(0.7, 0.4, 0.3), Color.SANDY_BROWN, Color.OLIVE, false, false)
		t.check(not cape.visible and not crest.visible and b.find_child("Cape", true, false).visible and b.find_child("Hair", true, false).visible, "cape and crest toggle per Pip instance")
		t.check(body.get_instance_shader_parameter(&"shell_tint") == Color(0.7, 0.4, 0.3), "shell tint is an instance parameter")
		a.set_appearance()
		t.check(cape.visible and crest.visible, "authored appearance can be restored")
	var head := a.appearance_socket(&"crest")
	var shoulder := a.appearance_socket(&"cape")
	t.check(head != null and head.bone_name == &"head" and shoulder != null and shoulder.bone_name == &"chest" and a.appearance_socket(&"crest") == head, "stable bone attachment slots for crest and cape")
	t.check(a.appearance_socket(&"invalid") == null, "unknown appearance slots are rejected")
	a.free()
	b.free()
