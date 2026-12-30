extends RefCounted
## Sprint momentum in cm/s. Only the player can authorise an actual jump.
const WINDOW := 0.18
const MAX_BONUS := 2.5
const PLANT_TIME := 0.17
var plant := 0.0
var return_dir := Vector3.ZERO
var bank := 0.0
var turn_jump := false
var beat := 0
var grace := 0.0
var bonus := 0.0
var spring := false
var airborne := false

func clear() -> void:
	plant = 0.0
	bank = 0.0
	turn_jump = false
	beat = 0
	grace = 0.0
	bonus = 0.0
	spring = false
	airborne = false

# Bend velocity around a corner, preserving its length. Beyond 125 degrees
# plant the outside foot instead. Keep the planted direction through braking.
func steer(dt: float, flat: Vector3, wish: Vector3, grounded_run: bool) -> Vector3:
	bank = move_toward(bank, 0.0, dt * 5.0)
	if not grounded_run:
		plant = 0.0
		return flat
	var aim := wish.normalized()
	if plant > 0.0:
		plant = maxf(0.0, plant - dt) if aim.dot(return_dir) > 0.7 else 0.0
		return flat
	if flat.length_squared() < 4.2 * 4.2:
		return flat
	var along := flat.normalized().dot(aim)
	if along < -0.58:
		plant = PLANT_TIME
		return_dir = aim
		return flat
	if along < 0.995:
		var angle := flat.signed_angle_to(aim, Vector3.UP)
		bank = clampf(angle * 1.4, -1.0, 1.0)
		return flat.rotated(Vector3.UP, clampf(angle, -dt * 8.0, dt * 8.0))
	return flat

func tick(dt: float, running: bool, grounded: bool, normal: Vector3, direction: Vector3) -> void:
	if not running:
		beat = 0
		bonus = 0.0
		grace = 0.0
		return
	if grounded:
		grace = maxf(0.0, grace - dt)
		if grace == 0.0:
			beat = 0
		var downhill := smoothstep(0.06, 0.42, normal.dot(direction))
		bonus = move_toward(bonus, downhill * MAX_BONUS, dt * (6.0 if downhill > 0.0 else 3.5))

func jump(running: bool, pad: bool) -> void:
	turn_jump = plant > 0.0
	plant = 0.0
	spring = pad
	if running:
		beat = mini(3, beat + 1) if grace > 0.0 else 1
		bonus = maxf(bonus, 0.7 + 0.9 * (beat - 1))
	airborne = running or pad or turn_jump
	grace = 0.0

func land() -> void:
	turn_jump = false
	if airborne and beat > 0:
		grace = WINDOW
	airborne = false
	spring = false

func energy() -> float:
	return maxf(1.0 if spring or turn_jump else absf(bank) * 0.65, bonus / MAX_BONUS)
