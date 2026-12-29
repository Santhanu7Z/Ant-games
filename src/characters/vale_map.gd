extends Node3D
## The garden map is tensioned between the four hands after the pose is solved.
## All points are skeleton local, including when Vale turns or changes scale.
const Blender = preload("res://src/characters/ant_blender.gd")
const ROUTES := [Vector2i(0, 1), Vector2i(0, 3), Vector2i(1, 2), Vector2i(2, 3),
	Vector2i(2, 5), Vector2i(3, 4), Vector2i(4, 5)]
var _rig: Skeleton3D
var _motion: Blender
var _anchors: Array[int] = []
var _threads: Array[MeshInstance3D] = []
var _loops: Array[MeshInstance3D] = []
var _knots: Array[MeshInstance3D] = []

func _piece(shape: Mesh) -> MeshInstance3D:
	var piece := MeshInstance3D.new()
	piece.mesh = shape
	piece.layers = 2
	piece.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(piece)
	return piece

func _silk(color: Color) -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	mat.roughness = 0.56
	mat.emission_enabled = true
	mat.emission = color
	mat.emission_energy_multiplier = 0.58
	return mat

# Both plies share a unit-length mesh. Only its long axis stretches in a pose.
static func _cord() -> ArrayMesh:
	var mesh_builder := SurfaceTool.new()
	mesh_builder.begin(Mesh.PRIMITIVE_TRIANGLES)
	const STEPS := 48
	const SIDES := 5
	for ply in 2:
		var base := ply * (STEPS + 1) * SIDES
		for i in STEPS + 1:
			var t := float(i) / STEPS
			var angle := TAU * 7.0 * t + PI * ply
			var radial := Vector3(cos(angle), 0, sin(angle))
			var centre := Vector3.UP * (t - 0.5) + radial * 0.0025
			for j in SIDES:
				var normal := radial.rotated(Vector3.UP, TAU * j / SIDES)
				mesh_builder.set_normal(normal)
				mesh_builder.set_color(Color("865022") if ply == 0 else Color("fff6df"))
				mesh_builder.add_vertex(centre + normal * 0.0022)
				if i < STEPS:
					var a := base + i * SIDES + j
					var b := base + i * SIDES + (j + 1) % SIDES
					for idx in [a, a + SIDES, b, b, a + SIDES, b + SIDES]:
						mesh_builder.add_index(idx)
	return mesh_builder.commit()

func setup(rig: Skeleton3D, motion: Blender, life: SkeletonModifier3D) -> void:
	_rig = rig
	_motion = motion
	for bone in ["fing2_r", "fing2_l", "thumb_r", "thumb_l", "lowhand_r", "lowhand_l"]:
		_anchors.append(rig.find_bone(bone))
	var silk := _cord()
	var thread := _silk(Color("ffe8c2"))
	thread.vertex_color_use_as_albedo = true
	thread.roughness = 0.36
	thread.emission_energy_multiplier = 0.12
	silk.surface_set_material(0, thread)
	for route in ROUTES:
		_threads.append(_piece(silk))
	var loop := TorusMesh.new()
	loop.inner_radius = 0.016
	loop.outer_radius = 0.022
	loop.rings = 14
	loop.ring_segments = 6
	loop.material = _silk(Color("ffe9bf"))
	for i in 2:
		_loops.append(_piece(loop))
	for hue in ["30b99c", "d86524", "78af37"]:
		var knot := SphereMesh.new()
		knot.radius = 0.017
		knot.height = 0.034
		knot.radial_segments = 10
		knot.rings = 5
		var bead := _silk(Color(hue))
		bead.roughness = 0.22
		bead.metallic = 0.27
		bead.rim_enabled = true
		bead.rim = 0.38
		bead.emission_energy_multiplier = 0.13
		knot.material = bead
		_knots.append(_piece(knot))
	life.modification_processed.connect(_weave)

func _weave() -> void:
	visible = _motion.action in [&"idle", &"talk"] and _motion.speed < 2.15
	if not visible:
		return
	var points := PackedVector3Array()
	for idx in _anchors:
		var point := _rig.get_bone_global_pose(idx).origin
		var parent := _rig.get_bone_global_pose(_rig.get_bone_parent(idx)).origin
		# Follow the finger beyond its knuckle. The lower hands have no finger bones.
		point += (point - parent) * (0.35 if points.size() >= 4 else 0.45)
		if points.size() < 2:
			var axis := (point - parent).normalized()
			var loop_basis := Basis(Quaternion(Vector3.UP, axis))
			_loops[points.size()].transform = Transform3D(loop_basis, point)
			point += loop_basis.x * 0.019
		points.append(point)
	for i in ROUTES.size():
		var a := points[ROUTES[i].x]
		var b := points[ROUTES[i].y]
		var span := b - a
		_threads[i].visible = span.length_squared() > 0.000001
		if _threads[i].visible:
			var basis_y := Basis(Quaternion(Vector3.UP, span.normalized()))
			basis_y.y = span
			_threads[i].transform = Transform3D(basis_y, (a + b) * 0.5)
		if i < _knots.size():
			_knots[i].position = a.lerp(b, 0.28 + i * 0.18)
