extends RefCounted
## Fixed-step two-player event. Distances in course units, lanes in [-1, 1].
const WINGS := ["Leaf", "Paper", "Plastic wrap"]
const TAILS := ["Feather", "Folded paper"]
const BANDS := ["Flexible", "Tight"]
const GATES := [-0.55, 0.42, 0.7, -0.3, -0.77, 0.56, 0.1, -0.65, 0.65, 0.0]
const FINISH := 110.0
var sport: int
var wing: int
var tail: int
var band: int
var guarding := false
var time := -2.5
var lane := -0.22
var drift := 0.0
var speed := 0.0
var distance := 0.0
var opponent := 0.0
var rival_lane := 0.22
var height := 100.0
var gates := 0
var hits := 0
var result := 0
var cycle := 0.0
var blocked := false
var countered := false
var score := 0
var against := 0
var pressed := false

func _init(kind: int, material := 0, trim := 0, tension := 0) -> void:
	sport = kind
	wing = material
	tail = trim
	band = tension

func cue() -> String:
	if cycle < 0.62:
		return "Watch the gloves"
	if cycle < 1.0:
		return "Guard!"
	if cycle < 1.47 and blocked and not countered:
		return "Counter!"
	return "Reset"

func step(dt: float, factor: float, steer: float, power: bool, guard: bool) -> void:
	if result != 0:
		return
	time += dt
	if time < 0:
		return
	if sport == 3:
		guarding = guard
		_box(dt * factor, guard, power and not pressed)
		pressed = power
		return
	var flying := sport == 2
	var wind := sin(time * 1.7) * (0.46 if flying else 0.26)
	var handling: float = [1.7, 1.95, 1.5][wing] if flying else 1.5
	if flying and band == 1:
		handling += 0.26
	drift = move_toward(drift, steer * handling + wind, dt * (6.5 if tail == 0 else 4.7))
	lane = clampf(lane + drift * dt, -1, 1)
	var target := 5.9 if power else 2.1
	if flying:
		target = 6.8 if power else 4.7
		height -= dt * ((8.0 if power else 3.3) + [0.0, 0.22, -0.32][wing])
		target += (0.2 if tail == 1 else 0.0) + (0.15 if wing == 1 else 0.0)
		if height <= 0.0:
			result = -1
			return
	if absf(lane) > 0.94:
		target *= 0.55
	speed = move_toward(speed, target, dt * (2.3 if speed < target else 1.45))
	distance += speed * dt
	if gates < GATES.size() and distance >= (gates + 1) * 10:
		if absf(lane - GATES[gates]) <= 0.32:
			hits += 1
			speed += 1.4 if flying else 1.95
			if flying:
				height += 6.0 if band == 0 else 5.0
		else:
			speed *= 0.59
		gates += 1
	var next := mini(9, floori(opponent / 10))
	rival_lane = move_toward(rival_lane, GATES[next] + 0.09 * sin(time), dt * factor)
	# Hard rivals hold a straighter line in crosswinds and recover earlier.
	var error := absf(rival_lane - GATES[next])
	opponent += dt * (5.38 - error * 0.47) * factor
	if maxf(distance, opponent) >= FINISH:
		result = 1 if distance > opponent else -1

func _box(dt: float, guard: bool, punch: bool) -> void:
	var before := cycle
	cycle += dt
	if before < 1 and cycle >= 1:
		blocked = guard
		if not blocked:
			against += 1
	if punch and not guard and cue() == "Counter!":
		countered = true
		score += 1
	if cycle >= 1.8:
		cycle -= 1.8
		countered = false
		blocked = false
	if maxi(score, against) >= 5 or time >= 45:
		result = 1 if score > against else -1
