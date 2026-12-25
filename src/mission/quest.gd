extends Node3D
## The mission in hand: parts in the world, what the trolley and the bench
## hold, the design, and which part Pip should look for next.
const Places = preload("res://src/mission/places.gd")
const Build = preload("res://src/build_design.gd")
const Cart = preload("res://src/cart.gd")
const CAPACITY: int = 4
signal changed

var campaign
var started: bool = false
var built: bool = false
var inventory: Dictionary = {}
## Parts still on the trolley. Everything else in the inventory is at the bench.
var cargo: Array = []
var design: Dictionary = Build.defaults()
var pickups: Array[Node3D] = []

static func slot_of(kind: String) -> String:
	for slot in Build.SLOTS:
		if kind in Build.options(slot):
			return slot
	return ""

func setup(saved_campaign) -> void:
	campaign = saved_campaign
	var saved: Dictionary = campaign.mission
	started = bool(saved.get("started", false))
	built = bool(saved.get("built", false))
	var owned: Variant = saved.get("inventory", {})
	if owned is Dictionary:
		for kind in owned:
			if slot_of(str(kind)) != "" and Build.count_part(owned, str(kind)) > 0:
				inventory[str(kind)] = Build.count_part(owned, str(kind))
	var carried: Variant = saved.get("cargo", [])
	if carried is Array:
		for kind in carried:
			if has(str(kind)):
				cargo.append(str(kind))
	var plan: Variant = saved.get("design", {})
	if plan is Dictionary and Build.validate(plan, inventory):
		design = plan.duplicate()
	elif built:
		built = false
	restock()

func store() -> void:
	campaign.mission = {"started": started, "built": built, "inventory": inventory.duplicate(), "cargo": cargo.duplicate(), "design": design.duplicate()}

## Put out every part Pip does not own. Kinds the workshop cannot use yet are skipped.
func restock() -> void:
	for entry in Places.PARTS:
		if slot_of(entry.kind) != "" and not has(entry.kind) and pickup(entry.kind) == null:
			place(entry.kind, entry.at)

func place(kind: String, at: Vector3) -> Node3D:
	var item: Node3D = Cart.create_pickup(kind)
	add_child(item)
	item.position = at
	item.rotation.y = fmod(at.x * 1.7, TAU)
	item.set_meta("part", kind)
	item.set_meta("land_required", int(Places.part(kind).get("land", 1)))
	pickups.append(item)
	return item

func pickup(kind: String) -> Node3D:
	for item in pickups:
		if item.get_meta("part") == kind:
			return item
	return null

func has(kind: String) -> bool:
	return Build.count_part(inventory, kind) > 0

func add(kind: String) -> void:
	inventory[kind] = Build.count_part(inventory, kind) + 1
	cargo.append(kind)
	changed.emit()

func remove(kind: String) -> void:
	inventory.erase(kind)
	cargo.erase(kind)
	if design.values().has(kind):
		built = false
	changed.emit()

func unload() -> void:
	cargo.clear()
	changed.emit()

func can_build() -> bool:
	return missing_slots().is_empty()

func missing_slots() -> Array:
	return Build.SLOTS.filter(func(slot): return not Build.options(slot).any(has))

## Parts Pip can give away without making a cart impossible.
func spares() -> Array:
	var result: Array = []
	for kind in inventory:
		if not has(kind) or (built and design.values().has(kind)):
			continue
		for other in Build.options(slot_of(kind)):
			if other == kind:
				continue
			var item := pickup(str(other))
			if has(str(other)) or (item != null and campaign.region_open(int(item.get_meta("land_required")))):
				result.append(kind)
				break
	return result

## Fill any slot whose chosen part is not here with one that is.
func fit_design() -> void:
	for slot in Build.SLOTS:
		if not has(str(design[slot])):
			for option in Build.options(slot):
				if has(str(option)):
					design[slot] = option
					break

func cycle(slot_index: int, direction: int = 1) -> bool:
	var slot: String = Build.SLOTS[slot_index]
	var options: Array = Build.options(slot)
	var index := options.find(design[slot])
	for n in range(1, options.size()):
		var option = options[posmod(index + n * direction, options.size())]
		if has(str(option)):
			design[slot] = option
			return true
	return false

## Nearest reachable part that fills a gap; the guarded ones count as farther.
func next_part(from: Vector3) -> Node3D:
	var best: Node3D = null
	var best_cost := INF
	var gaps := missing_slots()
	for item in pickups:
		var kind := str(item.get_meta("part"))
		if slot_of(kind) not in gaps or not campaign.region_open(int(item.get_meta("land_required"))):
			continue
		var cost := from.distance_to(item.position) + (25.0 if kind in ["Spring", "Washer", "Leaf"] else 0.0)
		if cost < best_cost:
			best_cost = cost
			best = item
	return best
