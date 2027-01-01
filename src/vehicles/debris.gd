extends RefCounted
## All race debris, including pieces with no model. Rendering never changes a lap time.
const Course = preload("res://src/vehicles/race_course.gd")
const LIMIT := 14
signal bounced(along: float, lane: float, closing: float)
var pieces: Array[Dictionary] = []
var _next := 0

func drop(body, keys: Array) -> void:
	for key in keys:
		var spin := Vector3(sin(body.distance * 3.0), cos(body.distance * 5.0), sin(body.lane * 7.0)) * 6.0
		pieces.append({"cooldown": 0.16, "id": _next, "key": key, "along": body.distance - 0.4,
			"lane": clampf(body.lane, -2.6, 2.6), "y": body.height + 0.5, "rise": 2.4,
			"speed": body.speed * 0.55, "drift": 1.3 if body.lane < 0.0 else -1.3, "spin": spin})
		_next += 1
	while pieces.size() > LIMIT:
		pieces.pop_front()

func step(dt: float, bodies: Array) -> void:
	for bit in pieces:
		bit.cooldown = maxf(0.0, bit.cooldown - dt)
		var ground := Course.height(bit.along, bit.lane) + 0.18
		if bit.speed > 0.05 or bit.y > ground + 0.01 or bit.rise > 0.0:
			bit.rise -= 9.8 * dt
			bit.y += bit.rise * dt
			bit.along += bit.speed * dt
			bit.lane = clampf(bit.lane + bit.drift * dt, -3.3, 3.3)
			ground = Course.height(bit.along, bit.lane) + 0.18
			if bit.y < ground:
				bit.y = ground
				bit.rise = absf(bit.rise) * 0.38 if bit.rise < -0.8 else 0.0
				bit.speed *= 0.72
				bit.drift *= 0.6
				bit.spin *= 0.55
		if bit.cooldown > 0.0 or bit.y > ground + 0.55:
			continue
		for body in bodies:
			if body.finished_at >= 0.0 or absf(body.height - bit.y) > 0.68:
				continue
			var gap := Course.separation(bit.along, body.distance)
			var closing: float = body.speed - bit.speed
			if closing > 1.5 and absf(gap) < 1.2 and absf(body.lane - bit.lane) < 1.2:
				bit.cooldown = 0.35
				bit.speed += closing * 0.8
				bit.rise = 1.8
				bit.drift = 1.8 if bit.lane >= body.lane else -1.8
				bit.spin = Vector3(5, 3, -4)
				bit.y = ground + 0.03
				var kick: float = closing * 0.09 / (body.mass + 0.09)
				body.speed -= kick
				body.slip -= signf(bit.drift) * kick * 0.6
				body.spin -= signf(bit.drift) * kick * 0.45
				body.jolt = maxf(body.jolt, kick)
				body.rise = maxf(body.rise, 0.7)
				bounced.emit(bit.along, bit.lane, closing)
				break
