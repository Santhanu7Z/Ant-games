extends Node3D
## The leafcutters' home: the oak at the edge of the yard, with their dwellings in its branches.
## Exterior only. The model's +Z faces the Clover Commons.
const Layout = preload("res://src/environment/layout.gd")
const Scatter = preload("res://src/environment/scatter.gd")
const LEAVES := "res://assets/models/environment/great_tree_leaves.json"
## Height of the first fork, and the broad level branch that reaches toward the yard:
## its two ends in the tree's own space. The film's fight is staged between them.
const FORK := 158.0
const BROAD := [Vector3(10, 172, 42), Vector3(26, 172, 108)]
var kit

func _ready() -> void:
	name = "GreatTree"
	var foot := Vector2(Layout.TREE.x, Layout.TREE.y)
	position = Vector3(foot.x, 0, foot.y)
	rotation.y = atan2(-foot.x, -foot.y)
	var wood: MeshInstance3D = kit.place(self, kit.mesh(&"great_tree", &"wood"), Transform3D.IDENTITY)
	wood.create_trimesh_collision()
	kit.place(self, kit.mesh(&"great_tree", &"homes"), Transform3D.IDENTITY).lod_bias = 12.0
	var grown: Dictionary = load(LEAVES).data
	_leaves(grown.sprigs)
	_houses(grown.huts)
	_moss(grown.moss)
	for at: Vector3 in [Vector3(0, 123, 29), Vector3(0, 113, 33)]:
		var lamp := OmniLight3D.new()
		lamp.position = at
		lamp.light_color = Color("#ffae5c")
		lamp.light_energy = 5.0
		lamp.omni_range = 26.0
		lamp.omni_attenuation = 1.2
		add_child(lamp)

## The settlement's own twig-and-acorn houses, at the size ants build them.
func _houses(spots: Array) -> void:
	var town := Scatter.new(400.0, 0.0, true)
	town.detail = 6.0
	for h: Array in spots:
		town.add(kit.mesh(&"great_tree", &"hut_a" if int(h[4]) % 3 == 0 else &"hut_b"), Transform3D(Basis(Vector3.UP, h[3]), Vector3(h[0], h[1], h[2])))
	town.flush(self)

## Moss in cushions along the broad branch, leaning with the bark.
func _moss(spots: Array) -> void:
	var cushions := Scatter.new(200.0, 0.0, true)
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

## One sprig of oak leaves at each twig tip; darker the deeper it hangs in the crown.
func _leaves(sprigs: Array) -> void:
	var crown := Scatter.new(90.0, 0.0, true)
	crown.detail = 5.0
	# A third of the sprigs throw shadows, so the ground and the branches below get dapples, not dusk.
	var quiet := Scatter.new(90.0, 0.0, false)
	quiet.detail = 5.0
	var rng := RandomNumberGenerator.new()
	rng.seed = 1204
	for row: Array in sprigs:
		var ahead := Vector3(row[3], row[4], row[5])
		var b := Basis.looking_at(-ahead, Vector3.UP if absf(ahead.y) < 0.95 else Vector3.RIGHT) * Basis(Vector3.BACK, rng.randf_range(-0.6, 0.6))
		var sun: float = lerpf(0.42, 1.12, row[7])
		var warm := rng.randf_range(-0.06, 0.10) + 0.14 * float(row[7])
		(crown if rng.randf() < 0.33 else quiet).add(kit.mesh(&"great_tree", ["sprig_a", "sprig_b", "sprig_c"][rng.randi() % 3]), Transform3D(b.scaled(Vector3.ONE * float(row[6])), Vector3(row[0], row[1], row[2])), Color(sun * (1.0 + warm), sun, sun * (1.0 - warm)))  # scale-ok: leaves vary
	crown.flush(self)
	quiet.flush(self)
