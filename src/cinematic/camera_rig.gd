extends Node3D
## Moves the camera along a smooth curve through timed keys:
## [t, position, look_at, fov]. Adds operator sway, impact shake and focus.
var camera: Camera3D
var _sway := FastNoiseLite.new()
var _focus: float = 5.0

func _init() -> void:
	camera = Camera3D.new()
	camera.near = 0.045
	camera.far = 500.0
	add_child(camera)
	_sway.frequency = 0.55
	_sway.fractal_octaves = 2
	camera.attributes = CameraAttributesPractical.new()

## Keep the exposure of the gameplay picture; only depth of field is ours.
func adopt(target: Camera3D, world_attributes: CameraAttributes) -> void:
	var source: CameraAttributes = world_attributes
	if target != null:
		camera.near = target.near
		camera.far = maxf(target.far, 400.0)
		if target.attributes != null:
			source = target.attributes
	camera.attributes = source.duplicate() if source is CameraAttributesPractical else CameraAttributesPractical.new()

static func path(keys: Array, t: float, column: int) -> Variant:
	if t <= keys[0][0] or keys.size() == 1:
		return keys[0][column]
	for i in range(1, keys.size()):
		if t <= keys[i][0]:
			var a: Array = keys[i - 1]
			var b: Array = keys[i]
			var before: Array = keys[maxi(0, i - 2)]
			var after: Array = keys[mini(keys.size() - 1, i + 1)]
			var span: float = b[0] - a[0]
			var u: float = (t - a[0]) / span
			# Finite-difference tangents; end keys ease to the neighbour's speed.
			var va = (b[column] - before[column]) / maxf(0.001, b[0] - before[0])
			var vb = (after[column] - a[column]) / maxf(0.001, after[0] - a[0])
			if i == keys.size() - 1 and keys[i].size() > 4:
				vb = vb * 0.0
			var u2 := u * u
			var u3 := u2 * u
			return a[column] * (2.0 * u3 - 3.0 * u2 + 1.0) + va * span * (u3 - 2.0 * u2 + u) \
				+ b[column] * (3.0 * u2 - 2.0 * u3) + vb * span * (u3 - u2)
	return keys[-1][column]

func frame(shot: Dictionary, stage, t: float, clock: float, dt: float, snap: bool, handover: Camera3D, terrain) -> void:
	var keys: Array = shot.cam
	var calm := 1.0
	var blur: float = shot.get("dof", 0.05)
	if shot.get("handover", false) and is_instance_valid(handover):
		# The last key is wherever the gameplay camera stands right now.
		var goal := handover.global_transform
		var arrive: float = stage.length - 0.35
		keys = keys.duplicate()
		keys.append([arrive, goal.origin, goal.origin - goal.basis.z * 5.0, handover.fov, true])
		calm = 1.0 - smoothstep(arrive - 3.0, arrive - 0.2, t)
		blur *= calm
		if t >= arrive:
			camera.global_transform = goal
			camera.fov = handover.fov
			_dof(0.0, 5.0, 5.0)
			return
	var eye: Vector3 = path(keys, t, 1)
	var look: Vector3 = path(keys, t, 2)
	camera.fov = path(keys, t, 3)
	# `on` = [x, z]: heights in this shot are measured from the ground there.
	if shot.has("on"):
		var base: Vector3 = Vector3.UP * terrain.height(shot.on[0], shot.on[1])
		eye += base
		look += base
	if stage.get("ground") != null:
		terrain = stage.ground
	eye.y = maxf(eye.y, terrain.height(eye.x, eye.z) + 1.05)
	camera.global_position = eye
	camera.look_at(look)
	var shudder := 0.0
	for hit in stage.shakes:
		if t >= hit[0]:
			shudder += hit[1] * exp(-(t - hit[0]) / hit[2])
	# Retain the impact beats but limit high frequency kicks and horizon roll.
	shudder = 0.56 * minf(shudder, 1.25)
	var hand: float = shot.get("handheld", 0.25) * calm * 0.52
	var lens := camera.fov / 50.0
	var c := clock * 100.0
	camera.rotate_object_local(Vector3.RIGHT, deg_to_rad(_sway.get_noise_2d(c * 0.02, 0.0) * hand * 2.6 * lens + _sway.get_noise_2d(c * 0.22, 9.0) * shudder * 3.0))
	camera.rotate_object_local(Vector3.UP, deg_to_rad(_sway.get_noise_2d(c * 0.017, 40.0) * hand * 2.6 * lens + _sway.get_noise_2d(c * 0.2, 60.0) * shudder * 3.0))
	camera.rotate_object_local(Vector3.BACK, deg_to_rad(_sway.get_noise_2d(c * 0.013, 80.0) * hand * 0.75 + _sway.get_noise_2d(c * 0.18, 99.0) * shudder * 2.5) + 0.65 * float(shot.get("roll", 0.0)))
	camera.translate_object_local(Vector3(_sway.get_noise_2d(c * 0.25, 120.0), _sway.get_noise_2d(c * 0.24, 140.0), 0.0) * shudder * 0.12)
	# Shake can translate the eye downhill after the path was sampled.
	var actual := camera.global_position
	camera.global_position.y = maxf(actual.y, terrain.height(actual.x, actual.z) + 1.001)
	var target: Variant = stage.focus_target(t)
	var wanted := eye.distance_to(target if target is Vector3 else look)
	_focus = wanted if snap else lerpf(_focus, wanted, minf(1.0, dt * 5.0))
	_dof(blur, _focus, shot.get("depth", _focus * 0.35))

func _dof(amount: float, distance: float, depth: float) -> void:
	var a: CameraAttributesPractical = camera.attributes
	a.dof_blur_far_enabled = amount > 0.002
	a.dof_blur_near_enabled = amount > 0.002
	a.dof_blur_amount = amount
	a.dof_blur_far_distance = distance + depth
	a.dof_blur_far_transition = maxf(1.0, depth * 3.0)
	a.dof_blur_near_distance = maxf(0.05, distance - depth)
	a.dof_blur_near_transition = maxf(0.3, distance - depth) * 0.7
