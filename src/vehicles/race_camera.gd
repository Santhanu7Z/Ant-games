extends Camera3D
## Low chase camera: swings wide of a slide, drops back with speed, looks into
## the bend. In the countdown it comes round from the front of the grid.
const Course = preload("res://src/vehicles/race_course.gd")
var _pace := 0.0
var _shake := 0.0
var _swing := 0.0
var _focus := Vector3.ZERO
var _clock := 0.0

func _ready() -> void:
	fov = 62.0
	far = 260.0
	near = 0.08

func chase(dt: float, body, countdown: float, snap: bool) -> void:
	_clock += dt
	var blend := 1.0 if snap else 1.0 - exp(-dt * 7.0)
	_pace = lerpf(_pace, clampf(body.speed / 9.0, 0.0, 1.3), 1.0 if snap else 1.0 - exp(-dt * 3.0))
	_shake = maxf(_shake * exp(-dt * 7.0), clampf(body.jolt * 0.035, 0.0, 0.5))
	_swing = lerpf(_swing, body.heading * 0.55 + body.slip * 0.05, blend)
	var at := Course.flat_point(body.distance, body.lane)
	at.y = body.height
	var ahead := Course.tangent(body.distance)
	var out := Course.normal(body.distance)
	var back := lerpf(3.7, 4.5, _pace) - 0.4 * minf(1.0, body.boost)
	var want := at - ahead * back + out * (0.35 - _swing * 1.6) + Vector3.UP * lerpf(1.75, 1.95, _pace)
	want.y = maxf(want.y, Course.height(body.distance - back, body.lane) + 0.9)
	var turn := Course.flat_point(body.distance + 4.5 + 3.0 * _pace, body.lane * 0.6)
	turn.y = Course.height(body.distance + 4.0, 0.0) + 0.55
	var look := at.lerp(turn, 0.55) + Vector3.UP * 0.35
	if countdown > 0.0:
		# Sweep from beside the grid to behind the cart.
		var t := smoothstep(0.0, 1.0, clampf((3.0 - countdown) / 2.5, 0.0, 1.0))
		var from := at + ahead * 5.6 + out * 2.7 + Vector3.UP * 0.75
		want = from.lerp(want, t) + out * sin(t * PI) * 2.0
		look = (at + ahead * 1.2 + Vector3.UP * 0.6).lerp(look, t)
		blend = 1.0
	global_position = global_position.lerp(want, blend)
	_focus = look if snap or countdown > 0.0 else _focus.lerp(look, 1.0 - exp(-dt * 10.0))
	look_at(_focus, Vector3.UP + out * clampf(body.roll * 0.5, -0.12, 0.12))
	h_offset = sin(_clock * 53.0) * _shake * 0.12
	v_offset = sin(_clock * 71.0) * _shake * 0.12
	fov = lerpf(fov, 60.0 + 11.0 * _pace + (7.0 if body.boost > 0.0 else 0.0), 1.0 - exp(-dt * 4.0))
