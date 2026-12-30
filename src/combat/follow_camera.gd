extends Node3D
## Third-person camera rig: eased follow, collision that eases back out,
## speed-dependent framing and a small decaying shake. Child of the player.

const HEIGHT := 1.17
const NEAR := 4.2
const FIGHT := 5.3
## Lock-on framing: the foe sits this far off centre, so Pip does not hide it.
const LOCK_SHOULDER := 0.24
const LOCK_SLACK := 0.14       # no correction this close to the framed angle
const LOCK_EASE := 4.0
const LOCK_SPEED := 2.6        # most radians a second the lock may turn
const LOCK_TOO_NEAR := 1.2     # inside this the bearing swings wildly: hold still
const LOOK_REST := 1.0         # seconds the lock waits after the player looks
const RECENTER_EASE := 9.0
const REST_PITCH := -0.16
const DIP := 0.16              # cm the view sinks on the hardest landing

var yaw: float = 0.0
var pitch: float = -0.16
var arm: SpringArm3D
var camera: Camera3D
var run_energy := 0.0
var run_bank := 0.0
var fighting: bool = false
var sneaking: bool = false
var _anchor := Vector3.INF
var _length := NEAR
var _trauma := 0.0
var _clock := 0.0
var _punch := 0.0
var _looked := 0.0
var _recenter_to := INF
var _dip := 0.0

func setup(body: CollisionObject3D) -> void:
	name = "LookYaw"
	position.y = HEIGHT
	arm = SpringArm3D.new()
	arm.name = "LookPitch"
	arm.spring_length = NEAR
	arm.margin = 0.12
	arm.collision_mask = 1
	arm.rotation.x = pitch
	arm.add_excluded_object(body.get_rid())
	var probe := SphereShape3D.new()
	probe.radius = 0.16
	arm.shape = probe
	add_child(arm)
	camera = Camera3D.new()
	camera.name = "FollowCamera"
	camera.fov = 62.0
	camera.near = 0.045
	camera.far = 2500.0  # the real house stands about 1500 away; 4.3's reversed depth copes
	arm.add_child(camera)

func turn(by: Vector2) -> void:
	looked(by)
	yaw = wrapf(yaw - by.x, -PI, PI)
	pitch = clampf(pitch - by.y, -0.95, 0.28)
	aim()

func aim() -> void:
	rotation.y = yaw
	arm.rotation.x = pitch

## The player moved the view: their own look always wins over the lock.
func looked(by: Vector2) -> void:
	if by.length_squared() > 0.000001:
		_looked = LOOK_REST
		cancel_recenter()

## Swing round to the given yaw and level off; the player's look cancels it.
func recenter(goal: float) -> void:
	_recenter_to = goal

func recentering() -> bool:
	return is_finite(_recenter_to)

func cancel_recenter() -> void:
	_recenter_to = INF

## The next (yaw, pitch) on the way round.
func recenter_step(current: float, tilt: float, delta: float) -> Vector2:
	var weight := 1.0 - exp(-delta * RECENTER_EASE)
	var next := lerp_angle(current, _recenter_to, weight)
	var level := lerpf(tilt, REST_PITCH, weight)
	if absf(angle_difference(next, _recenter_to)) < 0.015 and absf(level - REST_PITCH) < 0.015:
		next = _recenter_to
		level = REST_PITCH
		cancel_recenter()
	return Vector2(wrapf(next, -PI, PI), level)

## A short sink of the view after a long drop. No shake, no hit-stop.
func land(amount: float) -> void:
	_dip = maxf(_dip, clampf(amount, 0.0, 1.0))

## The yaw that keeps a locked foe framed, eased from the current one.
func lock_yaw(current: float, from: Vector3, to: Vector3, delta: float) -> float:
	_looked = maxf(0.0, _looked - delta)
	var gap := Vector2(to.x - from.x, to.z - from.z)
	if _looked > 0.0 or gap.length() < LOCK_TOO_NEAR:
		return current
	var bearing := atan2(-gap.x, -gap.y)
	# Frame it over whichever shoulder the camera is already on.
	var side := 1.0 if wrapf(current - bearing, -PI, PI) >= 0.0 else -1.0
	var error := wrapf(bearing + side * LOCK_SHOULDER - current, -PI, PI)
	if absf(error) <= LOCK_SLACK:
		return current
	error -= signf(error) * LOCK_SLACK
	var step := clampf(error * (1.0 - exp(-delta * LOCK_EASE)), -LOCK_SPEED * delta, LOCK_SPEED * delta)
	return wrapf(current + step, -PI, PI)

func shake(amount: float) -> void:
	_trauma = clampf(_trauma + amount, 0.0, 0.8)

## A micro push-in on a heavy blow.
func punch(amount: float) -> void:
	_punch = clampf(maxf(_punch, amount), 0.0, 1.0)

func follow(delta: float, speed: float, sprinting: bool) -> void:
	aim()
	var body := get_parent() as Node3D
	var goal := body.global_position + Vector3.UP * (HEIGHT - (0.22 if sneaking else 0.0))
	if not _anchor.is_finite() or _anchor.distance_to(goal) > 3.0:
		_anchor = goal  # teleports cut instead of sweeping across the yard
	var flat := 1.0 - exp(-delta * 16.0)
	var tall := 1.0 - exp(-delta * 9.0)
	_anchor = Vector3(lerpf(_anchor.x, goal.x, flat), lerpf(_anchor.y, goal.y, tall), lerpf(_anchor.z, goal.z, flat))
	global_position = _anchor
	# The arm snaps in when something blocks it, and eases back out.
	var want := (FIGHT if fighting else NEAR) + clampf(speed - 3.6, 0.0, 2.0) * 0.18 - (0.5 if sneaking else 0.0)
	var hit := arm.get_hit_length()
	if hit < arm.spring_length - 0.05:
		_length = minf(_length, hit + 0.35)
	_length = lerpf(_length, want, 1.0 - exp(-delta * 3.2))
	arm.spring_length = _length
	camera.fov = lerpf(camera.fov, 67.0 + 3.0 * run_energy if sprinting else (58.0 if sneaking else 62.0), 1.0 - exp(-delta * 4.0))
	_clock += delta
	_trauma = maxf(0.0, _trauma - delta * 1.9)
	var force := _trauma * _trauma
	camera.h_offset = force * 0.22 * sin(_clock * 71.0)
	_dip = maxf(0.0, _dip - delta * 3.5)
	camera.v_offset = force * 0.18 * sin(_clock * 83.0 + 1.3) - DIP * sin(PI * _dip)
	_punch = maxf(0.0, _punch - delta * 7.0)
	camera.position.z = -0.14 * _punch * _punch
	camera.rotation.z = run_bank + force * 0.05 * sin(_clock * 57.0 + 0.7)
