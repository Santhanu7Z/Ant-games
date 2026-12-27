extends RefCounted
## One frame of live contacts plus a short history. All distances in cm.
const LIMIT := 8
const LIVE := 5
const LIFE := 0.8
var slots := PackedVector4Array()
var elevations := PackedFloat32Array()
var count := 0
var bounds := Rect2()
var _pending := {}
var _anchors := {}
var _trails: Array[Dictionary] = []

func _init() -> void:
	slots.resize(LIMIT)
	elevations.resize(LIMIT)

## Submit once per physics tick, in priority order. An omitted actor releases
## the stems at its last position. Repeated submissions replace the same id.
func update_actor(id: int, feet: Vector3, radius: float, strength := 1.0) -> void:
	if not feet.is_finite() or not is_finite(radius) or not is_finite(strength):
		return
	if radius <= 0 or strength <= 0 or (_pending.size() >= LIVE and not _pending.has(id)):
		return
	_pending[id] = {"at": feet, "radius": minf(radius, 3.0), "force": minf(strength, 1.0)}

func _leave(contact: Dictionary) -> void:
	var trail := contact.duplicate()
	trail.age = 0.0
	_trails.push_front(trail)
	if _trails.size() > LIMIT:
		_trails.pop_back()

func _write(contact: Dictionary, factor: float) -> void:
	var p: Vector3 = contact.at
	var extent := Vector2.ONE * float(contact.radius)
	var area := Rect2(Vector2(p.x, p.z) - extent, extent * 2.0)
	bounds = area if count == 0 else bounds.merge(area)
	slots[count] = Vector4(p.x, p.z, contact.radius, contact.force * factor)
	elevations[count] = p.y
	count += 1

func advance(dt: float) -> bool:
	var previous := count
	count = 0
	for trail in _trails:
		trail.age += dt
	while not _trails.is_empty() and _trails.back().age >= LIFE:
		_trails.pop_back()
	for id in _anchors.keys():
		if not _pending.has(id):
			_leave(_anchors[id])
			_anchors.erase(id)
	for id in _pending:
		var hit: Dictionary = _pending[id]
		if _anchors.has(id):
			var last: Dictionary = _anchors[id]
			if last.start.distance_to(hit.at) > hit.radius * 0.55:
				_leave({"at": last.start, "radius": last.radius, "force": last.force * 0.7})
				hit.start = hit.at
			else:
				hit.start = last.start
		else:
			hit.start = hit.at
		_anchors[id] = hit
		_write(hit, 1.0)
	_pending.clear()
	while _trails.size() > LIMIT - count:
		_trails.pop_back()
	for trail in _trails:
		# One small overshoot as the stem returns, at rest by LIFE.
		var t: float = trail.age / LIFE
		_write(trail, cos(t * PI) * (1.0 - smoothstep(0.0, 1.0, t)))
	for i in range(count, previous):
		slots[i] = Vector4.ZERO
		elevations[i] = 0.0
	return previous > 0 or count > 0
