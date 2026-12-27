extends Node3D
const Kit = preload("res://src/vehicles/part_kit.gd")
## The first race's pigeon: assets/models/vehicles/pigeon.glb, built by
## tools/assets/vehicles/pigeon.py. Times are seconds since the ambush.
const SWOOP := 0.8          # arrives over Pip
const GRAB := 1.8           # takes the rival
const GONE := 4.0

var victim := -1
var _wings: Array[Node3D] = []
var _from := Vector3.ZERO

func _ready() -> void:
	var model := Kit.part("pigeon")
	add_child(model)
	for id in ["wing_l", "wing_r"]:
		_wings.append(model.find_child(id, true, false))
	visible = false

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
