extends RefCounted
const Mirror = preload("res://src/environment/pond_mirror.gd")

func run(t, tree: SceneTree) -> void:
	var scene := Node3D.new()
	tree.root.add_child(scene)
	var eye := Camera3D.new()
	scene.add_child(eye)
	eye.make_current()
	eye.look_at_from_position(Vector3(-19, 1, -10.5), Vector3(-26, 0.6, -20))
	eye.rotate_object_local(Vector3.BACK, 0.1)
	var water := ShaderMaterial.new()
	water.shader = load("res://shaders/water.gdshader")
	var view := Mirror.new()
	view.setup(scene, water, Vector3(-25, Mirror.LEVEL, -18))
	view._process(0)
	var reflected := view.mirror
	t.check(reflected.global_basis.determinant() > 0.999 and is_equal_approx(reflected.global_position.y, -1.1), "pond reflects camera height without reversing winding")
	t.check((reflected.cull_mask & Mirror.WATER_LAYER) == 0, "pond cannot sample itself")
	var point := Vector3(-25, Mirror.LEVEL, -18)
	var a := eye.unproject_position(point)
	var b := reflected.unproject_position(point)
	t.check(absf(a.x - b.x) < 0.01 and absf(a.y + b.y - view.size.y) < 0.01, "reflection meets the water plane even with camera roll")
	eye.position.y = -0.1
	view._process(0)
	t.check(view.render_target_update_mode == SubViewport.UPDATE_DISABLED, "submerged camera stops the mirror")
	scene.free()
