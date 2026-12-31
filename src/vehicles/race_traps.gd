extends RefCounted
## Distances follow the unwrapped race clock. Only physical overlap wraps.
const Course = preload("res://src/vehicles/race_course.gd")
enum { EMPTY, GUM, BURR, STONE, POLLEN, NECTAR, SAP }
const NAMES := ["Forage", "Gum", "Burr", "Flint", "Pollen", "Nectar", "Sap"]
const WEIGHTS := [[55,25,0,20,0,0], [15,25,30,20,10,0], [0,10,15,10,45,20]]
const ARM := 0.5
const FLIGHT := 1.2
const SPEED := 36.0
const LIFE := [0.0,12.0,12.0,2.4,4.5,0.0,FLIGHT]
const SITES := [1,4,6,9,12,14,18,21,24,27,30,33,37,39,42,45,48,51,53]
signal fired(item: Dictionary)
signal impact(kind: int, who: int, distance: float, lane: float)
signal found(who: int, kind: int)
var down: Array[Dictionary] = []
var caches: Array[Vector2] = []
var _next := 0
var _random: Array[RandomNumberGenerator] = []

func _init() -> void:
	for n in SITES:
		caches.append(Vector2((n + 0.5) * Course.GATE_SPACING, 2.0 if caches.size() % 2 else -2.0))
	for i in 5:
		var rng := RandomNumberGenerator.new()
		rng.seed = 7321 + i
		_random.append(rng)

static func pick(gap: float, ticket: int) -> int:
	var row: Array = WEIGHTS[0 if gap <= 0.0 else (1 if gap < 60.0 else 2)]
	for i in row.size():
		ticket -= int(row[i])
		if ticket < 0:
			return i + 1
	return EMPTY

func leader(sim) -> int:
	var first := -1
	for i in sim.bodies.size():
		var b = sim.bodies[i]
		if b.finished_at < 0 and not sim.ambush.removes(i) and (first < 0 or b.distance > sim.bodies[first].distance):
			first = i
	return first

func use(sim, who: int, rear := false) -> bool:
	var b = sim.bodies[who]
	var kind: int = b.item
	if kind == EMPTY or b.down() or b.finished_at >= 0 or sim.elapsed < b.ready_at or sim.ambush.at >= 0:
		return false
	var d: float = b.distance - 2.5
	var lane: float = b.lane
	var lob := kind == BURR and not rear
	if kind == SAP:
		var front = sim.bodies[leader(sim)]
		if front.distance - b.distance < 60.0:
			kind = NECTAR
		else:
			if down.any(func(h): return h.kind == SAP):
				return false
			d = front.distance + front.speed * FLIGHT
			lane = front.lane
	elif kind == STONE:
		d = b.distance + 2.6
	elif lob:
		d = b.distance + 13.0
	b.item = EMPTY
	b.ready_at = sim.elapsed + sim.REFILL
	var h := {"id": _next, "owner": who, "kind": kind, "distance": d, "lane": lane,
		"age": 0.0, "lob": lob, "side": SPEED * sin(b.heading), "banked": false, "hit": 0}
	_next += 1
	if kind == NECTAR:
		b.boost = maxf(b.boost, 1.6)
		b.armor = 1.1
		b.gum = 0.0
	else:
		down.append(h)
	fired.emit(h)
	return true

func _fly(h: Dictionary, dt: float) -> bool:
	var old: float = h.distance
	h.distance += SPEED * dt
	h.lane += h.side * dt
	var bank := Course.HALF_WIDTH - 0.35
	if absf(h.lane) > bank:
		if h.banked:
			return false
		h.banked = true
		h.lane = signf(h.lane) * (2.0 * bank - absf(h.lane))
		h.side *= -1.0
		impact.emit(STONE, -1, h.distance, h.lane)
	for g in down:
		if g.kind == GUM and absf(g.lane - h.lane) < 1.05 and absf(Course.separation(g.distance, h.distance)) <= h.distance - old + 0.35:
			down.erase(g)
			impact.emit(GUM, -1, g.distance, g.lane)
			return false
	return true

func _advance(h: Dictionary, dt: float, sim) -> bool:
	h.age += dt
	if h.kind == STONE:
		if not _fly(h, dt):
			return false
	elif h.kind == POLLEN:
		h.lane = clampf(h.lane + Course.wind_felt(h.distance, sim.elapsed).y * dt * 0.24, -8, 8)
	var due: bool = h.age >= LIFE[h.kind]
	if h.kind == SAP and not due:
		return true
	if due and h.kind != SAP:
		return false
	if h.age < (0.45 if h.kind == STONE else ARM):
		return true
	if h.kind == SAP:
		impact.emit(SAP, -1, h.distance, h.lane)
	for i in sim.bodies.size():
		var b = sim.bodies[i]
		if i == h.owner or b.down() or b.finished_at >= 0 or b.grace > 0 or h.hit & (1 << i):
			continue
		if h.kind in [GUM, BURR] and b.height > Course.height(b.distance, b.lane) + 1.0:
			continue
		var along := absf(Course.separation(b.distance, h.distance))
		var side := float(b.lane) - float(h.lane)
		var radius: float = [0,0.7,0.58,0.35,1.25,0,2.0][h.kind]
		if h.kind == SAP:
			if along > 3.5 or absf(side) > radius:
				continue
		elif along > radius + b.stats.length * 0.35 or absf(side) > radius + b.stats.width * 0.45:
			continue
		h.hit |= 1 << i
		if b.armor <= 0 and not (b.boost > 0 and h.kind in [POLLEN,SAP]):
			b.sabotaged(h.kind, 1.0 if side >= 0 else -1.0)
			impact.emit(h.kind, i, h.distance, h.lane)
		if h.kind != POLLEN and h.kind != SAP:
			return false
	return not due

## All drivers see the same warning envelope. Positive means ahead.
func warning(b, who: int) -> String:
	# A visible road trap must never hide a threat from behind or above.
	var road := ""
	var nearest := 17.0
	var stone := false
	var sap := false
	for h in down:
		if h.owner == who or h.hit & (1 << who):
			continue
		var gap := Course.separation(b.distance, h.distance)
		if h.kind == SAP and gap > -3.5 and gap < 48 and absf(b.lane - h.lane) < 3:
			sap = true
		if h.kind == STONE and gap > -26 and gap < 1 and absf(b.lane - h.lane) < 3:
			stone = true
		if h.kind in [GUM,BURR,POLLEN] and gap > 0 and gap < nearest and absf(b.lane - h.lane) < 2.6:
			nearest = gap
			road = NAMES[h.kind] + " ahead"
	if stone and sap:
		return "Flint + hoverfly!  Change lane"
	if stone:
		return "Flint behind!  Dodge"
	return "Hoverfly!  Change lane" if sap else road

func step(dt: float, sim) -> void:
	if sim.ambush.at >= 0:
		down.clear()
		return
	for h in down.duplicate():
		if down.has(h) and not _advance(h, dt, sim):
			down.erase(h)
	for i in sim.bodies.size():
		var b = sim.bodies[i]
		if b.finished_at >= 0 or b.down():
			continue
		if b.item == EMPTY:
			var site: Vector2 = caches[b.site]
			var gap := Course.separation(b.distance, site.x)
			if absf(gap) < 1.25 and absf(b.lane - site.y) < 2.05 and sim.elapsed >= b.refills.get(b.site, 0.0):
				b.refills[b.site] = sim.elapsed + sim.REFILL
				b.item = pick(sim.bodies[leader(sim)].distance - b.distance, _random[i].randi_range(0,99))
				b.ready_at = maxf(b.ready_at, sim.elapsed + 0.45)
				found.emit(i, b.item)
		if i > 0 and sim.elapsed >= 6.0 and b.item != EMPTY and sim.elapsed >= b.ready_at:
			sim.drivers[i].play_item(sim, i)
