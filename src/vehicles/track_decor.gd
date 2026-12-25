extends Node3D
## Everything beside the road. Repeated things are MultiMeshes; strings of
## bunting move with the same wind the sails use.
const Course = preload("res://src/vehicles/race_course.gd")
const Kit = preload("res://src/vehicles/part_kit.gd")
const FLAGS := [Color("#c8402c"), Color("#f0dfb8"), Color("#e2a03a"), Color("#3f8f8a"), Color("#7d9a45")]
var _strings: Array[MultiMeshInstance3D] = []
var _hung: Array = []          # per string: Array of [transform, phase]
var _rng := RandomNumberGenerator.new()

func _ready() -> void:
	_rng.seed = 41
	_kerbs()
	_start_line()
	_bunting()

func _scatter(id: String, node_name: String, spots: Array, tints: Array = []) -> void:
	var mesh := Kit.mesh(id, node_name)
	if mesh == null or spots.is_empty():
		return
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = not tints.is_empty()
	mm.mesh = mesh
	mm.instance_count = spots.size()
	for i in range(spots.size()):
		mm.set_instance_transform(i, spots[i])
		if not tints.is_empty():
			mm.set_instance_color(i, tints[i])
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = mm
	add_child(mi)

func _at(d: float, lane: float, lift: float, turn: float, size: Vector3, lean: float = 0.0) -> Transform3D:
	var ahead := Course.tangent(d)
	var b := Basis(Vector3.UP, atan2(-ahead.x, -ahead.z) + turn) * Basis(Vector3.BACK, lean)
	return Transform3D(b * Basis.from_scale(size), Course.point(d, lane) + Vector3.UP * lift)   # scale-ok: pebbles vary, manufactured things pass 1

## Pebbles heeled into the bank, with runs of matchsticks at the tight bends
## where carts actually hit things.
func _kerbs() -> void:
	var stones := [[], [], [], []]
	var sticks := []
	for side in [-1.0, 1.0]:
		var d := 0.0
		while d < Course.LENGTH:
			var tight: bool = Course.bend(d) > 0.72 and side > 0.0
			var gap: bool = d < 1.0 or d > Course.LENGTH - 1.0
			if tight:
				sticks.append(_at(d, side * _rng.randf_range(4.05, 4.25), _rng.randf_range(-0.10, 0.02), _rng.randf_range(-0.25, 0.25), Vector3.ONE, -side * _rng.randf_range(0.12, 0.42)))
				d += _rng.randf_range(0.26, 0.40)
			else:
				if not gap:
					var s := _rng.randf_range(0.24, 0.46) * (1.5 if _rng.randf() < 0.12 else 1.0)
					stones[_rng.randi() % 4].append(_at(d, side * _rng.randf_range(3.95, 4.20), -s * 0.12, _rng.randf() * TAU, Vector3(s, s * _rng.randf_range(0.8, 1.1), s), _rng.randf_range(-0.2, 0.2)))
					if _rng.randf() < 0.6:
						var t := _rng.randf_range(0.08, 0.17)
						stones[_rng.randi() % 4].append(_at(d + 0.12, side * _rng.randf_range(3.60, 3.85), 0.0, _rng.randf() * TAU, Vector3(t, t * 0.8, t)))
				d += _rng.randf_range(0.5, 0.8)
	for i in range(4):
		_scatter("track_pebbles", "pebble%d" % i, stones[i])
	_scatter("track_kerb", "", sticks)

func _start_line() -> void:
	var arch := Kit.part("track_arch")
	add_child(arch)
	arch.transform = _at(0.9, 0.0, 0.0, 0.0, Vector3.ONE)
	# Buttons trodden into the earth two by two, dark against pale.
	var pale := []
	var dark := []
	for row in range(2):
		for i in range(7):
			var spot := _at(0.4 + row * 1.08, -3.24 + i * 1.08 + _rng.randf_range(-0.03, 0.03), 0.0, _rng.randf() * TAU, Vector3.ONE)
			spot.basis = spot.basis * Basis(Vector3.BACK, PI * 0.5 + _rng.randf_range(-0.05, 0.05))
			spot.origin.y -= 0.04
			(pale if (i + row) % 2 == 0 else dark).append(spot)
	_buttons(pale, Color("#f3e6c8"))
	_buttons(dark, Color("#7c2f24"))

func _buttons(spots: Array, tint: Color) -> void:
	var before := get_child_count()
	_scatter("wheel_button", "button", spots)
	if get_child_count() > before:
		var m: StandardMaterial3D = Kit.material("button").duplicate()
		m.albedo_color = tint
		get_child(before).material_override = m

## Poles at uneven gaps with thread between them.
func _bunting() -> void:
	var poles := [[-2.4, 1], [3.6, 1], [9.0, 1], [14.2, 1], [-6.8, 1], [31.0, 1], [36.5, 1], [41.5, 1], [47.0, 1], [2.8, -1], [8.4, -1]]
	var runs := [[4, 0], [0, 1], [1, 2], [2, 3], [5, 6], [6, 7], [7, 8], [9, 10], [0, 9]]
	var tops := []
	for i in range(poles.size()):
		var lane: float = poles[i][1] * (5.3 + 0.3 * sin(i * 2.3))
		var pole := Kit.part("track_pole")
		add_child(pole)
		var spot := Course.flat_point(poles[i][0], lane)
		spot.y = -0.05
		pole.position = spot
		pole.rotation = Vector3(0.05 * sin(i * 3.1), i * 1.3, 0.06 * cos(i * 1.7))
		tops.append(pole.transform * Vector3(0, 5.0, 0))
	var pennant := Kit.mesh("track_pennant", "")
	for r in range(runs.size()):
		var a: Vector3 = tops[runs[r][0]]
		var b: Vector3 = tops[runs[r][1]]
		_string(a, b, r, pennant)

func _string(a: Vector3, b: Vector3, index: int, pennant: Mesh) -> void:
	var span := a.distance_to(b)
	var sag := span * 0.10
	var count := int(span / 0.75)
	var curve := func(t: float) -> Vector3: return a.lerp(b, t) - Vector3.UP * sin(t * PI) * sag
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in range(25):
		var p: Vector3 = curve.call(i / 24.0)
		var way: Vector3 = (curve.call(minf(1.0, i / 24.0 + 0.02)) - curve.call(maxf(0.0, i / 24.0 - 0.02))).normalized()
		var u := way.cross(Vector3.UP).normalized()
		var w := u.cross(way)
		for k in range(6):
			var n := u * cos(k * TAU / 5.0) + w * sin(k * TAU / 5.0)
			st.set_normal(n)
			st.set_uv(Vector2(k / 5.0, i / 24.0 * span * 3.0))
			st.set_color(Color.WHITE)
			st.add_vertex(p + n * 0.025)
	for i in range(24):
		for k in range(5):
			var q := i * 6 + k
			for v in [q, q + 6, q + 7, q, q + 7, q + 1]:
				st.add_index(v)
	st.generate_tangents()
	var line := MeshInstance3D.new()
	line.mesh = st.commit()
	line.material_override = Kit.material("thread")
	add_child(line)
	if pennant == null:
		return
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.mesh = pennant
	mm.instance_count = count
	var spots := []
	for i in range(count):
		var t := (i + 0.5) / count
		var ahead: Vector3 = (b - a).normalized()
		var basis := Basis(ahead, Vector3.UP, ahead.cross(Vector3.UP)).orthonormalized()
		var spot := Transform3D(basis * Basis.from_scale(Vector3.ONE * _rng.randf_range(0.85, 1.12)), curve.call(t))   # scale-ok: hand-torn cloth
		spots.append([spot, i * 0.9 + index * 2.0])
		mm.set_instance_transform(i, spot)
		mm.set_instance_color(i, FLAGS[(i * 3 + index + (1 if _rng.randf() < 0.15 else 0)) % FLAGS.size()])
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = mm
	add_child(mi)
	_strings.append(mi)
	_hung.append(spots)

## Pennants lift and flutter with the wind over the course.
func breathe(clock: float) -> void:
	var wind := Course.wind(0.0, clock)
	for s in range(_strings.size()):
		var mm := _strings[s].multimesh
		for i in range(_hung[s].size()):
			var spot: Transform3D = _hung[s][i][0]
			var phase: float = _hung[s][i][1]
			var press := spot.basis.z.normalized().dot(wind) / 14.0
			var swing := press * 0.7 + sin(clock * 5.0 + phase) * 0.14 + sin(clock * 8.3 + phase * 1.7) * 0.08
			mm.set_instance_transform(i, Transform3D(spot.basis * Basis(Vector3.RIGHT, -swing), spot.origin))
