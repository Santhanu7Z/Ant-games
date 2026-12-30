extends RefCounted
## Sprint momentum in cm/s. Only the player can authorise an actual jump.
const WINDOW := 0.18
const MAX_BONUS := 2.5
var beat := 0
var grace := 0.0
var bonus := 0.0
var spring := false
var airborne := false

func clear() -> void:
	beat = 0
	grace = 0.0
	bonus = 0.0
	spring = false
	airborne = false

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
	spring = pad
	if running:
		beat = mini(3, beat + 1) if grace > 0.0 else 1
		bonus = maxf(bonus, 0.7 + 0.9 * (beat - 1))
	airborne = running or pad
	grace = 0.0

func land() -> void:
	if airborne and beat > 0:
		grace = WINDOW
	airborne = false
	spring = false

func energy() -> float:
	return maxf(1.0 if spring else 0.0, bonus / MAX_BONUS)
