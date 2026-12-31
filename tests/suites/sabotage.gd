extends RefCounted
const Sim = preload("res://src/vehicles/race_sim.gd")
const Items = preload("res://src/vehicles/race_traps.gd")
const Build = preload("res://src/build_design.gd")
const DT := 1.0 / 60

func pair():
	var sim := Sim.new(Build.starter(), true, ["ember","mint","vale"])
	for b in sim.bodies:
		b.distance = 100
		b.lane = 0
		b.item = Items.EMPTY
		b.speed = 17
	return sim

func run(t, _tree) -> void:
	_strategy(t)
	_overlapping_warnings(t)
	for row in 3:
		var counts := [0,0,0,0,0,0]
		for ticket in 100:
			counts[Items.pick([0,59.9,60][row], ticket)-1] += 1
		t.check(counts == Items.WEIGHTS[row], "all 100 tickets in gap band %d" % row)
	for who in 2:
		for kind in range(1,7):
			_effect(t, who, kind)
		_counters(t, who)
	var sim = pair()
	var spot: Vector2 = sim.traps.caches[0]
	for b in sim.bodies:
		b.distance = spot.x
		b.lane = spot.y
	sim.traps.step(DT,sim)
	for b in sim.bodies:
		t.check(b.item != Items.EMPTY and b.refills[0] == Sim.REFILL, "each racer gets a portion")
		b.item = Items.EMPTY
	sim.elapsed = 3.99
	sim.traps.step(DT,sim)
	t.check(sim.bodies[0].item == Items.EMPTY, "portion cannot be farmed")
	sim.elapsed = 4.0
	sim.traps.step(DT,sim)
	t.check(sim.bodies[0].item != Items.EMPTY and not sim.traps.use(sim,0), "refill still requires reaction time")
	sim.elapsed = 4.5
	t.check(sim.traps.use(sim,0), "refill unlocks")
	sim.bodies[0].item = Items.GUM
	t.check(not sim.traps.use(sim,0), "fresh find respects use cooldown")
	sim = pair()
	sim.bodies[1].item = Items.GUM
	sim.bodies[1].distance += 12
	sim.traps.step(DT,sim)
	t.check(sim.traps.down.is_empty(), "no opening volley")
	sim.elapsed = 6.1
	sim.traps.step(DT,sim)
	t.check(sim.traps.down.size() == 1, "AI responds to a close tail")
	sim.ambush.armed = true
	sim.ambush.at = sim.elapsed
	sim.bodies[1].item = Items.GUM
	sim.elapsed += 6
	sim.traps.step(DT,sim)
	t.check(sim.traps.down.is_empty() and not sim.traps.use(sim,1), "pigeon clears and locks items")

func _effect(t, who: int, kind: int) -> void:
	var sim = pair()
	var a = sim.bodies[who]
	var b = sim.bodies[1-who]
	var tools = sim.traps
	a.item = kind
	if kind == Items.SAP:
		b.distance += 80
	t.check(tools.use(sim,who) and a.item == 0, "%d spends one %s" % [who,Items.NAMES[kind]])
	if kind == Items.NECTAR:
		var speed: float = a.speed
		b.speed = 2
		a.distance -= 2
		sim.elapsed = 9
		sim._contacts(DT)
		t.check(a.armor > 0 and a.boost > 0 and a.damage == 0 and a.speed == speed and absf(b.slip) > 0, "protected ram shunts without wear")
		for tick in 105:
			a.step(DT,0,0,1)
		t.check(a.armor == 0 and a.boost == 0, "ram window and boost expire")
		return
	var h: Dictionary = tools.down[0]
	b.distance = h.distance
	if kind == Items.STONE:
		b.distance += 18
		t.check(tools.warning(b,1-who) != "", "shot telegraphs")
	if kind == Items.SAP:
		t.check(tools.warning(b,1-who) != "", "fixed bait telegraphs")
	tools.step(0.2,sim)
	t.check(b.speed == 17, "no instant hit")
	var ticks := 61 if kind == Items.SAP else 20
	for tick in ticks:
		tools.step(DT,sim)
	match kind:
		Items.GUM: t.check(b.gum > 0 and b.speed < 10, "gum grabs")
		Items.BURR: t.check(b.spilled > 0 and b.damage > 0 and b.spin != 0, "hard burr wobbles and damages")
		Items.STONE: t.check(b.snagged > 0 and b.slip != 0, "flint shunts")
		Items.POLLEN:
			var speed: float = b.speed
			tools.step(DT,sim)
			t.check(b.haze > 0 and speed < 17 and b.speed == speed, "pollen once per cart")
		Items.SAP: t.check(b.speed < 17 and b.spin != 0, "gust at fixed mark")
	tools.step(13,sim)
	t.check(tools.down.is_empty(), "no stale hazard")
	for tick in 90:
		b.step(DT,0,0,0)
	t.check(b.gum == 0 and b.haze == 0 and b.snagged == 0 and b.spilled == 0, "penalties recover")

func _counters(t, who: int) -> void:
	var sim = pair()
	var a = sim.bodies[who]
	var b = sim.bodies[1-who]
	a.item = Items.STONE
	b.distance += 24
	sim.traps.use(sim,who)
	b.item = Items.GUM
	sim.traps.use(sim,1-who)
	for tick in 39:
		sim.traps.step(DT,sim)
	t.check(b.speed == 17 and sim.traps.down.is_empty(), "rear gum eats one flint")
	a.ready_at = 0
	a.item = Items.SAP
	b.distance += 80
	sim.traps.use(sim,who)
	b.distance = sim.traps.down[0].distance
	b.lane = 3
	sim.traps.step(1.21,sim)
	t.check(b.speed == 17 and sim.traps.down.is_empty(), "sidestep beats the hoverfly")
	a.item = Items.STONE
	a.ready_at = 0
	a.lane = 8.5
	a.heading = 0.55
	sim.traps.use(sim,who)
	sim.traps.step(0.1,sim)
	t.check(sim.traps.down[0].banked and sim.traps.down[0].side < 0, "single bank reflection")
	sim.traps.step(1,sim)
	t.check(sim.traps.down.is_empty(), "second bank ends flight")

func _strategy(t) -> void:
	var sim := Sim.new(Build.starter())
	var tools := sim.traps
	var spot := tools.caches[0]
	var ember := sim.bodies[2]
	ember.item = Items.EMPTY
	ember.lane = 0
	ember.distance = spot.x - 20
	var ai := sim.drivers[2]
	ai.think(sim.bodies, 2, 7, 1, sim.open_gates(), 1, tools)
	t.check(ai.steering < 0, "empty Ember steers toward the left parcel on the straight")
	sim.elapsed = 7
	ember.item = Items.BURR
	var pip := sim.bodies[0]
	pip.distance = ember.distance + 3
	pip.lane = ember.lane
	ai.play_item(sim, 2)
	t.check(ember.item == Items.EMPTY and tools.down.back().lob, "Ember lobs ahead")
	var vale := sim.bodies[4]
	vale.item = Items.BURR
	vale.distance = pip.distance + 13
	vale.lane = pip.lane
	sim.drivers[4].play_item(sim,4)
	t.check(vale.item == Items.EMPTY and not tools.down.back().lob, "Vale lays a rear burr")
	var mint := sim.bodies[3]
	mint.item = Items.POLLEN
	mint.distance = pip.distance + 11
	mint.lane = pip.lane + 3
	sim.drivers[3].play_item(sim,3)
	t.check(mint.item == Items.EMPTY and tools.down.back().kind == Items.POLLEN, "Mint spreads pollen across lanes")
	pip.item = Items.SAP
	t.check(tools.use(sim,0) and pip.armor > 0, "a closed gap turns stored sap into nectar")
	var duo = pair()
	var a = duo.bodies[0]
	var b = duo.bodies[1]
	a.item = Items.POLLEN
	duo.traps.use(duo,0)
	b.distance -= 2.5
	b.boost = 0.7
	duo.traps.step(0.51,duo)
	t.check(b.haze == 0 and b.speed == 17, "timed turbo clears pollen")
	a.ready_at = 0
	a.item = Items.BURR
	duo.traps.use(duo,0,true)
	b.speed = 6
	duo.traps.step(0.51,duo)
	t.check(b.spilled > 0 and b.damage == 0, "slow burr contact wobbles without breaking parts")
	for kind in [Items.GUM, Items.BURR, Items.POLLEN, Items.STONE]:
		var miss = pair()
		miss.bodies[0].item = kind
		miss.bodies[1].lane = 6
		miss.traps.use(miss,0)
		miss.traps.step(Items.LIFE[kind]+0.01,miss)
		t.check(miss.traps.down.is_empty() and miss.bodies[1].speed == 17, "missed %s expires" % Items.NAMES[kind])

func _overlapping_warnings(t) -> void:
	var sim = pair()
	var tools = sim.traps
	var pip = sim.bodies[0]
	var ember = sim.bodies[1]
	ember.item = Items.GUM
	for entry in [[Items.GUM, 14], [Items.BURR, 6], [Items.SAP, 19], [Items.STONE, -16]]:
		tools.down.append({"owner": 2, "kind": entry[0], "distance": pip.distance + entry[1], "lane": pip.lane, "hit": 0})
	for i in 2:
		var alert: String = tools.warning(sim.bodies[i], i)
		t.check(alert.begins_with("Flint") and alert.contains("hoverfly"), "combined warning reaches driver %d" % i)
	tools.down.reverse()
	sim.elapsed = 8.0
	sim.drivers[1].play_item(sim, 1)
	t.check(ember.item == Items.EMPTY and tools.down.back().kind == Items.GUM, "AI can defend against flint during a simultaneous gust")
	tools.down.pop_back()
	tools.down.pop_front()
	t.check(tools.warning(pip, 0).begins_with("Hoverfly"), "gust survives after flint clears")
	tools.down.pop_front()
	tools.down.reverse()
	t.check(tools.warning(pip, 0) == "Burr ahead", "nearest road trap wins regardless of insertion order")
