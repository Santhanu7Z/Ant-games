extends Node3D
## A small articulated ant. The mesh faces local -Z, with its feet at y=0.
## Set role before adding this node to the scene. Animation is driven by locomotion.

@export var role: String = "pip"
@export var animate: bool = true

var _thorax: Node3D
var _head: Node3D
var _abdomen: Node3D
var _limbs: Array[Node3D] = []
var _feelers: Array[Node3D] = []
var _scarf_tail: Node3D
var _phase: float = 0.0
var _moving: float = 0.0
var _target_motion: float = 0.0
var _airborne: bool = false
var _shell: StandardMaterial3D
var _head_mat: StandardMaterial3D
var _joint: StandardMaterial3D
var _accent: StandardMaterial3D
var _thread: StandardMaterial3D
var _wood: StandardMaterial3D

func material(color: Color, roughness: float = 0.66, metallic: float = 0.0) -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	mat.roughness = roughness
	mat.metallic = metallic
	return mat

func _sphere(parent: Node3D, pos: Vector3, radii: Vector3, mat: Material) -> MeshInstance3D:
	var mesh := SphereMesh.new()
	mesh.radius = 1.0
	mesh.height = 2.0
	mesh.radial_segments = 24
	mesh.rings = 12
	var obj := MeshInstance3D.new()
	obj.mesh = mesh
	obj.material_override = mat
	parent.add_child(obj)
	obj.position = pos
	obj.scale = radii
	return obj

func _rod(parent: Node3D, from_pos: Vector3, to_pos: Vector3, radius: float, mat: Material, tip: float = -1.0) -> MeshInstance3D:
	var axis := to_pos - from_pos
	var mesh := CylinderMesh.new()
	mesh.bottom_radius = radius
	mesh.top_radius = radius if tip < 0.0 else tip
	mesh.height = axis.length()
	mesh.radial_segments = 10
	mesh.rings = 1
	var obj := MeshInstance3D.new()
	obj.mesh = mesh
	obj.material_override = mat
	parent.add_child(obj)
	obj.position = (from_pos + to_pos) * 0.5
	if axis.length_squared() > 0.000001:
		obj.basis = Basis(Quaternion(Vector3.UP, axis.normalized()))
	return obj

func _pivot(parent: Node3D, pos: Vector3) -> Node3D:
	var child := Node3D.new()
	parent.add_child(child)
	child.position = pos
	return child

func _ready() -> void:
	var dark := Color("#38251d")
	var face := Color("#593b2b")
	var accent := Color("#d9ad3c")
	match role:
		"juniper":
			dark = Color("#423024")
			face = Color("#714b35")
			accent = Color("#3c9b83")
		"moss":
			dark = Color("#432923")
			face = Color("#69402b")
			accent = Color("#a5a64a")
		"onyx":
			dark = Color("#252322")
			face = Color("#363231")
			accent = Color("#e4e1c9")
		"ember":
			dark = Color("#492b22")
			face = Color("#b65b31")
			accent = Color("#ad4234")
		"mint":
			dark = Color("#60402d")
			face = Color("#795638")
			accent = Color("#32968b")
		"vale":
			dark = Color("#392923")
			face = Color("#553a2e")
			accent = Color("#77659c")
	_shell = material(dark, 0.47)
	_head_mat = material(face, 0.53)
	_joint = material(dark.darkened(0.26), 0.57)
	_accent = material(accent, 0.84)
	_thread = material(accent.lightened(0.22), 0.91)
	_wood = material(Color("#927049"), 0.9)
	if role == "onyx":
		scale = Vector3.ONE * 1.42
	elif role == "juniper":
		scale = Vector3.ONE * 1.06
	elif role == "moss":
		scale = Vector3.ONE * 1.12

	_abdomen = _pivot(self, Vector3(0.0, 0.53, 0.13))
	_sphere(_abdomen, Vector3(0.0, -0.035, 0.17), Vector3(0.235, 0.265, 0.365), _shell).rotation.x = 0.27
	# The narrow two-node waist and small thoracic spines are leafcutter cues.
	_sphere(self, Vector3(0.0, 0.66, 0.13), Vector3(0.102, 0.105, 0.13), _joint)
	_sphere(self, Vector3(0.0, 0.71, 0.075), Vector3(0.105, 0.11, 0.11), _shell)
	_thorax = _pivot(self, Vector3(0.0, 0.9, 0.0))
	_sphere(_thorax, Vector3.ZERO, Vector3(0.178, 0.245, 0.148), _shell)
	for side in [-1.0, 1.0]:
		for index in range(3):
			var point := Vector3(side * 0.12, 0.12 - 0.085 * index, 0.09)
			_rod(_thorax, point, point + Vector3(side * 0.055, 0.052, 0.066), 0.044, _shell, 0.007)

	_head = _pivot(self, Vector3(0.0, 1.265, -0.037))
	_sphere(self, Vector3(0.0, 1.105, 0.0), Vector3(0.098, 0.124, 0.096), _joint)
	_sphere(_head, Vector3.ZERO, Vector3(0.268, 0.243, 0.214), _head_mat)
	var eye_white := material(Color("#eadbb7"), 0.47)
	var iris := material(Color("#7a4e23"), 0.4)
	var pupil := material(Color("#181714"), 0.38)
	var shine := material(Color("#fff7dc"), 0.36)
	for side in [-1.0, 1.0]:
		var eye := _pivot(_head, Vector3(side * 0.141, 0.025, -0.163))
		eye.rotation.y = -side * 0.25
		_sphere(eye, Vector3.ZERO, Vector3(0.094, 0.105, 0.065), eye_white)
		_sphere(eye, Vector3(0.0, -0.003, -0.055), Vector3(0.057, 0.073, 0.021), iris)
		_sphere(eye, Vector3(0.0, -0.003, -0.072), Vector3(0.037, 0.053, 0.016), pupil)
		_sphere(eye, Vector3(-0.014, 0.024, -0.083), Vector3(0.014, 0.014, 0.007), shine)
		_rod(_head, Vector3(side * 0.077, 0.129, -0.184), Vector3(side * 0.184, 0.137, -0.167), 0.017, _shell)
		# Rounded mandibles, kept small and tucked below the face.
		var mandible := _sphere(_head, Vector3(side * 0.073, -0.147, -0.157), Vector3(0.064, 0.036, 0.075), _shell)
		mandible.rotation.y = side * 0.3
		# An elbow in each antenna is essential to the ant silhouette.
		var feeler := _pivot(_head, Vector3(side * 0.105, 0.196, -0.023))
		_feelers.append(feeler)
		var elbow := Vector3(side * 0.103, 0.183, -0.025)
		var end_pos := Vector3(side * 0.205, 0.208, -0.159)
		_rod(feeler, Vector3.ZERO, elbow, 0.021, _shell, 0.017)
		_sphere(feeler, elbow, Vector3.ONE * 0.026, _shell)
		_rod(feeler, elbow, end_pos, 0.019, _shell, 0.011)
		_sphere(feeler, end_pos, Vector3.ONE * 0.021, _shell)

	# Six limbs: the lower pair bears weight, two pairs act as arms.
	for pair in range(3):
		for side in [-1.0, 1.0]:
			var limb := _pivot(self, Vector3(side * 0.125, [0.57, 0.81, 1.015][pair], 0.0))
			_limbs.append(limb)
			var joint_pos: Vector3
			var hand_pos: Vector3
			if pair == 0:
				joint_pos = Vector3(side * 0.14, -0.26, 0.023)
				hand_pos = Vector3(side * 0.19, -0.51, -0.035)
			elif pair == 1:
				joint_pos = Vector3(side * 0.138, -0.19, -0.048)
				hand_pos = Vector3(side * 0.15, -0.24, -0.164)
			else:
				joint_pos = Vector3(side * 0.19, -0.09, -0.008)
				hand_pos = Vector3(side * 0.205, -0.135, -0.172)
				if side > 0.0 and role in ["pip", "juniper", "moss"]:
					hand_pos = Vector3(0.245, -0.035, -0.14)
			_rod(limb, Vector3.ZERO, joint_pos, 0.036 if pair == 0 else 0.027, _shell, 0.026)
			_sphere(limb, joint_pos, Vector3.ONE * 0.042, _joint)
			_rod(limb, joint_pos, hand_pos, 0.026, _shell, 0.022)
			_sphere(limb, hand_pos, Vector3(0.053, 0.048, 0.082) if pair == 0 else Vector3(0.045, 0.051, 0.044), _shell)
			if pair == 2 and side > 0.0:
				_add_prop(limb, hand_pos)

	# Thick neckerchief, stitched knot and two fabric ends.
	_sphere(self, Vector3(0.0, 1.087, -0.01), Vector3(0.188, 0.073, 0.176), _accent)
	_sphere(self, Vector3(0.028, 1.065, -0.166), Vector3(0.075, 0.066, 0.05), _accent)
	_sphere(self, Vector3(-0.02, 1.005, -0.161), Vector3(0.056, 0.07, 0.02), _thread).rotation.z = -0.26
	_sphere(self, Vector3(0.064, 0.991, -0.145), Vector3(0.049, 0.087, 0.024), _accent).rotation.z = 0.32
	_scarf_tail = _pivot(self, Vector3(-0.118, 1.075, 0.125))
	_sphere(_scarf_tail, Vector3(-0.063, -0.058, 0.155), Vector3(0.066, 0.024, 0.19), _accent).rotation.y = -0.3
	_sphere(_scarf_tail, Vector3(-0.01, -0.11, 0.21), Vector3(0.041, 0.02, 0.18), _thread).rotation.y = 0.24

	if role == "moss":
		_add_acorn_hat()
	elif role == "juniper":
		# Wire-tool belt and distinctive teal bandanna knot.
		_sphere(self, Vector3(0.0, 0.755, -0.025), Vector3(0.182, 0.049, 0.158), _accent)
		_sphere(self, Vector3(-0.18, 0.72, -0.02), Vector3(0.072, 0.087, 0.08), _wood)
		_sphere(_head, Vector3(-0.206, 0.116, 0.034), Vector3(0.069, 0.06, 0.051), _accent)
		_sphere(_head, Vector3(-0.251, 0.111, 0.04), Vector3(0.077, 0.027, 0.033), _thread).rotation.z = -0.4

func _add_prop(parent: Node3D, grip: Vector3) -> void:
	if role == "pip":
		var high := grip + Vector3(0.01, 0.55, 0.025)
		_rod(parent, grip + Vector3(-0.015, -0.85, 0.0), high, 0.033, _wood, 0.025)
		_rod(parent, high, high + Vector3(-0.12, 0.2, -0.023), 0.025, _wood, 0.011)
		_rod(parent, high, high + Vector3(0.118, 0.17, 0.035), 0.024, _wood, 0.011)
		var leaf := _sphere(parent, high + Vector3(0.097, -0.09, -0.01), Vector3(0.1, 0.058, 0.014), material(Color("#829c42"), 0.86))
		leaf.rotation.z = 0.4
		for i in range(4):
			_rod(parent, high + Vector3(0.0, -0.06 - 0.021 * i, -0.032), high + Vector3(0.0, -0.054 - 0.021 * i, 0.03), 0.012, _thread)
	elif role == "juniper":
		var metal := material(Color("#b0b3a3"), 0.37, 0.52)
		var end_pos := grip + Vector3(0.0, 0.27, 0.0)
		_rod(parent, grip + Vector3(0.0, -0.12, 0.0), end_pos, 0.025, metal)
		for side in [-1.0, 1.0]:
			_rod(parent, end_pos, end_pos + Vector3(side * 0.064, 0.064, 0.0), 0.034, metal, 0.026)
			_rod(parent, end_pos + Vector3(side * 0.064, 0.064, 0.0), end_pos + Vector3(side * 0.055, 0.13, 0.0), 0.027, metal, 0.018)
	elif role == "moss":
		var tube := material(Color("#65913e"), 0.75)
		_rod(parent, grip + Vector3(0.0, -0.08, 0.08), grip + Vector3(0.0, 0.18, -0.22), 0.07, tube, 0.06)

func _add_acorn_hat() -> void:
	var cap_mat := material(Color("#8f673f"), 0.84)
	var scale_mat := material(Color("#ac8052"), 0.87)
	_sphere(_head, Vector3(0.0, 0.178, 0.044), Vector3(0.258, 0.118, 0.203), cap_mat)
	for i in range(14):
		var angle := TAU * float(i) / 14.0
		for row in range(2):
			var ring := 0.21 - 0.055 * row
			_sphere(_head, Vector3(cos(angle) * ring, 0.207 + row * 0.05, 0.044 + sin(angle) * ring * 0.79), Vector3(0.038, 0.024, 0.038), scale_mat)
	_rod(_head, Vector3(0.0, 0.25, 0.055), Vector3(0.035, 0.352, 0.072), 0.028, _wood, 0.016)

func set_locomotion(speed_value: float, grounded: bool = true) -> void:
	_target_motion = clampf(speed_value / 3.6, 0.0, 1.4)
	_airborne = not grounded

func _process(delta: float) -> void:
	if not animate or _head == null:
		return
	_moving = lerpf(_moving, _target_motion, minf(delta * 10.0, 1.0))
	_phase += delta * (2.2 + _moving * 7.8)
	var walk_scale := minf(_moving, 1.0)
	var sway := sin(_phase) * walk_scale
	_abdomen.rotation.x = cos(_phase) * walk_scale * 0.10
	_thorax.rotation.z = sway * 0.035
	_head.rotation.z = sway * 0.035
	_head.position.y = 1.265 + absf(sin(_phase)) * walk_scale * 0.029 + sin(_phase * 0.42) * 0.009
	for i in range(_limbs.size()):
		var side := -1.0 if i % 2 == 0 else 1.0
		var pair := i / 2
		var swing := side * sway
		if pair < 1:
			_limbs[i].rotation.x = swing * 0.53 - (0.30 if _airborne else 0.0)
		elif pair < 2:
			_limbs[i].rotation.x = -swing * 0.22
		else:
			_limbs[i].rotation.x = -swing * (0.06 if role in ["pip", "juniper", "moss"] and side > 0.0 else 0.25)
	for i in range(_feelers.size()):
		_feelers[i].rotation.x = sin(_phase * 0.6 + i) * (0.045 + 0.06 * walk_scale)
		_feelers[i].rotation.z = cos(_phase * 0.52 + i) * 0.035
	_scarf_tail.rotation.x = -walk_scale * 0.4 + sin(_phase * 0.9) * 0.13
	_scarf_tail.rotation.y = sway * 0.18
