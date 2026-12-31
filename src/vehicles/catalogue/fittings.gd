extends RefCounted
## Structure, extras, coatings, lashings, and pairs of parts that react.
const PARTS := {
	"cork_guard": {"name": "Cork crumple bar", "set": 2, "place": "picnic", "mass": 0.05, "strength": 44.0,
		"note": "Crushes on a nose hit. Mind your flanks.",
		"as": {"nose": {"role": "bumper", "cushion": 0.35, "drag": 0.0016}}},
	"reed_brake": {"name": "Bristle brake", "set": 2, "place": "patio", "mass": 0.035, "strength": 30.0,
		"note": "Pull the brake to pinch the rear wheels with stiff broom fibres. Drift as usual.",
		"as": {"tail": {"role": "brake", "bristles": 0.38, "drag": 0.0007}}},
	"zip_ratchet": {"name": "Zip-tie ratchet", "set": 2, "place": "shed", "mass": 0.025, "strength": 34.0,
		"note": "Clicks into low gear uphill under power. Costs a little drag on the flat.",
		"as": {"deck": {"role": "ratchet", "clutch": 0.45, "drag": 0.0010}}},
	"cocktail_stick": {"name": "Cocktail stick", "set": 1, "place": "picnic", "mass": 0.030, "strength": 30.0,
		"note": "A tall, thin mast. Sails like the height. Sticks like this do not like being hit.",
		"as": {
			"mast": {"role": "mast", "drag": 0.0005, "com": Vector3(0, 1.9, 0), "mounts": {"top": ["top", Vector3(0, 3.9, 0)], "half": ["top", Vector3(0, 2.7, 0)]}},
			"deck": {"role": "mast", "drag": 0.0005, "com": Vector3(0, 1.9, 0), "mounts": {"top": ["top", Vector3(0, 3.9, 0)], "half": ["top", Vector3(0, 2.7, 0)]}},
			"nose": {"role": "ram", "ram": 0.5, "drag": 0.0002, "com": Vector3(0, 0, -1.4)}}},
	"pencil": {"name": "Pencil stub", "set": 1, "place": "patio", "mass": 0.075, "strength": 38.0,
		"note": "Upright, a mast to fly things from. Pointing forwards, a lance.",
		"as": {
			"mast": {"role": "mast", "drag": 0.0010, "com": Vector3(0, 1.5, 0), "mounts": {"top": ["top", Vector3(0, 3.0, 0)], "half": ["top", Vector3(0, 2.1, 0)]}},
			"deck": {"role": "mast", "drag": 0.0010, "com": Vector3(0, 1.5, 0), "mounts": {"top": ["top", Vector3(0, 3.0, 0)], "half": ["top", Vector3(0, 2.1, 0)]}},
			"nose": {"role": "ram", "ram": 1.0, "drag": 0.0004, "com": Vector3(0, 0, -1.0)}}},
	"toy_brick": {"name": "Toy brick", "set": 1, "place": "toys", "mass": 0.12, "com": Vector3(0, 0.33, 0), "strength": 70.0,
		"note": "A second storey. Sit on it, stack things on it, or hide behind it.",
		"as": {
			"seat": {"role": "platform", "drag": 0.0026, "seat": true, "mounts": {"seat": ["seat", Vector3(0, 0.66, 0)], "mast": ["mast", Vector3(0, 0.66, -0.5)]}},
			"deck": {"role": "platform", "drag": 0.0022, "mounts": {"deck": ["deck", Vector3(0, 0.66, 0)], "mast": ["mast", Vector3(0, 0.66, -0.42)]}},
			"nose": {"role": "bumper", "armour": 22.0, "drag": 0.0034}}},
	"feather": {"name": "Feather", "set": 1, "place": "trees", "mass": 0.020, "com": Vector3(0, 1.5, 0), "strength": 18.0,
		"note": "At the tail it keeps the back end behind you. Up a mast it is a small, honest sail.",
		"as": {
			"tail": {"role": "fin", "steady": 0.34, "drag": 0.0006}, "deck": {"role": "fin", "steady": 0.18, "drag": 0.0008},
			"mast": {"role": "sail", "sail": 0.30, "steady": 0.06, "centre": Vector3(0, 1.8, 0), "drag": 0.0006}, "top": {"role": "sail", "sail": 0.38, "steady": 0.08, "centre": Vector3(0, 1.7, 0), "drag": 0.0006}}},
	"honey": {"name": "Dab of honey", "set": 1, "place": "insects", "mass": 0.020, "strength": 200.0,
		"note": "Smeared on a wheel it grips, and it slows. Smeared on anything else it holds it down.",
		"as": {"coat": {"role": "coating", "grip": 0.26, "bite": 0.18, "roll": 0.30, "hold": 1.5}}},
	"burr": {"name": "Burr", "set": 1, "place": "trees", "mass": 0.030, "com": Vector3(0, 0, -0.15), "strength": 26.0,
		"note": "Hooks bite moss and mud. Worn on the front, other carts regret the contact.",
		"as": {"coat": {"role": "coating", "grip": -0.04, "bite": 0.55, "roll": 0.16, "hold": 1.0}, "nose": {"role": "ram", "ram": 0.6, "snag": 1.0, "drag": 0.0014}, "side": {"role": "ram", "ram": 0.3, "snag": 1.0, "drag": 0.0010}}},
}
## firm: how well parts hold on. spring: how much of a bump it swallows.
const LASHINGS := {
	"scout_braid": {"name": "Scout braid", "reward": true, "model": "spider_silk", "set": 2, "place": "Moss", "firm": 1.06, "spring": 0.58, "mass": -0.01, "note": "Moss's silk braid softens rough landings."},
	"dock_wrap": {"name": "Dock wrap", "reward": true, "model": "twist_tie", "set": 2, "place": "Dock", "firm": 1.22, "spring": 0.08, "mass": 0.05, "note": "Dock's double wrap holds tight under impact."},
	"thread": {"name": "Thread", "set": 1, "place": "patio", "firm": 1.00, "spring": 0.10, "mass": 0.0, "note": "Tight and exact."},
	"rubber_band": {"name": "Rubber band", "set": 1, "place": "patio", "firm": 0.86, "spring": 0.62, "mass": 0.01, "note": "Bounces over roots and wanders in the corners."},
	"gum": {"name": "Chewing gum", "set": 2, "place": "picnic", "firm": 1.25, "spring": 0.32, "mass": 0.07, "note": "Nothing falls off. It weighs what gum weighs."},
	"twist_tie": {"name": "Twist tie", "set": 2, "place": "shed", "firm": 1.10, "spring": 0.02, "mass": 0.03, "note": "Stiff wire. Every bump comes straight through."},
	"spider_silk": {"name": "Spider silk", "set": 2, "place": "insects", "firm": 1.12, "spring": 0.40, "mass": -0.02, "note": "Light, strong and hard to come by."},
}
## Pairs that do something together. "on": b is mounted on a. "near": both on
## the vehicle, no further apart than this. add: goes onto the statistics.
const REACTIONS := [
	{"id": "spring_back", "title": "Spring back", "a": "cork_guard", "b": "pen_spring", "near": 3.0, "add": {"cushion": 0.20}, "note": "The spring takes a second bite out of nose impacts."},
	{"id": "click_pull", "title": "Click and climb", "a": "zip_ratchet", "b": "band_drive", "near": 3.0, "add": {"clutch": 0.25}, "note": "The pawl holds each twist between pulls on a climb."},
	{"id": "gale_rig", "title": "Two sails, one mast", "a": "wrap_sail", "b": "feather", "near": 2.1, "add": {"sail_bonus": 0.18}, "note": "The feather smooths the air for the wrap. Both pull harder."},
	{"id": "catapult_seat", "title": "Double twist", "a": "band_drive", "b": "pen_spring", "near": 1.8, "add": {"force": 1.6}, "note": "The band loads the spring. Hold on."},
	{"id": "lance", "title": "Weighted lance", "a": "pencil", "b": "coin", "near": 2.8, "nose": true, "add": {"ram": 0.6}, "note": "A lance with a penny behind it moves other people."},
	{"id": "sticky_burr", "title": "Burr in honey", "a": "burr", "b": "honey", "near": 13.5, "add": {"bite": 0.10}, "note": "Honey keeps the hooks from tearing out."},
	{"id": "flywheel", "title": "Penny flywheel", "a": "windup_motor", "b": "coin", "near": 1.1, "deck": true, "add": {"force": -0.5, "cut": 1.1}, "note": "Slower to wind up and slower to run down."},
]
