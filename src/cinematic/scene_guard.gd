extends RefCounted
## Clears the set. Hides everything in the world that is not scenery, and opens
## gaps in foliage for the action, then puts all of it back exactly.
##
## Scenery is any child of the world in group "environment" or one that holds
## the WorldEnvironment. Shots list gaps as `clear`: [[x, z, radius], ...].
const Beds = preload("res://src/environment/beds.gd")
const AntModel = preload("res://src/ant_model.gd")
const GONE := Transform3D(Basis(Vector3.ZERO, Vector3.ZERO, Vector3.ZERO), Vector3(0, -50, 0))

var _hidden: Array = []
var _labels: Array = []
var _layers: Array = []
var _scenery: Array[Node] = []
var _cuts: Dictionary = {}
var _zones: Dictionary = {}
var _open: Dictionary = {}
var _key_of: Array[String] = []
var _concealed := false
var _outside: Array[Node3D] = []

func take(world: Node, show: Node, handover: Camera3D) -> void:
	for child in world.get_children():
		if child == show:
			continue
		if child.is_in_group("environment") or child is WorldEnvironment or not child.find_children("*", "WorldEnvironment", true, false).is_empty():
			_scenery.append(child)
		elif child is CanvasLayer:
			_layers.append([child, child.visible])
			child.visible = false
		elif child is Node3D:
			var busy: bool = handover != null and child.is_ancestor_of(handover)
			_hidden.append([child, child.visible, child.process_mode, busy])
			if child is Label3D:
				_labels.append([child, child.visible])
			for label in child.find_children("*", "Label3D", true, false):
				_labels.append([label, label.visible])
	conceal()

func conceal() -> void:
	if _concealed:
		return
	_concealed = true
	for entry in _hidden:
		if is_instance_valid(entry[0]):
			entry[0].visible = false
			if not entry[3]:
				entry[0].process_mode = Node.PROCESS_MODE_DISABLED

## Bring the gameplay cast and props back, still without floating text.
func reveal() -> void:
	_concealed = false
	for entry in _hidden:
		if is_instance_valid(entry[0]):
			entry[0].visible = entry[1]
			entry[0].process_mode = entry[2]
	for entry in _labels:
		if is_instance_valid(entry[0]):
			entry[0].visible = false

## For a closed set (`indoors` in a shot): scenery nobody can see through its walls is not drawn.
## The sky and the sun stay.
func shut(closed: bool) -> void:
	if closed and _outside.is_empty():
		for root in _scenery:
			for part in root.get_children():
				if part is Node3D and part.visible and part.find_children("*", "WorldEnvironment", true, false).is_empty():
					part.visible = false
					_outside.append(part)
	elif not closed:
		for part in _outside:
			if is_instance_valid(part):
				part.visible = true
		_outside.clear()

func restore() -> void:
	reveal()
	shut(false)
	clear_for(-1)
	for entry in _labels + _layers:
		if is_instance_valid(entry[0]):
			entry[0].visible = entry[1]

## The gameplay model playing `role`, or null. For shots that use `reveal`.
func resident(role: String) -> Node3D:
	for entry in _hidden:
		if not is_instance_valid(entry[0]):
			continue
		var found: Array = entry[0].find_children("*", "Node3D", true, false)
		found.push_front(entry[0])
		for node in found:
			if node.get_script() == AntModel and node.role == role:
				return node
	return null

# ---- foliage ----------------------------------------------------------------
## Work out once which plants each shot has to lose.
func survey(shots: Array) -> void:
	for shot in shots:
		var zones: Array = shot.get("clear", [])
		var key := str(zones) if not zones.is_empty() else ""
		_key_of.append(key)
		_zones[key] = zones
		if key != "" and not _cuts.has(key):
			_cuts[key] = _find(zones)

func _find(zones: Array) -> Array:
	var found: Array = []
	if DisplayServer.get_name() == "headless":
		return found
	for root in _scenery:
		for node in root.find_children("*", "GeometryInstance3D", true, false):
			if node is MultiMeshInstance3D:
				if node.multimesh == null or node.is_in_group(&"beds") or node.get_parent().is_in_group(&"beds"):
					continue
				var box: AABB = node.global_transform * node.multimesh.get_aabb()
				var near: Array = zones.filter(func(z): return _overlaps(box, z))
				if near.is_empty():
					continue
				var which := PackedInt32Array()
				var kept: Array[Transform3D] = []
				var frame: Transform3D = node.global_transform
				for i in range(node.multimesh.instance_count):
					var local: Transform3D = node.multimesh.get_instance_transform(i)
					var p := frame * local.origin
					for z in near:
						if Vector2(p.x - z[0], p.z - z[1]).length_squared() < z[2] * z[2]:
							which.append(i)
							kept.append(local)
							break
				if not which.is_empty():
					found.append([node, which, kept])
			elif node is MeshInstance3D and node.visible:
				# Single plants and stones; never ground, water, walls or landmarks.
				var box: AABB = node.global_transform * node.get_aabb()
				if box.size.y < 0.25 or maxf(box.size.x, box.size.z) > 7.0:
					continue
				var middle := box.get_center()
				for z in zones:
					if Vector2(middle.x - z[0], middle.z - z[1]).length() < z[2]:
						found.append([node, null, null])
						break
	return found

func _overlaps(box: AABB, zone: Array) -> bool:
	var x: float = clampf(zone[0], box.position.x, box.end.x)
	var z: float = clampf(zone[1], box.position.z, box.end.z)
	return Vector2(x - zone[0], z - zone[1]).length() < zone[2]

func clear_for(shot: int) -> void:
	var key := _key_of[shot] if shot >= 0 else ""
	if _open.get("key", "") == key:
		return
	for entry in _cuts.get(_open.get("key", ""), []):
		_set_cut(entry, false)
	for entry in _cuts.get(key, []):
		_set_cut(entry, true)
	_open["key"] = key
	# Plants that come and go with the camera look here.
	Beds.openings = _zones.get(key, [])

func _set_cut(entry: Array, cut: bool) -> void:
	if not is_instance_valid(entry[0]):
		return
	if entry[1] == null:
		entry[0].visible = not cut
		return
	for n in range(entry[1].size()):
		entry[0].multimesh.set_instance_transform(entry[1][n], GONE if cut else entry[2][n])
