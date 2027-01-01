extends Node3D
## The leafcutters' home: the oak at the edge of the yard, with their dwellings in its branches.
## Exterior only. The model's +Z faces the Clover Commons.
const Layout = preload("res://src/environment/layout.gd")
const Scatter = preload("res://src/environment/scatter.gd")
const Breath = preload("res://src/breath.gd")
const LEAVES := "res://assets/models/environment/great_tree_leaves.json"
## Height of the first fork, and the broad level branch that reaches toward the yard:
## its two ends in the tree's own space. The film's fight is staged between them.
const FORK := 158.0
const BROAD := [Vector3(10, 172, 42), Vector3(26, 172, 108)]
var kit

func _ready() -> void:
	Breath.begin()
	name = "GreatTree"
	var foot := Vector2(Layout.TREE.x, Layout.TREE.y)
	position = Vector3(foot.x, 0, foot.y)
	rotation.y = atan2(-foot.x, -foot.y)
	# Half a pixel is the most any block of bark may be simplified.
	for wood: MeshInstance3D in kit.place_cells(self, &"great_tree", &"wood", Transform3D.IDENTITY, 4.0):
		_bark(wood.mesh)
		if Breath.due():
			await Breath.next(self)
	var homes: MeshInstance3D = kit.place(self, kit.mesh(&"great_tree", &"homes"), Transform3D.IDENTITY)
	homes.lod_bias = Scatter.FINE
	kit.cast_simply(homes, 2.0)
	var grown: Dictionary = load(LEAVES).data
	await _leaves(grown.sprigs)
	_houses(grown.huts)
	_solid(homes.mesh, grown.climb, grown.huts)
	_moss(grown.moss)
	# Grazing amber light from the two loading lanterns above the rail.
	if kit.quality > 0:
		for site: Vector3 in [Vector3(-56, 104, 37), Vector3(45, 79, 34)]:
			var light := OmniLight3D.new()
			light.position = site
			light.light_color = Color("#ffb45d")
			light.light_energy = 31.0
			light.omni_attenuation = 0.72
			light.omni_range = 36.0
			add_child(light)
	for at: Vector3 in [Vector3(-3, 126, 35), Vector3(3, 118, 37), Vector3(-2, 112, 38)]:
		var lamp := OmniLight3D.new()
		lamp.position = at
		lamp.light_color = Color("#ffae5c")
		lamp.light_energy = 13.0
		lamp.omni_range = 21.0
		lamp.omni_attenuation = 1.2
		add_child(lamp)
	Breath.end()

## Everything built on the oak can be walked on: decks, shelves and rope walks as they are
## modelled, and the stair as one ramp over its treads, with its rail to lean against.
const TREAD := 0.24          # cm the ramp lies above the middle of a tread, over every corner
const GUARD := 1.25

func _solid(built: Mesh, climb: Array, huts: Array) -> void:
	for i in built.get_surface_count():
		if built.surface_get_name(i) in ["wood", "cap"] or built.surface_get_material(i).get_meta("label", "") in ["wood", "cap"]:
			_faces(_corners(built.surface_get_arrays(i)), "Decks")
	# The treads step in and out with the bark; the way over them is evened out.
	var edges: Array = []
	for i in climb.size():
		var inner := Vector3.ZERO
		var outer := Vector3.ZERO
		var near := mini(4, mini(i, climb.size() - 1 - i))
		for k in range(i - near, i + near + 1):
			inner += Vector3(climb[k][0], climb[k][1], climb[k][2]) / (near * 2 + 1)
			outer += Vector3(climb[k][3], climb[k][4], climb[k][5]) / (near * 2 + 1)
		edges.append([inner + (inner - outer) * 0.35 + Vector3.UP * TREAD, outer + Vector3.UP * TREAD])
	# Lead in from the lawn, one tread out.
	edges.push_front([edges[0][0] * 2.0 - edges[1][0], edges[0][1] * 2.0 - edges[1][1]])
	for side in 2:
		edges[0][side].y = -0.1
	var ramp := PackedVector3Array()
	var guard := PackedVector3Array()
	for i in edges.size() - 1:
		var a: Vector3 = edges[i][0]
		var b: Vector3 = edges[i][1]
		var c: Vector3 = edges[i + 1][0]
		var d: Vector3 = edges[i + 1][1]
		ramp.append_array([a, c, b, b, c, d])      # clockwise from above
		if i > 1:
			var up := Vector3.UP * GUARD
			guard.append_array([b, b + up, d, d, b + up, d + up])
	# The far end of the lookout.
	var last: Array = edges[-1]
	var over := Vector3.UP * GUARD
	guard.append_array([last[0], last[0] + over, last[1], last[1], last[0] + over, last[1] + over])
	_faces(ramp, "Stair", false)
	_faces(guard, "StairRail")
	for h: Array in huts:
		kit.pillar(self, h[0], h[2], 1.05, 2.0).position.y += h[1]

## Bark is solid as far up as anyone or any camera can come. The crown above was solid too, and that
## alone took hundreds of megabytes. The fight on the broad bough is at 174 cm.
const SOLID_TO := 200.0

func _bark(wood: Mesh) -> void:
	if wood.get_aabb().position.y > SOLID_TO:
		return
	var corners := PackedVector3Array()
	for i in wood.get_surface_count():
		var arrays := wood.surface_get_arrays(i)
		var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		var index: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
		for t in range(0, index.size(), 3):
			var a := points[index[t]]
			var b := points[index[t + 1]]
			var c := points[index[t + 2]]
			if minf(a.y, minf(b.y, c.y)) < SOLID_TO:
				corners.append(a)
				corners.append(b)
				corners.append(c)
	if not corners.is_empty():
		_faces(corners, "Bark", false)

func _corners(arrays: Array) -> PackedVector3Array:
	var out := PackedVector3Array()
	for v in arrays[Mesh.ARRAY_INDEX]:
		out.append(arrays[Mesh.ARRAY_VERTEX][v])
	return out

func _faces(corners: PackedVector3Array, title: String, both_sides := true) -> void:
	var shape := ConcavePolygonShape3D.new()
	shape.backface_collision = both_sides
	shape.set_faces(corners)
	kit.solid(self, shape, Transform3D.IDENTITY).name = title

## The settlement's own twig-and-acorn houses, at the size ants build them.
func _houses(spots: Array) -> void:
	var town := Scatter.new(400.0, 0.0, true)
	town.detail = 6.0
	for h: Array in spots:
		town.add(kit.mesh(&"great_tree", &"hut_a" if int(h[4]) % 3 == 0 else &"hut_b"), Transform3D(Basis(Vector3.UP, h[3]), Vector3(h[0], h[1], h[2])))
	town.flush(self)

## Moss in cushions along the broad branch, leaning with the bark.
func _moss(spots: Array) -> void:
	var cushions := Scatter.new(32.0, 0.0, true)
	cushions.detail = 4.0
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	for m: Array in spots:
		var up := Vector3(m[3], m[4], m[5]).lerp(Vector3.UP, 0.3).normalized()
		var b := Basis(Quaternion(Vector3.UP, up)) * Basis(Vector3.UP, rng.randf() * TAU)
		var name_: StringName = [&"moss_mat_a", &"moss_mat_b", &"moss_mat_a", &"mound_c", &"moss_b"][rng.randi() % 5]
		var size: float = float(m[6]) * (0.55 if name_ == &"mound_c" else 1.35)
		cushions.add(kit.mesh(&"foliage", name_), Transform3D(b.scaled(Vector3(size, size * 0.9, size)), Vector3(m[0], m[1] - 0.12, m[2])))  # scale-ok: moss cushions vary
	cushions.flush(self)

## Each sprig starts 2 cm behind the mesh origin. Seat that end on the
## surveyed twig, including on the shorter sprays that fork off to the sides.
const SPRIG_BASE := Vector3(0, 0, -2)
## Every block has one level of detail, set by its nearest corner, so blocks are kept small.
const CROWN_BLOCK := 60.0
## A leaf's outline moves by at most a pixel on High when it gets simpler with distance.
const CROWN_DETAIL := 2.0
const SPRIGS := [&"sprig_a", &"sprig_b", &"sprig_c"]

static func _seat(b: Basis, span: float, at: Vector3) -> Transform3D:
	var frame := b.scaled(Vector3.ONE * span)  # scale-ok: natural twig length variation
	return Transform3D(frame, at - frame * SPRIG_BASE)

## Transmitted light fades deeper in the canopy.

func _leaves(sprigs: Array) -> void:
	var crown := Scatter.new(CROWN_BLOCK, 0.0, true)
	crown.detail = CROWN_DETAIL
	crown.most = CROWN_DETAIL
	crown.storeys = true
	# A third of the sprigs throw shadows, so the ground and the branches below get dapples, not dusk.
	var quiet := Scatter.new(CROWN_BLOCK, 0.0, false)
	quiet.detail = CROWN_DETAIL
	quiet.most = CROWN_DETAIL
	quiet.storeys = true
	var rng := RandomNumberGenerator.new()
	rng.seed = 1204
	# Lateral forks have the same mesh, tint format, LOD and shadow policy as quiet sprigs.
	# Put them in the same spatial batches without moving a single leaf.
	for i in sprigs.size():
		if Breath.due():
			await Breath.next(self)
		var row: Array = sprigs[i]
		var ahead := Vector3(row[3], row[4], row[5])
		var b := Basis.looking_at(-ahead, Vector3.UP if absf(ahead.y) < 0.95 else Vector3.RIGHT) * Basis(Vector3.BACK, rng.randf_range(-0.6, 0.6))
		# Shade whole sprays together, holding open pockets between sunlit boughs.
		var point := Vector3(row[0], row[1], row[2])
		var pocket := smoothstep(-0.6, 0.42, sin(point.x * 0.095 + point.y * 0.039) * cos(point.z * 0.086 - point.y * 0.071))
		var sun: float = lerpf(0.48, 1.16, sqrt(float(row[7]))) * lerpf(0.66, 1.0, pocket)
		var span := float(row[6]) * lerpf(0.90, 1.06, pocket)
		var warm := rng.randf_range(-0.06, 0.10) + 0.14 * float(row[7])
		var patch := crown if rng.randf() < 0.33 else quiet
		var variant := rng.randi() % SPRIGS.size()
		var tint := Color(sun * (1.0 + warm), sun, sun * (1.0 - warm))
		patch.add(kit.mesh(&"great_tree", SPRIGS[variant]), _seat(b, span, point), tint)
		# Fan the outer buds toward daylight. Keep the low walk and the
		# fork open and anchor each new twig on wood, clear of moving tips.
		if i % 3 != 1 and point.y > FORK + 32.0:
			var outward := (point - Vector3(0, 262, 0)).normalized()
			var fan := (outward + b.z * 0.45 + b.x * (0.55 if i % 2 else -0.55))
			if fan.length_squared() > 0.01:
				var axis := fan.normalized()
				var up := Vector3.RIGHT if absf(axis.y) > 0.95 else Vector3.UP
				var frame := Basis.looking_at(-axis, up) * Basis(Vector3.BACK, warm * 8.0)
				var flush: Mesh = kit.mesh(&"great_tree", SPRIGS[(variant + 2) % SPRIGS.size()])
				quiet.add(flush, _seat(frame, span * lerpf(1.03, 1.24, pocket), point), tint)
		# Each terminal shoot has six surveyed buds. Stagger the two lateral
		# sprays and alternate sides so they fill gaps instead of forming rows.
		if i % 3 == 1:
			var turn := 1.08 if i % 6 == 1 else -1.08
			var lateral := b * Basis(Vector3.UP, turn) * Basis(Vector3.BACK, 0.73)
			var shape: Mesh = kit.mesh(&"great_tree", SPRIGS[(variant + 1) % SPRIGS.size()])
			quiet.add(shape, _seat(lateral, span * 0.90, point), tint.darkened(0.10))
	for part in [crown, quiet]:
		part.flush(self)
		if Breath.due():
			await Breath.next(self)
