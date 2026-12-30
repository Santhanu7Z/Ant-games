extends Node3D
## Still water with a real bed, a stone shore, reeds and lily pads.
const Beds = preload("res://src/environment/beds.gd")
const Layout = preload("res://src/environment/layout.gd")
## Pad centres (x, z) and natural variation. Leave a channel from the landing.
const PADS := [
	Vector3(-26.6, -20.0, 1.0), Vector3(-24.0, -21.7, 0.75),
	Vector3(-28.3, -17.4, 0.8), Vector3(-24.5, -12.8, 0.85),
	Vector3(-22.0, -14.3, 0.78), Vector3(-27.6, -14.3, 0.8),
	Vector3(-22.5, -19.4, 0.75)
]
const LilyDew = preload("res://src/environment/lily_dew.gd")
const Mirror = preload("res://src/environment/pond_mirror.gd")
const Wake = preload("res://src/environment/wake.gd")
var wake := Wake.new()
var _film: ShaderMaterial
var _pool: ShaderMaterial
var _player: Node3D
var kit
var rng := RandomNumberGenerator.new()

func _ready() -> void:
	name = "Pond"
	rng.seed = 5
	var c := Layout.POND_CENTER
	var sheet := PlaneMesh.new()
	sheet.size = Layout.POND_RADII * 2.3
	_pool = kit.material("water")
	sheet.material = _pool
	var surface := kit.place(self, sheet, Transform3D(Basis.IDENTITY, Vector3(c.x, -0.05, c.y)), 0.0, false) as MeshInstance3D
	surface.layers = Mirror.WATER_LAYER
	if kit.quality == 2 and DisplayServer.get_name() != "headless":
		Mirror.new().setup(self, _pool, surface.position)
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
		# It looks round once, in the first pictures drawn, so the plants about it must be there.
		Beds.also[probe.position] = Engine.get_frames_drawn() + 300
	_shore(c)
	_puddles()

func _puddles() -> void:
	## Films of water lying a hair above the trail; UV.x runs from the rim inward.
	var mat: ShaderMaterial = kit.shader("water", {"ripple_n": kit.texture("ripple_n"), "noise_tex": kit.texture("noise"), "puddle": 1.0})
	_film = mat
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
		kit.place(self, st.commit(), Transform3D(Basis.IDENTITY, Vector3(q.x, 0.008, q.y)), 45.0, false).layers = Mirror.WATER_LAYER

func _on_rim(c: Vector2, a: float, k: float) -> Vector2:
	return c + Vector2(cos(a) * Layout.POND_RADII.x, sin(a) * Layout.POND_RADII.y) * k

func _shore(c: Vector2) -> void:
	const Scatter = preload("res://src/environment/scatter.gd")
	var set_ := Scatter.new(30.0, 120.0, true)
	set_.detail = 8.0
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
	var dew := LilyDew.new()
	for i in PADS.size():
		var pad: Vector3 = PADS[i]
		var mesh: Mesh = kit.mesh(&"foliage", "lily_flower" if i == 0 else "lily")
		# Bottom of the blade is authored at -0.016 cm. Keep each
		# centre touching the film, including the smallest leaves.
		var at: Transform3D = kit.at(pad.x, pad.y, rng.randf() * TAU, pad.z, Wake.WATER_Y + 0.016 * pad.z)
		set_.add(mesh, at)
		dew.sprinkle(at, i)
		_firm(at, pad.z)
	var caps := dew.finish()
	caps.surface_set_material(0, kit.shader("lily_dew"))
	var lenses: MeshInstance3D = kit.place(self, caps, Transform3D.IDENTITY, 16.0, false)
	lenses.name = "LilyDew"
	lenses.layers = Mirror.WATER_LAYER
	set_.flush(self)

## A leaf bears an ant: solid from its face down to the bed, so Pip hops up on it and cannot
## wade through the stalk and under the blade.
func _firm(at: Transform3D, size: float) -> void:
	var leaf := CylinderShape3D.new()
	leaf.radius = 1.42 * size
	leaf.height = 1.4
	var body: StaticBody3D = kit.solid(self, leaf, Transform3D(Basis.IDENTITY, Vector3(at.origin.x, at.origin.y + 0.05 * size - leaf.height * 0.5, at.origin.z)))
	body.name = "Pad"
	body.add_to_group(&"spring_pad")

func _physics_process(dt: float) -> void:
	if not is_instance_valid(_player):
		_player = get_tree().get_first_node_in_group(&"player") as Node3D
	var present := is_instance_valid(_player) and _player.is_visible_in_tree()
	if wake.update(dt, _player.global_position if present else Vector3.ZERO, present):
		_pool.set_shader_parameter("contacts", wake.rings)
		_film.set_shader_parameter("contacts", wake.rings)
