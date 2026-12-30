@tool
extends EditorScenePostImport
## Makes heavy models cheaper to draw without changing how they look. Runs when a .glb that
## names this file under import_script/path is imported; the .glb itself is untouched.
## levels.gd then puts closer detail levels on every other model.
##
## CELLS: one huge piece is cut into blocks "<name>__0", "<name>__1"… in the same space, so a
## camera or a lamp draws only the blocks it can see. Place them with kit.place_cells().
## LEAVES: loose leaves get no detail levels from Godot, which will not touch an open edge.
## grid_leaves.gd makes them, each with its true error in centimetres; the engine then uses a
## level only where that error is a fraction of a pixel.
const CELLS := {"great_tree/wood": 80.0}
const GridLeaves = preload("res://tools/import/grid_leaves.gd")
const Levels = preload("res://tools/import/levels.gd")
const OAK := {"rows": 29, "columns": 3, "leaves": 15, "levels": [
	{"strips": 14, "columns": [0, 1, 2]}, {"strips": 9, "columns": [0, 1, 2]}, {"strips": 6, "columns": [0, 1, 2]},
	{"strips": 4, "columns": [0, 1, 2]}, {"strips": 3, "columns": [0, 2]}, {"strips": 2, "columns": [0, 2], "rest": 0.6}]}
const SHRUB := {"rows": 6, "columns": 5, "levels": [
	{"strips": 5, "columns": [0, 2, 4], "petals": 4, "rest": 0.1}, {"strips": 3, "columns": [0, 2, 4], "petals": 2, "rest": 0.3},
	{"strips": 2, "columns": [0, 2, 4], "petals": 2, "rest": 0.4}, {"diamond": true, "petals": 1, "rest": 0.8}]}
var LEAVES := {"great_tree/sprig_a": OAK, "great_tree/sprig_b": OAK, "great_tree/sprig_c": OAK,
	"meadow/bush_green": SHRUB.merged({"leaves": 10200}), "meadow/bush_mauve": SHRUB.merged({"leaves": 6000})}

func _post_import(scene: Node) -> Object:
	var file := get_source_file().get_file().get_basename()
	for node in scene.find_children("*", "MeshInstance3D", true, false):
		var key := "%s/%s" % [file, node.name]
		if CELLS.has(key):
			_cut(scene, node, CELLS[key])
		elif LEAVES.has(key):
			node.mesh = GridLeaves.lean(node.mesh, LEAVES[key])
	# Blocks keep their shared edges locked, and leaves have their own levels already.
	Levels.apply(scene, get_source_file(), ["wood__", "sprig_"] if file == "great_tree" else ["bush_"] if file == "meadow" else [])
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
