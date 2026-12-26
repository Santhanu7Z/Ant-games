extends RefCounted
## Bases. Lengths in centimetres (docs/SCALE.md). Origin: middle of the vehicle at axle height; -Z is forward.
## mounts: id -> [type, position]. Wheels go on "axle" mounts: their x sign
## says which side they are on, x = 0 is a wheel in a central fork, in front or behind. A third number
## is the biggest wheel radius there is room for.
const PARTS := {
	"spoon": {"name": "Snapped taster spoon", "set": 1, "place": "picnic", "mass": 0.24, "size": Vector3(1.95, 0.75, 4.95), "com": Vector3(0, 0.33, 0.225), "drag": 0.0060, "strength": 62.0, "flex": 0.25,
		"note": "An ice cream spoon, snapped off short. The bowl is a seat and the handle makes a long, bendy nose.",
		"mounts": {
			"axle_rl": ["axle", Vector3(-1.08, 0, 1.17)], "axle_rr": ["axle", Vector3(1.08, 0, 1.17)],
			"axle_fl": ["axle", Vector3(-0.69, 0, -1.56)], "axle_fr": ["axle", Vector3(0.69, 0, -1.56)],
			"axle_nose": ["axle", Vector3(0, 0, -2.49), 0.64],
			"axle_ml": ["axle", Vector3(-0.93, 0, -0.3)], "axle_mr": ["axle", Vector3(0.93, 0, -0.3)],
			"seat": ["seat", Vector3(0, 0.255, 0.75)], "deck_front": ["deck", Vector3(0, 0.465, -1.2)], "deck_rear": ["deck", Vector3(0, 0.80, 1.72)],
			"mast": ["mast", Vector3(0, 0.54, -0.66)], "nose": ["nose", Vector3(0, 0.405, -2.13)], "tail": ["tail", Vector3(0, 0.69, 2.10)],
			"side_l": ["side", Vector3(-0.99, 0.63, 0.675)], "side_r": ["side", Vector3(0.99, 0.63, 0.675)]}},
	"twig_frame": {"name": "Twig frame", "set": 1, "place": "trees", "mass": 0.36, "size": Vector3(2.175, 1.2, 3.225), "com": Vector3(0, 0.36, 0), "drag": 0.0105, "strength": 78.0, "flex": 0.05,
		"note": "Juniper's own pattern. Heavy, square and hard to kill.",
		"mounts": {
			"axle_fl": ["axle", Vector3(-1.163, 0, -0.99)], "axle_fr": ["axle", Vector3(1.163, 0, -0.99)],
			"axle_rl": ["axle", Vector3(-1.163, 0, 0.99)], "axle_rr": ["axle", Vector3(1.163, 0, 0.99)],
			"axle_tail": ["axle", Vector3(0, 0, 3.45)], "axle_ml": ["axle", Vector3(-1.163, 0, 0)], "axle_mr": ["axle", Vector3(1.163, 0, 0)],
			"seat": ["seat", Vector3(0, 0.33, 0.075)], "deck_front": ["deck", Vector3(0, 0.33, -0.84)], "deck_rear": ["deck", Vector3(0, 0.33, 0.93)],
			"mast": ["mast", Vector3(0, 0.36, -0.63)], "nose": ["nose", Vector3(0, 0.54, -1.545)], "tail": ["tail", Vector3(0, 0.54, 1.545)],
			"side_l": ["side", Vector3(-1.05, 0.63, 0)], "side_r": ["side", Vector3(1.05, 0.63, 0)]}},
	"tin_lid": {"name": "Strip of sardine tin", "set": 1, "place": "recycling", "mass": 0.50, "size": Vector3(2.1, 0.525, 3.75), "com": Vector3(0, 0.075, 0), "drag": 0.0060, "strength": 95.0, "flex": 0.0,
		"note": "Low, flat and heavy, with room for everything. The rolled end splits the air.",
		"mounts": {
			"axle_fl": ["axle", Vector3(-1.11, 0, -1.29)], "axle_fr": ["axle", Vector3(1.11, 0, -1.29)],
			"axle_rl": ["axle", Vector3(-1.11, 0, 1.29)], "axle_rr": ["axle", Vector3(1.11, 0, 1.29)],
			"axle_tail": ["axle", Vector3(0, 0, 3.72)], "axle_ml": ["axle", Vector3(-1.11, 0, 0)], "axle_mr": ["axle", Vector3(1.11, 0, 0)],
			"seat": ["seat", Vector3(0, 0.15, 0.375)], "deck_front": ["deck", Vector3(0, 0.15, -1.05)], "deck_rear": ["deck", Vector3(0, 0.15, 1.38)],
			"deck_left": ["deck", Vector3(-0.63, 0.15, 1.275)], "deck_right": ["deck", Vector3(0.63, 0.15, 1.275)],
			"mast": ["mast", Vector3(0, 0.15, -0.39)], "nose": ["nose", Vector3(0, 0.27, -1.86)], "tail": ["tail", Vector3(0, 0.3, 1.83)],
			"side_l": ["side", Vector3(-1.05, 0.24, 0.15)], "side_r": ["side", Vector3(1.05, 0.24, 0.15)]}},
	"leaf_hull": {"name": "Rolled leaf", "set": 2, "place": "trees", "mass": 0.15, "size": Vector3(2.1, 0.9, 3.9), "com": Vector3(0, 0.39, 0), "drag": 0.0085, "strength": 40.0, "flex": 0.35,
		"note": "Weighs nothing and tears like paper.",
		"mounts": {
			"axle_fl": ["axle", Vector3(-1.163, 0, -0.99)], "axle_fr": ["axle", Vector3(1.163, 0, -0.99)],
			"axle_rl": ["axle", Vector3(-1.163, 0, 0.99)], "axle_rr": ["axle", Vector3(1.163, 0, 0.99)],
			"axle_tail": ["axle", Vector3(0, 0, 3.45)], "axle_ml": ["axle", Vector3(-1.163, 0, 0)], "axle_mr": ["axle", Vector3(1.163, 0, 0)],
			"seat": ["seat", Vector3(0, 0.3, 0.075)], "deck_front": ["deck", Vector3(0, 0.33, -0.87)], "deck_rear": ["deck", Vector3(0, 0.33, 0.9)],
			"mast": ["mast", Vector3(0, 0.33, -0.54)], "nose": ["nose", Vector3(0, 0.825, -1.83)], "tail": ["tail", Vector3(0, 0.6, 1.545)],
			"side_l": ["side", Vector3(-0.93, 0.75, 0)], "side_r": ["side", Vector3(0.93, 0.75, 0)]}},
	"match_frame": {"name": "Matchstick frame", "set": 2, "place": "patio", "mass": 0.42, "size": Vector3(2.1, 0.975, 4.6), "com": Vector3(0, 0.24, 0), "drag": 0.0080, "strength": 66.0, "flex": 0.0,
		"note": "Straight, stiff and low. Splinters when it goes.",
		"mounts": {
			"axle_fl": ["axle", Vector3(-1.163, 0, -1.42)], "axle_fr": ["axle", Vector3(1.163, 0, -1.42)],
			"axle_rl": ["axle", Vector3(-1.163, 0, 1.42)], "axle_rr": ["axle", Vector3(1.163, 0, 1.42)],
			"axle_tail": ["axle", Vector3(0, 0, 3.95)], "axle_ml": ["axle", Vector3(-1.163, 0, 0)], "axle_mr": ["axle", Vector3(1.163, 0, 0)],
			"seat": ["seat", Vector3(0, 0.345, 0.075)], "deck_front": ["deck", Vector3(0, 0.345, -1.15)], "deck_rear": ["deck", Vector3(0, 0.345, 1.2)],
			"mast": ["mast", Vector3(0, 0.345, -0.75)], "nose": ["nose", Vector3(0, 0.48, -2.3)], "tail": ["tail", Vector3(0, 0.57, 2.15)],
			"side_l": ["side", Vector3(-0.93, 0.57, 0)], "side_r": ["side", Vector3(0.93, 0.57, 0)]}},
}
