extends RefCounted
## Collects instances and emits one MultiMesh per model per square of ground, so the
## camera and the visibility ranges can drop most of them.
const Kit = preload("res://src/environment/kit.gd")
## Detail of the shadows, whatever the plants themselves are drawn with.
const CASTER := 2.0
const FINE := 2.0
var chunk: float
var reach: float
var shadow: bool
## Above 1 keeps detail longer. Never past FINE: the levels are measured (tools/lods), and there
## they are at most half a pixel off on High.
var detail: float = 1.0
## Nearer than this a finer set stands in; give both sets the same chunk size.
var begin: float = 0.0
## Also cut the squares by height: for a tree crown, not for a lawn.
var storeys: bool = false
var _cells: Dictionary = {}

func _init(chunk_size: float, visible_to: float, casts_shadow: bool) -> void:
	chunk = chunk_size
	reach = visible_to
	shadow = casts_shadow

func add(shape: Mesh, at: Transform3D, tint: Color = Color.WHITE) -> void:
	var key := [shape, floori(at.origin.x / chunk), floori(at.origin.z / chunk), floori(at.origin.y / chunk) if storeys else 0]
	if not _cells.has(key):
		_cells[key] = [[], []]
	_cells[key][0].append(at)
	_cells[key][1].append(tint)

func flush(parent: Node3D) -> int:
	var total := 0
	for key in _cells:
		var list: Array = _cells[key][0]
		var tints: Array = _cells[key][1]
		var centre := Vector3((key[1] + 0.5) * chunk, (key[3] + 0.5) * chunk if storeys else 0.0, (key[2] + 0.5) * chunk)
		var batch := MultiMesh.new()
		batch.transform_format = MultiMesh.TRANSFORM_3D
		batch.use_colors = true
		batch.mesh = key[0]
		batch.instance_count = list.size()
		for i in list.size():
			var t: Transform3D = list[i]
			t.origin -= centre
			batch.set_instance_transform(i, t)
			batch.set_instance_color(i, tints[i])
		var node := MultiMeshInstance3D.new()
		node.multimesh = batch
		node.position = centre
		node.lod_bias = minf(detail, FINE)
		if reach > 0.0:
			# Ranges are measured from the chunk centre.
			node.visibility_range_end = reach + chunk * 0.7
			node.visibility_range_end_margin = 2.0
		if begin > 0.0:
			node.visibility_range_begin = begin + chunk * 0.7
			node.visibility_range_begin_margin = 2.0
		if not shadow:
			node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		else:
			Kit.cast_simply(node, CASTER)
		parent.add_child(node)
		total += list.size()
	_cells.clear()
	return total
