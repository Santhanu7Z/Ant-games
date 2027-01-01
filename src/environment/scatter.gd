extends RefCounted
## Collects instances and emits one MultiMesh per model per square of ground, so the
## camera and the visibility ranges can drop most of them.
const Beds = preload("res://src/environment/beds.gd")
const Kit = preload("res://src/environment/kit.gd")
## Detail of the shadows, whatever the plants themselves are drawn with.
const CASTER := 1.0
const FINE := 1.0
var chunk: float
var reach: float
var shadow: bool
## Above 1 keeps detail longer. Never past FINE: the levels are measured (tools/lods), and there
## they are at most one pixel off on High, and the measure is twice the true distance.
var detail: float = 1.0
## What `detail` may reach. Leaves made by tools/import/grid_leaves.gd carry their true distance: 2 there.
var most: float = FINE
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
	var beds: Beds = null
	if not Beds.whole and (reach > 0.0 or begin > 0.0):
		beds = Beds.new()
		beds.parent = parent
		beds.slack = minf(Beds.SLACK, chunk)
		if reach > 0.0:
			beds.keep = minf(Beds.KEEP, reach)
		beds.dress = _dress.bind([reach, begin, chunk, detail, shadow, most])
	var groups := {}
	for key in _cells:
		var list: Array = _cells[key][0]
		var tints: Array = _cells[key][1]
		var centre := Vector3((key[1] + 0.5) * chunk, (key[3] + 0.5) * chunk if storeys else 0.0, (key[2] + 0.5) * chunk)
		# Anchor streamed cells at the plants rather than an empty grid centre.
		# The dummy renderer uses this origin as its AABB centre, and sparse
		# groups near a gate can sit a full half-cell away from it.
		if reach > 0.0 and begin <= 0.0 and chunk > 24.0:
			var lo := Vector3.INF
			var hi := -Vector3.INF
			for pose: Transform3D in list:
				lo = lo.min(pose.origin)
				hi = hi.max(pose.origin)
			centre = (lo + hi) * 0.5
		if key[0].has_meta(&"yard_contact") and "kit" in parent:
			parent.kit.contacts.register(parent, key[0], list)
		total += list.size()
		if beds == null:
			var node := MultiMeshInstance3D.new()
			node.multimesh = Beds.multimesh(key[0], Beds.buffer(list, tints, centre))
			node.position = centre
			_dress(node, true, [reach, begin, chunk, detail, shadow, most])
			parent.add_child(node)
		elif begin <= 0.0:
			beds.add(key[0], Beds.buffer(list, tints, centre), centre, -INF, reach + chunk * 0.7 + 2.0, true)
		else:
			var group := [key[0], floori(float(key[1]) / Beds.GROUP), floori(float(key[2]) / Beds.GROUP)]
			if not groups.has(group):
				groups[group] = []
			groups[group].append([centre, list, tints])
	if beds != null:
		for group in groups:
			_far(beds, group, groups[group])
		parent.add_child(beds)
	_cells.clear()
	return total

## Squares that stand in for finer ones further off: one by one near the change, together beyond it.
func _far(beds: Beds, group: Array, squares: Array) -> void:
	var side := chunk * Beds.GROUP
	var middle := Vector3((group[1] + 0.5) * side, 0.0, (group[2] + 0.5) * side)
	# Past this every square of the group is beyond its own nearest distance.
	var together := begin + chunk * 0.7 + 2.0 + side * 0.71 + beds.slack
	var poses: Array = []
	var tints: Array = []
	for square in squares:
		beds.add(group[0], Beds.buffer(square[1], square[2], square[0]), square[0], -INF, together, true, middle)
		poses.append_array(square[1])
		tints.append_array(square[2])
	beds.add(group[0], Beds.buffer(poses, tints, middle), middle, together, INF, false, middle)

static func _dress(node: MultiMeshInstance3D, ranged: bool, with: Array) -> void:
	node.lod_bias = minf(with[3], with[5])
	if with[0] > 0.0:
		# Ranges are measured from the chunk centre.
		node.visibility_range_end = with[0] + with[2] * 0.7
		node.visibility_range_end_margin = 2.0
	if with[1] > 0.0 and ranged:
		node.visibility_range_begin = with[1] + with[2] * 0.7
		node.visibility_range_begin_margin = 2.0
	if not with[4]:
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	else:
		Kit.cast_simply(node, CASTER)
