extends RefCounted
## Where things and people are, as data. Positions are in units of 1 cm (docs/SCALE.md).

## Arrival from the oak along the supply road, outside the working apron.
const HOME := Vector3(0.85, 0, 7.0)
const BENCH := Vector3(8, 0, -5)
const GRID := Vector3(20, 0, -9.5)
## An old soldier of Pip's father, on the path by the camp.
const DOCK := Vector3(-5.2, 0, -3.4)
## The evenings at the bench: Pip and Juniper, and who joins them.
const EVENING := {"pip": Vector3(4.6, 0, -1.4), "juniper": Vector3(6.6, 0, -2.0), "moss": Vector3(5.9, 0, 0.6), "dock": Vector3(7.4, 0, -0.4)}
const LANTERN := Vector3(6.2, 2.6, -3.0)
## Where Pip stands to face the rivals, before and after a race.
const GRID_SIDE := Vector3(16.9, 0, -8.5)

## id: a find in the vehicle catalogue. count: how many lie together as one load.
## scene: a conversation decides who gets it, until `settled` holds.
## land: plots needed first. trouble: extra paces the guide counts for danger.
## find: what Pip says on picking it up.
const PARTS := [
	{"id": "willow_shell", "land": 3, "at": Vector3(-20, 0, -11), "find": "A whole curl of bark. Room for two."},
	{"id": "iris_fold", "land": 3, "at": Vector3(-47, 0, -24), "find": "Pinch the ends and it floats."},
	{"id": "rush_mat", "land": 3, "at": Vector3(-19, 0, 22), "find": "Hollow stems. Tiny air tanks."},
	{"id": "seed_skeg", "land": 3, "at": Vector3(40, 0, 14), "find": "A tail to cut the current."},
	{"id": "rush_float", "land": 3, "at": Vector3(-68, 0, -57), "find": "A life jacket for the bow."},
	{"id": "quill_foil", "land": 3, "at": Vector3(62, 0, -32), "find": "This feather wants another go at flying."},
	# Supply road and story exchanges
	{"id": "twig_frame", "at": Vector3(-9, 0, -14), "scene": "tansy", "settled": "tansy", "find": "That's straight enough for a frame."},
	{"id": "button", "count": 4, "at": Vector3(15.2, 0, -16.2), "scene": "mint", "settled": "mint_met", "find": "Four buttons. They'll roll."},
	{"id": "band_drive", "at": Vector3(2.8, 0, -17.4), "find": "I can wind this up, and it'll push the cart."},
	{"id": "wrap_sail", "at": Vector3(-3, 0, -26), "scene": "lisle", "settled": "thread_price", "find": "Plastic wrap. It'll make a good sail."},
	{"id": "match_frame", "at": Vector3(-1.2, 0, -32.6), "scene": "match", "settled": "match", "find": "That's heavy, but it'll make a strong frame."},
	{"id": "bottle_cap", "kept": ["rue", "stay"], "at": Vector3(4.2, 0, -28), "scene": "rue", "settled": "rue=home", "find": "It's bigger than the trolley."},
	{"id": "spoon", "at": Vector3(-15, 0, -26), "trouble": 25.0, "find": "I could sit in this."},
	{"id": "rubber_band", "at": Vector3(-12, 0, 36), "find": "It's stretchy. Juniper can tie things on with it."},
	# Pond reeds, spider web and the long path to the oak
	{"id": "leaf_hull", "at": Vector3(-36, 0, -18), "find": "It's a boat. Unless I put wheels on it."},
	{"id": "feather", "at": Vector3(-28, 0, -30), "find": "A feather. It's bigger than I am."},
	{"id": "spider_silk", "at": Vector3(21, 0, -40), "find": "I'll leave the spider an IOU."},
	{"id": "burr", "at": Vector3(-104, 0, -64), "find": "Ow! This burr has sharp hooks."},
	{"id": "honey", "count": 2, "at": Vector3(-218, 0, -190), "find": "Honey. It's sticky, so it could help the wheels grip."},
	{"id": "thread_reel", "at": Vector3(-259, 0, -32), "find": "Someone unrolled a whole road behind them."},
	# East trail, hill and lost toys beyond the flower bed
	{"id": "windup_motor", "at": Vector3(37.4, 0, -15.2), "trouble": 30.0, "find": "Got it. Where's the scorpion?"},
	{"id": "seed_propeller", "at": Vector3(61, 0, -18), "land": 4, "find": "A winged seed. I'll have to hold it down."},
	{"id": "toy_wheel", "count": 4, "at": Vector3(28, 0, 12), "find": "Real rubber. They don't slip at all."},
	{"id": "toy_brick", "at": Vector3(210, 0, 120), "find": "It's hollow underneath."},
	{"id": "reed_brake", "at": Vector3(279, 0, 242), "find": "The broom broke. Now I can brake."},
	{"id": "tube_cap", "count": 4, "at": Vector3(260, 0, -16), "find": "Four tube caps. They'll make good wheels."},
	{"id": "twist_tie", "at": Vector3(282, 0, -248), "find": "This must have held up a very small tree."},
	# Picnic trail and south brick border
	{"id": "cocktail_stick", "at": Vector3(-82, 0, 106), "trouble": 25.0, "find": "It's sharp at both ends."},
	{"id": "gum", "at": Vector3(-271, 0, 246), "find": "I hope the owner is done with this."},
	{"id": "cork_guard", "at": Vector3(-166, 0, 211), "find": "A crash helmet for the cart!"},
	{"id": "tin_lid", "at": Vector3(-42, 0, 280), "trouble": 12.0, "find": "It's flat. I'll have to drag it."},
	{"id": "coin", "count": 2, "at": Vector3(108, 0, 361), "find": "Two pennies. They're heavy, but they'll roll."},
	# Patio paving, garage step and north edging
	{"id": "paperclip", "count": 2, "at": Vector3(-24, 0, -76), "find": "It bends, if I stand on it."},
	{"id": "washer", "count": 4, "at": Vector3(34, 0, -50), "trouble": 25.0, "find": "Four washers. That garage door must be getting loose."},
	{"id": "pencil", "at": Vector3(-82, 0, -355), "find": "That's tall. It'd hold something up."},
	{"id": "pen_spring", "at": Vector3(81, 0, -356), "find": "The rest of the pen went that way."},
	{"id": "zip_ratchet", "at": Vector3(189, 0, -274), "find": "One tooth and it never lets go."},
]

## when: conditions for being here at all.
const PEOPLE := [
	{"id": "juniper", "role": "juniper", "at": Vector3(2, 0, -5), "scene": "juniper", "prompt": "Talk to Juniper"},
	{"id": "moss", "role": "moss", "at": Vector3(-4, 0, -10), "scene": "moss", "prompt": "Talk to Moss"},
	{"id": "tansy", "role": "worker_leafcutter", "at": Vector3(-10.5, 0, -14.9), "scene": "tansy", "prompt": "Talk to the worker by the twigs"},
	{"id": "rue", "role": "worker_leafcutter", "at": Vector3(5.6, 0, -28.6), "scene": "rue", "prompt": "Talk to the worker under the bottle cap"},
	{"id": "mint", "role": "mint", "at": Vector3(14, 0, -17), "scene": "mint", "prompt": "Talk to the trap-jaw", "when": ["!built"]},
	{"id": "lisle", "role": "soldier_weaver", "at": Vector3(-4.4, 0, -27.1), "scene": "lisle", "prompt": "Talk to the weaver"},
	{"id": "knot", "role": "soldier_carpenter", "at": Vector3(-2.9, 0, -33.2), "scene": "match", "prompt": "Step into the argument"},
	{"id": "cinder", "role": "soldier_fire", "at": Vector3(0.5, 0, -33.3), "scene": "match", "prompt": "Step into the argument"},
	{"id": "dock", "role": "worker_leafcutter", "at": DOCK, "scene": "dock", "prompt": "Talk to Dock"},
	{"id": "thistle", "role": "elder", "at": Vector3(16.6, 0, -4.9), "scene": "thistle", "prompt": "Talk to Elder Thistle"},
]

## The rival leaders gather on the grid once Pip has a cart.
const GRID_LINE := [
	{"id": "ember", "role": "ember", "at": Vector3(19.9, 0, -9.5)},
	{"id": "onyx", "role": "onyx", "at": Vector3(21.4, 0, -11.2)},
	{"id": "vale", "role": "vale", "at": Vector3(20.9, 0, -7.4)},
	{"id": "mint", "role": "mint", "at": Vector3(18.9, 0, -6.9)},
	# Leads the carpenters once Onyx is dead, and does not drive.
	{"id": "burl", "role": "burl", "at": Vector3(21.4, 0, -11.2), "when": ["onyx_dead"]},
]
const JUNIPER_AT_GRID := Vector3(14.6, 0, -5.3)

const PATROL_ROUTE := [Vector3(-14, 0, -15.5), Vector3(-14.2, 0, -24.5), Vector3(-9.0, 0, -26.2), Vector3(-14.2, 0, -24.5)]
## The ground the carpenters call theirs: they only challenge ants inside it.
const PATROL_GROUND := Rect2(-21, -31, 11.2, 13.5)
const PATROL_EXIT := Vector3(-8.2, 0, -13.2)

const HAZARDS := [
	{"species": &"scorpion", "at": Vector3(45, 0, -18)},
	{"species": &"spider", "at": Vector3(26.5, 0, -35.8)},
	{"species": &"centipede", "at": Vector3(-26, 0, 14)},
]
const PEG := Vector3(-22.5, 0, 9.5)

const SPEAKERS := {
	"host_leafcutter": {"name": "Sorrel", "colony": "leafcutter"},
	"host_weaver": {"name": "Twill", "colony": "weaver"},
	"host_carpenter": {"name": "Shim", "colony": "carpenter"},
	"host_fire": {"name": "Flint", "colony": "fire"},
	"host_trapjaw": {"name": "Latch", "colony": "trapjaw"},
	"ezra": {"name": "Ezra", "colony": ""},
	"host_bee": {"name": "Wax Window", "colony": ""},
	"pip": {"name": "Pip", "colony": "leafcutter"},
	"juniper": {"name": "Juniper", "colony": "leafcutter"},
	"moss": {"name": "Moss", "colony": "leafcutter"},
	"thistle": {"name": "Elder Thistle", "colony": ""},
	"tansy": {"name": "Tansy", "colony": "leafcutter"},
	"dock": {"name": "Dock", "colony": "leafcutter"},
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

## The woven back wall of the workshop, from end to end.
const WALL := [Vector2(4.6, -7.15), Vector2(11.2, -7.15)]
## The stump and salvage closing its far side.
const CORNER := [Vector2(10.3, -7.15), Vector2(11.2, -5.4)]
## The back edge of the bench: whoever steps behind it walks out the way he came.
const BENCH_BACK := [Vector2(6.4, -5.6), Vector2(10.4, -5.6)]

## Trail junctions and the walks between them, for the scent trail.
const NODES := [
	Vector2(0, 1.5), Vector2(0, -5), Vector2(0, -13), Vector2(0, -26), Vector2(-0.5, -31.5),
	Vector2(-9, -13), Vector2(-14, -13.5), Vector2(-14.2, -25), Vector2(-8, -26), Vector2(4, -26.5),
	Vector2(7.5, -8.8), Vector2(14.5, -7), Vector2(10, -13), Vector2(25, -7.5), Vector2(31, -15),
	Vector2(42, -15), Vector2(11, -31), Vector2(-7, 4), Vector2(-16, 8), Vector2(-4, -13), Vector2(29.5, 7), Vector2(-2.2, -41), Vector2(21, -35),
	Vector2(8, -2.6), Vector2(3.6, -2.0), Vector2(12.5, -3.0), Vector2(12.6, -5.0),  # round the open side of the workshop
	Vector2(5.0, -6.2)   # out from behind the bench
]
const LINKS := [
	[0, 1], [1, 2], [2, 3], [3, 4], [2, 19], [19, 5], [5, 6], [6, 7], [7, 8], [8, 3], [3, 9], [1, 10],
	[10, 11], [2, 12], [10, 12], [11, 13], [13, 14], [14, 15], [9, 16], [0, 17], [17, 18], [11, 12], [13, 20], [4, 21], [16, 22], [1, 24], [24, 23], [23, 25], [25, 26], [26, 11], [27, 24]
]

static func part(id: String) -> Dictionary:
	for entry in PARTS:
		if entry.id == id:
			return entry
	return {}
