extends RefCounted
## Drives a CartBody with the same three controls the player has. The numbers
## are the driver's nature; the cart supplies the rest. pace: the speed each is
## content with on the open stretches, before CartBody.PACE.
const Course = preload("res://src/vehicles/race_course.gd")
const Balance = preload("res://src/vehicles/assembly_stats.gd")
const STYLES := {
	# Holds the middle, brakes early, shuts the door on anyone behind.
	"onyx": {"pace": 9.7, "nerve": 0.86, "line": 0.35, "nectar": 0.25, "avoid": 0.15, "block": 1.0, "lunge": 0.0, "flick": 0.0, "last": 1.0},
	# Late on the brakes, slides wide, leans on whoever is alongside.
	"ember": {"pace": 10.0, "nerve": 1.22, "line": 0.75, "nectar": 0.55, "avoid": 0.1, "block": 0.0, "lunge": 0.8, "flick": 0.0, "last": 1.0},
	# Darts from drop to drop and never keeps a line.
	"mint": {"pace": 9.45, "nerve": 1.0, "line": 0.5, "nectar": 1.0, "avoid": 0.9, "block": 0.0, "lunge": 0.0, "flick": 0.5, "last": 0.985},
	# Clean inside line, no contact, saves the cart for the final lap.
	"vale": {"pace": 9.3, "nerve": 0.95, "line": 1.0, "nectar": 0.35, "avoid": 1.0, "block": 0.0, "lunge": 0.0, "flick": 0.0, "last": 1.03},
	# Reference driver for balance tests: competent, no quirks.
	"steady": {"pace": 20.00, "nerve": 1.0, "line": 0.85, "nectar": 0.8, "avoid": 0.7, "block": 0.0, "lunge": 0.0, "flick": 0.0, "last": 1.0},
}
var _role: String
var style: Dictionary
var steering := 0.0
var brake := 0.0
var throttle := 1.0
var _phase := 0.0
var _decide_at := 0.0

func _init(role: String) -> void:
	_role = role
	style = STYLES[role]
	_phase = role.length() * 1.7

## Steer round the bend and ease over to a lane.
static func hold(body, target: float) -> float:
	return clampf(body.steer_for_bend() + (target - body.lane) * 0.25 - body.heading * 3.0 - body.slip * 0.25, -1.0, 1.0)

## others: every body in the race; me and player are indices into it.
func think(bodies: Array, me: int, clock: float, laps: int, gates_open: Array, assist: float, traps = null) -> void:
	var body = bodies[me]
	# The inside of the bend coming up: left of the road for a left turn.
	var coming := clampf(Course.curvature(body.distance + 4.0 + body.speed * 0.8) * 40.0, -1.0, 1.0)
	var target: float = -coming * 5.5 * style.line
	# Nectar and gum ahead.
	var into := fposmod(body.distance, Course.LENGTH)
	for gate in range(1, Course.GATES + 1):
		var gap := Course.gate_distance(gate) - into
		if gap < 0.3 or gap > 25.0:
			continue
		var there := Course.gate_lane(gate)
		if Course.gate_is_gum(gate):
			if absf(target - there) < 2.2:
				target = there + (2.4 if target > there else -2.4)
		elif gates_open[gate]:
			target = lerpf(target, there, style.nectar)
		break
	target += style.flick * sin(clock * 2.3 + _phase)
	# Traffic.
	for i in range(bodies.size()):
		if i == me:
			continue
		var other = bodies[i]
		if other.finished_at >= 0.0:
			continue
		var ahead := Course.separation(body.distance, other.distance)
		if ahead > 0.0 and ahead < 14.0 and absf(other.lane - body.lane) < 3.5:
			var room := 1.0 if (other.lane < body.lane and other.lane < 4.5) or other.lane < -4.5 else -1.0
			target = lerpf(target, other.lane + room * 3.8, style.avoid)
			if style.lunge > 0.0:
				target = lerpf(target, other.lane + room * 2.6, style.lunge)
		elif ahead <= 0.0 and ahead > -14.0 and style.block > 0.0:
			# Shuts the door for a few seconds, then has to look at the road
			# again and leaves a gap: there is always a way past.
			if sin(clock * 0.8 + _phase) > 0.35:
				target = lerpf(target, clampf(other.lane, -6.0, 6.0), 0.7 * style.block)
			else:
				target = lerpf(target, 5.5 if other.lane < 0.6 else -5.0, 0.8 * style.block)
		if absf(ahead) < 3.0 and style.lunge > 0.0 and absf(other.lane - body.lane) < 3.0:
			target = lerpf(target, other.lane, 0.35 * style.lunge)
	if traps != null:
		var parcel: Vector2 = traps.caches[body.site]
		var ahead := Course.separation(body.distance, parcel.x)
		if body.item == 0 and ahead > 0 and ahead < 29 and absf(coming) < 0.88 and clock >= body.refills.get(body.site, 0.0):
			target = lerpf(target, parcel.y, 0.88)
		for h in traps.down:
			if h.owner == me or h.age < 0.24:
				continue
			var gap := Course.separation(body.distance, h.distance)
			if gap > (-19 if h.kind == traps.STONE else 0) and gap < (32 if h.kind == traps.SAP else 16) and absf(h.lane - body.lane) < 2.7:
				target = h.lane + (-3.8 if h.lane > 0 else 3.8)
				break
	target = route(body, bodies, into, target)
	target = clampf(target, -7.4, 7.4)
	# Ease into lane changes and unwind the steering before crossing the target.
	steering = hold(body, target)
	if _role == "steady" or Course.curl(into) != 0 or Course.fork(into) > 0 or Course.kicker(into).z > 0 or (into >= Course.CUT.x - 26 and into <= Course.CUT.y):
		# A sudden lane change on the run-up can saturate grip. Limit yaw
		# demand and damp the heading before the wheels leave the road.
		var yaw := clampf((target - body.lane) * 0.14 - body.heading * 2.5, -0.55, 0.55)
		steering = clampf(body.steer_for_bend() + yaw, -1, 1)
	# Corner speed: what the wheels can hold, and what its width can bear.
	var look: float = body.distance + 1.0 + body.speed * 0.45
	var bending := Course.curvature(look)
	var curve: float = maxf(0.0001, absf(bending / (1.0 + bending * body.lane)))
	# Let Easy drivers recover toward Medium while trailing. At Pip's
	# shoulder the full selected handicap applies again, including in turns.
	var recovery := smoothstep(0.0, 14.0, bodies[0].distance - body.distance)
	var base: Dictionary = STYLES[_role]
	var nerve := lerpf(style.nerve, maxf(style.nerve, base.nerve * 0.84), recovery)
	var pace := lerpf(style.pace, maxf(style.pace, base.pace * 0.84), recovery)
	var grip: float = minf(body.traction * body.surface_grip(Course.surface(look, body.lane)) * 0.93 * nerve, body.tip_limit() * minf(1.0, 0.92 * nerve)) * 9.8 * body.CORNER
	var safe: float = sqrt(grip / curve)
	if body.tilt > 0.25:
		safe = minf(safe, body.speed - 0.8)
	var last_lap: bool = body.distance > (laps - 1) * Course.LENGTH
	var wanted: float = minf(safe, pace * body.PACE * assist * (style.last if last_lap else 1.0) * (1.12 if body.boost > 0.0 else 1.0))
	throttle = clampf((wanted - body.speed) * 2.0 + 0.6, 0.0, 1.0)
	brake = 1.0 if body.speed > safe + 0.7 else 0.0
	if _role == "ember" and body.can_roll() and body.rise < 3.8:
		brake = 1.0
	# Sail up while it helps, down when the wind is wrong or the bend is tight.
	if not body.stats.sails.is_empty():
		body.sail_up = Balance.sail_force(body.stats.sails[0], body.speed / body.PACE, body.wind, true).x > 0.1 and body.tilt < 0.4 and body.speed < wanted + 0.7

func route(body, bodies: Array, d: float, target: float) -> float:
	var k := Course.kicker(d)
	if k.z > 0:
		var bold: bool = _role in ["ember", "steady"] or (_role == "mint" and k.z == Course.RESIN and body.speed > 15.0) or (_role == "vale" and k.z == Course.WATER)
		if body.airborne or (bold and (body.speed >= 13.0 or _role == "steady")):
			return k.y + (1.3 if _role == "ember" else -1.2 if _role != "steady" else 0.0)
		return -k.y
	if d >= Course.CUT.x - 26 and d <= Course.CUT.y and _role in ["vale", "steady", "ember"]:
		return Course.CUT.z
	if Course.fork(d) > 0 and _role in ["steady", "vale"]:
		return 6.85
	var c := Course.curl(d)
	if c != 0 and _role in ["ember", "mint"] and body.speed >= 13:
		return signf(c) * (6.45 if _role == "ember" else 5.25)
	if _role in ["ember", "mint"] and absf(Course.curvature(d)) < 0.012:
		for lead in bodies:
			var gap := Course.separation(d, lead.distance)
			if gap > 5 and gap < 15 and lead.speed >= 10 and not lead.down() and lead.finished_at < 0:
				if body.draft < 0.55 and body.boost <= 0:
					return lead.lane
				return lead.lane + (-3.5 if lead.lane >= 0 else 3.5)
	return target

## Personality changes when to spend, never the draw or impact.
func play_item(sim, me: int) -> void:
	if sim.elapsed < _decide_at:
		return
	_decide_at = sim.elapsed + 0.3
	var b = sim.bodies[me]
	var tools = sim.traps
	if b.item == tools.SAP or (b.item == tools.NECTAR and absf(Course.curvature(b.distance + 9)) < 0.025):
		tools.use(sim, me)
		return
	if b.item == tools.GUM and tools.warning(b, me).begins_with("Flint"):
		tools.use(sim, me)
		return
	for other in sim.bodies:
		if other == b or other.finished_at >= 0 or other.down():
			continue
		var gap: float = other.distance - b.distance
		var lined := absf(other.lane - b.lane) < 2.0
		var chasing := gap < -3.0 and gap > (-24 if b.rider == "vale" else -17)
		match b.item:
			tools.STONE:
				if gap > 11 and gap < (36 if b.rider == "ember" else 26) and lined:
					tools.use(sim, me)
					return
			tools.BURR:
				if lined and ((chasing and b.rider != "ember") or (gap > 0 and gap < 6 and b.rider != "vale")):
					tools.use(sim, me, chasing)
					return
			tools.GUM, tools.POLLEN:
				if chasing and (lined or (b.item == tools.POLLEN and b.rider == "mint")):
					tools.use(sim, me)
					return
	# Lay an apex trap if nobody followed closely enough.
	if b.item in [tools.GUM, tools.BURR, tools.POLLEN] and absf(Course.curvature(b.distance)) > 0.019:
		tools.use(sim, me, true)
