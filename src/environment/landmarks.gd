extends Node3D
## The soda can and flowerpot.
var kit

func _ready() -> void:
	name = "Landmarks"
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
	_potting_mix()

func _potting_mix() -> void:
	# Match the crowned lathe in landmarks.py. Bury the undersides of the clods.
	var mix := preload("res://src/environment/scatter.gd").new(18.0, 70.0, false)
	var random := RandomNumberGenerator.new()
	random.seed = 341
	for i in 580:
		var r := 8.45 * sqrt((i + 0.5) / 580.0)
		var angle := i * 2.39996
		var y := 12.35 - 0.038 * r - 0.004 * r * r
		var pose: Transform3D = kit.at(-39 + r * cos(angle), 10 + r * sin(angle), angle, random.randf_range(0.85, 1.25), y)
		var shade := random.randf_range(0.65, 1.02)
		mix.add(kit.mesh(&"rocks", &"crumbs_c"), pose, Color(shade, shade * 0.91, shade * 0.84))
	mix.flush(self)
