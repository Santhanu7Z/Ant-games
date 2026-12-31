extends Node3D
## A seated Vesper for the guest slot. Shapes are in centimetres.
var wings := []

func _ready() -> void:
	var ink := Color("#352738")
	_oval(self, Vector3(0, 0.26, 0), Vector3(0.14, 0.5, 0.15), ink)
	_oval(self, Vector3(0, 0.54, -0.05), Vector3(0.23, 0.21, 0.23), ink)
	for side in [-1, 1]:
		var pivot := Node3D.new()
		add_child(pivot)
		pivot.position = Vector3(0, 0.32, 0.08)
		wings.append(pivot)
		for upper in [true, false]:
			var offset := Vector3(0.29 * side, 0.18 if upper else -0.08, 0)
			var dimensions := Vector3(0.66, 0.4, 0.058) if upper else Vector3(0.51, 0.32, 0.055)
			var tilt: float = (0.68 if upper else -0.46) * side
			_oval(pivot, offset, dimensions, ink, tilt)
			_oval(pivot, offset, dimensions * Vector3(0.84, 0.8, 1.2), Color("#eda242") if upper else Color("#cc6736"), tilt)
		for i in 3:
			_oval(pivot, Vector3((0.38 + 0.06*i)*side, 0.36 - 0.07*i, 0.024), Vector3.ONE * 0.045, Color.FLORAL_WHITE)

func _oval(parent: Node3D, at: Vector3, dimensions: Vector3, color: Color, tilt := 0.0) -> void:
	var oval := MeshInstance3D.new()
	var sphere := SphereMesh.new()
	sphere.radial_segments = 16
	sphere.rings = 8
	sphere.radius = 0.5
	sphere.height = 1
	var arrays := sphere.get_mesh_arrays()
	var vertices: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var normals: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
	for i in vertices.size():
		vertices[i] *= dimensions
		normals[i] = (normals[i] / dimensions).normalized()
	arrays[Mesh.ARRAY_VERTEX] = vertices
	arrays[Mesh.ARRAY_NORMAL] = normals
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	oval.mesh = mesh
	var paint := StandardMaterial3D.new()
	paint.albedo_color = color
	oval.material_override = paint
	parent.add_child(oval)
	oval.position = at
	oval.rotation.z = tilt

func set_steer(value: float) -> void:
	for i in wings.size():
		wings[i].rotation.y = (1 - 2*i) * 0.47 + value * 0.18
