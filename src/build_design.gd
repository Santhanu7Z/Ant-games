extends RefCounted
## Rules for a modular cart. Each inventory unit is one usable set of parts
## (a button bundle supplies all four wheels). No world/UI dependencies.

const SLOTS := ["chassis", "wheels", "propulsion"]
const STOCK := {
	"chassis": ["Twig", "Leaf"],
	"wheels": ["Button", "Cap"],
	"propulsion": ["Thread", "Seed"]
}

static func defaults() -> Dictionary:
	return {"chassis": "Twig", "wheels": "Button", "propulsion": "Thread"}

static func options(slot: String) -> Array:
	return STOCK.get(slot, []).duplicate()

static func count_part(inventory: Dictionary, kind: String) -> int:
	var quantity: Variant = inventory.get(kind, 0)
	if quantity is bool:
		return 1 if quantity else 0
	if quantity is int or quantity is float:
		return maxi(0, int(quantity))
	return 0

static func validate(design: Dictionary, inventory: Dictionary) -> bool:
	var requirements: Dictionary = {}
	for slot in SLOTS:
		var kind: String = str(design.get(slot, ""))
		if not STOCK[slot].has(kind):
			return false
		requirements[kind] = int(requirements.get(kind, 0)) + 1
	for kind in requirements:
		if count_part(inventory, str(kind)) < int(requirements[kind]):
			return false
	return true

static func stats(design: Dictionary) -> Dictionary:
	# Units: projected engine speed in metres/second, steering radians/sec,
	# abstract mass and acceleration in metres/second squared.
	var mass: float = 0.88
	var speed: float = 8.0
	var handling: float = 2.5
	var acceleration: float = 4.2
	if design.get("chassis") == "Leaf":
		mass -= 0.25
		speed += 0.45
		handling -= 0.22
		acceleration += 0.55
	if design.get("wheels") == "Cap":
		mass += 0.30
		speed += 0.65
		handling += 0.48
		acceleration -= 0.35
	if design.get("propulsion") == "Seed":
		mass += 0.12
		speed += 1.45
		handling -= 0.30
		acceleration += 0.65
	return {
		"speed": speed, "handling": handling, "weight": mass,
		"acceleration": acceleration
	}
