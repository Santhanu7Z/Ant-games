extends RefCounted
## One bounded history of water contacts per yard. Coordinates and distances in cm.
const Layout = preload("res://src/environment/layout.gd")
const LIFE := 0.76
const STRIDE := 0.43
const MAX_RINGS := 4
const WATER_Y := -0.05
const EMPTY := Vector4(0, 0, 0, 0)
var rings := PackedVector4Array([EMPTY, EMPTY, EMPTY, EMPTY])
var _next := 0
var _last := Vector2.ZERO
var _wet := false
var _distance := 0.0
var _pending := 0.0

func update(dt: float, feet: Vector3, present: bool) -> bool:
	var changed := false
	for i in MAX_RINGS:
		var ring := rings[i]
		if ring.w == 0.0:
			continue
		ring.z += dt
		rings[i] = EMPTY if ring.z >= LIFE else ring
		changed = true
	_pending = maxf(0.0, _pending - dt)
	var p := Vector2(feet.x, feet.z)
	var pond := present and feet.y <= WATER_Y + 0.01 and Layout.pond_distance(p) < 0.0
	var film := present and absf(feet.y) <= 0.02 and Layout.in_puddle(p, -0.02)
	if not (pond or film):
		_wet = false
		_distance = 0
		return changed
	var travel := p.distance_to(_last)
	_last = p
	if _wet:
		_distance += travel
	if not _wet or (_distance >= STRIDE and _pending <= 0.0):
		var strength := 1.0 if not _wet else 0.65
		rings[_next] = Vector4(p.x, p.y, 0, strength if pond else strength * 0.52)
		_next = (_next + 1) % MAX_RINGS
		_pending = 0.12
		_distance = 0
		changed = true
	_wet = true
	return changed
