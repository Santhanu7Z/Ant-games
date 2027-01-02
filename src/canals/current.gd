extends RefCounted
## Distances measured along the channel in cm. Positive lane is river right.
const REACHES := ["Lotus Landing", "The Reed Maze", "The Sluice Gates", "The Water Wheel", "The Long Drop"]
const FINISH := 6480.0
const Boats = preload("res://src/vehicles/catalogue/boats.gd")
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
var stats: Dictionary
var stage: int
var paces: Array[Dictionary] = []
var fleet: Array[Dictionary] = []
var second := -7.
var wake := false
var beat := 0.
var powered := false
var paddle_down := false
var last_beat := -1
var kick := 0.
var stroke_hold := 0.
var flight := 0.
var chain := 0
var eddy_ready := false
var eddy_lock := 0.
var wave := 0.
var heel := 0.
var splash := 0.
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

func _init(index: int, boat: Dictionary, difficulty: float, lesson := false) -> void:
	stage = index
	stats = Boats.stats(boat)
	fleet = [{"hull":Boats.HULLS[index]}, {"hull":Boats.HULLS[(index+2)%3]}]
	if stage >= 1:
		fleet[0].stern = "seed_skeg"
	if stage == 2:
		fleet[1].stern = "quill_foil"
		fleet[0].drive = "zip_ratchet"
	for fit in fleet:
		paces.append(Boats.stats(fit))
	trial = lesson
	factor = difficulty
	end = WEB if trial else FINISH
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
		events.append({"at":d, "x":sin(i*9.12)*5.8, "kind":kind, "radius":3.0 if kind == "Heron" else 2.05 + stage*.18})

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
	stun = stats.stun
	chain = 0
	kick = 0
	stroke_hold = 0
	surge = 0.0
	say(kind + "   ·   Recovering")

func rival_lane(i: int) -> float:
	# Boats yield laterally as the bows overlap. Keep a clear way past Pip.
	var side := 1. if i==0 else -1.
	var line := 3.3+sin(clock+i)*1.7
	var separation := absf((rival if i==0 else second)-distance)
	var clearance := 1.-smoothstep(5.,10.,separation)
	var outside := lane*side + 3.25
	var pass_lane := minf(9.6,outside)
	return side*lerpf(line,maxf(line,pass_lane),clearance)

func pace(i: int, d: float, dt: float) -> float:
	var reach: float = [.84,.97,1.04,1.,1.1][stretch(d)]
	var tune := paces[i]
	var pressure := clampf((distance-d-5.)*.24,-.85,5.2)
	var base := 13.38+3.4*factor+stage*.28+float(tune.pull-9.)*.14
	var burst := float(tune.jet)*.18*sin(clock*.52+i*PI)
	return d + dt*(base+burst+pressure)*reach

func launch(duration: float) -> void:
	flight = duration*stats.lift
	air = flight
	eddy_ready = false

func step(dt: float, steer: float, paddle: bool, brake: bool) -> void:
	if result != 0:
		return
	clock += dt
	ttl -= dt
	stun = maxf(0, stun-dt)
	surge = maxf(0, surge-dt)
	splash = maxf(0,splash-dt)
	kick = maxf(0,kick-dt)
	stroke_hold = maxf(0,stroke_hold-dt)
	eddy_lock = maxf(0,eddy_lock-dt)
	beat = fposmod(beat+dt,.72)
	if air>0:
		air = maxf(0,air-dt)
		if air==0:
			splash = .38
			if absf(vx)<6.*stats.stability and paddle and not brake:
				chain = mini(3,chain+1)
				kick = .5+chain*.22
				say("Clean landing  ×%d" % chain)
			else:
				chain = 0
				speed *= .72
	elif paddle and not paddle_down and minf(beat,.72-beat)<.105 and stun<=0 and roundi(clock/.72)!=last_beat:
		last_beat = roundi(clock/.72)
		kick = .48
		stroke_hold = .72
	paddle_down = paddle
	powered = paddle or stroke_hold>0
	var before := distance
	var rival_before := rival
	if not trial:
		rival = pace(0,rival,dt)
		second = pace(1,second,dt)
		wake = false
		for i in 2:
			var gap_cm := (rival if i==0 else second)-distance
			if gap_cm>3 and gap_cm<15 and absf(lane-rival_lane(i))<1.65:
				wake = true
		for g in GATES:
			if rival_before < g and rival >= g and distance < g and g%3 == 0:
				cut[g] = clock + 1.65
				if g - distance < 45:
					say("Rope cut!   ·   Take the bank")
	# A dipped blade pivots the stern. Released, the boat keeps sliding.
	var response: float = stats.grip*(.17 if air>0 else (1.75 if brake else 1.))
	vx = lerpf(vx,steer*stats.turn,minf(1.,dt*response))
	var stream := flow(distance,lane)
	if air<=0 and absf(lane)>7. and brake and eddy_lock<=0:
		eddy_ready = true
	if eddy_ready and not brake:
		if steer*lane<-.4 and paddle:
			surge = maxf(surge,1.65)
			say("Eddy sling!")
			eddy_lock = 4.
		eddy_ready = false
	var target: float = stream + (stats.pull if powered else 0.) + (stats.jet if surge>0 else 0.)
	if wake:
		target += 2.2
	if kick>0:
		target += stats.stroke
	if air>0:
		target = speed
	elif brake:
		target *= stats.drag
	wave = (sin(distance*1.7)*.032 + sin(distance*.81)*(.095 if wake else .035))/stats.stability
	heel = lerpf(heel,clampf(-vx*.014/stats.stability,-.31,.31),minf(1.,dt*7.))
	if stun > 0:
		target = 2.0
	speed = move_toward(speed, target, dt*36.0)
	distance += speed*dt
	# Ease back into the channel before the bow touches the bank.
	var lateral: float = vx*dt + (bend(before)-bend(distance))*minf(1.,5./stats.grip)
	if absf(lane)>9 and lane*lateral>0:
		lateral *= clampf((10.5-absf(lane))*.66,0.,1.)
		vx -= signf(lane)*dt*12.
	if not trial:
		for i in 2:
			var separation := absf((rival if i==0 else second)-distance)
			if separation<10.:
				var limit := 10.5-4.15*(1.-smoothstep(5.,10.,separation))
				var side := 1. if i==0 else -1.
				if side*lane>limit:
					lateral -= side*minf(side*lane-limit,dt*10.)
	lane = clampf(lane+lateral,-10.5,10.5)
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
			launch(.9)
			say("Paddle lift!")
		elif lane > 4:
			hit("Missed paddle")
		else:
			say("Spillway bypass")
	for lip in DROPS:
		if before < lip and distance >= lip:
			launch(.8)
			surge = 2.4
			say("Terrace jump!")
	for e in events:
		if e.at > distance:
			break
		if e.at > before and air <= 0 and absf(e.x-lane) < e.radius:
			hit(e.kind)
	if distance >= end:
		distance = end
		result = 1 if trial or maxf(rival,second) < end else -1
	elif not trial and maxf(rival,second) >= end:
		result = -1

static func fork_side(d: int) -> int:
	return 1 if d in [960,1560] else -1

func wheel_ready() -> bool:
	return fposmod(clock, 2.4) < 1.35
