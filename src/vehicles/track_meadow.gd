extends RefCounted
## Meadow drifts beside the course: irregular clumps with one plant leading
## each, moss shading their feet and bare lawn showing between them.
const Course = preload("res://src/vehicles/race_course.gd")
const KERB := Course.WALL + 1.4
const CELL := 16.0
const CHUNK := 100.0

## Each drift: [canopy plants, under-storey plants, leaf colour, canopy count].
const KINDS := [
	[["grass_a", "grass_b"], ["grass_c", "clover_low_a"], Color(0.92, 1.02, 0.78), 7],
	[["clover_a", "clover_b"], ["clover_low_a", "clover_low_b"], Color(0.82, 0.98, 0.86), 6],
	[["clover_mid_a", "clover_mid_b"], ["clover_low_b", "grass_c"], Color(1.04, 1.04, 0.72), 7],
	[["broad_a", "broad_b"], ["clover_low_a", "grass_c"], Color(0.78, 0.90, 0.80), 7],
	[["fern", "grass_a"], ["broad_b", "clover_low_b"], Color(0.74, 0.92, 0.76), 3],
	[["plum_a", "plum_b"], ["clover_low_a", "grass_c"], Color(1.0, 0.92, 0.96), 6],
	[["grass_b", "dandelion"], ["grass_c", "clover_low_b"], Color(1.14, 1.02, 0.66), 5],
]

var _cells: Dictionary = {}
var _rng := RandomNumberGenerator.new()

## `into` receives (mesh name, spots, tints, draw distance, casts shadow).
func grow(into: Callable) -> void:
	_rng.seed = 907
	_map_road()
	_hill_grove(into)
	for c in range(ceili(Course.LENGTH / CHUNK)):
		var batches: Dictionary = {}
		var from := CHUNK * c
		var to := minf(Course.LENGTH, from + CHUNK)
		for side in [-1.0, 1.0]:
			var d := from + _rng.randf() * 6.0
			while d < to:
				# A near band that frames the road and a looser one behind it.
				_drift(batches, d, side * _rng.randf_range(KERB + 2.0, KERB + 7.0), _rng.randf_range(2.4, 4.6))
				if _rng.randf() < 0.85:
					_drift(batches, d + _rng.randf_range(-6.0, 6.0), side * _rng.randf_range(KERB + 10.0, KERB + 30.0), _rng.randf_range(4.0, 8.0))
				d += _rng.randf_range(7.0, 15.0)
		for id: String in batches:
			var low := id.begins_with("moss") or id.contains("low") or id == "grass_c"
			into.call(id, batches[id][0], batches[id][1], 190.0 if low else 300.0, not low)

func _drift(batches: Dictionary, d: float, lane: float, radius: float) -> void:
	var kind: Array = KINDS[_rng.randi() % KINDS.size()]
	var middle := Course.flat_point(d, lane)
	var along := Course.tangent(d)
	var across := Course.normal(d)
	var shade := _rng.randf_range(0.82, 1.14)
	var leaf: Color = kind[2] * shade
	var spread := radius / 4.0
	for i in int(kind[3] * spread * 2.0):
		var p := _scattered(middle, along, across, radius)
		var core := 1.0 - clampf(p.distance_to(middle) / (radius * 1.5), 0.0, 1.0)
		var id: String = kind[0][_rng.randi() % 2]
		_add(batches, id, p, lerpf(0.5, 1.15, core) * _rng.randf_range(0.8, 1.2), leaf * lerpf(1.1, 0.92, core), 2.6)
	for i in int(14.0 * spread * 1.6):
		var p := _scattered(middle, along, across, radius * 1.35)
		_add(batches, kind[1][_rng.randi() % 2], p, _rng.randf_range(0.8, 1.6), leaf * 0.9, 0.9)
	for i in int(5.0 * spread):
		var p := _scattered(middle, along, across, radius * 0.9)
		_add(batches, "moss_a" if i % 2 == 0 else "moss_b", p, _rng.randf_range(1.6, 3.2), Color(0.42, 0.50, 0.36), 1.4)

func _scattered(middle: Vector3, along: Vector3, across: Vector3, radius: float) -> Vector3:
	var turn := _rng.randf() * TAU
	var reach := radius * sqrt(_rng.randf()) * (0.75 + 0.5 * absf(sin(turn * 3.0 + middle.x)))
	return middle + along * cos(turn) * reach * 1.6 + across * sin(turn) * reach

## `clear` is how far a plant of this sort must stand beyond the kerb stones.
func _add(batches: Dictionary, id: String, p: Vector3, size: float, tint: Color, clear: float) -> void:
	var near := _road(p)
	if near[0] < KERB + clear * size:
		return
	p.y = Course.bank_height(near[1], near[0]) if near[0] <= Course.EDGE + Course.BANK_RUN_MAX else 0.0
	if not batches.has(id):
		batches[id] = [[], []]
	batches[id][0].append(Transform3D(Basis(Vector3.UP, _rng.randf() * TAU) * Basis.from_scale(Vector3.ONE * size), p))   # scale-ok: plants vary
	batches[id][1].append(tint)

func _map_road() -> void:
	var d := 0.0
	while d < Course.LENGTH:
		var at := Course.flat_point(d, 0.0)
		var key := Vector2i(floori(at.x / CELL), floori(at.z / CELL))
		if not _cells.has(key):
			_cells[key] = []
		_cells[key].append([Vector2(at.x, at.z), d])
		d += 1.5

## [distance to the nearest road centreline (99 if far), course distance there].
func _road(p: Vector3) -> Array:
	var q := Vector2(p.x, p.z)
	var key := Vector2i(floori(q.x / CELL), floori(q.y / CELL))
	var best := 99.0
	var there := 0.0
	for i in range(-1, 2):
		for j in range(-1, 2):
			for sample in _cells.get(key + Vector2i(i, j), []):
				var gap: float = q.distance_to(sample[0])
				if gap < best:
					best = gap
					there = sample[1]
	return [best, there]

## Seed heads mark the descent. Ferns rooted in the bank shade the shoulders.
func _hill_grove(into: Callable) -> void:
	for group in [
		["dandelion_puff", [[1034, -11.4, 1.75], [1037, -12.0, 1.32]]],
		["dandelion", [[1032, -11.3, 1.26], [1035, -11.1, 0.9]]],
		["fern", [[997, 11.3, 1.62], [1005, -11.4, 1.5], [1019, -11.2, 1.45],
			[1022, 11.3, 1.62], [1036, -11.6, 1.3]]],
	]:
		var spots := []
		for plant in group[1]:
			var p := Course.point(plant[0], plant[1])
			p.y -= 0.32
			var basis := Basis(Vector3.UP, plant[0] * 2.4) * Basis.from_scale(Vector3.ONE * plant[2]) # scale-ok: mature plants
			spots.append(Transform3D(basis, p))
		into.call(group[0], spots, [], 240.0, true)
