extends Node3D
## Bounded road window. No item nodes for the rest of the lap.
const Tools = preload("res://src/vehicles/race_traps.gd")
const Course = preload("res://src/vehicles/race_course.gd")
const Kit = preload("res://src/vehicles/part_kit.gd")
const MODELS := ["cache","gum","part_burr","flint","fluff","part_honey","sap","fly"]
var live := {}
var _scenes := {}
var _circle: Mesh

func model(kind: int) -> Node3D:
	var id: String = MODELS[kind]
	if id.begins_with("part_"):
		return Kit.part(id)
	if not _scenes.has(id):
		_scenes[id] = load("res://assets/models/vehicles/forage_" + id + ".glb")
	return _scenes[id].instantiate()

func _ring() -> Mesh:
	if _circle:
		return _circle
	var mesh := ImmediateMesh.new()
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_color = Color("#ff7630")
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mesh.surface_begin(Mesh.PRIMITIVE_TRIANGLE_STRIP, mat)
	for i in 49:
		var a := TAU * i / 48
		for r in [0.94, 1.0]:
			mesh.surface_add_vertex(Vector3(2 * cos(a), 0, 3.5 * sin(a)) * r)
	mesh.surface_end()
	_circle = mesh
	return mesh

func _put(key: int, kind: int, d: float, lane: float, lift: float, tick: float) -> Node3D:
	if not live.has(key):
		var made := model(kind)
		add_child(made)
		live[key] = made
		if kind == Tools.SAP:
			var rim := MeshInstance3D.new()
			rim.mesh = _ring()
			rim.name = "Warning"
			made.add_child(rim)
			var insect := model(7)
			insect.name = "Hoverfly"
			made.add_child(insect)
	var node: Node3D = live[key]
	node.visible = true
	node.position = Course.point(d, lane) + Vector3.UP * lift
	var ahead := Course.tangent(d)
	node.rotation = Vector3(atan(Course.grade(d)), atan2(-ahead.x,-ahead.z), atan(Course.bank_slope(d)))
	if kind == Tools.SAP:
		node.get_node("Warning").position.y = 0.11 + 0.04 * sin(tick * 22)
		var u := tick / Tools.FLIGHT
		node.get_node("Hoverfly").position = Vector3((1-u)*4, 0.65 + (1-u)*3 + sin(u*PI)*1.2, 0)
	elif kind == Tools.POLLEN:
		node.rotate_y(tick * 1.8)
	elif kind == Tools.STONE:
		node.rotate_object_local(Vector3.RIGHT, -tick * 32)
	return node

func show_course(sim) -> void:
	for node in live.values():
		node.visible = false
	var pip = sim.bodies[0]
	if sim.ambush.at < 0:
		for i in sim.traps.caches.size():
			var spot: Vector2 = sim.traps.caches[i]
			var gap := Course.separation(pip.distance, spot.x)
			if gap > -12 and gap < 68 and sim.elapsed >= pip.refills.get(i, 0.0):
				_put(-1-i, Tools.EMPTY, spot.x, spot.y, 0.05, sim.elapsed)
	for h in sim.traps.down:
		if absf(Course.separation(pip.distance, h.distance)) > 72:
			continue
		var d: float = h.distance
		var lift := 0.045
		if h.lob and h.age < Tools.ARM:
			var u: float = h.age / Tools.ARM
			d -= (1-u)*10
			lift += (1-u) + sin(PI*u)*2
		elif h.kind == Tools.POLLEN:
			lift = 1.22 + sin(h.age * 5) * 0.08
		elif h.kind == Tools.STONE:
			lift = 0.38 + 0.17 * absf(sin(h.age * 18))
		elif h.kind == Tools.BURR:
			lift = 0.60
		_put(h.id, h.kind, d, h.lane, lift, h.age)
	for key in live.keys():
		if not live[key].visible:
			live[key].queue_free()
			live.erase(key)
