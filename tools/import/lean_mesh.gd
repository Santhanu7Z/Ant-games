@tool
extends EditorScenePostImport
## Makes heavy models cheaper to draw without changing how they look. Runs when a .glb that
## names this file under import_script/path is imported; the .glb itself is untouched.
##
## CELLS: one huge piece is cut into blocks "<name>__0", "<name>__1"… in the same space, so a
## camera or a lamp draws only the blocks it can see. Place them with kit.place_cells().
## LEAVES: loose leaves get no detail levels from Godot, which will not touch an open edge.
## These are simplified leaf by leaf to a known error in centimetres; the engine then uses a
## level only where that error is a fraction of a pixel.
const CELLS := {"great_tree/wood": 80.0}
const LEAVES := {"meadow/bush_green": [0.03, 0.08, 0.2, 0.4, 0.8], "meadow/bush_mauve": [0.03, 0.08, 0.2, 0.4, 0.8]}

func _post_import(scene: Node) -> Object:
	var file := get_source_file().get_file().get_basename()
	for node in scene.find_children("*", "MeshInstance3D", true, false):
		var key := "%s/%s" % [file, node.name]
		if CELLS.has(key):
			_cut(scene, node, CELLS[key])
		elif LEAVES.has(key):
			_leaves(node, LEAVES[key])
	return scene

func _cut(scene: Node, node: MeshInstance3D, size: float) -> void:
	var blocks := {}
	var source: Mesh = node.mesh
	for i in source.get_surface_count():
		var arrays := source.surface_get_arrays(i)
		var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		var index: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
		var lists := {}
		for t in range(0, index.size(), 3):
			var middle := (points[index[t]] + points[index[t + 1]] + points[index[t + 2]]) / 3.0
			var cell := Vector3i((middle / size).floor())
			if not lists.has(cell):
				lists[cell] = PackedInt32Array()
			lists[cell].append_array(index.slice(t, t + 3))
		for cell in lists:
			if not blocks.has(cell):
				blocks[cell] = ImporterMesh.new()
			blocks[cell].add_surface(Mesh.PRIMITIVE_TRIANGLES, _pick(arrays, lists[cell]), [], {}, source.surface_get_material(i), source.surface_get_name(i), source.surface_get_format(i) & Mesh.ARRAY_FLAG_COMPRESS_ATTRIBUTES)
	var n := 0
	for cell in blocks:
		# Shared edges stay locked, so blocks at different detail still meet.
		blocks[cell].generate_lods(25.0, 60.0, [])
		var part := MeshInstance3D.new()
		part.name = "%s__%d" % [node.name, n]
		part.mesh = blocks[cell].get_mesh()
		part.mesh.resource_name = source.resource_name
		node.get_parent().add_child(part)
		part.owner = scene
		n += 1
	print("lean_mesh: %s in %d blocks" % [node.name, n])
	node.get_parent().remove_child(node)
	node.free()

## Only the vertices these triangles use, in the order they are met.
func _pick(arrays: Array, index: PackedInt32Array) -> Array:
	var place := {}
	var order := PackedInt32Array()
	var renumbered := PackedInt32Array()
	renumbered.resize(index.size())
	for k in index.size():
		var v := index[k]
		if not place.has(v):
			place[v] = order.size()
			order.append(v)
		renumbered[k] = place[v]
	var total: int = arrays[Mesh.ARRAY_VERTEX].size()
	var out := []
	out.resize(Mesh.ARRAY_MAX)
	for slot in Mesh.ARRAY_INDEX:
		if arrays[slot] == null:
			continue
		var from = arrays[slot]
		var wide: int = from.size() / total
		var to = from.duplicate()
		to.resize(order.size() * wide)
		for k in order.size():
			for w in wide:
				to[k * wide + w] = from[order[k] * wide + w]
		out[slot] = to
	out[Mesh.ARRAY_INDEX] = renumbered
	return out

func _leaves(node: MeshInstance3D, errors: Array) -> void:
	var source: Mesh = node.mesh
	var lean := ArrayMesh.new()
	lean.resource_name = source.resource_name
	for i in source.get_surface_count():
		var arrays := source.surface_get_arrays(i)
		var full: int = arrays[Mesh.ARRAY_INDEX].size()
		var span := source.get_aabb().get_longest_axis_size()
		var tool := SurfaceTool.new()
		tool.create_from(source, i)
		var lods := {}
		var last := full
		for error: float in errors:
			var index := tool.generate_lod(error / span, 3)
			print("lean_mesh: %s within %.2f cm: %d of %d triangles" % [node.name, error, index.size() / 3, full / 3])
			if index.size() > 0 and index.size() < last * 0.8:
				lods[error] = index
				last = index.size()
		lean.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays, [], lods, source.surface_get_format(i) & Mesh.ARRAY_FLAG_COMPRESS_ATTRIBUTES)
		lean.surface_set_material(i, source.surface_get_material(i))
		lean.surface_set_name(i, source.surface_get_name(i))
	node.mesh = lean
