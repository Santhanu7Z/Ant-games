extends Node3D
## The leafcutters' home: the oak at the edge of the yard, with their dwellings in its branches.
## Exterior only. The model's +Z faces the Clover Commons.
const Layout = preload("res://src/environment/layout.gd")
const Scatter = preload("res://src/environment/scatter.gd")
const LEAVES := "res://assets/models/environment/great_tree_leaves.json"
## Height of the first fork, and the broad level branch that reaches toward the yard:
## its two ends in the tree's own space. The film's fight is staged between them.
const FORK := 158.0
const BROAD := [Vector3(11, 172, 42), Vector3(22, 172, 112)]
var kit

func _ready() -> void:
	name = "GreatTree"
	var foot := Vector2(Layout.TREE.x, Layout.TREE.y)
	position = Vector3(foot.x, 0, foot.y)
	rotation.y = atan2(-foot.x, -foot.y)
	var wood: MeshInstance3D = kit.place(self, kit.mesh(&"great_tree", &"wood"), Transform3D.IDENTITY)
	wood.create_trimesh_collision()
	kit.place(self, kit.mesh(&"great_tree", &"homes"), Transform3D.IDENTITY)
	_leaves()

## One sprig of oak leaves at each twig tip; darker the deeper it hangs in the crown.
func _leaves() -> void:
	var crown := Scatter.new(90.0, 0.0, true)
	crown.detail = 3.0
	# A third of the sprigs throw shadows, so the ground and the branches below get dapples, not dusk.
	var quiet := Scatter.new(90.0, 0.0, false)
	quiet.detail = 3.0
	var rng := RandomNumberGenerator.new()
	rng.seed = 1204
	for row: Array in load(LEAVES).data:
		var ahead := Vector3(row[3], row[4], row[5])
		var b := Basis.looking_at(-ahead, Vector3.UP if absf(ahead.y) < 0.95 else Vector3.RIGHT) * Basis(Vector3.BACK, rng.randf_range(-0.6, 0.6))
		var sun: float = lerpf(0.42, 1.12, row[7])
		var warm := rng.randf_range(-0.06, 0.10) + 0.14 * float(row[7])
		(crown if rng.randf() < 0.33 else quiet).add(kit.mesh(&"great_tree", ["sprig_a", "sprig_b", "sprig_c"][rng.randi() % 3]), Transform3D(b.scaled(Vector3.ONE * float(row[6])), Vector3(row[0], row[1], row[2])), Color(sun * (1.0 + warm), sun, sun * (1.0 - warm)))  # scale-ok: leaves vary
	crown.flush(self)
	quiet.flush(self)
