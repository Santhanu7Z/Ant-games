extends Node3D
## Suncomb's guard hovers above the landing ledge. Dimensions in centimetres.
var height := 1.48
var head := Node3D.new()
var wings: Array[Node3D] = []
var clock := 0.0
var speaking := false
var nod := 0.0

func _piece(parent: Node3D, at: Vector3, size: Vector3, dye: Color) -> MeshInstance3D:
	var part := MeshInstance3D.new()
	var shape := SphereMesh.new()
	shape.radius = 0.5
	shape.height = 1.0
	shape.radial_segments = 16
	shape.rings = 8
	var mat := StandardMaterial3D.new()
	mat.albedo_color = dye
	mat.roughness = 0.82
	shape.material = mat
	part.mesh = shape
	parent.add_child(part)
	part.position = at
	part.scale = size # scale-ok: unit ellipsoid, centimetre dimensions
	return part

func _ready() -> void:
	var gold := Color("#df9424")
	var dark := Color("#392122")
	add_child(head)
	head.position = Vector3(0, 1.14, -0.24)
	_piece(head, Vector3.ZERO, Vector3(0.62,0.57,0.52), gold)
	_piece(head, Vector3(0,0.21,0), Vector3(0.69,0.23,0.61), Color("#586134"))
	_piece(self, Vector3(0,0.88,0.03), Vector3(0.64,0.58,0.62), dark)
	for i in 5:
		var w := 0.59 - 0.022 * i * i
		_piece(self, Vector3(0,0.81-0.065*i,0.3+0.13*i), Vector3(w,w,0.37), gold if i%2 == 0 else dark)
	for side in [-1.0, 1.0]:
		_piece(head, Vector3(side*0.19,0,-0.2), Vector3(0.19,0.28,0.14), dark)
		_piece(head, Vector3(side*0.18,0.055,-0.27), Vector3.ONE*0.045, Color.WHITE)
		_piece(head, Vector3(side*0.17,0.35,-0.1), Vector3(0.04,0.31,0.04), dark).rotation.z = -side*0.46
		for i in 3:
			_piece(self, Vector3(side*0.24,0.59,0.21*i-0.09), Vector3(0.075,0.4,0.08), dark).rotation.z = side*0.56
		var root := Node3D.new()
		add_child(root)
		root.position = Vector3(side*0.18,1.06,0.08)
		wings.append(root)
		_piece(root, Vector3(side*0.41,0,0.17), Vector3(0.98,0.045,0.37), Color("#e9dfbb")).rotation.y = -side*0.4

func _process(delta: float) -> void:
	clock += delta
	wings[0].rotation.z = -0.4 + sin(clock*43)*0.32
	wings[1].rotation.z = -wings[0].rotation.z
	head.rotation.x = nod + (0.12*sin(clock*14) if speaking else 0.0)

func look_at_point(at: Variant) -> void:
	nod = clampf((global_position.y + 1.14 - at.y)*0.4, -0.25, 0.25) if at is Vector3 else 0.0

func play_action(action: StringName) -> void:
	speaking = action == &"talk"

func set_locomotion(_speed: float, _grounded: bool) -> void:
	speaking = false

func set_expression(mood: StringName) -> void:
	head.rotation.z = 0.14 if mood == &"happy" else 0.0
