extends RefCounted
## A loose hank of sewing thread, which every bench has: rings wound by hand and tied in the middle.
const Kit = preload("res://src/vehicles/part_kit.gd")
const TURNS := 9
const THICK := 0.045        # cm, sewing thread

static func make() -> Node3D:
	var hank := Node3D.new()
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	for i in TURNS:
		var wide := rng.randf_range(0.62, 0.74)
		_ring(hank, wide, Vector3(rng.randf_range(-0.05, 0.05), THICK * (0.5 + i * 0.7), rng.randf_range(-0.05, 0.05)),
			Basis.from_euler(Vector3(rng.randf_range(-0.07, 0.07), rng.randf() * TAU, rng.randf_range(-0.07, 0.07))))
	for i in 4:
		_ring(hank, 0.19, Vector3(0.66 + i * 0.012, 0.15, (i - 1.5) * THICK), Basis(Vector3.RIGHT, PI * 0.5))
	return hank

static func _ring(hank: Node3D, radius: float, at: Vector3, turn: Basis) -> void:
	var ring := TorusMesh.new()
	ring.inner_radius = radius - THICK * 0.5
	ring.outer_radius = radius + THICK * 0.5
	ring.rings = 40
	ring.ring_segments = 8
	ring.material = Kit.material("thread")
	var shown := MeshInstance3D.new()
	shown.mesh = ring
	shown.transform = Transform3D(turn, at)
	hank.add_child(shown)
