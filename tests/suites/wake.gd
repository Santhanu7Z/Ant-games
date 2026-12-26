extends RefCounted
const Wake = preload("res://src/environment/wake.gd")
const Layout = preload("res://src/environment/layout.gd")

func run(t, _tree) -> void:
	var w := Wake.new()
	var p := Vector3(-25, -1.2, -17)
	t.check(not w.update(0.02, Vector3.ZERO, true), "dry trails do not create water rings")
	t.check(not w.update(0.02, p + Vector3.UP * 2.0, true), "jumping above water makes no wake")
	t.check(w.update(0.02, p, true) and w.rings[0].w == 1.0, "pond entry creates a full ring")
	w.update(0.2, p + Vector3.RIGHT * 0.25, true)
	t.check(w.rings[1].w == 0, "small shifts while wading make no repeated rings")
	w.update(0.2, p + Vector3.RIGHT * 0.5, true)
	t.check(w.rings[1].w > 0 and w.rings[0].x == p.x, "wading leaves a second ring behind the player")
	w.update(1.0, p + Vector3.RIGHT * 0.5, true)
	t.check(not w.update(0.1, p + Vector3.RIGHT * 0.5, true), "still water stops sending shader updates")
	var q: Vector4 = Layout.PUDDLES[0]
	var shoe := Vector3(q.x, 0, q.y)
	t.check(not w.update(0.1, shoe, false), "a hidden player cannot disturb a puddle")
	t.check(w.update(0.1, shoe, true) and w.rings[2].w < 1 and w.rings[2].w > 0, "shallow puddle takes a gentler footprint")
	for i in 20:
		w.update(0.15, p + Vector3.RIGHT * (i % 2), true)
	t.check(w.rings.size() == 4 and w.rings[0].w > 0, "wake reuses four shader slots")
	_check_dew(t)

func _check_dew(t) -> void:
	const Dew = preload("res://src/environment/lily_dew.gd")
	var dew := Dew.new()
	for pad in 7:
		dew.sprinkle(Transform3D(Basis.IDENTITY, Vector3(pad * 3, 0, 0)), pad)
	var mesh := dew.finish()
	t.check(mesh.get_surface_count() == 1, "all pad droplets share one draw surface")
	var arrays := mesh.surface_get_arrays(0)
	var vertices: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var normals: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
	var indices: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
	var outward := not indices.is_empty()
	for i in range(0, indices.size(), 3):
		var a := indices[i]
		var face := (vertices[indices[i+2]] - vertices[a]).cross(vertices[indices[i+1]] - vertices[a])
		if face.dot(normals[a]) <= 0.0:
			outward = false
			break
	t.check(outward, "all water lenses face outward without collapsed triangles")
	var covered := {}
	for point in vertices:
		var pad := roundi(point.x / 3.0)
		var r := Vector2(point.x - pad * 3, point.z).length()
		covered[pad] = r < 1.2 and r > 0.45 and covered.get(pad, true)
	t.check(covered.size() == 7 and not covered.values().has(false), "dew stays inside the curled rims on every leaf")
