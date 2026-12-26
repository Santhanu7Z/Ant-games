extends RefCounted
## Public face of vehicle building. A design is plain data (docs/VEHICLES.md);
## the rules live in src/vehicles/assembly.gd and the finds in the catalogue.
##
## The first version had three slots. Those designs ({"chassis": "Twig",
## "wheels": "Button", "propulsion": "Thread"}) still work everywhere: they are
## converted by `modern()`. SLOTS, STOCK, options() and defaults() stay until
## the workshop has moved to assembly.
const Assembly = preload("res://src/vehicles/assembly.gd")
const Catalogue = preload("res://src/vehicles/catalogue/catalogue.gd")
const SLOTS := ["chassis", "wheels", "propulsion"]
const STOCK := {
	"chassis": ["Twig", "Leaf", "Matchstick"],
	"wheels": ["Button", "Cap", "Washer"],
	"propulsion": ["Thread", "Seed", "Spring"]
}
## Old inventory names and the finds they became.
const OLD_NAMES := {
	"Twig": "twig_frame", "Leaf": "leaf_hull", "Matchstick": "match_frame", "Button": "button", "Cap": "tube_cap", "Washer": "washer",
	"Thread": "thread_reel", "Seed": "seed_propeller", "Spring": "pen_spring"
}
const CORNERS := ["axle_fl", "axle_fr", "axle_rl", "axle_rr"]

static func defaults() -> Dictionary:
	return {"chassis": "Twig", "wheels": "Button", "propulsion": "Thread"}

## The first spoon cart, as Juniper would lay it out. Uses set 1 only.
static func starter() -> Dictionary:
	return {"base": "spoon", "lashing": "thread", "parts": [
		{"id": "button", "mount": "axle_rl", "slide": 0, "turn": 0}, {"id": "button", "mount": "axle_rr", "slide": 0, "turn": 0},
		{"id": "button", "mount": "axle_nose", "slide": 0, "turn": 0}, {"id": "cocktail_stick", "mount": "mast", "slide": 0, "turn": 0},
		{"id": "wrap_sail", "mount": "cocktail_stick/top", "slide": 0, "turn": 0}, {"id": "band_drive", "mount": "deck_rear", "slide": 0, "turn": 0}]}

static func is_old(design: Dictionary) -> bool:
	return design.has("chassis")

## The id for an old name or an id.
static func id_of(kind: String) -> String:
	return OLD_NAMES.get(kind, kind)

## Any design as an assembly. Unknown old parts fall back to the first cart.
static func modern(design: Dictionary) -> Dictionary:
	if not is_old(design):
		return design
	var pick := func(slot: String) -> String:
		var kind := str(design.get(slot, ""))
		return OLD_NAMES[kind if STOCK[slot].has(kind) else STOCK[slot][0]]
	var out := {"base": pick.call("chassis"), "lashing": "thread", "parts": []}
	for corner in CORNERS:
		out.parts.append({"id": pick.call("wheels"), "mount": corner, "slide": 0, "turn": 0})
	var drive: String = pick.call("propulsion")
	out.parts.append({"id": drive, "mount": "tail", "slide": 0, "turn": 0})
	return out

static func options(slot: String) -> Array:
	return STOCK.get(slot, []).duplicate()

static func count_part(inventory: Dictionary, kind: String) -> int:
	var quantity: Variant = inventory.get(kind, 0)
	if quantity is bool:
		return 1 if quantity else 0
	if quantity is int or quantity is float:
		return maxi(0, int(quantity))
	return 0

## Can this be built from what is in the bag, and will it race? For assemblies
## the lashing counts as one item; thread is always to hand.
static func validate(design: Dictionary, inventory: Dictionary) -> bool:
	if is_old(design) or design.is_empty():
		for slot in SLOTS:
			var kind := str(design.get(slot, ""))
			if not STOCK[slot].has(kind) or count_part(inventory, kind) < 1:
				return false
		return true
	return missing(design, inventory).is_empty() and Assembly.is_legal(design)

## {id: how many more are needed}. Old inventory names count for their finds;
## one old "Button" was a set of four.
static func missing(design: Dictionary, inventory: Dictionary) -> Dictionary:
	var out := {}
	var need := Assembly.bill(modern(design))
	var lashing := str(design.get("lashing", "thread"))
	if lashing != "thread":
		need[lashing] = int(need.get(lashing, 0)) + 1
	for id in need:
		var have := count_part(inventory, id)
		for old in OLD_NAMES:
			if OLD_NAMES[old] == id:
				have += count_part(inventory, old) * (4 if STOCK.wheels.has(old) else 1)
		if have < need[id]:
			out[id] = int(need[id]) - have
	return out

## Units: speed m/s; acceleration m/s2 from rest; handling is steering
## response; weight relative to the first cart; durability in points of damage;
## traction and stability relative to the first cart. drag: air resistance per
## (m/s)^2. sail_area: 1 is one sheet of wrap. balance: centre of gravity (x
## right, y above the ground, z back). ground_points: [{position, load, radius,
## key, side, grip}]. pull: -1 drifts hard left, 1 hard right.
static func stats(design: Dictionary, rider: String = "pip") -> Dictionary:
	return Assembly.stats(modern(design), rider)
