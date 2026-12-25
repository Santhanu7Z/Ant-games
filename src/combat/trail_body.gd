extends SkeletonModifier3D
## Bends a long body along the path its front has walked, so a centipede flows
## round corners instead of swinging like a plank.
const SPACING := 0.12
var chain: String = "seg"
var subject: Node3D
var strength: float = 1.0
var _bones: Array[int] = []
var _behind: Array[float] = []
var _trail: PackedVector3Array = []

func _ready() -> void:
	var skeleton := get_skeleton()
	for i in range(64):
		var bone := skeleton.find_bone("%s%d" % [chain, i])
		if bone < 0:
			break
		_bones.append(bone)
		_behind.append(skeleton.get_bone_global_rest(bone).origin.z)

func _reset_trail(front: Transform3D) -> void:
	_trail.clear()
	for i in range(64):
		_trail.append(front * Vector3(0, 0, i * SPACING))

func _process_modification() -> void:
	if subject == null or not subject.is_inside_tree():
		return
	var here := subject.global_transform.orthonormalized()
	if _trail.is_empty() or _trail[0].distance_to(here.origin) > 2.5:
		_reset_trail(here)
	while _trail[0].distance_to(here.origin) > SPACING:
		_trail.insert(0, _trail[0].move_toward(here.origin, SPACING))
		_trail.resize(64)
	var skeleton := get_skeleton()
	var to_local := here.affine_inverse()
	# Read every segment before moving any: they are chained.
	var poses: Array[Transform3D] = []
	for bone in _bones:
		poses.append(skeleton.get_bone_global_pose(bone))
	for i in range(_bones.size()):
		var back := _behind[i]
		if back <= 0.0:
			continue
		var point := to_local * _along(here.origin, back)
		var ahead := to_local * _along(here.origin, back - SPACING)
		var dir := ahead - point
		if dir.length_squared() < 0.0001:
			continue
		var yaw := atan2(-dir.x, -dir.z) * strength
		# Swing the segment about its rest position, keeping its own animation.
		var pivot := Vector3(0, 0, back)
		var place := pivot.lerp(Vector3(point.x, 0, point.z), strength)
		var bend := Transform3D(Basis(Vector3.UP, yaw), place) * Transform3D(Basis.IDENTITY, -pivot)
		skeleton.set_bone_global_pose(_bones[i], bend * poses[i])

func _along(front: Vector3, distance: float) -> Vector3:
	if distance <= 0.0:
		return front
	var lead := front.distance_to(_trail[0])
	if distance <= lead:
		return front.lerp(_trail[0], distance / maxf(lead, 0.001))
	var x := (distance - lead) / SPACING
	var i := mini(int(x), _trail.size() - 2)
	return _trail[i].lerp(_trail[i + 1], clampf(x - i, 0.0, 1.0))
