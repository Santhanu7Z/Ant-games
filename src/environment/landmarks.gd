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
	kit.pillar(self, -39, 10, 9.2, 13.0)
