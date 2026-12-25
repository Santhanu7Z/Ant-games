extends Node3D
## The edge of the world: picket fence, house and garage, and the trees beyond.
var kit
var rng := RandomNumberGenerator.new()

func _ready() -> void:
	name = "Boundary"
	rng.seed = 11
	_fence()
	kit.place(self, kit.mesh(&"backdrop", &"house"), kit.at(-29, -105.6), 0.0, false)
	kit.block(self, Vector3(116, 42, 13), Transform3D(Basis.IDENTITY, Vector3(0, 21, -112)))
	_trees()
	for node in find_children("*", "GeometryInstance3D", true, false):
		if node.get_parent().name != "Woods":
			node.layers = 3

func _fence() -> void:
	const Scatter = preload("res://src/environment/scatter.gd")
	var pickets := Scatter.new(60.0, 0.0, false)
	var names := [&"picket_a", &"picket_b", &"picket_c"]
	var runs := [[Vector3(-112, 0, -112), Vector3(-112, 0, 112)], [Vector3(-112, 0, 112), Vector3(112, 0, 112)], [Vector3(112, 0, 112), Vector3(112, 0, -112)],
		[Vector3(-112, 0, -112), Vector3(-58, 0, -112)], [Vector3(58, 0, -112), Vector3(112, 0, -112)]]
	for run: Array in runs:
		var a: Vector3 = run[0]
		var b: Vector3 = run[1]
		var along := (b - a).normalized()
		var inward := Vector3.UP.cross(along)
		if inward.dot(-(a + b)) < 0.0:
			inward = -inward
		var face := Basis(inward.cross(Vector3.UP) * -1.0, Vector3.UP, inward)
		var count := int(a.distance_to(b) / 7.0)
		for i in count:
			var p := a + along * ((i + 0.5) * a.distance_to(b) / count)
			var lean := Basis(inward, rng.randf_range(-0.025, 0.025)) * Basis(along, rng.randf_range(-0.02, 0.02))
			var size := Vector3(rng.randf_range(0.95, 1.04), rng.randf_range(0.94, 1.05), 1.0)
			var v := rng.randf_range(0.78, 1.12)
			pickets.add(kit.mesh(&"backdrop", names[rng.randi() % 3]), Transform3D(lean * face * Basis.from_scale(size), p), Color(v * 1.02, v * 0.98, v))
		for level: float in [5.4, 13.2]:
			var pieces := ceili(a.distance_to(b) / 19.6)
			for i in pieces:
				var p := a + along * ((i + 0.5) * a.distance_to(b) / pieces) - inward * 1.1 + Vector3.UP * level
				pickets.add(kit.mesh(&"backdrop", &"rail"), Transform3D(face, p))
		var size := Vector3(absf(b.x - a.x) + 1.3, 40.0, absf(b.z - a.z) + 1.3)
		kit.block(self, size, Transform3D(Basis.IDENTITY, (a + b) * 0.5 + Vector3.UP * 20.0))
	pickets.flush(self)

func _trees() -> void:
	## Leaves the sun's gap open to the north-east.
	var woods := Node3D.new()
	woods.name = "Woods"
	add_child(woods)
	for t in [["tree_green", -140, -128, 1.25], ["tree_gold", -146, -60, 1.1], ["tree_green", -150, 10, 1.3], ["tree_red", -138, 70, 1.0], ["tree_green", -100, 150, 1.2],
			["tree_gold", -30, 152, 1.15], ["tree_green", 45, 150, 1.3], ["tree_red", 115, 142, 1.1], ["tree_green", 152, 60, 1.25], ["tree_gold", 146, -8, 0.95],
			["tree_green", 148, -62, 0.8], ["tree_red", 70, -166, 1.0], ["tree_green", 168, -150, 0.85], ["tree_gold", -78, -150, 1.1], ["tree_green", 20, -170, 1.35]]:
		kit.place(woods, kit.mesh(&"backdrop", t[0]), kit.at(t[1], t[2], rng.randf() * TAU, t[3]), 0.0, false)
	for s in [["shrub", -100, -98, 1.0], ["shrub_mauve", -84, -101, 1.1], ["shrub", -66, -98, 0.9], ["shrub", 70, -100, 1.0], ["shrub_mauve", 84, -101, 1.0], ["shrub", 100, -92, 1.2],
			["shrub_mauve", 103, -40, 1.1], ["shrub", 102, 20, 1.2], ["shrub", 100, 66, 1.1], ["shrub_mauve", 60, 101, 1.2], ["shrub", 10, 102, 1.1], ["shrub", -56, 101, 1.3],
			["shrub_mauve", -102, 52, 1.2], ["shrub", -101, -36, 1.2], ["shrub", 3, -100, 0.8], ["shrub_mauve", -12, -100.5, 0.7]]:
		kit.place(self, kit.mesh(&"backdrop", s[0]), kit.at(s[1], s[2], rng.randf() * TAU, s[3]), 0.0, false)
