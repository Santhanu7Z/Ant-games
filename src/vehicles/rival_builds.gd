extends RefCounted
## What each rival has built, and from what. In character first, then balanced.
const Assembly = preload("res://src/vehicles/assembly.gd")
const BUILDS := {
	# A fortress: heavy, armoured, clockwork, hard to shift.
	"onyx": {"base": "match_frame", "lashing": "twist_tie", "wheels": {"axle_fl": "tube_cap", "axle_fr": "tube_cap", "axle_rl": "tube_cap", "axle_rr": "tube_cap"},
		"parts": [["bottle_cap", "nose"], ["windup_motor", "deck_rear"], ["coin", "side_l"], ["coin", "side_r"]]},
	# Low, stripped, fat tyres and a pencil for a lance.
	"ember": {"base": "tin_lid", "lashing": "thread", "wheels": {"axle_fl": "toy_wheel", "axle_fr": "toy_wheel", "axle_rl": "toy_wheel", "axle_rr": "toy_wheel"},
		"parts": [["windup_motor", "deck_rear"], ["pencil", "nose"]]},
	# Three wheels, one sheet of wrap, no plan.
	"mint": {"base": "spoon", "lashing": "rubber_band", "wheels": {"axle_rl": "button", "axle_rr": "button", "axle_nose": "button"},
		"parts": [["cocktail_stick", "mast"], ["wrap_sail", "cocktail_stick/top"], ["band_drive", "deck_rear"], ["feather", "tail"]]},
	# Elegant and quiet: a leaf, a thread reel, a feather to keep it straight.
	"vale": {"base": "leaf_hull", "lashing": "spider_silk", "wheels": {"axle_fl": "button", "axle_fr": "button", "axle_rl": "button", "axle_rr": "button"},
		"parts": [["thread_reel", "deck_rear"], ["feather", "tail"]]},
}
const COLOURS := {"onyx": "#e9dcc0", "ember": "#d2452a", "mint": "#58d39b", "vale": "#e39a2d"}

static func design(role: String) -> Dictionary:
	var build: Dictionary = BUILDS[role]
	var out := Assembly.empty(build.base, build.lashing)
	for mount in build.wheels:
		out = Assembly.attach(out, build.wheels[mount], mount)
	for part in build.parts:
		out = Assembly.attach(out, part[0], part[1])
	return out
