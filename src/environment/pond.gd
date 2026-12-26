extends Node3D
## Still water with a real bed, a stone shore, reeds and lily pads.
const Layout = preload("res://src/environment/layout.gd")
var kit
var rng := RandomNumberGenerator.new()

func _ready() -> void:
	name = "Pond"
	rng.seed = 5
	var c := Layout.POND_CENTER
	var sheet := PlaneMesh.new()
	sheet.size = Layout.POND_RADII * 2.3
	sheet.material = kit.material("water")
	kit.place(self, sheet, Transform3D(Basis.IDENTITY, Vector3(c.x, -0.05, c.y)), 0.0, false)
	if kit.quality > 0:
		var probe := ReflectionProbe.new()
		probe.size = Vector3(26, 14, 28)
		probe.origin_offset = Vector3(0, -5.6, 0)
		probe.update_mode = ReflectionProbe.UPDATE_ONCE
		probe.max_distance = 90.0
		probe.interior = false
		probe.ambient_mode = ReflectionProbe.AMBIENT_DISABLED
		probe.position = Vector3(c.x, 6.4, c.y)
		add_child(probe)
	_shore(c)
	_puddles()

func _puddles() -> void:
	## Films of water lying a hair above the trail; UV.x runs from the rim inward.
	var mat: ShaderMaterial = kit.shader("water", {"ripple_n": kit.texture("ripple_n"), "noise_tex": kit.texture("noise"), "puddle": 1.0})
	for q: Vector4 in Layout.PUDDLES:
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		st.set_normal(Vector3.UP)
		var n := 40
		for i in n:
			var spots := []
			for k in [i, i + 1]:
				var a: float = k * TAU / n
				spots.append(Vector3(cos(a), 0, sin(a)) * Layout.puddle_edge(q, a))
			for v in [[Vector3.ZERO, 1.0], [spots[0], 0.0], [spots[1], 0.0]]:
				st.set_uv(Vector2(v[1], 0))
				st.add_vertex(v[0])
		st.set_material(mat)
		kit.place(self, st.commit(), Transform3D(Basis.IDENTITY, Vector3(q.x, 0.008, q.y)), 45.0, false)

func _on_rim(c: Vector2, a: float, k: float) -> Vector2:
	return c + Vector2(cos(a) * Layout.POND_RADII.x, sin(a) * Layout.POND_RADII.y) * k

func _shore(c: Vector2) -> void:
	const Scatter = preload("res://src/environment/scatter.gd")
	var set_ := Scatter.new(30.0, 120.0, true)
	var rocks := ["stone_a", "stone_b", "stone_c", "stone_d"]
	for i in 46:
		var a := rng.randf() * TAU
		# The landing at the south-east stays open.
		if cos(a) > 0.55 and sin(a) > -0.3 and sin(a) < 0.75 and rng.randf() < 0.8:
			continue
		var p := _on_rim(c, a, rng.randf_range(0.96, 1.10))
		var s := rng.randf_range(0.25, 0.6) if rng.randf() < 0.7 else rng.randf_range(0.8, 1.35)
		var v := rng.randf_range(0.6, 0.95)
		set_.add(kit.mesh(&"rocks", rocks[rng.randi() % 4]), Transform3D(Basis(Vector3.UP, rng.randf() * TAU) * Basis.from_scale(Vector3(s, s * 0.85, s)), Vector3(p.x, -0.12, p.y)), Color(v, v, v * 1.05))  # scale-ok: stones vary
	for clump in [[3.5, 0.93, 9], [4.3, 0.90, 12], [2.6, 0.94, 8], [5.2, 0.9, 7], [1.6, 0.95, 6]]:
		for i in clump[2]:
			var p := _on_rim(c, clump[0] + rng.randf_range(-0.22, 0.22), clump[1] + rng.randf_range(-0.08, 0.08))
			set_.add(kit.mesh(&"foliage", "reed_a" if rng.randf() < 0.55 else "reed_b"), Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3.ONE * rng.randf_range(0.75, 1.15)), Vector3(p.x, -0.35, p.y)))  # scale-ok: natural variation
	for l in [[-26.8, -20.3, 1.0], [-25.6, -21.6, 0.75], [-28.0, -18.4, 0.8], [-24.0, -13.0, 0.85], [-22.6, -14.4, 0.6], [-27.7, -14.2, 0.7], [-23.2, -19.8, 0.5]]:
		set_.add(kit.mesh(&"foliage", "lily" if l[2] != 1.0 else "lily_flower"), Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3.ONE * l[2]), Vector3(l[0], -0.035, l[1])))  # scale-ok: natural variation
	set_.flush(self)
