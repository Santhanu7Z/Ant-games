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
	var back := lerpf(6.0, 7.2, _pace) - 0.4 * minf(1.0, body.boost)
	var want := at - ahead * back + out * (0.35 - _swing * 1.6) + Vector3.UP * lerpf(3.1, 3.4, _pace)
	want.y = maxf(want.y, Course.height(body.distance - back, body.lane) + 1.4)
	var turn := Course.flat_point(body.distance + 7.0 + 3.0 * _pace, body.lane * 0.6)
	turn.y = Course.height(body.distance + 4.0, 0.0) + 0.55
	var look := at.lerp(turn, 0.55) + Vector3.UP * 0.9
	if countdown > 0.0:
		# Start in front of the leaders, slip down the outside of the grid and
		# settle behind the cart. Stays over the track, where nothing grows.
		var t := smoothstep(0.0, 1.0, clampf((3.2 - countdown) / 2.8, 0.0, 1.0))
		var along: float = body.distance + lerpf(12.5, -back, t)
		var lane := lerpf(lerpf(-0.8, body.lane, t), 3.7, sin(t * PI))
		var pass_by := Course.flat_point(along, lane)
		pass_by.y = Course.height(along, lane) + lerpf(1.5, 3.1, t)
		want = pass_by.lerp(want, smoothstep(0.75, 1.0, t))
		var grid := Course.flat_point(body.distance + 4.0, 0.0) + Vector3.UP * 1.5
		look = grid.lerp(look, smoothstep(0.35, 1.0, t))
		blend = 1.0
	global_position = global_position.lerp(want, blend)
	_focus = look if snap or countdown > 0.0 else _focus.lerp(look, 1.0 - exp(-dt * 10.0))
	look_at(_focus, Vector3.UP + out * clampf(body.roll * 0.5, -0.12, 0.12))
	h_offset = sin(_clock * 53.0) * _shake * 0.12
	v_offset = sin(_clock * 71.0) * _shake * 0.12
	fov = lerpf(fov, 60.0 + 11.0 * _pace + (7.0 if body.boost > 0.0 else 0.0), 1.0 - exp(-dt * 4.0))
