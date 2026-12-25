extends RefCounted
## Where things and people are, as data. Positions are world metres.

const HOME := Vector3(0, 0, 1.5)
const BENCH := Vector3(8, 0, -5)
const GRID := Vector3(18, 0, -8)
## Where Pip stands to face the rivals, before and after a race.
const GRID_SIDE := Vector3(14.9, 0, -7.0)

## scene: a conversation decides who gets the part, until `settled` holds.
## land: plots needed first.
## find: what Pip says on picking it up.
const PARTS := [
	{"kind": "Twig", "at": Vector3(-9, 0, -14), "scene": "tansy", "settled": "tansy", "find": "Light as a bone, and straight."},
	{"kind": "Button", "at": Vector3(11, 0, -14), "scene": "mint", "settled": "mint_met", "find": "Four buttons. All different. They'll roll."},
	{"kind": "Thread", "at": Vector3(-3, 0, -26), "scene": "lisle", "settled": "thread_price", "find": "Weaver silk. It hums if you pull it."},
	{"kind": "Leaf", "at": Vector3(-15, 0, -26), "find": "Broad, dry and light. Juniper will want to hug it."},
	{"kind": "Cap", "at": Vector3(4.2, 0, -28), "scene": "rue", "settled": "rue=home", "find": "Bottle caps. Good teeth on them."},
	{"kind": "Matchstick", "at": Vector3(-1.2, 0, -32.6), "scene": "match", "settled": "match", "find": "Heavy. I'll keep the red end away from Cinder."},
	{"kind": "Washer", "at": Vector3(18.5, 0, -30.6), "find": "Got them. Quietly, now. Quietly."},
	{"kind": "Spring", "at": Vector3(35.4, 0, -15.4), "find": "It's bouncing. Why is it bouncing? Go, go."},
	{"kind": "Seed", "at": Vector3(42, 0, -15), "land": 4, "find": "Winged seeds! They want to leave without me."},
]

## when: conditions for being here at all.
const PEOPLE := [
	{"id": "juniper", "role": "juniper", "at": Vector3(2, 0, -5), "scene": "juniper", "prompt": "Talk to Juniper"},
	{"id": "moss", "role": "moss", "at": Vector3(-4, 0, -10), "scene": "moss", "prompt": "Talk to Moss"},
	{"id": "tansy", "role": "worker_leafcutter", "at": Vector3(-10.5, 0, -14.9), "scene": "tansy", "prompt": "Talk to the worker by the twigs"},
	{"id": "rue", "role": "worker_leafcutter", "at": Vector3(5.6, 0, -28.6), "scene": "rue", "prompt": "Talk to the worker under the caps"},
	{"id": "mint", "role": "mint", "at": Vector3(11.8, 0, -15.3), "scene": "mint", "prompt": "Talk to the trap-jaw", "when": ["!built"]},
	{"id": "lisle", "role": "soldier_weaver", "at": Vector3(-4.4, 0, -27.1), "scene": "lisle", "prompt": "Talk to the weaver"},
	{"id": "knot", "role": "soldier_carpenter", "at": Vector3(-2.9, 0, -33.2), "scene": "match", "prompt": "Step into the argument"},
	{"id": "cinder", "role": "soldier_fire", "at": Vector3(0.5, 0, -33.3), "scene": "match", "prompt": "Step into the argument"},
	{"id": "thistle", "role": "elder", "at": Vector3(16.9, 0, -9.9), "scene": "thistle", "prompt": "Talk to Elder Thistle"},
]

## The rival leaders gather on the grid once Pip has a cart.
const GRID_LINE := [
	{"id": "ember", "role": "ember", "at": Vector3(17.9, 0, -8.0)},
	{"id": "onyx", "role": "onyx", "at": Vector3(19.4, 0, -9.7)},
	{"id": "vale", "role": "vale", "at": Vector3(18.9, 0, -5.9)},
	{"id": "mint", "role": "mint", "at": Vector3(16.9, 0, -5.4)},
]
const JUNIPER_AT_GRID := Vector3(13.9, 0, -8.6)

const PATROL_ROUTE := [Vector3(-14, 0, -15.5), Vector3(-14.2, 0, -24.5), Vector3(-9.0, 0, -26.2), Vector3(-14.2, 0, -24.5)]
## The ground the carpenters call theirs: they only challenge ants inside it.
const PATROL_GROUND := Rect2(-21, -31, 11.2, 13.5)
const PATROL_EXIT := Vector3(-8.2, 0, -13.2)

const HAZARDS := [
	{"species": &"scorpion", "at": Vector3(45, 0, -18)},
	{"species": &"spider", "at": Vector3(22, 0, -35.5)},
	{"species": &"centipede", "at": Vector3(-26, 0, 14)},
]
const PEG := Vector3(-22.5, 0, 9.5)

const SPEAKERS := {
	"pip": {"name": "Pip", "colony": "leafcutter"},
	"juniper": {"name": "Juniper", "colony": "leafcutter"},
	"moss": {"name": "Moss", "colony": "leafcutter"},
	"thistle": {"name": "Elder Thistle", "colony": "leafcutter"},
	"tansy": {"name": "Tansy", "colony": "leafcutter"},
	"rue": {"name": "Rue", "colony": "leafcutter"},
	"ember": {"name": "Ember", "colony": "fire"},
	"cinder": {"name": "Cinder", "colony": "fire"},
	"onyx": {"name": "Onyx", "colony": "carpenter"},
	"burl": {"name": "Sergeant Burl", "colony": "carpenter"},
	"knot": {"name": "Knot", "colony": "carpenter"},
	"vale": {"name": "Vale", "colony": "weaver"},
	"lisle": {"name": "Lisle", "colony": "weaver"},
	"mint": {"name": "Mint", "colony": "trapjaw"},
}

## Trail junctions and the walks between them, for the scent trail.
const NODES := [
	Vector2(0, 1.5), Vector2(0, -5), Vector2(0, -13), Vector2(0, -26), Vector2(-0.5, -31.5),
	Vector2(-9, -13), Vector2(-14, -13.5), Vector2(-14.2, -25), Vector2(-8, -26), Vector2(4, -26.5),
	Vector2(7.5, -7.5), Vector2(14.5, -7), Vector2(10, -13), Vector2(25, -7.5), Vector2(31, -15),
	Vector2(42, -15), Vector2(11, -31), Vector2(-7, 4), Vector2(-16, 8), Vector2(-4, -13)
]
const LINKS := [
	[0, 1], [1, 2], [2, 3], [3, 4], [2, 19], [19, 5], [5, 6], [6, 7], [7, 8], [8, 3], [3, 9], [1, 10],
	[10, 11], [2, 12], [10, 12], [11, 13], [13, 14], [14, 15], [9, 16], [0, 17], [17, 18], [11, 12]
]

static func part(kind: String) -> Dictionary:
	for entry in PARTS:
		if entry.kind == kind:
			return entry
	return {}
