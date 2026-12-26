extends Camera3D
## The camera at the bench.
const Icons = preload("res://src/ui/find_icons.gd")

var _yaw: float = -1.15
var _pitch: float = 0.24
## 1 shows the whole cart between the two papers; less is closer.
var _zoom: float = 1.0
var _middle: Vector3
var _half: Vector3 = Vector3.ONE
var _fit: Array = []
var _goal: Array = []

func _init() -> void:
	fov = 36.0

func closer(way: int) -> void:
	_zoom = clampf(_zoom + way * 0.06, 0.4, 1.25)

## Start again from the cart as it stands, without gliding there.
func forget() -> void:
	_fit = []

func orbit(by: Vector2) -> void:
	_yaw -= by.x * 1.9
	_pitch = clampf(_pitch + by.y * 1.4, 0.05, 1.25)

## Stand where the whole cart fits between the papers, and see through whatever
## is between the camera and the cart: posts, grass and leaves.
func frame(cart: Node3D, may_refit: bool, delta: float) -> void:
	if _goal.is_empty() or (may_refit and _fit != [cart.design]):
		var fresh := _fit.is_empty()
		_fit = [cart.design]
		var body: Node3D = cart.build_space()
		var box: AABB = body.global_transform * Icons.bounds(body)
		if box.size == Vector3.ZERO:
			box = AABB(cart.global_position - Vector3(1.5, 0, 1.0), Vector3(3, 1.5, 2))
		_goal = [box.get_center(), box.size * 0.5]
		if fresh:
			_middle = _goal[0]
			_half = _goal[1]
	var ease_in := minf(1.0, delta * 6.0)
	_middle = _middle.lerp(_goal[0], ease_in)
	_half = _half.lerp(_goal[1], ease_in)
	var back := Vector3(sin(_yaw) * cos(_pitch), sin(_pitch), cos(_yaw) * cos(_pitch))
	var side := Vector3(cos(_yaw), 0, -sin(_yaw))
	var up := back.cross(side)
	var wide := _half.dot(side.abs())
	var tall := _half.dot(up.abs())
	var deep := _half.dot(back.abs())
	var span := tan(deg_to_rad(fov * 0.5))
	var far := (maxf(wide / (span * 0.86), tall / (span * 0.88)) + deep) * _zoom
	position = _middle + back * far
	# Cutting away the foreground must not cut the ground at the foot of the picture.
	var half_view := deg_to_rad(fov * 0.5)
	var ground := (position.y - cart.global_position.y) / sin(maxf(0.1, _pitch + half_view)) * cos(half_view)
	near = maxf(0.05, minf(far - deep - 0.12, ground - 0.1))
	look_at(_middle)
