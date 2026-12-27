extends Node3D
## Everything beside the road. Repeated things are MultiMeshes; strings of
## bunting move with the same wind the sails use.
const Course = preload("res://src/vehicles/race_course.gd")
const Kit = preload("res://src/vehicles/part_kit.gd")
const FLAGS := [Color("#c8402c"), Color("#f0dfb8"), Color("#e2a03a"), Color("#3f8f8a"), Color("#7d9a45")]
var _strings: Array[MultiMeshInstance3D] = []
var _hung: Array = []          # per string: Array of [transform, phase]
var _rng := RandomNumberGenerator.new()

const Yard = preload("res://src/environment/kit.gd")
const Meadow = preload("res://src/vehicles/track_meadow.gd")
const CHUNK := 120.0
const KERB := Course.WALL + 1.4     # the middle of a cart stops at WALL; its wheels meet the kerb
var _yard := Yard.new()

func _ready() -> void:
	_rng.seed = 41
	_kerbs()
	_verges()
	_meadow()
	_start_line()
	_bunting()
	_litter()

## Windrows just inside the kerb. Render instances only, with no physics bodies.
func _litter() -> void:
	var pieces := [&"leaf_dry_a", &"leaf_dry_b", &"twig_a", &"twig_b"]
	for c in range(ceili(Course.LENGTH / CHUNK)):
		var piles := [[], [], [], [], []]
		for i in range(30):
			var d := CHUNK * c + _rng.randf() * CHUNK
			if d >= Course.LENGTH or Course.stretch(d) == Course.Surface.PLANK:
				continue
			var side := -1.0 if _rng.randf() < 0.5 else 1.0
			var lane := side * _rng.randf_range(7.2, 10.3)
			for j in range(_rng.randi_range(2, 5)):
				var kind := mini(4, _rng.randi_range(0, 7))
				var size := _rng.randf_range(0.14, 0.32) if kind == 4 else _rng.randf_range(0.36, 0.84)
				var at := d + _rng.randf_range(-1.3, 1.3)
				var spot := _at(at, lane + _rng.randf_range(-0.7, 0.7),
					-0.02, _rng.randf() * TAU, Vector3.ONE * size) # scale-ok: fallen fragments vary
				var up := Vector3.UP - Course.tangent(at) * Course.grade(at) - Course.normal(at) * Course.bank_slope(at)
				spot.basis = Basis(Quaternion(Vector3.UP, up.normalized())) * spot.basis
				piles[kind].append(spot)
		for i in pieces.size():
			_many(_yard.mesh(&"rocks", pieces[i]), piles[i], [], 110.0)
		_many(Kit.mesh("track_pebbles", "pebble2"), piles[4], [], 110.0)

func _scatter(id: String, node_name: String, spots: Array, tints: Array = []) -> void:
	_many(Kit.mesh(id, node_name), spots, tints, 0.0)

## reach: how far off it is still drawn; 0 always.
func _many(mesh: Mesh, spots: Array, tints: Array, reach: float) -> void:
	if mesh == null or spots.is_empty():
		return
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = not tints.is_empty()
	mm.mesh = mesh
	# Placed about their own middle, so the distance cull measures from there.
	var middle := Vector3.ZERO
	for spot: Transform3D in spots:
		middle += spot.origin / spots.size()
	mm.instance_count = spots.size()
	for i in range(spots.size()):
		var spot: Transform3D = spots[i]
		spot.origin -= middle
		mm.set_instance_transform(i, spot)
		if not tints.is_empty():
			mm.set_instance_color(i, tints[i])
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = mm
	mi.position = middle
	mi.visibility_range_end = reach
	add_child(mi)

func _at(d: float, lane: float, lift: float, turn: float, size: Vector3, lean: float = 0.0) -> Transform3D:
	var ahead := Course.tangent(d)
	var b := Basis(Vector3.UP, atan2(-ahead.x, -ahead.z) + turn) * Basis(Vector3.BACK, lean)
	return Transform3D(b * Basis.from_scale(size), Course.point(d, lane) + Vector3.UP * lift)   # scale-ok: pebbles vary, manufactured things pass 1

## Pebbles heeled into the bank, both sides, closer set round the outside of
## the tight bends where carts actually hit.
func _kerbs() -> void:
	var chunks := ceili(Course.LENGTH / CHUNK)
	for c in range(chunks):
		var from := Course.LENGTH * c / chunks
		var to := Course.LENGTH * (c + 1) / chunks
		var stones := [[], [], [], []]
		for side in [-1.0, 1.0]:
			var d := from
			while d < to:
				var tight: bool = Course.bend(d) > 0.6 and side * Course.curvature(d) > 0.0
				var s := _rng.randf_range(0.26, 0.52) * (1.5 if _rng.randf() < 0.12 else 1.0)
				stones[_rng.randi() % 4].append(_at(d, side * (KERB + _rng.randf_range(-0.1, 0.2)), -s * 0.12, _rng.randf() * TAU, Vector3(s, s * _rng.randf_range(0.8, 1.1), s), _rng.randf_range(-0.2, 0.2)))
				d += _rng.randf_range(0.6, 0.9) if tight else _rng.randf_range(0.9, 1.5)
		for i in range(4):
			_many(Kit.mesh("track_pebbles", "pebble%d" % i), stones[i], [], 220.0)

## What grows beside each stretch, thickest along the clover run.
func _verges() -> void:
	var chunks := ceili(Course.LENGTH / CHUNK)
	for c in range(chunks):
		var from := Course.LENGTH * c / chunks
		var low := []
		var tall := []
		var far := []
		for i in range(130):
			var d := from + _rng.randf() * Course.LENGTH / chunks
			var side := -1.0 if _rng.randf() < 0.5 else 1.0
			var on := Course.stretch(d)
			var green: bool = on == Course.Surface.GRASS or on == Course.Surface.EARTH or on == Course.Surface.ROOTS
			if i < 60:
				low.append(_ground(d, side * _rng.randf_range(KERB + 0.6, KERB + 4.0), _rng.randf_range(0.7, 1.4)))
			elif green and i < 100:
				tall.append(_ground(d, side * _rng.randf_range(KERB + 2.5, KERB + 9.0), _rng.randf_range(0.6, 1.0)))
			elif i >= 100:
				far.append(_ground(d, side * _rng.randf_range(KERB + 6.0, KERB + 15.0), _rng.randf_range(0.7, 1.2)))
			# Young clover in the road itself, flat enough to drive through.
			if on == Course.Surface.GRASS and i < 90:
				low.append(_at(d, _rng.randf_range(-8.0, 8.0), -0.05, _rng.randf() * TAU, Vector3.ONE * _rng.randf_range(0.3, 0.55)))   # scale-ok: seedlings vary
		_many(_yard.mesh(&"foliage", &"clover_low_a"), low, [], 150.0)
		_many(_yard.mesh(&"foliage", &"clover_a"), tall, [], 220.0)
		_many(_yard.mesh(&"foliage", &"grass_far"), far, [], 0.0)

func _meadow() -> void:
	Meadow.new().grow(func(id: String, spots: Array, tints: Array, reach: float, shadow: bool) -> void:
		var before := get_child_count()
		_many(_yard.mesh(&"foliage", StringName(id)), spots, tints, reach)
		if get_child_count() > before and not shadow:
			(get_child(before) as GeometryInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF)

## A plant rooted on the yard's own ground beside the bank.
func _ground(d: float, lane: float, size: float) -> Transform3D:
	var spot := Course.flat_point(d, lane)
	spot.y = Course.bank_height(d, lane)
	return Transform3D(Basis(Vector3.UP, _rng.randf() * TAU) * Basis.from_scale(Vector3.ONE * size), spot)   # scale-ok: plants vary

func _start_line() -> void:
	var arch := Kit.part("track_arch")
	add_child(arch)
	# Longer twigs than the old course needed, to span the wider road.
	arch.transform = _at(1.5, 0.0, 0.0, 0.0, Vector3.ONE * 1.9)   # scale-ok: a bigger lashed arch
	# Buttons trodden into the joints two by two, dark against pale.
	var pale := []
	var dark := []
	for row in range(2):
		for i in range(17):
			var spot := _at(0.4 + row * 1.08, -8.64 + i * 1.08 + _rng.randf_range(-0.03, 0.03), 0.0, _rng.randf() * TAU, Vector3.ONE)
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

## Pennants strung beside the road where each new stretch begins.
func _bunting() -> void:
	var pennant := Kit.mesh("track_pennant", "")
	var marks := [14.0, Course.MEADOW, Course.ROOT_RUN, Course.GRAVEL_RUN, Course.CLOVER, Course.MIRE, Course.LITTER, Course.SAND, Course.RETURN, Course.PATIO]
	for r in range(marks.size()):
		for side in [-1.0, 1.0]:
			var tops := []
			for k in range(2):
				var pole := Kit.part("track_pole")
				add_child(pole)
				var d: float = marks[r] + k * 12.0
				var spot := Course.flat_point(d, side * (KERB + 1.2))
				spot.y = Course.height(d, side * Course.EDGE) - 0.05
				pole.position = spot
				pole.rotation = Vector3(0.05 * sin(r * 3.1 + k), r * 1.3, 0.06 * cos(r * 1.7 + side))
				tops.append(pole.transform * Vector3(0, 5.0, 0))
			_string(tops[0], tops[1], r, pennant)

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
