extends RefCounted
## Territory order is also the order in which contested plots change hands.
const PLOTS := ["Great Oak", "Spawn settlement", "Pond bank", "Reed beds", "Lily pads",
	"High boughs", "Dandelion hill", "Moss ring", "Stone steps", "Garden gate"]
const SPORTS := ["Cart race", "Boat race", "Gliding race", "Boxing", "Celebration"]
const LEVELS := ["Easy", "Medium", "Hard"]
const FACTORS := [0.68, 0.84, 1.0]
const FRIENDS := ["moss", "juniper", "dock", "rue", "tansy", "lisle", "knot", "thistle", "vale", "mint", "burl", "onyx", "vesper"]
const ALLIES := {"lisle":"weaver", "vale":"weaver", "knot":"carpenter", "burl":"carpenter", "onyx":"carpenter", "mint":"trapjaw"}

static func sport(held: int) -> int:
	return int(held >= 3) + int(held >= 6) + int(held >= 8) + int(held >= 10)

static func points(c, id: String) -> int:
	var base := 6 if id in ["moss", "juniper"] else 2
	if id in ALLIES:
		base += roundi(c.colonies.relation("leafcutter", ALLIES[id]) / 10.0)
	return clampi(base + c.bonds.get(id, 0), 0, 100)

static func accepts(c, id: String) -> bool:
	return available(c, id) and points(c, id) >= 5

static func available(c, id: String) -> bool:
	if id == "onyx":
		return not c.flags.get("onyx_dead", false)
	if id == "vesper":
		return c.flags.get("vesper", false) == true
	return id in FRIENDS

static func tune(world) -> void:
	var factor: float = FACTORS[world.campaign.difficulty]
	world.encounters.patrol_factor = factor
	for h in world.encounters.hazards:
		h.data = h.Species.of(h.species).duplicate()
		for key in ["chase", "stalk", "turn", "damage", "sight", "hearing"]:
			if key in h.data:
				h.data[key] *= factor
		for key in ["windup", "recover"]:
			if key in h.data:
				h.data[key] /= factor
	var sim = world.race.sim
	if sim != null:
		for i in range(1, sim.drivers.size()):
			var driver = sim.drivers[i]
			driver.style = driver.STYLES[sim.bodies[i].rider].duplicate()
			driver.style.pace *= factor
			driver.style.nerve *= factor
