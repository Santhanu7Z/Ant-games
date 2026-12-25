extends RefCounted
## Bases. Origin: middle of the vehicle at axle height; -Z is forward.
## mounts: id -> [type, position]. Wheels go on "axle" mounts: their x sign
## says which side they are on, x = 0 is a wheel in a central fork.
const PARTS := {
	"spoon": {"name": "Plastic spoon", "set": 1, "place": "picnic", "mass": 0.24, "size": Vector3(1.30, 0.50, 3.30), "com": Vector3(0, 0.22, 0.15), "drag": 0.0060, "strength": 62.0, "flex": 0.25,
		"note": "Snapped off short. The bowl is a seat and the handle makes a long, bendy nose.",
		"mounts": {
			"axle_rl": ["axle", Vector3(-0.72, 0.0, 0.78)], "axle_rr": ["axle", Vector3(0.72, 0.0, 0.78)],
			"axle_fl": ["axle", Vector3(-0.44, 0.0, -1.22)], "axle_fr": ["axle", Vector3(0.44, 0.0, -1.22)],
			"axle_nose": ["axle", Vector3(0.0, -0.06, -1.42)],
			"axle_ml": ["axle", Vector3(-0.62, 0.0, -0.20)], "axle_mr": ["axle", Vector3(0.62, 0.0, -0.20)],
			"seat": ["seat", Vector3(0, 0.17, 0.50)], "deck_front": ["deck", Vector3(0, 0.27, -0.82)], "deck_rear": ["deck", Vector3(0, 0.40, 1.02)],
			"mast": ["mast", Vector3(0, 0.27, -0.34)], "nose": ["nose", Vector3(0, 0.20, -1.70)], "tail": ["tail", Vector3(0, 0.44, 1.28)],
			"side_l": ["side", Vector3(-0.64, 0.38, 0.45)], "side_r": ["side", Vector3(0.64, 0.38, 0.45)]}},
	"twig_frame": {"name": "Twig frame", "set": 1, "place": "trees", "mass": 0.36, "size": Vector3(1.45, 0.80, 2.15), "com": Vector3(0, 0.24, 0.0), "drag": 0.0105, "strength": 78.0, "flex": 0.05,
		"note": "Juniper's own pattern. Heavy, square and hard to kill.",
		"mounts": {
			"axle_fl": ["axle", Vector3(-0.775, 0.0, -0.66)], "axle_fr": ["axle", Vector3(0.775, 0.0, -0.66)],
			"axle_rl": ["axle", Vector3(-0.775, 0.0, 0.66)], "axle_rr": ["axle", Vector3(0.775, 0.0, 0.66)],
			"axle_ml": ["axle", Vector3(-0.775, 0.0, 0.0)], "axle_mr": ["axle", Vector3(0.775, 0.0, 0.0)],
			"seat": ["seat", Vector3(0, 0.22, 0.05)], "deck_front": ["deck", Vector3(0, 0.22, -0.56)], "deck_rear": ["deck", Vector3(0, 0.22, 0.62)],
			"mast": ["mast", Vector3(0, 0.24, -0.42)], "nose": ["nose", Vector3(0, 0.36, -1.03)], "tail": ["tail", Vector3(0, 0.36, 1.03)],
			"side_l": ["side", Vector3(-0.70, 0.42, 0.0)], "side_r": ["side", Vector3(0.70, 0.42, 0.0)]}},
	"tin_lid": {"name": "Sardine tin lid", "set": 1, "place": "recycling", "mass": 0.50, "size": Vector3(1.40, 0.35, 2.50), "com": Vector3(0, 0.05, 0.0), "drag": 0.0060, "strength": 95.0, "flex": 0.0,
		"note": "Low, flat and heavy, with room for everything. The rolled end splits the air.",
		"mounts": {
			"axle_fl": ["axle", Vector3(-0.74, 0.0, -0.86)], "axle_fr": ["axle", Vector3(0.74, 0.0, -0.86)],
			"axle_rl": ["axle", Vector3(-0.74, 0.0, 0.86)], "axle_rr": ["axle", Vector3(0.74, 0.0, 0.86)],
			"axle_ml": ["axle", Vector3(-0.74, 0.0, 0.0)], "axle_mr": ["axle", Vector3(0.74, 0.0, 0.0)],
			"seat": ["seat", Vector3(0, 0.10, 0.25)], "deck_front": ["deck", Vector3(0, 0.10, -0.70)], "deck_rear": ["deck", Vector3(0, 0.10, 0.92)],
			"deck_left": ["deck", Vector3(-0.42, 0.10, 0.85)], "deck_right": ["deck", Vector3(0.42, 0.10, 0.85)],
			"mast": ["mast", Vector3(0, 0.10, -0.26)], "nose": ["nose", Vector3(0, 0.18, -1.24)], "tail": ["tail", Vector3(0, 0.20, 1.22)],
			"side_l": ["side", Vector3(-0.70, 0.16, 0.1)], "side_r": ["side", Vector3(0.70, 0.16, 0.1)]}},
	"leaf_hull": {"name": "Rolled leaf", "set": 2, "place": "trees", "mass": 0.15, "size": Vector3(1.40, 0.60, 2.60), "com": Vector3(0, 0.26, 0.0), "drag": 0.0085, "strength": 40.0, "flex": 0.35,
		"note": "Weighs nothing and tears like paper.",
		"mounts": {
			"axle_fl": ["axle", Vector3(-0.775, 0.0, -0.66)], "axle_fr": ["axle", Vector3(0.775, 0.0, -0.66)],
			"axle_rl": ["axle", Vector3(-0.775, 0.0, 0.66)], "axle_rr": ["axle", Vector3(0.775, 0.0, 0.66)],
			"axle_ml": ["axle", Vector3(-0.775, 0.0, 0.0)], "axle_mr": ["axle", Vector3(0.775, 0.0, 0.0)],
			"seat": ["seat", Vector3(0, 0.20, 0.05)], "deck_front": ["deck", Vector3(0, 0.22, -0.58)], "deck_rear": ["deck", Vector3(0, 0.22, 0.60)],
			"mast": ["mast", Vector3(0, 0.22, -0.36)], "nose": ["nose", Vector3(0, 0.55, -1.22)], "tail": ["tail", Vector3(0, 0.40, 1.03)],
			"side_l": ["side", Vector3(-0.62, 0.50, 0.0)], "side_r": ["side", Vector3(0.62, 0.50, 0.0)]}},
	"match_frame": {"name": "Matchstick frame", "set": 2, "place": "patio", "mass": 0.42, "size": Vector3(1.40, 0.65, 2.30), "com": Vector3(0, 0.16, 0.0), "drag": 0.0080, "strength": 66.0, "flex": 0.0,
		"note": "Straight, stiff and low. Splinters when it goes.",
		"mounts": {
			"axle_fl": ["axle", Vector3(-0.775, 0.0, -0.66)], "axle_fr": ["axle", Vector3(0.775, 0.0, -0.66)],
			"axle_rl": ["axle", Vector3(-0.775, 0.0, 0.66)], "axle_rr": ["axle", Vector3(0.775, 0.0, 0.66)],
			"axle_ml": ["axle", Vector3(-0.775, 0.0, 0.0)], "axle_mr": ["axle", Vector3(0.775, 0.0, 0.0)],
			"seat": ["seat", Vector3(0, 0.23, 0.05)], "deck_front": ["deck", Vector3(0, 0.23, -0.50)], "deck_rear": ["deck", Vector3(0, 0.23, 0.55)],
			"mast": ["mast", Vector3(0, 0.23, -0.40)], "nose": ["nose", Vector3(0, 0.32, -1.18)], "tail": ["tail", Vector3(0, 0.38, 1.0)],
			"side_l": ["side", Vector3(-0.62, 0.38, 0.0)], "side_r": ["side", Vector3(0.62, 0.38, 0.0)]}},
}
