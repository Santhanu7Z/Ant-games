extends RefCounted
## Distances measured along the channel in cm. Positive lane is river right.
const REACHES := ["Lotus Landing", "The Reed Maze", "The Sluice Gates", "The Water Wheel", "The Long Drop"]
const ENDS := [2120.0, 4440.0, 6480.0]
const HULLS := ["Coconut tub", "Folded leaf", "Bottle-cap raft"]
const PULL := [8.7, 10.1, 9.3]
const TURN := [12.0, 23.0, 17.0]
const STUN := [0.7, 2.1, 1.25]
const GATES := [2310, 2510, 2740, 2990, 3190, 3500, 4700]
const FORKS := [960, 1250, 1560, 1850]
const DROPS := [4970, 5050, 5130, 5460, 5540, 5620]
const WHEEL := 3980
const WEB := 1120
var events: Array[Dictionary] = []
var end := 0.0
var distance := 0.0
var lane := 0.0
var vx := 0.0
var speed := 0.0
var clock := 0.0
var hull := 2
var rival := -3.0
var factor := 0.84
var stun := 0.0
var surge := 0.0
var air := 0.0
var notice := ""
var ttl := 0.0
var result := 0
var trial := false
var cut := {}
var waiting := false
var strikes := 0

func _init(stage: int, boat: int, difficulty: float, lesson := false) -> void:
	hull = boat
	trial = lesson
	factor = difficulty
	end = WEB if trial else ENDS[stage]
	for i in 70:
		var d := 124 + i * 91 + (i*37)%51
		if d > end - 45 or (trial and d > WEB - 100):
			break
		var zone := stretch(d)
		var kind: String = ["Frog", "Silk", "Strider", "Fish", "Heron"][zone]
		if zone == 1 and i%2 == 0:
			kind = "Strider"
		if zone == 4 and i%3 != 0:
			kind = "Fish"
		events.append({"at":d, "x":sin(i*9.12)*5.8, "kind":kind, "radius":3.0 if kind == "Heron" else 2.25})

static func stretch(d: float) -> int:
	return int(d >= 840) + int(d >= 2120) + int(d >= 3660) + int(d >= 4760)

static func flow(d: float, x: float) -> float:
	return [5.8, 8.8, 10.6, 9.0, 11.4][stretch(d)] * (1.0 - 0.63*smoothstep(1.0, 11.0, absf(x)))

static func bend(d: float) -> float:
	return 5.5*sin(d*0.037) + 2.0*sin(d*0.085)

func gap(g: int) -> float:
	if clock < cut.get(g, -1.0):
		return 0.0
	return smoothstep(-0.42, 0.12, sin(clock*TAU/5.0 + g*0.17))

func say(line: String) -> void:
	notice = line
	ttl = 1.55

func hit(kind: String) -> void:
	strikes += 1
	stun = STUN[hull]
	surge = 0.0
	say(kind + "   ·   Recovering")

func step(dt: float, steer: float, paddle: bool, brake: bool) -> void:
	if result != 0:
		return
	clock += dt
	ttl -= dt
	stun = maxf(0, stun-dt)
	surge = maxf(0, surge-dt)
	air = maxf(0, air-dt)
	var before := distance
	var rival_before := rival
	if not trial:
		var rush: float = [0.84, 0.97, 1.04, 1.0, 1.1][stretch(rival)]
		rival += dt * (14.05 + 3.4*factor + 1.15*sin(clock*0.52)) * rush
		for g in GATES:
			if rival_before < g and rival >= g and distance < g and g%3 == 0:
				cut[g] = clock + 1.65
				if g - distance < 45:
					say("Rope cut!   ·   Take the bank")
	vx = move_toward(vx, steer*TURN[hull], dt*TURN[hull]*5.0)
	var target: float = flow(distance,lane) + (PULL[hull] if paddle else 0.0) + (7.0 if surge > 0 else 0.0)
	if brake:
		target *= 0.24
	if stun > 0:
		target = 2.0
	speed = move_toward(speed, target, dt*36.0)
	distance += speed*dt
	lane = clampf(lane + vx*dt + bend(before)-bend(distance), -10.5, 10.5)
	waiting = false
	for g in GATES:
		if before <= g and distance >= g and absf(lane) < 8.4:
			if gap(g) < 0.72:
				distance = g
				speed = 0
				waiting = true
			else:
				surge = 2.2
				say("Through the sluice!")
	for fork in FORKS:
		if before < fork and distance >= fork:
			if absf(lane) < 1.7:
				hit("Reed island")
			elif lane * fork_side(fork) < 0:
				hit("Long channel")
			else:
				surge = 1.8
				say("Short channel")
	if before < WHEEL and distance >= WHEEL:
		if lane > 4 and wheel_ready():
			surge = 8.0
			air = 0.9
			say("Paddle lift!")
		elif lane > 4:
			hit("Missed paddle")
		else:
			say("Spillway bypass")
	for lip in DROPS:
		if before < lip and distance >= lip:
			air = 0.8
			surge = 2.4
			say("Terrace jump!")
	for e in events:
		if e.at > distance:
			break
		if e.at > before and air <= 0 and absf(e.x-lane) < e.radius:
			hit(e.kind)
	if distance >= end:
		distance = end
		result = 1 if trial or rival < end else -1
	elif not trial and rival >= end:
		result = -1

static func fork_side(d: int) -> int:
	return 1 if d in [960,1560] else -1

func wheel_ready() -> bool:
	return fposmod(clock, 2.4) < 1.35
