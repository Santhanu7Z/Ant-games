extends Node3D
## The edge of play: brick edging, patio and garage step. Beyond it, at true size and
## distance, stand the fence, the house and the trees. 1 unit is 1 cm.
const Scatter = preload("res://src/environment/scatter.gd")
const EDGE := 620.0
const NORTH := -380.0
const FENCE := 690.0
const HOUSE_Z := -1030.0
const PATIO := Vector2(-135.0, 121.0)      # west and east ends of its front row
var kit
var rng := RandomNumberGenerator.new()

func _ready() -> void:
	name = "Boundary"
	rng.seed = 11
	_edging()
	_patio()
	var far := Node3D.new()
	far.name = "Backdrop"
	add_child(far)
	_fence(far)
	_house_and_trees(far)
	for node in far.find_children("*", "GeometryInstance3D", true, false):
		node.layers = 2  # the backdrop fill lights this layer only

func _process(_delta: float) -> void:
	# The house stands ten metres away; cameras made for the yard would clip it.
	var cam := get_viewport().get_camera_3d()
	if cam and cam.far < 3000.0:
		cam.far = 3000.0

func _vary(low: float, high: float) -> Vector3:
	return Vector3.ONE * rng.randf_range(low, high)

func _edging() -> void:
	var bricks := Scatter.new(60.0, 0.0, false)
	var names := [&"brick_a", &"brick_b", &"brick_c"]
	for side in 3:
		var turn := Basis(Vector3.UP, [PI / 2, 0.0, -PI / 2][side])
		var middle: Vector3 = [Vector3(-EDGE, 0, 120), Vector3(0, 0, EDGE), Vector3(EDGE, 0, 120)][side]
		var length := EDGE * 2.0 if side == 1 else EDGE - NORTH
		var count := ceili(length / 21.9)
		for i in count:
			var p: Vector3 = middle + turn * Vector3((i - (count - 1) * 0.5) * 21.9, rng.randf_range(-0.5, 0.4), rng.randf_range(-0.5, 0.5))
			var v := rng.randf_range(0.8, 1.1)
			bricks.add(kit.mesh(&"edging", names[rng.randi() % 3]), Transform3D(turn * Basis(Vector3.UP, rng.randf_range(-0.03, 0.03)) * Basis(Vector3.RIGHT, rng.randf_range(-0.05, 0.05)), p), Color(v, v, v))
		kit.block(self, Vector3(length, 40, 10), Transform3D(turn, middle + Vector3.UP * 20.0))
	# Toward the house the same bricks run up to the patio on either side of it, so the
	# lawn never seems to go on where Pip cannot.
	var own := RandomNumberGenerator.new()
	own.seed = 23
	for span: Vector2 in [Vector2(-EDGE, PATIO.x), Vector2(PATIO.y, EDGE)]:
		var count := ceili((span.y - span.x) / 21.9)
		for i in count:
			var x := lerpf(span.x, span.y, (i + 0.5) / count)
			var v := own.randf_range(0.8, 1.1)
			bricks.add(kit.mesh(&"edging", names[own.randi() % 3]), Transform3D(Basis(Vector3.UP, own.randf_range(-0.03, 0.03)) * Basis(Vector3.RIGHT, own.randf_range(-0.05, 0.05)), Vector3(x, own.randf_range(-0.5, 0.4), NORTH + 1.6 + own.randf_range(-0.4, 0.4))), Color(v, v, v))
	bricks.flush(self)
	# Sandy mortar behind the joints: through an open one the ant saw the street.
	for side in 3:
		var turn := Basis(Vector3.UP, [PI / 2, 0.0, -PI / 2][side])
		var length := (EDGE * 2.0 if side == 1 else EDGE - NORTH) + 10.0
		_mortar(length, 7.6, Transform3D(turn, [Vector3(-EDGE, 0, 120), Vector3(0, 0, EDGE), Vector3(EDGE, 0, 120)][side]))
	_mortar(EDGE * 2.0, 7.6, Transform3D(Basis.IDENTITY, Vector3(0, 0, NORTH - 0.6)))

## A strip along x, unseen but for what shows between the stones set round it.
func _mortar(length: float, height: float, at: Transform3D) -> void:
	var strip := BoxMesh.new()
	strip.size = Vector3(length, height + 3.0, 3.0)
	var sand := StandardMaterial3D.new()
	sand.albedo_color = Color("#4c4238")
	sand.albedo_texture = kit.texture("pellets")
	sand.uv1_triplanar = true
	sand.uv1_scale = Vector3.ONE * 0.6
	sand.roughness = 1.0
	strip.material = sand
	kit.place(self, strip, at.translated_local(Vector3.UP * (height - 3.0) * 0.5), 0.0, false)

func _patio() -> void:
	## Where an ant meets the house: paving to the west, the garage step to the east.
	# The neutral quest trails still arrive at the old patio and garage step.
	# Keep those physical destinations while the lawn continues around them.
	var paver: Mesh = kit.mesh(&"edging", &"paver_a")
	var step: Mesh = kit.mesh(&"edging", &"step")
	kit.place(self, paver, kit.at(-29, -104)).create_trimesh_collision()
	kit.place(self, step, kit.at(31, -108)).create_trimesh_collision()
	var front := NORTH + 7.0
	for row in 2:
		for i in range(-3, 0):
			var stone: StringName = &"paver_a" if (i + row) % 2 == 0 else &"paver_b"
			kit.place(self, kit.mesh(&"edging", stone), kit.at((i + 0.5) * 45.2 - 0.4, front - row * 45.2), 0.0, row == 0)
	for i in 2:
		kit.place(self, kit.mesh(&"edging", &"step"), kit.at(29.8 + i * 60.4, front - 3.0))
	var slab := PlaneMesh.new()
	slab.size = Vector2(420, 860)
	slab.material = kit.shader("backdrop", {"plain": Color("#b8a68c"), "paved": 45.2, "leaves": kit.texture("litter")})
	kit.place(self, slab, Transform3D(Basis.IDENTITY, Vector3(0, 8.6, front - 60.0 - 430.0)), 0.0, false)
	kit.block(self, Vector3(EDGE * 2.0, 40, 12), Transform3D(Basis.IDENTITY, Vector3(0, 20, front - 6.0)))

func _fence(far: Node3D) -> void:
	var pickets := Scatter.new(400.0, 0.0, false)
	var names := [&"picket_a", &"picket_b", &"picket_c"]
	for run: Array in [[Vector3(-FENCE, 0, -960), Vector3(-FENCE, 0, FENCE)], [Vector3(-FENCE, 0, FENCE), Vector3(FENCE, 0, FENCE)], [Vector3(FENCE, 0, FENCE), Vector3(FENCE, 0, -960)]]:
		var a: Vector3 = run[0]
		var b: Vector3 = run[1]
		var along := (b - a).normalized()
		var inward := Vector3.UP.cross(along)
		if inward.dot(-(a + b)) < 0.0:
			inward = -inward
		var face := Basis(Vector3.UP.cross(inward), Vector3.UP, inward)
		var count := int(a.distance_to(b) / 14.0)
		for i in count:
			var lean := Basis(inward, rng.randf_range(-0.02, 0.02))
			var v := rng.randf_range(0.78, 1.12)
			pickets.add(kit.mesh(&"backdrop", names[rng.randi() % 3]), Transform3D(lean * face, a + along * ((i + 0.5) * a.distance_to(b) / count)), Color(v * 1.02, v * 0.98, v))
		for level: float in [24.0, 70.0]:
			var pieces := ceili(a.distance_to(b) / 118.0)
			for i in pieces:
				pickets.add(kit.mesh(&"backdrop", &"rail"), Transform3D(face, a + along * ((i + 0.5) * a.distance_to(b) / pieces) - inward * 2.6 + Vector3.UP * level))
	pickets.flush(far)

func _house_and_trees(far: Node3D) -> void:
	kit.place(far, kit.mesh(&"backdrop", &"house"), kit.at(-270, HOUSE_Z), 0.0, false)
	# The sun's gap to the north-east stays open.
	for t in [["tree_green", -1260, -1150, 1.15], ["tree_gold", -1310, -540, 1.1], ["tree_green", -1350, 90, 1.2], ["tree_red", -1240, 630, 1.0], ["tree_green", -900, 1350, 1.15],
			["tree_gold", -270, 1370, 1.15], ["tree_green", 405, 1350, 1.2], ["tree_red", 1035, 1280, 1.1], ["tree_green", 1370, 540, 1.2], ["tree_gold", 1315, -70, 0.95],
			["tree_green", 1420, -560, 0.8], ["tree_red", 700, -1560, 1.0], ["tree_green", 1510, -1350, 0.85], ["tree_gold", -800, -1450, 1.1]]:
		kit.place(far, kit.mesh(&"backdrop", t[0]), kit.at(t[1], t[2], rng.randf() * TAU, t[3]), 0.0, false)
	for s in [["bush_green", -410, -520, 1.0], ["bush_mauve", -405, -400, 1.1], ["bush_green", -412, -190, 0.9], ["bush_mauve", -410, 190, 1.1], ["bush_green", -405, -20, 1.0],
			["bush_green", 410, -60, 0.9], ["bush_mauve", 408, 90, 1.0], ["bush_green", 405, 270, 1.1], ["bush_mauve", 240, 410, 1.1], ["bush_green", 40, 412, 1.0], ["bush_green", -230, 408, 1.2],
			["bush_green", -330, -800, 1.0], ["bush_mauve", -250, -860, 0.9]]:
		var hedge_x: float = s[1] + (240.0 * signf(s[1]) if absf(s[1]) >= 400 else 0.0)
		var hedge_z: float = s[2] + (240.0 if s[2] >= 400 else 0.0)
		kit.place(far, kit.mesh(&"meadow", s[0]), kit.at(hedge_x, hedge_z, rng.randf() * TAU, s[3]), 0.0, false).lod_bias = 2.0 if kit.quality == 2 else 1.0  # High: leaves simplified by one pixel at most
	_neighbours(far)

## Seen from high in the oak: the lawns, hedges and trees of the gardens next door.
func _neighbours(far: Node3D) -> void:
	var lawn := PlaneMesh.new()
	lawn.size = Vector2(9000, 9000)
	lawn.material = kit.shader("backdrop", {"plain": Color("#7f9a4a"), "lawn": 1.0, "leaves": kit.texture("litter"), "noise_tex": kit.texture("noise")})
	kit.place(far, lawn, Transform3D(Basis.IDENTITY, Vector3(0, -1.5, 0)), 0.0, false)
	var hedge := Scatter.new(300.0, 0.0, false)
	hedge.detail = 1.5 if kit.quality == 2 else 1.0
	hedge.most = 2.0
	for run: Array in [[Vector2(-880, -900), Vector2(-880, 900)], [Vector2(880, -500), Vector2(880, 900)], [Vector2(-880, 930), Vector2(880, 930)]]:
		var count := int(run[0].distance_to(run[1]) / 74.0)
		for i in count:
			var p: Vector2 = run[0].lerp(run[1], (i + 0.5) / count) + Vector2(rng.randf_range(-9, 9), rng.randf_range(-9, 9))
			hedge.add(kit.mesh(&"meadow", &"bush_mauve" if rng.randf() < 0.12 else &"bush_green"), kit.at(p.x, p.y, rng.randf() * TAU, rng.randf_range(1.2, 1.6)))
	for i in 34:
		var p := Vector2.from_angle(rng.randf() * TAU) * rng.randf_range(560, 830)
		if absf(p.x) > FENCE + 70.0 or p.y > FENCE + 70.0:
			hedge.add(kit.mesh(&"meadow", &"bush_mauve" if rng.randf() < 0.35 else &"bush_green"), kit.at(p.x, p.y, rng.randf() * TAU, rng.randf_range(0.8, 1.2)))
	hedge.flush(far)
