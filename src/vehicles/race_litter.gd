extends Node3D
## Only the models. The simulation owns the trajectory and any wheel impacts.
const Course = preload("res://src/vehicles/race_course.gd")
var _nodes := {}

func drop(cart, keys: Array, pieces: Array) -> void:
	# The simulation appends this batch before emitting shed.
	for i in range(maxi(0, pieces.size() - keys.size()), pieces.size()):
		var bit: Dictionary = pieces[i]
		var node: Node3D = cart.visual().part_node(bit.key)
		if not is_instance_valid(node):
			continue
		node.reparent(self, true)
		_nodes[bit.id] = node

func move(dt: float, sim) -> void:
	var pieces: Array = sim.debris.pieces
	if pieces.is_empty():
		return
	for id in _nodes.keys():
		if id < pieces[0].id:
			_nodes[id].queue_free()
			_nodes.erase(id)
	for bit in pieces:
		var node: Node3D = _nodes.get(bit.id)
		if not is_instance_valid(node):
			continue
		var at := Course.flat_point(bit.along, bit.lane)
		at.y = bit.y
		node.global_position = at
		if bit.spin.length() > 0.2 and (bit.speed > 0.05 or bit.rise != 0.0):
			node.global_rotate(bit.spin.normalized(), bit.spin.length() * dt)

func clear() -> void:
	for node in _nodes.values():
		node.queue_free()
	_nodes.clear()
