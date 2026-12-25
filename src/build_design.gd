extends RefCounted
## Rules for a modular cart. Each inventory unit is one usable set of parts
## (a button bundle supplies all four wheels). No world/UI dependencies.

const SLOTS := ["chassis", "wheels", "propulsion"]
const STOCK := {
	"chassis": ["Twig", "Leaf", "Matchstick"],
	"wheels": ["Button", "Cap", "Washer"],
	"propulsion": ["Thread", "Seed", "Spring"]
}
## What each part changes, relative to the first cart (twig, button, thread).
## force is the drive's pull: acceleration is force divided by weight, so a
## heavy build is slow away whatever turns its wheels.
const BASE := {"speed": 8.6, "force": 5.0, "handling": 2.5, "weight": 1.0, "durability": 100.0, "traction": 1.0, "stability": 1.0}
const EFFECTS := {
	"Twig": {},
	"Leaf": {"weight": -0.24, "handling": 0.20, "durability": -38.0, "stability": -0.16, "speed": -0.10},
	"Matchstick": {"weight": 0.16, "handling": -0.25, "stability": 0.20, "speed": 0.22, "durability": -10.0},
	"Button": {},
	"Cap": {"weight": 0.14, "traction": 0.16, "handling": 0.15, "speed": -0.22, "durability": 8.0},
	"Washer": {"weight": 0.22, "traction": -0.13, "speed": 0.42, "durability": 22.0, "handling": -0.10},
	"Thread": {},
	"Seed": {"speed": 0.62, "force": -0.9, "handling": -0.28, "stability": -0.10, "durability": -8.0, "weight": 0.04},
	"Spring": {"force": 2.6, "speed": -0.28, "stability": -0.12, "weight": 0.10, "durability": -6.0},
}
## One line each for the workshop card.
const NOTES := {
	"Twig": "Sound and sturdy. Good at nothing in particular, bad at nothing.",
	"Leaf": "Featherlight and eager to turn. Tears easily and gets blown about.",
	"Matchstick": "Rigid and planted at speed. Heavy to turn, and it splinters.",
	"Button": "True-running and light. An honest wheel.",
	"Cap": "The crimped edge bites into mud and moss. Rolls slower.",
	"Washer": "Fast and tough. Skates where the ground is loose.",
	"Thread": "Smooth, steady pull from a wound reel.",
	"Seed": "Highest top speed once the keys are spinning. Slow away.",
	"Spring": "Leaps off the line. Runs out of breath, and hops.",
}

static func defaults() -> Dictionary:
	return {"chassis": "Twig", "wheels": "Button", "propulsion": "Thread"}

static func options(slot: String) -> Array:
	return STOCK.get(slot, []).duplicate()

static func every_design() -> Array[Dictionary]:
	var all: Array[Dictionary] = []
	for chassis in STOCK.chassis:
		for wheels in STOCK.wheels:
			for propulsion in STOCK.propulsion:
				all.append({"chassis": chassis, "wheels": wheels, "propulsion": propulsion})
	return all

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

## Units: speed m/s, acceleration m/s2 from rest, handling is steering response,
## weight relative to the first cart, durability in points of damage, traction
## and stability relative to the first cart. Higher is better except weight,
## which costs acceleration but wins collisions.
static func stats(design: Dictionary) -> Dictionary:
	var sum := BASE.duplicate()
	for slot in SLOTS:
		var effect: Dictionary = EFFECTS.get(str(design.get(slot, "")), {})
		for key in effect:
			sum[key] += effect[key]
	return {
		"speed": sum.speed, "acceleration": sum.force / sum.weight, "handling": sum.handling,
		"weight": sum.weight, "durability": sum.durability, "traction": sum.traction, "stability": sum.stability
	}
