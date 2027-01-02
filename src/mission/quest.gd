extends Node3D
## The mission in hand: finds in the world, what the trolley and the bench
## hold, the design, and which find Pip should look for next.
const Places = preload("res://src/mission/places.gd")
const Finds = preload("res://src/mission/finds.gd")
const Juniper = preload("res://src/mission/juniper_builds.gd")
const Build = preload("res://src/build_design.gd")
const Assembly = Build.Assembly
const Cart = preload("res://src/cart.gd")
const CAPACITY: int = 6
signal changed

var campaign
var started: bool = false
var built: bool = false
## False while Pip has unhitched the trolley; parked is then [x, z].
var hitched: bool = true
var parked: Array = []
## {id: how many}. One entry per single button.
var inventory: Dictionary = {}
## Loads still on the trolley. Everything else in the inventory is at the bench.
var cargo: Array = []
var boat := {}
var design: Dictionary = {}
var pickups: Array[Node3D] = []
var _gaps: Array = []
var _gaps_for: Variant = null

func setup(saved_campaign) -> void:
	campaign = saved_campaign
	var saved: Dictionary = modernise(campaign.mission)
	started = bool(saved.get("started", false))
	built = bool(saved.get("built", false))
	inventory = saved.get("inventory", {})
	cargo = saved.get("cargo", [])
	boat = saved.boat
	design = saved.get("design", {})
	hitched = bool(saved.get("hitched", true))
	parked = saved.get("parked", [])
	if not Build.validate(design, cart_stock()):
		built = false
		fit_design()
	restock()

## Any saved mission in the current shape. Saves from the three-slot workshop
## named their parts differently and counted four wheels as one.
static func modernise(source: Dictionary) -> Dictionary:
	var out := {"started": bool(source.get("started", false)), "built": bool(source.get("built", false)), "inventory": {}, "cargo": [], "design": {}, "hitched": bool(source.get("hitched", true)), "parked": []}
	var spot: Variant = source.get("parked", [])
	if spot is Array and spot.size() == 2:
		out.parked = [float(spot[0]), float(spot[1])]
	var owned: Variant = source.get("inventory", {})
	if owned is Dictionary:
		for kind in owned:
			var id := Build.id_of(str(kind))
			var count := Build.count_part(owned, str(kind)) * (4 if str(kind) in Build.STOCK.wheels else 1)
			if Finds.known(id) and count > 0:
				out.inventory[id] = int(out.inventory.get(id, 0)) + count
	var carried: Variant = source.get("cargo", [])
	if carried is Array:
		for kind in carried:
			if out.inventory.has(Build.id_of(str(kind))):
				out.cargo.append(Build.id_of(str(kind)))
	var plan: Variant = source.get("design", {})
	if plan is Dictionary and not plan.is_empty():
		out.design = Build.modern(plan).duplicate(true)
		# Numbers come back from JSON as floats.
		for entry in out.design.get("parts", []):
			entry.slide = int(entry.get("slide", 0))
			entry.turn = int(entry.get("turn", 0))
	out.boat = Finds.Boats.clean(source.get("boat"),out.inventory,Assembly.bill(out.design))
	return out

func cart_stock() -> Dictionary:
	var stock := inventory.duplicate()
	for id in boat.values():
		stock[id] = maxi(0,int(stock.get(id,0))-1)
		if stock[id] == 0:
			stock.erase(id)
	for id in Finds.Boats.NEW:
		stock.erase(id)
	return stock

func boat_status(id: String) -> String:
	if id in boat.values():
		return "Fitted"
	if not has(id) or id in cargo:
		return "To find"
	if int(Assembly.bill(design).get(id,0)) >= int(inventory[id]):
		return "On Cart"
	return "Fit"

func toggle_boat(id: String) -> void:
	if not Finds.Boats.SOCKET.has(id):
		return
	var slot: String = Finds.Boats.SOCKET[id]
	match boat_status(id):
		"Fitted": boat.erase(slot)
		"Fit": boat[slot] = id
		_: return
	changed.emit()

func seaworthy() -> bool:
	return boat.has("hull") and boat == Finds.Boats.clean(boat,inventory,Assembly.bill(design))

func store() -> void:
	campaign.mission = {"boat": boat.duplicate(), "started": started, "built": built, "inventory": inventory.duplicate(), "cargo": cargo.duplicate(), "design": design.duplicate(true), "hitched": hitched, "parked": parked.duplicate()}

## Put out every find Pip does not own.
func restock() -> void:
	for entry in Places.PARTS:
		if entry.id in Finds.Boats.NEW and campaign.land < 3:
			continue
		if Finds.known(entry.id) and not has(entry.id) and pickup(entry.id) == null:
			place(entry.id, entry.at)

func place(id: String, at: Vector3) -> Node3D:
	var item: Node3D = Cart.create_pickup(id)
	add_child(item)
	item.position = at
	item.rotation.y = fmod(at.x * 1.7, TAU)
	item.set_meta("part", id)
	item.set_meta("land_required", int(Places.part(id).get("land", 1)))
	pickups.append(item)
	return item

func pickup(id: String) -> Node3D:
	for item in pickups:
		if item.get_meta("part") == id:
			return item
	return null

static func load_size(id: String) -> int:
	return int(Places.part(id).get("count", 1))

func has(id: String) -> bool:
	return Build.count_part(inventory, id) > 0

func add(id: String) -> void:
	inventory[id] = Build.count_part(inventory, id) + load_size(id)
	cargo.append(id)
	changed.emit()

func remove(id: String) -> void:
	inventory.erase(id)
	if id in boat.values():
		boat.erase(Finds.Boats.SOCKET[id])
	cargo.erase(id)
	if built and not Build.validate(design, cart_stock()):
		built = false
	changed.emit()

## Everything the cart is not using goes.
func lose_spares() -> void:
	var used := Assembly.bill(design)
	for id in boat.values():
		used[id] = int(used.get(id,0))+1
	used[str(design.get("lashing", "thread"))] = 1
	for id in inventory.keys():
		if Finds.Catalogue.LASHINGS.get(id, {}).get("reward", false):
			continue
		inventory[id] = mini(int(inventory[id]), int(used.get(id, 0)))
		if inventory[id] == 0:
			inventory.erase(id)
	cargo.clear()
	restock()
	changed.emit()

func unload() -> void:
	cargo.clear()
	changed.emit()

## How many of this find are not on the cart being built.
func left(id: String) -> int:
	if Finds.is_lashing(id):
		return 1 if id == "thread" or has(id) else 0
	return Build.count_part(cart_stock(), id) - int(Assembly.bill(design).get(id, 0))

## What a cart cannot do without, and the kinds of find that serve.
const NEEDS := {"base": ["base"], "rolls": ["wheel", "skid"], "goes": ["drive"]}

static func need_of(id: String) -> String:
	for need in NEEDS:
		if Build.Catalogue.part(id).get("kind", "") in NEEDS[need]:
			return need
	return ""

## What is still missing before anything at all can be built. A sheet of wrap
## cannot shift a heavy frame, so having one of each is not always enough.
func gaps() -> Array:
	if _gaps_for == inventory:
		return _gaps
	_gaps_for = inventory.duplicate()
	var count := {"base": 0, "rolls": 0, "goes": 0, "": 0}
	for id in inventory:
		count[need_of(id)] += int(inventory[id])
	_gaps = []
	if count.base < 1:
		_gaps.append("base")
	if count.rolls < 3:
		_gaps.append("rolls")
	if count.goes < 1 or (_gaps.is_empty() and suggestion().is_empty()):
		_gaps.append("goes")
	return _gaps

func can_build() -> bool:
	return gaps().is_empty()

## Loads Pip can give away without making a cart impossible.
func spares() -> Array:
	var out: Array = []
	var used := Assembly.bill(design) if built else {}
	for id in inventory:
		if Finds.Catalogue.LASHINGS.get(id, {}).get("reward", false):
			continue
		if id in boat.values() or used.has(id) or (built and design.get("lashing", "") == id):
			continue
		var others := inventory.keys().filter(func(other): return other != id)
		var groups := Finds.groups_of(id)
		if "extra" in groups or "holds" in groups or "ties" in groups or others.any(func(o): return groups.any(func(g): return g in Finds.groups_of(o))):
			out.append(id)
	return out

## Make the design something the inventory can cover: drop what is not here.
func fit_design() -> void:
	if not has(str(design.get("base", ""))):
		var bases := inventory.keys().filter(Finds.is_base)
		design = {} if bases.is_empty() else with_base(design, bases[0])
	if design.is_empty():
		return
	if design.lashing != "thread" and not has(design.lashing):
		design.lashing = "thread"
	var short := Build.missing(design, cart_stock())
	while not short.is_empty():
		var id: String = short.keys()[0]
		var key := ""
		for i in range(design.parts.size()):
			if design.parts[i].id == id:
				key = Assembly.keys(design)[i]
		if key == "":
			break
		design = Assembly.detach(design, key)
		short = Build.missing(design, cart_stock())

## Move everything that will go onto another base.
static func with_base(old: Dictionary, base: String) -> Dictionary:
	var out := Assembly.empty(base, str(old.get("lashing", "thread")))
	for entry in old.get("parts", []):
		var where := str(entry.mount)
		if not Assembly.can_attach(out, entry.id, where):
			var free := Assembly.places_for(out, entry.id).filter(func(m): return m.get_slice("_", 0) == where.get_slice("_", 0))
			if free.is_empty():
				continue
			where = free[0]
		out = Assembly.attach(out, entry.id, where, entry.slide, entry.turn)
	return out

## Juniper's own idea of a cart from what is here. Used by "Ask Juniper".
func suggestion() -> Dictionary:
	return Juniper.lay_out(cart_stock())

## Nearest reachable find that fills a gap; the guarded ones count as farther.
func next_part(from: Vector3) -> Node3D:
	var best: Node3D = null
	var best_cost := INF
	var wanted := gaps()
	for item in pickups:
		var id := str(item.get_meta("part"))
		if need_of(id) not in wanted or not campaign.region_open(int(item.get_meta("land_required"))):
			continue
		# Nobody is sent back to ask again for something they agreed to leave.
		var kept: Array = Places.part(id).get("kept", [])
		if not kept.is_empty() and campaign.flags.get(kept[0]) == kept[1] and not campaign.flags.has("first_race"):
			continue
		var cost := from.distance_to(item.position) + float(Places.part(id).get("trouble", 0.0))
		if cost < best_cost:
			best_cost = cost
			best = item
	return best
