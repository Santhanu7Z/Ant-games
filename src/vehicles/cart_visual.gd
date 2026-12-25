extends Node3D
## The cart you see: a frame, four wheels and a drive, chosen by the design.
## Set the pose with roll/pitch/heave/steer; wheels turn through roll_wheels().
const Kit = preload("res://src/vehicles/part_kit.gd")
const BUTTONS := [Color("#3a6f9c"), Color("#efe0bd"), Color("#d9983a"), Color("#b23a2c")]
const RADIUS := {"Button": 0.34, "Cap": 0.36, "Washer": 0.35}
const HUB_X := 0.775
const AXLE_Z := 0.66

var design: Dictionary = {}
var livery: Variant = null
var _body: Node3D
var _spinners: Array[Node3D] = []
var _steerers: Array[Node3D] = []
var _moving: Node3D
var _drive_kind := ""
var _wind := 0.0

func build(value: Dictionary) -> void:
	design = value
	for child in get_children():
		remove_child(child)
		child.queue_free()
	_spinners.clear()
	_steerers.clear()
	_moving = null
	_body = Node3D.new()
	add_child(_body)
	_body.add_child(Kit.part("chassis_" + str(value.get("chassis", "Twig")).to_lower()))
	_drive_kind = str(value.get("propulsion", "Thread"))
	var drive := Kit.part("drive_" + _drive_kind.to_lower())
	_body.add_child(drive)
	for id in ["spin", "coil"]:
		var found := drive.find_child(id, true, false)
		if found:
			_moving = found
	var wheel_kind := str(value.get("wheels", "Button"))
	var index := 0
	for z in [-AXLE_Z, AXLE_Z]:
		for side in [-1.0, 1.0]:
			var steer := Node3D.new()
			add_child(steer)
			steer.position = Vector3(HUB_X * side, wheel_radius(), z)
			var spinner := Node3D.new()
			steer.add_child(spinner)
			var wheel := Kit.part("wheel_" + wheel_kind.to_lower())
			spinner.add_child(wheel)
			if side < 0.0:
				wheel.rotation.y = PI
			spinner.rotation.x = index * 0.9 + 0.4
			if wheel_kind == "Button":
				Kit.tint(wheel, "button", BUTTONS[index])
			_spinners.append(spinner)
			if z < 0.0:
				_steerers.append(steer)
			index += 1
	if livery != null:
		var flag := Kit.part("pennon")
		flag.position = Vector3(-0.50, 0.55, 0.92)
		Kit.tint(flag, "cloth", livery)
		_body.add_child(flag)

func wheel_radius() -> float:
	return RADIUS.get(str(design.get("wheels", "Button")), 0.34)

## Where a rider's feet go.
func seat() -> Vector3:
	return Vector3(0.0, 0.56, 0.0)

func body() -> Node3D:
	return _body

func roll_wheels(distance: float) -> void:
	for spinner in _spinners:
		spinner.rotate_x(-distance / wheel_radius())

func pose(steer: float, roll: float, pitch: float, heave: float) -> void:
	for pivot in _steerers:
		pivot.rotation.y = steer
	_body.rotation = Vector3(pitch, 0.0, roll)
	_body.position.y = heave

## Turn the drive: speed in metres/second, effort 0..1.
func run_drive(speed: float, effort: float, dt: float) -> void:
	if _moving == null:
		return
	match _drive_kind:
		"Thread":
			_moving.rotate_x(-speed * dt * 1.6)
		"Seed":
			_moving.rotate_z((2.0 + speed * 2.6) * dt)
		"Spring":
			# The coil pumps in time with the wheels, harder under effort.
			_wind += speed * dt * 1.9
			_moving.scale.z = 1.0 - (0.10 + 0.22 * effort) * (0.5 + 0.5 * sin(_wind)) * clampf(speed, 0.0, 1.0)
