extends RefCounted
## Every role loads, and the AntModel contract holds.
const AntModel = preload("res://src/ant_model.gd")
const Library = preload("res://src/characters/ant_library.gd")

func run(t, tree: SceneTree) -> void:
	var table := Library.table()
	t.check(table.has("moss") and absf(table.moss.height - 2.1) < 0.02, "Moss has a dedicated 2.1 cm sculpt")
	t.check(not table.is_empty(), "character table loads")
	for role in AntModel.ROLES:
		var ant = _spawn(tree, role)
		t.check(ant.skeleton != null and ant.skeleton.get_bone_count() > 20, role + " has a skeleton")
		t.check(ant.height > 1.0 and ant.height < 3.6, role + " has a sensible height")
		if table.has(role):
			t.check(int(table[role].tris) < (12000 if table[role].rank else 185000), role + " stays within budget")
		ant.free()
	var odd = _spawn(tree, "no_such_role")
	t.check(odd.skeleton != null, "unknown roles fall back")
	odd.free()

	_check_riding(t, tree)
	_check_tuft(t, tree)
	_check_scout(t, tree)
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
	# Moss has his own swept crest and cheek whiskers in one mesh, never Pip's standing tuft.
	var scout := _spawn(tree, "moss") as AntModel
	var whiskers := scout.find_child("Whiskers", true, false) as MeshInstance3D
	t.check(scout.find_child("Hair", true, false) == null and whiskers != null and whiskers.mesh.get_aabb().end.y < scout.height + 0.16, "Moss wears his own crest and whiskers, not Pip's tuft")
	scout.free()
	for role in ["ember", "juniper"]:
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
	var hand := sk.find_bone("hand_r")
	var staff: PackedVector3Array = pip._prop.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
	var crest := AABB(verts[0], Vector3.ZERO)
	for v in verts:
		crest = crest.expand(v)
	crest = crest.grow(0.01)
	for clip in [&"idle", &"walk", &"run", &"attack", &"drive"]:
		var gap := INF
		var clear := true
		player.play(clip)
		for frame in 16:
			player.seek(player.current_animation_length * frame / 16.0, true)
			var bind := sk.get_bone_global_rest(head) * sk.get_bone_global_pose(head).affine_inverse()
			# The staff is rigidly bound to the right hand and hidden in the cart.
			if clip != &"drive":
				var to_head := bind * sk.get_bone_global_pose(hand) * sk.get_bone_global_rest(hand).affine_inverse()
				for v in staff:
					# The box is a quick filter: what counts is the distance to the hair itself.
					var at := to_head * v
					if crest.has_point(at):
						for h in verts:
							clear = clear and at.distance_to(h) > 0.03
			for side in ["r", "l"]:
				var a := bind * sk.get_bone_global_pose(sk.find_bone("ant1_" + side)).origin
				var b := bind * sk.get_bone_global_pose(sk.find_bone("ant2_" + side)).origin
				for v in verts:
					gap = minf(gap, v.distance_to(Geometry3D.get_closest_point_to_segment(v, a, b)))
		if clip != &"drive":
			t.check(clear, "staff vertices stay outside Pip's crest during %s" % clip)
		t.check(gap >= 0.012, "hair clears both antenna stems during %s (%.4f cm)" % [clip, gap])

## Measure the actual skinned silhouette in centimetres. UV2.y holds the
## sculpt material and the primary joint distinguishes hood from cloak.
func _scout_profile(ant: AntModel) -> Dictionary:
	var body := ant.find_child("Body", true, false) as MeshInstance3D
	var arrays := body.mesh.surface_get_arrays(0)
	var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var kinds: PackedVector2Array = arrays[Mesh.ARRAY_TEX_UV2]
	var bones: PackedInt32Array = arrays[Mesh.ARRAY_BONES]
	var out := {}
	for i in points.size():
		var joint := body.skin.get_bind_name(bones[4 * i])
		if joint != &"head" and joint != &"chest":
			continue
		var key := "%s_%d" % [joint, int(kinds[i].y)]
		var bounds: AABB = out.get(key, AABB(points[i], Vector3.ZERO))
		out[key] = bounds.expand(points[i])
	return out

func _check_scout(t, tree: SceneTree) -> void:
	var moss := _spawn(tree, "moss") as AntModel
	var pip := _spawn(tree, "pip") as AntModel
	t.check(Library.resolve("moss") == "moss" and moss.get_node("Rig").scene_file_path.ends_with("/moss.glb"), "Moss actually loads the scout GLB")
	var scout := _scout_profile(moss)
	var head: AABB = scout.get("head_0", AABB())
	var hero: AABB = _scout_profile(pip).get("head_0", AABB())
	t.check(head.end.y > 2.03 and head.end.y < 2.12, "Moss is 2.1 cm to the crown, moss hood included")
	t.check(head.size.x * hero.size.y > 1.25 * hero.size.x * head.size.y, "Moss has a proportionally broader, flatter head than Pip")
	var hood: AABB = scout.get("head_9", AABB())
	var cloak: AABB = scout.get("chest_9", AABB())
	t.check(hood.size.x > head.size.x + 0.08 and hood.end.y > head.end.y, "living hood wraps both cheeks and clears the crown")
	t.check(cloak.size.y > 0.65 and cloak.end.z > 0.35, "Moss has a chest-bound cloak down the back")
	var husk: AABB = scout.get("chest_8", AABB())
	var cap: AABB = scout.get("chest_2", AABB())
	t.check(husk.end.z > cloak.end.z + 0.08 and cap.end.z > cloak.end.z, "acorn shell and raised woody cap stand proud of the cloak")
	moss.free()
	pip.free()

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
