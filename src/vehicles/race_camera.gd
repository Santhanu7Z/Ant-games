extends Camera3D
## Chase camera, high enough to see the driver over his motor: swings wide of a slide, drops back with speed, looks into
## the bend. In the countdown it comes round from the front of the grid.
const Course = preload("res://src/vehicles/race_course.gd")
const ASIDE := 2.4          # cm to the right of the cart, to see Pip past his motor
var _pace := 0.0
var _shake := 0.0
var _swing := 0.0
var _focus := Vector3.ZERO     # both measured from the cart
var _offset := Vector3.ZERO
var _clock := 0.0

func _ready() -> void:
	fov = 62.0
	far = 260.0
	near = 0.08
	_grade.call_deferred()

## The race is seen across more of the garden than any walk, and its haze turned
## all of that to milk. Same sky and light; clearer air and deeper colour.
func _grade() -> void:
	if is_inside_tree() and get_world_3d().environment != null:
		environment = graded(get_world_3d().environment)

static func graded(yard: Environment) -> Environment:
	var environment: Environment = yard.duplicate()
	environment.fog_density *= 0.42
	environment.fog_light_color = Color("#c99f86")
	environment.volumetric_fog_density *= 0.45
	environment.tonemap_exposure *= 0.81
	# Sunlit ground throws warm light back up: without it the shaded side of a cart is black.
	environment.ambient_light_color = Color("#d8a982")
	environment.ambient_light_sky_contribution = 0.55
	environment.ambient_light_energy *= 1.55
	# Small, strong corner shadows pin wheels and finds to the ground.
	environment.ssao_enabled = true
	environment.ssao_radius = 0.9
	environment.ssao_intensity = 2.8
	environment.ssao_power = 1.6
	environment.ssao_light_affect = 0.28
	environment.adjustment_contrast = 1.12
	environment.adjustment_saturation = 1.17
	return environment

## Rivals between the lens and the player fade away, so nothing hides him.
func clear_view(carts: Array[Node3D], dt: float) -> void:
	var eye := global_position
	var pip := carts[0].global_position + Vector3.UP * 1.2
	var line := pip - eye
	for i in range(1, carts.size()):
		var middle := carts[i].global_position + carts[i].global_basis.z * 1.1 + Vector3.UP * 1.0
		var tail := middle + carts[i].global_basis.z * 1.2
		var along := clampf((middle - eye).dot(line) / line.length_squared(), 0.0, 1.0)
		var off := (middle - eye - line * along).length()
		# Level with the player is racing; only what stands in front of him goes.
		var front := 1.0 - smoothstep(0.66, 0.90, along)
		var hide := maxf(front * (1.0 - smoothstep(2.6, 4.0, off)), 1.0 - smoothstep(3.4, 5.0, eye.distance_to(tail)))
		# All there or not there: a cart half gone shows its insides.
		var was: float = carts[i].get_meta("faded", 0.0)
		var gone := hide > (0.35 if was > 0.5 else 0.6)
		_fade(carts[i], move_toward(was, 1.0 if gone else 0.0, dt / 0.16))

func _fade(cart: Node3D, amount: float) -> void:
	var was: float = cart.get_meta("faded", 0.0)
	if absf(was - amount) < 0.01 and (amount > 0.0) == (was > 0.0):
		return
	cart.set_meta("faded", amount)
	cart.visible = amount < 0.985
	for part in cart.find_children("*", "GeometryInstance3D", true, false):
		part.transparency = amount

## The pigeon: draw back and down so that Pip, the bird and the road between them
## are all in the picture, then settle behind Pip again.
func witness(t: float, bird: Node3D, pip: Vector3, ahead: Vector3) -> void:
	var hold := smoothstep(0.25, 0.95, t) * (1.0 - smoothstep(4.2, 5.2, t))
	if hold <= 0.0:
		return
	# The bird is 34 cm long and over 50 across: stand well back and low, on
	# the side of the road it turns to show itself to.
	# Onyx may be well behind Pip: stand back from whichever is rearmost.
	var behind := maxf(0.0, -(bird.perch() - pip).dot(ahead))
	# High while there is only a shadow to see, then down to meet the bird.
	var height := lerpf(18.0, 9.0, smoothstep(0.55, 0.95, t))
	var eye: Vector3 = pip - ahead * (36.0 + behind) + Vector3.UP * height + ahead.cross(Vector3.UP) * bird.stage * 13.0
	var seen: Vector3 = bird.focus(t).lerp(pip, 0.25) + Vector3.UP * 8.0
	var lens := 60.0
	# Coming down, hold the bird and Pip's cart together and fill the frame with
	# them: aim between the two and close the lens to what they span.
	var dive := smoothstep(0.4, 0.62, t) * (1.0 - smoothstep(0.95, 1.2, t))
	if dive > 0.0:
		var up: Vector3 = (bird.head() - eye).normalized()
		var down: Vector3 = (pip - eye).normalized()
		var between: Vector3 = eye + (up + down).normalized() * eye.distance_to(pip)
		seen = seen.lerp(between, dive)
		lens = lerpf(lens, clampf(rad_to_deg(up.angle_to(down)) * 1.2 + 17.0, 32.0, 68.0), dive)
	# On the road it closes on the bill and what is in it.
	var peck := smoothstep(1.25, 1.65, t) * (1.0 - smoothstep(2.6, 3.2, t))
	if peck > 0.0:
		seen = seen.lerp(bird.head() - Vector3.UP * 1.5 - ahead * 2.0, peck * 0.72)
		eye = eye.lerp(bird.head(), peck * 0.20)
		eye += ahead.cross(Vector3.UP) * 3.2 * peck      # a step to the right, so the arch behind stands clear of its crown
		lens = lerpf(lens, 46.0, peck)
	var from := global_transform
	var to := Transform3D(Basis.IDENTITY, eye).looking_at(seen, Vector3.UP)
	global_transform = from.interpolate_with(to, hold)
	fov = lerpf(fov, lens, hold)

func chase(dt: float, body, countdown: float, snap: bool) -> void:
	_clock += dt
	var blend := 1.0 if snap else 1.0 - exp(-dt * 7.0)
	_pace = lerpf(_pace, clampf(body.speed / 17.0, 0.0, 1.3), 1.0 if snap else 1.0 - exp(-dt * 3.0))
	_shake = maxf(_shake * exp(-dt * 7.0), clampf(body.jolt * 0.035, 0.0, 0.5))
	_swing = lerpf(_swing, body.heading * 0.55 + body.slip * 0.05, blend)
	var at := Course.flat_point(body.distance, body.lane)
	at.y = body.height
	var ahead := Course.tangent(body.distance)
	var out := Course.normal(body.distance)
	var back := lerpf(4.4, 5.0, _pace) - 0.4 * minf(1.0, body.boost)
	var rush := minf(1.0, body.draft / 0.55)
	var bank_angle := atan(Course.wall_slope(body.distance, body.lane))
	var lift := lerpf(3.8, 3.65, _pace) - rush * 0.28
	# See the landing and keep a little horizon through the arc.
	lift += clampf(body.height - Course.height(body.distance, body.lane), 0, 3) * 0.22
	# Follow the road, not the tail: inside the bunting and the kerbs.
	var trail := Course.flat_point(body.distance - back, clampf(body.lane + ASIDE - _swing * 1.6, -7.6, 7.6))
	trail.y = at.y
	var want := trail.lerp(at - ahead * back + Course.normal(body.distance) * ASIDE, 0.5) + Vector3.UP * lift
	want.y = maxf(want.y, Course.height(body.distance - back, body.lane) + 1.4)
	want -= out * bank_angle * 2.2
	var turn := Course.flat_point(body.distance + 9.0 + 6.0 * _pace, body.lane * 0.6)
	turn.y = Course.height(body.distance + 4.0, 0.0) + 0.55
	var look := at.lerp(turn, 0.24) + Vector3.UP * 1.2 + out * 0.45      # the cart left of the middle, the road open on the right
	if countdown > 0.0:
		# Start in front of the leaders, slip down the outside of the grid and
		# settle behind the cart. Stays over the track, where nothing grows.
		var t := smoothstep(0.0, 1.0, clampf((3.2 - countdown) / 2.8, 0.0, 1.0))
		var along: float = body.distance + lerpf(12.5, -back, t)
		var lane := lerpf(lerpf(-0.8, body.lane, t), 9.0, sin(t * PI))
		var pass_by := Course.flat_point(along, lane)
		pass_by.y = Course.height(along, lane) + lerpf(1.5, 5.0, t)
		want = pass_by.lerp(want, smoothstep(0.75, 1.0, t))
		var grid := Course.flat_point(body.distance + 4.0, 0.0) + Vector3.UP * 1.5
		look = grid.lerp(look, smoothstep(0.35, 1.0, t))
		blend = 1.0
	# Eased as an offset from the cart: eased in the open it trails at speed.
	_offset = _offset.lerp(want - at, blend)
	global_position = at + _offset
	_focus = look - at if snap or countdown > 0.0 else _focus.lerp(look - at, 1.0 - exp(-dt * 10.0))
	look_at(at + _focus, Vector3.UP + out * (-bank_angle * 0.48 + clampf(body.roll * 0.5, -0.12, 0.12)))
	var hum := 0.0 if body.airborne else 0.09 * smoothstep(0.75, 1.15, _pace)
	h_offset = sin(_clock * 53.0) * maxf(_shake, hum) * 0.12
	v_offset = sin(_clock * 71.0) * maxf(_shake, hum) * 0.12
	var lens := 58.0 + 13.0 * _pace + absf(bank_angle) * 6.0 + rush * 3.0 + (4.0 if body.armor > 0 else 0.0) + (7.0 if body.boost > 0.0 else 0.0)
	fov = lerpf(fov, lens, 1.0 - exp(-dt * (9.0 if lens > fov else 3.0)))
