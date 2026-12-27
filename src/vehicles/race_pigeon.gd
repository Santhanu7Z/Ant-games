extends Node3D
## STAND-IN pigeon built from primitives, for timing and staging only. It has
## not been sculpted or judged. Times are seconds since the ambush.
const SWOOP := 0.8          # arrives over Pip
const GRAB := 1.8           # takes the rival
const GONE := 4.0

var victim := -1
var _wings: Array[Node3D] = []
var _from := Vector3.ZERO

func _ready() -> void:
	var grey := StandardMaterial3D.new()
	grey.albedo_color = Color("#6f7685")
	grey.roughness = 0.8
	# A pigeon is about 30 cm long (1 unit = 1 cm).
	_ball(self, Vector3.ZERO, Vector3(11, 10, 20), grey)
	_ball(self, Vector3(0, 6, -10), Vector3(6, 6, 7), grey)
	var horn := grey.duplicate()
	horn.albedo_color = Color("#d9a441")
	_ball(self, Vector3(0, 5.5, -14), Vector3(1.6, 1.4, 3.5), horn)
	for side in [-1.0, 1.0]:
		var hinge := Node3D.new()
		add_child(hinge)
		hinge.position = Vector3(side * 4.0, 2, 0)
		_ball(hinge, Vector3(side * 11.0, 0, 1), Vector3(24, 1.5, 12), grey)
		_wings.append(hinge)
	visible = false

func _ball(parent: Node3D, at: Vector3, size: Vector3, material: Material) -> void:
	var shape := SphereMesh.new()
	shape.radius = 0.5
	shape.height = 1.0
	shape.material = material
	var piece := MeshInstance3D.new()
	piece.mesh = shape
	parent.add_child(piece)
	piece.position = at
	piece.scale = size   # scale-ok: unit sphere stretched to its true size

func fly(t: float, drivers: Array[Node3D]) -> void:
	visible = t < GONE
	if victim < 0 or victim >= drivers.size() or drivers.is_empty():
		return
	var pip := drivers[0].global_position
	var prey := drivers[victim]
	var to: Vector3
	if t < SWOOP:
		to = (pip + Vector3(-60, 45, 20)).lerp(pip + Vector3(0, 14, 0), t / SWOOP)
	elif t < GRAB:
		to = (pip + Vector3(0, 14, 0)).lerp(prey.global_position + Vector3(0, 8, 0), (t - SWOOP) / (GRAB - SWOOP))
		_from = to
	else:
		to = _from.lerp(_from + Vector3(70, 60, -40), (t - GRAB) / (GONE - GRAB))
		prey.visible = false
	var way := to - global_position
	global_position = to
	if Vector2(way.x, way.z).length() > 0.01:
		rotation.y = atan2(-way.x, -way.z)
	for i in range(_wings.size()):
		_wings[i].rotation.z = sin(t * 17.0) * 0.6 * (-1.0 if i == 0 else 1.0)
