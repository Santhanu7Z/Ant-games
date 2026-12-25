extends RefCounted
## Drives a CartBody with the same three controls the player has. The numbers
## are the driver's nature; the cart supplies the rest.
const Course = preload("res://src/vehicles/race_course.gd")
const STYLES := {
	# Holds the middle, brakes early, shuts the door on anyone behind.
	"onyx": {"pace": 0.955, "nerve": 0.86, "line": 0.35, "nectar": 0.25, "avoid": 0.15, "block": 1.0, "lunge": 0.0, "flick": 0.0, "last": 1.0},
	# Late on the brakes, slides wide, leans on whoever is alongside.
	"ember": {"pace": 0.965, "nerve": 1.22, "line": 0.75, "nectar": 0.55, "avoid": 0.1, "block": 0.0, "lunge": 0.8, "flick": 0.0, "last": 1.0},
	# Darts from drop to drop and never keeps a line.
	"mint": {"pace": 0.945, "nerve": 1.0, "line": 0.5, "nectar": 1.0, "avoid": 0.9, "block": 0.0, "lunge": 0.0, "flick": 0.5, "last": 0.985},
	# Clean inside line, no contact, saves the cart for the final lap.
	"vale": {"pace": 0.94, "nerve": 0.95, "line": 1.0, "nectar": 0.35, "avoid": 1.0, "block": 0.0, "lunge": 0.0, "flick": 0.0, "last": 1.03},
	# Reference driver for balance tests: competent, no quirks.
	"steady": {"pace": 1.0, "nerve": 1.0, "line": 0.85, "nectar": 0.8, "avoid": 0.7, "block": 0.0, "lunge": 0.0, "flick": 0.0, "last": 1.0},
}
var style: Dictionary
var steering := 0.0
var brake := 0.0
var throttle := 1.0
var _phase := 0.0

func _init(role: String) -> void:
	style = STYLES[role]
	_phase = role.length() * 1.7

## others: every body in the race; me and player are indices into it.
func think(bodies: Array, me: int, clock: float, laps: int, gates_open: Array, assist: float) -> void:
	var body = bodies[me]
	var tight := Course.bend(body.distance + body.speed * 0.5)
	var target: float = lerpf(0.0, lerpf(-1.1, -2.0, tight), style.line)
	# Nectar and gum ahead.
	var into := fposmod(body.distance, Course.LENGTH)
	for gate in range(1, Course.GATES + 1):
		var gap := Course.gate_distance(gate) - into
		if gap < 0.3 or gap > 8.0:
			continue
		var there := Course.gate_lane(gate)
		if Course.gate_is_gum(gate):
			if absf(target - there) < 1.1:
				target = there + (1.25 if target > there else -1.25)
		elif gates_open[gate]:
			target = lerpf(target, there, style.nectar)
		break
	target += style.flick * sin(clock * 2.3 + _phase)
	# Traffic.
	for i in range(bodies.size()):
		if i == me:
			continue
		var other = bodies[i]
		var ahead: float = other.distance - body.distance
		if ahead > 0.0 and ahead < 4.0 and absf(other.lane - body.lane) < 1.5:
			var room := 1.0 if other.lane < 0.0 else -1.0
			target = lerpf(target, other.lane + room * 1.6, style.avoid)
			if style.lunge > 0.0:
				target = lerpf(target, other.lane + room * 0.9, style.lunge)
		elif ahead <= 0.0 and ahead > -4.5 and style.block > 0.0:
			target = lerpf(target, clampf(other.lane, -1.8, 1.8), 0.7 * style.block)
		if absf(ahead) < 1.6 and style.lunge > 0.0 and absf(other.lane - body.lane) < 2.0:
			target = lerpf(target, other.lane, 0.35 * style.lunge)
	target = clampf(target, -2.35, 2.2)
	steering = clampf((target - body.lane) * 1.15 - body.heading * 2.4 - body.slip * 0.35, -1.0, 1.0)
	# Corner speed: what the tyres can hold on the road just ahead.
	var look: float = body.distance + 1.0 + body.speed * 0.45
	var curve := Course.curvature(look) / (1.0 + Course.curvature(look) * body.lane)
	var hold: float = body.traction * pow(body.mass, -0.12) * 9.8 * 0.93 * Course.GRIP[Course.surface(look, body.lane)]
	var safe: float = sqrt(hold * style.nerve / curve)
	var last_lap: bool = body.distance > (laps - 1) * Course.LENGTH
	var wanted: float = minf(safe, body.top * style.pace * assist * (style.last if last_lap else 1.0) * (1.2 if body.boost > 0.0 else 1.0))
	throttle = 1.0 if body.speed < wanted else 0.0
	brake = 1.0 if body.speed > wanted + 0.7 else 0.0
