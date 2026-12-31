extends Camera3D
## Over-the-shoulder framing for conversations. It stays on one side of the
## line between the speakers and pulls in when something is in the way.
const HEAD_SHARE: float = 0.78
var _goal := Transform3D.IDENTITY
var _drift := Vector3.ZERO
var _side: float = 1.0
var _heights: Dictionary = {}
var _ignored: Array[RID] = []

func _ready() -> void:
	fov = 36.0
	near = 0.05
	far = 400.0
	set_process(false)

func ignore(body: CollisionObject3D) -> void:
	_ignored.append(body.get_rid())

func open(pip: Node3D, other: Node3D) -> void:
	var line := _flat(other.global_position - pip.global_position)
	var across := line.cross(Vector3.UP)
	# Pip carries his staff on the right, so look over the left shoulder
	# unless that side is blocked, and then keep to the side chosen.
	var middle := (pip.global_position + other.global_position) * 0.5 + Vector3.UP * 1.2
	_side = -1.0 if _reach(middle, middle - across * 3.0) > 0.7 or _reach(middle, middle + across * 3.0) < 0.7 else 1.0

func frame(pip: Node3D, other: Node3D, speaker: Node3D) -> void:
	var line := _flat(other.global_position - pip.global_position)
	var across := line.cross(Vector3.UP) * _side
	var gap := pip.global_position.distance_to(other.global_position)
	var head := _head(speaker)
	var eye: Vector3
	if speaker == pip:
		eye = pip.global_position + line * minf(2.7, gap * 0.82) + across * lerpf(1.7, 1.15, clampf(gap - 1.5, 0.0, 1.0)) + Vector3.UP * (head * 0.95)
	else:
		var back := minf(1.5, 0.4 + gap * 0.4)
		eye = pip.global_position - line * back + across * 1.2 + Vector3.UP * 1.66
		if eye.distance_to(speaker.global_position) > 4.6:
			eye = speaker.global_position + (eye - speaker.global_position).normalized() * 4.6
			eye.y = speaker.global_position.y + maxf(1.3, head)
	var focus := speaker.global_position + Vector3.UP * head
	var clear := _reach(focus, eye)
	if clear < 1.0:
		eye = focus.lerp(eye, maxf(0.35, clear - 0.08))
	# Aim below the face, so that it sits above the dialogue box.
	# Leave room on the side the speaker faces, without crossing the axis.
	var distance := focus.distance_to(eye)
	var toward := line if speaker == pip else -line
	var screen_right := (focus - eye).cross(Vector3.UP).normalized()
	var lead := screen_right * screen_right.dot(toward) * 0.19
	var aim := focus + (lead - Vector3.UP * 0.105) * distance
	_goal = Transform3D(Basis.IDENTITY, eye).looking_at(aim, Vector3.UP)
	_drift = (focus - eye).normalized() * 0.035
	if not current or eye.distance_to(global_position) > 1.2:
		global_transform = _goal
	make_current()
	set_process(true)

func close() -> void:
	set_process(false)

func _process(delta: float) -> void:
	# Ease the push-in to a stop even if the player waits on a choice.
	var fraction := 1.0 - exp(-0.5 * delta)
	_goal.origin += _drift * (2.0 * fraction)
	_drift *= 1.0 - fraction
	global_transform = global_transform.interpolate_with(_goal, minf(1.0, delta * 4.0))

func _reach(from: Vector3, to: Vector3) -> float:
	var ray := PhysicsRayQueryParameters3D.create(from, to, 1)
	ray.exclude = _ignored
	var hit := get_world_3d().direct_space_state.intersect_ray(ray)
	return 1.0 if hit.is_empty() else from.distance_to(hit.position) / maxf(0.01, from.distance_to(to))

func _head(actor: Node3D) -> float:
	if not _heights.has(actor):
		var top := 0.0
		for mesh in actor.find_children("*", "MeshInstance3D", true, false):
			var box: AABB = actor.global_transform.affine_inverse() * mesh.global_transform * mesh.get_aabb()
			top = maxf(top, box.end.y)
		_heights[actor] = clampf(top * HEAD_SHARE * actor.global_basis.get_scale().y, 0.9, 2.3)
	return _heights[actor]

static func _flat(v: Vector3) -> Vector3:
	v.y = 0.0
	return v.normalized() if v.length() > 0.01 else Vector3.FORWARD
