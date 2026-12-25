extends Node3D
## Signs of the rival colonies beyond the leafcutters' border.
var kit

func _ready() -> void:
	name = "Colonies"
	# model, x, z, yaw, scale, collision radius, height
	for c in [["stump", 62.0, -2.0, 0.0, 1.0, 7.2, 11.0], ["log", 58.0, -34.0, 0.45, 1.0, 0.0, 0.0],
			["fire_a", -60.0, 16.0, 0.4, 1.15, 5.0, 9.0], ["fire_b", -72.0, -6.0, 1.9, 1.2, 3.6, 5.0], ["fire_b", -52.0, 38.0, 4.0, 1.0, 3.2, 5.0],
			["weaver", -52.0, -56.0, 0.6, 1.0, 1.2, 14.0], ["trapjaw", 8.0, -64.0, 0.0, 1.15, 5.0, 4.0], ["trapjaw", -6.0, -80.0, 0.4, 0.8, 3.4, 3.0]]:
		kit.place(self, kit.mesh(&"colonies", c[0]), kit.at(c[1], c[2], c[3], c[4]), 0.0, false)
		if c[5] > 0.0:
			kit.pillar(self, c[1], c[2], c[5], c[6])
	kit.block(self, Vector3(18, 4, 4), kit.at(58, -34, 0.45, 1.0, 2.0))
