extends Node3D
## Parts that have come off. They tumble, settle, and get in the way: driving
## over one costs a bump, and kicks it aside.
const Course = preload("res://src/vehicles/race_course.gd")
const LIMIT := 14
var _bits: Array[Dictionary] = []

func drop(cart, keys: Array, body) -> void:
	for key in keys:
		var node: Node3D = cart.visual().part_node(key)
		if not is_instance_valid(node):
			continue
		var at := node.global_transform
		node.get_parent().remove_child(node)
		add_child(node)
		node.global_transform = at
		var spin := Vector3(sin(body.distance * 3.0), cos(body.distance * 5.0), sin(body.lane * 7.0)) * 6.0
		_bits.append({"node": node, "along": body.distance - 0.4, "lane": clampf(body.lane, -2.6, 2.6), "y": at.origin.y, "rise": 2.4, "speed": body.speed * 0.55, "drift": 1.3 if body.lane < 0.0 else -1.3, "spin": spin})
	while _bits.size() > LIMIT:
		_bits.pop_front().node.queue_free()

func move(dt: float, sim) -> void:
	for bit in _bits:
		var node: Node3D = bit.node
		var ground := Course.height(bit.along, bit.lane) + 0.12
		if bit.speed > 0.05 or bit.y > ground + 0.01:
			var before := Course.flat_point(bit.along, bit.lane)
			bit.rise -= 9.8 * dt
			bit.y += bit.rise * dt
			bit.along += bit.speed * dt
			bit.lane = clampf(bit.lane + bit.drift * dt, -3.3, 3.3)
			if bit.y < ground:
				bit.y = ground
				bit.rise = absf(bit.rise) * 0.38 if bit.rise < -0.8 else 0.0
				bit.speed *= 0.72
				bit.drift *= 0.6
				bit.spin *= 0.55
			node.global_position += Course.flat_point(bit.along, bit.lane) - before
			node.global_position.y = bit.y
			if bit.spin.length() > 0.2:
				node.global_rotate(bit.spin.normalized(), bit.spin.length() * dt)
			continue
		for body in sim.bodies:
			var gap := fposmod(body.distance - bit.along + Course.LENGTH * 0.5, Course.LENGTH) - Course.LENGTH * 0.5
			if absf(gap) < 0.7 and absf(body.lane - bit.lane) < 0.75 and body.speed > 1.5:
				bit.speed = body.speed * 0.8
				bit.rise = 1.8
				bit.drift = 1.8 if bit.lane >= body.lane else -1.8
				bit.spin = Vector3(5, 3, -4)
				bit.y = ground + 0.03
				body.speed *= 0.93
				body.rise = maxf(body.rise, 0.7)
				break

func clear() -> void:
	for bit in _bits:
		bit.node.queue_free()
	_bits.clear()
