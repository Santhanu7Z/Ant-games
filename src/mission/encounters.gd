extends Node3D
## The people and creatures Pip meets, and what they do when nobody is talking.
const Districts = preload("res://src/environment/district_plan.gd")
const OAK_POST := Vector3(-210, 0, -200)
var _market := ""
var _locals: Array[Node3D] = []
var _market_time := 0.0
const Places = preload("res://src/mission/places.gd")
const AntModel = preload("res://src/ant_model.gd")
const Hazard = preload("res://src/hazard.gd")
const PATROL_SPEED: float = 1.5
const SIGHT: float = 7.0
signal spotted
signal caught(species: StringName)
signal slain(species: StringName)

var pip: Node3D
var ground: Callable
var holds: Callable
var people: Dictionary = {}
var leaders: Dictionary = {}
var patrol_factor := 1.0
var hazards: Array = []
var patrol: Array = []
var gathered: bool = false
var paused: bool = false
var _leg: int = 1
var _wait: float = 0.0
var _escort: float = 0.0
var _glance: float = 0.0

func setup(player: Node3D, ground_at: Callable, conditions: Callable) -> void:
	pip = player
	ground = ground_at
	holds = conditions
	for entry in Places.PEOPLE:
		var actor := _ant(entry.role, entry.at)
		people[entry.id] = actor
	_face(people.juniper, Places.HOME)
	_face(people.moss, Vector3(0, 0, -8))
	_face(people.dock, Vector3(0, 0, -2))
	_face(people.tansy, Places.part("twig_frame").at)
	_face(people.rue, Vector3(3, 0, -25))
	_face(people.mint, Vector3(7, 0, -12))
	_face(people.lisle, Vector3(0, 0, -24))
	_face(people.knot, people.cinder.position)
	_face(people.cinder, people.knot.position)
	_face(people.thistle, Places.GRID_SIDE)
	for i in range(2):
		var soldier := _ant("burl" if i == 0 else "soldier_carpenter", Places.PATROL_ROUTE[0] + Vector3(0.9 * i, 0, 1.5 * i))
		patrol.append(soldier)
	people["burl"] = patrol[0]
	for entry in Places.HAZARDS:
		var hazard = Hazard.new()
		hazard.species = entry.species
		hazard.origin = entry.at + Vector3.UP * ground.call(entry.at)
		hazard.target = pip
		add_child(hazard)
		hazard.position = hazard.origin
		hazard.caught.connect(func(): caught.emit(entry.species))
		hazard.slain.connect(func(species): slain.emit(species))
		hazards.append(hazard)
	refresh()

func _ant(role: String, at: Vector3) -> Node3D:
	var actor = AntModel.new()
	actor.role = role
	add_child(actor)
	actor.position = at + Vector3.UP * ground.call(at)
	actor.rest_unseen()
	return actor

func _face(actor: Node3D, at: Vector3) -> void:
	var line := at - actor.position
	actor.rotation.y = atan2(-line.x, -line.z)

func actor(id: String) -> Node3D:
	if id == "pip":
		return pip
	if gathered and leaders.has(id) and leaders[id].visible:
		return leaders[id]
	return people.get(id)

## Show whoever belongs in the world as things now stand.
func refresh() -> void:
	for entry in Places.PEOPLE:
		people[entry.id].visible = holds.call(entry.get("when", [])) and not _dead(entry.id)
	# With Onyx dead Burl leads the carpenters, and has called his patrol in.
	for soldier in patrol:
		soldier.visible = not _dead("onyx")

func _dead(id: String) -> bool:
	return holds.call(["%s_dead" % id])

func stand_juniper(at: Vector3, towards: Vector3) -> void:
	people.juniper.position = Vector3(at.x, ground.call(at), at.z)
	_face(people.juniper, towards)

## People come to Juniper's bench for an evening scene. gather() sends them back.
func sit(ids: Array) -> void:
	gather(false)
	for id in ids:
		people[id].position = Places.EVENING[id] + Vector3.UP * ground.call(Places.EVENING[id])
		_face(people[id], Places.EVENING.pip)

func _home(id: String) -> void:
	for entry in Places.PEOPLE:
		if entry.id == id:
			var at: Vector3 = entry.at
			if id == "moss" and holds.call(["oak_invite"]):
				at = OAK_POST
			people[id].position = at + Vector3.UP * ground.call(at)

## The rivals come to the grid, and Juniper with them, for as long as a scene needs.
func gather(value: bool, with_juniper: bool = false) -> void:
	if value and leaders.is_empty():
		for entry in Places.GRID_LINE:
			leaders[entry.id] = _ant(entry.role, entry.at)
			_face(leaders[entry.id], Places.GRID_SIDE)
	for id in leaders:
		leaders[id].visible = value and not _dead(id) and (id != "burl" or _dead("onyx"))
	gathered = value
	for id in ["moss", "dock"]:
		_home(id)
	people.juniper.position = Places.JUNIPER_AT_GRID if with_juniper else Places.PEOPLE[0].at
	_face(people.juniper, Places.GRID if with_juniper else Places.HOME)

func set_paused(value: bool) -> void:
	paused = value
	if paused:
		for soldier in patrol:
			soldier.set_locomotion(0.0, true)
	for hazard in hazards:
		hazard.set_physics_process(not value)

func show_all(value: bool) -> void:
	visible = value

## The person near enough to talk to, as data, or an empty dictionary.
func nearest(from: Vector3, reach: float) -> Dictionary:
	var best: Dictionary = {}
	var distance := reach
	for entry in Places.PEOPLE:
		var other: Node3D = people[entry.id]
		var d := _flat(from, other.position)
		if other.visible and d < distance:
			distance = d
			best = entry.duplicate()
			best.distance = d
	for soldier in patrol:
		var d := _flat(from, soldier.position)
		if soldier.visible and d < distance:
			distance = d
			best = {"id": "burl", "scene": "burl", "prompt": "Talk to the sergeant", "distance": d}
	return best

func escort() -> void:
	_escort = 5.0

func _physics_process(delta: float) -> void:
	if paused or not is_visible_in_tree():
		return
	_walk_patrol(delta)
	_market_time += delta
	var settlement := Districts.nearby(pip.position, 48.0)
	visit_market(settlement)
	if _locals.size() == 3:
		for i: int in [1, 2]:
			var walker = _locals[i]
			var angle := _market_time * (0.34 if i == 1 else -0.26) + i * PI
			var plaza := Districts.square(_market)
			var dest := plaza + Vector3(cos(angle) * (3 + i), 0, sin(angle) * 2.6)
			if _market == "leafcutter":
				# A porter goes to the rack while the guard circles the entrance.
				dest = plaza + Vector3(-3.6 - sin(angle) * 0.68, 0, cos(angle + 0.55) * 3.55 + 1.05) if i == 1 else plaza + Vector3(2.8 + cos(angle) * 0.65, 0, sin(angle) * 3.8 + 3.5)
			_face(walker, dest)
			walker.position = dest
			walker.set_locomotion(1.1, true)
		if _market == "leafcutter" and _glance <= delta:
			var table := Districts.counter(_market)
			_locals[0].look_at_point(pip.global_position + Vector3.UP * 1.16 if pip.position.distance_to(table) < 2.5 else table + Vector3(0.62, 1.03, -0.38))
	_glance -= delta
	if _glance <= 0.0:
		_glance = 0.4
		for entry in Places.PEOPLE:
			var other = people[entry.id]
			if other.visible:
				var near := _flat(pip.position, other.position) < 4.5
				other.look_at_point(pip.global_position + Vector3.UP * 1.1 if near else null)

func _walk_patrol(delta: float) -> void:
	_escort = maxf(0.0, _escort - delta)
	_wait = maxf(0.0, _wait - delta)
	var lead = patrol[0]
	var goal: Vector3 = Places.PATROL_ROUTE[_leg]
	if _wait <= 0.0:
		_step(lead, goal, delta)
		if _flat(lead.position, goal) < 0.3:
			_leg = (_leg + 1) % Places.PATROL_ROUTE.size()
			_wait = 2.2 / patrol_factor
	else:
		lead.set_locomotion(0.0, true)
	var behind: Vector3 = lead.position + lead.global_basis.z * 1.5 + lead.global_basis.x * 0.5
	if _flat(patrol[1].position, behind) > 0.35:
		_step(patrol[1], behind, delta)
	else:
		patrol[1].set_locomotion(0.0, true)
	if _escort <= 0.0 and patrol[0].visible and sees(pip.position):
		spotted.emit()

func _step(actor_node: Node3D, goal: Vector3, delta: float) -> void:
	var line := goal - actor_node.position
	line.y = 0.0
	actor_node.position += line.normalized() * minf(line.length(), PATROL_SPEED * patrol_factor * delta)
	actor_node.position.y = ground.call(actor_node.position)
	actor_node.rotation.y = lerp_angle(actor_node.rotation.y, atan2(-line.x, -line.z), minf(1.0, delta * 4.0))
	actor_node.set_locomotion(PATROL_SPEED * patrol_factor, true)

## Carpenters look where they are going and nowhere else.
func sees(at: Vector3) -> bool:
	if not Places.PATROL_GROUND.has_point(Vector2(at.x, at.z)):
		return false
	for soldier in patrol:
		var line: Vector3 = at - soldier.position
		line.y = 0.0
		if line.length() < 1.9 or (line.length() < SIGHT * patrol_factor and (-soldier.global_basis.z).dot(line.normalized()) > 0.45):
			return true
	return false

static func _flat(a: Vector3, b: Vector3) -> float:
	return Vector2(a.x - b.x, a.z - b.z).length()

## Only the occupied plaza needs character rigs. Trading pauses the walkers.
func visit_market(id: String) -> void:
	if id == _market:
		return
	people.erase("ezra")
	people.erase("host_" + _market)
	for local in _locals:
		local.queue_free()
	_locals.clear()
	_market = id
	if id == "bee":
		var guard := preload("res://src/mission/ezra.gd").new()
		add_child(guard)
		guard.position = Districts.counter(id) + Vector3(0, 0, 0.7)
		guard.rotation.y = PI
		people.ezra = guard
		_locals.append(guard)
		return
	if id == "":
		return
	var role: String = Districts.TOWNS[id].role
	var stall := Districts.counter(id)
	var keeper := _ant("sorrel" if id == "leafcutter" else role, stall + Vector3.FORWARD * 0.94 + Vector3.RIGHT * (0.44 if id == "leafcutter" else 0.0))
	_face(keeper, Districts.square(id))
	people["host_" + id] = keeper
	if id == "leafcutter":
		keeper.set_expression(&"happy")
		keeper.look_at_point(stall + Vector3(0.62, 1.03, -0.38))
		var spool := _bobbin()
		keeper.hand("l").add_child(spool)
		var yarn := preload("res://src/cinematic/sculpt.gd").new(&"thread")
		yarn.rope([Vector3.ZERO, Vector3(0,-0.035,0.25), Vector3(0,-0.05,0.5), Vector3(0,-0.035,0.75), Vector3.BACK], 0.012, Color("#56d5bb"))
		var strand := yarn.done()
		keeper.add_child(strand)
		var fingers: BoneAttachment3D = keeper.hand("r")
		keeper.skeleton.skeleton_updated.connect(func():
			var a := spool.to_global(Vector3.UP * 0.075)
			var b := fingers.global_position
			var length := a.distance_to(b)
			strand.visible = length > 0.03
			if strand.visible:
				var up := Vector3.UP if absf(a.direction_to(b).y) < 0.98 else Vector3.RIGHT
				var turn := Basis.looking_at(a - b, up)
				turn.z *= length
				strand.global_transform = Transform3D(turn, a)
		)
		keeper.play_action(&"carry")
	_locals.append(keeper)
	for side in [-1, 1]:
		var guard: bool = id == "leafcutter" and side == 1
		var local := _ant("soldier_leafcutter" if guard else role, Districts.square(id) + Vector3(side * 4, 0, 0))
		if id == "leafcutter" and side == -1:
			_delivery(local)
		_locals.append(local)

# A hand bobbin wound with teal thread, in centimetres.
func _bobbin() -> MeshInstance3D:
	var spool := preload("res://src/cinematic/sculpt.gd").new(&"wood")
	spool.lathe([Vector2(0.001, -0.04), Vector2(0.09, -0.04), Vector2(0.1, -0.025),
		Vector2(0.09, -0.01), Vector2(0.042, 0), Vector2(0.042, 0.15),
		Vector2(0.09, 0.16), Vector2(0.1, 0.175), Vector2(0.09, 0.19), Vector2(0.001, 0.19)], Color("#d79857"))
	var path := []
	for i in 121:
		var theta := TAU * i / 16.0
		path.append(Vector3(0.066*cos(theta), i*0.00125, 0.066*sin(theta)))
	spool.rope(path, 0.014, Color("#42b4a4"))
	return spool.done()

# A sheaf of freshly cut leaves in two flax bindings. Follow the hand
# attachments after the carry animation has blended into the walk.
func _delivery(porter: Node3D) -> void:
	for part in porter.get_node("Rig").find_children("*", "MeshInstance3D", true, false):
		if part.name == "Body":
			part.lod_bias = 3.0
			var silk: ShaderMaterial = part.material_override.duplicate()
			silk.set_shader_parameter("skin_rough", 0.7)
			silk.set_shader_parameter("skin_coat", 0.02)
			silk.set_shader_parameter("skin_bump", 0.28)
			part.material_override = silk
	var load_mesh := preload("res://src/cinematic/sculpt.gd").new(&"plant")
	for j in 7:
		var yaw := Basis(Vector3.UP, sin(j*3.7)*0.20)
		var dye := Color("#38631e").lerp(Color("#94b23a"), j/7.0)
		var rows := []
		var mid := []
		var shades := []
		var rib := []
		var radii := []
		for k in 25:
			var u := (k-12)/12.0
			var tip := pow(absf(u), 3.0)
			var width := 0.195 * pow(maxf(0.001,1-u*u),0.65)
			var point := yaw * Vector3(u*(0.41+0.018*sin(j)), (j-3)*0.038+tip*(0.09+0.025*sin(j*2.0)), 0.015*sin(j+u*2))
			var ring := []
			for n in 20:
				var a := n*TAU/20
				var v := cos(a)
				var fold := v*v*width*(0.23+0.10*sin(7*u+j)) + 0.012*sin(a)
				ring.append(point + yaw * Vector3(0,fold,v*width))
			rows.append(ring)
			mid.append(point)
			shades.append(dye.lightened(tip*0.11))
			rib.append(point + Vector3.UP * 0.012)
			radii.append(0.006 - absf(u)*0.003)
		load_mesh.skin(rows, mid, shades)
		load_mesh.tube(rib, radii, Color("#acbf5e"), 7)
	load_mesh.use(&"thread")
	for side in [-1,1]:
		var points := []
		for j in 33:
			var a := j*TAU/32.0
			points.append(Vector3(side*0.155, 0.16*cos(a),0.228*sin(a)))
		load_mesh.rope(points, 0.017, Color("#efbd6d"))
		load_mesh.ball(Vector3(side*0.155,0.16,0), Vector3(0.044,0.023,0.034), Color("#ae733c"))
	var parcel := load_mesh.done()
	porter.add_child(parcel)
	var left: BoneAttachment3D = porter.hand("l")
	var right: BoneAttachment3D = porter.hand("r")
	porter.skeleton.skeleton_updated.connect(func():
		parcel.global_position = left.global_position.lerp(right.global_position,0.5) + Vector3.UP*0.23
	)
	porter.play_action(&"carry")
	porter.set_expression(&"happy")
