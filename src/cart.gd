extends Node3D
## Small handmade cart with articulated wheels and a deforming tow line.
## Movement of the detached model may be controlled by a race controller.
const Build = preload("res://src/build_design.gd")
const WHEEL_RADIUS := 0.34
const TOW_DISTANCE := 2.35
const OAK := Color("#906441")
const OAK_LIGHT := Color("#c8a06d")
const OAK_DARK := Color("#654029")
const THREAD := Color("#e8af42")
const BUTTONS := [Color("#e9ca95"), Color("#a55340"), Color("#457f8c"), Color("#b99663")]

var target: Node3D
var follow_enabled: bool = true
var racing: bool = false
var design: Dictionary = Build.defaults()
var _visual: Node3D
var _cargo: Node3D
var _rope: MeshInstance3D
var _wheel_pivots: Array[Node3D] = []
var _cargo_kinds: Array[String] = []
var _last_position: Vector3
var _has_position: bool = false

func _ready() -> void:
	_visual = Node3D.new()
	_visual.name = "CartFrame"
	add_child(_visual)
	_cargo = Node3D.new()
	_cargo.name = "Cargo"
	add_child(_cargo)
	_rope = _rod(self, Vector3.ZERO, Vector3.UP, 0.023, THREAD)
	_rope.visible = false
	_build_frame()
	_rebuild_cargo()

func _process(delta: float) -> void:
	if follow_enabled and is_instance_valid(target) and not racing:
		var displacement: Vector3 = target.global_position - global_position
		displacement.y = 0.0
		var distance: float = displacement.length()
		if distance > TOW_DISTANCE:
			var direction: Vector3 = displacement.normalized()
			var travel: float = minf(distance - TOW_DISTANCE, delta * 7.5)
			global_position += direction * travel
			var wanted_yaw: float = atan2(-direction.x, -direction.z)
			rotation.y = lerp_angle(rotation.y, wanted_yaw, clampf(delta * 6.0, 0.0, 1.0))
		_rope.visible = true
		var hitch: Vector3 = Vector3(0.0, 0.42, -0.98)
		var hand: Vector3 = to_local(target.global_position + Vector3(0.0, 0.48, 0.0))
		_place_rod(_rope, hitch, hand)
	else:
		_rope.visible = false
	# Even when another controller owns movement, the wheels roll with travel.
	if _has_position:
		var travel_vector: Vector3 = global_position - _last_position
		travel_vector.y = 0.0
		var forward: Vector3 = -global_transform.basis.z.normalized()
		var roll: float = travel_vector.dot(forward) / _wheel_radius()
		for wheel in _wheel_pivots:
			wheel.rotate_x(-roll)
	_last_position = global_position
	_has_position = true

func add_cargo(kind: String) -> void:
	if not Build.STOCK["chassis"].has(kind) and not Build.STOCK["wheels"].has(kind) and not Build.STOCK["propulsion"].has(kind):
		return
	_cargo_kinds.append(kind)
	if is_instance_valid(_cargo):
		_add_cargo_mesh(kind, _cargo_kinds.size() - 1)

func clear_cargo() -> void:
	_cargo_kinds.clear()
	if is_instance_valid(_cargo):
		_empty(_cargo)

func set_design(value: Dictionary) -> void:
	design = value.duplicate(true)
	if is_instance_valid(_visual):
		_build_frame()

func _wheel_radius() -> float:
	return 0.38 if design.get("wheels") == "Cap" else WHEEL_RADIUS

static func _empty(parent: Node3D) -> void:
	for child in parent.get_children():
		parent.remove_child(child)
		child.queue_free()

func _rebuild_cargo() -> void:
	_empty(_cargo)
	for i in range(_cargo_kinds.size()):
		_add_cargo_mesh(_cargo_kinds[i], i)

func _add_cargo_mesh(kind: String, index: int) -> void:
	var item: Node3D = create_pickup(kind)
	_cargo.add_child(item)
	item.scale = Vector3.ONE * 0.59
	item.position = Vector3(-0.27 + float(index % 2) * 0.54, 0.53 + floorf(float(index) / 6.0) * 0.14, -0.47 + float(floori(float(index) / 2.0) % 3) * 0.44)
	item.rotation.y = float(index) * 1.71

func _build_frame() -> void:
	_empty(_visual)
	_wheel_pivots.clear()
	var leaf_frame: bool = design.get("chassis") == "Leaf"
	var radius: float = _wheel_radius()
	# The rough chassis is formed from sticks laid across two split rails.
	for side in [-0.48, 0.48]:
		_twig(_visual, Vector3(side, 0.36, -0.90), Vector3(side, 0.36, 0.96), 0.071)
		for z in [-0.63, 0.62]:
			_twig(_visual, Vector3(side, 0.40, z), Vector3(side, 0.78, z), 0.044)
			_bind(_visual, Vector3(side, 0.39, z), Vector3.FORWARD, 0.09)
		_twig(_visual, Vector3(side, 0.69, -0.75), Vector3(side, 0.75, 0.78), 0.056)
	for i in range(7):
		var z: float = -0.69 + float(i) * 0.23
		_twig(_visual, Vector3(-0.5, 0.45, z), Vector3(0.5, 0.45, z + 0.04 * sin(i * 1.8)), 0.053)
	for z in [-0.76, 0.76]:
		_twig(_visual, Vector3(-0.53, 0.72, z), Vector3(0.53, 0.72, z), 0.05)
		_twig(_visual, Vector3(-0.83, radius, z * 0.9), Vector3(0.83, radius, z * 0.9), 0.045)
	if leaf_frame:
		# Bowed leaf skin makes a lightweight floor and green side skirts.
		_leaf(_visual, Vector3(0.0, 0.50, 0.0), 1.65, 1.05, Color("#6c983d"))
		for side in [-1.0, 1.0]:
			var skirt: Node3D = _leaf(_visual, Vector3(side * 0.5, 0.57, 0.0), 1.58, 0.46, Color("#548639"))
			skirt.rotation.z = side * 1.13
	# Wheel pivots turn about X, with the cylinder faces on the exterior.
	var wheel_index: int = 0
	for z in [-0.68, 0.68]:
		for side in [-1.0, 1.0]:
			var wheel := Node3D.new()
			_visual.add_child(wheel)
			wheel.position = Vector3(0.76 * side, radius, z)
			_wheel_pivots.append(wheel)
			if design.get("wheels") == "Cap":
				_cap(wheel, radius, side)
			else:
				_button(wheel, radius, BUTTONS[wheel_index], side)
			wheel_index += 1
	if design.get("propulsion") == "Seed":
		# Seed pod counterweight with a little leaf fin.
		_ellipsoid(_visual, Vector3(0.0, 0.74, 0.69), Vector3(0.32, 0.22, 0.48), Color("#916336"))
		_twig(_visual, Vector3(0.0, 0.72, 0.83), Vector3(0.0, 1.32, 0.96), 0.032)
		var sail: Node3D = _leaf(_visual, Vector3(0.0, 1.12, 0.77), 0.58, 0.42, Color("#c4a74c"))
		sail.rotation.x = PI * 0.42
	else:
		# Coiled thread on a twig spool is the default winding mechanism.
		_twig(_visual, Vector3(-0.27, 0.68, 0.72), Vector3(0.27, 0.68, 0.72), 0.065)
		_bind(_visual, Vector3(0.0, 0.68, 0.72), Vector3.RIGHT, 0.13, 8)

## Creates a small standalone scrap model. It intentionally has no collider.
## The mission can attach a marker and perform its own proximity checks.
static func create_pickup(kind: String) -> Node3D:
	var root := Node3D.new()
	match kind:
		"Twig":
			for i in range(3):
				var y: float = 0.10 + i * 0.07
				_twig(root, Vector3(-0.48, y, -0.25 + i * 0.18), Vector3(0.43, y, -0.18 + i * 0.17), 0.065)
			_bind(root, Vector3(0.04, 0.20, 0.03), Vector3.RIGHT, 0.18)
		"Button":
			for i in range(4):
				var button := Node3D.new()
				root.add_child(button)
				button.position = Vector3(-0.25 + 0.5 * (i % 2), 0.14 + i * 0.02, -0.24 + 0.47 * floori(float(i) / 2.0))
				button.rotation.z = PI / 2.0
				_button(button, 0.21, BUTTONS[i], 1.0)
		"Thread":
			_twig(root, Vector3(-0.34, 0.17, 0.0), Vector3(0.34, 0.17, 0.0), 0.1)
			_bind(root, Vector3(0.0, 0.18, 0.0), Vector3.RIGHT, 0.19, 12)
			_rod(root, Vector3(0.18, 0.11, 0.10), Vector3(0.50, 0.04, 0.50), 0.025, THREAD)
		"Leaf":
			_leaf(root, Vector3(0.0, 0.07, 0.0), 1.17, 0.7, Color("#709c46"))
		"Cap":
			for i in range(2):
				var cap := Node3D.new()
				root.add_child(cap)
				cap.position = Vector3(-0.32 + i * 0.64, 0.13, 0.0)
				cap.rotation.z = PI / 2.0
				_cap(cap, 0.28, 1.0)
		"Seed":
			for i in range(3):
				var seed: MeshInstance3D = _ellipsoid(root, Vector3((i - 1) * 0.33, 0.14, i * 0.03), Vector3(0.25, 0.16, 0.47), Color("#b38b53"))
				seed.rotation.y = float(i) * 0.45
				_rod(root, seed.position + Vector3(0.0, 0.11, -0.15), seed.position + Vector3(0.0, 0.11, 0.15), 0.012, Color("#745135"))
	return root

static func _mesh(parent: Node3D, geometry: Mesh, position: Vector3, color: Color, metal: float = 0.0) -> MeshInstance3D:
	var instance := MeshInstance3D.new()
	instance.mesh = geometry
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.roughness = 0.82 - metal * 0.38
	material.metallic = metal
	instance.material_override = material
	parent.add_child(instance)
	instance.position = position
	return instance

static func _rod(parent: Node3D, a: Vector3, b: Vector3, radius: float, color: Color, taper: float = 1.0) -> MeshInstance3D:
	var shape := CylinderMesh.new()
	shape.bottom_radius = radius
	shape.top_radius = radius * taper
	shape.height = 1.0
	shape.radial_segments = 9
	shape.rings = 1
	var instance: MeshInstance3D = _mesh(parent, shape, Vector3.ZERO, color)
	_place_rod(instance, a, b)
	return instance

static func _place_rod(instance: MeshInstance3D, a: Vector3, b: Vector3) -> void:
	var direction: Vector3 = b - a
	instance.position = (a + b) * 0.5
	instance.quaternion = Quaternion(Vector3.UP, direction.normalized()) if direction.length_squared() > 0.000001 else Quaternion.IDENTITY
	instance.scale = Vector3(1.0, maxf(direction.length(), 0.001), 1.0)

static func _ellipsoid(parent: Node3D, pos: Vector3, extent: Vector3, color: Color) -> MeshInstance3D:
	var sphere := SphereMesh.new()
	sphere.radius = 0.5
	sphere.height = 1.0
	sphere.radial_segments = 12
	sphere.rings = 6
	var instance: MeshInstance3D = _mesh(parent, sphere, pos, color)
	instance.scale = extent
	return instance

static func _twig(parent: Node3D, a: Vector3, b: Vector3, radius: float) -> void:
	_rod(parent, a, b, radius, OAK, 0.78)
	var direction: Vector3 = (b - a).normalized()
	var u: Vector3 = direction.cross(Vector3.UP)
	if u.length_squared() < 0.001:
		u = Vector3.RIGHT
	u = u.normalized()
	var v: Vector3 = direction.cross(u).normalized()
	for j in range(3):
		var angle: float = float(j) * TAU / 3.0 + 0.31
		var offset: Vector3 = (u * cos(angle) + v * sin(angle)) * radius * 0.88
		_rod(parent, a.lerp(b, 0.06) + offset, a.lerp(b, 0.88) + offset * 0.82, radius * 0.11, OAK_LIGHT if j == 0 else OAK_DARK, 0.7)
	# Cut ends with two concentric rings.
	_rod(parent, b - direction * 0.009, b + direction * 0.005, radius * 0.75, OAK_LIGHT)
	_rod(parent, b + direction * 0.005, b + direction * 0.008, radius * 0.28, OAK_DARK)

static func _bind(parent: Node3D, center: Vector3, axis: Vector3, radius: float, turns: int = 4) -> void:
	var unit: Vector3 = axis.normalized()
	var u: Vector3 = unit.cross(Vector3.UP)
	if u.length_squared() < 0.001:
		u = Vector3.RIGHT
	u = u.normalized()
	var v: Vector3 = unit.cross(u)
	for i in range(turns):
		var ring := TorusMesh.new()
		ring.inner_radius = maxf(0.01, radius - 0.021)
		ring.outer_radius = radius
		ring.rings = 8
		ring.ring_segments = 12
		var knot: MeshInstance3D = _mesh(parent, ring, center + unit * (i - (turns - 1) * 0.5) * 0.025, THREAD)
		knot.quaternion = Quaternion(Vector3.UP, unit)

static func _button(parent: Node3D, r: float, color: Color, side: float) -> void:
	var disc := CylinderMesh.new()
	disc.height = 0.115
	disc.top_radius = r
	disc.bottom_radius = r
	disc.radial_segments = 24
	disc.rings = 1
	var wheel: MeshInstance3D = _mesh(parent, disc, Vector3.ZERO, color)
	wheel.rotation.z = PI * 0.5
	# Raised rim and four recessed-looking sewing holes.
	var ring := TorusMesh.new()
	ring.inner_radius = r * 0.80
	ring.outer_radius = r * 0.93
	ring.rings = 12
	ring.ring_segments = 24
	var rim: MeshInstance3D = _mesh(parent, ring, Vector3(0.06 * side, 0.0, 0.0), color.lightened(0.18))
	rim.rotation.z = PI * 0.5
	for sy in [-1.0, 1.0]:
		for sz in [-1.0, 1.0]:
			var pin: Vector3 = Vector3(0.062 * side, r * 0.21 * sy, r * 0.21 * sz)
			_rod(parent, pin, pin + Vector3(0.009 * side, 0, 0), r * 0.085, OAK_DARK)
	for k in [-1.0, 1.0]:
		_rod(parent, Vector3(0.076 * side, -r * 0.21, -k * r * 0.21), Vector3(0.076 * side, r * 0.21, k * r * 0.21), r * 0.035, THREAD)

static func _cap(parent: Node3D, r: float, side: float) -> void:
	var disc := CylinderMesh.new()
	disc.height = 0.14
	disc.top_radius = r
	disc.bottom_radius = r
	disc.radial_segments = 24
	disc.rings = 1
	var wheel: MeshInstance3D = _mesh(parent, disc, Vector3.ZERO, Color("#aa5941"), 0.38)
	wheel.rotation.z = PI * 0.5
	var face := CylinderMesh.new()
	face.height = 0.025
	face.top_radius = r * 0.77
	face.bottom_radius = r * 0.77
	var top: MeshInstance3D = _mesh(parent, face, Vector3(side * 0.082, 0, 0), Color("#ddba83"), 0.42)
	top.rotation.z = PI * 0.5
	for i in range(16):
		var angle: float = float(i) * TAU / 16.0
		var pos: Vector3 = Vector3(0.0, cos(angle) * r * 0.96, sin(angle) * r * 0.96)
		_rod(parent, pos + Vector3(-0.08, 0, 0), pos + Vector3(0.08, 0, 0), 0.016, Color("#713e32"))

static func _leaf(parent: Node3D, center: Vector3, length: float, width: float, color: Color) -> Node3D:
	var pivot := Node3D.new()
	parent.add_child(pivot)
	pivot.position = center
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in range(10):
		var t0: float = i / 10.0
		var t1: float = (i + 1) / 10.0
		var z0: float = (t0 - 0.5) * length
		var z1: float = (t1 - 0.5) * length
		var w0: float = sin(t0 * PI) * width * 0.5
		var w1: float = sin(t1 * PI) * width * 0.5
		for side in [-1.0, 1.0]:
			var a := Vector3(0, 0, z0)
			var b := Vector3(side * w0, w0 * 0.22, z0)
			var c := Vector3(side * w1, w1 * 0.22, z1)
			var d := Vector3(0, 0, z1)
			# Keep both panels consistently wound. Skip degenerate end faces.
			if w0 > 0.0001:
				for p in ([a, b, c] if side > 0.0 else [a, c, b]):
					surface.add_vertex(p)
			if w1 > 0.0001:
				for p in ([a, c, d] if side > 0.0 else [a, d, c]):
					surface.add_vertex(p)
	surface.generate_normals()
	var leaf: MeshInstance3D = _mesh(pivot, surface.commit(), Vector3.ZERO, color)
	var material := leaf.material_override as StandardMaterial3D
	material.cull_mode = BaseMaterial3D.CULL_DISABLED
	var vein: Color = color.lightened(0.25)
	_rod(pivot, Vector3(0, 0.019, -length * 0.51), Vector3(0, 0.019, length * 0.51), 0.014, vein, 0.6)
	for i in range(1, 5):
		var ratio: float = float(i) / 6.0
		for side in [-1.0, 1.0]:
			var w: float = sin((ratio + 0.10) * PI) * width * 0.48
			_rod(pivot, Vector3(0, 0.024, (ratio - 0.5) * length), Vector3(side * w, w * 0.22 + 0.014, (ratio - 0.4) * length), 0.008, vein, 0.45)
	return pivot
