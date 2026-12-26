extends Node3D
## The fallen ice cream, the soda can and the flowerpot.
var kit

func _ready() -> void:
	name = "Landmarks"
	var where: Transform3D = kit.at(-25, -34.5, 0.35)
	kit.place(self, kit.mesh(&"landmarks", &"ice_cream"), where)
	var scoop := SphereShape3D.new()
	scoop.radius = 3.9
	kit.solid(self, scoop, where * Transform3D(Basis.IDENTITY, Vector3(0, 1.4, 0)))
	var cone := CapsuleShape3D.new()
	cone.radius = 1.5
	cone.height = 8.0
	kit.solid(self, cone, where * Transform3D(Basis(Vector3.UP, 0.31) * Basis(Vector3.BACK, 0.94), Vector3(6.0, 6.3, -2.0)))
	var can: Transform3D = kit.at(29, -37, 1.27)
	kit.place(self, kit.mesh(&"landmarks", &"soda_can"), can)
	var barrel := CylinderShape3D.new()
	barrel.radius = 3.6
	barrel.height = 12.0
	kit.solid(self, barrel, can * Transform3D(Basis(Vector3.RIGHT, PI / 2), Vector3(0, 3.5, 0)))
	kit.place(self, kit.mesh(&"landmarks", &"pot"), kit.at(-39, 10))
	# Moss, clover and one tall daisy have seeded themselves in the old pot.
	for g in [["mound_b", -2.6, 1.8, 1.0], ["mound_a", 3.1, -2.4, 1.1], ["mound_c", 4.6, 3.0, 1.5], ["mound_c", -4.8, -3.4, 1.4], ["mound_a", 0.4, 5.4, 0.9],
			["clover_a", 1.0, 0.6, 1.0], ["clover_b", -4.2, -0.6, 1.2], ["clover_c", 2.4, 3.4, 0.9], ["clover_b", 4.8, -0.4, 1.0], ["clover_a", -1.6, -4.8, 1.0],
			["daisy_a", -0.6, -1.6, 1.0], ["daisy_b", 2.2, -4.4, 0.9], ["grass_a", -3.2, 4.6, 1.0], ["grass_a", 5.6, 1.8, 0.9], ["fern", -5.4, 2.0, 0.7]]:
		kit.place(self, kit.mesh(&"foliage", g[0]), kit.at(-39 + g[1], 10 + g[2], g[1] * 2.3, g[3], 12.0))
	kit.pillar(self, -39, 10, 9.2, 13.0)
