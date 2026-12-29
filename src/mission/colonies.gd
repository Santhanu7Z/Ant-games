extends RefCounted
## Relations, holdings and quarrels of the five colonies. Pure state, no nodes.
## Relations run from -100 (blood feud) to 100 (sworn allies) and are mutual.
## Rivals fall out, settle up and trade ground whether or not Pip is involved.

const IDS := ["leafcutter", "fire", "carpenter", "weaver", "trapjaw"]
const RIVALS := ["fire", "carpenter", "weaver", "trapjaw"]
const INFO := {
	"leafcutter": {"name": "Leafcutters", "short": "Leafcutter", "leader": "Pip", "color": Color("#e8ae2c")},
	"fire": {"name": "Fire ants", "short": "Fire", "leader": "Ember", "color": Color("#d9603b")},
	"carpenter": {"name": "Carpenters", "short": "Carpenter", "leader": "Onyx", "color": Color("#d8cbaa")},
	"weaver": {"name": "Weavers", "short": "Weaver", "leader": "Vale", "color": Color("#d99a3d")},
	"trapjaw": {"name": "Trap-jaws", "short": "Trap-jaw", "leader": "Mint", "color": Color("#7fc79a")},
}
const RACER_COLONY := ["leafcutter", "carpenter", "fire", "trapjaw", "weaver"]
const START := {
	"leafcutter|fire": -45, "leafcutter|carpenter": -30, "leafcutter|weaver": 5, "leafcutter|trapjaw": 15,
	"fire|carpenter": -40, "fire|weaver": -25, "fire|trapjaw": -70,
	"carpenter|weaver": -15, "carpenter|trapjaw": 5, "weaver|trapjaw": -10,
}
const START_HOLDINGS := {"fire": 9, "carpenter": 8, "weaver": 6, "trapjaw": 3}

## low/high: the relation at which this can happen. shift: change in relation.
## plot: [from, to] moves one plot of ground between the two.
const DISPUTES := [
	{"id": "gravel_dig", "a": "fire", "b": "trapjaw", "high": -20, "shift": -6, "plot": ["trapjaw", "fire"],
		"text": "The fire ants dug a new tunnel into the gravel run. They've taken another piece of land from the trap-jaws."},
	{"id": "gravel_raid", "a": "fire", "b": "trapjaw", "high": -20, "shift": -8, "plot": ["fire", "trapjaw"],
		"text": "The trap-jaws took back a piece of the gravel run from the fire ants last night. Ember has put more guards on the rest."},
	{"id": "sisters", "a": "fire", "b": "trapjaw", "high": 0, "shift": 7,
		"text": "Ember sent two trap-jaw prisoners home. Mint is glad to have them back, but she still doesn't trust Ember."},
	{"id": "stump_song", "a": "fire", "b": "carpenter", "high": 0, "shift": -6,
		"text": "Some fire ants sang war songs outside the carpenters' deck all night to keep them awake. The carpenters are very angry."},
	{"id": "stump_timber", "a": "fire", "b": "carpenter", "high": -10, "shift": -5, "plot": ["carpenter", "fire"],
		"text": "The carpenters left one of their wood stores empty for an afternoon. Fire ant soldiers moved in, and they won't leave."},
	{"id": "stump_wall", "a": "fire", "b": "carpenter", "high": 20, "shift": -4, "plot": ["fire", "carpenter"],
		"text": "Onyx has built a wall on land that the fire ants were using. The carpenters say that the land is theirs."},
	{"id": "unpaid", "a": "fire", "b": "weaver", "high": 20, "shift": -7,
		"text": "Vale says that Ember owes him payment for his information. She has refused to pay him."},
	{"id": "fire_silk", "a": "fire", "b": "weaver", "low": -60, "shift": 9,
		"text": "Ember has bought forty lengths of rope from the weavers. Nobody knows what she wants it for."},
	{"id": "warning", "a": "carpenter", "b": "weaver", "high": 20, "shift": -6,
		"text": "Onyx has stopped buying thread from the weavers. He found out that Vale sells the carpenters' secrets."},
	{"id": "stitch", "a": "carpenter", "b": "weaver", "low": -50, "shift": 6,
		"text": "The weavers mended a hole in the carpenters' roof. The two colonies are getting on better now."},
	{"id": "timber", "a": "carpenter", "b": "trapjaw", "low": -60, "shift": -5,
		"text": "The trap-jaws tried to steal some wood from the carpenters. It was too heavy, so they dropped it by the pond and ran."},
	{"id": "knees", "a": "carpenter", "b": "trapjaw", "low": -20, "shift": 7,
		"text": "Onyx gave the trap-jaws some spare wood, so they don't have to steal it. Mint has thanked him."},
	{"id": "hem_raid", "a": "weaver", "b": "trapjaw", "high": 30, "shift": -7, "plot": ["weaver", "trapjaw"],
		"text": "The trap-jaws broke into one of the weavers' food stores and took it over. Vale wants it back."},
	{"id": "hem_loan", "a": "weaver", "b": "trapjaw", "low": -40, "shift": 5, "plot": ["trapjaw", "weaver"],
		"text": "Vale has lent the trap-jaws enough seeds for the winter. They had to give him a piece of their land in return."},
]

var relations: Dictionary = START.duplicate()
var holdings: Dictionary = START_HOLDINGS.duplicate()
var recent: Array = []
## Names of the dead. News that needs them never happens again.
var fallen: Array = []
var turn: int = 0

static func key(a: String, b: String) -> String:
	return "%s|%s" % ([a, b] if IDS.find(a) < IDS.find(b) else [b, a])

static func mood(value: int) -> String:
	if value <= -65:
		return "Blood feud"
	if value <= -35:
		return "Hostile"
	if value <= -10:
		return "Wary"
	if value < 15:
		return "Civil"
	if value < 45:
		return "Friendly"
	return "Allied"

func relation(a: String, b: String) -> int:
	return int(relations.get(key(a, b), 0))

func shift(a: String, b: String, amount: int) -> void:
	if a != b and a in IDS and b in IDS:
		relations[key(a, b)] = clampi(relation(a, b) + amount, -100, 100)

func move_plot(from: String, to: String) -> bool:
	if int(holdings.get(from, 0)) <= 1:
		return false
	holdings[from] -= 1
	holdings[to] = int(holdings[to]) + 1
	return true

## order: colony ids, winner first. Beating a colony stings; losing beside one
## brings you together. Returns one line on what the result changed.
## change: what the race did to the leafcutters' own plots.
func after_race(order: Array, change: int = 0) -> String:
	if order.size() < 2:
		return ""
	var winner: String = order[0]
	var last: String = order[-1]
	var second: String = order[1]
	shift(winner, second, -5)
	shift(winner, last, -3)
	if winner != "leafcutter" and last != "leafcutter" and second != "leafcutter":
		shift(second, last, 3)
	if change > 0:
		# What we get back is what the fire ants took.
		holdings.fire = maxi(1, int(holdings.fire) - change)
		return "The fire ants have moved off our land. We've got three plots again."
	if change < 0 and winner in RIVALS:
		holdings[winner] = int(holdings[winner]) - change
		return "The %s have moved on to the land we lost." % str(INFO[winner].name).to_lower()
	return ""

## One quarrel or settlement between two rivals. Deterministic for a given save.
func fall(who: String) -> void:
	if who not in fallen:
		fallen.append(who)

func tick() -> Dictionary:
	turn += 1
	var rng := RandomNumberGenerator.new()
	rng.seed = 7919 * turn + 131
	var pool: Array = []
	for event in DISPUTES:
		if fallen.any(func(name): return name in event.text):
			continue
		var value := relation(event.a, event.b)
		if value < int(event.get("low", -100)) or value > int(event.get("high", 100)) or event.id in recent:
			continue
		if event.has("plot") and int(holdings.get(event.plot[0], 0)) <= 1:
			continue
		pool.append(event)
	if pool.is_empty():
		recent.clear()
		return {}
	var chosen: Dictionary = pool[rng.randi_range(0, pool.size() - 1)]
	shift(chosen.a, chosen.b, int(chosen.shift))
	if chosen.has("plot"):
		move_plot(chosen.plot[0], chosen.plot[1])
	recent.append(chosen.id)
	if recent.size() > 7:
		recent.pop_front()
	return chosen

func to_data() -> Dictionary:
	return {"relations": relations.duplicate(), "holdings": holdings.duplicate(), "recent": recent.duplicate(), "turn": turn, "fallen": fallen.duplicate()}

func from_data(data: Dictionary) -> void:
	var saved: Variant = data.get("relations", {})
	if saved is Dictionary:
		for pair in START:
			relations[pair] = clampi(int(saved.get(pair, START[pair])), -100, 100)
	var plots: Variant = data.get("holdings", {})
	if plots is Dictionary:
		for id in RIVALS:
			holdings[id] = maxi(1, int(plots.get(id, START_HOLDINGS[id])))
	var used: Variant = data.get("recent", [])
	recent = used.duplicate() if used is Array else []
	turn = maxi(0, int(data.get("turn", 0)))
	var dead: Variant = data.get("fallen", [])
	fallen = dead.duplicate() if dead is Array else []
